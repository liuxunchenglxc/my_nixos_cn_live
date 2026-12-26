{ pkgs }:
pkgs.runCommand "niri-default-binds.kdl" {
  nativeBuildInputs = [ pkgs.python3 ];
} ''
  ${pkgs.python3}/bin/python3 ${./extract-default-binds.py} \
    "${pkgs.niri.doc}/share/doc/niri/default-config.kdl" \
    "$out"
''
