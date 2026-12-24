# People and animals modelled in Blender

Blender models and lights them; what the game shows is still 32px pixel art, in
the people palette, one art pixel to one game pixel.

## Setup

    python -m venv /tmp/bl && /tmp/bl/bin/pip install bpy numpy scipy pillow
    pip download anny==0.6.2 --no-deps -d /tmp/mh && unzip -q /tmp/mh/anny*.whl -d /tmp/mh
    export MAKEHUMAN=/tmp/mh/anny/data/mpfb2

The bodies and heads start from MakeHuman's base mesh and its targets, which
are CC0 (public domain); the `anny` wheel is only a handy copy of them. None of
that data is in this repository, only the pictures made with it.
`BAKE_TMP` (default /tmp) holds the renders, `BAKE_THREADS` caps the cores.

## How it works

1. `human.py` shapes the base mesh (age, build, face), `head.py` adds hair,
   beards, hats, glasses and moods, `clothes.py` the clothes, `scene.py` lights
   it from the upper left with an open sky and renders light, part and depth.
2. `pixels.py` cuts that down to pixels: one part and one flat tone each, no
   lone specks. The picture isn't in color: red is the part (`parts.py`), green
   the tone, blue how near.
3. `PersonBake` (`scripts/player/person_bake.gd`) gives each part its ramp of
   the people palette from someone's look (`tools/npcgen/looks.gd`), and lays
   layers over each other by which is nearer.

**Portraits of the cast** are baked whole, each with a face of their own from
`cast.py`. **The player's** is put together in the game from the layers in
`assets/sprites/player_kit/portrait/`, so every choice in the character creator
and the closet works.

**Walking sheets** (everyone's, and the player's in the game) are put together
by `FigurePainter32` from `assets/sprites/player_kit/figure/`: tops and legs in
every pose (`body.py`; the joints are in POSES), and the heads, hats and packs
that ride on them (`heads.py`). What someone holds is painted over by code.

## Baking

    # one process a core with SHARE; about 45 minutes for everyone on 4 cores
    LOOKS_OUT=/tmp/people/looks.json godot --headless --path . res://tools/blender/people/dump_looks.tscn
    SHARE=0/3 /tmp/bl/bin/python tools/blender/people/bake.py faces /tmp/people/looks.json /tmp/people/faces [ids]
    export FACES_DIR=/tmp/people/faces
    godot --headless --path . -s res://tools/npcgen/portraits.gd
    godot --headless --path . -s res://tools/npcgen/backpacking_art.gd
    godot --headless --path . res://tools/people/paint_passers.tscn

    # the layers, then everyone's sheets
    /tmp/bl/bin/python tools/blender/people/bake.py kit assets/sprites/player_kit/portrait [names]
    /tmp/bl/bin/python tools/blender/people/bake.py sheets assets/sprites/player_kit/figure [names]
    godot --headless --path . --import
    godot --headless --path . -s res://tools/npcgen/npcgen.gd
    godot --headless --path . -s res://tools/art32/camp_life_people.gd

Whoever isn't in FACES_DIR keeps the portrait they have, so one person can be
baked alone. After sheets: `tools/normals/normals.py` on the changed ones that
have normal maps, then `--import`. A new face goes in `cast.py`; without one, a
person gets a face made from their name.

The people whose looks passed tribal review (`Portraits.REVIEWED`) are never
repainted by these tools.

## Animals

`tools/wildlife/animals` draws each animal as a few shapes; `light.py` there
raises them into a rounded, furred surface and lights it in Blender. Run
`tools/wildlife/animals/build.py [sheet]` with the same Python.
