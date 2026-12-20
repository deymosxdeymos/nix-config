{ self, ... }:
let
  unfreeModule =
    { config, lib, ... }:
    let
      inherit (lib.lists) elem;
      inherit (lib.options) mkOption;
      inherit (lib.strings) getName;
      inherit (lib.types) listOf str;
    in
    {
      options.nixpkgs.allowedUnfreePackages = mkOption {
        type = listOf str;
        default = [ ];
        description = "List of unfree package names to allow.";
        example = [
          "discord"
          "vscode"
        ];
      };

      config.nixpkgs.config.allowUnfreePredicate =
        package: elem (getName package) config.nixpkgs.allowedUnfreePackages;
    };
in
{
  flake.darwinModules.default = self.darwinModules.unfree;
  flake.darwinModules.unfree = unfreeModule;

  flake.nixosModules.default = self.nixosModules.unfree;
  flake.nixosModules.unfree = unfreeModule;
}
