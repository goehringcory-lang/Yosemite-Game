# Merced Lake and its High Sierra Camp

Region `merced_lake` (hub `tuolumne_meadows`), built by `tools/hubs/build_merced_lake.gd`
with art from `tools/hubs/merced_lake_art.gd`. Rebuild with:

    GODOT=~/godot/godot tools/hubs/rebuild_merced_lake.sh

then re-run `tools/discovery/list_places.tscn`, `tools/map/list_regions.tscn` and
`tools/travel/place_trailheads.tscn` if markers or places moved.

## What's there, west to east

- **North-shore ledge trail** in from the west edge between the bowl's north wall and the
  lake. A trail post (`MercedRiverTrail`, 240 min) walks down the Merced past Echo Valley
  and Bunnell Cascade to Little Yosemite Valley, whose east end has the post back
  (`MercedLakeTrail`, marker `merced_lake_trail`). The Echo Creek trail forks off up the
  west end toward Sunrise.
- **Cattle gate**, then the junction at the head of the lake: the **backpackers' camp** to
  the north under big pines (bear boxes, restroom, a `BackcountryCamp` tent site) and the
  **High Sierra Camp** to the south, between the trail and the river.
- **The camp**: the white dining tent, the wood-frame cookhouse (shake roof) and the crew
  tent in a row; two canvas bathhouses and the log icehouse (galvanized roof, east wall
  propped with timbers) behind; 14 white guest tents on concrete slabs, most in a half
  circle facing the campfire ring; a triangle bell, ice chest, woodpile, clothesline. Big
  Jeffrey pines and white firs shade it. A sedge meadow lies between the camp and the
  open water; the river pours into the lake over a short cascade at the inlet.
- **East of camp**: the barn (shingle siding, galvanized roof), the packers' hitch rail and
  the fenced stock pasture; three footbridges over braided Lewis Creek; the log **Merced
  Lake Ranger Station** with its pole fence at the junction, where the trail climbs north
  toward Vogelsang and goes on east up the river to Washburn Lake.

The south shore is scenery, out of reach (no bridge over the Merced at the camp, as in life).

## The volleyball court

In the camp yard between the cookhouse and the campfire ring (`VolleyballCourt`, placed
with its `volleyball_court` marker by `scenes/story/dressing/merced_lake.tscn`, so a
rebuild of the area keeps it). No record shows a court at any High Sierra Camp; it's
invented. Fable's advice for one that fits a remote, mule-supplied camp: decomposed
granite sand and duff with lines of laid rope (no imported beach sand, no painted lines),
two peeled lodgepole posts, a faded net patched with twine, a slightly soft ball in a milk
crate (nobody packs a pump), crew playing after the supper dishes until dusk and the cook
heckling from the cookhouse; no lights, bleachers or metal posts. The manager and the
housekeeper walk over at 6:45 PM (`CampCrews.CAMP_STOPS`).

## Links to the other camps

Sunrise (`sunrise_camp`) and Vogelsang (`vogelsang`) are built by other threads. Agreed
names, for whichever PR lands second to add both trail posts (`region_door.tscn`, which
travels on foot; a timed `RegionExit` would report a drive):

| Link | Our post | Target spawn | Their post | Our spawn | Minutes | Miles |
| --- | --- | --- | --- | --- | --- | --- |
| Vogelsang (Fletcher Creek) | north edge, at the ranger station junction | `vogelsang/merced_lake_trail` | `MercedLakeTrail` | `fletcher_creek_trail` | 210 | 7.6 |
| Sunrise (Echo Creek) | west end, Echo Creek fork | `sunrise_camp/merced_lake_trail` | `MercedLakeTrail` | `echo_creek_trail` | 270 | 10.0 |

The Sunrise link is built both ways: our `EchoCreekTrail` post and Sunrise's `MercedLakeTrail` (both closed with the Tioga Road), and the Tuolumne mule string now comes in this way. Vogelsang is linked the same way: our `FletcherCreekTrail` post and Vogelsang's `MercedLakeTrail`.
`vogelsang_trail` and `sunrise_trail` are kept as alias markers.

Camp data for the shared High Sierra Camps registry: `data/park/high_sierra_camps/merced_lake.json`
(markers `camp`, `dining_tent`, `kitchen`, `corral`; the mule string stays the night).
The shared bed (`scenes/objects/hsc_bed.tscn`) is placed at tent 1's door when that scene
exists; rebuild after it lands.

## Sources

- National Register of Historic Places nomination, Merced Lake High Sierra Camp Historic
  District (2004): https://www.npshistory.com/publications/yose/nr-merced-lake-high-sierra-camp-hd.pdf
  (7,150 ft; bounded by the river south and the lake west; 1916, rebuilt 1928 for 59; tents
  about 12 x 10 ft on concrete slabs; cookhouse 18 x 36 ft, shake roof, dining tent 35 x 18
  at one end and a frame employee tent at the other; two tent bathhouses 18 x 24; log
  icehouse 14 x 18, galvanized roof, shored wall; barn 20 x 38, shingle siding, galvanized roof).
- NRHP nomination, Merced Lake Ranger Station: https://www.npshistory.com/publications/yose/nr-merced-lake-rs.pdf
  (lodgepole logs, rubble foundation and chimney, shake roof, pole fence).
- High Sierra Camps, Wikipedia: https://en.wikipedia.org/wiki/High_Sierra_Camps
- Hiking Project, Merced Lake Trail: https://www.hikingproject.com/trail/7007553/merced-lake-trail
  (cattle gate, mule supply, ranger station upriver).
- Trip reports: https://tahoetowhitney.com/Yosemite/Yosemite-South/merced-lake-to-lyell-canyon-backpacking-vogelsang.html
  (trail split to the two camps, pasture east, three Lewis Creek footbridges, sign mileages),
  https://jenyu.net/trips/yos00.php (white canvas tents), https://gregable.com/2011/09/yosemite-high-sierras.html
  (no woodstoves in Merced Lake's tents, half circle round the fire ring).
