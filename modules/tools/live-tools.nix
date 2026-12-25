{ pkgs, ... }:

let
  # JPL DE440 planetary ephemeris
  de440 = pkgs.fetchurl {
    name = "linux_p1550p2650.440";
    url = "https://github.com/liuxunchenglxc/my_nixos_bins_version/releases/download/DE440-20261202/linux_p1550p2650.440";
    hash = "sha256-KZFVdtCmVVdmuZSFrDBW7kFeht9PzigmEcMa+zKa0GI=";
  };


  # Reassert Stellarium's DE440 settings immediately before every launch.
  stellariumConfigInit = pkgs.writeShellScript "stellarium-config-init" ''
    cfg="$HOME/.stellarium/config.ini"
    mkdir -p "$HOME/.stellarium"
    if [ -L "$cfg" ] || { [ -e "$cfg" ] && [ ! -w "$cfg" ]; }; then
      tmp="$(mktemp "$HOME/.stellarium/config.ini.migrate.XXXXXX")"
      if [ -r "$cfg" ]; then cp -L "$cfg" "$tmp"; else : > "$tmp"; fi
      rm -f "$cfg"
      mv "$tmp" "$cfg"
    fi
    touch "$cfg"
    chmod u+rw "$cfg"
    ${pkgs.python3}/bin/python3 - "$cfg" <<'PY'
import re
import sys
from pathlib import Path

path = Path(sys.argv[1])
lines = path.read_text(encoding="utf-8").splitlines() if path.exists() else []

def ensure_settings(lines, section_name, settings):
    result, active, found, written = [], False, False, set()
    def append_missing():
        for key, value in settings.items():
            if key not in written:
                result.append(f"{key}={value}")
                written.add(key)
    for line in lines:
        section = re.match(r"^\s*\[([^\]]+)\]\s*$", line)
        if section:
            if active:
                append_missing()
            active = section.group(1).strip().lower() == section_name.lower()
            found |= active
            result.append(line)
            continue
        if active:
            match = re.match(r"^\s*([a-zA-Z0-9_]+)\s*=", line)
            if match:
                key = match.group(1).lower()
                if key in settings:
                    if key not in written:
                        result.append(f"{key}={settings[key]}")
                        written.add(key)
                    continue
        result.append(line)
    if active:
        append_missing()
    if not found:
        if result and result[-1].strip():
            result.append("")
        result.append(f"[{section_name}]")
        append_missing()
    return result

lines = ensure_settings(lines, "astro", {
    "flag_use_de440": "true",
    "de440_path": "${de440}",
})
lines = ensure_settings(lines, "localization", {
    "app_locale": "zh_CN",
    "sky_locale": "zh_CN",
})
path.write_text("\n".join(lines) + "\n", encoding="utf-8")
path.chmod(0o644)
PY
  '';

  # Bundle DE440 and configure the active user's Stellarium profile.
  stellariumWithDE440 = pkgs.symlinkJoin {
    name = "stellarium-with-de440";

    paths = [ pkgs.stellarium ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      mkdir -p "$out/share/stellarium/ephem"
      ln -s ${de440} "$out/share/stellarium/ephem/linux_p1550p2650.440"
      rm -f "$out/bin/stellarium"
      makeWrapper ${pkgs.stellarium}/bin/stellarium "$out/bin/stellarium" \
        --run ${stellariumConfigInit}
    '';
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

  # pdf4qt 1.5.2 uses QFileInfo in pdfitemmodels.cpp but omits its
  # defining Qt header. Preserve the source file's UTF-8 BOM when adding it.
  pdf4qtWithQFileInfoFix = pkgs.pdf4qt.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      source_file="Pdf4QtLibWidgets/sources/pdfitemmodels.cpp"
      ${pkgs.python3}/bin/python3 - "$source_file" <<'PY'
import sys
from pathlib import Path

path = Path(sys.argv[1])
data = path.read_bytes()
include = b"#include <QFileInfo>"
if include not in data:
    bom = b"\xef\xbb\xbf" if data.startswith(b"\xef\xbb\xbf") else b""
    source = data[len(bom):]
    newline = source.find(b"\n")
    if newline < 0:
        source = source + b"\n"
        newline = len(source) - 1
    source = source[:newline + 1] + include + b"\n" + source[newline + 1:]
    path.write_bytes(bom + source)
PY
    '';
  });

  # Keep Nixpkgs' camera fix and Wayland screen-share hook. Force the Qt
  # client onto XWayland/XCB; leave XDG_SESSION_TYPE=wayland so the upstream
  # wrapper still loads its share hook. GLVND selects the EGL vendor normally.
  wemeetXcb = pkgs.symlinkJoin {
    name = "wemeet";
    paths = [ pkgs.wemeet ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      rm -f "$out/bin/wemeet"
      makeWrapper ${pkgs.wemeet}/bin/wemeet "$out/bin/wemeet" \
        --set QT_QPA_PLATFORM xcb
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
    guvcview # Independent UVC/V4L2 webcam preview and capture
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
    featherpad # Lightweight Qt plain-text editor
    kdePackages.kpat
    qbittorrent-enhanced

    # Office
    wpsofficeWithFcitx

    # PDF tools
    pdf4qtWithQFileInfoFix
    pdfarranger
    kdePackages.okular

    # 微信
    wechatPinned

    # 腾讯会议
    wemeetXcb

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
    tree
    yazi
    unzip
    zip
    file

    # Thunar configuration utility
    xfconf
  ];
}