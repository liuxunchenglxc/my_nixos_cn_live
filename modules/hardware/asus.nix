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

    # ROG Control requires gdbus; busctl is provided by systemd.
    environment.systemPackages = [
      pkgs.glib
    ];

    # Enable the UPower battery charge threshold on every boot.
    systemd.services.upower-charge-threshold = {
      description = "Enable UPower battery charge threshold";

      wantedBy = [ "multi-user.target" ];
      requires = [ "upower.service" ];
      after = [ "upower.service" ];

      serviceConfig.Type = "oneshot";

      script = ''
        battery="$(${config.services.upower.package}/bin/upower -e \
          | ${pkgs.gnugrep}/bin/grep -m1 '/battery_')"

        if [ -z "$battery" ]; then
          echo "No UPower battery device found" >&2
          exit 1
        fi

        ${pkgs.systemd}/bin/busctl call \
          org.freedesktop.UPower \
          "$battery" \
          org.freedesktop.UPower.Device \
          EnableChargeThreshold b true
      '';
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
