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
      packages.kyoto-sync-subs = pkgs.callPackage (
        {
          clangStdenv,
          makeWrapper,
          openssh,
          sqlite,
        }:
        clangStdenv.mkDerivation {
          pname = "kyoto-sync-subs";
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
            blood build --release --offline kyoto_sync_subs.main -o kyoto-sync-subs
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
            install --mode=0755 kyoto-sync-subs "$out/bin/kyoto-sync-subs"
            wrapProgram "$out/bin/kyoto-sync-subs" \
              --set-default KYOTO_SYNC_SSH "${getExe openssh}" \
              --set-default KYOTO_SYNC_SQLITE3 "${getExe sqlite}"
            runHook postInstall
          '';

          meta = {
            description = "Native Blood credential and provider sync CLI for kyoto";
            mainProgram = "kyoto-sync-subs";
            platforms = [
              "aarch64-darwin"
              "x86_64-linux"
            ];
          };
        }
      ) { };
    };
}