# Props, vehicles, bridges and icons, modelled in Blender

Every outdoor prop, sign, campfire, tent, vehicle, boat and bridge picture is a
small 3D model here. Blender works out the light; the picture stays pixel art in
the game's own colours. Climbing walls have their own bake (`../README.md`).

    python3.13 -m venv v && v/bin/pip install bpy numpy pillow scipy OpenEXR

    v/bin/python tools/blender/props/bake.py                     # everything, about 7 minutes on 4 cores
    v/bin/python tools/blender/props/bake.py bear_box car_3      # names holding these words
    v/bin/python tools/blender/props/bake.py car_ --sheet s.png  # before and after, game untouched
    python3 tools/normals/normals.py FILE...                     # those that have light maps
    godot --headless --path . --import

## How a model becomes pixels (`studio.py`)

- One unit is one game pixel: x right, y away from you, z up, the foot of the
  front at y = 0, z = 0. The camera looks down so that depth shows at `DEPTH`
  of its length (`view={"depth": ...}` changes it: 0.3 for a bus seen from the
  side, 0.74 for parked cars, 0.92 for a bridge deck you walk on).
- A material is a ramp of six tones from `outdoor32/draw.py` (or one of the few
  extra ramps here) and a surface: grain, bark, stone, cloth, metal, leaf.
  Light only picks the tone (`CUTS`), so there are no gradients. A lone pixel
  takes its neighbours' tone. A dark line falls where something stands behind
  something else, and ink goes round the outside.
- `after(f)` paints on the finished picture. Lettering is done that way, with
  the same letters as before, so signs stay sharp.

## The list of props (`kit.py`)

`@prop("folder/name")` puts a function on the list. It gets the room inside the
old drawing's outline and must fill it: size, foot and place stay as they were,
so scenes, collision and shadows still fit. `whole=True` is for pictures that
lie flat or tile. The old drawing is read from git (`SOURCE_REV`), and
see-through ground shadows are carried over from it. Night glows and season
pictures are made from the new picture (`outdoor32/variants.py`).

| File | What |
| --- | --- |
| `camp.py` | chairs, coolers, stoves, clotheslines, tents, fire rings, campfires |
| `goods.py` | tables, benches, bear boxes, crates, barrels, pumps, firewood |
| `poles.py` | hitch rails, fences, gates, lamps, flags, ski rack |
| `boards.py` | name signs, notice boards, kiosks |
| `grounds.py` | hedges, flowerbeds, fountain, pool, rink, headstones, stumps |
| `cars.py` | the 24 parked cars (`FLEET`) |
| `rides.py` | grove shuttle, Camp 4 bus, stagecoach, caboose, helicopter, Model A |
| `spans.py` | footbridges, road and covered bridges, Stoneman Bridge, track, chairlift, canoe, kayak |

The river under Stoneman Bridge, the asphalt between parapets and the view
through the covered bridge's windows are copied from the old pictures, because
they have to match the ground.

## Icons and trail signs

- `icon_light.py` raises each icon's shapes into a relief, lights it, and keeps
  only the light in `tools/icons/native/light.npz`. `tools/icons/icon_set.py`
  then picks palette tones by it, without Blender. Change a drawing, run
  `icon_light.py KEY`, then `icon_set.py`; an icon with no light yet is shaded
  the old way.
- `steel.py` bakes the rusted plate that `TrailSignArt` lays behind the cut
  letters. Import it, then rerun `tools/signs/bake_trail_signs.gd`.

## Left alone

The Indian Village's bark houses, granaries and grinding rock, and the Wahhoga
buildings, wait for tribal review. Bikes, the bike rack and the raft belong to
their mini-games.
