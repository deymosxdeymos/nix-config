{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.switchblade;
  flake.darwinModules.switchblade =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.systemPackages = singleton self.packages.${pkgs.stdenv.hostPlatform.system}.switchblade;
    };
}