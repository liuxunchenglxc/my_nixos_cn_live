#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run this script as root (sudo)." >&2
  exit 1
fi

if [[ $# -ne 2 ]]; then
  echo "Usage: sudo $0 /path/to/nixos-cn-live.iso /dev/sdX" >&2
  echo "WARNING: the target device will be overwritten completely." >&2
  exit 2
fi

iso="$1"
device="$2"
[[ -f "$iso" ]] || { echo "ISO not found: $iso" >&2; exit 1; }
[[ -b "$device" ]] || { echo "Target is not a block device: $device" >&2; exit 1; }

printf 'ISO:    %s\nTarget: %s\n' "$iso" "$device"
lsblk -o NAME,SIZE,MODEL,TYPE,MOUNTPOINTS "$device"
echo
read -r -p "Type ERASE to overwrite the entire target device: " answer
[[ "$answer" == "ERASE" ]] || { echo "Cancelled."; exit 1; }

while IFS= read -r partition; do
  umount "$partition" 2>/dev/null || true
done < <(lsblk -lnpo NAME "$device")
dd if="$iso" of="$device" bs=4M status=progress conv=fsync
sync
echo "Done. Safely remove the USB drive."
