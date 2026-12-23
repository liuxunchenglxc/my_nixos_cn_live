{ pkgs, ... }:
{
  # The kernel's built-in virtual console uses a limited bitmap font and
  # cannot render arbitrary CJK text. kmscon replaces the text-mode VT with
  # a userspace console backed by Pango/Fontconfig, allowing the existing
  # Sarasa/Noto CJK font stack to render Chinese diagnostics and logs.
  services.kmscon = {
    enable = true;
    useXkbConfig = true;
    config = {
      font-name = "monospace";
      font-size = 14;
      hwaccel = true;
      term = "xterm-256color";
    };
  };
}
