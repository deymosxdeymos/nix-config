{
  perSystem =
    { pkgs, lib, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      packages.cliproxyapi = pkgs.callPackage (
        {
          stdenvNoCC,
          fetchurl,
          autoPatchelfHook,
        }:
        stdenvNoCC.mkDerivation (finalAttrs: {
          pname = "cliproxyapi";
          version = "8.1.43";

          src = fetchurl {
            url = "https://github.com/router-for-me/CLIProxyAPI/releases/download/v${finalAttrs.version}/CLIProxyAPI_${finalAttrs.version}_linux_amd64.tar.gz";
            hash = "sha256-UtH1fYuo0pXKVGQYCk+GeWnZ6jtN5NaDnWU3DuMvHjo=";
          };

          sourceRoot = ".";

          nativeBuildInputs = singleton autoPatchelfHook;

          dontConfigure = true;
          dontBuild = true;

          installPhase = /* bash */ ''
            runHook preInstall
            install --directory "$out/bin" "$out/share/cliproxyapi"
            install --mode=0755 cli-proxy-api "$out/bin/cli-proxy-api"
            install --mode=0644 config.example.yaml "$out/share/cliproxyapi/config.example.yaml"
            runHook postInstall
          '';

          meta = {
            description = "OpenAI/Gemini/Claude compatible proxy server for CLI models with dynamic plugin support";
            homepage = "https://github.com/router-for-me/CLIProxyAPI";
            license = lib.licenses.mit;
            mainProgram = "cli-proxy-api";
            platforms = singleton "x86_64-linux";
          };
        })
      ) { };

      packages.cliproxy-antigravity = pkgs.callPackage (
        {
          stdenvNoCC,
          fetchurl,
          autoPatchelfHook,
          unzip,
        }:
        stdenvNoCC.mkDerivation (finalAttrs: {
          pname = "cliproxy-antigravity";
          version = "0.18.0";

          src = fetchurl {
            url = "https://github.com/adeebahmad01/cliproxy-antigravity/releases/download/v${finalAttrs.version}/cliproxy-antigravity_${finalAttrs.version}_linux_amd64.zip";
            hash = "sha256-gmerjO7EmKUTXd116FpwR87Zau83Ufc3NKALSwHMJqs=";
          };

          nativeBuildInputs = [
            autoPatchelfHook
            unzip
          ];

          unpackPhase = /* bash */ ''
            runHook preUnpack
            unzip -q "$src"
            runHook postUnpack
          '';

          dontConfigure = true;
          dontBuild = true;

          installPhase = /* bash */ ''
            runHook preInstall
            install --directory "$out/lib/cliproxyapi/plugins" "$out/share/doc/cliproxy-antigravity"
            install --mode=0644 cliproxy-antigravity.so "$out/lib/cliproxyapi/plugins/cliproxy-antigravity.so"
            install --mode=0644 THIRD_PARTY_NOTICES.md "$out/share/doc/cliproxy-antigravity/THIRD_PARTY_NOTICES.md"
            runHook postInstall
          '';

          meta = {
            description = "CLIProxyAPI dynamic plugin that routes requests through the official Antigravity CLI";
            homepage = "https://github.com/adeebahmad01/cliproxy-antigravity";
            license = lib.licenses.mit;
            platforms = singleton "x86_64-linux";
          };
        })
      ) { };

      packages.cpa-mistral-vibe = pkgs.callPackage (
        {
          stdenvNoCC,
          fetchurl,
          autoPatchelfHook,
          unzip,
        }:
        stdenvNoCC.mkDerivation (finalAttrs: {
          pname = "cpa-mistral-vibe";
          version = "0.6.0";

          src = fetchurl {
            url = "https://github.com/duchm1606/cpa-mistral-vibe/releases/download/v${finalAttrs.version}/cpa-mistral-vibe_${finalAttrs.version}_linux_amd64.zip";
            hash = "sha256-gqeWU0i0BYSMN1uFge7ydK0tBrTKWr/UD+EFIsJMxLk=";
          };

          nativeBuildInputs = [
            autoPatchelfHook
            unzip
          ];

          unpackPhase = /* bash */ ''
            runHook preUnpack
            unzip -q "$src"
            runHook postUnpack
          '';

          dontConfigure = true;
          dontBuild = true;

          installPhase = /* bash */ ''
            runHook preInstall
            install --directory "$out/lib/cliproxyapi/plugins"
            install --mode=0644 cpa-mistral-vibe.so "$out/lib/cliproxyapi/plugins/cpa-mistral-vibe.so"
            runHook postInstall
          '';

          meta = {
            description = "CLIProxyAPI dynamic plugin that adds Mistral as a provider through Vibe browser OAuth sign-in";
            homepage = "https://github.com/duchm1606/cpa-mistral-vibe";
            license = lib.licenses.mit;
            platforms = singleton "x86_64-linux";
          };
        })
      ) { };
    };
}
