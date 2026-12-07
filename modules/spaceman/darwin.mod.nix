{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.spaceman;
  flake.darwinModules.spaceman =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      launchd.user.envVariables.SPACEMAN_DISABLE_UPDATES = "1";

      environment.systemPackages = singleton self.packages.${pkgs.stdenv.hostPlatform.system}.spaceman;
    };
}
