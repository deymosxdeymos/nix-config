{ self, ... }:
{
  flake.nixosModules.default = self.nixosModules.capy-dock;
  flake.nixosModules.capy-dock =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
      inherit (lib.meta) getExe;
      inherit (lib.modules) mkForce;

      capyDock = self.packages.${pkgs.stdenv.hostPlatform.system}.capy-dock;
    in
    {
      environment.systemPackages = singleton capyDock;

      systemd.user.services.capy-dock = {
        description = "Capy Dock headless device daemon";
        wantedBy = singleton "default.target";
        after = singleton "network-online.target";

        unitConfig = {
          StartLimitIntervalSec = 300;
          StartLimitBurst = 5;
        };

        environment = {
          HOME = "%h";
          PATH = mkForce "/run/wrappers/bin:/etc/profiles/per-user/%u/bin:/run/current-system/sw/bin:%h/.local/bin:${pkgs.systemd}/bin:${capyDock}/bin";
          XDG_CACHE_HOME = "%h/.cache";
          XDG_CONFIG_HOME = "%h/.config";
          XDG_DATA_HOME = "%h/.local/share";
          XDG_STATE_HOME = "%h/.local/state";
        };

        serviceConfig = {
          WorkingDirectory = "%h/Developer";
          ExecStart = "${getExe capyDock} dock --dir %h/Developer/gamgen";
          OOMPolicy = "continue";
          OOMScoreAdjust = 0;
          Restart = "always";
          RestartSec = 5;
        };
      };
    };
}