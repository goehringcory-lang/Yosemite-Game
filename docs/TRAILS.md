# Worn trails on the ground

Every outdoor area's ground picture is painted from the terrain grid in its
`Ground` tile layer (`scripts/world/terrain.gd`; `TRAIL` is row 19). The trail
you see is the `TRAIL` tiles, so a trail is only as good as its tiles and the
way they're painted.

## What was wrong (2026-12-01)

- The builders drew a slanting trail as single tiles stepping in stairs, and
  many steps touched only at a corner. The painter blurred each tile on its
  own (`_smooth_mask(g == TRAIL, 6)`), so a stair became a chain of blobs,
  pinched or broken at every corner: 59 of 66 areas had them (Donohue Pass:
  56 separate pieces of trail where there were 3).
- Wilderness use trails (`build_wilderness.gd` `_use_trail`) dropped tiles at
  random as they faded, leaving scattered scraps.
- A few trails stopped a few tiles short of the exit or trail post they lead
  to (Little Yosemite's Merced River Trail post, the Ahwahnee Trail, Taft
  Point's Pohono Trail, Tuolumne's JMT exits...), and a few ways out were on
  pieces of trail not joined to the rest.
- Where a trail crosses a seam onto the next map, a few met the next map's
  trail a tile apart (Fletcher Creek/Vogelsang, Cathedral Lakes/Tuolumne).
- Trail tread was the same tan as high-country granite sand, so it barely
  showed.

## The fix

1. **Tiles** (`tools/trails/connect_trails.py`): fills the corner of every
   stair step that only touches diagonally, closes gaps of up to 3 tiles from
   a trail's loose end, takes up scraps of 3 tiles or less lying alone, runs
   the trail on (A* round blocked cells, water and tree feet; shallow creeks
   become footbridges) to every exit, seam and trail post whose name or label
   says Trail/Path/JMT, joins every such way onto one network, and moves the
   last tiles of the later map at a seam to meet the first map's trail. It
   only adds trail (or takes up a scrap); running it again changes nothing.
2. **Paint** (`tools/art32/ground32/trails.py`, used by `paint.py`): the
   trail tiles are rounded off and thinned to a middle line, split at
   junctions, smoothed, and painted at a steady width (11 art px; 17 for the
   Valley's two-tile paths) with a darker worn rim, a paler middle and grit
   thinned out where feet go; a step paler on sand and granite and anywhere
   in the high country. Trails run on off the map's edge, into the road or
   walk they meet, and narrow to nothing where they stop. Wide trail ground
   (3x3 tiles or more) keeps the rounded tiles.
3. **Tuolumne Meadows and Tenaya Lake** are painted by the same painter as
   everywhere else (`tools/art32/ground32/paint.py`).
4. `build_wilderness.gd` `_use_trail` now lays its tiles unbroken to where
   the trail is half faded (the painter tapers the end), and
   `tools/hubs/finish_valley_floor.sh` runs `connect_trails.py` before
   painting.

## The check

`tests/trail_paths_test.tscn` (about 20 s) fails on any of: trail steps
touching only at a corner, a way out by trail with no trail beside it, ways
out on separate networks, a scrap of trail on its own, or two maps' trails
meeting more than 20 px apart at a seam. It failed 104 times on the grids
before this fix.

## After rebuilding an area

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- /tmp/ground
    godot --headless --path . res://tools/trails/trail_dump.tscn -- /tmp/trails
    python3 tools/trails/connect_trails.py /tmp/trails /tmp/ground AREA...
    # then repaint AREA: dump.tscn again, paint.py, normals.py, water_cells.py, --import

To repaint every area without losing other tools' later edits to the
pictures: paint the old grid with the old painter (base) and the new grid
with the new one (new), and take the new picture only where it differs from
the base (`out = where(new != base, new, committed)`).

## Parking lots meet a road (2026-12-01, west side)

A parking lot that touches no road, or a trailhead lot beside the road with a
tile of ground between, read as a lot dropped on the map. `connect_trails.py`
now runs `link_lots`: a lot with no road within a tile gets ROAD tiles out to
the nearest road (a single tile; the painter keeps it as an apron), or PARKING
tiles for a longer driveway (the painter only draws a road tile as asphalt
where it touches a lot or a traced road), or trail to the nearest path if no
road is near. `tests/trail_paths_test` fails on a lot touching no road;
`LOTS_PENDING` lists the areas outside the west side that still need it
(badger_pass, four_mile_trailhead, happy_isles, may_lake, tenaya_lake,
tioga_pass, tunnel_view): run the tool on them and delete them from the list.
The west side (Crane Flat, Wawona, White Wolf) was audited road by road: every
exit and seam there already had a road or trail beside it, on one network, and
the seams lined up; only these lots were loose.

## Roads across seams (2026-12-02)

Cory's screenshot: Southside Drive from the Village into Housekeeping Camp
stepped from one lane to two, and its lines jumped. Each map traces its own
roads (`roads.py`), and the grids can't agree: seam offsets aren't whole
tiles, the Village and Curry Village draw their roads one tile wide where
every neighbour draws two, and Glacier Point drew its road arriving on a
slant 70 px from Bridalveil Creek's. The maps also overlap by two tiles
(`Seam.OVERLAP`) and the ground blends from one picture to the other across
that band, so a road has to match over the whole band, not at one point.

- `tools/art32/ground32/road_seams.py GROUND_DUMP TRAIL_DUMP` traces every
  map's roads without anchors, pairs the ends that run off the edge at each
  seam (measured in the middle of the band), and writes `road_seams.json`:
  per map, the crossing halfway between the two, the wider width, and the
  shared heading (or none, square to the edge, where the two disagree by
  more than 20 degrees). `--check` prints every pair as painted now.
- `paint.py` passes those to `roads.trace`; `anchor_end` bends the last
  stretch of each road to the agreed line with a smooth curve and runs it
  straight over the last 3.5 tiles. A road narrower than its neighbour keeps
  its own width in the middle of its map and widens over 12 tiles toward the
  seam (`roads.radii`), so nothing standing beside it ends up on asphalt.
- Big gaps are fixed in the tiles, not the paint: Glacier Point's last rows
  of road now come straight down to meet Bridalveil Creek's. Tenaya Creek's
  road stops six tiles short of Mirror Lake and the last tiles are trail, so
  the asphalt ends before the Mirror Lake path instead of at the seam.
- `tests/road_seams_test.tscn` reads both pictures across every seam (in a
  strip at three depths of the band) and fails when a yellow line is more
  than 2 px from the other picture's or an asphalt edge more than 6 px.
  It failed 17 seams before this fix.

**Trails and creeks cross the same way.** 20 of the 33 trails that run onto
the next map jogged sideways there by up to their own width, and seven creeks
stopped at the edge. `road_seams.py` pairs their ends too (`"trails"` and
`"creeks"` in `road_seams.json`), and `trails.meet_seams` bends the last
stretch of each to the agreed spot, so tread meets tread and water meets
water. A creek that ran out of tiles at the edge got a few more
(`connect_trails.write_scene`), and one that passes under a road goes through
a culvert (`creeks.py`). `road_seams_test` checks every one: both maps name
the same spot, and both pictures show the way there.

After rebuilding or repainting a map with a road, a trail or a creek on a
seam, dump and run `road_seams.py` again (it only reads), then repaint both
maps with the base/new recipe above.
