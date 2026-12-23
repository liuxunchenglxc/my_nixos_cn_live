
{ lib, pkgs, ... }:

let
  # Manually maintain Waterfox version and hash.
  # Update these two values when you decide to upgrade.
  version = "6.7.10";
  hash = "sha256-4isA7CxStT2NgnkUcqDn02yC7o74j3qmwRJXdFOqrrc=";

  # Install the official FDM extension through Waterfox's Firefox-compatible
  # Enterprise Policies support. This is equivalent to Firefox's
  # programs.firefox.policies.ExtensionSettings entry.
  fdmExtensionPolicies = pkgs.writeText "waterfox-policies.json" (builtins.toJSON {
    policies = {
      ExtensionSettings = {
        "fdm_ffext2@freedownloadmanager.org" = {
          installation_mode = "force_installed";
          install_url = "https://addons.mozilla.org/firefox/downloads/latest/free-download-manager-addon/latest.xpi";
        };
      };
    };
  });

  libPath = pkgs.lib.makeLibraryPath (with pkgs; [
    stdenv.cc.cc.lib
    zlib
    glib
    gtk3
    atk
    cairo
    gdk-pixbuf
    pango
    fontconfig
    freetype
    dbus
    dbus-glib
    libx11
    libxcomposite
    libxcursor
    libxdamage
    libxext
    libxfixes
    libxi
    libxrandr
    libxrender
    libxt
    libxtst
    libxcb
    libxscrnsaver

    wayland
    libxkbcommon
    libGL

    alsa-lib
    libpulseaudio
    pipewire
    ffmpeg
    cups
    libva
    pciutils
    udev
    curl
  ]);

  waterfox = pkgs.stdenv.mkDerivation {
    pname = "waterfox";
    inherit version;

    src = pkgs.fetchurl {
      url = "https://cdn.waterfox.com/waterfox/releases/${version}/Linux_x86_64/waterfox-${version}.tar.bz2";
      inherit hash;
    };

    sourceRoot = ".";

    dontConfigure = true;
    dontBuild = true;

    nativeBuildInputs = with pkgs; [
      patchelf
      wrapGAppsHook3
      makeWrapper
      copyDesktopItems
      file
    ];

    buildInputs = with pkgs; [
      gtk3
      adwaita-icon-theme
      gsettings-desktop-schemas
    ];

    installPhase = ''
      runHook preInstall

      mkdir -p "$out/lib/waterfox" "$out/bin"

      cp -r waterfox/. "$out/lib/waterfox/"

      # Waterfox reads Firefox-compatible Enterprise Policies from
      # <application-directory>/distribution/policies.json.
      install -Dm644 ${fdmExtensionPolicies} \
        "$out/lib/waterfox/distribution/policies.json"

      INTERPRETER="$(cat "$NIX_CC/nix-support/dynamic-linker")"

      # Patch every executable ELF in the upstream tree, not just a
      # hand-maintained list of launchers. Only ELF files with PT_INTERP need
      # an interpreter rewrite; shell launchers and shared libraries are left
      # untouched.
      while IFS= read -r -d "" binary; do
        if [[ "$(file -b "$binary")" == ELF* ]] \
          && patchelf --print-interpreter "$binary" >/dev/null 2>&1; then
          patchelf --set-interpreter "$INTERPRETER" "$binary"
        fi
      done < <(find "$out/lib/waterfox" -type f -perm /111 -print0)

      makeWrapper \
        "$out/lib/waterfox/waterfox" \
        "$out/bin/waterfox" \
        --prefix LD_LIBRARY_PATH : "/run/opengl-driver/lib:${libPath}:$out/lib/waterfox" \
        --set MOZ_APP_LAUNCHER "waterfox"

      if [ -f "$out/lib/waterfox/browser/chrome/icons/default/default128.png" ]; then
        install -Dm644 \
          "$out/lib/waterfox/browser/chrome/icons/default/default128.png" \
          "$out/share/icons/hicolor/128x128/apps/waterfox.png"
      fi

      runHook postInstall
    '';

    desktopItems = [
      (pkgs.makeDesktopItem {
        name = "waterfox";
        exec = "waterfox %u";
        icon = "waterfox";
        desktopName = "Waterfox";
        genericName = "Web Browser";
        categories = [ "Network" "WebBrowser" ];
        mimeTypes = [
          "text/html"
          "text/xml"
          "application/xhtml+xml"
          "x-scheme-handler/http"
          "x-scheme-handler/https"
        ];
      })
    ];

    meta = {
      description = "Waterfox privacy-focused web browser";
      homepage = "https://www.waterfox.com";
      license = lib.licenses.mpl20;
      platforms = [ "x86_64-linux" ];
      mainProgram = "waterfox";
    };
  };

in
{
  environment.systemPackages = [
    waterfox
  ];
}
