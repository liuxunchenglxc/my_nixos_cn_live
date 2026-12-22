{ lib, pkgs, ... }:
{
  networking.hostName = "nixos-cn-live";
  networking.networkmanager.enable = true;

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
    substituters = [
      "https://mirrors.cernet.edu.cn/nix-channels/store"
      "https://mirrors.ustc.edu.cn/nix-channels/store"
      "https://cache.nixos.org"
      "https://noctalia.cachix.org"
    ];
    trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  nixpkgs.config.allowUnfree = true;

  boot.kernelPackages = pkgs.linuxPackages_latest;

  # ZFS暂时不支持该内核
  boot.supportedFilesystems.zfs = lib.mkForce false;

  hardware.enableRedistributableFirmware = true;
  hardware.graphics.enable = true;
  hardware.graphics.enable32Bit = true;

  users.users.nixos = {
    uid = 1000;
    group = "users";
    isNormalUser = true;
    description = "NixOS CN Live";
    extraGroups = [ "wheel" "networkmanager" "video" "audio" "input" ];
    shell = pkgs.fish;
  };

  users.defaultUserShell = pkgs.fish;
  programs.fish.enable = true;
  security.sudo.wheelNeedsPassword = false;

  # The official installation-device profile supplies the temporary nixos
  # account with an empty password and passwordless wheel sudo. Keep that
  # upstream live-media behavior; do not add a competing initialPassword.
  services.openssh.enable = false;

}
