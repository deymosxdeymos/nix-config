{ self, ... }:
{
  flake.homeModules.default = self.homeModules.kyoto-sync-subs;
  flake.homeModules.kyoto-sync-subs =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) optionals singleton;

      kyotoSyncSubs = pkgs.writeShellApplication {
        name = "kyoto-sync-subs";
        excludeShellChecks = singleton "SC2029";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.jq
          pkgs.openssh
          pkgs.python3
        ];
        text = /* bash */ ''
          set -euo pipefail

          host="kyoto"
          dry_run=false
          only="claude,codex,antigravity,opencode,mistral,settings"

          usage() {
            cat <<'EOF'
          Usage: kyoto-sync-subs [--dry-run] [--only <csv>] [--help]

          Providers: claude,codex,antigravity,opencode,mistral,settings
          EOF
          }

          while [ "$#" -gt 0 ]; do
            case "$1" in
              --dry-run)
                dry_run=true
                shift
                ;;
              --only)
                if [ "$#" -lt 2 ]; then
                  printf 'missing value for --only\n' >&2
                  exit 2
                fi
                only="$2"
                shift 2
                ;;
              --only=*)
                only="''${1#--only=}"
                shift
                ;;
              --help)
                usage
                exit 0
                ;;
              *)
                printf 'unknown argument: %s\n' "$1" >&2
                usage >&2
                exit 2
                ;;
            esac
          done

          want() {
            case ",$only," in
              *,"$1",*) return 0 ;;
              *) return 1 ;;
            esac
          }

          ssh_opts=(
            -o "HostKeyAlias=kyoto"
            -o "BatchMode=yes"
            -o "ConnectTimeout=5"
          )

          remote_home="$(ssh "''${ssh_opts[@]}" "$host" 'sh -c "printf %s \"\$HOME\""')"
          printf 'preflight: %s home=%s dry_run=%s\n' "$host" "$remote_home" "$dry_run"

          synced_any=false

          if want claude; then
            for rel_dir in ".config/claude-code" ".config/claude-code-personal"; do
              hash="$(printf '%s' "$HOME/$rel_dir" | sha256sum | cut --characters=1-8)"
              service="Claude Code-credentials-$hash"
              if /usr/bin/security find-generic-password -s "$service" -a "$USER" >/dev/null 2>&1; then
                printf 'claude: %s -> %s:~/%s/.credentials.json (keychain %s)\n' "$rel_dir" "$host" "$rel_dir" "$service"
                if [ "$dry_run" = false ]; then
                  /usr/bin/security find-generic-password -s "$service" -a "$USER" -w \
                    | ssh "''${ssh_opts[@]}" "$host" "sh -c 'umask 077; dir=\"\$HOME/\$1\"; mkdir --parents \"\$dir\" && cat > \"\$dir/.credentials.json.tmp\" && mv --force \"\$dir/.credentials.json.tmp\" \"\$dir/.credentials.json\"' _ \"$rel_dir\""
                  synced_any=true
                fi
              else
                printf 'claude: skip %s (missing keychain %s)\n' "$rel_dir" "$service"
              fi
            done
            printf 'warning: Claude OAuth refresh tokens rotate; concurrent refreshes on air and kyoto can invalidate one host\n'
          fi

          if want codex; then
            src="$HOME/.config/codex/auth.json"
            if [ -f "$src" ]; then
              printf 'codex: %s -> %s:~/.config/codex/auth.json\n' "$src" "$host"
              if [ "$dry_run" = false ]; then
                ssh "''${ssh_opts[@]}" "$host" 'sh -c "umask 077; dir=\"\$HOME/.config/codex\"; mkdir --parents \"\$dir\" && cat > \"\$dir/auth.json.tmp\" && mv --force \"\$dir/auth.json.tmp\" \"\$dir/auth.json\""' <"$src"
                synced_any=true
              fi
            else
              printf 'codex: skip %s (missing)\n' "$src"
            fi
            printf 'warning: Codex OAuth refresh tokens rotate; concurrent refreshes on air and kyoto can invalidate one host\n'
          fi

          if want antigravity; then
            for instance_id in "antigravity" "antigravity_antigravity_personal" "antigravity_2"; do
              hash="$(printf '%s' "$instance_id" | sha256sum | cut --delimiter=' ' --fields=1)"
              rel_dir=".t3/userdata/providers/antigravity/$hash/antigravity-acp"
              for filename in "antigravity-oauth-token" "settings.json"; do
                src="$HOME/$rel_dir/$filename"
                if [ -f "$src" ]; then
                  printf 'antigravity: %s (%s) -> %s:~/%s/%s\n' "$instance_id" "$filename" "$host" "$rel_dir" "$filename"
                  if [ "$dry_run" = false ]; then
                    ssh "''${ssh_opts[@]}" "$host" "sh -c 'umask 077; dir=\"\$HOME/\$1\"; mkdir --parents \"\$dir\" && cat > \"\$dir/\$2.tmp\" && mv --force \"\$dir/\$2.tmp\" \"\$dir/\$2\"' _ \"$rel_dir\" \"$filename\"" <"$src"
                    synced_any=true
                  fi
                else
                  printf 'antigravity: skip %s (%s missing)\n' "$instance_id" "$filename"
                fi
              done
            done
          fi

          if want opencode; then
            src_db="$HOME/.local/share/opencode/opencode.db"
            if [ -f "$src_db" ]; then
              if [ "$dry_run" = true ]; then
                row_count="$(
                  python3 - "$src_db" <<'PY'
          import sqlite3, sys
          conn = sqlite3.connect(f"file:{sys.argv[1]}?mode=ro", uri=True)
          try:
              exists = conn.execute("SELECT 1 FROM sqlite_master WHERE type='table' AND name='credential'").fetchone()
              print(conn.execute("SELECT count(*) FROM credential").fetchone()[0] if exists else 0)
          finally:
              conn.close()
          PY
                )"
                printf 'opencode: %s (%s credential rows) -> %s:~/.local/share/opencode/opencode.db\n' "$src_db" "$row_count" "$host"
              else
                printf 'opencode: upserting credential rows -> %s:~/.local/share/opencode/opencode.db\n' "$host"
                remote_b64="$(
                  base64 --wrap=0 <<'PY'
          import json
          import os
          import sqlite3
          import sys

          path = os.path.expanduser("~/.local/share/opencode/opencode.db")
          rows = json.load(sys.stdin)
          if not os.path.exists(path):
              sys.stderr.write("opencode: skip remote db missing\n")
              sys.exit(0)
          conn = sqlite3.connect(path)
          try:
              exists = conn.execute(
                  "SELECT 1 FROM sqlite_master WHERE type = ? AND name = ?",
                  ("table", "credential"),
              ).fetchone()
              if not exists:
                  sys.stderr.write("opencode: skip remote credential table missing\n")
                  sys.exit(0)
              conn.executemany(
                  "INSERT OR REPLACE INTO credential (id, integration_id, label, value, connector_id, method_id, active, time_created, time_updated) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
                  rows,
              )
              conn.commit()
              print(f"opencode: upserted {len(rows)} rows")
          finally:
              conn.close()
          PY
                )"
                python3 - "$src_db" <<'PY' | ssh "''${ssh_opts[@]}" "$host" "python3 -c 'import base64; exec(base64.b64decode(\"$remote_b64\"))'"
          import json
          import sqlite3
          import sys

          conn = sqlite3.connect(f"file:{sys.argv[1]}?mode=ro", uri=True)
          try:
              rows = conn.execute(
                  "SELECT id, integration_id, label, value, connector_id, method_id, active, time_created, time_updated FROM credential"
              ).fetchall()
              sys.stdout.write(json.dumps(rows))
          finally:
              conn.close()
          PY
                synced_any=true
              fi
            else
              printf 'opencode: skip %s (missing)\n' "$src_db"
            fi
          fi

          if want mistral; then
            if /usr/bin/security find-generic-password -s "ai.mistral.vibe" -a "MISTRAL_API_KEY" >/dev/null 2>&1; then
              printf 'mistral: keychain ai.mistral.vibe/MISTRAL_API_KEY -> %s:~/.t3/service.env\n' "$host"
              if [ "$dry_run" = false ]; then
                /usr/bin/security find-generic-password -s "ai.mistral.vibe" -a "MISTRAL_API_KEY" -w \
                  | ssh "''${ssh_opts[@]}" "$host" 'sh -c "umask 077; dir=\"\$HOME/.t3\"; path=\"\$dir/service.env\"; tmp=\"\$path.tmp\"; mkdir --parents \"\$dir\"; val=\"\$(cat)\"; if [ -f \"\$path\" ]; then grep --invert-match \"^MISTRAL_API_KEY=\" \"\$path\" > \"\$tmp\" || true; else : > \"\$tmp\"; fi; printf \"MISTRAL_API_KEY=%s\n\" \"\$val\" >> \"\$tmp\"; mv --force \"\$tmp\" \"\$path\""'
                synced_any=true
              fi
            else
              printf 'mistral: skip (missing keychain ai.mistral.vibe/MISTRAL_API_KEY)\n'
            fi
          fi

          if want settings; then
            src_settings="$HOME/.t3/userdata/settings.json"
            if [ -f "$src_settings" ]; then
              printf 'settings: %s (.providerInstances rewritten %s/ -> %s/) -> %s:~/.t3/userdata/settings.json\n' "$src_settings" "$HOME" "$remote_home" "$host"
              if [ "$dry_run" = false ]; then
                jq --arg from "$HOME/" --arg to "$remote_home/" '{ providerInstances: (.providerInstances // {}) } | walk(if type == "string" then gsub($from; $to) else . end) | .providerInstances' "$src_settings" \
                  | ssh "''${ssh_opts[@]}" "$host" 'sh -c "umask 077; path=\"\$HOME/.t3/userdata/settings.json\"; mkdir --parents \"\$HOME/.t3/userdata\"; tmp=\"\$path.tmp\"; if [ -f \"\$path\" ]; then jq --slurp \".[0] * { providerInstances: ((.[0].providerInstances // {}) + .[1]) }\" \"\$path\" - > \"\$tmp\"; else jq \"{ providerInstances: . }\" - > \"\$tmp\"; fi && mv --force \"\$tmp\" \"\$path\""'
                synced_any=true
              fi
            else
              printf 'settings: skip %s (missing)\n' "$src_settings"
            fi
          fi

          if [ "$dry_run" = true ]; then
            printf 'dry-run complete; no changes written to %s\n' "$host"
          elif [ "$synced_any" = true ]; then
            if ssh "''${ssh_opts[@]}" "$host" 'sh -c "systemctl --user is-active --quiet t3code"'; then
              printf 'restarting t3code on %s\n' "$host"
              ssh "''${ssh_opts[@]}" "$host" 'sh -c "systemctl --user restart t3code && systemctl --user is-active t3code"'
            else
              printf 't3code is not active on %s; skipping restart\n' "$host"
            fi
          fi
        '';
      };
    in
    {
      packages = optionals pkgs.stdenv.hostPlatform.isDarwin <| singleton kyotoSyncSubs;
    };
}
