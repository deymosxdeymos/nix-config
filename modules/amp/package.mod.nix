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
        config.allowUnfreePredicate = package: getName package == "amp-app";
      };
    in
    {
      packages.amp-app = unfreePkgs.callPackage (
        {
          stdenvNoCC,
          _7zz,
        }:
        stdenvNoCC.mkDerivation {
          pname = "amp-app";
          version = "1.0";

          src = inputs.amp-app;

          nativeBuildInputs = singleton _7zz;

          unpackPhase = /* bash */ ''
            runHook preUnpack
            7zz x -y "$src" Amp.app
            runHook postUnpack
          '';

          dontConfigure = true;
          dontBuild = true;
          dontFixup = true;

          installPhase = /* bash */ ''
            runHook preInstall
            mkdir --parents "$out/Applications"
            cp --archive Amp.app "$out/Applications/"
            runHook postInstall
          '';

          meta = {
            description = "Amp desktop app for macOS";
            homepage = "https://ampcode.com/app";
            license = lib.licenses.unfree;
            platforms = singleton "aarch64-darwin";
          };
        }
      ) { };
    };
}
