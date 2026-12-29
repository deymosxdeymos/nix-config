{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.blood;
  flake.darwinModules.blood =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.systemPackages = singleton self.packages.${pkgs.stdenv.hostPlatform.system}.blood;
    };
}