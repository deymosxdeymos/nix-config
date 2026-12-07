{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.t3-code;
  flake.darwinModules.t3-code =
    { config, lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
      inherit (lib.meta) getExe;
    in
    {
      homebrew.casks = singleton "t3-code@nightly";

      launchd.user.envVariables.AGY_CLI_FORCE_FILE_TOKEN_STORAGE = "1";

      launchd.user.agents.t3-code-icon.serviceConfig = {
        ProgramArguments = [
          (getExe self.packages.${pkgs.stdenv.hostPlatform.system}.set-app-icon)
          "/Applications/T3 Code (Nightly).app"
          "${./mumu.png}"
          "${config.users.users.${config.system.primaryUser}.home}/Library/Application Support/nix-app-icons/t3-code"
        ];
        RunAtLoad = true;
        StartInterval = 60;
        ProcessType = "Background";
        StandardErrorPath = "${config.users.users.${config.system.primaryUser}.home}/Library/Logs/t3-code-icon.log";
      };
    };
}
