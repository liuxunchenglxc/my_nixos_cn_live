{ pkgs, inputs, ... }:
let
  pythonWithGtk = pkgs.python3.withPackages (pythonPackages: [
    pythonPackages.pygobject3
  ]);

  niriDisplaySettings = pkgs.stdenvNoCC.mkDerivation {
    pname = "niri-display-settings";
    version = "unstable";
    src = inputs.niri-display-settings;

    nativeBuildInputs = [
      pkgs.makeWrapper
      pkgs.wrapGAppsHook4
      pkgs.gobject-introspection
    ];
    buildInputs = [
      pkgs.gtk4
      pkgs.libadwaita
    ];
    dontBuild = true;

    installPhase = ''
      runHook preInstall
      install -d "$out/share/niri-display-settings" "$out/bin"
      install -d "$out/share/applications"
      install -d "$out/share/icons/hicolor/512x512/apps"
      cp -R "$src"/. "$out/share/niri-display-settings/"

      # The upstream launcher is kept intact; add the pinned Python runtime
      # and import path rather than relying on /usr/bin/env or host packages.
      makeWrapper "$out/share/niri-display-settings/niri-display-settings" \
        "$out/bin/niri-display-settings" \
        --prefix PATH : "${pythonWithGtk}/bin" \
        --prefix PYTHONPATH : "$out/share/niri-display-settings"

      install -m 0644 \
        "$src/io.github.shorin_kiwata.NiriDisplaySettings.desktop" \
        "$out/share/applications/io.github.shorin_kiwata.NiriDisplaySettings.desktop"
      install -m 0644 "$src/icons/niri-display-settings.png" \
        "$out/share/icons/hicolor/512x512/apps/niri-display-settings.png"
      runHook postInstall
    '';
  };
in
{
  programs.firefox.enable = true;

  environment.systemPackages = with pkgs; [
    # Desktop applications. Kitty and Foot are also Niri keybinding targets,
    # so keep them in the system profile rather than relying only on HM PATH.
    kitty
    foot
    thunar
    thunar-volman
    thunar-archive-plugin
    tumbler
    file-roller
    mpv
    imv
    gnome-calculator
    niriDisplaySettings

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

    # Wayland screenshot and clipboard utilities
    grim
    slurp
    wl-clipboard
    cliphist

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
  ];
}
