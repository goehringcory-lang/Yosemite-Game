# The open world: Valley atlas and streaming

Valley Days is one park you walk through, not a set of levels. This page is the overview of how the areas are laid out and streamed. The mechanics of seams, corridors and `WorldStream` are in [STREAMING.md](STREAMING.md) (read it for the rules and the corridor recipe); how individual areas are built is in [REGIONS.md](REGIONS.md).

## What it does

- **Seamless walking.** The area the player is in sits at the world origin. The area past a nearby map edge is laid out beside it, and walking over the edge carries on with no fade. Exits that take clock time (drives, long trails) or shops fade instead.
- **Valley atlas.** Yosemite Valley is one connected map, not a chain. `data/park/valley_atlas.json` places 19 Valley areas (Big Oak Flat, El Capitan Meadow, Bridalveil Fall, Tunnel View, Leidig, Four Mile, the Village, Ahwahnee Meadow, Housekeeping, Curry, Southside Woods, the Ahwahnee, the Lamon homestead, Upper Pines, Happy Isles, Tenaya Creek, Mirror Lake, Tenaya Canyon, Crow's Camp) in one shared frame, so every atlas area near the view is laid out at once and the seams between them line up exactly, loops included. North side maps have the river's north bank at the bottom; south side maps (Four Mile, Housekeeping, Curry, Upper Pines, Southside Woods, and at the west end Bridalveil Fall, drawn under El Capitan with Tunnel View beyond it) are drawn the other way up (the river's south bank at top, the south wall at bottom).
- **Open world flag.** `Park.open_world` is `true` today: every hub is reachable from the start, seasonal road and trail closures stay open, the Half Dome cables need no permit. Story locks (`RegionDoor.needs_quest`) and shop hours still apply. Tests that check the old gated progression set it to `false`.
- **On a bike.** Bikes cover ground faster than a run, so while you ride one `World` reads, sets up and lays out the next areas `BIKE_AHEAD` (720 px, some two seconds' ride) sooner. `tools/perf/bike_ride.tscn` rides across the Valley flat out and reports any bare ground that came into view. See [BIKES.md](BIKES.md).
- **Corridors.** Long trails and roads are built as corridor areas joined by ordinary seams, with `Region.walk_minutes` paying the clock as you walk.
- **Fast travel.** Earned by walking to trailheads (`Trailheads`, `TravelNet`): the quickest open way is priced in real minutes. See [WAYFINDING.md](WAYFINDING.md).

## Key files

| File | Role |
|------|------|
| `scripts/world/world.gd` | Streaming itself: `_update_seam`, `_lay_seam`, `_cross_seam`, `_drop_seam`, `_update_extras` (atlas neighbours), background loading (`_preload_neighbors`) and staged first-time set-up. |
| `scripts/world/seam.gd` (`Seam`) | One seam: lining up, overlap (`OVERLAP` 64 px), nudges, rims, ground blend, `beside` (atlas areas side by side with no exit join along the whole edge). |
| `scripts/world/valley_atlas.gd` (`ValleyAtlas`) | Reads `valley_atlas.json`: `has`, `pos`, `delta`, `rect_in`, `ids`. |
| `data/park/valley_atlas.json` | `{"regions": {id: {"at": [x, y], "bounds": [x, y, w, h]}}}`. Bounds are the map's own pixel bounds, known without loading it. |
| `scripts/world/world_stream.gd` (`WorldStream`, `World.stream`) | Public API: `loaded_regions`, `to_current`, `region_at`, `player_lonlat`, `corridor_minutes_paid`, `check_links`. |
| `scripts/world/seam_backdrop.gd` | The woods drawn past the maps' edges; `joints_of` lays woods columns over joins between side-by-side maps' cliff paintings. |
| `data/park/seam_nudges/<region>.json` (and the older shared `seam_nudges.json`) | Slide the next map along the edge so painted roads meet. |
| `tools/valley/valley_layout.tscn` | Lays the Valley out by its seams, as a starting point for atlas positions. |
| `tools/valley/valley_links.tscn` | Walks the Valley as one map with each side's seams laid as World lays them: `EDGE WALL` (open ground both sides of a shared edge, no way over), `EDGE ONEWAY` (one side's seam opens a stretch the other's doesn't), `POCKET` (open ground no landing reaches; `LINKS_DUMP=dir` draws them). `tests/valley_links_test` runs the edge part. |
| `tools/valley/widen_map.py` | Widens a map on its east edge by whole tiles (ground painting and normal map mirrored on, Ground tiles, Blocker ring moved out), so it meets the atlas area beside it. |
| `tools/shots/valley_links_shot.tscn` | `LINK_AT=region,x,y LINK_WALK=move_right` shoots a spot, walks, and prints where the walk ended. |
| `tools/seams/measure_seams.tscn`, `seam_audit.tscn`, `link_audit.tscn` | Measure and audit seams. |

## How to extend it safely

**Add or move an atlas area**
1. Give the region its entry in `valley_atlas.json` (`at` and `bounds`). Keep atlas grounds from overlapping, past a seam's own overlap: `tests/valley_atlas_test` checks. Maps side by side must also overlap by that much, not stop short: a gap between them (the Ahwahnee once ended 64 px short of Tenaya Creek) leaves the edge shut, an invisible wall: `tests/valley_links_test` checks.
2. Seam offsets between atlas neighbours must equal the atlas deltas (also tested). If you move an area, re-measure its seam nudges (`tools/seams/measure_seams.tscn`), but keep the atlas-pair nudges that `valley_atlas_test` requires.
3. Run `tests/stream_test`, `seams_test`, `valley_atlas_test`, `valley_links_test`, `transitions_test`, `crossing_test`, `seam_hitch_test`.

**Join two ordinary areas:** follow the rules in [STREAMING.md](STREAMING.md): a `RegionExit` with `minutes` 0 on the map edge (within 48 px), spawn on the facing edge of the next map (within 160 px). Edge exits need 24 px wide shapes (the blocker ring is in the way otherwise).

**Make a long way:** build a corridor (`tools/hubs/build_corridor.gd`, `rebuild_corridors.sh`) rather than a timed exit, so the walk is the game. Keep timed fades for drives.

## Known gotchas

- Atlas "extras" (areas laid out beside the seam's own area) must not collide: `World._set_solid(r, false)` turns their blocker off, since their edge ring would stand a wall over the 64 px overlap.
- Two atlas areas on one edge: `Seam._shared_span` cuts at the further one's start, not the midpoint.
- Never keep world coordinates across frames: the origin moves on each crossing. Use region-local coordinates or lon/lat, and `World.seam_crossed`.
- Never free regions or evict them: a region freed and rebuilt did not look the same (road markings, light, forage), and the renderer compare caught it. Any future eviction must first make rebuilds identical.
- Multi-neighbour seams were measured and dropped (no benefit; shaders have one seam uniform set per ground). One neighbour at a time.
- Don't edit `valley_atlas.json` while a test suite runs: tests read it, and a missing scene breaks them.
- Rebuilding Valley areas rewrites shared files. `finish_valley_floor.sh` morph steps can bend unrelated areas (Ahwahnee Meadow, Crow's Camp, Mirror Lake) and `measure_seams` rewrites all of `seam_nudges`: revert what you did not mean to change. Commit before running a rebuild (a checkout-all step reverts uncommitted work). Run the full test suite and Godot one at a time: both together has OOM-killed the container.
- Frame hitches on crossing seams are tested (`seam_hitch_test`, `staged_setup_test`, `tools/perf/seam_walk.tscn`). An area is set up for its first visit a piece a frame in World's staging viewport (`World._set_up_step`); anything new that looks about the whole tree for people, signs or views should skip `Region.staged(node)`.

## Tests that guard it

`stream_test` (every walking edge exit meets the next map edge to edge), `seams_test`, `valley_atlas_test`, `valley_floor_test` (river crossings), `transitions_test` (uses every way between two places; slowest test, double timeout), `transition_test` (shared fade timing), `crossing_test`, `continuity_test`, `seam_hitch_test`, `arrival_test`, `open_world_test`, `open_world_tour_test`, `open_world_expansion_test`, `geography_test`, `trail_network_test` (backcountry trails against real NPS maps; see [TRAIL_NETWORK.md](TRAIL_NETWORK.md)).

## Related

[STREAMING.md](STREAMING.md), [REGIONS.md](REGIONS.md), [WAYFINDING.md](WAYFINDING.md), [TRAIL_NETWORK.md](TRAIL_NETWORK.md).
