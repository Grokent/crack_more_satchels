#!/usr/bin/env bash
# CRACK - 8 Hotbar Slots: Linux installer.
#
# Works whether this package was extracted into the game folder, into a
# subfolder of it, or somewhere else entirely. It copies the bundled BepInEx +
# plugin into the game, then sets the Steam launch option for AppID 4312190.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APPID="4312190"
STEAM_ROOT="${STEAM_ROOT:-$HOME/.local/share/Steam}"
[[ -d "$STEAM_ROOT" ]] || STEAM_ROOT="$HOME/.steam/steam"

say() { printf '%s\n' "$*"; }
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }

[[ -f "$ROOT/update-launch-options.py" ]] || die "update-launch-options.py is missing from the package."
command -v python3 >/dev/null 2>&1 || die "python3 is required to update Steam launch options."

# Look for the game folder starting at this script's folder and walking up.
find_game_up() {
  local dir="$ROOT"
  while [[ -n "$dir" && "$dir" != "/" ]]; do
    if [[ -f "$dir/CRACK_Data/globalgamemanagers" || -f "$dir/CRACK.x86_64" ]]; then
      printf '%s\n' "$dir"
      return 0
    fi
    dir="$(dirname "$dir")"
  done
  return 1
}

if [[ -n "${GAME_DIR:-}" ]]; then
  :
elif GAME_DIR="$(find_game_up)"; then
  :
elif [[ -f "$STEAM_ROOT/steamapps/common/CRACK/CRACK.x86_64" ]]; then
  GAME_DIR="$STEAM_ROOT/steamapps/common/CRACK"
else
  GAME_DIR=""
  for lib in "$STEAM_ROOT/steamapps/libraryfolders.vdf" "$HOME/.steam/steam/steamapps/libraryfolders.vdf"; do
    [[ -f "$lib" ]] || continue
    while IFS= read -r path; do
      candidate="$path/steamapps/common/CRACK"
      if [[ -f "$candidate/CRACK.x86_64" ]]; then
        GAME_DIR="$candidate"
        break
      fi
    done < <(sed -n 's/.*"path"[[:space:]]*"\(.*\)"/\1/p' "$lib")
    [[ -n "$GAME_DIR" ]] && break
  done
fi

[[ -n "$GAME_DIR" && -d "$GAME_DIR" ]] || die "Could not find the CRACK game folder. Set GAME_DIR=/path/to/CRACK and rerun."
[[ -f "$GAME_DIR/CRACK.x86_64" || -f "$GAME_DIR/CRACK.exe" ]] || \
  die "GAME_DIR does not look like CRACK: $GAME_DIR"

say "Game folder: $GAME_DIR"

# Copy first, so a running Steam does not stop the files being installed.
if [[ "$ROOT" != "$GAME_DIR" ]]; then
  [[ -d "$ROOT/BepInEx" ]] || die "BepInEx payload missing from the package."
  mkdir -p "$GAME_DIR/BepInEx"
  cp -a "$ROOT/BepInEx/." "$GAME_DIR/BepInEx/"
  for file in run_bepinex.sh libdoorstop.so .doorstop_version winhttp.dll doorstop_config.ini; do
    [[ -f "$ROOT/$file" ]] && cp -a "$ROOT/$file" "$GAME_DIR/$file"
  done
else
  say "Package is already inside the game folder."
fi

[[ -f "$GAME_DIR/BepInEx/plugins/CrackHotbar8/CrackHotbar8.dll" ]] || \
  die "Plugin DLL is missing from the installed BepInEx/plugins folder."
chmod +x "$GAME_DIR/run_bepinex.sh" 2>/dev/null || true

# Native Linux uses the Doorstop preload script; Windows-build-under-Proton
# uses the winhttp override.
if [[ -f "$GAME_DIR/CRACK.x86_64" ]]; then
  LAUNCH_OPTION='./run_bepinex.sh %command%'
else
  LAUNCH_OPTION='WINEDLLOVERRIDES="winhttp=n,b" %command%'
fi

if pgrep -x steam >/dev/null 2>&1; then
  say ""
  say "Steam is running. Steam overwrites localconfig.vdf when it exits, so it"
  say "must be closed before the launch option can be saved."
  while pgrep -x steam >/dev/null 2>&1; do
    read -r -p "Close Steam, then press Enter to retry (or type 'skip'): " answer || answer=skip
    if [[ "$answer" == "skip" ]]; then
      say "Skipped launch-option update. Set it manually in Steam > CRACK >"
      say "Properties > Launch Options:"
      say "  $LAUNCH_OPTION"
      say ""
      say "BepInEx and the plugin are installed."
      exit 0
    fi
  done
fi

say "Setting Steam launch option: $LAUNCH_OPTION"
python3 "$ROOT/update-launch-options.py" \
  --appid "$APPID" \
  --options "$LAUNCH_OPTION" \
  --steam-root "$STEAM_ROOT"

say ""
say "Done. Start Steam and launch CRACK normally."
say "Check $GAME_DIR/BepInEx/LogOutput.log for:"
say "  [Info   : CRACK - 8 Hotbar Slots] 8-slot hotbar loaded (limit 8); keys 1-8 select slots 1-8."
