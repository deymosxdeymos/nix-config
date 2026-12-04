{ inputs, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      inherit (lib.lists) singleton;
      inherit (lib.strings) removePrefix;
    in
    {
      packages.opencode-rune = pkgs.callPackage (
        {
          stdenvNoCC,
          unzip,
        }:
        stdenvNoCC.mkDerivation {
          pname = "opencode-rune";
          version = removePrefix "v" (import ../../.tack)._meta.opencode-rune.tag;

          src = inputs.opencode-rune;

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
            cp --recursive "OpenCode (Rune).app" "$out/Applications/"
            ln --symbolic "$out/Applications/OpenCode (Rune).app/Contents/MacOS/opencode-desktop" "$out/bin/opencode-rune"
            runHook postInstall
          '';

          meta = {
            description = "Native OpenCode desktop client built with Rune";
            homepage = "https://github.com/anomalyco/opencode-rune";
            license = lib.licenses.mit;
            mainProgram = "opencode-rune";
            platforms = singleton "aarch64-darwin";
          };
        }
      ) { };
    };
}
