{ config, lib, ... }:
let
  cfg = config.nixosCn.hardware.nvidia;
in
{
  options.nixosCn.hardware.nvidia.enable = lib.mkEnableOption "NVIDIA graphics driver";

  config = lib.mkIf cfg.enable {
    hardware.nvidia = {
      # Ada-generation RTX 40 GPUs support NVIDIA's open kernel module.
      # Keep the proprietary userspace driver from the stable driver branch.
      open = true;
      modesetting.enable = true;
      powerManagement.enable = true;
      package = config.boot.kernelPackages.nvidiaPackages.stable;
    };

    services.xserver.videoDrivers = [ "nvidia" ];
  };
}
