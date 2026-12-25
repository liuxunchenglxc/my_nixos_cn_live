#!/usr/bin/env bash
set -euo pipefail

selection="${1:-none}"
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd -- "$script_dir/.." && pwd)"
cd "$repo_root"

if git ls-files --error-unmatch flake.lock >/dev/null 2>&1; then
  echo "Refusing to replace a tracked flake.lock. Version-pinned branches manage that file directly." >&2
  exit 1
fi

case "$selection" in
  none)
    rm -f flake.lock
    echo "Flake lock selection: none (resolve current upstream inputs)"
    ;;
  [0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9])
    snapshot="flake-locks/$selection.lock"
    if [[ ! -s "$snapshot" ]]; then
      echo "Flake lock snapshot not found: $snapshot" >&2
      echo "Available snapshots:" >&2
      find flake-locks -maxdepth 1 -type f -name '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9].lock' -printf '  %f\n' 2>/dev/null | sort >&2 || true
      exit 1
    fi
    if ! command -v jq >/dev/null 2>&1; then
      echo "jq is required to validate a dated Flake lock snapshot." >&2
      exit 127
    fi
    jq -e '(.root | type == "string") and (.nodes[.root] | type == "object")' "$snapshot" >/dev/null
    install -m 0644 "$snapshot" flake.lock
    echo "Flake lock selection: $snapshot -> flake.lock"
    ;;
  *)
    echo "Invalid lock selection: $selection (expected YYYYMMDD or none)." >&2
    exit 2
    ;;
esac
