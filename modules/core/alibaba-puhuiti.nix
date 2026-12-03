# NixOS module: install Alibaba PuHuiTi 3.0 (version 3.01) system-wide.
# The font files and license notice are stored in the upstream repository's
# fonts/ directory. The repository name is unrelated to the font's identity;
# this is the pinned source containing the verified Alibaba PuHuiTi binaries.
#
# Requires the alibaba-puhuiti-source flake input declared in flake.nix.
#
# The source repository records SHA256 checksums and an unmodified copy of
# Alibaba's legal statement under fonts/. This module copies three useful
# weights without modifying the font binaries. The 105 Heavy face is omitted:
# its glyph coverage is narrower than the 55/65/85 weights.
{ pkgs, lib, inputs, ... }:

let
  alibabaPuHuiTi = pkgs.stdenvNoCC.mkDerivation {
    pname = "alibaba-puhuiti";
    version = "3.01";

    src = inputs.alibaba-puhuiti-source;
    dontUnpack = true;

    installPhase = ''
      runHook preInstall

      fontDir="$out/share/fonts/truetype/AlibabaPuHuiTi"
      licenseDir="$out/share/licenses/alibaba-puhuiti"
      docDir="$out/share/doc/alibaba-puhuiti"

      install -Dm644 "$src/fonts/AlibabaPuHuiTi-3-55-Regular.ttf" \
        "$fontDir/AlibabaPuHuiTi-3-55-Regular.ttf"
      install -Dm644 "$src/fonts/AlibabaPuHuiTi-3-65-Medium.ttf" \
        "$fontDir/AlibabaPuHuiTi-3-65-Medium.ttf"
      install -Dm644 "$src/fonts/AlibabaPuHuiTi-3-85-Bold.ttf" \
        "$fontDir/AlibabaPuHuiTi-3-85-Bold.ttf"

      install -Dm644 "$src/fonts/LICENSE-AlibabaPuHuiTi-3.0.md" \
        "$licenseDir/LICENSE-AlibabaPuHuiTi-3.0.md"
      install -Dm644 "$src/fonts/SOURCES.md" \
        "$docDir/SOURCES.md"

      runHook postInstall
    '';

    meta = {
      description = "Alibaba PuHuiTi 3.0 Chinese font family (Regular, Medium, Bold)";
      homepage = "https://www.alibabafonts.com/";
      # Alibaba's 3.0 font uses its own free-use terms, not SIL OFL.
      # Treat it as unfree rather than claiming an OFL licence.
      license = lib.licenses.unfree;
      platforms = lib.platforms.all;
    };
  };
in
{
  fonts.packages = [ alibabaPuHuiTi ];
}
