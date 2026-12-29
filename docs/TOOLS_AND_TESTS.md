# Tools and the test suite

How to run the checks, what each one guards, and what the scripts in `tools/` are for. Everything here is run with Godot 4.7; there is no other build system.

## Running things

Godot is not preinstalled in a cloud session: download 4.7 from the godot-builds releases (the CI does). A fresh clone needs the import step once (`godot --headless --path . --import`) because `.godot/` is not committed; `tests/run_all.sh` does it for you when `.godot/imported` is missing.

```bash
# every test (about 40 minutes in CI; run only one Godot/suite at a time locally)
GODOT=/path/to/godot tests/run_all.sh

# one test
godot --headless --path . res://tests/story_test.tscn      # exit code = failed checks

# the real-screen climbing test needs a window
xvfb-run -a godot --path . res://tests/climb_screen_test.tscn

# a tool (most are scenes; some are `-s` scripts)
godot --headless --path . res://tools/map/list_regions.tscn
godot --headless --path . -s res://tools/hubs/build_cabin.gd
```

- `run_all.sh` runs every `tests/*_test.tscn` headless, except `climb_screen_test`, which needs a display (it runs under `xvfb-run` when available, else is skipped). Each test has a timeout (300 s; `transitions_test` gets 600 s). A **`SCRIPT ERROR` anywhere in a test's log fails it**, even if every check passed, because a script that fails to compile can leave checks passing. Logs go to `/tmp/yosemite_<name>.log`.
- Each test prints `PASS`/`FAIL` lines and exits with the number of failures. A test that hangs (often a script that did not compile) is killed by the timeout: look for the last `PASS` line to find it.
- Re-run only what failed while you fix it. Do not run the whole suite again unless more than a fifth failed.
- Python tools (`tools/art32`, `tools/seams`, `tools/flora`, `tools/normals`, `tools/fishing`) need Pillow and numpy.
- **New `class_name`s** need `godot --headless --path . --import` before any `-s` script or test sees them.
- **Godot's generated files:** the repo tracks a `.uid` beside every script and shader and a `.import` beside every image (not in `docs/`, which has a `.gdignore`). Commit the new ones with the change that adds the file. `--import` can rewrite uids in already-tracked `.import` files: revert that churn, do not commit it.
- Do not hand-edit generated content: `scenes/regions/generated/`, `assets/audio/`, and art produced by scripts. Edit the generator and rerun it.

## CI (`.github/workflows/`)

| Workflow | Runs | What it does |
|----------|------|--------------|
| `tests.yml` | every PR, pushes to `main` | `tests/run_all.sh` (60 min limit; main takes about 40). |
| `renderer.yml` | every PR | `tools/shots/renderer_compare.sh`: tours the park under the Compatibility renderer (twice, to measure animation noise) and Forward+, with sprites unlit, then `tools/shots/compare_shots.gd` compares picture by picture; fails if Forward+ differs by more than the noise plus 1 %. **Its failures are real** (it caught a rebuilt region looking different); it is not flaky. |
| `lighting.yml` | every PR | Takes lit and unlit pictures of every outdoor area at dawn, noon, dusk and night, rooms and the Firefall Slab climb, half of them on each of two runners (`shots 1/2` and `shots 2/2`), and `shots` pushes them all, side by side, to a `shots/<branch>` branch. For eyes, not a pass/fail gate. |
| `build.yml` | manual or a `v*` tag | Exports Windows, macOS (ad-hoc signed) and Linux; a tag drafts a GitHub release. |

The project rule is **merge PRs once every CI job passes, renderer compare included.** Locally the renderer compare works with `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json` and `xvfb-run`.

## What the tests guard

About 140 test scenes, one `tests/<name>_test.tscn` + `.gd` each (the `.gd` header says what it checks). Grouped:

**Core loop and story:** `smoke_test` (walk, forage, save and load, curfew), `core_loop_test` (one game through every activity: gather, press, climb, slackline, saving part-way up a wall, and loading it all back), `story_test`, `story_tree_test`, `world_story_test`, `playthrough_test` (plays every quest from a new game), `side_quests_test`, `cast_test`, `reward_function_test`, `perks_test`, `achievements_test`, `friends_test`, `first_day_test`, `lessons_test`, `bookends_test`, `chapters_test` (chapter cards and the shape of the year), `title_test`, `qol_test`, `polish_test`, `touch_test` (early Use, controller rumble, sheets and cards that wait a beat, a save that failed), `world_dressing_test` (every set-up scene's scenery reaches the played world, night glows stay behind you).

**Climbing v1:** `climb_test`, `climb_checks_test`, `climb_screen_test` (xvfb), `climb_access_test`, `climber_hands_test`, `gear_placement_test`, `climber_trades_test`, `rescue_test`, `assist_test`. **v2:** `climb_v2_*` (test per system plus `_integration`, `_controls`, `_fear`, `_look`, `_art`; `_routes` and `_big_routes` lead every route on the game's own kit; `_polish` covers the HUD and `ClimbStart`'s handoff).

**Homestead and economy:** `homestead_test`, `cabin_test`, `guardian_camp_test`, `guardian_rounds_test`, `guardian_year_test`, `gear_tent_test`, `gear_bag_test`, `trade_test`, `cooking_test`, `chef_test`.

**World, regions, movement:** `travel_test`, `exit_access_test`, `reach_everything_test`, `press_everything_test`, `hidden_spots_test`, `road_clear_test`, `geography_test`, `seams_test`, `stream_test`, `valley_atlas_test`, `valley_links_test`, `valley_floor_test`, `transitions_test`, `transition_test`, `crossing_test`, `continuity_test`, `arrival_test`, `arrival_title_test`, `seam_hitch_test`, `staged_setup_test`, `open_world_test`, `open_world_tour_test`, `open_world_expansion_test`, `trail_network_test`, `trailheads_test`, `travel_network_test`, `wilderness_test`, `wilderness_branches_test`, `backcountry_hubs_test`, `interiors_test`, `room_polish_test`, `ground_art_test`, `flora_zones_test`, `living_test`, plus one test per built area (`north_rim_test`, `white_wolf_test`, `lyell_canyon_test`, `clouds_rest_test`, `glacier_road_test`, `tioga_pass_test`, `sunrise_camp_test`, `glen_aulin_camp_test`, `curry_village_test`, `ahwahnee_test`, ...).

**People:** `timetable_test`, `memorials_test` (who passes away and when, what still works after, and that every gravestone stands clear and can be walked to), `travelers_test`, `friends_test`, `huff_test`, `valley_life_test`, `sign_raid_test`, `postman_test`, `puffy_test`, `wren_story_test`, `high_sierra_*_test`, `camp_festivals_test`, `guided_hikes_test`, `pack_trains_test`, `trail_tales_test`, `outer_keepers_test`, `gear_ladder_chains_test` (Salathé's Lost Arrow and Matthes's glacier chains, and the sights they stand at), `summer_high_sierra_test` (the Tioga mines, the Grand Canyon of the Tuolumne and the frog lakes: every stop, a real night out for each, smoked trout), `tie_sing_test`.

**Look and feel:** `lighting_test`, `seasons_test`, `seasonal_events_test`, `storm_test`, `weather_fx_test`, `wind_test`, `radiance_gi_test`, `climate_test`, `audio_test`, `eggs_test`, `look_away_test`, `menu_pad_test`, `settings_test`, `journal_test`.

**Activities:** `fishing_test`, `ski_test`, `winter_huts_test`, `slackline_test`, `slackline_view_test`, `slackline_bounce_test`, `slackline_edges_test`, `slackline_scenery_test`, `travel_slackline_test`, `river_test` (the Merced as rafts find it: the chart, the level through the summer, floats at three levels, what everyone says), `raft_trip_test` (a whole raft trip by keys: renting, beaches, a swim, seams, saving, the landing), `volleyball_test`, `half_dome_test`, `backpacking_test`, `photos_test`, `press_test`, `wildlife_test`, `binocular_test`, `map_fog_test`, `valley_map_test`, `landmarks_test`, `vistas_test`, `finds_test`, `rock_notes_test`, `blazes_test`, `happenings_test`, `wax_box_fire_test`, `stargazing_test` (the night sky program, Dara's quests and readings, the green laser), `bikes_test` (the Bike Share from signing up to snow days: racks, pavement, riding, errands, your own bike, saving).

Tests share a style: boot `World` (or a system) headless, set `SaveManager.save_path` to a private file and delete it, pause `GameClock`, check, and `get_tree().quit(failures)`. Use polling waits rather than fixed timers. Tests run with a high `Engine.time_scale`, so keep gameplay movement on the physics tick.

## `tools/` by purpose

| Folder | What it is |
|--------|------------|
| `mapgen/` | Builds hub maps from real elevation and OpenStreetMap data (`mapgen.tscn`); hub art, buildings, flora; `patch_land.sh`. |
| `hubs/` | Builders and `rebuild_*.sh` wrappers for each hand-made area, interiors, corridors, the cabin; `dress_wilds.tscn`; `finish_valley_floor.sh`. See [REGIONS.md](REGIONS.md). |
| `art32/` | The 32 px art pipeline: `upgrade.py`, `migrate_built.py`, `ground32/`, `regen.sh`, `breathe_column.py`. See [ART32.md](ART32.md). |
| `npcgen/` | Draws people, animals and item icons (sheets, portraits, wildlife, gear). |
| `audio/` | Synthesizes all sound and music (`build_sounds.gd`, `build_music.gd`, `build_climb_v2_sounds.gd`, `build_bike_sounds.gd`). Do not hand-edit `assets/audio/`. |
| `bikes/` | The Valley's paved bike paths: `lay_bike_paths.py` (tiles), `repaint.sh` (the ground), `pavement.py` (where it's paved, for `Pavement`), `stand_art.py` (racks, signs, Tina's canopy, paint cans). See [BIKES.md](BIKES.md). |
| `seams/` | Measure, audit and bend seams: `measure_seams`, `seam_audit`, `link_audit`, `morph_seams.py`, `river_crossings.py`, `seam_pops.py`. |
| `flora/`, `plants/`, `forage/` | Place trees and plants by life zone (`retree.py`, `plant.py`), clear hidden spots, plant art, forage audit. |
| `fishing/` | `river_pools.py`: fishing holes in rivers. |
| `raft/` | The raft trips: `river_chart.py` charts the painted river (run it again after repainting a ground the Merced crosses), and the art. See [RAFTING.md](RAFTING.md). |
| `normals/` | `normals.py`: normal maps for lit sprites and grounds. |
| `map/`, `valley/`, `travel/`, `travelers/` | `list_regions.tscn` (regions.json), the Valley layout, trailhead sign placement, `measure_walks.tscn` (walks.json). |
| `discovery/` | Find spots, curio and trail-tale icons, region survey, place list. |
| `climb_v2/` | `convert_routes.tscn`, `topo.py`. |
| `high_sierra/`, `ui/`, `fonts/`, `wildlife/` | Camp art, UI art, fonts, a habitat census. |
| `perf/` | `bench.tscn`, `region_memory`, `arrival_probe`, `crossing_probe`, `seam_walk`, `bike_ride`, `transition_profile`, `fade_profile`: measure load times, frame times, arrival and crossing smoothness. |
| `sweep/` | `region_sweep.tscn`: visits every region in each season by day and night so script errors show up in the log. |
| `audit/` | `monkey.tscn`: starts a new game and plays it with random input (walk, use, menus, tools), hopping to a random area, season and hour every few hundred frames, so script errors that only a player would stumble on show up in the log. `MONKEY_SEED`, `MONKEY_FRAMES` (default 20000), `MONKEY_REGIONS`. |
| `climb/` | `v2_sweep.tscn`: a bot leads every v2 route on the kit the game gives you and prints how each run went (balance and "does it go"). |
| `shots/` | `climb_v2_play.tscn` plays a v2 route on the real screen and saves a still of each kind of moment (or films it). `climb_v2_camera_film.tscn` films the climbing camera scene by scene (`FILM_*`). `raft_film.tscn` plays any part of a raft trip by keys (`RAFT_*`). About 100 shot scenes that take pictures of one feature (`SHOT_*` environment variables pick regions, hours, seasons, stages), the renderer tour and compare, and `side_by_side.py`. Pictures go in `docs/` or the project files. Set `Settings.tips = false` in shot tools. |

## Recipes

- **Add a feature with a test:** make `tests/<name>_test.gd` + `.tscn` (copy a nearby one), keep the header's `Run:` line, and let `run_all.sh` pick it up (it globs `tests/*_test.tscn`).
- **After adding a region or exit:** `list_regions.tscn`, then `stream_test`, `exit_access_test`, `trailheads_test`, `travel_network_test`.
- **After changing a traveller plan or a map:** `tools/travelers/measure_walks.tscn`.
- **Measure smoothness:** `tools/perf/*` need a window (`xvfb-run`); headless runs about 145 fps and is a fine stand-in for a fast monitor. Lavapipe (`mesa-vulkan-drivers`) gives Forward+ under xvfb; `--gpu-profile` prints per-pass GPU times.
- **Merging many PRs at once:** conflicts are usually `README.md`'s long tests paragraph (merge it sentence by sentence), `project.godot` autoload lines and `NewGame.reset` (keep all), `QuestLog.QUESTS`, `perks.gd` lists (keep all; check `perks_test` max), and data JSON such as `water_cells.json` (merge with a script, not line union). Duplicate dictionary keys break every test with a parse error. Land another thread's conflicted PR by branching from its head, merging main, and opening a new PR. Never push to another thread's branch.

## Known gotchas

- `climb_screen_test` and perf tools need a window. Run the full suite and Godot elsewhere one at a time: both together has OOM-killed the container.
- A shader typo does not fail a headless test (shaders compile only with a renderer): compile-check with a tiny `-s` script under `xvfb-run --rendering-driver opengl3` that draws a `ColorRect` with the shader.
- `transitions_test` walks every exit in the park, so it grows with every new area.
- `wayfinding_test` and `transitions_test` have each failed once on a single PR and passed on rerun; rerun before debugging.
- A test that shares `Engine.time_scale` assumptions can flake under load: prefer polling.

## Related

[README.md](README.md) (index), [REGIONS.md](REGIONS.md), [OPEN_WORLD.md](OPEN_WORLD.md), [QUESTS.md](QUESTS.md).
