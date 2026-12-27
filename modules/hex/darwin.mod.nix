{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.hex;
  flake.darwinModules.hex =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.systemPackages = singleton self.packages.${pkgs.stdenv.hostPlatform.system}.hex;
    };
}
