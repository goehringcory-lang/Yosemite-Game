# Saves and settings

Two separate stores: the **save game** (everything about one playthrough, JSON in `user://`) and **settings** (player preferences that hold across new games, `user://settings.cfg`).

## What it does

- **Three save slots.** Each slot is its own game. Slot 1 is `user://save.json` (so old saves carry over); slots 2 and 3 are `save_2.json` and `save_3.json`. Each save carries a `summary` (`place`, `saved_at`) so the slot list can show it without loading. The title screen has Continue (newest slot), Load Game and New Game; the pause menu has Save game, which picks a slot.
- **Auto-saving.** The game saves when you sleep (`World.sleep`, and again after a backcountry morning) and from the pause menu's Save game. There is no saving mid-climb.
- **Safe writes.** A save is written to `<slot>.tmp`, read back and compared, and only then moved over the real file. The previous valid save is copied to a rolling `<slot>.bak` first, and `_read_slot_data` falls back to it if the main file is corrupt. `delete_slot` removes both. A save from when the game was called "Yosemite Game" is copied over by `OldUserDir`.
- **Settings.** Volume, text speed, graphics (High, Low, Auto), full screen (Off, Fill, Pixel perfect), tips, assist options (timing, hold to tap, climb moves, runout fear), prompts (auto, keyboard, gamepad), wind, screen shake, vibration, pause when away, region titles, signposts, and key rebinding (21 bindings on the Controls page, the green laser pointer's K among them).

## Key files

| File | Role |
|------|------|
| `scripts/autoload/save_manager.gd` (`SaveManager`) | Slots (`SLOTS` 3, `slot`, `slot_path`, `backup_path`, `slot_used`, `slot_info`, `latest_slot`, `first_empty_slot`, `delete_slot`), `save_game`, `load_game`, `peek_node`, `restore`, `start_fresh`/`cancel_fresh`. `SAVE_VERSION` is 1. |
| Persist nodes | Any node in group `persist` implementing `save_data() -> Dictionary` and `load_data(data)` is saved automatically, keyed by **node name**. About 40 nodes (most story autoloads, `World` pieces). |
| `scripts/story/new_game.gd` (`NewGame.reset`) | Resets every autoload for a new game. |
| `scripts/ui/settings.gd` (`Settings`) | Static settings, `ensure_loaded`, `save`, `apply`, `BINDINGS`, `apply_keys`, `key_text`, `stretch`. File: `user://settings.cfg` (sections incl. `[keys]`). |
| `scripts/ui/pause_menu.gd` | Pages `MAIN`, `SETTINGS`, `CONTROLS`, `SLOTS`; slot modes `SAVE`, `LOAD`, `NEW`. |
| `scripts/ui/title_screen.gd` | Continue / Load / New; opens slots via `open_slots`. |
| `scripts/ui/button_hints.gd`, `menu_input.gd` | Button prompt text follows the rebound keys (`Settings.key_text`). |

## How to extend it safely

**Persist new state**
1. Make the owner an autoload (or a node in the `persist` group) with a **unique node name across all regions**, and give it `save_data()` / `load_data(data)`.
2. Be tolerant: `load_data` must handle missing keys (old saves) with a safe default, and for "already done" things default to *done* so old saves are not lectured or replayed (see `Camp.note_read`, Lessons).
3. If it has `start_new_game()`, call it from `NewGame.reset` and add the autoload to `project.godot`'s `[autoload]` block.
4. Never rename a saved id (quest ids, `wall_booty.json` ids, finds, rock notes, vistas, challenges): saves refer to them.
5. If you change the save shape incompatibly, bump `SAVE_VERSION` and handle the old one in `load_data`.

**Add a setting**
1. Add the `static var` and an enum if needed in `Settings`, read and write it in `ensure_loaded` / `save`, and give it a row on the pause menu's Settings page.
2. Tests: `settings_test` (round trip, bad values, the Settings page driven by keys). Add a check there.
3. If it affects drawing or performance, apply it in `Settings.apply` and keep `Graphics.AUTO` behaviour sane on older machines.

**Add a rebindable control**
1. Add an input action in `project.godot`, then a `BINDINGS` entry (`id`, `name`, `actions`, `key`, `pad`). `apply_keys()` replaces each action's first key event only. Esc, Enter, Tab and the arrows are reserved (`RESERVED_KEYS`).
2. Use `MenuInput.button(...)` or `HUD.prompt(...)` for hint text so it follows the rebound key.
3. Check `menu_pad_test`: every menu must work on a gamepad alone.

## Known gotchas

- **Save data is keyed by node name**: a renamed or duplicate-named persist node silently loses or mixes data.
- `World` loads the saved region first (`peek_node`), assuming fresh autoloads. Do not load into a half-played session.
- Tests set `SaveManager.save_path` (slot 1's file) to their own file and delete it; always do so, or you will clobber a real save in `user://`.
- Note: `photos.gd`'s sweep checks both primary and `.bak` files across slots; a `.bak` can still belong to a different game after overwriting an occupied slot.
- Any future region eviction must make rebuilt regions identical first (see [OPEN_WORLD.md](OPEN_WORLD.md)).
- A `has_save()` for a slot with only a `.bak` is true (`slot_used`), so a backup-only slot loads.
- The window stretch is no longer integer-forced: full screen Fill fills the screen; Pixel perfect is the old whole-number scale (`Settings.stretch()`).

## Tests that guard it

`settings_test`, `assist_test`, `title_test`, `menu_pad_test`, `look_away_test` (rumble and pause on focus loss), `problem_report_test`, `world_story_test` (new-game setup and save round trips), plus almost every test that sets its own `save_path`.

## Related

[HOMESTEAD.md](HOMESTEAD.md), [LESSONS.md](LESSONS.md), [QUESTS.md](QUESTS.md).
