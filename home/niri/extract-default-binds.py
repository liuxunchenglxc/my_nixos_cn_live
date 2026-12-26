#!/usr/bin/env python3
"""Extract the top-level binds section from Niri's packaged default KDL config."""

import re
import sys
from pathlib import Path


def extract_binds(source: str) -> str:
    match = re.search(r"(?m)^binds[ \t]*\{", source)
    if match is None:
        raise ValueError("Niri default config has no top-level binds section")

    start = match.start()
    opening = source.find("{", match.start(), match.end())
    depth = 0
    in_string = False
    escaped = False
    in_line_comment = False

    for index in range(opening, len(source)):
        char = source[index]
        next_char = source[index + 1] if index + 1 < len(source) else ""

        if in_line_comment:
            if char == "\n":
                in_line_comment = False
            continue

        if in_string:
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
            continue

        if char == "/" and next_char == "/":
            in_line_comment = True
            continue

        if char == '"':
            in_string = True
        elif char == "{":
            depth += 1
        elif char == "}":
            depth -= 1
            if depth == 0:
                return source[start : index + 1].strip() + "\n"

    raise ValueError("Niri default binds section has unbalanced braces")


def main() -> None:
    if len(sys.argv) != 3:
        raise SystemExit(f"Usage: {sys.argv[0]} INPUT OUTPUT")

    source_path = Path(sys.argv[1])
    output_path = Path(sys.argv[2])
    binds = extract_binds(source_path.read_text(encoding="utf-8"))
    output_path.write_text(
        "// Generated from the default config shipped by the installed Niri package.\n"
        + binds,
        encoding="utf-8",
    )


if __name__ == "__main__":
    main()
