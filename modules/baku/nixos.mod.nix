{ self, ... }:
{
  flake.nixosModules.default = self.nixosModules.baku;
  flake.nixosModules.baku =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.systemPackages = singleton self.packages.${pkgs.stdenv.hostPlatform.system}.baku;
    };
}
