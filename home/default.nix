{ pkgs, inputs, lib, ... }:
let
  fcitx5Profile = pkgs.writeText "fcitx5-profile" ''
    [Groups/0]
    Name=Default
    Default Layout=us
    DefaultIM=rime

    [Groups/0/Items/0]
    Name=keyboard-us
    Layout=

    [Groups/0/Items/1]
    Name=rime
    Layout=

    [GroupOrder]
    0=Default
  '';

  rogControlCenterConfig = pkgs.writeText "rog-control-center.cfg" ''
    (
        run_in_background: true,
        startup_in_background: false,
        enable_tray_icon: true,
        enable_autostart: false,
        enable_global_shortcut: false,
        ac_command: "",
        bat_command: "",
        dark_mode: true,
        start_fullscreen: false,
        fullscreen_width: 2560,
        fullscreen_height: 1600,
        notifications: (
            enabled: true,
            receive_notify_gfx: false,
            receive_notify_gfx_status: false,
        ),
    )
  '';
in
{
  imports = [
    inputs.noctalia.homeModules.default
    ./vscode.nix
  ];

  home.username = "nixos";
  home.homeDirectory = "/home/nixos";
  home.stateVersion = "26.05";

  programs.noctalia.enable = true;
  programs.noctalia.settings.theme = {
    mode = "dark";
    source = "builtin";
    builtin = "Catppuccin";
  };
  # Noctalia is started from the Niri config below, so we avoid a second
  # systemd user activation path.
  programs.noctalia.systemd.enable = false;
  # Native Noctalia clipboard history
  programs.noctalia.settings.shell.clipboard_enabled = true;
  # Noctalia location and weather
  programs.noctalia.settings.location.auto_locate = true;
  programs.noctalia.settings.weather.enabled = true;
  programs.noctalia.settings.shell.show_location = true;
  # Noctalia wallpaper collection
  programs.noctalia.settings.wallpaper = {
    enabled = true;

    # Browse all NixOS-provided wallpaper images.
    directory = "/run/current-system/sw/share/backgrounds/nixos";

    # Initial wallpaper.
    default.path =
      "${pkgs.nixos-artwork.wallpapers.catppuccin-mocha.gnomeFilePath}";

    # Fill the screen while preserving image proportions.
    fill_mode = "crop";
  };

  programs.kitty.enable = true;
  programs.foot.enable = false;
  programs.fish.enable = true;
  programs.starship.enable = true;
  programs.git.enable = true;
  programs.yazi.enable = true;
  programs.btop.enable = true;
  programs.fzf.enable = true;
  programs.bat.enable = true;

  xdg.configFile."niri/config.kdl".source = ./niri/config.kdl;

  # Fcitx5 updates this profile. Keep it writable instead of symlinking it
  # into the read-only Nix store. Do not overwrite an existing user profile.
  home.activation.installFcitx5Profile = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    profile="$HOME/.config/fcitx5/profile"
    if [ -L "$profile" ]; then
      $DRY_RUN_CMD rm -f "$profile"
    fi
    if [ ! -e "$profile" ]; then
      $DRY_RUN_CMD mkdir -p "$(dirname "$profile")"
      $DRY_RUN_CMD cp ${fcitx5Profile} "$profile"
      $DRY_RUN_CMD chmod 0644 "$profile"
    fi
  '';

  # Rime Ice full Pinyin is the default schema; Xiaohe double Pinyin remains
  # available as an alternative. Learned data stays in the writable home.
  # home.file.".local/share/fcitx5/rime/default.custom.yaml".text = ''
  # patch:
  #   schema_list:
  #     - schema: rime_mint
  #     - schema: double_pinyin_flypy
  # '';

  # Create this RON file only on first login. `enabled` is the master
  # notification switch; keep it on and disable only the two dGPU events.
  # The copy remains user-writable so the GUI can save later changes.
  home.activation.configureRogDgpuNotifications = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    cfg="$HOME/.config/rog/rog-control-center.cfg"
    if [ -L "$cfg" ]; then
      $DRY_RUN_CMD rm -f "$cfg"
    fi
    if [ ! -e "$cfg" ]; then
      $DRY_RUN_CMD mkdir -p "$(dirname "$cfg")"
      $DRY_RUN_CMD cp ${rogControlCenterConfig} "$cfg"
      $DRY_RUN_CMD chmod 0644 "$cfg"
    fi
  '';

  # mpv's built-in select.lua reads menu.conf from the user's mpv config dir.
  # The tab characters below are intentional field separators.
  xdg.configFile."mpv/menu.conf".text = ''
    播放 / 暂停	cycle pause
    停止播放	stop
    前进 5 秒	seek 5
    后退 5 秒	seek -5
    切换全屏	cycle fullscreen

    播放列表	$playlist
    视频轨道	$video-tracks
    音频轨道	$audio-tracks
    字幕轨道	$sub-tracks
    章节	$chapters

    截图	screenshot video
    退出播放器	quit 0
  '';

  xdg.configFile."mpv/script-opts/context_menu.conf".text = ''
    font_size=26
    gap=0.25
    padding_x=22
    padding_y=12
    scale_with_window=no
    corner_radius=8
  '';

  xdg.configFile."mpv/mpv.conf".text = ''
    osd-font="Noto Sans CJK SC"
    idle=no
    keep-open=no
  '';

  home.packages = with pkgs; [
    eza
    fd
    ripgrep
    fastfetch
    jq
  ];

  systemd.user.services.thunar-settings = {
    Unit = {
      Description = "Configure Thunar preferences";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };

    Service = {
      Type = "oneshot";
      ExecStart = ''
        ${pkgs.xfce.xfconf}/bin/xfconf-query \
          -c thunar \
          -p /last-show-hidden \
          -n -t bool -s true
      '';
    };

    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };
}
