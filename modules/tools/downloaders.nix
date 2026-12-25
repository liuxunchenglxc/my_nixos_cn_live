{ config, lib, pkgs, inputs, ... }:

let
  jackettCfg = config.services.jackett;
  flaresolverrEnabled = config.services.flaresolverr.enable;

  # This LiveCD has one interactive account, defined by home/default.nix.
  qbtUser = "nixos";
  qbtHome = "/home/nixos";
  jackettDataDir = "${qbtHome}/.local/share/jackett";

  fdmPackage = (pkgs.callPackage "${inputs.fdm}/freedownloadmanager.nix" { }).overrideAttrs (_: {
    version = "6.36.0";

    src = pkgs.fetchurl {
      url = "https://github.com/liuxunchenglxc/my_nixos_bins_version/releases/download/FDM_6.36.0/freedownloadmanager.deb";
      hash = "sha256-XLFyp12RtIuDC1JO/sojFXk0WJX833bVesaocwi9CDI=";
    };
  });

  fdmManifest = pkgs.writeText "fdm-firefox-native-host.json" (builtins.toJSON {
    name = "org.freedownloadmanager.fdm5.cnh";
    description = "Free Download Manager";
    path = "${fdmPackage}/freedownloadmanager/wenativehost";
    type = "stdio";
    allowed_extensions = [ "fdm_ffext2@freedownloadmanager.org" ];
  });

  fdmNativeHostPackage = pkgs.runCommand "fdm-firefox-native-host" { } ''
    install -D -m 0644 ${fdmManifest} \
      "$out/lib/mozilla/native-messaging-hosts/org.freedownloadmanager.fdm5.cnh.json"
  '';

in
{
  # Jackett's state belongs on the persistent HOME volume, not the ephemeral
  # Live system's /var/lib. The service recreates the directory after HOME is
  # mounted because systemd-tmpfiles may have run before the removable volume.
  services.jackett.dataDir = jackettDataDir;

  systemd.services.jackett = lib.mkIf jackettCfg.enable {
    requires = [ "nixos-persistent-home-ownership.service" ];
    wants = [
      "home.mount"
      "nixos-persistent-home-ownership.service"
    ];
    after = [
      "home.mount"
      "nixos-persistent-home-ownership.service"
      "home-manager-nixos.service"
    ];
    unitConfig.ConditionPathIsMountPoint = "/home";
    serviceConfig = {
      # Run this one preparation command as root; Jackett itself remains the
      # unprivileged jackett user. Allow writes only beneath the shared parent.
      ExecStartPre = lib.mkBefore [
        "+${pkgs.coreutils}/bin/install -d -o ${jackettCfg.user} -g ${jackettCfg.group} -m 0700 ${jackettDataDir}"
      ];
      ReadWritePaths = lib.mkForce [ "${qbtHome}/.local/share" ];
    };
  };

  # Python is also required by qBittorrent's search-plugin runner.
  environment.systemPackages = [ fdmPackage pkgs.python3 ];

  # Install FDM's official Firefox extension and register its Native Messaging Host.
  programs.firefox.nativeMessagingHosts.packages = [ fdmNativeHostPackage ];
  programs.firefox.policies.ExtensionSettings."fdm_ffext2@freedownloadmanager.org" = {
    installation_mode = "force_installed";
    install_url = "https://addons.mozilla.org/firefox/downloads/latest/free-download-manager-addon/latest.xpi";
  };

  # Read Jackett's generated API key and configure qBittorrent's local plugin.
  systemd.services.jackett-qbittorrent-bootstrap = lib.mkIf jackettCfg.enable {
    description = "Configure Jackett, FlareSolverr and qBittorrent search integration";
    requires = [
      "nixos-persistent-home-ownership.service"
      "jackett.service"
    ];
    wants = [
      "home.mount"
      "nixos-persistent-home-ownership.service"
    ] ++ lib.optional flaresolverrEnabled "flaresolverr.service";
    after = [
      "home.mount"
      "nixos-persistent-home-ownership.service"
      "home-manager-nixos.service"
      "jackett.service"
    ] ++ lib.optional flaresolverrEnabled "flaresolverr.service";
    unitConfig.ConditionPathIsMountPoint = "/home";
    environment = {
      JACKETT_DATA_DIR = jackettCfg.dataDir;
      JACKETT_URL = "http://127.0.0.1:${toString jackettCfg.port}";
      FLARESOLVERR_ENABLED = if flaresolverrEnabled then "1" else "0";
      FLARESOLVERR_URL = "http://127.0.0.1:8191";
      QBT_USER = qbtUser;
      QBT_HOME = qbtHome;
      JACKETT_PLUGIN_SOURCE = "${inputs.qbittorrent-search-plugins}/nova3/engines/jackett.py";
    };
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.python3}/bin/python3 ${../../scripts/jackett-qbittorrent-bootstrap.py}";
      TimeoutStartSec = "6min";
    };
  };

  # Run bootstrap asynchronously so a slow Jackett startup never blocks the desktop.
  systemd.timers.jackett-qbittorrent-bootstrap = lib.mkIf jackettCfg.enable {
    description = "Periodically synchronize Jackett with qBittorrent";
    wantedBy = [ "timers.target" ];
    # Do not start the boot-delay countdown until the user's Home Manager
    # activation has completed; the bootstrap writes into the user's XDG tree.
    after = [ "home-manager-nixos.service" ];
    timerConfig = {
      OnBootSec = "10s";
      OnUnitActiveSec = "30min";
      Unit = "jackett-qbittorrent-bootstrap.service";
    };
  };

  # Add all public indexers with their default settings in the background.
  # The timer retries failed/unreachable indexers; it does not block the desktop.
  systemd.services.jackett-public-indexers = lib.mkIf jackettCfg.enable {
    description = "Enable Jackett public indexers with their default settings";
    requires = [
      "jackett.service"
      "nixos-persistent-home-ownership.service"
    ];
    after = [
      "jackett.service"
      "nixos-persistent-home-ownership.service"
    ];
    unitConfig.ConditionPathIsMountPoint = "/home";
    environment.JACKETT_URL = "http://127.0.0.1:${toString jackettCfg.port}";
    environment.JACKETT_DATA_DIR = jackettCfg.dataDir;
    serviceConfig = {
      Type = "oneshot";
      User = jackettCfg.user;
      Group = jackettCfg.group;
      ExecStart = "${pkgs.python3}/bin/python3 ${../../scripts/jackett-enable-public-indexers.py}";
      TimeoutStartSec = "2h";
    };
  };

  systemd.timers.jackett-public-indexers = lib.mkIf jackettCfg.enable {
    description = "Periodically retry unconfigured Jackett public indexers";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "3min";
      OnUnitActiveSec = "1h";
      Unit = "jackett-public-indexers.service";
    };
  };
}
