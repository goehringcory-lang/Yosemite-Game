"""The props' studio (../props/studio.py), set up for the river: things lying
flat on the water, seen from as high as the game draws its ground."""
from __future__ import annotations

import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "props"))
import bpy  # noqa: E402
import studio  # noqa: E402
from mathutils import Vector  # noqa: E402

ROOT = studio.ROOT
SPRITES = os.path.join(ROOT, "assets", "sprites", "raft")
## Depth on the ground is drawn this much shorter (RaftBody.FLAT).
FLAT = 0.86
## Upper left and a little behind, so what lies on the river has its near side
## in the shade, as the banks and boulders have.
SUN = (-0.62, 0.2, 0.86)
## For what stands on the beach: more from the front, as the props have it.
ASHORE = (-0.7, -0.3, 0.82)
BACK = 0.8
SHADOW = (24, 30, 56, 78)

_setup, _render = studio._setup, studio._render
_sun = [None]
## The passes of the picture last made: which thing each pixel shows and where
## in the model it is.
seen: dict = {}


def _set_sun(*a):
    _setup(*a)
    if _sun[0] is None:
        return
    bpy.data.objects["sun"].rotation_euler = Vector(_sun[0]).to_track_quat("Z", "Y").to_euler()
    # light thrown back up off the water, on the sides the sun misses
    back = bpy.data.objects.new("back", bpy.data.lights.new("back", "SUN"))
    back.data.energy = BACK
    back.data.use_shadow = False
    back.rotation_euler = Vector((0.45, -0.8, 0.16)).to_track_quat("Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(back)


def _keep(w, h, depth, samples):
    out = _render(w, h, depth, samples)
    seen.update(w=w, h=h, depth=depth, mat=out[1], thing=out[2], far=out[3])
    return out


studio._setup, studio._render = _set_sun, _keep


def picture(w, h, sun=SUN, depth=FLAT, **kw):
    """studio.picture() with the sun where the river has it."""
    _sun[0] = sun
    try:
        return studio.picture(w, h, depth=depth, **kw)
    finally:
        _sun[0] = None


def ground():
    """Where each pixel of the last picture is in the model, seen from above:
    x, y and z (in game px), and which of S.mats it shows (0 for none)."""
    w, h, depth, ss = seen["w"], seen["h"], seen["depth"], studio.SS
    pitch = math.asin(depth)
    look = np.array((0, math.cos(pitch), -math.sin(pitch)))
    up = np.array((0, math.sin(pitch), math.cos(pitch)))
    cam = np.array((w / 2, 0, 0)) + up * (h / 2) - look * 4000
    far = seen["far"].reshape(h, ss, w, ss).transpose(0, 2, 1, 3).reshape(h, w, ss * ss)
    mat = seen["mat"].reshape(h, ss, w, ss).transpose(0, 2, 1, 3).reshape(h, w, ss * ss)
    far = np.where(mat > 0, far, 1e9)
    k = far.argmin(-1)[..., None]
    d = np.take_along_axis(far, k, -1)[..., 0]
    m = np.take_along_axis(mat, k, -1)[..., 0]
    sx = np.arange(w)[None, :] + 0.5 - w / 2
    sy = h / 2 - (np.arange(h)[:, None] + 0.5)
    x = cam[0] + sx + 0 * sy
    y = cam[1] + sy * up[1] + d * look[1] + 0 * sx
    z = (cam[2] + sy * up[2] + d * look[2] + 0 * sx) * math.sqrt(1 - depth * depth)
    return x, y, z, m


def shade(a, steps=((2, 1), (3, 2), (4, 2), (5, 3))):
    """Its shadow in the water, down and to the right, under what's drawn."""
    body = a[..., 3] > 0
    under = np.zeros(body.shape, bool)
    for dy, dx in steps:
        under[dy:, dx:] |= body[:-dy, :-dx]
    a[under & ~body] = SHADOW
    return a
