{ config, lib, pkgs, ... }:
let
  cfg = config.nixosCn.hardware.asus;
in
{
  options.nixosCn.hardware.asus.enable = lib.mkEnableOption "ASUS / ROG laptop integration";

  config = lib.mkIf cfg.enable {
    # asusd manages platform_profile/EPP. Do not run power-profiles-daemon
    # simultaneously; the upstream asusctl NixOS guide warns about races.
    services.asusd.enable = true;
    services.power-profiles-daemon.enable = lib.mkForce false;

    # Deliberately keep NixOS/Nixpkgs' default kernelPackages instead of
    # forcing linuxPackages_latest. At the pinned Nixpkgs revision used for
    # this project, the default is the 6.18 LTS series; linuxPackages_latest
    # tracks 7.3.x. The latter is not required merely because this is an ASUS
    # laptop and caused the OpenZFS 2.4.4 kernel module to be marked broken
    # (OpenZFS 2.4.4 declares support through Linux 7.2).
    #
    # The current asusctl guide's >= 6.19 requirement is for its full modern
    # feature set, notably asus-armoury/TDP support. This Live image targets
    # legacy ASUS WMI features on the 2023 Zephyrus; those are firmware/model
    # dependent and are not a promise of full Armoury/TDP support on 6.18 LTS.
    # If a newer asus-armoury feature is later required, test it in a separate
    # non-LTS kernel variant rather than changing the default Live image.

    environment.systemPackages = with pkgs; [ asusctl ];
  };
}
