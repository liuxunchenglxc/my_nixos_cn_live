{ config, lib, pkgs, modulesPath, inputs, ... }:
{
  imports = [
    # The official minimal installation CD imports installation-device.nix,
    # which already imports channel.nix in current nixpkgs.
    (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix")

    ../modules/core/base.nix
    ../modules/core/locale.nix
    ../modules/core/fonts.nix
    ../modules/chinese/fcitx5.nix
    ../modules/desktop/niri.nix
    ../modules/desktop/audio-bluetooth.nix
    ../modules/network/proxy.nix
    ../modules/tools/live-tools.nix
    ../modules/hardware/asus.nix
    ../modules/hardware/nvidia.nix
  ];

  # Home Manager owns the live user's desktop and dotfiles. The same modules
  # can later be reused in a separately defined installed-host configuration.
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = { inherit inputs; };
    users.nixos = import ../home/default.nix;
  };

  # Noctalia is configured through Home Manager, but its CLI is also used
  # directly by Niri keybindings. Put the exact same flake package in the
  # system profile so it is resolvable even before a login shell imports HM PATH.
  environment.systemPackages = [
    inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  # The source tree is copied into the ISO store so the live session has a
  # local reference copy even when GitHub is inaccessible.
  environment.etc."nixos-cn-live".source = ../.;

  isoImage = {
    makeEfiBootable = true;
    makeUsbBootable = true;
    volumeID = "NIXOSCN";
  };

  # Since NixOS 25.05, isoImage.isoName is a renamed compatibility option.
  # The ISO builder itself derives its output name from image.baseName, so set
  # that option directly. This also makes the hardware variant explicit.
  image.baseName = lib.mkForce (
    "nixos-cn-live-${if config.nixosCn.hardware.asus.enable then "rog" else "generic"}-${config.system.nixos.label}-${pkgs.stdenv.hostPlatform.system}"
  );

  # NixOS configuration state version: keep fixed after the first build.
  system.stateVersion = "26.05";
}
