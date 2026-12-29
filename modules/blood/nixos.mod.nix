{ self, ... }:
{
  flake.nixosModules.default = self.nixosModules.blood;
  flake.nixosModules.blood =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.systemPackages = singleton self.packages.${pkgs.stdenv.hostPlatform.system}.blood;
    };
}