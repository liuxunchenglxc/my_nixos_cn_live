{ config, pkgs, utils, ... }:

let
  isoMountUnit = "${utils.escapeSystemdPath "/sysroot/iso"}.mount";
  squashfsMountUnit = "${utils.escapeSystemdPath "/sysroot/nix/.ro-store"}.mount";
in
{
  # This module is imported only by cnLiveRogLoopbackTest. It powers off the
  # QEMU guest immediately after verifying that /iso came from a loop device.
  boot.initrd.systemd.services.iso-loopback-smoke-test = {
    description = "Verify ISO file loopback mount in the initrd";
    wantedBy = [ squashfsMountUnit ];
    requires = [ isoMountUnit ];
    after = [ isoMountUnit ];
    before = [ squashfsMountUnit ];

    unitConfig.ConditionKernelCommandLine = "iso-loopback-smoke-test";

    serviceConfig.Type = "oneshot";
    path = [
      pkgs.coreutils
      config.boot.initrd.systemd.package
      config.boot.initrd.systemd.package.util-linux
    ];

    script = ''
      set -eu

      storage_type="$(findmnt -n -o FSTYPE --target /sysroot/iso-storage)"
      if [ "$storage_type" != "ext4" ]; then
        echo "ISO loopback test: expected ext4 ISO_STORAGE, got $storage_type" > /dev/console
        exit 1
      fi

      selected_iso="$(readlink -f /run/nixos-cn-selected.iso)"
      case "$selected_iso" in
        /sysroot/iso-storage/*) ;;
        *)
          echo "ISO loopback test: selected ISO is outside ISO_STORAGE: $selected_iso" > /dev/console
          exit 1
          ;;
      esac

      iso_source="$(findmnt -n -o SOURCE --target /sysroot/iso)"
      case "$iso_source" in
        /dev/loop*) ;;
        *)
          echo "ISO loopback test: /iso is not loop-backed: $iso_source" > /dev/console
          exit 1
          ;;
      esac

      marker="$(cat /sysroot/iso/marker)"
      if [ "$marker" != "ISO_LOOPBACK_SMOKE_OK" ]; then
        echo "ISO loopback test: ISO marker mismatch: $marker" > /dev/console
        exit 1
      fi

      echo "ISO_LOOPBACK_QEMU_TEST_OK source=$iso_source" > /dev/console
      systemctl --no-block poweroff
    '';
  };
}
