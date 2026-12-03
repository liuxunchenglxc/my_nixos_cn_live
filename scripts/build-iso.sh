#!/usr/bin/env bash
set -euo pipefail

variant="rog"
if [[ $# -ge 1 ]]; then
  variant="$1"
fi
case "$variant" in
  generic) target="iso" ;;
  rog) target="iso-rog" ;;
  *) echo "Usage: $0 [generic|rog]" >&2; exit 2 ;;
esac

if ! command -v nix >/dev/null 2>&1; then
  echo "Nix is required. Run this script on NixOS or a Linux host with Nix installed." >&2
  exit 127
fi

if [[ ! -s flake.lock ]]; then
  echo "flake.lock is missing. Restore the committed lock file before building." >&2
  exit 1
fi

lock_before="$(mktemp)"
trap 'rm -f "$lock_before"' EXIT

nix --version
# Flakes are experimental on some hosts; enable the required features for
# these commands instead of assuming the caller's global nix.conf does so.
nix_cmd=(nix --extra-experimental-features "nix-command flakes")
cp flake.lock "$lock_before"
"${nix_cmd[@]}" flake lock

if ! cmp -s "$lock_before" flake.lock; then
  echo "Flake inputs changed. Review and commit an intentional lock-file update before building." >&2
  diff -u "$lock_before" flake.lock || true
  exit 1
fi

# Evaluate both image variants even when only one ISO is requested.
"${nix_cmd[@]}" eval --raw ".#nixosConfigurations.cnLive.config.system.build.isoImage.drvPath"
"${nix_cmd[@]}" eval --raw ".#nixosConfigurations.cnLiveRog.config.system.build.isoImage.drvPath"

"${nix_cmd[@]}" build ".#$target" --show-trace -L --out-link result

if ! cmp -s "$lock_before" flake.lock; then
  echo "The build modified flake.lock; refusing to treat this as a reproducible build." >&2
  diff -u "$lock_before" flake.lock || true
  exit 1
fi

printf '\nISO output directory: %s/result/iso\n' "$PWD"
find -L result/iso -maxdepth 1 -type f -name '*.iso' -printf '%p (%s bytes)\n'
