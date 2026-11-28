{ config, lib, ... }:
let
  cfg = config.nixosCn.hardware.asus;
in
{
  options.nixosCn.hardware.asus.enable = lib.mkEnableOption "ASUS / ROG laptop integration";

  config = lib.mkIf cfg.enable {
    # asusd manages platform_profile/EPP. Do not run power-profiles-daemon
    # simultaneously; both would write the same platform power controls.
    services.asusd.enable = true;
    programs.rog-control-center = {
      enable = true;
      autoStart = false;
    };
    services.power-profiles-daemon.enable = lib.mkForce false;

    # ASUS Armoury is an upstream Linux driver (module: asus-armoury), not a
    # DKMS package. Enable its Kconfig symbols in this custom 7.3 kernel.
    boot.kernelPatches = [
      {
        name = "enable-asus-armoury";
        patch = null;
        structuredExtraConfig = with lib.kernel; {
          ASUS_WMI = module;
          ASUS_ARMOURY = module;
        };
      }
    ];
    boot.kernelModules = [ "asus-armoury" ];
  };
}
