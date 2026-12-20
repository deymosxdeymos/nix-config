{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.antigravity;
  flake.darwinModules.antigravity =
    { lib, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      homebrew.casks = singleton "antigravity-cli";
    };

  flake.nixosModules.default = self.nixosModules.antigravity;
  flake.nixosModules.antigravity =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.sessionVariables.AGY_CLI_FORCE_FILE_TOKEN_STORAGE = "1";

      environment.systemPackages = singleton pkgs.antigravity-cli;

      nixpkgs.allowedUnfreePackages = singleton "antigravity-cli";
    };
}
