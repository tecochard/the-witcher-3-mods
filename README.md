# Four Potions — The Witcher 3

Use the D-pad to drink four different potions. Each inventory slot shows its shortcut, and all four potions are visible in the combat HUD. The mod uses native controller inputs.

Tested with **The Witcher 3 Remastered 5.02** on **Steam under Linux with Proton**.

This is an unofficial fan mod. It is not approved or endorsed by CD PROJEKT RED.

## Screenshots

**Inventory:** Each consumable slot shows its D-pad shortcut in the top-left corner.

![The inventory with a D-pad icon on each of the four consumable slots.](docs/screenshots/inventory.webp)

**In-game HUD:** All four equipped consumables appear next to their D-pad shortcuts.

![The in-game HUD showing four consumables with up, right, down, and left D-pad shortcuts.](docs/screenshots/hud.webp)

## Controls

| Inventory slots | Left | Right |
|---|:---:|:---:|
| Top | ↑ | → |
| Bottom | ← | ↓ |

- On foot, tap a direction to drink the potion in that slot.
- Hold **←** for about 0.3 seconds to draw or sheathe the **steel sword**. Hold **→** for the **silver sword**.
- In combat, the controller HUD shows **↑ → ↓ ←** from top to bottom.
- The inventory shows the icons in controller mode. Your potions stay in their slots.
- The keyboard, radial menu, riding, and swimming controls stay the same.

## Install from the ZIP

### Requirements
- Python 3.11 or later

### Installation steps

1. Download `FourPotions-*.zip` from [the latest release](https://github.com/tecochard/the-witcher-3-mods/releases/latest).
2. Close the game.
3. Extract `Mods/modFourPotions` from the ZIP into the game folder. You should have `The Witcher 3/Mods/modFourPotions/content/`.
4. Open a terminal in the folder that contains `patch_input.py`. Run this command with Python 3.11 or later:

   ```sh
   python3 patch_input.py "/path/to/input.settings"
   ```

   - **Windows:** `Documents\The Witcher 3\input.settings`. Use `py -3` instead of `python3` if needed.
   - **Steam on Linux with Proton:** look in your Steam library for `steamapps/compatdata/292030/pfx/drive_c/users/steamuser/Documents/The Witcher 3/input.settings`.

   The script only changes the D-pad bindings needed by the mod in `[Exploration]` and `[Combat]`. It saves a backup named `input.settings.before-FourPotions` next to the original file.
5. Start the game.

## Uninstall

Close the game. Run `python3 patch_input.py --undo "/path/to/input.settings"`, then remove `Mods/modFourPotions`. The script restores the D-pad bindings from the backup and keeps your other settings.

Four Potions replaces `hud_iteminfo.redswf` and `panel_inventory.redswf`. Other mods that replace either file need a compatibility patch.

## Build the mod

You need Git, Python 3.11 or later, a local copy of the game, and [JPEXS FFDec 26.6.0](https://github.com/jindrapetrik/jpexs-decompiler/releases/tag/version26.6.0) with Java. The build uses tools from [Smooth UI Remastered](https://github.com/exscape/SmoothUIRemastered). The `tools/smoothui` submodule points to the exact version used.

```sh
git submodule update --init
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python build.py \
  --game-dir "/path/to/The Witcher 3" \
  --ffdec "/path/to/ffdec.jar"
```

On Windows, use `.venv\Scripts\python.exe`. If Java is not on your `PATH`, pass its path with `--java`. The build creates `dist/FourPotions-0.1.0.zip`.

- `modFourPotions/content/scripts/`: controller bindings, potion logic, and HUD logic.
- `patches/`: ActionScript changes for the HUD and inventory.
- `build.py`: extracts both files from your local game, applies the patches, and builds the ZIP. It does not change your game files.
- `patch_input.py`: adds or removes the D-pad bindings.

Git does not track the original Flash files or the generated ZIP. If a game update breaks a patch, compare the new ActionScript with the patch. Then test the inventory, all four shortcuts, and both swords in game.

## Use of AI

I used ChatGPT to help write the code, patch the UI, and package the mod. I chose the layout and tested the mod in game.

## License

The original mod code is available under the [MIT License](LICENSE). Code and assets from The Witcher 3, including the game content shown in the screenshots and the game assets in the release ZIP, belong to CD PROJEKT RED. The MIT license does not apply to them. See the [CD PROJEKT RED Fan Content Guidelines](https://www.cdprojektred.com/en/fan-content).

[Smooth UI Remastered](https://github.com/exscape/SmoothUIRemastered/blob/a1c44f9dacb916d8b41c6ac4faa0f7622ff40480/LICENSE.txt) has its own license.
