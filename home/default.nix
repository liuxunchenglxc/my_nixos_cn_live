{ pkgs, inputs, ... }:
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

  # Fcitx5 profile selects Rime as the default input method.
  home.file.".config/fcitx5/profile".text = ''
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

  # Rime Ice full Pinyin is the first/default schema. Its bundled
  # double_pinyin_flypy schema is also available for users who prefer
  # Xiaohe Double Pinyin. This is NOT the separate Xiaohe Shape-code scheme.
  # Rime writes learned words and user dictionaries to the live user's home.
  home.file.".local/share/fcitx5/rime/default.custom.yaml".text = ''
    patch:
      schema_list:
        - schema: rime_ice
        - schema: double_pinyin_flypy
  '';

  home.packages = with pkgs; [
    eza
    fd
    ripgrep
    fastfetch
    jq
  ];
}
