{ self, ... }:
{
  flake.nixosModules.default = self.nixosModules.torrential;
  flake.nixosModules.torrential =
    { lib, pkgs, ... }:
    let
      inherit (lib.lists) singleton;
      inherit (lib.meta) getExe;
      inherit (lib.modules) mkForce;

      torrential = self.packages.${pkgs.stdenv.hostPlatform.system}.torrential;
    in
    {
      environment.systemPackages = singleton torrential;

      systemd.user.services.torrential = {
        description = "torrential engine";
        wantedBy = singleton "default.target";
        after = singleton "network-online.target";

        environment.PATH = mkForce "/run/wrappers/bin:/etc/profiles/per-user/%u/bin:/run/current-system/sw/bin:%h/.local/bin";

        serviceConfig = {
          ExecStart = "${getExe torrential} daemon run --service";
          MemoryHigh = "256M";
          MemoryMax = "512M";
          OOMScoreAdjust = 200;
          Restart = "on-failure";
          RestartSec = 5;
        };
      };
    };
}