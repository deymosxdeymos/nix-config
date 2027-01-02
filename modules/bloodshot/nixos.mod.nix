{ self, ... }:
{
  flake.nixosModules.default = self.nixosModules.bloodshot;
  flake.nixosModules.bloodshot =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.systemPackages = singleton self.packages.${pkgs.stdenv.hostPlatform.system}.bloodshot;
    };
}
