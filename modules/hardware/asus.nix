{ config, lib, pkgs, ... }:
let
  cfg = config.nixosCn.hardware.asus;
in
{
  options.nixosCn.hardware.asus.enable = lib.mkEnableOption "ASUS hardware support";

  config = lib.mkIf cfg.enable {
    # ============================================================
    # ASUS Control Daemon
    # ============================================================

    services.asusd.enable = true;

    programs.rog-control-center = {
      enable = true;

      # 不自动启动图形控制中心。
      # asusd 是独立的系统服务，不依赖图形界面运行。
      autoStart = false;
    };

    # ============================================================
    # Battery Charge Limit
    # ============================================================

    # UPower provides the battery charge-threshold D-Bus interface.
    services.upower.enable = true;

    # Apply an actual charge ceiling through asusd/asusctl. Merely enabling
    # UPower's threshold interface does not set a percentage and can leave the
    # embedded controller free to charge to 100%.
    systemd.services.asus-battery-charge-limit = {
      description = "Set ASUS battery charge limit to 80 percent";
      wantedBy = [ "multi-user.target" ];
      requires = [ "asusd.service" ];
      after = [ "asusd.service" ];

      serviceConfig = {
        Type = "oneshot";
        ExecStart = "\${config.services.asusd.package}/bin/asusctl battery limit 80";
      };
    };

    # ============================================================
    # Hardware
    # ============================================================

    # 避免 power-profiles-daemon 与 asusd 同时管理平台性能模式。
    services.power-profiles-daemon.enable = lib.mkForce false;

    # ASUS Armoury 内核模块。
    boot.kernelModules = [ "asus-armoury" ];


    # ============================================================
    # Keyboard Aura Lighting
    # ============================================================

    systemd.services.asus-keyboard-aura = {
      description = "Set ASUS keyboard backlight color";

      # 每次系统启动时自动设置。
      wantedBy = [ "multi-user.target" ];

      # 确保 asusd 已经启动，D-Bus 接口可用。
      requires = [ "asusd.service" ];
      after = [ "asusd.service" ];

      serviceConfig = {
        Type = "oneshot";

        ExecStart =
          "${config.services.asusd.package}/bin/asusctl aura effect static -c 49feb6";
      };
    };

  };
}
