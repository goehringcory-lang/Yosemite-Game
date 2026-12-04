# Regions, exits and seams

A **region** is one map the player can be in: a mapgen hub, a hand-built area, a corridor stretch of trail, or a building interior. This page is how regions are made, joined and checked. For how neighbouring regions stream into each other, see [OPEN_WORLD.md](OPEN_WORLD.md) and [STREAMING.md](STREAMING.md). For backcountry trails against real maps, see [TRAIL_NETWORK.md](TRAIL_NETWORK.md).

## What a region is

- A scene `scenes/regions/<id>.tscn` whose root script is `Region` (`scripts/world/region.gd`). About 110 of them (areas and interiors).
- Exports: `region_id` (must match the file name), `hub_id`, `display_name`, `geo_anchor` (real longitude/latitude, for the park map), `indoors` (no day/night tint), `walk_minutes` (corridors).
- Children: `Map` (generated terrain), `Entities` (people, stations, props; y-sorted with the player), `Markers` (named `Marker2D` spawn spots; `arrival` is the default), exits.
- Hubs are the park's main areas (`data/park/hubs/*.tres`, `HubData`): Yosemite Valley, Glacier Point, Tuolumne Meadows, Wawona, El Portal. Their generated map lives in `scenes/regions/generated/<id>_map.tscn`, written by `tools/mapgen` from real elevation and OpenStreetMap data. **Do not edit inside `generated/` or `Map`**: a regenerate overwrites it.
- Story content is kept apart so a rebuild never touches the story: overlays in `scenes/story/content/<id>.tscn`, doors in `scenes/story/doors/`, dressing in `scenes/story/dressing/` (`StoryContent` attaches them on first visit).

## Ways between regions

| Kind | Node | Behaviour |
|------|------|-----------|
| Seam | `RegionExit` with `minutes` 0 on a map edge | Walks straight on into the next map, no fade. |
| Timed exit | `RegionExit` with `minutes` > 0 | Fades while the clock moves on (drives, long trails). `closure` names a seasonal closure in `Park.SEASONAL`. `open_hour`/`close_hour` for shop hours. |
| Door or gate | `RegionDoor` (`scripts/objects/region_door.gd`) or `BuildingDoor` | Interact to go; optional `minutes`, `needs_quest`, `needs_hub`, `closure`. |
| Drive | `RegionExit.drive_to` (hub), `stop_region`/`stop_spawn` for a stop partway | Along `Park.routes` and `data/park/roads.json`. |
| Travel | `RegionExit.travel_to` / kiosks / `TravelPoint`, `TrailheadSign` | Earned fast travel (`Trailheads`). |
| Shuttle | `ShuttleStop` | The Valley shuttle. |

`TravelNet` (`scripts/story/travel_net.gd`) reads all of these straight from the scene and overlay text, so the graph follows whatever exits exist with nothing to rebuild. Tests check every area can be reached and left.

## Data files

- `data/park/regions.json`: every region's position and exits, **written by** `godot --headless --path . res://tools/map/list_regions.tscn`. Run it after adding an area or an exit.
- `data/park/routes.json`, `roads.json`, `walks.json` (traveller walks; see [NPC_SCHEDULES.md](NPC_SCHEDULES.md)), `trailheads.json`, `places.json`, `landmarks.json`, `vistas.json`, `finds.json`, `rock_notes.json`, `challenges.json`, `flora_zones.json`, `water_cells.json`, `seam_nudges/<region>.json`, `valley_atlas.json`.
- `Park` autoload (`scripts/autoload/park.gd`): hubs, roads, seasonal closures, `open_world`, `legs_from`, `best_leg`.

## How to add a region

1. Pick a builder. Hand-built areas have one in `tools/hubs/build_<name>.gd` (for example `build_tenaya_lake.gd`, `build_glen_aulin.gd`, `build_outer_hub.gd` as a base class, `build_corridor.gd` for trail stretches with a JSON spec in `tools/hubs/corridors/<id>.json`, whose format is at the top of the builder; none are checked in yet). Each builder is run by a wrapper such as `tools/hubs/rebuild_<name>.sh`, which runs the 16 px builder, upgrades pictures to the 32 px palette art (`tools/art32/upgrade.py --fresh`), moves the scenes onto the 32 px grid (`tools/art32/migrate_built.py`), paints native 32 px ground (`tools/art32/ground32/`), dresses the wilds (`tools/hubs/dress_wilds.tscn`), refreshes normal maps (`tools/normals/normals.py`) and water cells, and re-imports. The Python steps need Pillow and numpy.
2. For the Valley floor, follow with `tools/hubs/finish_valley_floor.sh AREA...` (rivers meeting at seams, native ground, fishing holes).
3. Add the region's exits, with spawn markers on the facing edges, and check them with `tests/stream_test`.
4. Put people, climbs, stations in the story overlay, not the generated scene. Keep markers before NPCs.
5. Trees and plants: `tools/flora/retree.py` and `plant.py` place species by life zone from `data/park/flora_zones.json`; `tools/flora/clear_spots.py` keeps things you use from being hidden behind plants (`hidden_spots_test`); `tools/roads/road_clear.tscn` + `road_clear.py` move signs, lamps, benches and the like off the painted asphalt and out of volleyball courts, and take up plants standing on a road (`road_clear_test`).
6. Run `tools/map/list_regions.tscn`, then the checks below.
7. If the area has a landmark, vista, find, rock note or challenge, add it to the matching JSON in `data/park/`; IDs in these files are saved, never rename one.
8. Register backcountry areas in the per-region checklist described in [TRAIL_NETWORK.md](TRAIL_NETWORK.md) and in `HighSierraCamps` if it is a camp.

## Known gotchas

- Rebuilding a Valley scene rewrites shared tree and wall PNGs and unique ids that were later repainted: restore them with `git checkout` and re-paint ground with `tools/art32/ground32`. Some builders need data the cloud proxy blocks (walls32 needs USGS elevation).
- A new `class_name` needs `godot --headless --path . --import` before any `-s` script or test sees it.
- Props, trees and rocks shared across builder-made areas have been drawn off their spots before (`tools/flora/clear_spots.py`, `tools/art32/migrate_built.py` fixes): check a rebuilt area with `tools/shots/area_shot.tscn` and the sweep tools `tools/sweep/region_sweep.tscn`.
- Glacier Point's rim country was hand-edited and its ground repainted after the builder ran. Do not rerun `rebuild_glacier_point.sh` without checking `git log` for those edits first.
- Exits: edge exit shapes need to be 24 px wide to clear the blocker ring.
- Indoor regions have `indoors = true`; never put seams or fingerposts in them.

## Tests that guard it

`travel_test` (every hub loads with walkable spawn), `exit_access_test` (every region's arrival spot reaches every exit), `reach_everything_test` and `press_everything_test` (everything you can press can be walked to and pressed), `hidden_spots_test`, `road_clear_test` (nothing standing on a road or in a court), `geography_test`, `interiors_test`, `ground_art_test`, `flora_zones_test`, `living_test`, `trailheads_test`, `seams_test`, `stream_test`, `north_rim_test`, `white_wolf_test`, `lyell_canyon_test`, `clouds_rest_test` and the other per-area tests (each guards one build), plus `trail_network_test`.

## Related

[OPEN_WORLD.md](OPEN_WORLD.md), [STREAMING.md](STREAMING.md), [TRAIL_NETWORK.md](TRAIL_NETWORK.md), [WAYFINDING.md](WAYFINDING.md), [ART32.md](ART32.md) (the 32 px art pipeline), [TOOLS_AND_TESTS.md](TOOLS_AND_TESTS.md).
