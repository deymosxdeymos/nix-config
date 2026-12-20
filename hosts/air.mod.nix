{ lib, ... }:
let
  inherit (lib.lists) singleton;
in
{
  imports =
    singleton
    <| lib.systems.darwinSystem "air" {
      system.primaryUser = "deymos";
      users.users.deymos = {
        name = "deymos";
        home = "/Users/deymos";
      };
      home.users.deymos = { };

      determinateNix.distributedBuilds = true;
      determinateNix.buildMachines = singleton {
        hostName = "kyoto.tail8ece44.ts.net";
        protocol = "ssh-ng";
        system = "x86_64-linux";
        sshUser = "deymos";
        sshKey = "/Users/deymos/.ssh/id_ed25519";
        maxJobs = 12;
        speedFactor = 2;
        supportedFeatures = [
          "nixos-test"
          "benchmark"
          "big-parallel"
          "kvm"
        ];
        publicHostKey = "c3NoLWVkMjU1MTkgQUFBQUMzTnphQzFsWkRJMU5URTVBQUFBSVBoVGN4NXY4bUcyZ1A0Mlh2cURsaEEyMHVFcW5Qc1JlUmpacjUrUUlTbW4K";
      };

      nixpkgs.hostPlatform = "aarch64-darwin";
      system.stateVersion = 6;
    };
}
