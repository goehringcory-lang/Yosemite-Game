# People: schedules, routines, talk and friendship

How the park's people stand, walk, talk and get to know you. This page covers where a person is at a given hour, what they say, and what lives on top of that (hearts, gifts, habits). Quests are in [QUESTS.md](QUESTS.md).

## What it does

- **Standing and strolling.** An `NPC` (`scripts/story/npc.gd`) starts at a named marker (`spot`) plus an `offset`, and strolls within `wander_radius`.
- **Timetables.** `NPC.timetable` is a list of stops like `"9:00 plaza"`: a time and a marker name in the same region. The person walks to each stop over open ground (`WalkGrid`, a grid of 16 px cells) when its time comes and strolls about it. The first stop is home: a *visitor* comes out of it in the morning and goes in at night; someone with quests stays out and stands there overnight, and **should be back at `spot` through the middle of the day** so the Journal's "where to find them" holds. Timetables are authored in the story overlay scene (see `scenes/story/content/curry_village.tscn`). `NPC.parse_timetable` and `stop_index` read them.
- **Daily routines.** The main cast (23 people) also keep a full day from `data/park/routines.json`, read by `Routines` (`scripts/story/routines.gd`): up and at work, a meal, an evening by the fire or on the porch, and bed. A region's entry holds `day` and may hold `wet`, `snow` and a festival id for other days. Each stop is like a timetable stop (`"9:00 plaza"`) plus an optional activity word (`work`, `meal`, `fire`, `porch`, `walk`, `festival`, `bed`; `Routines.ACTIVITIES`), and `labels` names spots for the Journal and map. `NPC` loads today's stops (`Routines.day_kind`, `stops_of`), replacing its authored timetable for people who have a routine. A routine never leaves the region, and on any non-festival day the person is back at `spot` through the middle of the day (`MIDDAY_HOURS`). The last stop is bed: still outdoors and talkable. `Routines.where_now(id)` answers without the region loaded. Native characters have no routine.
- **Comes and goes.** `stays` (Always / Early home / Later home) plus `CharacterData.early_home` and `early_until` move someone's house during the story; `only_on_step` and `away_on_step` ("quest_id:step index") make someone present only, or absent, while a quest is on a step.
- **Travellers.** (Also Dara Whitlow's night sky program: see `AstronomyProgram` below.) `Travelers` (`scripts/world/travelers.gd`, added by `World`) sends six invented visitors on a day of their own *between* Valley areas (two Camp 4 climbers out to El Capitan and back, a patrol ranger to Curry, a Housekeeping kid to the store and post office, an Upper Pines hiker to Mirror Lake, an Ahwahnee guest to a photographer's studio). Where each one is comes from the clock alone (`GameClock.smooth_minutes()`), so it holds after naps, drives and loads, and nothing is saved. They exist as `Traveler` nodes only in shown regions and hand over across seams with no fade. Their walks are measured on the real maps into `data/park/walks.json`. They chat but give no quests and keep no hearts.
- **Noticing and life.** NPCs turn to look at the player, greet friends, chat with each other (`_start_chat`), and do small business while standing (`IdleHabits`: chalk up, frame a shot, shift a tray). Portraits have moods (`PortraitPainter`), and a "breathing column" in each sheet.
- **Talk.** Without a quest, a story beat or a hint, `SmallTalk` picks a line by season, weather, time of day, where they stand, hearts, finished side stories (`after`), rumours of the Guardian's cave (`CaveRumors`), and what you have been up to (`Friendship.news`). Lines that fit now are weighted (`WEIGHTS`), and the same line never repeats twice running.
- **Hearts.** `Friendship` (autoload): up to five hearts each, from talking (once a day), finishing their quests, and a weekly gift (`GiftGiving`). Heart scenes (`HeartScenes`) play at 3 and 5 hearts. Nothing ever takes hearts away.
- **Wanderers and critters.** Visitors and animals that are not people are separate: `Wanderers`/`Wanderer`, `Critters`, and the wildlife scripts (`bear`, `deer`, `coyote`, `bobcat`, owls, falcons).

## Key files

| File | Role |
|------|------|
| `scripts/story/npc.gd` (`NPC`) | Everything above for one person. `interact()` runs a conversation through `QuestLog.talk_to`; `places()` feeds the Journal and map. |
| `scripts/story/character_data.gd` + `data/characters/**.tres` | Bio, idle and rare lines, story beats, home, `visitor`, `staff`, review flag and sources. Folders: `hikers/`, `rangers/`, `staff/`, `visitors/`. |
| `scripts/story/routines.gd`, `data/park/routines.json` | Daily routines: stops by day kind, activities, labels. |
| `scripts/world/travelers.gd`, `traveler.gd`, `data/park/walks.json` | Travellers and their measured walks. `tools/travelers/measure_walks.tscn` writes the walks. |
| `scripts/story/small_talk.gd`, `cave_rumors.gd` | Everyday talk. |
| `scripts/story/friendship.gd`, `hearts.gd`, `heart_scenes.gd`, `gift_giving.gd` | Hearts, painted hearts, scenes, gifts. |
| `scripts/story/idle_habits.gd`, `portraits.gd`, `portrait_painter.gd` | Business and mood portraits. |
| `scripts/world/walk_grid.gd` | Walkable cells per region, built the first time someone asks for a route. |
| `tools/npcgen/` | Draws people (sheets, portraits). See below. |

## How to extend it safely

**Give an existing person a timetable or move them:** edit the `timetable` on their node in the story overlay. Every stop must be a marker in that region; every stop must be reachable from every other (`timetable_test` checks the Village and Curry). Keep them at `spot` through midday.

**Give someone a routine or change one:** edit their entry in `data/park/routines.json` (keyed by character id, then region). Every stop must be a marker in that region and reachable from their own spot; keep a meal and a final bed stop on every day, and midday at `spot`. Do not add routines for Native characters. `routines_test` checks all of this.

**Add a traveller:** add a `PLANS` entry in `Travelers` (stops: at/region/spot/offset/face/going/lines; plan: seasons/dry/rest/rest_lines/home_at/scale), a character in `data/characters/visitors/traveler_*.tres` (`visitor = true`, bio ends "Not a historical figure."), a look in `tools/npcgen/looks.gd`, then **re-measure the walks**: `godot --headless --path . res://tools/travelers/measure_walks.tscn`. Re-measure after any plan or map change; `travelers_test` checks every walk exists. Walks for a camp that moved need re-measuring too.

**The night sky program** (`AstronomyProgram`, a Travelers plan source like `GuidedHikes`): Dara Whitlow and five stargazers. Plans with `"night_sky": true` travel only on nights `Stargazing.runs_on` (Spring 15 to Fall 14, no rain or snow, cloud at most `CLOUD_LIMIT`); on other days Dara keeps her rest stop (the Welcome Center from 1 PM) until `AstronomyProgram.rest_until` (9:20 PM on a cancelled night in season, 5 PM out of season), and the stargazers stay in. `"pace"` walks a plan faster than `WALK_SPEED` (1.6 here, so the Welcome Center to the field takes about half an hour; durations and `Traveler` speed both use it). Each stand point is `spot@id`, one per person per spot, so a person's two stops at the same spot share one offset. Program walkers carry a `RedFlashlight` and no lantern (`ActivityProps`). Re-measure the walks after changing the plan.

**Add everyday talk:** edit `SmallTalk` for that person. Keep lines short and in character. Loves for gifts must be giftable food or forage, not story items.

**Add a new person's art:** run `godot --headless --path . -s res://tools/npcgen/npcgen.gd -- <id>` (it writes just that finished sheet), portraits via `tools/npcgen/portraits.gd` (restore the rest), normals `python3 tools/normals/normals.py <files>`, then `godot --headless --path . --import`. npcgen adds the breathing column itself.

**Native characters (Tenaya, Maggie Howard, Lucy Telles, Maria Lebrado, Carrie Bethel):** no new dialogue, small talk, heart scenes, gestures or habits until tribes have reviewed them. They keep to blinking, breathing and looking round. Guard lists: `SmallTalk.AWAITING_REVIEW`, `IdleHabits.REVIEWED`, `Portraits.REVIEWED`.

## Known gotchas

- `World.go_to_region` unpauses the clock, so tests re-pause and reset `GameClock._elapsed` after it. Setting the clock back leaves travellers ahead (they just wait): call `Travelers.forget()`.
- Under xvfb frames are slow (20 frames of running clock is about 4 game minutes). In shot tools set `Settings.tips = false` and emit `GameClock.time_changed` so the HUD shows the right time and no first-day card.
- The `NPC` class has a member `_stop`, so no method of that name.
- The walk grid's 16 px cells close narrow bridges in the Village; the walk measurer uses a finer grid (`WalkGrid.finer(region, 8, Vector2(20,12))`).
- Tests run with a high `Engine.time_scale`: keep movement on the physics tick and smooth only the drawing (`SmoothMotion`).
- Small regions (the Lamon homestead) are fully on screen, so people there walk instead of snapping to a stop.

## Tests that guard it

`timetable_test`, `routines_test`, `travelers_test`, `friends_test` (small talk, hearts, heart scenes), `cast_test` (every person has art and sources), `living_test`, `wildlife_test`, `valley_life_test`.

## Related

[QUESTS.md](QUESTS.md), [JOURNAL.md](JOURNAL.md), [WAYFINDING.md](WAYFINDING.md), [CAST.md](CAST.md).
