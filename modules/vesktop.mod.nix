{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.vesktop;
  flake.darwinModules.vesktop =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.systemPackages = singleton pkgs.vesktop;
    };
}
