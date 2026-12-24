# Climbing walls modelled in Blender

Blender does the behind-the-scenes work; the game still shows 32px pixel art.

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

# Ground, boulders and water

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
