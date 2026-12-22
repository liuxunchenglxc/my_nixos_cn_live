{ config, lib, pkgs, utils, ... }:

let
  isoMountUnit = "${utils.escapeSystemdPath "/sysroot/iso"}.mount";
in
{
  # Point the official /iso mount at a stable initrd path. util-linux mount
  # automatically allocates a loop device when this source resolves to a
  # regular file; when it resolves to the NIXOSCN block device, it mounts it
  # directly. Do not force the "loop" option, which would break that fallback.
  fileSystems."/iso" = {
    device = lib.mkForce "/run/nixos-cn-selected.iso";
    options = lib.mkAfter [ "ro" ];
  };

  # The ISO_STORAGE partition is only touched when findiso= is present, so
  # ordinary USB/DVD boot remains independent of that extra data partition.
  boot.initrd.kernelModules = [ "ext4" ];

  boot.initrd.systemd.services.select-nixos-live-iso = {
    description = "Select the NixOS CN Live ISO image";
    requiredBy = [ isoMountUnit ];
    before = [ isoMountUnit ];
    after = [ "systemd-modules-load.service" ];

    serviceConfig.Type = "oneshot";
    path = [
      pkgs.coreutils
      config.boot.initrd.systemd.package.util-linux
    ];

    script = ''
      set -eu
      set -f

      iso_path=""
      for arg in $(cat /proc/cmdline); do
        case "$arg" in
          findiso=*) iso_path="''${arg#findiso=}" ;;
        esac
      done

      wait_for_device() {
        device="$1"
        attempt=0
        while [ ! -e "$device" ]; do
          attempt=$((attempt + 1))
          if [ "$attempt" -ge 300 ]; then
            echo "Timed out waiting for boot device: $device" >&2
            return 1
          fi
          sleep 0.1
        done
      }

      if [ -n "$iso_path" ]; then
        case "$iso_path" in
          /*) relative_path="''${iso_path#/}" ;;
          *)
            echo "findiso must be an absolute path within ISO_STORAGE: $iso_path" >&2
            exit 1
            ;;
        esac

        if [ -z "$relative_path" ]; then
          echo "findiso does not name an ISO file" >&2
          exit 1
        fi

        case "/$relative_path/" in
          *"/../"*|*"/./"*|*"//"*)
            echo "Unsafe findiso path: $iso_path" >&2
            exit 1
            ;;
        esac

        storage_device="/dev/disk/by-label/ISO_STORAGE"
        storage_mount="/sysroot/iso-storage"
        wait_for_device "$storage_device"
        mkdir -p "$storage_mount"
        mount -t ext4 -o ro "$storage_device" "$storage_mount"

        iso_file="$(realpath -e -- "$storage_mount/$relative_path")"
        case "$iso_file" in
          "$storage_mount"/*) ;;
          *)
            echo "findiso resolves outside ISO_STORAGE: $iso_path" >&2
            exit 1
            ;;
        esac

        if [ ! -f "$iso_file" ]; then
          echo "ISO file not found: $iso_file" >&2
          exit 1
        fi
        ln -sfn -- "$iso_file" /run/nixos-cn-selected.iso
        echo "Selected loopback ISO: $iso_file"
      else
        # Keep the normal NixOS USB/DVD boot path working unchanged.
        iso_device="/dev/disk/by-label/NIXOSCN"
        wait_for_device "$iso_device"
        ln -sfn -- "$iso_device" /run/nixos-cn-selected.iso
        echo "Selected NIXOSCN boot device: $iso_device"
      fi
    '';
  };
}
