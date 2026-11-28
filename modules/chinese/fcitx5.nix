{ lib, pkgs, ... }:
{
  # rime-moegirl contains Moegirl Wiki data under CC BY-NC-SA 3.0.
  # Allow only this specifically reviewed package; do not enable all unfree packages.
  nixpkgs.config.allowUnfreePredicate = pkg:
    builtins.elem (lib.getName pkg) [ "rime-moegirl" ];

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      addons = with pkgs; [
        fcitx5-gtk
        (fcitx5-rime.override {
          # Keep the base Rime data as well as the preconfigured schemas.
          # The schemas alone are not a substitute for the engine's base data.
          rimeDataPkgs = [ rime-data rime-ice rime-zhwiki rime-moegirl ];
        })
      ];
    };
  };

  # Keep GTK on its native Wayland text-input path. The NixOS Fcitx5 module
  # supplies XMODIFIERS and Qt integration; forcing GTK_IM_MODULE globally can
  # break native GTK Wayland input on compositors using text-input-v3.
  environment.sessionVariables = {
    XMODIFIERS = "@im=fcitx";
    QT_IM_MODULES = "wayland;fcitx";
    SDL_IM_MODULE = "fcitx";
    GLFW_IM_MODULE = "ibus";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";
    NIXOS_OZONE_WL = "1";
  };
}
