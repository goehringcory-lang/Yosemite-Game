# Restoration sites

Places the player brings back from old damage, and then watches recover over the seasons after. The first is the meadow below Cathedral Lakes, gullied and stripped by the sheep of the 1860s to 1900s. Others can follow: another meadow, a lake where the frogs come back.

## What it does

A site is damaged when the player first finds it. The player does the work through ordinary quest `work` steps, and when the last work spot is done the site's clock starts. From then on it recovers by itself, one stage at a time, on days set by the calendar. The player has to come back to see it.

| Stage | Id | The meadow below Cathedral Lakes |
|-------|----|----------------------------------|
| Damaged | `damaged` | Bare dust and pebbles, a raw gully, dry tufts, corn lilies (the map's own). From the first visit. |
| Worked | `worked` | The day the last spot is done: rock and sod plugs, sedge plugs in rows, raked seed, roped shortcuts. |
| Holding water | `wetting` | 7 days later: pools behind the plugs, dark wet ground beside the gully. |
| Sedges | `sedges` | Summer 18 of the next year, as the snow melts out (it lies on this meadow into late summer most years): sedge over the bare ground; the gully a green swale. Work spots show healed. |
| In flower | `wildflowers` | Summer 24 of that year: flowers through the sedge. Half the extra forage. |
| Thriving | `thriving` | Fall 4 of that year, for good: lush turf to the edges, denser flowers and seed heads than any meadow never hurt, bees and butterflies, 2.5 times the deer, 4 extra things to gather, and the upswept moonwort. |

Thriving comes in the fall of the year after the work, about five seasons on from the earliest summer work. That is usually the Guardian's Year, after the finale.

![The meadow below Cathedral Lakes at each stage: as found, the work asked for, worked, holding water, sedges, in flower, thriving, and thriving the summer after](meadow_restoration_stages.png)

*Left to right, top to bottom: as found, the work asked for, worked, holding water, sedges, in flower, thriving (fall), thriving the summer after. Drawn by `tools/shots/restoration_shot.tscn`.*

![In the game: the damaged meadow with the work asked for, and the same meadow in flower a year later](meadow_before_after.png)

![Camping by the lakes, the water read at first light, the upswept moonwort, and its press-book page](meadow_play.png)

*`tools/shots/meadow_play_shot.tscn` plays the whole line in the real World (the quests, every work spot, a real night out, each stage, the moonwort) and takes these; it quits with 1 if a step goes wrong.*

## Key files

| File | Role |
|------|------|
| `scripts/story/restoration.gd` (autoload `Restoration`) | `SITES`, the stages, `stage()`, `has_reached()`, `is_complete()`, `next_stage_text()`, `news_for()`, `wildlife_odds()`, `extra_forage()`, `dress()`, `woke_out()` / `woke_out_today()`, `age_to()` (tests). Saved: `finished` (site → day index the work was done), `told` (highest stage announced), and the last night-out morning. |
| `scripts/story/restoration_patch.gd` (`RestorationPatch`) | Draws a site on the ground by stage ("look": `meadow`), fades under snow, says the stage's news the first time the player stands in it, and animates the thriving meadow's insects. |
| `scripts/story/photo_point.gd` (`PhotoPoint`) | The rebar stake at a site: what it looks like today, the work so far, when the next change comes. |
| `scripts/story/meadow_work_art.gd` | How the meadow's work spots look (`plug`, `rut_fill`, `lodgepole`, `sedge`, `well`, `seed`); `WorkSpot` hands kinds it doesn't draw to it. |
| `scripts/story/stewardship.gd` | The work: tasks (`meadow_*`) and spots (`cathedral_*`). A task with `"dawn": true` can only be done before 10 AM on the morning after a night out in its region. `grown_back()` follows the site's stage. |
| `data/quests/muir_hoofed_locusts.tres`, `muir_sod_and_sedge.tres`, `enid_meadow_remembers.tres` | The chain (see [QUESTS.md](QUESTS.md), [CAST.md](CAST.md)). |

Hooks elsewhere, each a line or two: `StoryContent.attach` calls `Restoration.dress`; `World.sleep` calls `Restoration.woke_out` after a night out; `PlantSpawner` skips a plant with `"restored": <site>` until that site is complete (and regrows when it completes mid-season); `ForageSpawner._spawn_restored` adds forage inside a site's rect; `Deer._place_odds` multiplies by `wildlife_odds`; `QuestLog.is_step_done` knows the `restored` step.

## The `restored` quest step

`{"type": "restored", "site": "cathedral_meadow", "stage": "sedges"}` is done once the site has reached that stage. It takes seasons, not work, so give it `"place"` for the map (the tracker points at the site's photo point by itself; a `"spot"` has to be a node in a scene file, and the photo point is added at run time), and a reminder that says when to look. The quest list shows the stage now and the date of the next change. Mark the quest `unhurried` so the giver's other quests aren't held up while the player waits.

## How to add a site

1. Add an entry to `Restoration.SITES`: `name`, `title`, `region`, `rect` (region pixels), `look`, `tasks`, `timeline` (`{"days": n}` or `{"years": n, "season": s, "day": d}` per stage after `worked`), `news` and `photo` lines per stage, `wildlife`, `forage`, and whatever the look draws from `layout` (the meadow uses `gully`, `rut`, `photo_point`).
2. Add the tasks to `Stewardship.TASKS` and their spots to `Stewardship.SPOTS` (literal entries; spot ids are saved, never rename one). Spots must stand on walkable ground inside the rect: `exit_access_test` walks to every one.
3. A new look: `_draw_<look>()` in `RestorationPatch` (and its moving life in `_draw_life`), new spot kinds in `MeadowWorkArt.draw` or a sibling file.
4. A plant that comes back: give it `"restored": "<site>"` in `Herbarium.PLANTS`, append it at the **end** of the list (frames are in list order), and draw it with `tools/plants/plant_art.tscn` and `tools/plants/pressings/build.py`; then upgrade its new 16 px frame to 32 px with `tools/art32/upgrade_frame.py` (its header has the steps; `upgrade.py` needs the full git history, which a cloud session's shallow clone lacks).
5. Quests: `work` steps for the job, then `restored` steps for the wait.
6. Test it like `tests/meadow_restoration_test.gd`: the stage days, a save and load at every stage, the patch and photo point in the real region, the plant before and after.

## Known gotchas

- Nothing ticks. The stage is worked out from the finish day and today, so sleeping through winter, the Tioga closure and loading an old save need no special case. Don't add per-day state.
- `age_to()` can't always land on an exact stage: a stage tied to a season can't be had on every day. It picks the nearest stage past it.
- The patch draws over the map's ground and under its `Flora` tiles and entities. Map plants (the corn lilies, which really do spread in grazed meadows) stay as they are.
- Seasonal plants and the moonwort follow the season too: no moonwort in winter or spring.

## Tests that guard it

`meadow_restoration_test` (the whole line, every stage, saves), `guardian_year_test` (Stewardship), `press_test` (plants grow where they say, the moonwort only once restored), `playthrough_test` (ages the site for `restored` steps), `data_refs_test` (sites and stages named in steps exist), `exit_access_test` (spots can be walked to), `homestead_test`.

## Related

[QUESTS.md](QUESTS.md), [HOMESTEAD.md](HOMESTEAD.md), [REGIONS.md](REGIONS.md), [SAVES_AND_SETTINGS.md](SAVES_AND_SETTINGS.md).
