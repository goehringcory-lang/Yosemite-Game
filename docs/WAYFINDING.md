# Wayfinding: map, signposts, tracking and fast travel

How the player finds their way, and how the world rewards exploring. The pieces: the park map and its fog, the gold pin that leads you to what you follow, signs at the screen's edge, discovered places and landmarks, vistas, and earned fast travel.

## What it does

- **Park map** (`M`, then `Tab`). `ParkMap` shows all of Yosemite (a relief map) and an Area tab for the current hub, with an illustrated Valley map. It starts as a parchment brochure and fills in as you explore (`MapFog`): walking clears about 450 m around you, a new area clears around its middle, a drive or long trail clears a ribbon, and a high lookout clears 6.5 km. A cursor looks around; `E` tracks what's under it; `Space` puts down one of five stamps (24 at most). Hidden finds never appear on it.
- **Tracker** (`scripts/ui/tracker.gd`): a gold pin sign that leads to whatever you track (`MapFog.tracked`: a stamp, area, hub, trailhead, or the story's next step). In the same area it points straight at the spot with the distance and bobs over it once on screen; in another area it points at the way out (`Tracker.best_exit`, "via Ledge Trail"). Reaching a tracked area stops tracking it. The **Signposts** setting turns it off.
- **Quest following** (`QuestTarget`, `scripts/story/quest_target.gd`): finds where the story's next step is (a climb points at the route, a talk at the person, anything else at the giver) by reading the story overlays; the map draws gold (main) and green (press book) flags, and the guided first day follows it.
- **Edge signs** (`Wayfinding`, `scripts/ui/wayfinding.gd`, a HUD child): small signs at the screen edge outdoors that point at great landmarks that are a long walk off (Half Dome, El Capitan, Yosemite Falls, Glacier Point, and in the high country Clouds Rest, Tenaya Peak, Cathedral Peak, Lembert Dome) and a "?" toward a part of the Valley you haven't walked into, or a named place nearby you haven't found. `Settings.wayfinding` turns them off; they hide under menus and talk.
- **Discoveries and landmarks.** `Discoveries` marks every named place undiscovered until you walk in ("Discovered: Sentinel Beach, 12 of 140", and the Valley map turns its "?" into a name). `Landmarks` is the log of big features: *sighted* from a vista, *visited* at their foot or top. `ArrivalTitle` shows the area's name on first arrival (Settings: Region titles).
- **Vistas** (`Vistas`, `VistaSpot`, `VistaView`): lookouts, like towers in an open-world game. Stop and take in the view; a panorama names what you can really see, one landmark at a time, and the map clears a wide circle. Vistas also hint at gear caches, registers and sketch spots (`Challenges`).
- **Fast travel** (`Trailheads`, `TravelNet`): trailheads, campgrounds and parking areas (`data/park/trailheads.json`) are *found by walking up to them*. From any found one (its sign `TrailheadSign`, or a parking map kiosk) you can plan a trip to any other; the route is the quickest open way over roads, trails and shuttle, the clock moves on by real minutes, and the screen fades. Walking is still the game: trips only skip ground you've covered.
- **Landmark framing.** The camera looks up at cliffs and landmarks (`scripts/world/landmark_framing.gd`, `landmark_view.gd`).
- **Signs.** `InfoSign` (interpretive signs with conditional extra paragraphs), `TrailheadSign`, `TravelPoint`, `ShuttleStop`.

## Key files

| File | Role |
|------|------|
| `scripts/ui/park_map.gd` (`ParkMap`) | The map screen (Park tab, Area tab, travel mode, cursor, stamps, flags). |
| `scripts/story/map_fog.gd` (autoload `MapFog`) | Fog, discovered areas, stamps, `tracked`, `track()`, `reveal()`, `reveal_path()`, `refresh_tracked()`. Saved as one byte per pixel. |
| `scripts/ui/tracker.gd` (`Tracker`) | The pin sign, `best_exit`. |
| `scripts/story/quest_target.gd` (`QuestTarget`) | `current()` gives the next story step's place. |
| `scripts/ui/wayfinding.gd` (`Wayfinding`) | Edge signs. |
| `scripts/story/discoveries.gd`, `landmarks.gd`, `vistas.gd` | Exploration logs; `data/park/places.json`, `landmarks.json`, `vistas.json`. |
| `scripts/story/trailheads.gd` (autoload `Trailheads`) | Found points, `trip_to`, `travel_to`, `plan_trip`; `data/park/trailheads.json`; `tools/travel/place_trailheads.tscn` places signs. |
| `scripts/story/travel_net.gd` (`TravelNet`) | The graph of every way between areas, read from scene text: seams, doors, timed trails and roads, drives along `Park.routes`, the Valley shuttle. |
| `scripts/autoload/park.gd` (`Park`) | Hubs, roads, closures, `open_world`, `legs_from`. |
| `data/park/regions.json` | Positions and exits for the world map; regenerate with `tools/map/list_regions.tscn`. |
| `scripts/story/first_day.gd` (`FirstDay`) | The guided first day, which follows the story's next step on the map. See [LESSONS.md](LESSONS.md). |
| `tools/shots/map_world_shot.tscn`, `valley_map` shots | Pictures of the map, stamp picker, pin sign and title cards. |

## How to extend it safely

- **New place, landmark or vista:** add it to the matching JSON in `data/park/` (ids are saved; never rename). A landmark needs a real longitude/latitude and the areas it towers over (no edge sign there). Vistas need a spot in an area and the landmarks you can see from it (`Vistas.survey`).
- **New edge sign target:** add to `Wayfinding`'s landmark table; `high` ones are signed only outside the Valley.
- **New exit or door:** `TravelNet` picks it up automatically from the scene; run `tools/map/list_regions.tscn`, then `trailheads_test` and `geography_test`. Closed ways are applied when a route is asked for, not when the graph is read.
- **New trailhead:** add it to `trailheads.json` with a node in its region (`node`) or a `spawn` to place a sign beside, then check `trailheads_test`.
- **Tracking something new:** build the target dictionary the way `MapFog.track` expects and let `Tracker` do the rest; do not make a second pin.

## Known gotchas

- `Tracker.best_exit` is greedy (the exit whose far side is nearest the goal); an audit showed it never arrives for some area pairs and is 1.5x slower for others. Anything that needs a real route should use `TravelNet.route`/`ways_from`, not `best_exit`.
- `TravelNet` prices a walk across an area and through a seam with rough fixed minutes (see its header), so trip prices are approximate.
- `wayfinding_test` has failed once in CI unrelated to the diff, possibly when a HUD toast or message is up at the check. It passed on a rerun; if it fails only on a PR that does not touch signs, rerun before debugging.
- `transitions_test` and `wayfinding_test` have each failed once on a single PR and passed on rerun; rerun the job before assuming a real regression.
- Fog is saved packed (one byte per pixel of the park map, about 330 m); a save from before the fog is cleared around discovered areas.

## Tests that guard it

`wayfinding_test` (edge signs), `map_fog_test`, `arrival_title_test`, `valley_map_test` (illustrated map: M opens it, labels fit), `trailheads_test` (travel graph and fast travel), `travel_test`, `geography_test`, `landmarks_test`, `vistas_test`, `exit_access_test`, `first_day_test`.

## Related

[OPEN_WORLD.md](OPEN_WORLD.md), [REGIONS.md](REGIONS.md), [QUESTS.md](QUESTS.md), [JOURNAL.md](JOURNAL.md), [TRAIL_NETWORK.md](TRAIL_NETWORK.md).
