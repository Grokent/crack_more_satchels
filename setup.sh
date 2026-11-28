#!/usr/bin/env bash
# One-time project-local toolchain setup. No system installs, no changes to the game.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BEPINEX_VERSION="5.4.23.6"

if [[ ! -x "$ROOT/tools/dotnet/dotnet" ]]; then
  echo "Installing portable .NET 9 SDK into tools/dotnet ..."
  if [[ ! -x "$ROOT/tools/dotnet-install.sh" ]]; then
    curl -fsSL -o "$ROOT/tools/dotnet-install.sh" \
      https://dot.net/v1/dotnet-install.sh
    chmod +x "$ROOT/tools/dotnet-install.sh"
  fi
  "$ROOT/tools/dotnet-install.sh" --channel 9.0 --install-dir "$ROOT/tools/dotnet" --no-path
fi

fetch_bepinex() {
  local flavour="$1" dir="$2"
  [[ -f "$ROOT/$dir/BepInEx/core/BepInEx.dll" ]] && return 0
  echo "Downloading BepInEx ${BEPINEX_VERSION} ${flavour} for packaging/compile refs ..."
  mkdir -p "$ROOT/tools"
  local zip="$ROOT/tools/BepInEx_${flavour}_${BEPINEX_VERSION}.zip"
  curl -fsSL -o "$zip" \
    "https://github.com/BepInEx/BepInEx/releases/download/v${BEPINEX_VERSION}/BepInEx_${flavour}_${BEPINEX_VERSION}.zip"
  rm -rf "$ROOT/$dir"
  mkdir -p "$ROOT/$dir"
  unzip -oq "$zip" -d "$ROOT/$dir"
}

fetch_bepinex "linux_x64" "tools/BepInEx"
fetch_bepinex "win_x64" "tools/BepInEx-win"

echo
echo "Toolchain ready. Next:"
echo "  ./build.sh"
echo "  ./deploy.sh   # installs the plugin into the local game's BepInEx/plugins"
echo "  ./package.sh  # builds the full redistributable with BepInEx + installers"
