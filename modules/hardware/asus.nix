{ config, lib, pkgs, ... }:
let
  cfg = config.nixosCn.hardware.asus;
in
{
  options.nixosCn.hardware.asus.enable = lib.mkEnableOption "ASUS / ROG laptop integration";

  config = lib.mkIf cfg.enable {
    # asusd manages platform_profile/EPP. Do not run power-profiles-daemon
    # simultaneously; the upstream asusctl NixOS guide warns about races.
    services.asusd.enable = true;
    programs.rog-control-center.enable = true;
    # Keep manual launch; do not autostart an extra tray process in the Live session.
    programs.rog-control-center.autoStart = false;
    services.power-profiles-daemon.enable = lib.mkForce false;

    # Pin the ROG image to the maintained Linux 7.3 series. Using the
    # versioned package set avoids silently jumping to a future 7.x series.
    # Kernel-bound packages (including NVIDIA) are taken from this same set.
    boot.kernelPackages = lib.mkForce pkgs.linuxPackages_7_3;

    # ASUS Armoury is an in-tree kernel driver from Linux 6.19 onward.
    # Explicitly load it on supported ROG systems; no out-of-tree DKMS driver
    # is needed with the Linux 7.3 kernel.
    boot.kernelModules = [ "asus-armoury" ];

    # The minimal installation ISO enables ZFS where a compatible zfs-kernel
    # package exists. OpenZFS may lag the 7.3 kernel ABI, so do not include ZFS
    # in this Live image. Keep the standard filesystems used for recovery work.
    boot.supportedFilesystems = lib.mkForce [
      "ext2"
      "ext3"
      "ext4"
      "btrfs"
      "cifs"
      "f2fs"
      "ntfs"
      "vfat"
      "xfs"
    ];

    # RTX 40-series supports NVIDIA's open kernel modules. Install the stable
    # proprietary userspace + kernel driver from the exact selected kernel set.
    # PRIME is intentionally not configured: the laptop's PCI Bus IDs and
    # display routing must be read from the actual machine first.
    hardware.graphics.enable = true;
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.nvidia = {
      open = true;
      modesetting.enable = true;
      nvidiaSettings = false;
      package = config.boot.kernelPackages.nvidiaPackages.stable;
    };

  };
}
