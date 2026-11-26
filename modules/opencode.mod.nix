{ self, ... }:
{
  flake.homeModules.default = self.homeModules.opencode;
  flake.homeModules.opencode =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      packages = singleton pkgs.opencode;
    };
}
