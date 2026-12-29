{ self, ... }:
{
  perSystem =
    {
      lib,
      pkgs,
      system,
      ...
    }:
    let
      inherit (lib.fileset) fileFilter toSource;
      inherit (lib.meta) getExe;

      blood = self.packages.${system}.blood;
    in
    {
      packages.editor-shims = pkgs.callPackage (
        {
          clangStdenv,
          makeWrapper,
          typescript-language-server,
        }:
        clangStdenv.mkDerivation {
          pname = "editor-shims";
          version = "0.1.0";

          src = toSource {
            root = ./.;
            fileset = fileFilter (file: file.hasExt "blood") ./.;
          };

          nativeBuildInputs = [
            blood
            makeWrapper
          ];

          dontConfigure = true;
          dontFixup = true;
          doCheck = true;

          buildPhase = /* bash */ ''
            runHook preBuild
            export HOME="$TMPDIR"
            export BLOOD_CACHE_DIR="$TMPDIR/blood-cache"
            export BLOOD_TOOLCHAIN=local
            export BLOOD_TOOLCHAIN_AUTO=0
            export BLOOD_CC="${clangStdenv.cc}/bin/cc"
            blood build --release --offline editor_shims.oxfmt_or_cat.main -o oxfmt-or-cat
            blood build --release --offline editor_shims.node_local_bin.main -o node-local-bin
            blood build --release --offline editor_shims.typescript_server.main -o typescript-server
            runHook postBuild
          '';

          checkPhase = /* bash */ ''
            runHook preCheck
            export HOME="$TMPDIR"
            export BLOOD_CACHE_DIR="$TMPDIR/blood-cache"
            export BLOOD_TOOLCHAIN=local
            export BLOOD_TOOLCHAIN_AUTO=0
            export BLOOD_CC="${clangStdenv.cc}/bin/cc"
            blood test
            runHook postCheck
          '';

          installPhase = /* bash */ ''
            runHook preInstall
            install --directory "$out/bin"
            install --mode=0755 oxfmt-or-cat node-local-bin typescript-server "$out/bin/"
            wrapProgram "$out/bin/typescript-server" \
              --set-default TYPESCRIPT_LANGUAGE_SERVER "${getExe typescript-language-server}"
            runHook postInstall
          '';

          meta = {
            description = "Native Blood Helix editor shims (oxfmt-or-cat, node-local-bin, typescript-server)";
            mainProgram = "oxfmt-or-cat";
            platforms = [
              "aarch64-darwin"
              "x86_64-linux"
            ];
          };
        }
      ) { };
    };
}