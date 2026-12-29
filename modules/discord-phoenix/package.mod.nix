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
          nodejs,
          writeText,
        }:
        stdenvNoCC.mkDerivation (finalAttrs: {
          pname = "discord-phoenix";
          version = "2.0.102043";

          src = fetchurl {
            url = "https://development.dl2.discordapp.net/distro/phoenix/development/osx/arm64/${finalAttrs.version}/full.distro";
            sha256 = "7972bbe2487aa0dd95628c0283d8d2d259f3191e99681fb352540e6ddd48e198";
          };

          nativeBuildInputs = [
            brotli
            nodejs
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
            import { patchBuildExpiry } from "${inputs.discord-phoenix-patcher}/src/desktop/expiry.ts";
            import { patchExperimentSettings } from "${inputs.discord-phoenix-patcher}/src/desktop/experiments/settings.ts";
            import { patchPhoenixHost } from "${inputs.discord-phoenix-patcher}/src/native/host.ts";

            const path = "files/Discord Development.app/Contents/MacOS/Discord Development";
            const bytes = await readFile(path);
            patchPhoenixHost(bytes, "arm64-v8a");
            patchBuildExpiry(bytes);
            patchExperimentSettings(bytes);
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
