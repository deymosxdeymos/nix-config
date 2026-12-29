{ self, ... }:
{
  flake.nixosModules.default = self.nixosModules.t3-code;
  flake.nixosModules.t3-code =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
      inherit (lib.modules) mkForce;
    in
    {
      environment.systemPackages = singleton pkgs.cloudflared;

      systemd.slices.system.sliceConfig.MemoryLow = "512M";
      systemd.slices.user.sliceConfig.MemoryLow = "2G";

      systemd.services."user@".serviceConfig = {
        MemoryLow = "2G";
        OOMScoreAdjust = -900;
      };

      systemd.services.sshd.serviceConfig = {
        MemoryLow = "256M";
        OOMScoreAdjust = -900;
      };

      systemd.services.tailscaled.serviceConfig = {
        MemoryLow = "256M";
        OOMScoreAdjust = -900;
      };

      systemd.user.settings.Manager.DefaultOOMScoreAdjust = 200;

      systemd.user.slices.app.sliceConfig.MemoryLow = "1536M";

      systemd.user.services.t3code = {
        overrideStrategy = "asDropin";

        unitConfig = {
          StartLimitIntervalSec = 300;
          StartLimitBurst = 5;
        };

        environment = {
          AGY_CLI_FORCE_FILE_TOKEN_STORAGE = "1";
          CLAUDE_CONFIG_DIR = "%h/.config/claude-code";
          CODEX_HOME = "%h/.config/codex";
          PATH = mkForce "/run/wrappers/bin:/etc/profiles/per-user/%u/bin:/run/current-system/sw/bin:%h/.local/bin:${pkgs.systemd}/bin:${pkgs.antigravity-cli}/bin:${pkgs.cloudflared}/bin";
          T3_BOOT_SERVICE_UNIT = "t3code.service";
          T3CODE_HOME = "%h/.t3";
          T3CODE_HOST = "0.0.0.0";
          T3CODE_NO_BROWSER = "true";
          T3CODE_PORT = "3773";
          XDG_CACHE_HOME = "%h/.cache";
          XDG_CONFIG_HOME = "%h/.config";
          XDG_DATA_HOME = "%h/.local/share";
          XDG_STATE_HOME = "%h/.local/state";
        };

        serviceConfig = {
          CPUWeight = 1000;
          EnvironmentFile = "-%h/.t3/service.env";
          IOWeight = 1000;
          KillMode = "mixed";
          MemoryHigh = "3G";
          MemoryLow = "1536M";
          MemoryMax = "4.5G";
          OOMPolicy = "continue";
          OOMScoreAdjust = -900;
          Restart = "always";
          RestartSec = 5;
        };
      };

      systemd.tmpfiles.rules = singleton "e /home/deymos/.t3/userdata/logs - - - 14d";
    };
}
