{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.opencode-dev;
  flake.darwinModules.opencode-dev =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
    in
    {
      environment.systemPackages =
        singleton
          self.packages.${pkgs.stdenv.hostPlatform.system}.opencode-dev;

      system.defaults.CustomUserPreferences."ai.opencode.desktop.dev".DisableUpdates = true;
    };
}
