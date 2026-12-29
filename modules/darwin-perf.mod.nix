{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.darwin-perf;
  flake.darwinModules.darwin-perf =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib.strings) concatMapStringsSep escapeShellArg;

      home = config.users.users.${config.system.primaryUser}.home;

      spotlightExclusions = [
        "${home}/Developer"
        "${home}/.t3"
        "${home}/.cache"
        "${home}/.bun"
        "${home}/.npm"
        "${home}/.claude"
        "${home}/.vibe"
        "${home}/.capy"
        "${home}/.local/share"
        "${home}/.config/claude-code"
        "${home}/.config/codex"
      ];

      spotlightExclusionScript = pkgs.writeShellScript "configure-spotlight-exclusions" /* bash */ ''
        set -euo pipefail

        plist="/System/Volumes/Data/.Spotlight-V100/VolumeConfiguration.plist"

        if [[ ! -r "$plist" || ! -w "$plist" ]]; then
          echo "skipping spotlight exclusions: full disk access required to modify $plist"
          exit 0
        fi

        if ! /usr/libexec/PlistBuddy -c "Print :Exclusions" "$plist" >/dev/null 2>&1; then
          /usr/libexec/PlistBuddy -c "Add :Exclusions array" "$plist"
        fi

        existing="$(/usr/libexec/PlistBuddy -c "Print :Exclusions" "$plist" 2>/dev/null || true)"
        changed=0

        for path in ${concatMapStringsSep " " escapeShellArg spotlightExclusions}; do
          if ! printf '%s\n' "$existing" | /usr/bin/grep --fixed-strings --line-regexp --quiet "    $path"; then
            /usr/libexec/PlistBuddy -c "Add :Exclusions: string $path" "$plist"
            changed=1
          fi
        done

        if [[ "$changed" -eq 1 ]]; then
          echo "updated spotlight exclusions in $plist"
        fi
      '';
    in
    {
      launchd.daemons.limit-maxfiles.serviceConfig = {
        ProgramArguments = [
          "/bin/launchctl"
          "limit"
          "maxfiles"
          "65536"
          "524288"
        ];
        RunAtLoad = true;
      };

      system.defaults.CustomUserPreferences."com.apple.lookup.shared".LookupSuggestionsDisabled = true;

      system.defaults.CustomUserPreferences."com.apple.Spotlight".orderedItems = [
        {
          enabled = true;
          name = "APPLICATIONS";
        }
        {
          enabled = true;
          name = "SYSTEM_PREFS";
        }
        {
          enabled = true;
          name = "DIRECTORIES";
        }
        {
          enabled = true;
          name = "DOCUMENTS";
        }
        {
          enabled = true;
          name = "PDF";
        }
        {
          enabled = true;
          name = "IMAGES";
        }
        {
          enabled = true;
          name = "PRESENTATIONS";
        }
        {
          enabled = true;
          name = "SPREADSHEETS";
        }
        {
          enabled = false;
          name = "SOURCE";
        }
        {
          enabled = false;
          name = "MENU_SPOTLIGHT_SUGGESTIONS";
        }
        {
          enabled = false;
          name = "MENU_WEBSEARCH";
        }
        {
          enabled = false;
          name = "MENU_CONVERSION";
        }
        {
          enabled = false;
          name = "MENU_EXPRESSION";
        }
        {
          enabled = false;
          name = "MENU_DEFINITION";
        }
        {
          enabled = false;
          name = "MENU_OTHER";
        }
        {
          enabled = false;
          name = "TIPS";
        }
      ];

      system.activationScripts.postActivation.text = /* bash */ ''
        /bin/launchctl limit maxfiles 65536 524288 || true
        ${spotlightExclusionScript}
      '';
    };
}
