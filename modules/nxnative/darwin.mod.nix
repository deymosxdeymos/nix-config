{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.nxnative;
  flake.darwinModules.nxnative =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.systemPackages = singleton self.packages.${pkgs.stdenv.hostPlatform.system}.nxnative;
    };
}
