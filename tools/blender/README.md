# Rock modelled in Blender

Blender does the behind-the-scenes work; the game still shows 32px pixel art.

- [Climbing walls](#climbing-walls)
- [Formations](#formations): the cliffs, peaks, domes, rims and skylines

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

To bake (a Python with `pip install bpy numpy pillow`; about 10 s a pitch):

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
`tools/seams/wall_skies.py` notes the walls'.
