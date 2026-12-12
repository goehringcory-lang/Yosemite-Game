# The backcountry trail network

How the game's backcountry areas join, checked against the park's real trails
(NPS wilderness trailhead map and trail pages, the High Sierra Camp loop).
`tests/trail_network_test.gd` holds the same list and fails if a link goes
missing, a stray one appears, a trail is priced as a drive, or a trail with a
known length takes an unbelievable time. Change both together.

"seam" = walk straight across, no trip. Minutes are game-clock minutes for a
trail door, each way (up / down where they differ).

The loops, in short:

- **High Sierra Camp loop:** Tuolumne Meadows → Glen Aulin → May Lake → (May Lake Road, over the Tioga Road at Tenaya Lake's Sunrise trailhead, up past the Clouds Rest turnoff and the Sunrise Lakes) → Sunrise → Merced Lake → Vogelsang → Tuolumne Meadows, about 49 miles, walkable either way, every stretch walked on except the Sunrise Trail switchbacks between Tenaya Lake and Clouds Rest (a 70-minute trail post). `tests/guided_hikes_test.gd` walks every area's stretch on its trail ground, and Ranger Dick Ewart's guided group (`GuidedHikes`) hikes it in six days.
- **John Muir Trail:** Happy Isles → Little Yosemite Valley → Sunrise → Cathedral Lakes → Tuolumne Meadows → Lyell Canyon → Donohue Pass.
- **Tuolumne River:** Glen Aulin → Grand Canyon of the Tuolumne → Pate Valley → White Wolf.
- **Tioga Road and its trails:** White Wolf ↔ Ten Lakes ↔ Yosemite Creek → Yosemite Point (top of the falls); Ten Lakes → McGee Lake (round under Tuolumne Peak to the May Lake and Glen Aulin trail); Tenaya Lake → McGee Lake by Murphy Creek; Tenaya Lake → Snow Creek → Mirror Lake; Tenaya Lake → Clouds Rest → Little Yosemite Valley.
- **North Rim:** Camp 4 → Yosemite Falls Trail → Yosemite Point, with Eagle Peak west and North Dome east, and North Dome → Snow Creek. North Dome and Eagle Peak also reach the Tioga Road: the Porcupine Creek Trail north from North Dome, and the El Capitan Trail west from Eagle Peak to Tamarack Flat, which come out on the road at Yosemite Creek and Crane Flat.

## Links

| From | To | How | Real trail |
|---|---|---|---|
| Tuolumne Meadows | Glen Aulin HSC | seam | Glen Aulin Trail (PCT) from Soda Springs, 5.5 mi |
| Tuolumne Meadows | Cathedral Lakes | seam | John Muir Trail, 3.5 mi |
| Tuolumne Meadows | Vogelsang HSC | seam | Rafferty Creek Trail, 7 mi |
| Tuolumne Meadows | Lyell Canyon | seam | John Muir Trail up the Lyell Fork |
| Lyell Canyon | Donohue Pass | seam | JMT up the headwall |
| Glen Aulin HSC | McGee Lake | seam | McGee Lake Trail up out of the canyon (the section walks 8.6 mi to May Lake in 270 game minutes) |
| McGee Lake | May Lake HSC | seam | past Raisin Lake and over the rise to the lake |
| Glen Aulin HSC | Grand Canyon of the Tuolumne | seam | down to Waterwheel Falls |
| Grand Canyon of the Tuolumne | Pate Valley | 300 / 360 min | down the canyon, 10.5 mi |
| Pate Valley | White Wolf | 360 / 270 min | up past Harden Lake, ~9.5-10 mi |
| White Wolf | Ten Lakes | 190 min | by Lukens Lake to the Ten Lakes Trail |
| Yosemite Creek (Tioga Rd) | Ten Lakes | 130 min | Ten Lakes Trail, 6.4 mi |
| Yosemite Creek (Tioga Rd) | Yosemite Point | 200 min | Yosemite Creek Trail to the top of the falls |
| Ten Lakes | McGee Lake | 200 min | east round under Tuolumne Peak to its junction with the May Lake and Glen Aulin trail, ~9 mi |
| Tenaya Lake | McGee Lake | 70 min | Murphy Creek Trail from the north shore past the Polly Dome Lakes to its junction, ~3 mi (6.8 mi on to Glen Aulin) |
| White Wolf, Yosemite Creek, Tenaya Lake | each other | Tioga Road drive (each road exit says which way and the next stop: "Tioga Road, east to Yosemite Creek") | Tioga Road |
| Tenaya Lake | Tuolumne Meadows | seam | Tioga Road |
| Tenaya Lake | May Lake HSC | seam | May Lake Road (old Tioga Road) + 1.2 mi trail |
| Tenaya Lake | Clouds Rest | 70 / 60 min | Sunrise trailhead to the Sunrise Lakes / Clouds Rest junction, 2.5 mi |
| Tenaya Lake | Snow Creek | 150 min | Snow Creek Trail, leaving the road by the May Lake Road |
| Clouds Rest | Sunrise Lakes | seam | Sunrise Lakes Trail up to the saddle |
| Sunrise Lakes | Sunrise HSC | seam | Sunrise Lakes Trail over to the camp |
| Clouds Rest | Sunrise HSC | 150 min | Forsyth Trail and the JMT up Sunrise Creek |
| Clouds Rest | Little Yosemite Valley | 120 / 150 min | Clouds Rest Trail down the south face to the JMT |
| Cathedral Lakes | Upper Long Meadow | seam | JMT over Cathedral Pass |
| Upper Long Meadow | Sunrise HSC | seam | JMT down Long Meadow (the section walks 3.4 mi in 100 game minutes) |
| Sunrise HSC | Little Yosemite Valley | 210 min | JMT down Sunrise Creek, ~9 mi |
| Sunrise HSC | Echo Creek | seam | Merced Lake Trail east over the ridge |
| Echo Creek | Merced Lake HSC | seam | Merced River Trail up from Echo Valley (the section walks 8.5 mi in 300 game minutes) |
| Echo Creek | Merced River | seam | Merced River Trail down from Echo Valley past Bunnell Cascade |
| Merced River | Little Yosemite Valley | 20 min | the last stretch of the Merced River Trail down to the camp, 0.6 mi (the section walks 5.9 mi in 170 game minutes) |
| Echo Creek | Little Yosemite Valley | 150 min | the high trail over to Sunrise Creek and down the JMT, ~5 mi, both ways (Little Yosemite Valley's John Muir Trail post up Sunrise Creek) |
| Vogelsang HSC | Fletcher Creek | seam | Fletcher Creek Trail down the meadows |
| Fletcher Creek | Merced Lake HSC | seam | Fletcher Creek Trail (the section walks 5.5 mi in 190 game minutes) |
| Vogelsang HSC | Fletcher Creek | 150 min | Vogelsang Pass and down Lewis Creek to its junction, ~4.5 mi |
| Vogelsang HSC | Lyell Canyon | 200 min | Evelyn Lake and Ireland Creek, ~6.5 mi |
| Little Yosemite Valley | Half Dome | 90 / 75 min | Half Dome Trail to Sub Dome, 3.6 mi |
| Little Yosemite Valley | Happy Isles | 150 / 180 min | Mist Trail, 4 mi |
| Little Yosemite Valley | Illilouette (top of Nevada Fall) | 20 min | JMT, 1 mi |
| Illilouette (top of Nevada Fall) | Happy Isles | 120 / 150 min | Mist Trail, 3 mi |
| Illilouette | Glacier Point | seam | Panorama Trail |
| Upper Pines / Happy Isles - Tenaya Creek (north, past North Pines) - Mirror Lake - Tenaya Canyon | | seams | Valley floor |
| Tenaya Canyon | Crow's Camp | seam | off trail up Tenaya Creek |
| Tenaya Canyon | Snow Creek | 60 / 45 min | Snow Creek switchbacks, 2.6 mi |
| Snow Creek | North Dome | 75 min | east of Indian Rock |
| North Dome, Eagle Peak, Yosemite Falls Trail | Yosemite Point | seams | North Rim trails |
| Yosemite Falls Trail | Camp 4 | door | Yosemite Falls Trail |
| North Dome | Yosemite Creek (Tioga Road) | 150 / 130 min | Porcupine Creek Trail, 5.2 mi from the trailhead |
| Eagle Peak | Crane Flat (Tioga Road) | 240 / 270 min | El Capitan Trail past El Capitan to Tamarack Flat, 8 mi, then the road |

## Wilderness sections

Where a timed trail door used to fade you from one camp to the next, a
wilderness section is the country in between, built to walk and to roam
(tools/hubs/build_wilderness.gd, one builder per section, built with
tools/hubs/rebuild_wilderness.sh). Each one:

- joins its neighbors by seams at its map edges, and keeps the old door's
  clock time as `Region.walk_minutes`, charged as you make progress along the
  map's long side, so it's laid out along that side;
- has the real trail end to end, plus country off it: tarns, lakes, creeks,
  granite benches, a summit's shoulder. Use trails start off the trail and
  fade out, so you follow one a while and finish cross-country;
- has ragged walls of cliff and talus at its edges with the real peaks on
  them, so the edges read as ridges;
- marks its off-trail spots with `wild_<name>` markers, for finds, plants
  and wildlife to be placed at.

`tests/wilderness_test.gd` checks each section (ends are seams both ways,
the trail runs end to end, most of the map is open ground, every `wild_`
spot is reachable and off the trail, there's water and a camp), and
`tests/trail_network_test.gd` checks its walk time is believable for its
miles.

| Section | Between | Trail | What's off it |
|---|---|---|---|
| Upper Long Meadow (`upper_long_meadow`) | Cathedral Lakes and Sunrise HSC | JMT from Cathedral Pass down Long Meadow, 3.4 mi, 100 min | Tresidder tarns, Columbia Finger's shoulder, Echo Lake in its basin (camp, fishing), Echo Creek, the view of Matthes Crest |
| Fletcher Creek (`fletcher_creek`) | Vogelsang HSC and Merced Lake HSC | Fletcher Creek Trail, 5.5 mi, 128 min; Emeric Lake spur; Lewis Creek trail (a trail post over Vogelsang Pass) | Babcock Lake (a fading path), a tarn on the east bench, the dome's shoulder over the slides, Lewis Creek's meadow |
| Echo Creek (`echo_creek`) | Sunrise HSC and Merced Lake HSC | Merced Lake Trail over the ridge and down the Cathedral Fork and Echo Creek to Echo Valley, then up the Merced, 8.5 mi, 145 min; trail posts west down the Merced and by the high trail to Little Yosemite Valley | a granite lookout under the ridge, a meadow across the Cathedral Fork, the confluence pools, tarns on a granite bench, the high trail's view over Echo Valley to Bunnell Point and the Clark Range, the Merced's slides below the lake |
| McGee Lake (`mcgee_lake`) | Glen Aulin HSC and May Lake HSC | up out of the Tuolumne's canyon, along McGee Lake's north shore, across Cathedral Creek and up through lodgepole and red fir past the Murphy Creek and Ten Lakes junctions and Raisin Lake to May Lake, 8.6 mi, 137 min; trail posts at the map's east and west edges take the Murphy Creek Trail down to Tenaya Lake (70 min) and the Ten Lakes trail west to Ten Lakes (200 min) | the slabs of McGee's dome, Cathedral Creek's pools, Polly Dome Lakes, tarns on a bench under Tuolumne Peak, Raisin Lake, a granite knob over Tenaya Lake |
| Sunrise Lakes (`sunrise_lakes`) | the Clouds Rest junction and Sunrise HSC | Sunrise Lakes Trail up to a flat saddle, along a ridge of white boulders, past the first lake's west shore, down past the second and up to the third, then up a ravine and over to Sunrise, 2.7 mi, 100 min | the second lake's cascading inlet, a tarn under Sunrise Mountain, the saddle's rim over Tenaya Canyon, the erratics on the ridge, the third lake's grassy flats (camp, fishing at all three lakes) |
| Merced River (`merced_river`) | Little Yosemite Valley and Echo Creek | Merced River Trail up the north bank through fir and Jeffrey pine to Lost Valley and Bunnell Cascade, then onto the blasted ledge over the gorge and up the flats to Echo Valley, 5.9 mi, 170 min; a 20-minute trail post down the last stretch to Little Yosemite Valley's camp | Lost Valley's beach, the slabs by Bunnell Cascade, a look down into the gorge from the ledge, a tarn on a bench up the north wall, the river's upper slides |

Planned next, in order: Evelyn Lake (Vogelsang to
Lyell Canyon) and Young Lakes.

## Compass checks

`tests/backcountry_geography_test.gd` checks the High Sierra areas against
real coordinates (USGS topo, NPS maps, trail logs such as tahoetowhitney.com's
mile-by-mile notes): each camp area's `geo_anchor` within 1.6 miles of the
real camp, every way out pointing within 60 degrees of the real neighbour
(or of where the real trail leaves, for long sections), and named features
inside each map the right way from each other. The December 2026 pass moved
Moraine Dome to the north wall of the Merced at Little Yosemite Valley's
head (it was drawn south of the river), put Mount Hoffmann's label due west
of May Lake, and fixed sign text that pointed the wrong way (Cathedral
Pass, the Cathedral Fork, Sugarloaf Dome). It also redrew three trail
layouts to match the real ones: at Cathedral Lakes the JMT comes in from the
north and passes the upper lake, half a mile south-east of the lower one, on
its way to Cathedral Pass; at Sunrise the Merced Lake trail leaves the JMT up
Long Meadow, north of camp, and heads east over the ridge; and on the Merced
River the trail crosses to the south bank on a footbridge above Bunnell
Cascade, follows the blasted ledge on the south wall past the gorge, and
crosses back on a second footbridge below Echo Valley.

## Walking the links

`tests/backcountry_links_test.gd` walks every way between the backcountry
areas on the ground, both ways, with the player's own body: each exit and
trail post leads to a spot that's there and on open ground, every other way
out of the area can be walked to from where you arrive, you arrive beside
the way back, an edge exit with no clock time lines up as a seam, and each
area's trails join all its ways out by trail with nothing (a rock, a tent, a
sign) standing across them. The December 11 pass moved a parked car off the
Sunrise trailhead's arrival spot at Tenaya Lake, a guest tent off the trail
through May Lake camp, a tent cabin off the Fletcher Creek trail at
Vogelsang, and rocks and signs off the trails at Sunrise, Lyell Canyon,
Clouds Rest, Little Yosemite Valley, Pate Valley and the Grand Canyon of
the Tuolumne. Set `LINKS_DUMP=<dir>` for a picture of an area whose trails
come apart.

## Known simplifications

- **Tenaya Lake is drawn looking south** (the road along the bottom, the lake
  and Tenaya Peak beyond, Polly Dome off the bottom edge), but May Lake is
  drawn north-up. So the May Lake Road leaves Tenaya Lake's bottom edge (north,
  in that map) and enters May Lake's top edge. Walking it feels continuous on
  screen; only the compass is off inside May Lake.
- **Seams cost no extra clock**, so the 5.5 mi to Glen Aulin and the 3.5 mi
  to Cathedral Lakes pass in a few minutes. A corridor area (tools/hubs/
  build_corridor.gd) with `Region.walk_minutes` would fix that.
- **Not in the game yet** (no area where they start): Vogelsang Pass and
  Lewis Creek to Merced Lake, Young Lakes.
- **Porcupine Flat and Tamarack Flat have no area of their own.** The
  Porcupine Creek Trail comes out on the Tioga Road at the east end of
  Yosemite Creek, and the El Capitan Trail at the east end of Crane Flat;
  the doors' minutes include the road walk.
