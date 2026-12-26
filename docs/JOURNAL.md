# The journal

The player's book: six tabs, the long ones in chapters, paused-clock, gamepad friendly. It is where the game reads the player's progress back to them: the story, every collection, and what is in the pack.

## What it does

`Journal` (`scripts/story/journal.gd`, a `CanvasLayer` that `World` adds) has six tabs:

| Tab | Key | Chapters |
|-----|-----|----------|
| Journal | `J` (pad Y) | **Overview** (every collection's progress; a hint for the row under the cursor), **Home** (homestead, cabin, camp, gear tent), **Guardian** (leads, the Register, keepers, the last page), **People** (friends, those in memory and where their gravestones stand, rumours, trail tales, happenings, calendar, rescues) |
| Quests | `Q` | The main story's next step and every open quest. `E` follows one on the map. |
| Press Book | `P` | One chapter per hub (`HUB_CHAPTERS`) plus Notes |
| Wildlife | `N` | Birds, Mammals, Fish (catch record in the fish slot), Others, Notes (field log count, transect) |
| Logbook | `L` | **Climbs** (tick list with send records, summits, history), **Places**, **Views** (vistas, sketchbook, photographs), **Honors** (achievements, perks) |
| Backpack | `B` | Everything you carry in slots |

`Tab` (LB/RB) turns to the next tab, Left/Right or LT/RT turn chapters, the tab's own key or Esc (B) closes it. Chapter memory resets on close, so `J` always opens the Overview. The keys are rebindable (see [SAVES_AND_SETTINGS.md](SAVES_AND_SETTINGS.md)).

**Overview:** two columns of rows `{name, have, total, count, hint, tab, chapter}` built by `_overview_entries()`. `E`/A runs `follow_overview()` to open that collection's page; Back returns to the row once.

**Chapter API:** `chapter_count()`, `chapter_name(i)`, `chapter()`, `show_chapter(i)`, `turn_chapter(step)`, `open_at(tab, name)`. Chapters are built by `_begin_chapter(name)` while a page is written, and every chapter's lines stay in `_body` (hidden), so tests that read `_body` see the whole tab.

## Key files

| File | Role |
|------|------|
| `scripts/story/journal.gd` (`Journal`) | All pages (`_journal_page`, `_overview_page`, `_homestead`, `_missing_guardian`, `_quests_page`, `_press_page`, `_wildlife_page`, `_logbook_page`, `_places_found`, `_backpack_page`). |
| Data sources | `QuestLog`, `GuardianSearch`, `Camp`, `Friendship`, `TrailTales`, `Happenings`, `Rescues`, `Herbarium`, `FieldLog`, `Naturalist`, `Guidebook`, `Achievements`, `Perks`, `Discoveries`, `Landmarks`, `Vistas`, `Photos`, `Challenges`, `RockNotes`, `Inventory`, `Gear`. The journal only reads them. |
| `scripts/story/quest_target.gd` | The next step for the Quests tab's follow. |
| `scripts/ui/menu_input.gd`, `button_hints.gd` | Pad and key handling and prompts. |
| `tools/shots/journal_shot.tscn` | Pictures (`SHOT_PAGES`, `SHOT_PAD`). |

## How to extend it safely

**Add a collection to the Overview:** make the owner expose a count and total, add a row to `_overview_entries()` with `tab` and `chapter` so `E` opens the right page, and add (or reuse) a chapter in that tab's page builder with `_begin_chapter`. Run `tests/journal_test`: it fits-checks every tab and chapter and drives keys and pad.

**Add a page or chapter:** build it between `_begin_chapter(...)` calls; keep lines within `LINE_WIDTH` (396 px); lists use `MAX_SHOWN_TOTAL` (60) so hidden sets do not show "of 308" totals.

**Writing rules the design settled on:**
- Hints are hearsay or observation with a place and season, never pins ("someone saw X near the river in spring").
- Collapsed "N more to come" lines name at most two people (`_who_might`).
- Do not add a chapter called "Story": it clashes with the Quests tab.
- Anything about a Native character is the reviewed text only; see [QUESTS.md](QUESTS.md).

## Known gotchas

- The page is built text-first: tests read `_body`, not the drawn controls. Hidden chapters must still be written to `_body`.
- LT/RT are read as raw trigger axes (`InputEventJoypadMotion` on `JOY_AXIS_TRIGGER_LEFT`/`RIGHT`); RT is also `run`, so do not rely on an input action for them.
- Opening the Journal pauses the clock; any code that waits on the clock while it is open will stall.
- UI text must fit the 420 x 238 panel; `journal_test` is the guard. See also the dialogue/ui fit work in `scripts/ui/` (`keep_inside`, `fit_shot`).
- Known art leftovers: the reptile slot icon draws as a thin bar; the brown trout icon is odd.

## Tests that guard it

`journal_test` (fit, keys and pad on every tab and chapter), `menu_pad_test` (gamepad alone), `achievements_test`, `press_test`, `wildlife_test`, `settings_test` (HUD hides under the journal).

## Related

[QUESTS.md](QUESTS.md), [HOMESTEAD.md](HOMESTEAD.md), [WAYFINDING.md](WAYFINDING.md), [LESSONS.md](LESSONS.md).
