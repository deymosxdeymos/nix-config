{ inputs, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      packages.hex = pkgs.callPackage (
        {
          stdenvNoCC,
          unzip,
        }:
        stdenvNoCC.mkDerivation {
          pname = "hex";
          version = "beta";

          src = inputs.hex;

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
            cp --archive Hex.app "$out/Applications/"
            printf '#!/bin/sh\nexec "%s/Applications/Hex.app/Contents/MacOS/blood-hex" "$@"\n' "$out" > "$out/bin/hex"
            chmod 0755 "$out/bin/hex"
            runHook postInstall
          '';

          meta = {
            description = "Local voice dictation app rewritten in Blood";
            homepage = "https://anoma.ly/hex/blood/";
            license = lib.licenses.mit;
            mainProgram = "hex";
            platforms = singleton "aarch64-darwin";
          };
        }
      ) { };
    };
}
