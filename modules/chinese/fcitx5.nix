{ lib, pkgs, ... }:
{
  # Allow only the reviewed Moegirl dictionary data and the ROG-only NVIDIA
  # driver package. Do not enable all unfree packages.
  nixpkgs.config.allowUnfreePredicate = pkg:
    builtins.elem (lib.getName pkg) [
      "rime-moegirl"
      "nvidia-x11"
    ];

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      addons = with pkgs; [
        fcitx5-gtk
        (fcitx5-rime.override {
          rimeDataPkgs = [ rime-ice rime-zhwiki rime-moegirl ];
        })
      ];
    };
  };

  # Wayland-native text-input is preferred. Do not globally force
  # GTK_IM_MODULE=fcitx: that can break GTK applications using text-input-v3.
  environment.sessionVariables = {
    XMODIFIERS = "@im=fcitx";
    QT_IM_MODULES = "wayland;fcitx";
    SDL_IM_MODULE = "fcitx";
    GLFW_IM_MODULE = "ibus";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";
    NIXOS_OZONE_WL = "1";
  };
}
