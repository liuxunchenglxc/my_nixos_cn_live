# Build-time and Live-time Nix caches

This project intentionally uses different binary-cache configuration for CI and for the generated Live system.

## GitHub Actions (build time)

`.github/workflows/build-iso.yml` configures the Nix installation on the GitHub-hosted runner to use:

- `https://cache.nixos.org`
- `https://noctalia.cachix.org` (Noctalia publishes its own binary cache)

The root `flake.nix` `nixConfig.extra-substituters` also contains only the Noctalia cache. This is deliberate: the workflow sets `accept-flake-config = true`, so any `nixConfig` in the flake is accepted by the runner. Do not put mainland-China mirrors in this root `nixConfig` unless you also want GitHub-hosted runners to contact them.

## Generated Live system (runtime)

`modules/core/base.nix` defines `nix.settings.substituters` for the NixOS system being built. These settings are embedded into the generated Live system's `/etc/nix/nix.conf` and take effect when Nix runs inside the booted Live CD:

1. CERNET mirror
2. USTC mirror
3. `cache.nixos.org` fallback
4. Noctalia Cachix

The corresponding trusted public keys are configured in the same NixOS module. Thus the Live CD prefers the configured domestic mirrors while retaining upstream fallbacks.

## Important distinction

Binary substituters provide prebuilt Nix store paths. They do not determine where Flake source inputs are fetched from. For example, `github:NixOS/nixpkgs/...` is still fetched from its declared GitHub source, and release tarballs may be fetched from `releases.nixos.org`. The cache list controls where Nix looks for already-built store objects.

## How to verify

On GitHub Actions, after installing Nix, inspect the runner configuration:

```bash
nix show-config | grep -E '^(substituters|trusted-public-keys) ='
```

On the booted Live system, run the same command. The first should show upstream caches only; the second should show the domestic mirrors plus fallbacks.
