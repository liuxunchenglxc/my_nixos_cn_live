#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run this script as root (sudo)." >&2
  exit 1
fi

if [[ $# -ne 2 ]]; then
  echo "Usage: sudo $0 /path/to/nixos-cn-live.iso /dev/sdX" >&2
  echo "WARNING: the target disk will be overwritten completely." >&2
  exit 2
fi

for command in realpath lsblk findmnt blockdev dd tr cut grep stat umount sync; do
  command -v "$command" >/dev/null 2>&1 || {
    echo "Required command not found: $command" >&2
    exit 127
  }
done

iso="$(realpath -e -- "$1")"
device="$(realpath -e -- "$2")"

[[ -f "$iso" ]] || { echo "ISO is not a regular file: $iso" >&2; exit 1; }
[[ -b "$device" ]] || { echo "Target is not a block device: $device" >&2; exit 1; }

device_type="$(lsblk --nodeps --noheadings --raw --output TYPE "$device" | tr -d '[:space:]')"
if [[ "$device_type" != "disk" ]]; then
  echo "Target must be a whole disk (TYPE=disk), not a partition or loop device: $device" >&2
  exit 1
fi

# Never allow the destination to contain the running system or the ISO file.
# This catches common mistakes such as selecting the internal NVMe disk.
reject_source_on_target() {
  local path="$1"
  local label="$2"
  local source

  source="$(findmnt --evaluate --noheadings --raw --output SOURCE --target "$path" 2>/dev/null || true)"
  source="$(printf '%s' "$source" | cut -d '[' -f 1)"
  [[ -b "$source" ]] || return 0

  if lsblk --inverse --noheadings --paths --output NAME "$source" 2>/dev/null \
      | grep -Fxq -- "$device"; then
    echo "Refusing to overwrite $device: it contains $label ($path, source $source)." >&2
    exit 1
  fi
}

reject_source_on_target "/" "the running root filesystem"
reject_source_on_target "$iso" "the ISO source file"

iso_size="$(stat -c '%s' -- "$iso")"
device_size="$(blockdev --getsize64 "$device")"
if (( iso_size > device_size )); then
  echo "ISO is larger than the target disk ($iso_size > $device_size bytes)." >&2
  exit 1
fi

printf 'ISO:    %s (%s bytes)\nTarget: %s (%s bytes)\n' \
  "$iso" "$iso_size" "$device" "$device_size"
lsblk --output NAME,SIZE,MODEL,TYPE,MOUNTPOINTS "$device"
echo
read -r -p "Type ERASE $device to overwrite this entire disk: " answer
[[ "$answer" == "ERASE $device" ]] || { echo "Cancelled."; exit 1; }

# Unmount every mounted partition below the selected whole disk.
while IFS= read -r partition; do
  [[ -n "$partition" ]] || continue
  while IFS= read -r mountpoint; do
    [[ -n "$mountpoint" ]] || continue
    umount -- "$mountpoint"
  done < <(findmnt --noheadings --raw --output TARGET --source "$partition" 2>/dev/null || true)
done < <(lsblk --list --noheadings --paths --output NAME "$device")

dd if="$iso" of="$device" bs=4M status=progress conv=fsync
sync
udevadm settle 2>/dev/null || true
echo "Done. Safely remove the USB drive."
