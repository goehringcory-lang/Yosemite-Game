# Climbing walls modelled in Blender (sample: Nutcracker)

Blender does the behind-the-scenes work; the game still shows 32px pixel art.

1. `climb_wall_model.py` builds one pitch in Blender at 1 cm = 1 picture pixel:
   granite blocks cut by mostly vertical joints, each block a plane leaning its
   own way, exfoliation shells, and loose flakes standing off the face, with
   Blender's Clouds and Voronoi textures for the grain. One sun from the upper
   left (the game's light) and a soft sky; Cycles renders it orthographically.
   The hold grid in the middle is kept low relief so holds stay easy to read.
2. `climb_wall_pixels.py` turns the render into ClimbWall tone numbers: cast
   shadows get two dark tones, the lit planes are cut into eight flat tones,
   lone pixels are cleaned up and lit lips added under shadows.
3. `ClimbWall._baked_face()` loads `assets/climb/blender/<route>_<pitch>.png`
   when it exists and is the pitch's size, in place of the noise face, mottle,
   planes, shells and joints. Streaks, lichen, the arete, flakes from the route's
   deco, ledges, cracks and holds are still drawn by the game on top, and the
   rock's ramp for the hour colours it, so one bake works at any time of day.

Bake a route: `pip install bpy` (Blender 5.x as a Python module), then
`BPY=/path/to/python-with-bpy tools/blender/bake_route.sh nutcracker 5`, then
`godot --headless --path . --import` and commit the `.png.import` files.

Known limits of the sample: the bake is always lit from the upper left (the
painted face turns its light for a morning sun from the right); roof pitches
(`paint_roof`) and snow/ice are not baked.
