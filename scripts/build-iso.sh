#!/usr/bin/env bash
set -euo pipefail

variant="${1:-rog}"
lock_selection="${2:-${FLAKE_LOCK_DATE:-20261216}}"
case "$variant" in
  generic) target="iso" ;;
  rog) target="iso-rog" ;;
  *) echo "Usage: $0 [generic|rog] [YYYYMMDD|none]" >&2; exit 2 ;;
esac

if [[ "$lock_selection" != "none" && ! "$lock_selection" =~ ^[0-9]{8}$ ]]; then
  echo "Invalid lock selection: $lock_selection (expected YYYYMMDD or none)." >&2
  exit 2
fi

if ! command -v nix >/dev/null 2>&1; then
  echo "Nix is required. Run this script on NixOS or a Linux host with Nix installed." >&2
  exit 127
fi

if [[ ! -f flake.nix ]]; then
  echo "Run this script from the repository root (flake.nix was not found)." >&2
  exit 1
fi

lock_before="$(mktemp)"
trap 'rm -f "$lock_before"' EXIT

nix --version
nix_cmd=(nix --extra-experimental-features "nix-command flakes")

# Version branches continue to use their tracked immutable lock. Main uses
# a dated snapshot by default; pass "none" to resolve current upstream inputs.
if git ls-files --error-unmatch flake.lock >/dev/null 2>&1; then
  if [[ "${2+x}" == "x" ]]; then
    echo "A tracked version-branch flake.lock takes precedence; do not pass a lock selection." >&2
    exit 2
  fi
  if [[ ! -s flake.lock ]]; then
    echo "The tracked version-branch flake.lock is empty." >&2
    exit 1
  fi
  cp flake.lock "$lock_before"
  "${nix_cmd[@]}" flake lock
  if ! cmp -s "$lock_before" flake.lock; then
    echo "The version-branch flake.lock would change. Normal builds must not update it." >&2
    diff -u "$lock_before" flake.lock || true
    exit 1
  fi
  lock_mode="version-pinned"
else
  bash scripts/select-flake-lock.sh "$lock_selection"
  if [[ "$lock_selection" == "none" ]]; then
    "${nix_cmd[@]}" flake lock
    if [[ ! -s flake.lock ]]; then
      echo "Nix did not create flake.lock." >&2
      exit 1
    fi
    cp flake.lock "$lock_before"
    lock_mode="fresh"
  else
    cp flake.lock "$lock_before"
    "${nix_cmd[@]}" flake lock
    if ! cmp -s "$lock_before" flake.lock; then
      echo "The selected dated lock is incomplete or would change for this flake.nix." >&2
      diff -u "$lock_before" flake.lock || true
      exit 1
    fi
    lock_mode="snapshot-$lock_selection"
  fi
fi

echo "Flake lock mode: $lock_mode"
sha256sum flake.lock

"${nix_cmd[@]}" build ".#$target" --show-trace -L --out-link result

if ! cmp -s "$lock_before" flake.lock; then
  echo "The build modified flake.lock; refusing to treat this as the same dependency snapshot." >&2
  diff -u "$lock_before" flake.lock || true
  exit 1
fi

printf '\nISO output directory: %s/result/iso\n' "$PWD"
find -L result/iso -maxdepth 1 -type f -name '*.iso' -printf '%p (%s bytes)\n'
