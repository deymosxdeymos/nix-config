{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.ghostty;
  flake.darwinModules.ghostty =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.systemPackages = singleton pkgs.ghostty-bin;
    };

  flake.homeModules.default = self.homeModules.ghostty;
  flake.homeModules.ghostty =
    { lib, ... }:
    let
      inherit (lib.generators) mkKeyValueDefault toKeyValue;
    in
    {
      xdg.config.files."ghostty/config".generator = toKeyValue {
        mkKeyValue = mkKeyValueDefault { } " = ";
        listsAsDuplicateKeys = true;
      };
      xdg.config.files."ghostty/config".value = {
        scrollback-limit = 100 * 1024 * 1024;

        mouse-hide-while-typing = true;

        auto-update = "off";
      };
    };
}
