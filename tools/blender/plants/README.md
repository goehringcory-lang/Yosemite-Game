# Trees and plants grown in Blender

Each tree, shrub, fern, wildflower, log and bit of ground litter is a small 3D model, lit in
Blender and cut down to the game's 32px pixel art. The game only sees the PNGs.

    pip install bpy numpy scipy pillow                      # a venv; no Blender app needed
    python tools/blender/plants/bake.py                     # all 338, in place (4 min on 4 cores)
    python tools/blender/plants/bake.py --out /tmp/look tree_aspen_a plant_lupine:summer
    python tools/blender/plants/bake.py --list

Then rerun `tools/normals/normals.py` on the changed pictures that have a
normal map, import with Godot, and run `hidden_spots_test`, `snag_sweep_test`,
`prop_feet_test` and `wind_test`. If a fuller crown now hides a sign or a find,
`tools/flora/clear_spots` moves it out.

| File | What it does |
| --- | --- |
| `species.py` | `KINDS`: every plant's size, foot, seasons and shape. Start here to change one. |
| `grow.py` | The growing: bark, trunks, pines, firs, cedars, sequoias, broadleaf crowns, herbs. |
| `mesh.py` | Triangles: tubes, leaves, tufts. |
| `scene.py` | The Blender scene: sun from the upper left, a camera looking a little down, three renders at 3x. |
| `barrels.py` | The Curry and Yosemite Village flower barrels in fall and winter, on the props bake's barrel (`../props`). |
| `pixels.py` | Render to pixel art: one material a pixel, flat tones from the game's ramps, no lone pixels, plum outline, snow. |

- One unit is 2 picture pixels, z is up and the foot is at 0, so size and foot
  stay where the scenes and their collision expect them.
- A plant's seasons share one random seed, so its limbs stay put as it turns.
- Colours come from `tools/art32/trees32/`, never from the render.
- The Guardian's yard (`homestead/yard/`) is worn by `scripts/story/yard_plant.gd`;
  the apple tree has a second set with its fruit picked, from the same seed.
- Snow lies where the render from straight above can see.
- The Clothespin Tree's gap is cut clean through (material `void`), because you
  can walk between its two legs.
- The black oak strip `tree_oak_seasons.png` is put together from
  `tree_black_oak_c`'s four seasons.
