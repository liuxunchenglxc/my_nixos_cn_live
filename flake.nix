{
  description = "NixOS CN Live - Chinese-first Niri + Noctalia live environment";

  nixConfig = {
    # Noctalia documents this cache and key. Its own flake input intentionally
    # does NOT follow the root nixpkgs input; doing so changes derivation hashes
    # and can cause cache misses.
    # This is consumed by the machine running Nix (GitHub Actions during CI),
    # not written into the generated Live system. Keep CI on overseas caches.
    # The Live system's domestic mirrors are configured separately in
    # modules/core/base.nix via nix.settings.substituters.
    extra-substituters = [
      "https://noctalia.cachix.org"
    ];
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Python 3.14 is pinned independently to the Nixpkgs revision used by the
    # last successful full ISO build. This isolates the broken Python docs
    # derivation from the otherwise rolling nixos-unstable package set.
    nixpkgs-python.url = "github:NixOS/nixpkgs/23bf3288d87fd6d46b0f2ef6e7050b770839f5d6";

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Use the upstream Cachix branch, as recommended by Noctalia.
    # Do not add inputs.noctalia.inputs.nixpkgs.follows = "nixpkgs".
    noctalia.url = "github:noctalia-dev/noctalia/cachix";

    fcitx5-theme-mint = {
      url = "github:witt-bit/fcitx5-theme-mint";
      flake = false;
    };

    oh-my-rime = {
      url = "github:Mintimate/oh-my-rime";
      flake = false;
    };
    
    fdm = {
      url = "github:kreutzi/nix-FDM";
      flake = false;
    };

    qbittorrent-search-plugins = {
      url = "github:qbittorrent/search-plugins";
      flake = false;
    };

    wallpapers = {
      url = "github:liuxunchenglxc/my_wallpapers";
      flake = false;
    };

    alibaba-puhuiti-source = {
      url = "github:flyanx/html-poster-to-psd";
      flake = false;
    };

    vscode-markdown-style = {
      url = "github:liuxunchenglxc/my_vscode_markdown_style";
      flake = false;
    };

    nix-vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ self, nixpkgs, home-manager, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      mkLive = { asusSupport ? false }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = {
            inherit inputs self;
            commitShort =
              if self ? shortRev then
                builtins.substring 0 7 self.shortRev
              else if self ? dirtyShortRev then
                builtins.substring 0 7 self.dirtyShortRev
              else "unknown";
          };
          modules = [
            home-manager.nixosModules.home-manager
            ./hosts/live.nix
            ({ lib, ... }: {
              nixpkgs.overlays = [
                (final: prev:
                  let
                    pythonPkgs = import inputs.nixpkgs-python {
                      system = final.stdenv.hostPlatform.system;
                      config.allowUnfree = true;
                    };
                  in {
                    python314 = pythonPkgs.python314;
                    python314Packages = pythonPkgs.python314Packages;
                  })
              ];
              nixosCn.hardware.asus.enable = lib.mkForce asusSupport;
              nixosCn.hardware.nvidia.enable = lib.mkForce asusSupport;
            })
          ];
        };
    in {
      nixosConfigurations = {
        cnLive = mkLive { };
        cnLiveRog = mkLive { asusSupport = true; };
      };

      checks.${system}.niri-config = pkgs.runCommand "niri-config-validated" {
        nativeBuildInputs = [ pkgs.niri ];
      } ''
        niri validate --config ${./home/niri/config.kdl}
        mkdir -p "$out"
        echo "Niri config syntax is valid" > "$out/result"
      '';

      packages.${system} = {
        iso = self.nixosConfigurations.cnLive.config.system.build.isoImage;
        iso-rog = self.nixosConfigurations.cnLiveRog.config.system.build.isoImage;
        default = self.nixosConfigurations.cnLiveRog.config.system.build.isoImage;
      };
    };
}
