# Lessons and the guided first day

Two small teaching systems that never block play: the **guided first day** (`FirstDay`), which walks a new player through the basics one step at a time, and **first-try lessons** (`Lessons`), which teach an activity the first time it is tried. Both show a little card naming the one thing to do next, with its button, turn the line green with a soft chime when done, and go away for good.

## What they do

**FirstDay** (`scripts/story/first_day.gd`, a node `World` adds): a card under the clock with the next lesson, and a gold arrow pointing at what it is about (bobbing over a campfire or a fishing hole when on screen, at the screen's edge when not). Lessons, in order: `walk, talk, gather, backpack, quests, cabin, run, head_out, map, cook, sleep, climb, follow, fish`. Each waits for its moment, not a schedule: gathering after Clark's opening, the map once you reach Curry, cooking and the tent once evening comes, the climb once Wren waits at Firefall Slab, the cast once Greg's rod is in your pack. A lesson you already did on your own is marked off without being shown. Between lessons, from the walk to Curry until the first climb is ticked (`FIRST_CLIMB_QUEST` = `partner_apron`), the card says the story's next step ("Next: ...") and follows that quest on the map so the Tracker's gold pin leads the way (see [WAYFINDING.md](WAYFINDING.md)). If the player follows something else, it stops steering.

**Lessons** (`scripts/story/lessons.gd`, autoload `Lessons`, persisted): taught today are fishing, skiing, slackline, volleyball, the Half Dome cables (`cables`), rescue lowering (`lower`), riding a bike (`bike`: pedal hard, coast, ring the bell; from `BikeRide`), rafting and swimming (`rafting`, `swimming`, from `Rafting`), trading, the field log (`listen`), the press book (`press`), the weekly gift limit (`gifts`, from `GiftGiving`), food spoiling (`spoil`, from `Larder.teach_spoiling`, only for food that keeps a few days or less), and the switched-off Climbing v2 (`climb_read`, from `ClimbScreenV2`). Each activity calls `begin(id)` when it opens, `did(id, step)` as the player does each step, `stop(id)` when it closes. Steps can be done in any order; the card shows the first not done. A step the activity never reports moves on after `STEP_TIMEOUT` (30 s), and a lesson left unfinished `MAX_TRIES` (4) times counts as learned. While a step is on the card `teaching(id, step)` is true so an activity can go easy for that try (the fishing meter runs slower and its green is wider), with rewards unchanged.

- **Tips setting.** With Tips off the card never shows, but steps done still count, so turning Tips back on later does not lecture someone who knows.
- **Skip.** Hold Tab (or the left stick click) for half a second: action `skip_lesson`.
- **Old saves** (`replayed` is saved too) start with every lesson to learn, except those whose counter (`Perks.stat`, the lesson's `stat`/`veteran`) says you did that thing a few times already (casts 3, ski runs 2, slackline crossings 2; press book and field log by count).
- **Layering.** Lesson card on a `CanvasLayer` at layer 22: over minigames (18 to 20), under the journal (25), pause (28), dialogue (30). `where: "hud"` lessons sit under the clock, wait for FirstDay's card and covered HUD, and never replace an activity's own lesson. An activity that happens out in the world (riding a bike, rafting, swimming) has `"busy": true`, so a lesson about something you come across, like a bird calling, waits for it too. The quest line keeps clear of the card (it's in the `hud_keep_clear` group), and so do the raft's talk bubbles (`Lessons.covers(rect)`). The bike's is marked `"first": true`: you'll most likely ride on day one, when FirstDay's card is always up, so that card waits for it (`Lessons.goes_first`). Text goes through `MenuInput.button`, so it follows rebound keys and works without a HUD.
- `Lessons.wait(bool)` tucks the card away between runs or menus; `learn(id)` marks learned silently; `replay()` backs the **Replay lessons** row in the pause menu's Settings: it clears everything learned and puts every lesson in `replayed`, so a lesson teaches again even to a veteran whose counter would skip it (`learn` takes it back off the list). `learned_count()` is what the row reports.

## Key files

| File | Role |
|------|------|
| `scripts/story/first_day.gd` (`FirstDay`) | The first-day card and arrow, the story guide. |
| `scripts/story/lessons.gd` (`Lessons`) | `LESSONS` data and the API above. |
| Call sites | `scripts/fishing/fishing.gd` and `fishing_minigame.gd`, `scripts/ski/ski_minigame.gd`, `scripts/slackline/slackline_minigame.gd`, `scripts/volleyball/volleyball_screen.gd`, `scripts/objects/half_dome_cables.gd` + `scripts/world/cables_minigame.gd`, `scripts/raft/rafting.gd`, `raft_ride.gd` and `swim_ride.gd`, `scripts/story/rescues.gd`, `scripts/shop/vendor.gd`, `scripts/story/field_log.gd`, `scripts/objects/plant_specimen.gd`. |
| `scripts/ui/settings.gd` | `Settings.tips`. |

## How to extend it safely

**Teach a new activity**
1. Add an entry to `Lessons.LESSONS`: `title`, `where` ("top" over a screen of its own with a `y`, or "hud"), `busy` for a "hud" lesson about something you're in the middle of, optional `stat` + `veteran` (so old saves that clearly know it skip it), and `steps` of `{id, kb, pad}`; keep each line to one action with its button in `[brackets]`.
2. In the activity: `Lessons.begin("id")` on open (idempotent), `Lessons.did("id", "step")` at each real action, `Lessons.stop("id")` on close. If the activity can go easier, check `Lessons.teaching("id", "step")`.
3. Test it in `tests/lessons_test` with **polling waits**, not fixed timers (fixed waits were flaky).

**Add a first-day step:** add the id to `FirstDay.LESSONS` in order, a `_ready_for` condition, `text_for`, and a target for the arrow (`_target_for`). Update `first_day_test`.

**Do not** add lessons for climbing while the climbing rebuild is in flux: it teaches itself (`ClimbMinigame._hint`); see [CLIMBING.md](CLIMBING.md).

## Known gotchas

- Keep lessons non-blocking: nothing waits on the card.
- Never let a lesson card cover a minigame's own HUD: use `y` offsets (slackline sits lower).
- Left out on purpose: the camera shot list and the climbing screen, which teaches on its own (`ClimbMinigame._hint`, `_reach_lesson`).
- New game: `Lessons.start_new_game()` is called from `NewGame.reset` and `FirstDay.start_new_game()` from `World`; both are saved (persist group).
- In shot tools set `Settings.tips = false` or the first-day card appears in every picture.

## Tests that guard it

`first_day_test`, `lessons_test`, `settings_test` (tips), `qol_test`.

## Related

[QUESTS.md](QUESTS.md), [WAYFINDING.md](WAYFINDING.md), [SAVES_AND_SETTINGS.md](SAVES_AND_SETTINGS.md).
