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
      pinName =
        {
          aarch64-darwin = "torrential-darwin";
          x86_64-linux = "torrential-linux";
        }
        .${system};

      lockMeta = (import ../../.tack)._meta.${pinName};
    in
    {
      packages.torrential = pkgs.callPackage (
        { stdenvNoCC }:
        stdenvNoCC.mkDerivation {
          pname = "torrential";
          inherit (lockMeta) version;

          src = inputs.${pinName};

          unpackPhase = /* bash */ ''
            runHook preUnpack
            tar --extract --gzip --no-same-owner --file "$src"
            runHook postUnpack
          '';

          sourceRoot = ".";
          dontConfigure = true;
          dontBuild = true;
          dontFixup = true;

          installPhase = /* bash */ ''
            runHook preInstall
            install --directory "$out/bin" "$out/share/doc/torrential"
            install --mode=0755 torrential "$out/bin/torrential"
            install --mode=0644 LICENSE THIRD-PARTY-NOTICES "$out/share/doc/torrential/"
            runHook postInstall
          '';

          meta = {
            description = "Search torrent indexes and download torrents";
            homepage = "https://github.com/nexxeln/torrential";
            license = lib.licenses.mit;
            mainProgram = "torrential";
            platforms = [
              "aarch64-darwin"
              "x86_64-linux"
            ];
          };
        }
      ) { };
    };
}