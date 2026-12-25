# Bikes and the Bike Share

You can ride a bike on the Valley floor's paved paths and roads: a free one from Yosemite Conservancy's Bike Share, which Tina runs from a blue canopy at Curry Village, and later one of your own that lives in a rack by your cabin. How it plays is in the root [README](../README.md) ("Bikes: the Conservancy's free Bike Share"). This page is how it's built.

## What it does

- **The Bike Share is free** (Cory, 2026-12-24). No price, no deposit, no late fee, nothing to unlock with acorns. Tina signs you up in the first words of *Borrowed Wheels* (`start_unlocks = ["bike_share"]`), and from then on any hub lends you a bike.
- **Three hubs, nine plain racks, and yours** (`data/park/bike_racks.json`). A *hub* has the Bike Share's own bikes in it each morning (the slots in `full`) and takes them back. A *plain rack* is for leaving a bike at while you walk; visitors' bikes come and go in it by day. *Home* is the rack by your cabin.
- **Bikes keep to the pavement.** Roads, parking lots, plazas, bridges and the paved bike paths, never dirt trails, meadows or camps. What *looks* paved is what you can ride: the game asks the painted ground (`Pavement`), not the tile grid. Your own yard is the one place you can ride where you like.
- **Mirror Lake Road** is closed to the Bike Share's bikes past the rack at its foot, as the hill is to rented ones in the real park; your own bike may go on up (`"own_only"` in `bike_paths.json`).
- **You can leave a bike anywhere** and it stands there until you want it again. Overnight the crew fills the hubs and brings in what you left out. Your own bike goes home overnight, unless it's in a rack near where you slept.
- **Snow puts them away.** With snow on the Valley floor in the morning (`Bikes.SNOW`, asked of `Seasons.snow_now` at the start of the day) the racks are empty, Tina's canopy is folded, and your own bike stays in its rack until it melts. Year 1 has no snow until winter.
- **Tina's two errands:** *Borrowed Wheels* (ride a bike to the Yosemite Village hub; a blue Bike Share cap) and *Strays* (bring in three bikes left at Happy Isles, by Swinging Bridge and at the foot of Mirror Lake Road; your own bike, comes round each year).

## Key files

| File | Role |
|------|------|
| `scripts/bike/bikes.gd` (autoload `Bikes`) | Everything that isn't the riding itself: which bikes are where (`parked`, `fleet`), what Use does at a rack (`rack_offer`), taking, returning, getting on and off, the bell, the errands (`errand_place`), nights, snow, saving. `Bikes.dress(region)` sets racks, stands and left bikes out in an area, called by `StoryContent`. |
| `scripts/bike/bike_ride.gd` (`BikeRide`) | You riding: speed, steering, coasting, brakes, the picture. A `PlayerRide` (`scripts/player/player_ride.gd`), so the player hands over to it for as long as it lasts (`Player.start_ride`, `end_ride`). |
| `scripts/bike/bike_ground.gd` (`BikeGround`) | Where a bike may go, how far there's room, and which way the path bends. |
| `scripts/bike/pavement.gd`, `data/park/pavement.json` | The painted pavement, a bit for each 4 x 4 px square. |
| `scripts/bike/bike_paths.gd`, `data/park/bike_paths.json` | The paved bike paths as lines: which one is where, and the lane to keep to. |
| `scripts/bike/bike_painter.gd`, `bike_rider.gd`, `bike_frames.gd` | Paint you on a bike from your own look (shirt, hair, pack, a helmet), eight headings, at one art pixel to one game pixel. Painted the first time each picture is wanted, and ahead of time while you ride. |
| `assets/sprites/bikes/rider/`, `tools/blender/bikes/` | You on the saddle, modeled and posed in Blender like the walking figure: a layer for each top, and for trousers, a skirt and a long coat. |
| `scripts/bike/bike_rack.gd`, `parked_bike.gd`, `bike_stand.gd` | A rack, a bike standing by itself, and Tina's canopy or a hub's board. |
| `scripts/bike/bike_voice.gd`, `tools/audio/build_bike_sounds.gd` | Tires, bridge planks, chain, coasting click, wind, brakes, bell. |
| `data/characters/staff/tina.tres`, `data/quests/tina_*.tres` | Tina and her errands. Her day is in `data/park/routines.json`, her place in `scenes/story/content/curry_village.tscn`. |
| `scripts/story/guardian_camp.gd` (`PIECES`, `bike_rack`), `camp_piece.gd` | Your own bike's rack and its paint cans (`Bikes.PAINTS`). |
| `tools/shots/bikes_shot.tscn` | Pictures of Tina, riding, the racks, the paint, snow and the maps (`SHOT_ONLY` picks some), and with `SHOT_FILM=1` the scenes `docs/bikes_clip.mp4` is cut from. |

## How the riding works

- **Speeds** (pixels a second): you walk at 160, run at 280, pedal at 330 (`CRUISE`) and stand on the pedals at 400 (`PUSH`). From full speed a bike rolls some 900 pixels.
- **Steering.** You push a direction and the bike looks for the way on nearest to it: `BikeGround.way_ahead` follows bends, `BikePaths.lane` keeps to the right-hand side of a bike path, and trying the move ahead of time (`BikeGround.clear`, `test_move`) finds posts, planters and people to steer round. Pushing where there's no way to go slows the bike like letting go does, so pressing early for a turn works.
- **Loading ahead.** A bike covers ground faster than the streaming was made for, so `World` fetches neighbors from farther off while you ride (`BIKE_AHEAD`). `tools/perf/bike_ride.tscn` rides across the Valley and reports any frame with bare ground in view, long frames, and anywhere the bike got stuck.
- **Crossing into a room, falling asleep, or being taken anywhere** ends the ride (`World` calls `Player.end_ride`); the bike stays where it was.

## Real park, and what's made up

Checked in December 2026 against [Yosemite Conservancy's Bike Share page](https://yosemite.org/yosemite-bike-share), its [2026 project page](https://yosemite.org/projects/yosemite-bike-share-2026/), the NPS pages on [Bike Share](https://www.nps.gov/places/bikeshare.htm) and [biking in Yosemite](https://www.nps.gov/yose/planyourvisit/biking.htm), and the [rental stands' page](https://www.travelyosemite.com/things-to-do/biking):

- **Real:** the program is free, paid for by the Conservancy's donors and run with the National Park Service; blue cruisers with a front basket; two hours a ride (the game mentions it and never charges or scolds); hubs at Yosemite Village's day-use parking and at Camp 4; out from about June to October; a new fleet in 2025. Bikes stay on paved paths and roads, 15 mph on the paths, and helmets are the law under 18. Rented bikes aren't allowed on the Mirror Lake hill.
- **Made up:** Tina, her canopy, and the hub at **Curry Village** (the real program has none there; it's where a new player spends the first days). Any hub takes any bike back, where the park asks riders to return one to the hub it came from. The Bike Share keeps to the rental stands' rule about the Mirror Lake hill. The season follows the game's snow and not a date.
- **The Conservancy's logo isn't in the game.** Its brand guide says not to redraw or change it, so signs give the name in words on its blue (`#00539B`).

## How to extend it safely

**Add a rack:** an entry in `bike_racks.json`. `at` is the foot of the hoops, in the area's pixels, on the up-screen side of pavement you can reach it from. Run `bikes_test` (it rides to every rack) and `road_clear_test`. A new hub also needs a badge on the park map: `tools/map/place_map_markers.tscn`, and keep only your own entries from what it writes.

**Add or move a bike path:**
1. Put the area's scene back as it is in git, or the old tiles stay (`git checkout scenes/regions/<area>.tscn`; do it before any other change to that scene).
2. Edit the path's `knots` in `bike_paths.json`: a few points by hand, and empty the area's `tiles`. `clear` takes up the dirt trail it replaces, `bridge` decks over water. Both are boxes of tiles (`x0, y0, x1, y1`, the last column and row not included), and `clear` takes *every* dirt trail in the box, so draw it round the old path alone. Where a deck gets wider over the Merced, the rafts go under it: give `data/raft/river.json` its new `deck` and the ends of its pier, put its two sides in `DECKS` (`tools/raft/river_chart.py`), then bake the pier (`tools/blender/raft/bake.py swinging_pier`) and run `tools/raft/river_chart.py`.
3. `tools/bikes/repaint.sh /tmp/work <area>` lays the tiles, repaints only what changed over the ground picture, makes its normals and imports.
4. `godot --headless --path . res://tools/art32/ground32/dump.tscn -- /tmp/dump <area>`, then `python3 tools/bikes/pavement.py /tmp/dump <area>`.
5. `bikes_test`, `road_clear_test`, `road_seams_test`, `trail_paths_test`, `prop_feet_test`.
6. Rebake the area's picture for the map's Here tab: `tools/map/bake_local_maps.tscn` with `LOCAL_ONLY=<area>`, under Forward+ like the rest (`tools/map/bake_local_maps.gd` says how). Looking at it next to the old one is also the quickest way to see a trail that went missing.

**After changing any road, lot or plaza in a Valley area,** do step 4: `bikes_test` compares `pavement.json` with the tiles and says when it's out of date.

**A new kind of top** (`top_style`), or a change to the grips, the pedals or how you sit: bake the rider's layers again, about 40 seconds each. `tools/blender/bikes/rider.py` says how, and `bikes_test` checks that every top has its layer.

**Another thing to ride** (the rafts do this): extend `PlayerRide` and hand it to `Player.start_ride`. While you ride, the player doesn't walk, step or take a turn of its own.

## Known gotchas

- Bikes know places in *area* pixels (`parked[kind].at`) and the ride in *global* ones. Convert with the region, not the world: areas move when one streams in to the north or west.
- The kinds are strings: `"share"`, `"own"`, `"stray:<spot id>"`. They're saved, so don't rename them, nor the rack ids.
- A plain rack's visitors' bikes come out at 8 AM and go by 8 PM, and only while the rack is off the screen.
- `pavement.json` and `bike_paths.json` are each a few very long lines. Read them with a script, not `grep`.
- `place_trailheads.tscn`, `place_map_markers.tscn` and `measure_seams.tscn` rewrite everybody's entries. Take only the ones you meant.
- Anything laid over the whole screen has to be placed after the camera is (`process_priority` over `LandmarkFraming`'s 10, as `CloudShadows` does). A frame behind, it leaves a bare strip along the edge a fast bike rides toward.
- The rack stands on `Camp.clear_under` ground at the homestead; the other racks' places were cleared by hand in the area scenes.

## Tests that guard it

`bikes_test` (racks, pavement, ways, signing up, riding, leaving and returning, errands, your own bike, nights, snow, saving), `map_markers_test` (the hubs on the map), `guardian_camp_test` and `homestead_test` (the rack at home), `cast_test`, `routines_test`, `friends_test` and `heart_stage_test` (Tina), `audio_test`, `lessons_test` (the first-ride tips), `road_clear_test`, `road_seams_test`.

## Related

[NPC_SCHEDULES.md](NPC_SCHEDULES.md), [HOMESTEAD.md](HOMESTEAD.md), [QUESTS.md](QUESTS.md), [OPEN_WORLD.md](OPEN_WORLD.md), [LESSONS.md](LESSONS.md), [ART32.md](ART32.md) (the ground painter).
