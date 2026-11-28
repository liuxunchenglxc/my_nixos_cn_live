{ pkgs, ... }:

{
  programs.vscode = {
    enable = true;
    package = pkgs.vscode;

    profiles.default = {
      extensions = with pkgs.vscode-extensions; [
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
      ];

      userSettings = {
        "locale" = "zh-cn";
        "editor.fontSize" = 14;
        "editor.formatOnSave" = true;
        "editor.minimap.enabled" = false;
        "files.autoSave" = "afterDelay";
        "files.autoSaveDelay" = 1000;
        "terminal.integrated.defaultProfile.linux" = "bash";
      };

      keybindings = [ ];
    };

    argvSettings = {
      locale = "zh-cn";
    };
  };

  # Python 运行环境及 SSH 客户端
  home.packages = with pkgs; [
    python3
    python3Packages.pip
    python3Packages.setuptools
    python3Packages.virtualenv
    python3Packages.wheel
    uv
    openssh
  ];
}