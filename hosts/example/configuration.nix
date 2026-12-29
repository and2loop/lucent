# SPDX-License-Identifier: GPL-3.0-or-later
# Generic host that exercises the whole desktop. Replace the hardware section with your own.
{ ... }:

{
  boot.loader.systemd-boot.enable = true;
  fileSystems."/" = { device = "/dev/disk/by-label/nixos"; fsType = "ext4"; };
  fileSystems."/boot" = { device = "/dev/disk/by-label/boot"; fsType = "vfat"; };

  networking.hostName = "lucent-example";
  i18n.defaultLocale = "en_US.UTF-8";
  time.timeZone = "UTC";

  services.lucent.enable = true;

  users.users.demo = {
    isNormalUser = true;
    description = "Demo User";
    extraGroups = [ "wheel" "networkmanager" ];
  };

  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  home-manager.users.demo = {
    programs.lucent.enable = true;
    home.stateVersion = "26.05";
  };

  # Only for `nix run .#demo-vm`; none of this applies to a real installation.
  virtualisation.vmVariant = {
    users.users.demo.initialPassword = "lucent";
    # QEMU adds an empty floppy drive, which udiskie would report as an error.
    boot.blacklistedKernelModules = [ "floppy" ];
    virtualisation = {
      memorySize = 4096;
      cores = 4;
      diskSize = 8192;
      # Niri needs a GPU: VirtIO with 3D acceleration through the host.
      qemu.options = [ "-vga none" "-device virtio-vga-gl" "-display gtk,gl=on" ];
    };
  };

  system.stateVersion = "26.05";
}
