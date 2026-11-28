#!/usr/bin/env python3
"""Set Steam launch options for a single app in localconfig.vdf.

Used by install-linux.sh. Steam must be closed when this runs, otherwise Steam
will overwrite the file on exit.
"""

import argparse
import glob
import os
import re
import shutil
import sys


def find_app_block(text, appid):
    """Return (block_start, open_brace, close_brace) for "appid" { ... }."""
    pattern = re.compile(r'"' + re.escape(appid) + r'"\s*\r?\n[ \t]*\{')
    for match in pattern.finditer(text):
        open_brace = text.find("{", match.start())
        close_brace = _matching_brace(text, open_brace)
        if close_brace is None:
            continue
        block = text[open_brace:close_brace + 1]
        # App entries in localconfig.vdf carry play stats.
        if '"LastPlayed"' in block or '"LaunchOptions"' in block:
            return match.start(), open_brace, close_brace
    return None


def _matching_brace(text, open_index):
    depth = 0
    in_string = False
    escaped = False
    i = open_index
    while i < len(text):
        ch = text[i]
        if in_string:
            if escaped:
                escaped = False
            elif ch == "\\":
                escaped = True
            elif ch == '"':
                in_string = False
        else:
            if ch == '"':
                in_string = True
            elif ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
                if depth == 0:
                    return i
        i += 1
    return None


def escape_vdf(value):
    return value.replace("\\", "\\\\").replace('"', '\\"')


def set_launch_options(text, appid, options, eol="\n"):
    found = find_app_block(text, appid)
    if found is None:
        raise RuntimeError(
            f'AppID {appid} was not found in localconfig.vdf. '
            "Launch the game once through Steam, then rerun this installer."
        )

    block_start, open_brace, close_brace = found
    block = text[open_brace:close_brace + 1]
    line_start = text.rfind("\n", 0, block_start) + 1
    base_indent = re.match(r"[ \t]*", text[line_start:block_start]).group(0)
    child_indent = base_indent + "\t"
    value = escape_vdf(options)

    launch_re = re.compile(
        r'^([ \t]*)"LaunchOptions"[ \t]*"(?:\\.|[^"\\])*"[ \t]*$', re.MULTILINE
    )
    match = launch_re.search(block)
    if match:
        new_line = f'{match.group(1)}"LaunchOptions"\t\t"{value}"'
        block = block[:match.start()] + new_line + block[match.end():]
    else:
        insert_at = block.find(eol, 0) + len(eol)
        if insert_at <= 0:
            insert_at = 1
        new_line = f'{child_indent}"LaunchOptions"\t\t"{value}"{eol}'
        block = block[:insert_at] + new_line + block[insert_at:]

    return text[:open_brace] + block + text[close_brace + 1:]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--appid", required=True)
    parser.add_argument("--options", required=True)
    parser.add_argument(
        "--steam-root",
        default=os.path.expanduser("~/.local/share/Steam"),
        help="Steam root containing userdata/",
    )
    args = parser.parse_args()

    roots = [args.steam_root, os.path.expanduser("~/.steam/steam")]
    seen = set()
    updated = 0
    for root in roots:
        for path in sorted(glob.glob(os.path.join(root, "userdata", "*", "config", "localconfig.vdf"))):
            real = os.path.realpath(path)
            if real in seen:
                continue
            seen.add(real)
            with open(path, "r", encoding="utf-8", errors="surrogateescape") as handle:
                text = handle.read()
            eol = "\r\n" if "\r\n" in text else "\n"
            new_text = set_launch_options(text, args.appid, args.options, eol)
            if new_text == text:
                print(f"Launch options already set: {path}")
                updated += 1
                continue
            shutil.copy2(path, path + ".CrackHotbar8.bak")
            with open(path, "w", encoding="utf-8", errors="surrogateescape") as handle:
                handle.write(new_text)
            print(f"Updated launch options: {path}")
            updated += 1

    if updated == 0:
        print("No Steam localconfig.vdf found.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
