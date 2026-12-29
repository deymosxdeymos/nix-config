{ lib, self, ... }:
let
  inherit (lib.lists) singleton;
in
{
  imports =
    singleton
    <| lib.systems.nixosSystem "kyoto" (
      { config, pkgs, ... }:
      {
        boot.loader.systemd-boot.enable = true;
        boot.loader.efi.canTouchEfiVariables = true;

        boot.initrd.availableKernelModules = [
          "nvme"
          "xhci_pci"
          "ahci"
          "usb_storage"
          "sd_mod"
        ];
        boot.kernelPackages = pkgs.linuxPackages_latest;
        boot.kernelParams = singleton "amd_pstate=active";
        boot.kernelModules = [
          "kvm-amd"
          "tcp_bbr"
        ];

        powerManagement.cpuFreqGovernor = "performance";

        services.irqbalance.enable = true;

        hardware.enableRedistributableFirmware = true;
        hardware.cpu.amd.updateMicrocode = config.hardware.enableRedistributableFirmware;

        fileSystems."/" = {
          device = "/dev/disk/by-uuid/ce668f16-1a6f-4123-9042-cdaedbe0fa82";
          fsType = "btrfs";
          options = [
            "subvol=@"
            "compress=zstd:1"
            "noatime"
          ];
        };

        fileSystems."/nix" = {
          device = "/dev/disk/by-uuid/ce668f16-1a6f-4123-9042-cdaedbe0fa82";
          fsType = "btrfs";
          options = [
            "subvol=@nix"
            "compress=zstd:1"
            "noatime"
          ];
        };

        fileSystems."/home" = {
          device = "/dev/disk/by-uuid/ce668f16-1a6f-4123-9042-cdaedbe0fa82";
          fsType = "btrfs";
          options = [
            "subvol=@home"
            "compress=zstd:1"
            "noatime"
          ];
        };

        fileSystems."/boot" = {
          device = "/dev/disk/by-uuid/F3C7-EA72";
          fsType = "vfat";
          options = [
            "fmask=0077"
            "dmask=0077"
          ];
        };

        services.btrfs.autoScrub.enable = true;
        services.btrfs.autoScrub.interval = "monthly";

        boot.tmp.cleanOnBoot = true;

        systemd.tmpfiles.rules = [
          "e /tmp - - - 7d"
          "e /home/deymos/Developer/*/e2e/.runs - - - 3d"
          "e /home/deymos/.cache/playwright - - - 14d"
        ];

        zramSwap.enable = true;
        zramSwap.algorithm = "zstd";
        zramSwap.memoryPercent = 100;
        zramSwap.priority = 100;

        systemd.oomd.enable = false;

        services.earlyoom.enable = true;
        services.earlyoom.freeMemThreshold = 8;
        services.earlyoom.freeMemKillThreshold = 4;
        services.earlyoom.freeSwapThreshold = 25;
        services.earlyoom.freeSwapKillThreshold = 15;
        services.earlyoom.reportInterval = 0;
        services.earlyoom.extraArgs = [
          "-g"
          "--avoid"
          "(^|/)(sshd|tailscaled|rex|t3code-desktop|t3|cli-proxy-api|agy|amp|capy|drive-fuse|systemd|systemd-journal|dbus-broker|dbus-broker-launcher|NetworkManager|postgres)$"
          "--prefer"
          "(^|/)(chromium|chrome|bun|node|tsgo|esbuild)$"
        ];

        boot.kernel.sysctl = {
          "fs.inotify.max_user_watches" = 1048576;
          "fs.inotify.max_user_instances" = 8192;
          "net.core.default_qdisc" = "fq";
          "net.core.rmem_max" = 16777216;
          "net.core.wmem_max" = 16777216;
          "net.ipv4.tcp_congestion_control" = "bbr";
          "net.ipv4.tcp_fastopen" = 3;
          "net.ipv4.tcp_rmem" = "4096 87380 16777216";
          "net.ipv4.tcp_wmem" = "4096 65536 16777216";
          "vm.max_map_count" = 262144;
          "vm.page-cluster" = 0;
          "vm.swappiness" = 180;
          "vm.vfs_cache_pressure" = 50;
          "vm.watermark_boost_factor" = 0;
          "vm.watermark_scale_factor" = 125;
        };

        programs.nix-ld.enable = true;
        programs.nix-ld.libraries = [
          pkgs.alsa-lib
          pkgs.at-spi2-atk
          pkgs.at-spi2-core
          pkgs.cairo
          pkgs.cups
          pkgs.dbus
          pkgs.expat
          pkgs.fontconfig
          pkgs.freetype
          pkgs.glib
          pkgs.gtk3
          pkgs.libdrm
          pkgs.libgbm
          pkgs.libxkbcommon
          pkgs.nspr
          pkgs.nss
          pkgs.openssl
          pkgs.pango
          pkgs.stdenv.cc.cc.lib
          pkgs.libx11
          pkgs.libxcomposite
          pkgs.libxdamage
          pkgs.libxext
          pkgs.libxfixes
          pkgs.libxrandr
          pkgs.libxcb
          pkgs.zlib
        ];

        nix.settings.keep-derivations = true;
        nix.settings.keep-outputs = true;
        nix.settings.max-free = 30 * 1024 * 1024 * 1024;
        nix.settings.min-free = 10 * 1024 * 1024 * 1024;
        nix.settings.trusted-users = [
          "deymos"
          "@wheel"
        ];

        nix.gc.automatic = true;
        nix.gc.dates = "weekly";
        nix.gc.options = "--delete-older-than 14d";
        nix.gc.randomizedDelaySec = "45min";

        nix.optimise.automatic = true;
        nix.optimise.dates = singleton "weekly";

        security.pam.loginLimits = [
          {
            domain = "*";
            type = "soft";
            item = "nofile";
            value = "65536";
          }
          {
            domain = "*";
            type = "hard";
            item = "nofile";
            value = "65536";
          }
        ];

        networking.networkmanager.enable = true;

        networking.firewall.enable = true;
        networking.firewall.trustedInterfaces = singleton "tailscale0";

        services.resolved.enable = true;
        services.resolved.settings.Resolve.DNSSEC = false;
        services.resolved.settings.Resolve.LLMNR = false;

        services.tailscale.enable = true;
        services.tailscale.openFirewall = true;

        services.openssh.enable = true;
        services.openssh.settings.PasswordAuthentication = false;
        services.openssh.settings.PermitRootLogin = "no";

        virtualisation.docker.enable = true;
        virtualisation.docker.enableOnBoot = false;
        virtualisation.docker.storageDriver = "overlay2";
        virtualisation.docker.autoPrune.enable = true;
        virtualisation.docker.autoPrune.dates = "weekly";
        virtualisation.docker.autoPrune.flags = [
          "--all"
          "--filter"
          "label!=amp.orb=true"
        ];

        environment.systemPackages = singleton pkgs.ffmpeg;

        programs.mosh.enable = true;

        services.logind.settings.Login.HandleLidSwitch = "ignore";
        services.logind.settings.Login.HandleLidSwitchExternalPower = "ignore";
        services.logind.settings.Login.HandleLidSwitchDocked = "ignore";

        security.sudo.wheelNeedsPassword = false;

        users.users.deymos = {
          isNormalUser = true;
          home = "/home/deymos";
          shell = pkgs.fish;
          linger = true;
          extraGroups = [
            "docker"
            "networkmanager"
            "rex"
            "wheel"
          ];
          openssh.authorizedKeys.keys = singleton self.people.self.ssh.key;
        };

        home.users.deymos = { };

        nixpkgs.hostPlatform = "x86_64-linux";
        system.stateVersion = "26.11";
      }
    );
}
