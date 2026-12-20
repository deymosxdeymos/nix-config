{
  perSystem =
    { pkgs, lib, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      packages.codex = pkgs.callPackage (
        {
          stdenvNoCC,
          fetchurl,
        }:
        stdenvNoCC.mkDerivation (finalAttrs: {
          pname = "codex";
          version = "0.177.3";

          src = fetchurl {
            url = "https://github.com/openai/codex/releases/download/rust-v${finalAttrs.version}/codex-package-aarch64-apple-darwin.tar.gz";
            hash = "sha256-XNf8R1K3+QQ/y78Abr47xzPHFx7lzb8Rb9Q98ZSblzY=";
          };

          sourceRoot = ".";

          dontConfigure = true;
          dontBuild = true;
          dontFixup = true;

          installPhase = /* bash */ ''
            runHook preInstall
            mkdir --parents "$out"
            cp --recursive bin codex-path codex-resources codex-package.json "$out/"
            runHook postInstall
          '';

          meta = {
            description = "Lightweight coding agent that runs in your terminal";
            homepage = "https://github.com/openai/codex";
            license = lib.licenses.asl20;
            mainProgram = "codex";
            platforms = singleton "aarch64-darwin";
          };
        })
      ) { };
    };
}
