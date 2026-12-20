{ self, inputs, ... }:
{
  flake.darwinModules.default = self.darwinModules.nix;
  flake.darwinModules.nix =
    { lib, pkgs, ... }:
    let
      inherit (lib.attrsets) filterAttrs mapAttrs;
      inherit (lib.lists) singleton;
      inherit (lib.trivial) const;
      inherit (lib.types) isType;
    in
    {
      imports = singleton inputs.determinate.darwinModules.default;

      environment.systemPackages = [
        pkgs.dix
        pkgs.nh
        pkgs.nix-output-monitor
        inputs.tack.packages.${pkgs.stdenv.hostPlatform.system}.tack
      ];

      determinateNix.customSettings = (import <| self + /flake.nix).nixConfig;

      determinateNix.determinateNixd.garbageCollector.strategy = "automatic";

      determinateNix.registry =
        filterAttrs (const <| isType "flake") inputs // { default = inputs.nixpkgs; }
        |> mapAttrs (_: flake: { inherit flake; });
    };

  flake.nixosModules.default = self.nixosModules.nix;
  flake.nixosModules.nix =
    { lib, pkgs, ... }:
    let
      inherit (lib.attrsets) filterAttrs mapAttrs;
      inherit (lib.lists) singleton;
      inherit (lib.trivial) const;
      inherit (lib.types) isType;
    in
    {
      imports = singleton inputs.determinate.nixosModules.default;

      environment.systemPackages = [
        pkgs.dix
        pkgs.nh
        pkgs.nix-output-monitor
        inputs.tack.packages.${pkgs.stdenv.hostPlatform.system}.tack
      ];

      nix.settings = (import <| self + /flake.nix).nixConfig;

      nix.registry =
        filterAttrs (const <| isType "flake") inputs // { default = inputs.nixpkgs; }
        |> mapAttrs (_: flake: { inherit flake; });
    };

  flake.homeModules.default = self.homeModules.nix;
  flake.homeModules.nix =
    {
      config,
      lib,
      osConfig,
      pkgs,
      ...
    }:
    let
      inherit (lib.attrsets) attrNames;
      inherit (lib.meta) getExe getExe';
      inherit (lib.strings) concatStringsSep optionalString;
    in
    {
      environment.sessionVariables.NH_FLAKE = "${config.directory}/Developer/nix-config";

      xdg.config.files."fish/conf.d/nix-run.fish".text = /* fish */ ''
        function __nix_reference
            if string match --quiet --regex '[#:]' -- $argv[1]
                echo $argv[1]
            else if contains -- $argv[1] ${
              self.packages.${osConfig.nixpkgs.hostPlatform.system} |> attrNames |> concatStringsSep " "
            }
                echo "path:${self}#$argv[1]"
            else
                echo "path:${inputs.nixpkgs}#$argv[1]"
            end
        end

        function , --wraps 'nix run' --description 'nix run a package'
            nix run (__nix_reference $argv[1]) -- $argv[2..]
        end

        function ,, --description 'nix shell with packages'
            nix shell (for package in $argv; __nix_reference $package; end)
        end
      '';

      xdg.config.files."fish/conf.d/tack.fish".text = /* fish */ ''
        function tack --wraps tack --description 'tack with the gh token'
            GH_TOKEN=(${getExe pkgs.gh} auth token 2>/dev/null) command tack $argv
        end
      ''
      + optionalString pkgs.stdenv.hostPlatform.isDarwin /* fish */ ''

        function kyoto-switch --description 'sync nix-config and switch kyoto over SSH'
            ${getExe pkgs.rsync} --archive --delete --exclude '.git' --exclude '.jj' "$NH_FLAKE/" kyoto:/home/deymos/Developer/nix-config/
            and ${getExe' pkgs.openssh "ssh"} kyoto nh os switch --hostname kyoto --elevation-strategy passwordless /home/deymos/Developer/nix-config $argv
        end
      '';
    };
}
