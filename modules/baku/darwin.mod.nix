{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.baku;
  flake.darwinModules.baku =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.systemPackages = singleton self.packages.${pkgs.stdenv.hostPlatform.system}.baku;
    };
}
