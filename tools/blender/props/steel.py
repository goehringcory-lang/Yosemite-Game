#!/usr/bin/env python3
"""A sheet of weathering steel, for the cut plates of the trail signs.

TrailSignArt (scripts/world/trail_sign_art.gd) lays a piece of it behind each
sign's letters. After baking it, import, then rebake the signs:

    python tools/blender/props/steel.py
    godot --headless --path . --script tools/signs/bake_trail_signs.gd
"""
from __future__ import annotations

import os
import sys

sys.path[:] = [os.path.dirname(os.path.abspath(__file__))] + [p for p in sys.path if "/bpy/" not in p.replace(os.sep, "/")]
import studio as st  # noqa: E402

W, H = 128, 64
OUT = "assets/sprites/clutter/rust_steel.png"

if __name__ == "__main__":
    st.fresh(5)
    steel = st.Mat("rust", "rusty", gain=.8, scale=.8)
    st.sheet(lambda u, v: (-4 + (W + 8) * u, .5 * st.math.sin(u * 23 + v * 5), -4 + (H + 8) * v), 60, 30, steel, 0)
    for i in range(46):                 # where water has stood and run
        x, z = st.rnd(i, 1) * W, 8 + st.rnd(i, 2) * (H - 8)
        n = 3 + 9 * st.rnd(i, 3)
        st.tube([(x, -.5, z), (x + .6, -.6, z - n / 2), (x + .3, -.5, z - n)], [1.1, .8, .5], st.Mat("rust", "rusty", gain=.55 if i % 3 else 1.2, edge=False), 6)
    pic = st.picture(W, H, outline=False, depth=.2, cuts=(.1, .24, .46, .74, 1.2))
    # the letters are pale, so the steel stays in its three darker tones
    pic.a[pic.a[..., 0] > 0x7c] = st.rgba("rust", 3)
    pic.a[pic.a[..., 0] < 0x4a] = st.rgba("rust", 1)
    pic.image().save(os.path.join(st.ROOT, OUT))
