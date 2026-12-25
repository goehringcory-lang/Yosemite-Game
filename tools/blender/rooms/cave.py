"""The Guardian's cave in Blender: the talus blocks of tools/hubs/cave_room.py,
each where it lies there, as real stones heaped on one another round a floor of
trodden sand, with the daylight that comes in at the gap and down the chimney."""
from __future__ import annotations

import os
import sys

import numpy as np

import shell
from solid import ROOT, kit, mat

sys.path.insert(0, os.path.join(ROOT, "tools", "hubs"))
import cave_room as C  # noqa: E402

W, H, FLOOR_Y = C.W, C.H, C.FLOOR_Y


def boulder(cv, cx, cy, rx, ry, sd, far=0.0):
    """One fallen block. far (0..1) sinks it into the dark at the back."""
    c = C.lerp(C.ROCKS[int(C.hash2(sd, 1, 3) * len(C.ROCKS))], C.GAP, far * 0.45)
    c = C.lerp(c, (190, 184, 178), 0.12)
    wall = cy < FLOOR_Y - 6

    def build(p):
        rng = np.random.default_rng(sd * 7 + 1)
        # the nearer blocks, drawn last, lie over the ones behind
        x, y, z = p.point(cx, cy, (cy * 0.16 if wall else ry * 0.62))
        n0 = len(p.m.fs)
        keep, p.m.rng = p.m.rng, rng
        p.m.ball(x, y, z, rx * 1.06, mat(c, "slab", 0 if wall else 0.33), rx * 0.62, ry * 1.08, lump=0.085, sq=0.78, seg=11)
        p.m.rng = keep
        p.m.fs[n0:] = [False] * (len(p.m.fs) - n0)
    cv.solids.append(["wall" if wall else "floor", 0, 0, build, 0, 0.0])


def picture():
    cv = shell.Room(W, H)
    cv.rect(0, 0, W, H, "G3")
    cv.a[..., 3] = shell.BUILT

    def ground(p):
        a = kit.noise(256, 256, 30, 7) - 0.5
        p.slab(-4, W + 4, 0, FLOOR_Y, -14, mat(C.GAP), ch=0) if p.zone == "wall" else shell._sheet(p, 0, FLOOR_Y - 2, W, H - FLOOR_Y + 2, mat(C.SAND, "slab"), lambda x, r: 3.4 * float(a[int(r * 0.8) % 256, int(x * 0.5) % 256]), 6)
    cv.solids += [["wall", 0, 0, ground, 0, 0.0], ["floor", 0, 0, ground, FLOOR_Y, 0.0]]
    old, C.boulder = C.boulder, boulder
    # the same heaps, laid by the same numbers
    C.talus(cv, 0, 6, W, FLOOR_Y - 40, 46, 11, far=1.0)
    C.talus(cv, 0, FLOOR_Y - 34, W, 22, 28, 23)
    for x, sd in ((-6, 31), (W - 14, 37)):
        C.talus(cv, x, FLOOR_Y, 18, H - FLOOR_Y, 20, sd)
    C.talus(cv, 0, H - 16, W, 16, 20, 43, skip=(428, 532))
    cv.rect(452, H - 32, 56, 32, (239, 226, 184))
    cv.rect(452, H - 32, 56, 6, (214, 196, 148))
    cv.still[H - 32:, 452:508] = True
    boulder(cv, 430, H - 16, 26, 20, 51)
    boulder(cv, 530, H - 16, 26, 20, 57)
    C.boulder = old

    def pebbles(p):
        for k in range(46):
            x, y = 60 + int(C.hash2(k, 1, 5) * (W - 120)), FLOOR_Y + 26 + int(C.hash2(k, 2, 5) * (H - FLOOR_Y - 80))
            if 430 < x < 530:
                continue
            for q in range(1 + int(C.hash2(k, 3, 5) * 3)):
                a, b, c = p.point(x + q * 8, y + int(C.hash2(k, q, 6) * 6), 1)
                p.m.ball(a, b, c, 3.2 + 1.4 * C.hash2(q, k, 8), mat((128, 120, 116), "slab"), 2, 1.9, lump=0.12, seg=9)
    cv.solids.append(["floor", 0, 0, pebbles, FLOOR_Y, 0.0])
    shell.light_room(cv, FLOOR_Y, "guardian_cave", walls=False)
    # the light is cave_room.py's: shade at the walls, the worn path, the gap
    # and the chimney
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    edge = np.minimum(np.minimum(xx - 32, W - 32 - xx), np.minimum(yy - FLOOR_Y, H - 32 - yy)) + (kit.noise(H, W, 26, 41) - 0.5) * 34
    d = np.where(yy < FLOOR_Y - 20, 0.0, np.where(edge < 10, -1.0, np.where(edge < 30, -0.67, np.where(edge < 58, -0.34, 0.0))))
    d = np.where(np.all(cv.a[..., :3] == np.array(C.SAND, np.uint8), axis=-1), d, 0.0)
    path = np.abs(xx - W / 2 + 10 * np.sin(yy * 0.02)) < 44 + 10 * np.sin(yy * 0.05)
    d += np.where(path & (yy > FLOOR_Y + 40), 0.34, 0.0)
    reach = np.clip((yy - (H - 172)) / 140, 0, 1)
    d += np.where((yy < H - 32) & (np.abs(xx - W / 2) < 26 + reach * 58), 1.1 * reach, 0.0)
    d += np.where((yy < FLOOR_Y + 84) & (np.abs(xx - W / 2) < 13 + yy * 0.14), 0.67, 0.0)
    d += 1.2 * kit.radial(H, W, W / 2, FLOOR_Y + 84, 78, 26)
    cv.tone(d)
    return cv
