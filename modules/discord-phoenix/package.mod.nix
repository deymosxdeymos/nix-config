{ inputs, ... }:
{
  perSystem =
    {
      pkgs,
      lib,
      system,
      ...
    }:
    let
      inherit (lib.generators) toPlist;
      inherit (lib.lists) singleton;
      inherit (lib.strings) getName;
    in
    {
      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfreePredicate = package: getName package == "discord-phoenix";
      };

      packages.discord-phoenix = pkgs.callPackage (
        {
          stdenvNoCC,
          fetchurl,
          brotli,
          nodejs_24,
          writeText,
        }:
        stdenvNoCC.mkDerivation (finalAttrs: {
          pname = "discord-phoenix";
          version = "2.0.101991";

          src = fetchurl {
            url = "https://development.dl2.discordapp.net/distro/phoenix/development/osx/arm64/${finalAttrs.version}/full.distro";
            sha256 = "4abe369982a2b29f14d7c49e0ea9c6ec8d41247dd356fe65e67c2886b2733b7f";
          };

          nativeBuildInputs = [
            brotli
            nodejs_24
          ];

          unpackPhase = /* bash */ ''
            runHook preUnpack
            brotli --decompress --no-copy-stat --output=full.tar "$src"
            tar --extract --file full.tar
            runHook postUnpack
          '';

          dontConfigure = true;
          dontFixup = true;

          buildPhase = /* bash */ ''
            runHook preBuild
            node --input-type=module <<'JS'
            import { readFile, writeFile } from "node:fs/promises";
            import { patchPhoenixHost } from "${inputs.discord-phoenix-patcher}/src/native/host.ts";

            const path = "files/Discord Development.app/Contents/MacOS/Discord Development";
            const bytes = await readFile(path);
            patchPhoenixHost(bytes, "arm64-v8a");
            await writeFile(path, bytes);
            JS
            rm -- "files/Discord Development.app/Contents/embedded.provisionprofile" "files/Discord Development.app/Contents/CodeResources"
            /usr/bin/codesign --remove-signature "files/Discord Development.app"
            /usr/bin/codesign --force --deep --sign - --entitlements ${
              writeText "discord-phoenix-entitlements.plist"
              <| toPlist { escape = true; } {
                "com.apple.security.device.audio-input" = true;
                "com.apple.security.device.camera" = true;
                "com.apple.security.network.client" = true;
              }
            } "files/Discord Development.app"
            runHook postBuild
          '';

          installPhase = /* bash */ ''
            runHook preInstall
            mkdir --parents "$out/Applications"
            cp --recursive "files/Discord Development.app" "$out/Applications/Discord Phoenix.app"
            runHook postInstall
          '';

          meta = {
            description = "Discord Phoenix with the account access gate removed";
            homepage = "https://discord-phoenix-patcher.vendicated.workers.dev/";
            license = lib.licenses.unfree;
            platforms = singleton "aarch64-darwin";
          };
        })
      ) { };
    };
}
