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
    programs.rog-control-center.enable = true;
    # Keep manual launch; do not autostart an extra tray process in the Live session.
    programs.rog-control-center.autoStart = false;
    services.power-profiles-daemon.enable = lib.mkForce false;
    
    boot.kernelPackages = pkgs.linuxPackages_latest;

    boot.kernelModules = [ "asus-armoury" ];
  };
}
