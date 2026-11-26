{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.amp;
  flake.darwinModules.amp =
    { lib, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      nixpkgs.allowedUnfreePackages = singleton "amp-cli";
    };

  flake.homeModules.default = self.homeModules.amp;
  flake.homeModules.amp =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      packages = singleton pkgs.amp-cli;
    };
}
