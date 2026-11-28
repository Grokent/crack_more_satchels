#!/usr/bin/env bash
# Build a redistributable zip containing BepInEx (Linux + Windows loaders),
# the plugin, and the installers.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VERSION="$(sed -n 's/.*<Version>\(.*\)<\/Version>.*/\1/p' "$ROOT/src/CrackHotbar8/CrackHotbar8.csproj")"
OUT="$ROOT/release"
STAGE="$OUT/CrackHotbar8-$VERSION"

"$ROOT/build.sh" >/dev/null

rm -rf "$STAGE"
mkdir -p "$STAGE/BepInEx/plugins/CrackHotbar8" "$STAGE/licenses"

# BepInEx 5 core is platform-independent; ship both Doorstop loaders.
cp -a "$ROOT/tools/BepInEx/BepInEx/." "$STAGE/BepInEx/"
cp -a "$ROOT/tools/BepInEx/run_bepinex.sh" "$STAGE/"
cp -a "$ROOT/tools/BepInEx/libdoorstop.so" "$STAGE/"
cp -a "$ROOT/tools/BepInEx/.doorstop_version" "$STAGE/"
cp -a "$ROOT/tools/BepInEx-win/winhttp.dll" "$STAGE/"
cp -a "$ROOT/tools/BepInEx-win/doorstop_config.ini" "$STAGE/"
cp -a "$ROOT/tools/BepInEx/changelog.txt" "$STAGE/BepInEx-changelog.txt"

cp -f "$ROOT/src/CrackHotbar8/bin/Release/CrackHotbar8.dll" \
      "$STAGE/BepInEx/plugins/CrackHotbar8/"
cp -f "$ROOT/install-linux.sh" "$ROOT/install-windows.bat" \
      "$ROOT/install-windows.ps1" "$ROOT/update-launch-options.py" "$STAGE/"
cp -f "$ROOT/README.md" "$ROOT/INSTALL.txt" "$ROOT/CHANGELOG.md" "$ROOT/LICENSE" \
      "$ROOT/THIRD_PARTY_NOTICES.md" "$STAGE/"
cp -f "$ROOT/licenses/"*.txt "$STAGE/licenses/"

chmod +x "$STAGE/install-linux.sh" "$STAGE/update-launch-options.py" "$STAGE/run_bepinex.sh"

# Windows script files are friendlier with CRLF.
python3 - "$STAGE" <<'PY'
import os, sys
stage = sys.argv[1]
for name in ("install-windows.bat", "install-windows.ps1"):
    path = os.path.join(stage, name)
    data = open(path, "rb").read().replace(b"\r\n", b"\n").replace(b"\n", b"\r\n")
    open(path, "wb").write(data)
PY

mkdir -p "$OUT"
rm -f "$OUT/CrackHotbar8-$VERSION.zip"
(cd "$OUT" && python3 -m zipfile -c "CrackHotbar8-$VERSION.zip" "CrackHotbar8-$VERSION")
echo "Package: $OUT/CrackHotbar8-$VERSION.zip"
