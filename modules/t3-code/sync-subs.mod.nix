{ self, ... }:
{
  flake.homeModules.default = self.homeModules.kyoto-sync-subs;
  flake.homeModules.kyoto-sync-subs =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      packages = singleton self.packages.${pkgs.stdenv.hostPlatform.system}.kyoto-sync-subs;
    };
}