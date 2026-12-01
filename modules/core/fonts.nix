{ pkgs, ... }:

{
  fonts = {
    packages = with pkgs; [
      # CJK fonts
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      noto-fonts-color-emoji

      # CJK alternatives
      sarasa-gothic
      lxgw-wenkai
      lxgw-fusionkai
      smiley-sans

      # Programming fonts
      nerd-fonts.jetbrains-mono

      # Microsoft Office compatibility
      corefonts
      winePackages.fonts
      vista-fonts-chs
      texlivePackages.fandol
    ];

    fontconfig = {
      enable = true;

      defaultFonts = {
        sansSerif = [ "Sarasa UI SC" "Noto Sans CJK SC" "Noto Sans" ];
        serif = [ "Noto Serif CJK SC" "Noto Serif" ];
        monospace = [ "JetBrainsMono Nerd Font" "Sarasa Mono SC" "Noto Sans Mono CJK SC" ];
        emoji = [ "Noto Color Emoji" ];
      };
    };
  };

  environment.systemPackages = with pkgs; [
    adwaita-icon-theme
  ];
}