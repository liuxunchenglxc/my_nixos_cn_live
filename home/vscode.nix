{ pkgs, config, lib, ... }:

let
  morandiCss =
    "${config.xdg.configHome}/Code/User/morandi-vscode.css";

  markdownPdfPlus =
    pkgs.nix-vscode-extensions.vscode-marketplace-release
      ."tom-latham".markdown-pdf-plus;

in
{
  programs.vscode = {
    enable = true;
    package = pkgs.vscode;

    profiles.default = {
      extensions = (with pkgs.vscode-extensions; [
        # 中文界面
        ms-ceintl.vscode-language-pack-zh-hans

        # 通用开发
        esbenp.prettier-vscode
        editorconfig.editorconfig
        eamodio.gitlens
        usernamehw.errorlens
        yzhang.markdown-all-in-one
        redhat.vscode-yaml

        # NixOS
        jnoortheen.nix-ide

        # Python
        ms-python.python

        # Remote SSH
        ms-vscode-remote.remote-ssh
      ]) ++ [
        # Markdown PDF export
        markdownPdfPlus
      ];

      userSettings = {
        # Editor
        "editor.fontSize" = 14;
        "editor.formatOnSave" = true;
        "editor.minimap.enabled" = false;

        # Files
        "files.autoSave" = "afterDelay";
        "files.autoSaveDelay" = 1000;

        # Terminal
        "terminal.integrated.defaultProfile.linux" = "bash";

        # Markdown theme
        "markdown.styles" = [
          "file://${morandiCss}"
        ];

        # Markdown PDF Plus
        "markdown-pdf-plus.CSSPath" = morandiCss;
        "markdown-pdf-plus.pageSize" = "a4";
        "markdown-pdf-plus.usePageStyleFromCSS" = true;
        "markdown-pdf-plus.executablePath" = lib.getExe pkgs.chromium;
      };

      keybindings = [ ];
    };

    argvSettings = {
      locale = "zh-cn";
    };
  };

  home.packages = with pkgs; [
    # Python
    python3
    python3Packages.pip
    python3Packages.setuptools
    python3Packages.virtualenv
    python3Packages.wheel
    uv

    # SSH
    openssh

    # Markdown PDF rendering
    chromium
  ];
}