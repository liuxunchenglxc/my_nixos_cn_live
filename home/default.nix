{ lib, pkgs, inputs, ... }:
let
  # Fcitx5 updates the active input method in this profile. Seed it as a
  # writable user file instead of an immutable Home Manager store symlink.
  fcitx5Profile = pkgs.writeText "fcitx5-profile" ''
    [Groups/0]
    Name=Default
    Default Layout=us
    DefaultIM=rime

    [Groups/0/Items/0]
    Name=rime
    Layout=

    [Groups/0/Items/1]
    Name=keyboard-us
    Layout=

    [GroupOrder]
    0=Default
  '';

  # Disable the dGPU notification toggle in ROG Control Center only.
  # The app writes this RON file while running, so seed a writable user file.
  rogControlCenterConfig = pkgs.writeText "rog-control-center.cfg" ''
    (
      notifications: (
        enabled: false,
      ),
    )
  '';
in
{
  imports = [ inputs.noctalia.homeModules.default ];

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

  programs.kitty.enable = true;
  programs.foot.enable = true;
  programs.fish.enable = true;
  programs.starship.enable = true;
  programs.git.enable = true;
  programs.yazi.enable = true;
  programs.btop.enable = true;
  programs.fzf.enable = true;
  programs.bat.enable = true;

  xdg.configFile."niri/config.kdl".source = ./niri/config.kdl;

  # Fcitx5 profile is seeded by a writable activation file below, because
  # Fcitx5 itself updates this file when the active engine changes.

  # Rime Ice full Pinyin is the first/default schema. Double Pinyin Flypy is
  # also available for users who prefer Xiaohe Double Pinyin.
  home.file.".local/share/fcitx5/rime/default.custom.yaml".text = ''
    patch:
      # Load the upstream Rime Ice defaults (key bindings, punctuation,
      # and schema presets), then expose full Pinyin and Xiaohe double Pinyin.
      __include: rime_ice_suggestion:/
      schema_list:
        - schema: rime_ice
        - schema: double_pinyin_flypy
  '';

  # MPV's upstream select/context-menu script reads these config files from
  # ~/.config/mpv. Keep its tab-delimited menu out of a Nix multiline string.
  xdg.configFile."mpv/mpv.conf".source = ./mpv/mpv.conf;
  xdg.configFile."mpv/script-opts/context_menu.conf".source = ./mpv/context_menu.conf;
  xdg.configFile."mpv/menu.conf".source = ./mpv/menu.conf;

  # Fcitx5 writes its profile while changing engines. Replace only an old HM
  # symlink, then seed a writable profile once and retain later user changes.
  home.activation.prepareFcitx5Profile = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    $DRY_RUN_CMD mkdir -p "$HOME/.config/fcitx5"

    if [ -L "$HOME/.config/fcitx5/profile" ]; then
      $DRY_RUN_CMD rm -f "$HOME/.config/fcitx5/profile"
    fi
    if [ ! -e "$HOME/.config/fcitx5/profile" ]; then
      $DRY_RUN_CMD install -m 0644 "${fcitx5Profile}" "$HOME/.config/fcitx5/profile"
    fi
  '';

  # ROGCC writes its own config while running. Seed it once as a normal
  # writable file, and retain any subsequent user-side changes on activation.
  home.activation.prepareRogControlCenterConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    $DRY_RUN_CMD mkdir -p "$HOME/.config/rog"

    if [ -L "$HOME/.config/rog/rog-control-center.cfg" ]; then
      $DRY_RUN_CMD rm -f "$HOME/.config/rog/rog-control-center.cfg"
    fi
    if [ ! -e "$HOME/.config/rog/rog-control-center.cfg" ]; then
      $DRY_RUN_CMD install -m 0644 "${rogControlCenterConfig}" "$HOME/.config/rog/rog-control-center.cfg"
    fi
  '';

  home.packages = with pkgs; [
    eza
    fd
    ripgrep
    fastfetch
    jq
  ];
}
