{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.bloodshot;
  flake.darwinModules.bloodshot =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.systemPackages = singleton self.packages.${pkgs.stdenv.hostPlatform.system}.bloodshot;
    };
}
