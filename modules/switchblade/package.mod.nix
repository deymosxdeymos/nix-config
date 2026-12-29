{ inputs, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      packages.switchblade = pkgs.callPackage (
        {
          stdenvNoCC,
          unzip,
        }:
        stdenvNoCC.mkDerivation {
          pname = "switchblade";
          version = "0.1.0";

          src = inputs.switchblade;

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
            cp --recursive Switchblade.app "$out/Applications/"
            printf '#!/bin/sh\nexec "%s/Applications/Switchblade.app/Contents/MacOS/switchblade" "$@"\n' "$out" > "$out/bin/switchblade"
            chmod 0755 "$out/bin/switchblade"
            runHook postInstall
          '';

          meta = {
            description = "Native launcher written in Blood";
            homepage = "https://anoma.ly/switchblade/";
            license = lib.licenses.mit;
            mainProgram = "switchblade";
            platforms = singleton "aarch64-darwin";
          };
        }
      ) { };
    };
}