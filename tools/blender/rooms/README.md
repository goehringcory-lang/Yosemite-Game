# Rooms and furniture modelled in Blender

Everything indoors is a Blender model turned into native 32px pixel art, at the
size its picture had before: scenes, collision and offsets do not know.

- `solid.py`: the kit. Shapes are laid out in picture pixels (x right, z up,
  y back into the room; a point shows on row z + y above the foot). Blender
  lights them all as one grey material from the upper left; every pixel is then
  its material's palette colour moved along the ladder by half steps, lone
  pixels cleaned away, with a dark rim round a sprite.
- `seats.py`, `casework.py`, `things.py`: the furniture, and
  `museum_displays.py`: the Yosemite Museum's dioramas. `pieces.py` lists it by
  sprite name. `art/` holds flat things kept as they were painted (flames,
  easel pictures, relief maps).
- `shell.py`: floors and walls. The room painters in `tools/hubs/interiors32`
  and `ahwahnee32` still hold each room's plan. Here they paint on a Canvas that
  listens: boards, logs, stone and timber become shapes, and what hangs on the
  wall keeps its painting but stands out from it. The furniture casts its real
  shadow where the scene stands it.
- `cave.py`: the Guardian's cave. `cabin.py`: the inside of your cabin
  (`scripts/story/cabin_art.gd` holds the same `AT` offsets), and `papers.py`
  the maps, prints, press sheets, shelves and keepsakes in it. A new find with
  an icon in `assets/sprites/finds/` needs its `curio_<id>` baked too.

The Museum's baskets and the Ahwahnee's friezes went through tribal review:
their pictures and colours are left exactly alone.

Daylight shafts, lamp glow and window glass (alpha 250) are still painted by the
old steps, since RoomWindows takes them away again after dark
(`data/park/room_windows.json`). Nothing here should add a second lot.

To bake (a Python with `pip install bpy numpy pillow scipy numba`):

    python tools/blender/rooms/bake.py                   # the furniture, 3 min
    python tools/blender/rooms/bake.py --rooms           # floors and walls, 10 min
    python tools/blender/rooms/bake.py --cabin           # the cabin, 1 min
    python tools/blender/rooms/bake.py --rooms degnans   # just one
    python tools/normals/normals.py --indoors
    godot --headless --path . --import

Move furniture in a scene and that room wants baking again for its shadows.
`tools/hubs/rebuild_interiors.sh` paints the plain pictures first, so bake after
it (it does so itself when `BLENDER_PYTHON` is set).
