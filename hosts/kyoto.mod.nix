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
        boot.kernelModules = singleton "kvm-amd";

        hardware.enableRedistributableFirmware = true;
        hardware.cpu.amd.updateMicrocode = config.hardware.enableRedistributableFirmware;

        fileSystems."/" = {
          device = "/dev/disk/by-uuid/ce668f16-1a6f-4123-9042-cdaedbe0fa82";
          fsType = "btrfs";
          options = [
            "subvol=@"
            "compress=zstd"
            "noatime"
          ];
        };

        fileSystems."/nix" = {
          device = "/dev/disk/by-uuid/ce668f16-1a6f-4123-9042-cdaedbe0fa82";
          fsType = "btrfs";
          options = [
            "subvol=@nix"
            "compress=zstd"
            "noatime"
          ];
        };

        fileSystems."/home" = {
          device = "/dev/disk/by-uuid/ce668f16-1a6f-4123-9042-cdaedbe0fa82";
          fsType = "btrfs";
          options = [
            "subvol=@home"
            "compress=zstd"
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

        zramSwap.enable = true;

        boot.kernel.sysctl = {
          "fs.inotify.max_user_watches" = 1048576;
          "fs.inotify.max_user_instances" = 8192;
          "vm.max_map_count" = 262144;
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

        nix.settings.trusted-users = [
          "root"
          "deymos"
          "@wheel"
        ];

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

        services.tailscale.enable = true;

        services.openssh.enable = true;
        services.openssh.settings.PasswordAuthentication = false;
        services.openssh.settings.PermitRootLogin = "no";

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
