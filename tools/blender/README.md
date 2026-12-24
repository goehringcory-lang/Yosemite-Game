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

Rooms, furniture, the cave and the inside of the cabin: [rooms/README.md](rooms/README.md).
