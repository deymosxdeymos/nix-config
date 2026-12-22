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

      ampCli = pkgs.amp-cli.overrideAttrs (old: {
        version = "0.0.1797854438-gacdabd";

        src =
          {
            aarch64-darwin = pkgs.fetchurl {
              url = "https://static.ampcode.com/cli/0.0.1797854438-gacdabd/amp-darwin-arm64.gz";
              hash = "sha256-8+F/D1Mfa/NwqiDKag5uxL5TF8wemPgtQL49clGg5VE=";
            };
          }
          .${pkgs.stdenv.hostPlatform.system};

        postInstall = old.postInstall or "";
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
