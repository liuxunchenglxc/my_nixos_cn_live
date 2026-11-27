#!/usr/bin/env bash
set -euo pipefail

variant="${1:-generic}"
case "$variant" in
  generic) target="iso" ;;
  rog) target="iso-rog" ;;
  *) echo "Usage: $0 [generic|rog]" >&2; exit 2 ;;
esac

if ! command -v nix >/dev/null 2>&1; then
  echo "Nix is required. Run this script on NixOS or a Linux host with Nix installed." >&2
  exit 127
fi

nix --version
nix flake lock
nix build ".#${target}" --show-trace -L --out-link result
printf '\nISO output directory: %s/result/iso\n' "$PWD"
find -L result/iso -maxdepth 1 -type f -name '*.iso' -printf '%p (%s bytes)\n'
