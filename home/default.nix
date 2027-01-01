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

  #### Rog Control Center disable dGPU notifications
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

  #### TexStudio CN
  texstudioConfigInit = pkgs.writeShellScript "texstudio-config-init" ''
    cfg="$HOME/.config/texstudio/texstudio.ini"

    mkdir -p "$HOME/.config/texstudio"

    ${pkgs.python3}/bin/python3 - "$cfg" <<'PY'
import re
import sys
from pathlib import Path

path = Path(sys.argv[1])
lines = path.read_text(encoding="utf-8").splitlines() if path.exists() else []

result = []
in_interface = False
interface_found = False
language_written = False

for line in lines:
    section = re.match(r"^\s*\[([^\]]+)\]\s*$", line)

    if section:
        if in_interface and not language_written:
            result.append("Language=zh_CN")
            language_written = True

        in_interface = (
            section.group(1).strip().lower() == "interface"
        )
        interface_found |= in_interface

        result.append(line)
        continue

    if in_interface and re.match(
        r"^\s*Language\s*=", line, re.IGNORECASE
    ):
        if not language_written:
            result.append("Language=zh_CN")
            language_written = True
        continue

    result.append(line)

if in_interface and not language_written:
    result.append("Language=zh_CN")

if not interface_found:
    if result and result[-1].strip():
        result.append("")

    result.extend([
        "[Interface]",
        "Language=zh_CN",
    ])

path.write_text("\n".join(result) + "\n", encoding="utf-8")
PY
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

  # KDE Connect daemon
  services.kdeconnect.enable = true;

  # TeXstudio Chinese interface
  home.activation.configureTeXstudio = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    $DRY_RUN_CMD ${texstudioConfigInit}
  '';

  # Use the same pinned Cachix package as the system profile. Without this,
  # the Home Manager module can silently select pkgs.noctalia from the root
  # nixpkgs input and install a second, different build into the user profile.
  programs.noctalia.package =
    inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;
  programs.noctalia.enable = true;
  programs.noctalia.settings.theme = {
    mode = "dark";
    source = "wallpaper";
    wallpaper_scheme = "soft";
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
  home.file."Pictures/Wallpapers".source = inputs.wallpapers;
  programs.noctalia.settings.wallpaper = {
    enabled = true;

    # Browse personal wallpaper collection.
    directory = "/home/nixos/Pictures/Wallpapers";

    # Default to the selected image from the personal wallpaper repository.
    default.path =
      "${inputs.wallpapers}/mick-haupt-6Ij_OHmhJgw-unsplash.jpg";

    fill_mode = "crop";
  };

  programs.kitty.enable = true;
  programs.foot.enable = false;
  programs.fish.enable = true;
  programs.starship.enable = true;
  programs.git.enable = true;

  # Home Manager normally links ~/.config/git/config into the Nix store.
  # Git writes global settings to this path, so convert that generated link
  # into a regular, user-owned file after link generation. Preserve any
  # existing Git settings while making the file writable by nixos.
  home.activation.makeGitConfigWritable = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    cfg="$HOME/.config/git/config"
    if [ -L "$cfg" ]; then
      $DRY_RUN_CMD mkdir -p "$(dirname "$cfg")"
      tmp="$cfg.migrate.$BASHPID"
      $DRY_RUN_CMD cp -L "$cfg" "$tmp"
      $DRY_RUN_CMD rm -f "$cfg"
      $DRY_RUN_CMD mv "$tmp" "$cfg"
    fi
    if [ ! -e "$cfg" ]; then
      $DRY_RUN_CMD mkdir -p "$(dirname "$cfg")"
      $DRY_RUN_CMD touch "$cfg"
    fi
    if [ -e "$cfg" ] && [ ! -L "$cfg" ]; then
      $DRY_RUN_CMD chmod u+rw "$cfg"
    fi
  '';

  programs.yazi.enable = true;
  programs.btop.enable = true;
  programs.fzf.enable = true;
  programs.bat.enable = true;

  # Niri resolves includes relative to the config file; use the absolute store path
  # so this continues to work when Home Manager links config.kdl into the home.
  xdg.configFile."niri/config.kdl".source = ./niri/config.kdl;

  # Fcitx5 updates this profile. Keep it writable instead of symlinking it
  # into the read-only Nix store. Do not overwrite an existing user profile.
  home.activation.installFcitx5Profile = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    profile="$HOME/.config/fcitx5/profile"
    if [ -L "$profile" ]; then
      # Migrate a readable legacy symlink to a regular writable file instead
      # of discarding a profile that may contain user-selected input methods.
      if [ -r "$profile" ]; then
        tmp="$profile.migrate.$BASHPID"
        $DRY_RUN_CMD cp -L "$profile" "$tmp"
        $DRY_RUN_CMD rm -f "$profile"
        $DRY_RUN_CMD mv "$tmp" "$profile"
      else
        $DRY_RUN_CMD rm -f "$profile"
      fi
    fi
    if [ ! -e "$profile" ]; then
      $DRY_RUN_CMD mkdir -p "$(dirname "$profile")"
      $DRY_RUN_CMD cp ${fcitx5Profile} "$profile"
      $DRY_RUN_CMD chmod 0644 "$profile"
    fi
    if [ -e "$profile" ] && [ ! -L "$profile" ]; then
      $DRY_RUN_CMD chmod u+rw "$profile"
    fi
  '';

  # Oh My Rime's rime_mint full-Pinyin schema is the default; Xiaohe
  # double Pinyin remains available as an alternative. Learned data stays in
  # the writable home.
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

  # Keep the tracked files under home/mpv as the single source of truth.
  xdg.configFile."mpv/menu.conf".source = ./mpv/menu.conf;
  xdg.configFile."mpv/script-opts/context_menu.conf".source = ./mpv/context_menu.conf;
  xdg.configFile."mpv/mpv.conf".source = ./mpv/mpv.conf;

  home.packages = with pkgs; [
    eza
    fd
    ripgrep
    fastfetch
    jq

    # LaTeX
    texliveFull
    texstudio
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
        ${pkgs.xfconf}/bin/xfconf-query \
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
