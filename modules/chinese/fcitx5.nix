
{ lib, pkgs, inputs, ... }:

let
  # Mintimate Rime configuration
  ohMyRime = inputs.oh-my-rime;

  # Wanxiang grammar model
  wanxiangGram = pkgs.fetchurl {
    url = "https://github.com/liuxunchenglxc/my_nixos_bins_version/releases/download/WanXiangLTS_20261118/wanxiang-lts-zh-hans.gram";
    hash = "sha256-6d3VAbfVNrxeoTRvj5AK5JpxmgW+NJ4KF8sn5xcUPKU=";
  };

  # Package all Rime data into one Nix derivation
  mintRimeData = pkgs.stdenvNoCC.mkDerivation {
    pname = "mintimate-rime-data";
    version = "1.0";

    dontUnpack = true;
    dontBuild = true;

    installPhase = ''
      mkdir -p "$out/share/rime-data"

      cp -r ${ohMyRime}/. "$out/share/rime-data/"

      install -m644 \
        ${wanxiangGram} \
        "$out/share/rime-data/wanxiang-lts-zh-hans.gram"
    '';
  };

  # Fcitx5 Mint theme
  mintFcitx5Themes = pkgs.runCommand "fcitx5-theme-mint" { } ''
    mkdir -p "$out/share/fcitx5/themes"

    cp -r ${inputs.fcitx5-theme-mint}/mint-* \
      "$out/share/fcitx5/themes/"
    install -Dm644 ${inputs.fcitx5-theme-mint}/LICENSE \
      "$out/share/licenses/fcitx5-theme-mint/LICENSE"
  '';
in
{
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";

    fcitx5 = {
      waylandFrontend = true;

      addons = with pkgs; [
        fcitx5-gtk

        (fcitx5-rime.override {
          rimeDataPkgs = [
            mintRimeData
          ];
        })

        librime-octagram
        librime-lua

        # Mint Fcitx5 themes
        mintFcitx5Themes
      ];
    };
  };

  i18n.inputMethod.fcitx5.settings.addons.classicui.globalSection = {
    Theme = "mint-blue-light";
    DarkTheme = "mint-blue-dark";
  };

  environment.sessionVariables = {
    XMODIFIERS = "@im=fcitx";
    QT_IM_MODULES = "wayland;fcitx";
    SDL_IM_MODULE = "fcitx";
    GLFW_IM_MODULE = "ibus";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";
    NIXOS_OZONE_WL = "1";
  };
}
