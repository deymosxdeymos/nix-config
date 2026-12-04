{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.opencode-rune;
  flake.darwinModules.opencode-rune =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.systemPackages =
        singleton
          self.packages.${pkgs.stdenv.hostPlatform.system}.opencode-rune;

      system.defaults.CustomUserPreferences."anomaly.opencode-rune".DisableUpdates = true;
    };
}
