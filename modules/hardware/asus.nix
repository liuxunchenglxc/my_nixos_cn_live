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

    # The asusctl guide currently recommends a recent kernel for current ROG
    # hardware. The exact support level depends on the laptop/ACPI firmware.
    boot.kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;

    environment.systemPackages = with pkgs; [ asusctl ];
  };
}
