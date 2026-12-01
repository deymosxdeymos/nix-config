{ inputs, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      packages.founder = pkgs.callPackage (
        {
          stdenvNoCC,
          unzip,
        }:
        stdenvNoCC.mkDerivation {
          pname = "founder";
          inherit ((import ../../.tack)._meta.founder) version;

          src = inputs.founder;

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
            mkdir -p "$out/Applications"
            cp -R "Found'er.app" "$out/Applications/"
            runHook postInstall
          '';

          meta = {
            description = "NativeGPUI file browser with native AppKit controls";
            homepage = "https://github.com/Cafekery/NativeGPUI";
            license = lib.licenses.mit;
            platforms = singleton "aarch64-darwin";
          };
        }
      ) { };
    };
}
