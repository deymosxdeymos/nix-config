{ inputs, ... }:
{
  perSystem =
    { pkgs, lib, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      packages.nxnative = pkgs.callPackage (
        {
          fetchPypi,
          glslang,
          python3,
          rsync,
          writeShellApplication,
          xcodegen,
          zstd,
        }:
        let
          python = python3.withPackages (pythonPackages: [
            pythonPackages.capstone
            pythonPackages.fonttools
            pythonPackages.lz4
            (pythonPackages.buildPythonPackage {
              pname = "zbic";
              version = "1.0.1.post1";
              pyproject = true;

              src = fetchPypi {
                pname = "zbic";
                version = "1.0.1.post1";
                hash = "sha256-p5jCSupY+BoLS7Aibw84O35/B6mgFQcyy0XcZaxUH/M=";
              };

              build-system = singleton pythonPackages.setuptools;

              pythonImportsCheck = singleton "zbic";
            })
          ]);
        in
        writeShellApplication {
          name = "nxnative";

          runtimeInputs = [
            glslang
            python
            rsync
            xcodegen
            zstd
          ];

          text = /* bash */ ''
            export PATH="$PATH:/usr/bin:/bin:/usr/sbin:/sbin"

            state="''${XDG_DATA_HOME:-$HOME/.local/share}/nxnative"
            tree="$state/src"

            if [[ "$(cat "$state/source" 2>/dev/null)" != "${inputs.nxnative}" ]]; then
              mkdir --parents "$tree"
              rsync --archive --delete --chmod=u+w \
                --exclude=/dm/host/gen/ \
                --exclude='/dm/games/*/c1_full.tsv' \
                --exclude='/dm/games/*/cb_extent.tsv' \
                --exclude=__pycache__/ \
                "${inputs.nxnative}/" "$tree/"
              printf '%s\n' "${inputs.nxnative}" > "$state/source"
            fi

            if [[ "''${1:-}" == "--tree" ]]; then
              printf '%s\n' "$tree"
              exit 0
            fi

            exec python3 "$tree/scripts/build_ipa_from_nsp.py" "$@"
          '';

          meta = {
            description = "Pack Switch games into native Mac apps and iPhone IPAs";
            homepage = "https://github.com/seedds/nxnative";
            license = lib.licenses.mit;
            platforms = singleton "aarch64-darwin";
          };
        }
      ) { };
    };
}
