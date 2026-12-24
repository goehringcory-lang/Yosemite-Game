# Buildings, tents and camps, built in Blender

Every building, tent and camp structure in the park (outside) is modelled,
lit in Blender and turned into the game's pixel art here: one art pixel is one
game pixel, flat tones from the game's own colour ramps, no smooth shading.

    python3 -m venv /tmp/bv && /tmp/bv/bin/pip install bpy numpy pillow
    /tmp/bv/bin/python tools/blender/buildings/paint.py buildings/post_office
    /tmp/bv/bin/python tools/blender/buildings/paint.py 'may_lake/*' --jobs 4 --out /tmp/look

With no name it paints all of them (about 40 minutes on 4 cores). Without
`--out` it writes into `assets/sprites`. `DRAFT=1` is quicker and rougher and
leaves the snow out, for looking. `--snow` paints only the pictures under
snow. Afterwards:

    python3 tools/normals/normals.py FILE ...     # only files that had a normal map
    godot --headless --path . --import

Don't run `tools/art32/buildings32/paint.py`, `structures.py` or
`dev_house_snow.py` over these pictures: that puts the old flat ones back.
Their *specs* are still what says where each door, window and sign goes, so a
building's layout is changed there, and its look here.

## How it works

| file | what it does |
|---|---|
| `solid.py` | `Solid`, a canvas that keeps shapes instead of pixels. A shape is placed by where it shows in the picture (x, y in game pixels) and `p`, how far it stands out toward you. |
| `parts.py` | The painters' parts (roofs, logs, stone, windows, doors, porches, signs) as shapes, with the same names and arguments. `install()` swaps them in. |
| `own.py`, `odd.py` | Buildings with a shape of their own (Ahwahnee, LeConte Lodge, chapel), and the ruins, mines, stairs and stages. |
| `home.py` | Your cabin in all its stages, porch, chimney, kitchen and gear tent. `scripts/story/cabin.gd` puts the pieces together. |
| `homestead_yard.py` | The things in the yard and on the porch, one function each. `CampPiece` and `CabinPiece` draw them. |
| `camp.py` | The meadow tent and the El Portal dev house. |
| `light.py` | The scene: straight-on camera 17 degrees down, one sun from the upper left, a sky brighter overhead. Two renders: light only, and which ramp and tone each thing has. |
| `pixels.py` | One thing per game pixel, its tone moved by the light and cut into half steps, lone pixels tidied, a thin dark line round the whole. Also the night glow. |

- Letters, glass and other things that have to be exact are still painted
  pixel by pixel (`cv.R`). They become thin cards that cast and take shadow.
- `cv.mark` is weathering: it moves the tone of whatever is in front.
- Snow is extra geometry, used only for the `seasons/*_snow.png` picture. It
  takes away what `cv.summer` marks (window box flowers), and stays behind the
  words on a sign (`cv.clear`, which `letters` fills in).
- Keep each picture's size: scenes, doors, collision and glows depend on it.

## Not here, on purpose

Wahhoga's roundhouse and the Wilson cabin, the Indian Village's bark houses
and granaries: their looks wait on tribal review.

`tools/blender/props/` paints the stables' corral, name boards, bridges, the
ski lift, Camp 4's small tents, and Sunrise's stone stair and spring box.
`YardPlant` draws the homestead's apple tree, redbud and lily bed.
