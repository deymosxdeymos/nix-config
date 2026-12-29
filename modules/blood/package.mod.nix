{ inputs, ... }:
{
  perSystem =
    {
      lib,
      pkgs,
      system,
      ...
    }:
    let
      inherit (lib.lists) optionals singleton;
      inherit (lib.meta) getExe;
      inherit (lib.strings) concatStringsSep makeBinPath;

      isLinux = pkgs.stdenv.hostPlatform.isLinux;

      pinName =
        {
          aarch64-darwin = "blood-darwin";
          x86_64-linux = "blood-linux";
        }
        .${system};

      lockMeta = (import ../../.tack)._meta.${pinName};

      linuxFlags = optionals isLinux [
        "--set-default BLOOD_CC ${getExe pkgs.clang}"
        "--prefix PATH : ${
          makeBinPath [
            pkgs.clang
            pkgs.lld
          ]
        }"
      ];

      darwinFlags = optionals (!isLinux) <| singleton "--suffix PATH : /usr/bin:/bin:/usr/sbin:/sbin";

      wrapperFlags =
        concatStringsSep " "
        <| [
          "--set-default BLOOD_TOOLCHAIN local"
          "--set-default BLOOD_TOOLCHAIN_AUTO 0"
        ]
        ++ linuxFlags
        ++ darwinFlags;
    in
    {
      packages.blood = pkgs.callPackage (
        {
          stdenvNoCC,
          makeWrapper,
        }:
        stdenvNoCC.mkDerivation {
          pname = "blood";
          inherit (lockMeta) version;

          src = inputs.${pinName};

          nativeBuildInputs = singleton makeWrapper ++ optionals isLinux (singleton pkgs.autoPatchelfHook);

          unpackPhase = /* bash */ ''
            runHook preUnpack
            tar --extract --gzip --no-same-owner --file "$src"
            runHook postUnpack
          '';

          sourceRoot = ".";
          dontConfigure = true;
          dontBuild = true;
          dontFixup = !isLinux;

          installPhase = /* bash */ ''
            runHook preInstall
            install --directory "$out/bin" "$out/lib/blood" "$out/share/doc/blood"
            cp --archive blood blood-dev std-store share "$out/lib/blood/"
            install --mode=0644 LICENSE README.md THIRD-PARTY-NOTICES.md UNICODE-LICENSE.txt "$out/share/doc/blood/"
            for program in blood blood-dev; do
              makeWrapper "$out/lib/blood/$program" "$out/bin/$program" ${wrapperFlags}
            done
            runHook postInstall
          '';

          meta = {
            description = "Stupidly fast programming language with incremental checks and ownership";
            homepage = "https://github.com/anomalyco/blood";
            license = lib.licenses.mit;
            mainProgram = "blood";
            platforms = [
              "aarch64-darwin"
              "x86_64-linux"
            ];
          };
        }
      ) { };
    };
}