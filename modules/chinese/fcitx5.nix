
{ lib, pkgs, ... }:

let
  # Mintimate Rime configuration
  ohMyRime = pkgs.fetchFromGitHub {
    owner = "Mintimate";
    repo = "oh-my-rime";
    rev = "0cf3d63c61d07a84834c031bad4ef8ac39b322d0";
    hash = "sha256-vi9JMdSN3vdkHwVowTsJ1EEvYcaH92cb/VM47m8kRfY=";
  };

  # Wanxiang grammar model
  wanxiangGram = pkgs.fetchurl {
    url = "https://github.com/amzxyz/RIME-LMDG/releases/download/LTS/wanxiang-lts-zh-hans.gram";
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
      ];
    };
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
