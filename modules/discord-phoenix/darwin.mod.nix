{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.discord-phoenix;
  flake.darwinModules.discord-phoenix =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib.lists) singleton;
      inherit (lib.strings) escapeShellArg;
    in
    {
      environment.systemPackages =
        singleton
          self.packages.${pkgs.stdenv.hostPlatform.system}.discord-phoenix;

      system.activationScripts.postActivation.text = /* bash */ ''
        /usr/bin/sudo --user=${escapeShellArg config.system.primaryUser} \
          /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
          -f "/Applications/Nix Apps/Discord Phoenix.app"
      '';
    };
}
