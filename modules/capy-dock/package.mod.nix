{ inputs, ... }:
{
  perSystem =
    {
      lib,
      system,
      ...
    }:
    let
      inherit (lib.lists) singleton;
      inherit (lib.strings) getName;

      unfreePkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfreePredicate = package: getName package == "capy-dock";
      };
    in
    {
      packages.capy-dock = unfreePkgs.callPackage (
        {
          stdenvNoCC,
          fetchurl,
        }:
        stdenvNoCC.mkDerivation (finalAttrs: {
          pname = "capy-dock";
          version = "0.13.0";

          src = fetchurl {
            url = "https://d1lfowv2t69uz0.cloudfront.net/stable/dock/${finalAttrs.version}/capy-dock-linux-x64.tar.gz";
            hash = "sha256-t5e+myDS7ev/36uFuj9d4id3WPLzr4Cj1qZYKXClmhU=";
          };

          sourceRoot = ".";

          dontConfigure = true;
          dontBuild = true;
          dontFixup = true;

          installPhase = /* bash */ ''
            runHook preInstall
            mkdir --parents "$out/lib" "$out/bin"
            cp --archive capy-dock "$out/lib/capy-dock"
            ln --symbolic "$out/lib/capy-dock/bin/capy" "$out/bin/capy"
            runHook postInstall
          '';

          meta = {
            description = "Headless Capy Dock CLI for pairing a Linux machine with Capy";
            homepage = "https://docs.capy.ai/dock";
            license = lib.licenses.unfree;
            mainProgram = "capy";
            platforms = singleton "x86_64-linux";
          };
        })
      ) { };
    };
}