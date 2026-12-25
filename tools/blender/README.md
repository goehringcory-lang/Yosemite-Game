# Rock modelled in Blender

Rooms, furniture, the cave and the inside of the cabin: [rooms/README.md](rooms/README.md).

Blender does the behind-the-scenes work; the game still shows 32px pixel art.

- [Climbing walls](#climbing-walls)
- [Formations](#formations): the cliffs, peaks, domes, rims and skylines
- [Ground, boulders and water](#ground-boulders-and-water)
- [The mini-game screens](#the-mini-game-screens)

## Climbing walls

1. `climb_wall_list.tscn` lists every pitch: picture size, rock, style.
2. `climb_wall_model.py` builds a pitch in Blender at 1 cm = 1 picture pixel:
   blocks of granite each leaning its own way, joints, exfoliation shells,
   loose flakes, knobs, snow or ice. `ROCKS` holds how each rock breaks. Relief
   is kept low over the hold grid so holds stay easy to read. Cycles renders it
   twice, with the sun on the left and, for mornings, on the right (`_r`).
3. `climb_wall_pixels.py` cuts the render into ClimbWall's tone numbers: flat
   planes, two tones of cast shadow, lit edges, no lone pixels, peach stains.
4. `ClimbWall._baked_face()` uses `assets/climb/blender/<route>_<pitch>.png` in
   place of the noise face and its marks. The game draws streaks, lichen, the
   arete, ledges, cracks and holds on top, and colours it for the hour and the
   weather. With no bake that fits, it paints the old face.

To bake (a Python with `pip install bpy numpy pillow scipy`; about 10 s a pitch):

    WALL_LIST=/tmp/walls.json godot --headless --path . res://tools/blender/climb_wall_list.tscn
    python tools/blender/bake_all.py /tmp/walls.json [route[:pitch] ...]
    godot --headless --path . --import

Commit the `.png.import` files too. Bake a pitch again when its number of rows
changes; `tests/climb_wall_bake_test.tscn` fails until you do. To see walls by
themselves, use `tools/shots/climb_wall_sheet.tscn`.

## Formations

| what | bake | about |
|---|---|---|
| 19 cliff walls over the maps, 38 peaks and domes in them | `bake_formations.py DUMP_DIR [name ...]` | 1 min each |
| the drops below the north rim, the walls beside the Falls Trail | `bake_north_rim.py` | 8 min |
| the skylines over Tuolumne, Sunrise, May Lake, the Village | `bake_backdrops.py [name ...]` | 2 min each |
| Arch Rock, Indian Rock's arch, Overhanging Rock | `bake_landmarks.py [name ...]` | 1 min each |
| the gorge under O'Shaughnessy Dam, the rock over the Wapama tunnel | `bake_hetch_hetchy.py [gorge] [rib]` | 1 min |

1. The shape is the USGS's lidar (`tools/art32/walls32/dem.py` fetches it once,
   `elevation.py` looks at it from the map), so each picture keeps its size, the
   line its cliff stands on and the falls' places. Lidar looks down, so it sees
   no arch or overhang: `bake_landmarks.py` builds those three rocks by hand.
2. `formation_shape.py` breaks the smooth survey along its joints: planes that
   each lean their own way, corners, roofs, slabs, talus, and woods where the
   park has them. A `Rock` in `bake_formations.py` says how one kind breaks. A
   peak stands on open ground, so its nearest blocks lie out over it (`hem`).
3. `formation_model.py` builds that in Blender, 1 picture pixel to 1 cm and
   straight on, and renders the sun alone, the sky alone, and a tag for every
   face, block and tree.
4. `formation_pixels.py` paints it: one flat tone a plane, cast shadows in the
   cool tones, then streaks, iron stain and air for far rock. The same rock is
   painted deep in snow (`seasons/<name>_snow.png`) and while it melts, with
   what is left in the gullies, on the ledges and in the shade (`_thaw`): the
   game picks by the snow on the ground (`SeasonalDressing`). All three share
   one light map, which comes from the shape.

To bake (a Python with `pip install bpy numpy scipy numba rasterio pillow`):

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- DUMP_DIR
    python tools/blender/bake_formations.py DUMP_DIR --out /tmp/look el_capitan_meadow
    godot --headless --path . --import

`--out` is to look first. `--renders DIR` keeps the renders and `--again` only
paints from them, which is how to tune the colours. The first bake fetches
about 8 GB of lidar into git-ignored caches. Don't run `walls32/rich_rock.py`,
`wall_polish.py`, `wall_tone.py` or `wall_snow.py` on these pictures: they were
for the painted rock before. After a skyline or a wall, see how far down its
sky goes: `bake_backdrops.py` prints it for `scripts/world/outdoor_sky.gd`, and
`tools/seams/wall_skies.py` notes the walls'. The rock over the Wapama tunnel
stands in front of Hetch Hetchy's wall, in the wall's own pictures: after baking
`hetch_hetchy`, bake that rock again (`bake_hetch_hetchy.py rib`).

The far views have their own bake (`tools/vistas/bake.py`): it cuts their cliffs
into planes with `formation_shape.py`, and `tools/vistas/underfoot.py` builds the
granite you stand on in them here in Blender.

## Ground, boulders and water

The same way of working, for what you walk on. Each step's pictures are
committed, so painting an area again needs no Blender.

- **Ground.** `ground_tiles.py [KIND ...]` builds each kind of ground in
  `ground_kinds.py` (meadow, duff, trail, sand, granite, talus ...) as a square
  that wraps, seen from the game's slant, renders it lit and once more as plain
  numbers for what lies on it (a cone, a pebble, a leaf), and cuts it into flat
  tones in `tools/art32/ground32/tiles/`. `paint.py` there lays them over each
  area. `ground_model.py` has the pieces: blades, needles, leaves, stones,
  cones, sticks, scattering. 20 to 90 s a kind. `--keep DIR` saves the renders
  and `--again DIR` cuts them again without rendering, to tune `SHARES` (how
  much of a kind falls in each tone).
- **Boulders.** `tools/art32/rocks32.py --outlines DIR`, `rock_model.py DIR`,
  `tools/art32/rocks32.py`. Each rock keeps the outline it stands and blocks in.
- **Water.** `water_light.py` works out the sun's net of light on the bed and
  the lean of small waves, 16 pictures that loop, for `seasonal_ground` and
  `water_surface`.

Lessons: the middle tone needs about two thirds of the pixels or the ground is
restless behind people; grass wants hazy light and blades lit by height, or
their shadows streak the meadow; keep the ground's own bumps low and let what
lies on it do the talking.

## The mini-game screens

`mini_bake.py` bakes what the camp games, fishing, the ski hill, the rescue
lower and the slackline are drawn with:

    python tools/blender/mini_bake.py              # all of it, about two minutes
    python tools/blender/mini_bake.py mule_2 packs # just these

| File | What it models |
| --- | --- |
| `pixel_scene.py` | The stage they all stand on: a `Scene` with a flat camera at so many pixels to the metre, one ramp of colours to a material, and `shot()`, which gives the picture back in flat tones |
| `mini_yards.py`, `mini_woods.py`, `mini_games.py` | The volleyball and ultimate courts, the corral, the woods behind them, net, posts, ball, disc |
| `mini_mules.py` | The five mules, the side packs and each kind of cargo |
| `mini_fishing.py` | The reach on the casting card, the water in the reel, the trout |
| `mini_ski.py` | The hill, the groomed run, the chairlift |
| `mini_rescue.py` | The ledge, flakes and talus, in greys that take the wall's own rock colours |
| `slack_woods.py` | The slackline's conifer boughs, and the relief of the bark that `slack_trunk.gdshader` wraps round its trunks |

The pictures go to `assets/minigames/` (the boughs to `assets/sprites/slackline/`),
baked in midday light from the upper left; `MiniArt.baked(name, palette)` puts
them in the light of the hour. The slackline's sun is on the right, so its
boughs and bark are lit from there. `MiniArt.texture` shows a picture at half
its size, so a region of one is given in menu units, not in pixels.
`bark.png` is data, not a picture, and needs its mipmaps.

## People and animals

See [people/README.md](people/README.md). `bikes/` seats the same people on a bike:
`rider.py` says how to bake them.
