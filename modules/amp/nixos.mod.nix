{ self, ... }:
{
  flake.nixosModules.default = self.nixosModules.amp;
  flake.nixosModules.amp =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
      inherit (lib.meta) getExe;
      inherit (lib.modules) mkForce;

      ampCli = pkgs.amp-cli.overrideAttrs (old: {
        version = "0.0.1797854438-gacdabd";

        src =
          {
            x86_64-linux = pkgs.fetchurl {
              url = "https://static.ampcode.com/cli/0.0.1797854438-gacdabd/amp-linux-x64.gz";
              hash = "sha256-d80nMw/HAC58+JbmIfVwrr8dXSlm0gb6ozCjVC9GT40=";
            };
          }
          .${pkgs.stdenv.hostPlatform.system};

        postInstall = old.postInstall or "";
      });

      dispatch = pkgs.writeShellApplication {
        name = "amp-orb-dispatch";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.docker
        ];
        text = /* bash */ ''
          set -euo pipefail

          case "$ORB_OPERATION" in
            spawn)
              image="$ORB_IMAGE"
              if [ -n "''${ORB_SNAPSHOT_ID-}" ] && docker image inspect "$ORB_SNAPSHOT_ID" >/dev/null 2>&1; then
                image="$ORB_SNAPSHOT_ID"
              fi

              if docker container inspect "$ORB_ID" >/dev/null 2>&1; then
                docker start "$ORB_ID" >/dev/null
              else
                docker run \
                  --init \
                  --detach \
                  --shm-size=1g \
                  --cpus 4 \
                  --memory 6g \
                  --label amp.orb=true \
                  --name "$ORB_ID" \
                  "$image" \
                  sleep infinity >/dev/null
              fi

              exec_args=(--detach --env ORB_TOKEN)
              if [ -n "''${AMP_URL-}" ]; then
                exec_args+=(--env AMP_URL)
              fi
              docker exec "''${exec_args[@]}" "$ORB_ID" amp orb bootstrap
              ;;
            pause)
              if docker container inspect "$ORB_ID" >/dev/null 2>&1; then
                docker stop "$ORB_ID" >/dev/null
                if [ -n "''${ORB_SNAPSHOT_ID-}" ]; then
                  docker commit --change 'LABEL amp.orb=true' "$ORB_ID" "$ORB_SNAPSHOT_ID" >/dev/null
                fi
              fi
              ;;
            delete)
              if docker container inspect "$ORB_ID" >/dev/null 2>&1; then
                docker rm --force "$ORB_ID" >/dev/null
              fi
              ;;
            *)
              printf 'unknown ORB_OPERATION: %s\n' "$ORB_OPERATION" >&2
              exit 1
              ;;
          esac
        '';
      };

      userEnvironment = {
        AMP_SKIP_UPDATE_CHECK = "1";
        HOME = "%h";
        PATH = mkForce "/run/wrappers/bin:/etc/profiles/per-user/%u/bin:/run/current-system/sw/bin:%h/.local/bin:${pkgs.systemd}/bin:${ampCli}/bin";
        XDG_CACHE_HOME = "%h/.cache";
        XDG_CONFIG_HOME = "%h/.config";
        XDG_DATA_HOME = "%h/.local/share";
        XDG_STATE_HOME = "%h/.local/state";
      };
    in
    {
      nixpkgs.allowedUnfreePackages = singleton "amp-cli";

      environment.systemPackages = [
        ampCli
        dispatch
        pkgs.tmux
      ];

      systemd.user.services.amp-runner = {
        description = "Amp remote runner";
        wantedBy = singleton "default.target";
        after = singleton "network-online.target";

        unitConfig = {
          ConditionPathExists = "%h/.local/share/amp/secrets.json";
          StartLimitIntervalSec = 300;
          StartLimitBurst = 5;
        };

        environment = userEnvironment;

        serviceConfig = {
          WorkingDirectory = "%h/Developer";
          ExecStart = "${getExe ampCli} --no-tui --runner-id kyoto --remote-control-terminal --remote-control-portals --amp-env";
          OOMScoreAdjust = -500;
          Restart = "on-failure";
          RestartSec = 5;
        };
      };

      systemd.user.services.amp-orb-provider = {
        description = "Amp self-hosted orb provider";
        wantedBy = singleton "default.target";
        after = singleton "network-online.target";

        unitConfig = {
          ConditionPathExists = "%h/.config/amp/orb-provider.env";
          StartLimitIntervalSec = 300;
          StartLimitBurst = 5;
        };

        environment = userEnvironment;

        serviceConfig = {
          EnvironmentFile = "-%h/.config/amp/orb-provider.env";
          WorkingDirectory = "%h";
          ExecStart = "${getExe ampCli} orb provider ${getExe dispatch}";
          OOMScoreAdjust = -500;
          Restart = "on-failure";
          RestartSec = 5;
        };
      };
    };
}
