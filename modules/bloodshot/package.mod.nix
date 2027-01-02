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
          aarch64-darwin = "bloodshot-darwin";
          x86_64-linux = "bloodshot-linux";
        }
        .${system};

      lockMeta = (import ../../.tack)._meta.${pinName};
    in
    {
      packages.bloodshot = pkgs.callPackage (
        {
          stdenvNoCC,
          autoPatchelfHook,
        }:
        stdenvNoCC.mkDerivation {
          pname = "bloodshot";
          inherit (lockMeta) version;

          src = inputs.${pinName};

          nativeBuildInputs = optionals isLinux <| singleton autoPatchelfHook;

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
            install --directory "$out/bin"
            install --mode=0755 bloodshot "$out/bin/bloodshot"
            runHook postInstall
          '';

          meta = {
            description = "Deterministic, code-first film studio written in Blood";
            homepage = "https://github.com/anomalyco/bloodshot";
            license = lib.licenses.mit;
            mainProgram = "bloodshot";
            platforms = [
              "aarch64-darwin"
              "x86_64-linux"
            ];
          };
        }
      ) { };
    };
}
