{ self, inputs, ... }:
{
  flake.darwinModules.default = self.darwinModules.editor;
  flake.darwinModules.editor = {
    environment.variables.EDITOR = "hx";
  };

  flake.nixosModules.default = self.nixosModules.editor;
  flake.nixosModules.editor = {
    environment.variables.EDITOR = "hx";
  };

  flake.homeModules.default = self.homeModules.editor;
  flake.homeModules.editor =
    {
      lib,
      osConfig,
      pkgs,
      ...
    }:
    let
      inherit (lib.attrsets)
        attrValues
        genAttrs
        mapAttrs
        mapAttrs'
        ;
      inherit (lib.lists) optional singleton;
      inherit (lib.meta) getExe;
      inherit (lib.trivial) const;

      helix =
        if pkgs.stdenv.hostPlatform.isDarwin then
          inputs.helix.packages.${osConfig.nixpkgs.hostPlatform.system}.default
        else
          pkgs.helix;

      helixRex = pkgs.writeShellApplication {
        name = "rex-pane";
        text = /* bash */ ''
          rex="''${REX_BIN_DIR:-}/rex"
          if [ -z "''${REX_BLOCK:-}" ] || [ ! -x "$rex" ]; then
            exit 0
          fi

          run() {
            "$rex" --autostart=false "$@" >/dev/null
          }

          command=$1
          shift

          case $command in
            focus)
              run focus "$REX_BLOCK"
              run focus "$@"
              ;;
            split)
              direction=$1
              shift
              target=()
              if [ $# -eq 2 ] && [ -f "$1" ]; then
                target=("$1:$2")
              fi
              run split --block "$REX_BLOCK" --split "$direction" --cwd "$PWD" -- ${getExe helix} "''${target[@]}"
              ;;
            zoom)
              run zoom "$REX_BLOCK"
              ;;
            agent)
              run split --block "$REX_BLOCK" --split right --cwd "$PWD" --label agent -- claude
              ;;
            mention)
              range=$2
              if [ "$2" != "$3" ]; then
                range=$2-$3
              fi
              run send --block agent "@$1#L$range "
              run focus agent
              ;;
          esac
        '';
      };

      rex = command: ":sh ${helixRex.meta.mainProgram} ${command}";

      withControl =
        bindings:
        bindings
        // mapAttrs' (key: value: {
          name = "C-${key}";
          inherit value;
        }) bindings;

      localBin = pkgs.writeShellApplication {
        name = "node-local-bin";
        text = /* bash */ ''
          name=$1
          shift

          directory=$PWD
          while [ "$directory" != / ]; do
            if [ -x "$directory/node_modules/.bin/$name" ]; then
              exec "$directory/node_modules/.bin/$name" "$@"
            fi
            directory=$(dirname "$directory")
          done

          exit 127
        '';
      };

      typescriptServer = pkgs.writeShellApplication {
        name = "typescript-server";
        runtimeInputs = [ localBin ];
        text = /* bash */ ''
          if node-local-bin tsc --version 2>/dev/null | grep --quiet '^Version [7-9]'; then
            exec node-local-bin tsc --lsp --stdio
          fi

          exec ${getExe pkgs.typescript-language-server} --stdio
        '';
      };

      oxfmt = pkgs.writeShellApplication {
        name = "oxfmt-or-cat";
        runtimeInputs = [ localBin ];
        text = /* bash */ ''
          input=$(cat)

          if ! printf '%s' "$input" | node-local-bin oxfmt "$@"; then
            printf '%s' "$input"
          fi
        '';
      };
    in
    {
      environment.sessionVariables.EDITOR = "hx";

      packages = [
        helix
        helixRex
        pkgs.neovim

        pkgs.lua-language-server
        pkgs.markdown-oxide
        pkgs.nil
        pkgs.nixfmt
        pkgs.ruff
        pkgs.rust-analyzer
        pkgs.tailwindcss-language-server
        pkgs.ty
        pkgs.typescript-language-server
        pkgs.vscode-langservers-extracted
        pkgs.yaml-language-server
      ];

      xdg.config.files."nvim/init.lua".source = ./init.lua;

      xdg.config.files."helix/config.toml".generator = pkgs.writers.writeTOML "helix-config.toml";
      xdg.config.files."helix/config.toml".value = {
        theme = "rex";

        editor = {
          bufferline = "multiple";
          color-modes = true;
          cursorline = true;
          file-picker.hidden = false;
          lsp.display-inlay-hints = true;
          text-width = 100;
        };

        editor.cursor-shape = {
          insert = "bar";
          normal = "block";
          select = "underline";
        };

        editor.statusline.mode = {
          insert = "INSERT";
          normal = "NORMAL";
          select = "SELECT";
        };

        editor.indent-guides = {
          character = "▏";
          render = true;
        };

        editor.whitespace = {
          characters.tab = "→";
          render.tab = "all";
        };

        keys =
          genAttrs [
            "normal"
            "select"
          ]
          <| const {
            D = "extend_to_line_end";

            C-w =
              withControl {
                w = rex "focus next --wrap";

                h = rex "focus left";
                j = rex "focus down";
                k = rex "focus up";
                l = rex "focus right";

                s = rex "split below %{buffer_name} %{cursor_line}";
                v = rex "split right %{buffer_name} %{cursor_line}";

                o = rex "zoom";
              }
              // {
                left = rex "focus left";
                down = rex "focus down";
                up = rex "focus up";
                right = rex "focus right";

                n = withControl {
                  s = rex "split below";
                  v = rex "split right";
                };

                a = rex "agent";
              };

            space.a = rex "mention %{buffer_name} %{selection_line_start} %{selection_line_end}";
          };
      };

      xdg.config.files."helix/themes/rex.toml".generator = pkgs.writers.writeTOML "helix-rex-theme.toml";
      xdg.config.files."helix/themes/rex.toml".value = {
        "ui.cursor" = {
          modifiers = singleton "reversed";
        };
        "ui.cursor.match" = {
          bg = "238";
          modifiers = singleton "bold";
        };
        "ui.cursorline.primary".bg = "233";
        "ui.selection".bg = "236";
        "ui.selection.primary".bg = "237";

        "ui.linenr".fg = "240";
        "ui.linenr.selected".fg = "250";
        "ui.gutter" = { };

        "ui.statusline" = {
          fg = "250";
          bg = "234";
        };
        "ui.statusline.inactive" = {
          fg = "244";
          bg = "233";
        };
        "ui.statusline.normal" = {
          fg = "232";
          bg = "4";
          modifiers = singleton "bold";
        };
        "ui.statusline.insert" = {
          fg = "232";
          bg = "2";
          modifiers = singleton "bold";
        };
        "ui.statusline.select" = {
          fg = "232";
          bg = "5";
          modifiers = singleton "bold";
        };

        "ui.bufferline" = {
          fg = "244";
          bg = "233";
        };
        "ui.bufferline.active" = {
          fg = "255";
          bg = "236";
          modifiers = singleton "bold";
        };
        "ui.bufferline.background".bg = "233";

        "ui.popup".bg = "233";
        "ui.window".fg = "236";
        "ui.help".bg = "233";
        "ui.menu".bg = "233";
        "ui.menu.selected".bg = "236";
        "ui.menu.scroll".fg = "240";
        "ui.picker.header".modifiers = singleton "bold";
        "ui.text.focus".modifiers = singleton "bold";
        "ui.text.inactive".fg = "244";

        "ui.virtual.whitespace".fg = "236";
        "ui.virtual.indent-guide".fg = "235";
        "ui.virtual.ruler".bg = "233";
        "ui.virtual.inlay-hint".fg = "242";
        "ui.virtual.jump-label" = {
          fg = "1";
          modifiers = [
            "bold"
            "underlined"
          ];
        };

        error.fg = "1";
        warning.fg = "3";
        info.fg = "4";
        hint.fg = "6";

        "diagnostic.error".underline = {
          color = "1";
          style = "curl";
        };
        "diagnostic.warning".underline = {
          color = "3";
          style = "curl";
        };
        "diagnostic.info".underline = {
          color = "4";
          style = "curl";
        };
        "diagnostic.hint".underline = {
          color = "6";
          style = "curl";
        };
        "diagnostic.unnecessary".modifiers = singleton "dim";
        "diagnostic.deprecated".modifiers = singleton "crossed_out";

        "diff.plus".fg = "2";
        "diff.minus".fg = "1";
        "diff.delta".fg = "3";

        comment = {
          fg = "244";
          modifiers = singleton "italic";
        };
        keyword.fg = "5";
        "keyword.control".fg = "5";
        "keyword.directive".fg = "13";
        operator.fg = "6";
        punctuation.fg = "246";
        "punctuation.special".fg = "6";

        string.fg = "2";
        "string.special".fg = "6";
        "string.regexp".fg = "14";
        constant.fg = "3";
        "constant.numeric".fg = "3";
        "constant.builtin".fg = "11";
        "constant.character.escape".fg = "6";

        type.fg = "6";
        "type.builtin".fg = "14";
        constructor.fg = "3";

        function.fg = "4";
        "function.builtin".fg = "12";
        "function.macro".fg = "13";

        "variable.builtin".fg = "1";
        "variable.parameter".modifiers = singleton "italic";
        namespace.fg = "6";
        attribute.fg = "3";
        label.fg = "5";
        tag.fg = "4";
        special.fg = "6";

        "markup.heading" = {
          fg = "4";
          modifiers = singleton "bold";
        };
        "markup.bold".modifiers = singleton "bold";
        "markup.italic".modifiers = singleton "italic";
        "markup.strikethrough".modifiers = singleton "crossed_out";
        "markup.link.url" = {
          fg = "6";
          modifiers = singleton "underlined";
        };
        "markup.link.text".fg = "4";
        "markup.list".fg = "5";
        "markup.quote".fg = "244";
        "markup.raw".fg = "2";
      };

      xdg.config.files."helix/languages.toml".generator = pkgs.writers.writeTOML "helix-languages.toml";
      xdg.config.files."helix/languages.toml".value = {
        language-server.typescript.command = getExe typescriptServer;

        language-server.oxlint = {
          command = getExe localBin;
          args = [
            "oxlint"
            "--lsp"
          ];
        };

        language-server.rust-analyzer.config = {
          cargo.features = "all";
          check.command = "clippy";
          completion.callable.snippets = "add_parentheses";
          diagnostics.disabled = [
            "inactive-code"
            "unlinked-file"
          ];
        };

        language =
          (
            {
              javascript = "js";
              json = "json";
              jsonc = "jsonc";
              jsx = "jsx";
              tsx = "tsx";
              typescript = "ts";
            }
            |> mapAttrs (
              name: extension: {
                inherit name;

                auto-format = true;
                formatter.command = getExe oxfmt;
                formatter.args = [ "--stdin-filepath=file.${extension}" ];

                language-servers =
                  if name == "json" || name == "jsonc" then
                    [ "vscode-json-language-server" ]
                  else
                    [
                      "typescript"
                      "oxlint"
                    ]
                    ++ optional (name == "jsx" || name == "tsx") "tailwindcss-ls";
              }
            )
            |> attrValues
          )
          ++ [
            {
              name = "nix";
              auto-format = true;
              formatter.command = getExe pkgs.nixfmt;
            }
          ];
      };
    };
}
