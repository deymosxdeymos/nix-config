{
  nixConfig = {
    extra-experimental-features = [
      "flakes"
      "nix-command"
      "pipe-operators"
    ];

    extra-substituters = [ "https://cache.manic.systems" ];
    extra-trusted-public-keys = [
      "cache.manic.systems-1:s6OZanN8Us8vRi0jVivP3qlMn0cYHBjBALKrNe5nH8s="
    ];

    builders-use-substitutes = true;
    http-connections = 50;
    show-trace = true;
    trusted-users = [
      "root"
      "@admin"
    ];
    use-xdg-base-directories = true;
    warn-dirty = false;
  };

  outputs =
    { self }:
    let
      pins = import ./.tack;

      inherit (pins.nixpkgs.lib.attrsets) filterAttrs mapAttrs' nameValuePair;
      inherit (pins.nixpkgs.lib.filesystem) readDir;
      inherit (pins.nixpkgs.lib.strings) hasPrefix hasSuffix removeSuffix;

      inputs = filterAttrs (name: _: !hasPrefix "_" name) pins // {
        self = self // {
          inherit inputs;
        };
      };

      readCoal =
        directory:
        readDir directory
        |> filterAttrs (name: _: hasSuffix ".nix" name)
        |> mapAttrs' (name: _: nameValuePair (removeSuffix ".nix" name) "${directory}/${name}");
    in
    (import "${inputs.flake-parts}/lib.nix" {
      lib = import ./lib inputs.nixpkgs.lib;

      builtinModules = readCoal "${inputs.flake-parts}/modules";
      extraModules = readCoal "${inputs.flake-parts}/extras";
    }).mkFlake
      { inherit inputs; }
      (
        { lib, ... }:
        let
          inherit (lib.filesystem) listFilesRecursive;
          inherit (lib.lists) filter;
          inherit (lib.strings) hasSuffix;
        in
        {
          systems = [
            "aarch64-darwin"
            "x86_64-linux"
          ];

          imports = filter (hasSuffix ".mod.nix") (listFilesRecursive ./.);
        }
      );
}
