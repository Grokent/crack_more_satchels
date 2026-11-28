# CRACK — 8 Hotbar Slots

A small, standalone BepInEx 5 / Harmony mod for **CRACK** (Rafoli) that raises
the story-mode hotbar limit from **4** to **8** inventory slots.

The vanilla game already ships eight hotbar widgets and keyboard bindings for
`Slot1` through `Slot8`; only the gameplay cap (`HotbarSlots`) stopped slots
5–8 from being usable. This mod lifts that cap and keeps the satchel item
working past the fourth slot.

## What it changes

| Area | Vanilla | Mod |
| --- | --- | --- |
| Max slots (story) | 4 | 8 |
| Max slots (incremental) | 8 | 8 (unchanged) |
| Satchel `ServerAddSlot` | stops at 4 | stops at 8 (one slot per satchel) |
| Satchel wear interaction | hidden at 4+ | available up to 8 |
| Saved slot count on load | clamped to 4 | clamped to 8 |
| Satchel "all slots full" tip | shows at 4 | shows at 8 |
| Hotkeys | `1`–`4` usable, `5`–`8` defined | `1`–`8` select slots 1–8 |

No game files are modified. Everything is applied at runtime with Harmony.

## Hotkeys

The keys were already present in the game's input asset and keybind menu:

- `1` → slot 1, `2` → slot 2, … `8` → slot 8

A key only selects a slot once that slot is unlocked (scroll-wheel cycling also
covers all unlocked slots).

## Install

The release zip **includes BepInEx 5.4.23.6** for Linux and Windows, so there is
no separate download.

1. Close Steam completely (Steam → Exit).
2. Extract the zip into the CRACK game folder (the folder containing
   `CRACK.x86_64` or `CRACK.exe`).
3. Run the installer for your OS:
   - Linux: `./install-linux.sh`
   - Windows: double-click `install-windows.bat`
     (or `powershell -ExecutionPolicy Bypass -File .\install-windows.ps1`)

   The installer copies the bundled runtime into the game, configures Steam
   correctly, and preserves a backup of `localconfig.vdf`. Linux gets the
   `run_bepinex.sh` preload option; Windows needs no launch option and the
   installer clears any old BepInEx/Proton entry. It works from any extraction
   folder and will prompt for the game path if needed. The Windows batch window
   stays open and logs to `%TEMP%\CrackHotbar8-install.log`.
4. Start Steam and launch CRACK normally.

If you extracted the zip somewhere else, run the installer from that folder —
it will locate the Steam library and copy the files for you. On Linux you can
also set `GAME_DIR=/path/to/CRACK ./install-linux.sh`.

Check `BepInEx/LogOutput.log` for:

```
[Info   : CRACK - 8 Hotbar Slots] 8-slot hotbar loaded (limit 8); keys 1-8 select slots 1-8.
```

See [INSTALL.txt](INSTALL.txt) for manual steps and troubleshooting.

## Building from source

```bash
./setup.sh     # project-local .NET 9 SDK + BepInEx compile refs
./build.sh     # -> src/CrackHotbar8/bin/Release/CrackHotbar8.dll
./deploy.sh    # copy into the local game install
./package.sh   # -> release/CrackHotbar8-<version>.zip
```

`GAME_DIR` can override the default game path:

```bash
GAME_DIR="/path/to/CRACK" ./deploy.sh
```

## Compatibility

- Single-player and host-side co-op. In co-op the host's server decides slot
  counts, so install it on the host; all clients should install it too so the
  extra UI slots and hotkeys behave the same.
- Coexists with other BepInEx plugins; it only patches `HotbarSlots` and
  `SatchelItem`.
- CRACK detects BepInEx/Harmony and marks the save as modded. That is the
  game's own behavior: leaderboard/speedrun uploads and modded-host co-op are
  restricted. Offline play is unaffected.

## Notes

- Satchels still add exactly one slot each; the cap now allows them to be
  worn up to 8. Slots 5–8 are available to any content or save that grants
  additional satchels/upgrades.
- If a future game update renames the patched members, the plugin logs a
  warning and leaves vanilla behavior intact.

## License

MIT. See [LICENSE](LICENSE). BepInEx/Harmony notices are in
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). This is an unofficial fan mod,
not affiliated with Rafoli.

## AI disclaimer

This mod is 100% vibe coded. No ownership is claimed over the game, its code,
or its assets; all rights remain with Rafoli and their respective owners. Use
at your own risk.

