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
      inherit (lib.strings) makeBinPath;

      blood = self.packages.${system}.blood;
    in
    {
      packages.jj-tools = pkgs.callPackage (
        {
          clangStdenv,
          makeWrapper,
          jujutsu,
          gh,
        }:
        clangStdenv.mkDerivation {
          pname = "jj-tools";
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
            blood build --release --offline jj_tools.jj_open.main -o jj-open
            blood build --release --offline jj_tools.jj_fork.main -o jj-fork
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
            install --mode=0755 jj-open jj-fork "$out/bin/"
            for program in jj-open jj-fork; do
              wrapProgram "$out/bin/$program" \
                --prefix PATH : "${
                  makeBinPath [
                    jujutsu
                    gh
                  ]
                }"
            done
            runHook postInstall
          '';

          meta = {
            description = "Native Blood Jujutsu helper CLIs (jj-open, jj-fork)";
            mainProgram = "jj-open";
            platforms = [
              "aarch64-darwin"
              "x86_64-linux"
            ];
          };
        }
      ) { };
    };
}