{
  description = "NixOS CN Live - Chinese-first Niri + Noctalia live environment";

  nixConfig = {
    # Noctalia documents this cache and key. Its own flake input intentionally
    # does NOT follow the root nixpkgs input; doing so changes derivation hashes
    # and can cause cache misses.
    extra-substituters = [
      "https://noctalia.cachix.org"
      "https://mirrors.cernet.edu.cn/nix-channels/store"
      "https://mirrors.ustc.edu.cn/nix-channels/store"
    ];
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Use the upstream Cachix branch, as recommended by Noctalia.
    # Do not add inputs.noctalia.inputs.nixpkgs.follows = "nixpkgs".
    noctalia.url = "github:noctalia-dev/noctalia/cachix";
  };

  outputs = inputs@{ self, nixpkgs, home-manager, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      mkLive = { asusSupport ? false }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs; };
          modules = [
            home-manager.nixosModules.home-manager
            ./hosts/live.nix
            ({ lib, ... }: {
              nixosCn.hardware.asus.enable = lib.mkForce asusSupport;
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
        default = self.nixosConfigurations.cnLive.config.system.build.isoImage;
      };
    };
}
