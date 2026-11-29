{ pkgs, ... }:
{
  programs.firefox.enable = true;

  environment.systemPackages = with pkgs; [
    # Desktop applications
    kitty
    thunar
    thunar-volman
    thunar-archive-plugin
    tumbler
    file-roller
    mpv
    mpvScripts.mpris
    imv
    wdisplays
    gnome-calculator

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
