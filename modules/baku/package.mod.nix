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

      isLinux = pkgs.stdenv.hostPlatform.isLinux;

      pinName =
        {
          aarch64-darwin = "baku-darwin";
          x86_64-linux = "baku-linux";
        }
        .${system};

      lockMeta = (import ../../.tack)._meta.${pinName};

      unpackCommand =
        if isLinux then
          ''zstd --decompress --stdout "$src" | tar --extract --no-same-owner --strip-components=1''
        else
          ''tar --extract --xz --no-same-owner --strip-components=1 --file "$src"'';
    in
    {
      packages.baku = pkgs.callPackage (
        {
          stdenvNoCC,
          xz,
          zstd,
          autoPatchelfHook,
          libGL,
          xorg,
        }:
        stdenvNoCC.mkDerivation {
          pname = "baku";
          inherit (lockMeta) version;

          src = inputs.${pinName};

          nativeBuildInputs =
            optionals (!isLinux) (singleton xz)
            ++ optionals isLinux [
              zstd
              autoPatchelfHook
            ];

          buildInputs = optionals isLinux [
            libGL
            xorg.libX11
            xorg.libXext
            xorg.libSM
            xorg.libICE
          ];

          unpackPhase = /* bash */ ''
            runHook preUnpack
            ${unpackCommand}
            runHook postUnpack
          '';

          sourceRoot = ".";
          dontConfigure = true;
          dontBuild = true;
          dontFixup = !isLinux;

          installPhase = /* bash */ ''
            runHook preInstall
            install --directory "$out"
            cp --archive bin lib "$out/"
            if [ -d skills ]; then
              cp --archive skills "$out/"
            fi
            if [ -f LICENSE ]; then
              install --directory "$out/share/doc/baku"
              install --mode=0644 LICENSE "$out/share/doc/baku/"
            fi
            runHook postInstall
          '';

          meta = {
            description = "Agent-first headless Blender driven by Psychoscript";
            homepage = "https://github.com/anomalyco/baku";
            license = lib.licenses.gpl3Plus;
            mainProgram = "ba";
            platforms = [
              "aarch64-darwin"
              "x86_64-linux"
            ];
          };
        }
      ) { };
    };
}
