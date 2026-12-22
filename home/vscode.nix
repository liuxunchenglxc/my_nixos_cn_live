{ pkgs, config, inputs, lib, ... }:

let
  morandiCss =
    "${config.xdg.configHome}/Code/User/morandi-vscode.css";
  
  morandiCssUrl =
    "https://cdn.jsdelivr.net/gh/liuxunchenglxc/my_vscode_markdown_style@main/morandi-dark-vscode.css";

  markdownPdfPlus =
    pkgs.nix-vscode-extensions.vscode-marketplace-release
      ."tom-latham".markdown-pdf-plus;

  vscodeSettings = {
    # Editor
    "editor.fontSize" = 14;
    "editor.formatOnSave" = true;
    "editor.minimap.enabled" = false;

    # Files
    "files.autoSave" = "afterDelay";
    "files.autoSaveDelay" = 1000;

    # Terminal
    "terminal.integrated.defaultProfile.linux" = "bash";

    # Markdown Preview stylesheet: use an absolute filesystem path.
    "markdown.styles" = [ morandiCssUrl ];

    # Markdown PDF Plus
    "markdown-pdf-plus.CSSPath" = morandiCss;
    "markdown-pdf-plus.pageSize" = "a4";
    "markdown-pdf-plus.usePageStyleFromCSS" = true;
    "markdown-pdf-plus.executablePath" = lib.getExe pkgs.chromium;
  };

  vscodeSettingsFile = pkgs.writeText "vscode-settings.json"
    (builtins.toJSON vscodeSettings);

  # VS Code updates argv.json when the display language is changed. Keep this
  # file writable instead of using Home Manager's default store symlink.
  vscodeArgvSettingsFile = pkgs.writeText "vscode-argv.json"
    (builtins.toJSON {
      locale = "zh-cn";
    });

in
{

  # VS Code must own a normal writable settings.json. Home Manager's
  # userSettings option creates a store symlink, which the application cannot
  # update. Seed the defaults once, then preserve the user's edits.
  home.activation.installWritableVSCodeSettings =
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      config_dir="$HOME/.config/Code/User"
      settings="$config_dir/settings.json"
      stylesheet="$config_dir/morandi-vscode.css"

      mkdir -p "$config_dir"

      if [ -L "$settings" ]; then
        tmp="$settings.migrate.$BASHPID"
        if [ -r "$settings" ]; then
          cp -L "$settings" "$tmp"
        else
          cp ${vscodeSettingsFile} "$tmp"
        fi
        rm -f "$settings"
        mv "$tmp" "$settings"
      elif [ ! -e "$settings" ]; then
        cp ${vscodeSettingsFile} "$settings"
      fi

      if [ -L "$stylesheet" ]; then
        tmp="$stylesheet.migrate.$BASHPID"
        if [ -r "$stylesheet" ]; then
          cp -L "$stylesheet" "$tmp"
        else
          cp ${inputs.vscode-markdown-style}/morandi-vscode.css "$tmp"
        fi
        rm -f "$stylesheet"
        mv "$tmp" "$stylesheet"
      elif [ ! -e "$stylesheet" ]; then
        cp ${inputs.vscode-markdown-style}/morandi-vscode.css "$stylesheet"
      fi

      chmod u+rw "$settings" "$stylesheet"
    '';

  # VS Code's runtime arguments file must remain writable: the language
  # picker updates argv.json itself. Migrate the old Home Manager store
  # symlink to a regular file, preserving its contents and any extra flags.
  # Seed the Chinese locale only when no user-owned file exists yet.
  home.activation.installWritableVSCodeArgv =
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      vscode_dir="$HOME/.vscode"
      argv="$vscode_dir/argv.json"

      mkdir -p "$vscode_dir"

      if [ -L "$argv" ]; then
        tmp="$argv.migrate.$BASHPID"
        if [ -r "$argv" ]; then
          cp -L "$argv" "$tmp"
        else
          cp ${vscodeArgvSettingsFile} "$tmp"
        fi
        rm -f "$argv"
        mv "$tmp" "$argv"
      elif [ ! -e "$argv" ]; then
        cp ${vscodeArgvSettingsFile} "$argv"
      fi

      chmod u+rw "$argv"
    '';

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

      keybindings = [ ];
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