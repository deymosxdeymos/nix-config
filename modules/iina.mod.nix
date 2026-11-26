{ self, ... }:
{
  flake.darwinModules.default = self.darwinModules.iina;
  flake.darwinModules.iina =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (lib.lists) singleton;
      inherit (lib.meta) getExe;
      inherit (lib.strings) concatMapStrings;

      bundleIdentifier = "com.colliderli.iina";
    in
    {
      environment.systemPackages = singleton pkgs.iina;

      system.defaults.CustomUserPreferences.${bundleIdentifier} = {
        SUEnableAutomaticChecks = false;
        SUAutomaticallyUpdate = false;
        SUSendProfileInfo = false;
      };

      system.activationScripts.postActivation.text = "${pkgs.writers.writeNu "set-iina-default.nu" /* nu */ ''
        print "setting iina as default video player..."

        let user = r###'${config.system.primaryUser}'###
        let uid = sys users | where name == $user | get 0.id

        (^/bin/launchctl asuser $uid /usr/bin/sudo
          --set-home
          --user $user
          --
          ${getExe pkgs.duti}
          ${
            pkgs.writeText "iina.duti"
            <| concatMapStrings (type: "${bundleIdentifier} ${type} all\n") [
              ".3gp"
              ".avi"
              ".flv"
              ".m2ts"
              ".m4v"
              ".mkv"
              ".mov"
              ".mp4"
              ".mpeg"
              ".mpg"
              ".webm"
              ".wmv"
              "org.xiph.ogv"
            ]
          })
      ''}";
    };
}
