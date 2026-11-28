# Changelog

## 1.1.3

- Fixed Windows: the installer no longer sets `WINEDLLOVERRIDES=...` as a Steam
  launch option. Native Windows loads BepInEx through `winhttp.dll` and needs an
  empty Launch Options field; leaving the Proton variable there made Steam try
  to run it as the game executable.
- `install-windows.bat` / `install-windows.ps1` now clear an old
  BepInEx/Proton launch option, and preserve unrelated custom launch options.

## 1.1.2

- Windows installer rewritten to work from any extraction folder, including a
  subfolder of the game folder, and to prompt for the game path instead of
  failing silently.
- Added `install-windows.bat`; it runs PowerShell with the right execution
  policy and keeps the window open so errors are readable.
- Installers now copy BepInEx/plugin first, then handle Steam. If Steam is
  running they wait for it to close and offer a retry/skip instead of aborting
  before copying.
- Windows installer writes `%TEMP%\CrackHotbar8-install.log` and prints an
  administrator hint for Program Files installs.
- Linux installer gets the same copy-first behavior and ancestor-folder game
  detection.

## 1.1.1

- Fixed the satchel "wear" interaction disappearing at 4 slots
  (`SatchelInteractable.CanInteract` still checked for `< 4`). Satchels can now
  be worn from 4 → 5 → 6 → 7 → 8.
- Reminder: drop the satchel (Q), look at it, then press E to wear it.

## 1.1.0

- Redistributable now bundles BepInEx 5.4.23.6 for Linux and Windows.
- Added `install-linux.sh` and `install-windows.ps1`, which locate the game,
  copy the runtime and plugin, and set the Steam launch option.
- Added `update-launch-options.py` and backups of `localconfig.vdf`.
- Upgraded from BepInEx 5.4.23.5 to 5.4.23.6 to fix Unity 6.3 log-callback
  crashes.
- Added BepInEx/Harmony license texts.

## 1.0.0

- Initial release: raised the story-mode hotbar cap from 4 to 8, extended
  satchel slot gain to 8, preserved saved slot counts, retargeted the
  "all slots full" tip, and enabled the existing keys 1–8.
