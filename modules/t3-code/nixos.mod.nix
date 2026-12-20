{ self, ... }:
{
  flake.nixosModules.default = self.nixosModules.t3-code;
  flake.nixosModules.t3-code =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.systemPackages = singleton pkgs.t3code;
    };
}
