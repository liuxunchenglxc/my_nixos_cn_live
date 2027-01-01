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

      # Keep JetBrainsMono for Latin code, but prefer Sarasa for Chinese
      # whenever an application requests the generic monospace family.
      # This is particularly important for Waterfox, whose code blocks use
      # the browser's monospace font setting.
      localConf = ''
        <match target="pattern">
          <test name="family" qual="any">
            <string>monospace</string>
          </test>
          <test name="lang" compare="contains">
            <string>zh</string>
          </test>
          <edit name="family" mode="prepend" binding="strong">
            <string>Sarasa Mono SC</string>
          </edit>
        </match>
      '';
    };
  };

  environment.systemPackages = with pkgs; [
    adwaita-icon-theme
  ];
}
