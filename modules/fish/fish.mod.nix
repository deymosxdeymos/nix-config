{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.fish;
  flake.darwinModules.fish =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib.lists) singleton;
    in
    {
      programs.fish.enable = true;

      programs.fish.shellInit = /* fish */ ''
        if not contains /run/current-system/sw/bin $PATH
            set fish_function_path ${pkgs.fishPlugins.foreign-env}/share/fish/vendor_functions.d $fish_function_path
            fenv source ${config.system.build.setEnvironment}
            set -e fish_function_path[1]
        end
      '';

      environment.shells = singleton pkgs.fish;
    };

  flake.nixosModules.default = self.nixosModules.fish;
  flake.nixosModules.fish =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      programs.fish.enable = true;

      environment.shells = singleton pkgs.fish;
    };

  flake.homeModules.default = self.homeModules.fish;
  flake.homeModules.fish =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib.attrsets) mapAttrsToList;
      inherit (lib.meta) getExe;
      inherit (lib.strings) concatStringsSep escapeShellArg;
    in
    {
      packages = [
        pkgs.eza
        pkgs.pstree
        self.packages.${pkgs.stdenv.hostPlatform.system}.microfetch
      ];

      xdg.config.files."fish/functions".source = ./functions;

      xdg.config.files."fish/config.fish".text = /* fish */ ''
        function fish_greeting
            ${getExe self.packages.${pkgs.stdenv.hostPlatform.system}.microfetch}
        end

        if status is-interactive
            fish_vi_key_bindings
            set -g fish_cursor_default block
            set -g fish_cursor_insert line
            set -g fish_cursor_replace_one underscore
            set -g fish_cursor_visual block
        end

        function fish_title
            set -l cmd $argv[1]
            if test -n "$cmd"
                echo "$cmd — fish"
            else
                echo (prompt_pwd)
            end
        end
      '';

      xdg.config.files."fish/conf.d/env.fish".text = /* fish */ ''
        ${
          config.environment.sessionVariables
          |> mapAttrsToList (name: value: "set --global --export ${name} ${escapeShellArg value}")
          |> concatStringsSep "\n"
        }

        fish_add_path --global --prepend "$HOME/.local/bin" "$CARGO_HOME/bin" "$GOPATH/bin" "$BUN_INSTALL/bin"

        set -l local_env "${config.xdg.config.directory}/fish/local-env.fish"
        if test -f $local_env
            source $local_env
        end
      '';

      xdg.config.files."fish/conf.d/aliases.fish".text = /* fish */ ''
        alias vim 'nvim'

        alias la 'ls --all'
        alias ll 'ls -l'
        alias lla 'ls -la'
        alias sl 'ls'

        alias cp 'cp --recursive --verbose'
        alias mk 'mkdir'
        alias mv 'mv --verbose'
        alias rm 'rm --recursive --verbose'

        alias pstree 'pstree -g 3'
        alias tree 'eza --tree --git-ignore --group-directories-first'
      '';

      files.".hushlogin".text = "";
    };
}
