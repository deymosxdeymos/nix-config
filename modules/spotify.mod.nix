{ inputs, self, ... }:
{
  flake.darwinModules.default = self.darwinModules.spotify;
  flake.darwinModules.spotify =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;

      spicePkgs = inputs.spicetify.legacyPackages.${pkgs.stdenv.hostPlatform.system};
    in
    {
      imports = singleton inputs.spicetify.darwinModules.spicetify;

      nixpkgs.allowedUnfreePackages = singleton "spotify";

      programs.spicetify = {
        enable = true;

        spotifyPackage = pkgs.spotify.overrideAttrs (old: {
          postFixup = old.postFixup or "" + /* bash */ ''
            /usr/bin/codesign --force --deep --sign - "$out/Applications/Spotify.app"
          '';
        });

        enabledExtensions = with spicePkgs.extensions; [
          adblockify
          copyToClipboard
          fullAlbumDate
          hidePodcasts
          history
          keyboardShortcut
          playNext
          playlistIcons
          showQueueDuration
          shuffle
          songStats
          spicyLyrics
          trashbin
          volumePercentage
        ];

        enabledCustomApps = with spicePkgs.apps; [
          newReleases
        ];
      };

      system.activationScripts.postActivation.text = /* bash */ ''
        /usr/sbin/chown -R root:admin "/Applications/Nix Apps/Spotify.app"
        /bin/chmod -R a-w "/Applications/Nix Apps/Spotify.app"
      '';
    };
}
