{ pkgs, ... }:

let
  # JPL DE440 planetary ephemeris
  de440 = pkgs.fetchurl {
    name = "linux_p1550p2650.440";
    url = "https://github.com/liuxunchenglxc/my_nixos_bins_version/releases/download/DE440-20261202/linux_p1550p2650.440";
    hash = "sha256-KZFVdtCmVVdmuZSFrDBW7kFeht9PzigmEcMa+zKa0GI=";
  };

  # Extend Stellarium with DE440 without rebuilding Stellarium
  stellariumWithDE440 = pkgs.symlinkJoin {
    name = "stellarium-with-de440";

    paths = [
      pkgs.stellarium
    ];

    postBuild = ''
      mkdir -p "$out/share/stellarium/ephem"

      ln -s ${de440} \
        "$out/share/stellarium/ephem/linux_p1550p2650.440"
    '';
  };

  # WeChat: use a version-pinned community archive
  wechatPinned = pkgs.wechat.overrideAttrs (_: {
    src = pkgs.fetchurl {
      url = "https://github.com/Rodert/wechat-linux-versions/releases/download/v4.1.13.29/WeChatLinux_x86_64.deb";
      hash = "sha256-1bIcbiEYaliywv1BcSpO+Q+UUnNZMaa4UA6FxbCROws=";
    };
  });

in
{
  programs.firefox.enable = true;

  services.jackett.enable = true;
  services.flaresolverr.enable = true;

  # Steam
  programs.steam.enable = true;
  
  # KDE Connect
  programs.kdeconnect.enable = true;

  environment.systemPackages = with pkgs; [
    # Desktop applications
    kitty
    thunar
    thunar-volman
    thunar-archive-plugin
    tumbler
    file-roller
    (mpv.override {
      scripts = [
        mpvScripts.mpris
      ];
    })
    imv
    wdisplays
    gnome-calculator
    kdePackages.kpat
    qbittorrent-enhanced

    # Office
    wpsoffice-cn

    # PDF tools
    pdf4qt
    pdfarranger
    kdePackages.okular

    # 微信
    wechatPinned

    # 腾讯会议
    wemeet

    # Raster graphics
    gimp

    # Vector graphics
    inkscape

    # Digital painting
    krita

    # Photography
    darktable
    digikam

    # Music player
    fooyin

    # Music metadata
    picard

    # Audio editing
    audacity

    # MIDI editing
    rosegarden

    # Astronomy
    stellariumWithDE440

    # Disk and filesystem maintenance
    gparted
    gnome-disk-utility
    parted
    gptfdisk
    dosfstools
    e2fsprogs
    btrfs-progs
    exfatprogs
    ntfs3g
    cryptsetup
    lvm2
    mdadm
    smartmontools
    nvme-cli

    # Hardware and diagnostics
    pciutils
    usbutils
    lshw
    dmidecode
    lm_sensors
    brightnessctl

    # Wayland utilities
    grim
    slurp
    wl-clipboard

    # Developer / shell tools
    git
    neovim
    curl
    wget
    jq
    btop
    fastfetch
    fzf
    ripgrep
    fd
    bat
    eza
    yazi
    unzip
    zip
    file

    # Thunar configuration utility
    xfconf
  ];
}