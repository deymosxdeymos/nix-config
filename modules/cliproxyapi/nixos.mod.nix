{ self, ... }:
{
  flake.nixosModules.default = self.nixosModules.cliproxyapi;
  flake.nixosModules.cliproxyapi =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
      inherit (lib.meta) getExe;
      inherit (lib.modules) mkForce;

      cliproxyapi = self.packages.${pkgs.stdenv.hostPlatform.system}.cliproxyapi;
      cliproxyAntigravity = self.packages.${pkgs.stdenv.hostPlatform.system}.cliproxy-antigravity;
      cpaMistralVibe = self.packages.${pkgs.stdenv.hostPlatform.system}.cpa-mistral-vibe;

      prepare = pkgs.writeShellApplication {
        name = "cliproxyapi-prepare";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.openssl
          pkgs.yq-go
        ];
        text = /* bash */ ''
          set -euo pipefail

          state_dir="$HOME/.local/share/cliproxyapi"
          auth_dir="$state_dir/auths"
          workdir="$state_dir/workdir"
          plugin_dir="$state_dir/plugins"
          config_file="$state_dir/config.yaml"
          antigravity_plugin_src="${cliproxyAntigravity}/lib/cliproxyapi/plugins/cliproxy-antigravity.so"
          antigravity_plugin_dst="$plugin_dir/cliproxy-antigravity.so"
          mistral_plugin_src="${cpaMistralVibe}/lib/cliproxyapi/plugins/cpa-mistral-vibe.so"
          mistral_plugin_dst="$plugin_dir/cpa-mistral-vibe.so"

          umask 077
          mkdir --parents "$auth_dir" "$workdir" "$plugin_dir"
          chmod 0700 "$auth_dir"

          install --mode=0644 "$antigravity_plugin_src" "$antigravity_plugin_dst.tmp"
          mv --force "$antigravity_plugin_dst.tmp" "$antigravity_plugin_dst"

          install --mode=0644 "$mistral_plugin_src" "$mistral_plugin_dst.tmp"
          mv --force "$mistral_plugin_dst.tmp" "$mistral_plugin_dst"

          if [ ! -f "$config_file" ]; then
            api_key="sk-cpa-$(openssl rand -hex 24)"
            mgmt_secret="cpa-mgmt-$(openssl rand -hex 20)"
            printf '%s\n' "$mgmt_secret" >"$state_dir/management-key.txt.tmp"
            chmod 0600 "$state_dir/management-key.txt.tmp"
            mv --force "$state_dir/management-key.txt.tmp" "$state_dir/management-key.txt"
            cat >"$config_file.tmp" <<EOF
          config-version: 8

          server:
            host: "0.0.0.0"
            port: 8317

          management:
            allow-remote: true
            secret-key: "$mgmt_secret"
            disable-control-panel: false

          access:
            api-keys:
              - "$api_key"

          routing:
            strategy: "fill-first"
            session-affinity: false
            retry:
              request-retry: 3
              max-retry-credentials: 0
              max-retry-interval: 30

          oauth:
            auth-dir: "$auth_dir"

          plugins:
            enabled: true
            dir: "$plugin_dir"
            configs:
              cliproxy-antigravity:
                enabled: true
                binary_path: "/run/current-system/sw/bin/agy"
                workdir: "$workdir"
                mode: "acp"
                limits_tracking: true
                enforce_limits: true
              cpa-mistral-vibe:
                enabled: true
                config-path: "$config_file"
          EOF
            chmod 0600 "$config_file.tmp"
            mv --force "$config_file.tmp" "$config_file"
          elif ! yq --exit-status '(.plugins.configs."cpa-mistral-vibe" | has("enabled")) and (.plugins.configs."cpa-mistral-vibe" | has("config-path"))' "$config_file" >/dev/null 2>&1; then
            cp --preserve=mode "$config_file" "$config_file.tmp"
            CONFIG_FILE="$config_file" yq --inplace '
              .plugins.configs."cpa-mistral-vibe" = ({"enabled": true, "config-path": strenv(CONFIG_FILE)} * (.plugins.configs."cpa-mistral-vibe" // {}))
            ' "$config_file.tmp"
            chmod 0600 "$config_file.tmp"
            mv --force "$config_file.tmp" "$config_file"
          fi
        '';
      };
    in
    {
      environment.systemPackages = singleton cliproxyapi;

      systemd.user.services.cliproxyapi = {
        description = "CLIProxyAPI proxy server with dynamic plugins";
        wantedBy = singleton "default.target";
        after = singleton "network-online.target";

        unitConfig = {
          StartLimitIntervalSec = 300;
          StartLimitBurst = 5;
        };

        environment = {
          AGY_CLI_FORCE_FILE_TOKEN_STORAGE = "1";
          HOME = "%h";
          PATH = mkForce "/run/wrappers/bin:/etc/profiles/per-user/%u/bin:/run/current-system/sw/bin:%h/.local/bin:${pkgs.antigravity-cli}/bin";
          XDG_CACHE_HOME = "%h/.cache";
          XDG_CONFIG_HOME = "%h/.config";
          XDG_DATA_HOME = "%h/.local/share";
          XDG_STATE_HOME = "%h/.local/state";
        };

        serviceConfig = {
          WorkingDirectory = "%h";
          ExecStartPre = getExe prepare;
          ExecStart = "${getExe cliproxyapi} --config %h/.local/share/cliproxyapi/config.yaml";
          MemoryHigh = "5G";
          MemoryMax = "6.5G";
          MemorySwapMax = "2G";
          OOMScoreAdjust = -500;
          Restart = "always";
          RestartSec = 5;
        };
      };

      systemd.tmpfiles.rules = [
        "e /home/deymos/.local/share/cliproxyapi/agy-accounts/*/.gemini/antigravity-cli/brain - - - 7d"
        "e /home/deymos/.local/share/cliproxyapi/auths/logs - - - 7d"
      ];
    };
}
