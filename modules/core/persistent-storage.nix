{ lib, ... }:

let
  # These UUIDs identify the removable ZHITA SSD volumes.
  # Update them if either filesystem is recreated.
  homeUuid = "53fdb4c5-0702-4ccf-b25c-ba6c8c9f1bb8";
  sharedUuid = "6E2251F456626BE6";
in
{
  # Optional persistent home. When the SSD is connected, mount it before
  # Home Manager activation and before greetd starts the graphical session.
  # When it is absent, keep the Live image's temporary /home and continue booting.
  fileSystems."/home" = {
    device = "/dev/disk/by-uuid/${homeUuid}";
    fsType = "ext4";
    options = [
      "nofail"
      "noatime"
      "x-systemd.device-timeout=5s"
    ];
  };

  # Cross-platform data volume shared with Windows.
  fileSystems."/shared" = {
    device = "/dev/disk/by-uuid/${sharedUuid}";
    fsType = "ntfs3";
    options = [
      "nofail"
      "uid=1000"
      "gid=100"
      "fmask=0133"
      "dmask=0022"
      "x-systemd.device-timeout=5s"
    ];
  };

  # Home Manager normally adds RequiresMountsFor=/home/nixos. For this
  # removable HOME volume, order activation after the mount attempt without
  # making a missing disk a hard boot dependency.
  systemd.services.home-manager-nixos = {
    wants = [ "home.mount" ];
    after = [ "home.mount" ];
    unitConfig.RequiresMountsFor = lib.mkForce "";
  };

  # Do not present the desktop until the storage mount attempts and Home
  # Manager activation have completed.
  systemd.services.greetd = {
    wants = [
      "home.mount"
      "shared.mount"
      "home-manager-nixos.service"
    ];
    after = [
      "home.mount"
      "shared.mount"
      "home-manager-nixos.service"
    ];
  };
}
