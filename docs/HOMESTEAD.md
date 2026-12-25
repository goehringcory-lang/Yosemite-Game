# Homestead, cabin and quest gifts

Your home is the Lamon Homestead (`lamon_homestead` region): James Lamon's old log cabin, beside the missing Guardian's empty camp. It starts bare and leaky, and grows as quests finish. Becoming a Yosemite resident is the story's main reward, so most quests hand over a thing for the cabin, the yard or the gear tent instead of food.

## What it does

- **Camp pieces** (`Camp.PIECES`): yard things given by a quest (apple-box chest, camp stool, gear rack, ranger's lantern, apple tree, kitchen garden, and so on). Each stands in the yard from the day its quest is done and says who gave it.
- **Keepsakes** (`Camp.KEEPSAKES`): every main-line quest leaves one small thing on the plank shelf by the cabin hearth.
- **Cabin things** (`Camp.CABIN`): roof, rope bed, table, hearth, glass windows, kitchen, loft, porch. Each has `where` = `outside`, `inside` or `both`.
- **Gear tent** (`Camp.GEAR_TENT`): the tent at the cabin that holds your climbing rack, plus about a dozen fittings. See `gear_tent.gd`; sized cams, nuts and rope are part of the gear data (`data/gear/`).
- **Residency** (`Camp.RESIDENCY`): Passing through, Camper (3 things), Seasonal (10), Local (22), Resident (38 and a winter), Old-timer (66 and a winter). `Camp.residency_news()` announces a step once, appended to the quest reward text.
- **Unseen things:** `Camp.unseen` is filled when a quest completes. A twinkle shows on the piece until you walk within reach of it or use it, and the park map draws a home flag. The HUD toasts "Homestead: ...".
- **Yields:** an entry with a `yield` ({item, count, every, seasons}) gives something back (apple tree, garden, root cellar, table's bread box) via `Camp.can_harvest` / `Camp.harvest`. They do not pile up.
- **Sleeping:** you sleep in the cabin from night one (bedroll on the floor until `lamon_orchard` gives the rope bed). `World.sleep` wakes you at the cabin's `bed` marker after any home night. The cabin bed refuses on a feast night and sends you to the tent (`GuardianFeast`).
- **The camp chest:** `put_away` / `take_out`, 10 kinds of thing (`CHEST_SPACES`), 6 more with the bear box. Food keeps spoiling at the usual rate (`Larder`).
- **Gear bag:** the bag holds `Gear.BAG_ROOM` (24) of bulk, plus 12 with a haul bag; the rack at camp holds the rest.

- **Your own bike** (`Camp.PIECES`, `bike_rack`, from Tina's *Strays*): a rack by the cabin for your bike, with six cans of paint beside it. The bike itself is `Bikes`' to keep track of (it may be out, or parked across the Valley); Use on the cans opens `CampPiece.open_paints()`. See [BIKES.md](BIKES.md).

## Key files

| File | Role |
|------|------|
| `scripts/story/guardian_camp.gd` (autoload `Camp`) | All the data lists above, ownership, residency, chest, harvest, `dress(region)`. Ownership comes from `QuestLog`, with only the chest, `kettle_day`, `unseen`, `yield_day`, `residency_told` and `note_read` saved (`Camp.save_data`). |
| `scripts/story/camp_piece.gd` | Draws a yard piece (no art files; `FOOTPRINT` sets the cleared space). |
| `scripts/story/cabin.gd` | The cabin from outside (`Cabin.POS`). Frees decoration under it. |
| `scripts/story/cabin_room.gd`, `cabin_piece.gd`, `cabin_porch.gd`, `cabin_bed.gd` | The room, furniture, porch (drawn in front of the player), and the bed (extends `tent.gd`). |
| `scripts/story/gear_tent.gd` | The gear tent (`GearTent.POS`) and its fittings. |
| `scenes/regions/guardian_cabin.tscn`, `scenes/story/doors/lamon_homestead.tscn` | Written by `tools/hubs/build_cabin.gd`. |
| `scripts/story/larder.gd`, `granary.gd` | Food keeping. |

## How to extend it safely

**Add a quest gift:**
1. Add a dictionary to `Camp.CABIN` (inside/outside), `Camp.PIECES` (yard) or `Camp.GEAR_TENT`, with `id`, `name`, `quest` (the quest that gives it), `from` (giver id; not a Native character), `got` (reward line, shown as "For your homestead: ..."), `text` (look-at text), and `pos`.
2. Outside cabin things also need an entry in `CabinPiece.OUTSIDE_AT`; things on furniture go in the `ON_TOP` list.
3. Anything in the yard needs room: add its footprint to `CampPiece.FOOTPRINT` and a clear rect to `Camp.YARD_CLEAR` if it stands on dressing, and make sure it clears `Dec_`, `WildDressing` **and** `Flora` children under it (plants hide pieces otherwise).
4. Run `tests/homestead_test`, `cabin_test`, `guardian_camp_test`, `gear_tent_test`, `gear_bag_test`.

**Rebuild the cabin scene:** `godot --headless --path . -s tools/hubs/build_cabin.gd` (new `class_name`s need `godot --headless --path . --import` first).

- **Wall space inside is tight.** Most of the back wall at y 100 is taken; the blaze line's two pieces (`patrol_map` at x 444, `blaze_rubbings` at x 262) sit in the gaps. Check a new wall piece in a picture (`tools/shots/blazes_shot.tscn` or `cabin_shot.tscn`) before settling its x.

## Known gotchas

- `NightLight` sets `visible` itself every frame, so dim the cabin's light with `strength`, not `visible`.
- Hitboxes on regions that are off stage: guard with `if _hitbox`, not `is_inside_tree`.
- Get the player through the `world` group, not `current_scene` (tests break otherwise).
- Tests that expected waking at `lamon_homestead` now wake in `guardian_cabin`. There is no forage indoors: step outside first.
- The gear tent still auto-pitches whenever you own climbing gear.
- Food-only rewards were kept on purpose for a few quests (Muir's, Marchand's gown, Hodges's pack set, Megatron cardboard, Reyes's scope, Bellamy's winter train, Clark's beats, Native keepers). Do not "fix" these.
- Lamon's note (`Camp.LAMON_NOTE`) opens 2.8 seconds after you first enter the cabin; old saves default to already read.

## Related

[QUESTS.md](QUESTS.md), [CLIMBING.md](CLIMBING.md) (the rack and gear), [SAVES_AND_SETTINGS.md](SAVES_AND_SETTINGS.md), [ECONOMY.md](ECONOMY.md).
