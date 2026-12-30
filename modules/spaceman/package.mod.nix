{ inputs, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      packages.spaceman = pkgs.callPackage (
        {
          stdenvNoCC,
          unzip,
        }:
        stdenvNoCC.mkDerivation {
          pname = "spaceman";
          version = "0.4.0-beta.1";

          src = inputs.spaceman;

          nativeBuildInputs = singleton unzip;

          unpackPhase = /* bash */ ''
            runHook preUnpack
            unzip -q "$src"
            runHook postUnpack
          '';

          dontConfigure = true;
          dontBuild = true;
          dontFixup = true;

          installPhase = /* bash */ ''
            runHook preInstall
            mkdir --parents "$out/Applications" "$out/bin"
            cp --recursive Spaceman.app "$out/Applications/"
            ln --symbolic "$out/Applications/Spaceman.app/Contents/MacOS/spaceman" "$out/bin/spaceman"
            runHook postInstall
          '';

          meta = {
            description = "macOS tiling window manager with stable logical windows";
            homepage = "https://github.com/anomalyco/spaceman";
            license = lib.licenses.mit;
            mainProgram = "spaceman";
            platforms = singleton "aarch64-darwin";
          };
        }
      ) { };
    };
}
