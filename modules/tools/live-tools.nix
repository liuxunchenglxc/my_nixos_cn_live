{ pkgs, inputs, ... }:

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

  # Niri-native monitor configuration GUI (GTK4/libadwaita).
  # Unlike wdisplays, this application uses Niri's own IPC and writes changes
  # only after the preview countdown is confirmed.
  niriDisplaySettings = pkgs.python3Packages.buildPythonApplication {
    pname = "niri-display-settings";
    version = "0.1.0";
    pyproject = true;
    src = inputs.niri-display-settings;

    build-system = [ pkgs.python3Packages.setuptools ];
    nativeBuildInputs = with pkgs; [
      gobject-introspection
      wrapGAppsHook4
    ];
    buildInputs = with pkgs; [
      gtk4
      libadwaita
    ];
    dependencies = [ pkgs.python3Packages.pygobject3 ];

    # Keep the Python console-script wrapper and add GTK's runtime environment.
    dontWrapGApps = true;
    preFixup = ''
      makeWrapperArgs+=("''${gappsWrapperArgs[@]}")
    '';

    postInstall = ''
      install -Dm644 ${inputs.niri-display-settings}/io.github.shorin_kiwata.NiriDisplaySettings.desktop \
        "$out/share/applications/io.github.shorin_kiwata.NiriDisplaySettings.desktop"
      install -Dm644 ${inputs.niri-display-settings}/icons/niri-display-settings.png \
        "$out/share/icons/hicolor/512x512/apps/niri-display-settings.png"
      install -Dm644 ${inputs.niri-display-settings}/LICENSE \
        "$out/share/licenses/niri-display-settings/LICENSE"
    '';

    pythonImportsCheck = [ "niri_display_settings" ];

    meta = with pkgs.lib; {
      description = "Niri-native display settings with safe preview and rollback";
      homepage = "https://github.com/SHORiN-KiWATA/niri-display-settings";
      license = licenses.mit;
      platforms = platforms.linux;
      mainProgram = "niri-display-settings";
    };
  };

  # WeChat: use a version-pinned community archive
  wechatPinned = pkgs.wechat.overrideAttrs (_: {
    src = pkgs.fetchurl {
      url = "https://github.com/Rodert/wechat-linux-versions/releases/download/v4.1.13.29/WeChatLinux_x86_64.deb";
      hash = "sha256-1bIcbiEYaliywv1BcSpO+Q+UUnNZMaa4UA6FxbCROws=";
    };
  });

  # WPS bundles Qt 5. Wayland-native Qt 6 input settings alone do not expose
  # the Qt 5 Fcitx platform-input-context plugin required by this application.
  wpsofficeWithFcitx = pkgs.symlinkJoin {
    name = "wpsoffice-cn-fcitx5";
    paths = [ pkgs.wpsoffice-cn ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      for executable in ${pkgs.wpsoffice-cn}/bin/*; do
        [ -x "$executable" ] || continue
        name="$(basename "$executable")"
        rm -f "$out/bin/$name"
        makeWrapper "$executable" "$out/bin/$name" \
          --set QT_IM_MODULE fcitx \
          --prefix QT_PLUGIN_PATH : "${pkgs.libsForQt5.fcitx5-qt}/${pkgs.libsForQt5.qtbase.qtPluginPrefix}"
      done
    '';
  };

  # Nixpkgs already provides WeMeet's Wayland screen-share hook and camera
  # EGL compatibility shim. Prefer Mesa's EGL vendor for its X11 camera/render
  # surfaces on hybrid NVIDIA/Wayland systems, while retaining that hook.
  wemeetWithMesaEgl = pkgs.symlinkJoin {
    name = "wemeet";
    paths = [ pkgs.wemeet ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      rm -f "$out/bin/wemeet"
      makeWrapper ${pkgs.wemeet}/bin/wemeet "$out/bin/wemeet" \
        --set __EGL_VENDOR_LIBRARY_FILENAMES \
          "${pkgs.mesa}/share/glvnd/egl_vendor.d/50_mesa.json"
    '';
  };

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
    niriDisplaySettings
    gnome-calculator
    kdePackages.kpat
    qbittorrent-enhanced

    # Office
    wpsofficeWithFcitx

    # PDF tools
    pdf4qt
    pdfarranger
    kdePackages.okular

    # 微信
    wechatPinned

    # 腾讯会议
    wemeetWithMesaEgl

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