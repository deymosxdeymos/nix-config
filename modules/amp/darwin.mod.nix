{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.amp;
  flake.darwinModules.amp =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib.lists) singleton;
      inherit (lib.strings) escapeShellArg;

      ampCli = pkgs.amp-cli.overrideAttrs (finalAttrs: _: {
        version = "0.0.1798732842-gfcbaad";

        src = pkgs.fetchurl {
          url = "https://static.ampcode.com/cli/${finalAttrs.version}/amp-darwin-arm64.gz";
          hash = "sha256-bof2lTqYPJ55kCTliN9KvEbLWTWod5ZEdGkfCBGwIz0=";
        };
      });
    in
    {
      nixpkgs.allowedUnfreePackages = [
        "amp-app"
        "amp-cli"
      ];

      environment.systemPackages = [
        self.packages.${pkgs.stdenv.hostPlatform.system}.amp-app
        ampCli
      ];

      system.defaults.CustomUserPreferences."com.ampcode.amp.macos" = {
        SUEnableAutomaticChecks = false;
        SUAutomaticallyUpdate = false;
      };

      system.activationScripts.postActivation.text = /* bash */ ''
        /usr/bin/sudo --user=${escapeShellArg config.system.primaryUser} \
          /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
          -f "/Applications/Nix Apps/Amp.app"
      '';
    };
}
