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
          version = "8.1.33";

          src = fetchurl {
            url = "https://github.com/router-for-me/CLIProxyAPI/releases/download/v${finalAttrs.version}/CLIProxyAPI_${finalAttrs.version}_linux_amd64.tar.gz";
            hash = "sha256-qZahSJsv7qt2VW3EwY6d/BONs35UKY+05ntybSPFfio=";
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
          version = "0.17.0";

          src = fetchurl {
            url = "https://github.com/adeebahmad01/cliproxy-antigravity/releases/download/v${finalAttrs.version}/cliproxy-antigravity_${finalAttrs.version}_linux_amd64.zip";
            hash = "sha256-EEEU6bT8/TyXA/oxywHJvFkS/fZPlvTPQPFsBP8oL/k=";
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
    };
}
