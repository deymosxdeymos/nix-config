{ self, ... }:
{
  flake.nixosModules.default = self.nixosModules.broxy;
  flake.nixosModules.broxy =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
      inherit (lib.meta) getExe;
      inherit (lib.modules) mkForce;

      prepare = pkgs.writeShellApplication {
        name = "broxy-prepare";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.openssl
        ];
        text = /* bash */ ''
          set -euo pipefail

          share_dir="$HOME/.local/share/broxy"
          telemetry_dir="$HOME/.local/state/broxy/telemetry"
          logs_dir="$HOME/.local/state/broxy/logs"
          env_file="$share_dir/env"

          umask 077
          mkdir --parents "$share_dir" "$telemetry_dir" "$logs_dir"
          chmod 0700 "$share_dir"

          if [ ! -f "$env_file" ]; then
            api_key="brx_$(openssl rand -hex 32)"
            printf 'BROXY_API_KEY=%s\n' "$api_key" >"$env_file.tmp"
            chmod 0600 "$env_file.tmp"
            mv --force "$env_file.tmp" "$env_file"
          fi
        '';
      };
    in
    {
      systemd.user.services.broxy = {
        description = "Broxy Antigravity ACP OpenAI-compatible proxy server";
        wantedBy = singleton "default.target";
        after = singleton "network-online.target";

        unitConfig = {
          StartLimitIntervalSec = 300;
          StartLimitBurst = 5;
        };

        environment = {
          AGY_CLI_DISABLE_AUTO_UPDATE = "true";
          AGY_CLI_FORCE_FILE_TOKEN_STORAGE = "1";
          BROXY_ALLOW_OAUTH_PROXY_ACKNOWLEDGED = "1";
          BROXY_APP_DATA_DIR = "antigravity-cli";
          BROXY_AUTH_METHOD = "oauth-personal";
          BROXY_GEMINI_HOME = "/home/deymos/.local/share/cliproxyapi/agy-accounts/team";
          BROXY_HOST = "127.0.0.1";
          BROXY_PORT = "8318";
          BROXY_STATE_DIR = "/home/deymos/.local/state/broxy";
          BROXY_TELEMETRY_DIR = "/home/deymos/.local/state/broxy/telemetry";
          HOME = "%h";
          PATH = mkForce "/run/wrappers/bin:/etc/profiles/per-user/%u/bin:/run/current-system/sw/bin:%h/.local/bin:${pkgs.antigravity-cli}/bin:${pkgs.sqlite}/bin:${pkgs.coreutils}/bin:${pkgs.systemd}/bin";
          SSL_CERT_FILE = "/etc/ssl/certs/ca-certificates.crt";
          XDG_CACHE_HOME = "%h/.cache";
          XDG_CONFIG_HOME = "%h/.config";
          XDG_DATA_HOME = "%h/.local/share";
          XDG_STATE_HOME = "%h/.local/state";
        };

        serviceConfig = {
          WorkingDirectory = "%h";
          EnvironmentFile = "%h/.local/share/broxy/env";
          ExecStartPre = getExe prepare;
          ExecStart = "%h/.local/bin/broxy serve";
          MemoryHigh = "1500M";
          MemoryMax = "2400M";
          MemorySwapMax = "256M";
          TasksMax = 512;
          CPUWeight = 50;
          OOMScoreAdjust = 100;
          KillMode = "control-group";
          TimeoutStopSec = 30;
          Restart = "always";
          RestartSec = 5;
        };
      };

      systemd.tmpfiles.rules = [
        "e /run/user/1000/broxy - - - 1d"
        "e /home/deymos/.local/state/broxy/logs - - - 7d"
      ];
    };
}