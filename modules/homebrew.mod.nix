{ inputs, self, ... }:
{
  flake.darwinModules.default = self.darwinModules.homebrew;
  flake.darwinModules.homebrew =
    { config, lib, ... }:
    let
      inherit (lib.attrsets) attrNames;
      inherit (lib.lists) singleton;
    in
    {
      imports = singleton inputs.homebrew.darwinModules.nix-homebrew;

      homebrew.enable = true;

      homebrew.taps = attrNames config.nix-homebrew.taps;

      homebrew.onActivation.autoUpdate = false;
      homebrew.onActivation.upgrade = true;
      homebrew.onActivation.cleanup = "none";

      homebrew.casks = [
        "altserver"
        "claude-code@latest"
        "google-gemini"
        "raycast"
        "shottr"
        "tailscale-app"
      ];

      nix-homebrew = {
        enable = true;

        user = config.system.primaryUser;

        autoMigrate = true;

        taps."homebrew/homebrew-core" = inputs.homebrew-core;
        taps."homebrew/homebrew-cask" = inputs.homebrew-cask;
        taps."anomalyco/homebrew-tap" = inputs.homebrew-anomalyco;

        mutableTaps = false;
      };
    };
}
