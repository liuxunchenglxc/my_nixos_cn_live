{ pkgs, ... }:
{
  security.rtkit.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;
  };
  services.pulseaudio.enable = false;

  # Keep ALSA playback nodes awake. WirePlumber's default suspend timeout
  # powers down idle outputs, which can cause audible relay/pop clicks when
  # headphones wake up again.
  services.pipewire.wireplumber.extraConfig."99-disable-alsa-suspend" = {
    "monitor.alsa.rules" = [
      {
        matches = [
          { "node.name" = "~alsa_output.*"; }
          { "node.name" = "~alsa_input.*"; }
        ];
        actions.update-props = {
          "session.suspend-timeout-seconds" = 0;
        };
      }
    ];
  };

  hardware.bluetooth.enable = true;

  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  services.udisks2.enable = true;
  services.gvfs.enable = true;

  environment.systemPackages = with pkgs; [
    pavucontrol
    playerctl
    blueman # Optional standalone manager; Noctalia supplies the main panel UI.
  ];
}
