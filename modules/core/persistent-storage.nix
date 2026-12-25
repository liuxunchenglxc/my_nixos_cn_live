{ lib, pkgs, ... }:

let
  # These UUIDs identify the removable ZHITA SSD volumes.
  # Update them if either filesystem is recreated.
  homeUuid = "53fdb4c5-0702-4ccf-b25c-ba6c8c9f1bb8";
  sharedUuid = "6E2251F456626BE6";

  # Set only the mounted filesystem root's ownership. Never touch the
  # persistent user's home directory, its contents, or ext4 lost+found.
  initializePersistentHomeOwnership = pkgs.writeShellScript "initialize-persistent-home-ownership" ''
    set -eu
    echo "Setting persistent /home mount root ownership to nixos:users..."
    ${pkgs.coreutils}/bin/chown nixos:users /home
  '';
  # Persist only the Live user's password hash, not the complete /etc/shadow.
  # The file is root-readable only and lives on the optional persistent HOME.
  persistLivePasswordHash = pkgs.writeShellScript "persist-live-password-hash" ''
    set -eu

    state_dir=/home/.nixos-cn-live
    hash_file="$state_dir/nixos.password-hash"
    mode="''${1:-restore}"

    # The HOME volume is optional. Never write credentials to the temporary
    # root filesystem when the persistent volume is absent.
    if ! ${pkgs.systemd}/bin/systemctl is-active --quiet home.mount; then
      exit 0
    fi

    current_hash="$(${pkgs.gawk}/bin/awk -F: '$1 == "nixos" { print $2; exit }' /etc/shadow)"

    if [ "$mode" = "restore" ] && [ -r "$hash_file" ]; then
      saved_hash=""
      IFS= read -r saved_hash < "$hash_file" || true

      if [ "$saved_hash" != "$current_hash" ]; then
        ${pkgs.shadow}/bin/usermod --password "$saved_hash" nixos
      fi
      exit 0
    fi

    if [ "$mode" = "save" ] && [ -r "$hash_file" ]; then
      saved_hash=""
      IFS= read -r saved_hash < "$hash_file" || true
      if [ "$saved_hash" = "$current_hash" ]; then
        exit 0
      fi
    fi

    # On first boot, save the existing (normally empty) password state.
    # Later passwd changes update this file with the new hash. No plaintext
    # password is read or handled by this service.
    ${pkgs.coreutils}/bin/install -d -m 0700 -o 0 -g 0 "$state_dir"
    umask 077
    printf '%s\n' "$current_hash" > "$hash_file.tmp"
    ${pkgs.coreutils}/bin/mv -f "$hash_file.tmp" "$hash_file"
    ${pkgs.coreutils}/bin/chown 0:0 "$hash_file"
    ${pkgs.coreutils}/bin/chmod 0600 "$hash_file"
  '';
in
{
  # Optional persistent home. When the SSD is connected, mount it before
  # Home Manager activation and before greetd starts the graphical session.
  # When it is absent, keep the Live image's temporary /home and continue booting.
  fileSystems."/home" = {
    device = "/dev/disk/by-uuid/${homeUuid}";
    fsType = "ext4";
    options = [
      "nofail"
      "noatime"
      "x-systemd.device-timeout=5s"
    ];
  };

  # Cross-platform data volume shared with Windows.
  fileSystems."/data" = {
    device = "/dev/disk/by-uuid/${sharedUuid}";
    fsType = "ntfs3";
    options = [
      "nofail"
      "uid=1000"
      "gid=100"
      "fmask=0133"
      "dmask=0022"
      "x-systemd.device-timeout=5s"
    ];
  };

  # Ventoy exposes the ISO-host partition through a device-mapper mapping.
  # Ventoy 1.1.18+ provides the stable /dev/mapper/VentoyPart symlink.
  # This optional mount is attempted automatically and has no service dependencies.
  fileSystems."/ventoy" = {
    device = "/dev/mapper/VentoyPart";
    fsType = "ntfs3";
    options = [
      "nofail"
      "uid=1000"
      "gid=100"
      "fmask=0133"
      "dmask=0022"
    ];
  };

  # Home Manager normally adds RequiresMountsFor=/home/nixos. For this
  # removable HOME volume, order activation after the mount attempt without
  # making a missing disk a hard boot dependency.
  systemd.services.home-manager-nixos = {
    requires = [ "nixos-persistent-home-ownership.service" ];
    wants = [
      "home.mount"
      "nixos-persistent-home-ownership.service"
    ];
    after = [
      "home.mount"
      "nixos-persistent-home-ownership.service"
    ];
    unitConfig.RequiresMountsFor = lib.mkForce "";
  };

  # Initialize only the mounted /home directory itself before any consumer
  # accesses the persistent volume. The service is skipped when it is absent.
  systemd.services.nixos-persistent-home-ownership = {
    description = "Initialize persistent HOME ownership for the Live user";
    wantedBy = [ "multi-user.target" ];
    wants = [ "home.mount" ];
    after = [ "home.mount" ];
    unitConfig.ConditionPathIsMountPoint = "/home";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = initializePersistentHomeOwnership;
    };
  };

  # Refresh only the Live user's font directory after HOME is mounted
  # and Home Manager has activated. This deliberately leaves system font
  # caches untouched.
  systemd.services.nixos-user-font-cache = {
    description = "Refresh the Live user's font cache";
    wantedBy = [ "multi-user.target" ];
    wants = [ "home.mount" "home-manager-nixos.service" ];
    after = [ "home.mount" "home-manager-nixos.service" ];
    serviceConfig = {
      Type = "oneshot";
      User = "nixos";
      Group = "users";
      Environment = "HOME=/home/nixos";
      ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p /home/nixos/.local/share/fonts";
      ExecStart = "${pkgs.fontconfig}/bin/fc-cache -fv /home/nixos/.local/share/fonts";
    };
  };

  # Restore the saved hash at boot. If no hash has been saved yet, preserve
  # the current state so the first user-created password can be tracked.
  systemd.services.nixos-live-password-hash = {
    description = "Restore the NixOS Live user's password hash";
    wantedBy = [ "multi-user.target" ];
    requires = [ "nixos-persistent-home-ownership.service" ];
    wants = [
      "home.mount"
      "nixos-persistent-home-ownership.service"
    ];
    after = [
      "home.mount"
      "nixos-persistent-home-ownership.service"
    ];
    unitConfig.ConditionPathIsMountPoint = "/home";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${persistLivePasswordHash} restore";
    };
  };

  # Watch /etc/shadow for passwd changes and save only the nixos user's hash.
  # This is a separate unit from the boot restore so a new password is saved,
  # rather than overwritten by the previous persistent hash.
  systemd.services.nixos-live-password-hash-save = {
    description = "Save the NixOS Live user's updated password hash";
    requires = [ "nixos-persistent-home-ownership.service" ];
    wants = [
      "home.mount"
      "nixos-persistent-home-ownership.service"
    ];
    after = [
      "home.mount"
      "nixos-persistent-home-ownership.service"
      "nixos-live-password-hash.service"
    ];
    unitConfig.ConditionPathIsMountPoint = "/home";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${persistLivePasswordHash} save";
    };
  };

  systemd.paths.nixos-live-password-hash = {
    description = "Watch for Live user password changes";
    wantedBy = [ "multi-user.target" ];
    wants = [ "home.mount" ];
    after = [ "home.mount" ];
    pathConfig = {
      PathChanged = "/etc/shadow";
      Unit = "nixos-live-password-hash-save.service";
    };
  };

  # Do not present the desktop until the storage mount attempts and Home
  # Manager activation and password restoration have completed.
  systemd.services.greetd = {
    requires = [ "nixos-persistent-home-ownership.service" ];
    wants = [
      "home.mount"
      "nixos-persistent-home-ownership.service"
      "home-manager-nixos.service"
      "nixos-live-password-hash.service"
      "nixos-live-password-hash.path"
    ];
    after = [
      "home.mount"
      "nixos-persistent-home-ownership.service"
      "home-manager-nixos.service"
      "nixos-live-password-hash.service"
      "nixos-live-password-hash.path"
    ];
  };
}
