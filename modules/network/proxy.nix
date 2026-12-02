{ lib, pkgs, ... }:

let
  clashMiVersion = "1.0.33.1905";

  clashMi = pkgs.appimageTools.wrapType2 {
    pname = "clash-mi";
    version = clashMiVersion;

    src = pkgs.fetchurl {
      url = "https://github.com/KaringX/clashmi/releases/download/v${clashMiVersion}/clashmi_${clashMiVersion}_linux_amd64.AppImage";

      # Replace this with the actual hash obtained using nix store prefetch-file.
      hash = "sha256-itBaMhav6cEnxiAeavDd1GOEwgCPS2g/1ArcGuWiUuM=";
    };

    extraPkgs = pkgs: with pkgs; [
      libepoxy
      libgcrypt
    ];

    meta = {
      description = "Mihomo-based proxy client";
      homepage = "https://clashmi.app";
      mainProgram = "clash-mi";
      platforms = [ "x86_64-linux" ];
    };
  };

in
{
  environment.systemPackages = [
    clashMi

    # Desktop application launcher
    (pkgs.makeDesktopItem {
      name = "clash-mi";
      desktopName = "Clash Mi";
      exec = "clash-mi";
      terminal = false;
      categories = [ "Network" ];
    })
  ];
}
