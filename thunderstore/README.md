# More Satchels

Raises CRACK's hotbar limit from **4** to **8** slots.

The game already ships eight hotbar widgets and binds keys `1` through `8`; only
the gameplay cap stopped slots 5-8 from being usable. This mod lifts that cap so
satchels keep adding slots all the way to eight.

## What it changes

| Area | Vanilla | Mod |
| --- | --- | --- |
| Max hotbar slots | 4 | 8 |
| Satchel wear | stops at 4 slots | works up to 8 slots |
| Saved slot count | resets above 4 | keeps slots 5-8 on reload |
| "All slots full" tip | appears at 4 | appears at 8 |
| Hotkeys | `1`-`4` | `1`-`8` |

Hotbar keys were already bound in the game. Slots above your current unlocked
count stay inactive until a satchel unlocks them.

## Using a satchel

Drop the satchel with `Q`, look at it, then press `E` to wear it. Each satchel
adds one slot, from 4 up to 8.

## Installation

**Mod manager (recommended):** install with r2modman or Gale. BepInEx is pulled
in automatically from the BepInExPack dependency.

**Manual:** install BepInEx 5, then place `CrackHotbar8.dll` in
`BepInEx/plugins/CrackHotbar8/`.

On native Linux, BepInEx needs the Doorstop launcher. The standalone GitHub
package includes that plus installers; this Thunderstore package is the plugin
only.

## Compatibility

- Single-player and host-side co-op. The host decides slot counts, so install it
  on the host for multiplayer; clients should use the same version.
- Safe to combine with other BepInEx plugins.
- CRACK detects mod loaders itself. As with any BepInEx plugin, the save and
  session are marked modded, which disables leaderboard uploads and
  modded-host co-op restrictions. Offline play is unaffected.

## Notes

- No game files are modified; everything is a runtime Harmony patch.
- If a game update changes the patched members, the plugin logs a warning and
  leaves vanilla behaviour intact instead of crashing.

## Credits

Unofficial fan mod, not affiliated with Rafoli. All rights to CRACK remain with
their respective owners. This mod is 100% vibe coded.
