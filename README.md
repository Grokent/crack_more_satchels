# CRACK More Satchels

A standalone BepInEx 5 / Harmony mod for **CRACK** that raises the story-mode
hotbar limit from **4** to **8** slots. Satchels keep adding slots past the
fourth, keys `1`–`8` select slots, and saved slot counts above 4 survive a
reload.

![More Satchels](docs/images/more-satchels-banner.webp)

## ⚠️ Disclaimer

This project is **100% vibe coded** and **100% the product of AI use**. It is an
unofficial fan mod. I make **no claims of ownership** over CRACK, its code,
assets, names, or anything derived from it. **All credit and all rights belong to
Rafoli.** If you own the game, you are welcome to use this mod for private play.
No game code or game asset files are redistributed here.

## Install

### Recommended: Thunderstore

Install from the [More Satchels listing](https://thunderstore.io/c/crack/p/Grokent/More_Satchels/)
with r2modman or Gale. BepInEx is pulled in automatically from the BepInExPack
dependency. Every player in a co-op session needs the same version.

### Standalone release (includes BepInEx)

The release zip includes BepInEx 5.4.23.6 for Linux and Windows, so there is no
separate download.

1. Close Steam completely (Steam → Exit).
2. Download
   [CrackHotbar8-1.1.3.zip](https://github.com/Grokent/crack_more_satchels/releases/latest/download/CrackHotbar8-1.1.3.zip)
   and extract it into the CRACK game folder (the folder containing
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

If you extracted the zip somewhere else, run the installer from that folder — it
will locate the Steam library and copy the files for you. On Linux you can also
set `GAME_DIR=/path/to/CRACK ./install-linux.sh`.

### Manual

Install BepInEx 5.4.23.6 or newer 5.x for CRACK, then copy
`CrackHotbar8.dll` into `BepInEx/plugins/CrackHotbar8/`.

- Native Linux: add `./run_bepinex.sh %command%` under Steam → CRACK →
  Properties → Launch Options once.
- Native Windows: no launch option.

### Uninstall

Delete `BepInEx/plugins/CrackHotbar8/`. Remove the bundled BepInEx files only if
you do not use any other BepInEx mod.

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

## Using it

Drop a satchel with `Q`, look at it, then press `E` to wear it. Each satchel
adds one slot, from 4 up to 8.

The hotbar keys were already bound in the game:

- `1` → slot 1, `2` → slot 2, … `8` → slot 8

A key only selects a slot once that slot is unlocked. Scroll-wheel cycling covers
all unlocked slots.

## Notes

- Single-player and host-side co-op. In co-op the host's server decides slot
  counts, so install it on the host; all clients should use the same version.
- Coexists with other BepInEx plugins; it only patches `HotbarSlots` and
  `SatchelItem`.
- CRACK detects BepInEx/Harmony and marks the save as modded. That is the game's
  own behavior: leaderboard/speedrun uploads and modded-host co-op are
  restricted. Offline play is unaffected.
- Satchels still add exactly one slot each; slots 5–8 are available once enough
  satchels unlock them.
- If a future game update renames the patched members, the plugin logs a warning
  and leaves vanilla behavior intact.

## Logs

- Log: `BepInEx/LogOutput.log`
- Look for: `[CRACK - 8 Hotbar Slots] 8-slot hotbar loaded (limit 8); keys 1-8 select slots 1-8.`

## Build from source (developers)

Requires a legitimate copy of the game, plus `curl` and `unzip`.

```bash
./setup.sh      # project-local .NET 9 SDK + BepInEx compile references
./build.sh      # builds the plugin
./deploy.sh     # copies the plugin into the local game's BepInEx/plugins
./package.sh    # rebuilds the standalone release zip with BepInEx + installers
```

Set `GAME_DIR` if the game is not in the default Steam library. Everything is
installed project-locally under `tools/`; nothing is installed system-wide.

Reference game assemblies are read from the installed game and are never
committed. `tools/`, `release/`, and build outputs are gitignored.

## Layout

```
src/CrackHotbar8/    plugin source
licenses/            third-party license texts shipped in the release zip
thunderstore/        Thunderstore manifest, icon, listing README, changelog
docs/images/         README preview images
```

`release/` is a local packaging output (gitignored); install zips are attached
to the repository's [Releases](https://github.com/Grokent/crack_more_satchels/releases)
page.

## License and credits

The plugin's own code is MIT licensed (see `LICENSE`). The standalone release zip
bundles BepInEx and Harmony; their notices are in `THIRD_PARTY_NOTICES.md` and
`licenses/`.

CRACK and all related content are © Rafoli. This is an unofficial, fan-made,
AI-generated mod with no affiliation with or endorsement from Rafoli. All rights
to the game and its assets remain with them.

Repository: <https://github.com/Grokent/crack_more_satchels>
