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
      packages.bat-cat = pkgs.callPackage (
        {
          clangStdenv,
          makeWrapper,
          bat,
          less,
        }:
        clangStdenv.mkDerivation {
          pname = "bat-cat";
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
            blood build --release --offline bat_cat.main -o bat-cat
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
            install --mode=0755 bat-cat "$out/bin/bat-cat"
            wrapProgram "$out/bin/bat-cat" \
              --set-default BAT_BIN "${getExe bat}" \
              --set-default LESS_BIN "${getExe less}"
            runHook postInstall
          '';

          meta = {
            description = "Fast native Blood cat wrapper around bat and less";
            mainProgram = "bat-cat";
            platforms = [
              "aarch64-darwin"
              "x86_64-linux"
            ];
          };
        }
      ) { };
    };
}