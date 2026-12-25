# The 32px art pass

## The rule: 1 art pixel = 1 game pixel

Since December 2026 every picture is painted at the grain the people are: one
art pixel is one pixel of the 960x540 view. Art painted at half size and
doubled (nearest or Scale2x) fails, and so do 2 px `draw_rect` cells and
nodes or UI layers scaled 2x. UI layers are scaled 2x (`ui_scale.gd`), so a
picture in a menu is painted at twice its UI size and shown at half size.

`python3 tools/art32/grain.py` checks the picture files and runs in CI. It
fails for a doubled picture that is not on `tools/art32/grain_known.txt`, the
list still waiting to be redrawn. It can't see scaling done at run time.

The pipeline described below (half-size painters, then Scale2x) is how the
older art was made; don't use it for new art.

The world is drawn on a **32px tile grid** (it was 16px) in a 960x540 view,
with every sprite and tile mapped onto one **42-color Yosemite palette**.
Menus are still laid out on the 480x270 screen they were designed for;
`scripts/ui/ui_scale.gd` scales each menu layer 2x so their text and 32px
art keep the proportions they had.

## The palette (`tools/art32/palette.py`)

Ten ramps, dark to light: granite (6), warm tan (4), pine (4), meadow (4),
oak gold (4), bark (4), Merced blue/teal (6), golden-hour amber (4),
accents (lupine, shooting star, poppy, snow: 4) and night (2).
`python3 tools/art32/palette.py` writes `valley_days.gpl` (GIMP/Aseprite) and
`valley_days_palette.png`. The light is always from the upper left; a lit
edge steps one color up its ramp, a shaded one steps down.

## What changed

- `project.godot`: viewport 960x540, window 1920x1080, integer scaling,
  nearest filtering. Settings window sizes are steps of 960x540.
- `assets/tiles/world_tileset.tres`: `tile_size` 32; atlas cells, collision
  polygons, texture and y-sort origins doubled. Tile cells are unchanged, so
  every map keeps its layout.
- Scenes and resources: positions, offsets, collision sizes, radii and atlas
  regions doubled (`tools/art32/migrate_scenes.py`, applied once).
- Scripts: world-space pixel constants doubled (speeds, reach, particles,
  placeholder drawing, `RegionMap.TILE`).
- Art: every sprite sheet keeps its filename and layout, at 2x the pixels.

## Rebuilding the art (`tools/art32/build.py`)

The 16px originals stay in git (commit `293679d`); the build reads them from
there, so it is repeatable. Categories run in the order the art was upgraded:

| category | what | pass |
|---|---|---|
| `characters` | player, NPCs, critters | Scale2x smoothing, palette, one-pixel selective outline per frame |
| `terrain` | tile sheets, the painted ground maps | palette, then painted texture: blotches, flecks, grass tufts, water glints (tile sheets wrap seamlessly) |
| `props` | flora, plants, items, signs | Scale2x, palette, one-light form shading |
| `structures` | cabins, ranger buildings, fences, interiors | Scale2x, palette, one-light form shading |
| `maps` | park and area map pictures | palette with a light dither (relief data untouched) |
| `ui` | panels, portraits, gear icons, title painting | palette (title painting also 2x with a light dither) |

`python3 tools/art32/build.py [category]`. Lighting at runtime is the
existing day/night gradient (golden-hour amber, Merced-blue night), night
lights and cloud shadows, all on the 32px scale.

Code-drawn color comes from the palette too: `tools/art32/snap_colors.py`
snapped the color literals in the menu, climbing and station code. The
mini-game screens are painted in code at one art pixel to a game pixel
(`scripts/ui/mini_art.gd`), and what stands behind volleyball, Ultimate, the
mule string and the chairlift is the real view from there
(`tools/vistas/bake.py`'s "game" views, shown with `MiniArt.far_view`). The
country beside every climb is real as well (its "wall" views, see
`docs/CLIMBING_MINIGAME.md`).

The story's views (`StoryVista`: the Guardian sightings, the top of Half Dome,
the chapter cards) are real too. What the witness stood among in front of one
is a strip as wide as the screen, put together by `tools/vistas/near.py` from
the game's own trees, tents and car in noon light; `StoryVista` tints it for the
hour. A `figure` in a view is a place on the real rock, so after a bake check
that nobody hangs in the air (`tests/living_test.gd` does).

## The ground outdoors

Parked cars, bridges and boats are modelled in Blender (`tools/blender/props/`).
`tools/art32/vehicles32/paint.py` still paints the bikes, bike rack and raft;
don't rerun it over the others.
Every outdoor area's ground is painted natively at 32px by
`tools/art32/ground32/paint.py` (one art pixel is one game pixel), from a dump
of the area's terrain grid and props:

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- DUMP_DIR
    python3 tools/art32/ground32/paint.py DUMP_DIR [REGION ...]
    python3 tools/normals/normals.py GROUND...
    python3 tools/perf/water_cells.py

It uses ramps of its own (`ground32/ramps.py`) that extend the palette's ramps
with in-between steps, so a meadow or a river reads as one calm surface.
Shaders and tests read some of those colours exactly (`seasonal_ground.gdshader`,
`RoadClear`, `river_pools`, `water_cells.py`), so change them together.

- **What it is made of.** Blades, needles, leaves, grit, gravel, talus and the
  river's cobbles are modelled and lit in Blender: `tools/blender/ground_kinds.py`
  builds a square of each kind that wraps, `ground_tiles.py` cuts the render
  into flat tones (`ground32/tiles/`), and the painter lays those over each
  material's own ramp. To change how a ground looks, change its kind there, run
  `python tools/blender/ground_tiles.py KIND`, and paint the areas again.
- **Water.** The bed and the depth are painted. The sun's net of light on the
  bed and the small waves on top are pictures worked out once
  (`tools/blender/water_light.py`) and played by the shaders.
- **Grain.** Edges, motifs and lines are 1px; nothing is painted small and
  doubled. Tone lies in broad calm pools with the motifs gathered in clumps.
- **Edges.** `finish.py` runs at the end of `paint.py`: a lit lip and a dark
  foot on turf that stands over bare ground, and the shadow it casts.
- **After the painter.** Badger Pass (`badger_base.py`, `dry_slopes.py`),
  Tenaya Lake's bed (`tenaya_water.py`) and the snow and worn-lawn patches
  (`patches.py`) have their own small passes.
- **Trails, roads and creeks are lines.** `trails.py`, `roads.py` and
  `creeks.py` thin their tiles to a middle line and paint one steady width
  round it, so a stair of tiles is a clean slant. A switchback turns at its
  corner; a stub there is kept only if it leads to a sign or a place. Creeks
  run on under the trails and roads they cross, and `road_seams.py` keeps
  where each line crosses into the next area (`road_seams.json`), so both
  sides meet: run it after moving one near an edge.
- **Half Dome's summit** is a dome standing in the air: `dome.py` says where its
  rock ends and how it swells up to the top, and the painter shades it by that.

## The real park

The trees, shrubs, ferns, wildflowers, logs and ground litter are grown and lit in
Blender, then cut to pixel art, by `tools/blender/plants/` (its README says how).
`tools/art32/trees32/` holds the older painters: their palettes are still what
the Blender art is coloured from, but they paint nothing in place any more.

The trees are painted as their real species by `tools/art32/trees32/`, at game
resolution (one art pixel to one game pixel, like the people: the painters
think in units of two pixels and `kit.S` lays a canvas under them at full size), in the clean look of `LOOK_TEST.md` (`kit.CLEAN`: no dither, five-colour ramps, broad planes of light, a fold of shade under each overhanging clump, a plum-tinted outline). The cliff walls, the domes and peaks,
the north rim's drops and the skylines are shaped from the USGS's 3DEP lidar
heights, modelled and lit in Blender (`tools/blender/`, see its README), the
landmarks on the climbing screen and through the binoculars are drawn from the
same heights by `tools/art32/walls32/skylines.py`, and the views past the
overlooks by `tools/vistas/overlooks.py`; see the README's "The real park".
Their colors are ramps of their own, cool in the shadows and warm in the light
like the rest of the 32px art (`walls32/calm.py`).

Which tool paints which rock, from the lidar where it can see it, in the calm
style of `LOOK_TEST.md` (`walls32/calm.py`):

| what | tool |
|---|---|
| a cliff across the top of an area, summer and winter | `tools/blender/bake_formations.py DUMP REGION` |
| a mountain or dome standing in an area | `tools/blender/bake_formations.py DUMP NAME` (`walls32/massif.py`'s `PEAKS`: where it is, the side you see) |
| the Valley's north wall under Eagle Peak, Yosemite Point and North Dome, the Lost Arrow, and the walls beside the falls trail | `tools/blender/bake_north_rim.py` |
| the skylines over Tuolumne, Sunrise, May Lake and the Village | `tools/blender/bake_backdrops.py` |
| Arch Rock, Indian Rock's arch, Overhanging Rock | `tools/blender/bake_landmarks.py` |
| the rock you climb | `tools/blender/bake_all.py` |
| O'Shaughnessy Dam's gorge, and the rock over the Wapama tunnel | `tools/blender/bake_hetch_hetchy.py` |
| the dam's curb, and the tunnel's floor | `tools/art32/walls32/dam.py` |
| the rims of the other overlooks, and the mist under them | `tools/art32/views32.py` |
| the far cliffs, domes and peaks in every view over the park (vistas, viewers, story pictures, beside and on top of the climbs) | `tools/vistas/crags.py`, run by `tools/vistas/bake.py` |
| the granite you stand on in those views | `tools/vistas/underfoot.py` (modelled in Blender), run by `tools/vistas/bake.py` |
| Crow's Camp's overhang and the boulders | `tools/art32/rocks32.py NAME`, from tones modelled by `tools/blender/rock_model.py` |
| the leafy boughs and the forest floor on the slackline screen (one texel to a game pixel) | `tools/slackline/paint_woods.py` |
| the mini-game screens, and the conifers on the slackline (modelled in Blender) | `tools/blender/mini_bake.py` |

Redo the light maps of what you paint (`tools/normals/normals.py FILE...`; all
of them with `--again`); the Blender bakes write their own. A light map rounds a picture off at its outline, so a
picture that carries on from the one beside it goes in its `GOES_ON`.

## Rooms' windows and pictures

What you see out of a room's windows is the view from that spot, painted by
`tools/vistas/windows.py` and shown behind the glass by `RoomWindows`, with the
hour, the weather and the snow. In the room's picture glass is the pixels at
alpha 250, and `tools/hubs/interiors32/room_windows.py` writes down where the
windows are (`data/park/room_windows.json`), so run it when they change. The
framed pictures are `tools/hubs/ahwahnee32/pictures.py`'s.

## Trees and plants by life zone (`tools/flora/`)

Every area's trees and understory follow the elevation the species really
grow at. `data/park/flora_zones.json` holds the feet each species grows
between (`limits_ft`, `plant_limits_ft`) and, per area, the mix of conifers
(`pool`), what lines the water (`riparian`) and what stands in talus.
`tests/flora_zones_test` fails if any tree or planted flower stands outside
its range.

Two tools apply it. Both read a ground dump and give the same answer every
run, so they are safe to run again:

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- /tmp/dump
    python3 tools/flora/retree.py /tmp/dump [area ...] [--report]
    python3 tools/flora/plant.py /tmp/dump [area ...] [--report]

- `retree.py` recasts the trees already in `scenes/regions/<area>.tscn` by
  the area's pool. A tree keeps its node, its place and its collision; only
  its picture changes, so a node called `TreePonderosa3` may now be a red fir
  (ask the sprite's art, not the name).
- `plant.py` writes `scenes/regions/dressing/flora/<area>.tscn`, the shrubs,
  wildflowers and extra trees (aspen groves, streamside cottonwood, juniper on
  granite) that `Region._add_flora()` adds under the area's entities. Its
  `RECIPES` say which plants grow on which ground, how near water or shade,
  and between which feet.

After a region is rebuilt by its builder, or a new one is added: give it an
elevation in `Climate`, a `pool` in `flora_zones.json`, then run the dump and
both tools for it. Run `retree.py` on the freshly built scene (streamside
trees it turned to cottonwood stay cottonwood if the pool changes later).

The one-off plant pictures (the Mariposa Grove's named trees, the Dead Giant,
logs, stumps, flower beds, ground litter) are `trees32/named.py`, and the press
book's plants `tools/plants/plant_art.tscn`, drawn at game resolution through
`tools/plants/hi_kit.gd`. After adding a later tree shape,
`tools/flora/mix_variants.py` stands it among the older ones.

The tree painters are in `tools/art32/trees32/` (`mountain.py` for the
red fir, Jeffrey pine, western white pine, Douglas-fir, mountain hemlock,
Sierra juniper, whitebark, bigleaf maple, black cottonwood and aspen;
`plants32.py` for 38 shrubs and wildflowers). `plants32.hidden()` lists the
seasons each flower is out of bloom; `SeasonalDressing.HIDDEN` mirrors it.

## Props (`tools/art32/props32/`)

The everyday things in the world are painted natively on the art grid
(half size, then Scale2x like everything else) by
`python3 tools/art32/props32/paint.py [group ...] [--out DIR]`, in the look
the rest of the 32px art aims for: a dark warm outline, three or four steps
of each material lit from the upper left, a lit top edge and a shaded foot,
and broad chunky shapes instead of speckle. Every picture keeps its size, so
nothing moves, blocks or glows anywhere new.

- `rocks`: the Valley's granite, mossy and river rocks and El Portal's
  river boulders, repainted inside their own silhouettes (`rocks.py`): broad
  tilted planes over a dome, tones by share of the rock so each gets the same
  spread, a lit top-left rim, a crack or two, moss caps on the upward faces,
  river rocks wet at the waterline with their water and foam kept.
- `fences`: Curry Village's and Wawona's post-and-rail runs (they tile: one
  post per picture, the rails cross its edges).
- `tables`: Camp 4's picnic table, and its cook and gear-rack versions with
  what sat on the old top set on the new one.
- `camp`: bear boxes (brown steel lockers with a latch bar on a concrete
  pad) and the cold steel fire ring in its ring of stones.
- `signs`: the Park Service notice board (green cap, cork, pinned notices).
- `goods`, `benches`: crates, the barrel and Glen Aulin's split-log bench.
  (Fallen logs and stumps are painted by `trees32/named.py`.)

Silhouettes and overlays are read from git at `canvas.SOURCE_REV`, so the
painter gives the same pictures however often it runs. Text signs, hitch
rails, lamps, woodpiles and the smaller picnic tables keep their drawing.

![Lamon's homestead rocks and logs: before and after](props32_rocks.png)
![Camp 4: before and after](props32_camp4.png)
![Tuolumne Meadows campground: before and after](props32_campground.png)
![The Village's fences: before and after](props32_fences.png)

## Known limits

- People (player.png, npcs/*.png) no longer go through these passes:
  `tools/npcgen/npcgen.gd` writes them at 32px with `FigurePainter32`
  (scripts/player/figure_painter32.gd), out of layers modelled and lit in
  Blender (tools/blender/people/README.md). See docs/CAST.md.
- The pixel-art generators under `tools/` (npcgen, hubs, mapgen, plants, ui)
  still draw at the old 16px scale. Their output goes through `build.py`'s
  passes, not straight into the game.
  A hub builder also lays its scene out in 16px pixels:
  `tools/hubs/rebuild_village.sh` shows the whole round trip for Yosemite
  Village (build, `upgrade.py --fresh` on what it drew, then
  `migrate_built.py` on the scene it wrote).
- Detail is derived from the 16px drawings (smoothed, re-colored, shaded), not
  redrawn by hand, so shapes are the originals' shapes (but the trees, the
  cliffs, the vistas, the domes and the skylines, which are painted from the
  real species and the real terrain).
  The exception is the interiors: the Ahwahnee's six rooms and their
  furniture are painted natively at 32px in the palette by
  `tools/hubs/ahwahnee32/`, and every other room, the Camp Curry Store, the
  Mountain Shop and the furniture they share by `tools/hubs/interiors32/`.
  Those pictures are the plan; the game shows the same rooms modelled and lit
  in Blender over them (`tools/blender/rooms/README.md`), with the cabin's
  inside and the Guardian's cave.

## Scale next to a person

The player is 32x48, about 8.5 world px to the foot, and every drawn thing
is checked against that: a tent cabin at a High Sierra Camp is about 88x84
(Curry's are 92x96), a staff tent about 68x76, a bus or a caboose is half
again a person's height. Every hub folder must be listed in `build.py`'s
`CATEGORIES`, or `upgrade.py --fresh` skips it and its art ships at the
drawn size, fine-pixelled and off the palette (May Lake did until 2026-12).

To redraw one prop without rerunning its whole builder:

    godot --headless --path . -s res://tools/art32/redraw_prop.gd -- \
        res://tools/hubs/wawona_art.gd stagecoach assets/sprites/wawona/stagecoach.png
    python3 tools/art32/upgrade.py --fresh assets/sprites/wawona/stagecoach.png
    python3 tools/art32/fit_resized.py assets/sprites/wawona/stagecoach.png

`fit_resized.py` keeps each prop standing on its spot at the new size (the
sprite's foot, its collision footprint and any night glow); for buildings run
`tools/art32/facades32.py`, then `tools/normals/normals.py` and, for
buildings, `tools/art32/snow_roofs.py` on the same files.

## The building finish (`tools/art32/facades32.py`)

Every building with a roof (the ones `snow_roofs.py` caps, but for ruins and
the props that share their folders) gets a last pass at 32px: dither and
loose specks flattened into clean planes, the roof repainted as clear shingle
courses lit from the upper left (each course's lip a step darker, its butt a
step lighter, a lit ridge, a lit fascia over a dark drip line), moss and
lichen specks swept off, a cool shadow under the eave, and a two-pixel dark
outline. Slate and granite roofs keep their drawn courses (their stone
chimneys are the same greys) and canvas keeps its drape. Art painted off the
palette (the dev house) is left alone.

    python3 tools/art32/facades32.py --all          # finish new or redrawn buildings
    python3 tools/art32/facades32.py FILE...
    python3 tools/art32/facades32.py --preview OUT.png FILE...

`facades32.json` records each finished picture's checksum, so it is safe to
run again: only pictures redrawn since are finished. After a building is
redrawn, run it before `snow_roofs.py` and `normals.py` on the same files.

## Icons: one set (2026-12-05)

Every backpack, shop, journal and toast icon follows one set of rules
(`tools/icons/README.md`): a 16 px master doubled with Scale2x, one closed
`2a1b14` rim, light from the upper left, the drawing inside the middle 28x28
of the 32 px slot, palette colours only. Gear icons that were 64 px are now
32 px like the rest. `python3 tools/icons/icon_set.py` writes the set;
`tests/icon_set_test` checks it. Before/after: `docs/icon_set_before_after.png`.

The shading comes from Blender: `tools/blender/props/icon_light.py` lights each
drawing as a relief and `icon_set.py` picks the tones by it.

## Buildings, tents and camps (`tools/blender/buildings/`)

Every building, tent and camp structure outdoors, with the player's cabin and
yard, is modelled and lit in Blender, then painted at one art pixel to one
game pixel in the game's own ramps. This replaces what `facades32.py`,
`snow_roofs.py` and `buildings32` (`paint.py`, `structures.py`,
`dev_house_snow.py`) drew for these files, so don't rerun those on them. The
specs in `buildings32` still say where doors, windows and signs go. See
`tools/blender/buildings/README.md`.

## Props, vehicles and bridges in Blender (`tools/blender/props/`)

Since 2026-12-24 the outdoor props, signs, vehicles, boats and bridges are 3D
models lit in Blender and cut into flat tones of the same ramps, one art pixel
to one game pixel. How to bake and add one: `tools/blender/props/README.md`.
They replace what `outdoor32` and `vehicles32` painted for the same files, so
don't rerun those two over them. The bake still uses `outdoor32`'s ramps
(`draw.py`), letters (`signs.py`) and night and season pictures (`variants.py`).
Before/after: `docs/blender_props_before_after.png`.

## Outdoor props, camp gear and signs (`tools/art32/outdoor32/`)

Superseded by the Blender models above; kept for its ramps, letters and season
pictures.

These are painted one cell per game pixel, never doubled:
`python3 tools/art32/outdoor32/paint.py [name ...] [--out DIR]`. It covers
camp gear, small tents, tables, benches, bear boxes, fences, hitch rails,
lamps, fire rings, name signs, notice boards and festival props, with their
night glows and season pictures. Each prop is drawn inside the box the old
picture filled, so nothing moves. Every hitch rail stands 28 px tall and
every bear locker is 34x30. It replaces what `props32`, `calm_props.py` and
the sign entries in `buildings32` drew for these files, so don't rerun those
on them. After painting, run `tools/normals/normals.py` on the ones that have
normal maps.

## The raft trips (`tools/blender/raft/`, `tools/raft/`)

The raft (at 32 headings, so a turning one never tears its pixels), the rental
stand, the landing's board, fallen trees, gravel bars and bridge piers are
modelled and lit in Blender: see
[tools/blender/raft/README.md](../tools/blender/raft/README.md). The rest is
painted, one art pixel to a game pixel, by scripts that also print a sheet to
check (`look.png` after their name):

| Script | Paints |
|---|---|
| `crew_sheets.gd` | the people in the rafts, from the same looks as their walking sheets (`RaftCrew`; the player's own is painted in the game) |
| `river_life_art.py` | the hen merganser and ducklings, the lost hat, what lies on the bottom |
| `card_art.py` | the River Card's twelve pictures, from all of the above; run it again after any of them changes |

`RaftCrew` sits people on a bench-high seat in a life jacket through two look
keys any figure can have, `bench` and `life_jacket`, and gives the paddling
arms as `arms` (`FigurePainter32`). The views from the river are baked by
`tools/vistas/bake.py raft`; Yosemite Falls has a second, dry version for the
end of summer. Lit sprites get their light maps from `tools/normals/normals.py`
as usual.

## Scenery landmarks

Erratics, snags, fallen giants, a spring and an old sheep camp that break up
the quieter areas. `tools/art32/scenery/paint.py` draws them at full size (one
art pixel to one game pixel), `data/park/scenery.json` says which area gets
what, and `tools/art32/scenery/place.tscn` finds each a spot a short way off a
trail and writes `scenes/regions/dressing/scenery/`. Run it again after moving
trails or adding things to an area, and `shot.tscn` beside it to look.
