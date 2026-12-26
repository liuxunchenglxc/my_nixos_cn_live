{ config, pkgs, ... }:
let
  niriTouchpadToggle = pkgs.writeShellScriptBin "niri-toggle-touchpad" ''
    set -euo pipefail

    runtime_dir="''${XDG_RUNTIME_DIR:?}/niri-touchpad-toggle"
    ${pkgs.coreutils}/bin/mkdir -p "$runtime_dir"

    # Serialize repeated key presses so state and config cannot race.
    exec 9>"$runtime_dir/touchpad-toggle.lock"
    ${pkgs.util-linux}/bin/flock -x 9

    state_file="$runtime_dir/touchpad-state"
    config_file="$runtime_dir/touchpad-config.kdl"
    tmp_file="$runtime_dir/touchpad-config.$BASHPID.tmp"
    state_tmp="$runtime_dir/touchpad-state.$BASHPID.tmp"
    cleanup() {
      ${pkgs.coreutils}/bin/rm -f "$tmp_file" "$state_tmp"
    }
    trap cleanup EXIT

    current_state=enabled
    if [ -r "$state_file" ]; then
      IFS= read -r current_state < "$state_file" || true
    fi

    case "$current_state" in
      enabled)
        next_state=disabled
        ${pkgs.gawk}/bin/awk '
          /^[[:space:]]*touchpad[[:space:]]*\{$/ {
            print
            print "    off"
            found++
            next
          }
          { print }
          END {
            if (found != 1) exit 1
          }
        ' ${../../home/niri/config.kdl} > "$tmp_file"
        ;;
      disabled)
        next_state=enabled
        ${pkgs.coreutils}/bin/cp ${../../home/niri/config.kdl} "$tmp_file"
        ;;
      *)
        printf '无效的触摸板状态：%s\n' "$current_state" >&2
        exit 1
        ;;
    esac

    ${pkgs.niri}/bin/niri validate --config "$tmp_file"
    ${pkgs.coreutils}/bin/mv -f "$tmp_file" "$config_file"
    ${pkgs.niri}/bin/niri msg action load-config-file --path "$config_file"

    printf '%s\n' "$next_state" > "$state_tmp"
    ${pkgs.coreutils}/bin/mv -f "$state_tmp" "$state_file"
    trap - EXIT
    cleanup
  '';
in
{
  # Enable Qt 5/6 plugin discovery and provide a consistent dark widget style.
  qt = {
    enable = true;
    platformTheme = "qt5ct";
    style = "adwaita-dark";
  };

  # Qt's own QFileDialog is separate from the XDG FileChooser portal. Tell
  # qt5ct/qt6ct to delegate standard dialogs to the portal so supported Qt
  # applications use the same GTK-backed chooser as other desktop clients.
  # These /etc/xdg defaults remain user-overridable in ~/.config/qt{5,6}ct.
  environment.etc."xdg/qt5ct/qt5ct.conf".text = ''
    [Appearance]
    standard_dialogs=xdgdesktopportal
  '';
  environment.etc."xdg/qt6ct/qt6ct.conf".text = ''
    [Appearance]
    standard_dialogs=xdgdesktopportal
  '';

  programs.niri.enable = true;
  # Niri's systemd user service must inherit the environment imported by
  # niri-session rather than having NixOS replace it with a stripped PATH.
  systemd.user.services.niri.enableDefaultPath = false;

  # Keep automatic login into the normal Niri session. ReGreet is the
  # graphical recovery/login screen if that session exits; unlike tuigreet,
  # it does not expose a text-mode prompt during the VT handoff.
  services.displayManager.regreet = {
    enable = true;
    theme.name = "Adwaita-dark";
    font = {
      package = pkgs.sarasa-gothic;
      name = "Sarasa UI SC";
      size = 14;
    };
    iconTheme.name = "Adwaita";
    cursorTheme.name = "Adwaita";
  };

  services.greetd = {
    enable = true;
    settings.initial_session = {
      command = "${config.programs.niri.package}/bin/niri-session";
      user = "nixos";
    };
  };

  security.polkit.enable = true;
  programs.dconf.enable = true;
  security.pam.services.swaylock = { };
  services.gnome.gnome-keyring.enable = true;
  # The session is entered through greetd (not the conventional `login` PAM
  # service), so opt in to the keyring PAM hook for greetd as well.
  security.pam.services.greetd.enableGnomeKeyring = true;

  # polkit-gnome installs its executable under libexec rather than bin;
  # start it as a graphical-session user service with an explicit store path.
  systemd.user.services.polkit-gnome-authentication-agent-1 = {
    description = "Polkit GNOME Authentication Agent";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
      Restart = "on-failure";
      RestartSec = 1;
    };
  };

  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-gnome
    ];
    config.niri = {
      default = [ "gnome" "gtk" ];
      "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
      "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
    };
  };

  environment.systemPackages = with pkgs; [
    niriTouchpadToggle
    xwayland-satellite
    swaylock
    swayidle
    mission-center
  ];
}
