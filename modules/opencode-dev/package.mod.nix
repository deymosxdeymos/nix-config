{ inputs, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      packages.opencode-dev = pkgs.callPackage (
        {
          stdenvNoCC,
          unzip,
        }:
        stdenvNoCC.mkDerivation {
          pname = "opencode-dev";
          version = "dev";

          src = inputs.opencode-dev;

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
            cp --recursive "OpenCode Dev.app" "$out/Applications/"
            ln --symbolic "$out/Applications/OpenCode Dev.app/Contents/MacOS/OpenCode Dev" "$out/bin/opencode-dev"
            runHook postInstall
          '';

          meta = {
            description = "Native OpenCode desktop client (dev channel)";
            homepage = "https://github.com/anomalyco/opencode";
            license = lib.licenses.mit;
            mainProgram = "opencode-dev";
            platforms = singleton "aarch64-darwin";
          };
        }
      ) { };
    };
}
