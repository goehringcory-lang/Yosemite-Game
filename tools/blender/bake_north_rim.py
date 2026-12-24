"""Bakes what falls away below the north rim: the Valley's north wall from
above, El Capitan to Washington Column, with the woods, the meadows and the
Merced at its foot, and the sheer walls beside the Upper Falls trail. What it
shows, and how it is tied to the maps, is tools/art32/walls32/north_rim.py's;
here the rock is modelled and lit in Blender like the other formations
(bake_formations.py), and the Lost Arrow stands clear of the wall and throws
its shadow on it.

  python tools/blender/bake_north_rim.py [--out DIR] [--renders DIR [--again]]
  godot --headless --path . --import

Writes assets/sprites/north_rim/{eagle_peak,yosemite_point,north_dome}_drop.png
and falls_trail_walls.png, their winter ones in seasons/ and their light maps.
The Python is bake_formations.py's.
"""

import argparse
import math
import os
import tempfile

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

import bake_formations as B
import calm
import elevation as EV
import formation_pixels as pixels
import formation_shape as shape
import normals
import north_rim as NR

# the picture looks down on the wall: how steeply, and its px a metre up the
# picture (NR's) and toward us (ours: enough for the buttresses to stand out)
PITCH = math.atan2(NR.NORTH, NR.DOWN)
FINE = math.hypot(NR.NORTH, NR.DOWN)
PROUD = 0.6
FADE = tuple(NR.AIR_MOST * k / 6 for k in range(7))  # a mile of summer air down to the floor
FAR_ROCK = B.Rock(big=1500, tall=1.3, lean=0.26, dip=0.10, proud=4.0, small=240, small_tall=1.2, small_lean=0.14, corners=0.9, roofs=0.5, joints=0.5,
                  gold=0.10, streaks=0.5, broken=0.6)
SHEER = B.Rock(big=5200, tall=3.6, small=700, small_tall=2.8, corners=0.8, roofs=0.7, joints=0.8, gold=0.16, streaks=0.9, broken=0.45)


def deep(v):
    """Which step of FADE lies before each pixel."""
    return np.round(np.clip((2060.0 - v.z) / 840.0, 0, 1) ** 1.15 * 6)


def land_cover(v):
    """What grows there: WorldCover's class for each pixel."""
    import geo
    cov = geo.cover(*NR.BOX)
    r = np.clip(((NR.BOX[3] - v.n) / 10).astype(int), 0, cov.shape[0] - 1)
    return cov[r, np.clip(((v.e - NR.BOX[0]) / 10).astype(int), 0, cov.shape[1] - 1)]


def turned(v, across):
    """[v], seen from above, in the picture's own right, up and toward us, in
    px. [across]: its px a metre across."""
    c, s = math.cos(PITCH), math.sin(PITCH)
    nx, ny, nz = v.nx / across, (c * v.ny - s * v.nz) / FINE, (s * v.ny + c * v.nz) / PROUD
    ln = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-9
    toward = PROUD * (s * v.z - c * (v.n - NR.BOX[1]))
    f = np.float32
    return EV.View(v.hit, v.e, v.n, v.z, (3000 + toward.max() - toward).astype(f), (nx / ln).astype(f), (ny / ln).astype(f), (nz / ln).astype(f),
                   v.slope, v.eye_z, v.scale_v)


class Floor:
    """The Valley floor in the picture: its woods, meadows and river."""

    def __init__(self, land, v, seed):
        H, W = v.z.shape
        kind = land_cover(v)
        self.flat = (v.z < NR.FLOOR + 12) & (v.slope < 16)
        woods = (kind == 10) & (v.slope < 50)
        self.bed = calm.tidy(ndi.gaussian_filter((woods | self.flat).astype(np.float32), 2.0) > 0.5, 60) & (v.slope < 52)
        self.meadow = calm.tidy(ndi.gaussian_filter((self.flat & ~woods).astype(np.float32), 3.0) > 0.5, 120)
        self.wet = np.where(self.flat, land.river(v.e.astype(np.float64), v.n.astype(np.float64)), -99.0)
        self.patch = calm.fold(W, H, 60, 16, seed + 2)
        self.woods = np.clip(ndi.gaussian_filter(woods.astype(np.float32), 3.0), 0, 1)
        self.woods[ndi.binary_dilation(self.wet > -9, iterations=2)] = 0
        self.river = self.wet > -3

    def lay(self, pic):
        lt = pic.light
        on = lt.stone
        bed, meadow = self.bed & on, self.meadow & on
        pic.dye(bed, "duff")
        pic.dye(meadow, "meadow")
        pic.tone[meadow] = np.where(lt.shade, 2, 4 + np.clip((self.patch * 4.4).astype(int), 0, 4))[meadow]
        banks = (self.wet > -9) & self.flat & on
        pic.dye(banks, "river")
        tone = np.where(self.river, np.where(self.patch > 0.55, 2, 4), 8)
        tone = np.where(self.river & (ndi.gaussian_filter(self.wet, 1.0) < 1.5), 6, tone)
        pic.tone[banks] = tone[banks]


def arrow_into(z, small, x0, y0):
    """Stands the Lost Arrow Spire (NR.ARROW_*) out in front of the wall [z],
    its top at column [x0], row [y0]: shoulders, not a church steeple, broken
    across by its joints, a flat face to the sun and one away from it. Gives
    its pixels; [small] takes its planes."""
    H, W = z.shape
    rng = np.random.default_rng(NR.SEED + 50)
    ys = np.arange(NR.ARROW_TALL + 30)
    ragged = np.repeat(rng.uniform(-1.4, 1.4, len(ys) // 9 + 2), 9)[:len(ys)]
    west, east = np.interp(ys, *zip(*NR.ARROW_WEST)) + ragged, np.interp(ys, *zip(*NR.ARROW_EAST)) + np.roll(ragged, 5)
    mid = x0 + ys * 0.05
    corner = mid + east * np.interp(ys, (0, 60, 176), (-0.05, 0.25, 0.10)) + np.roll(ragged, 13) * 1.5
    cols = np.arange(W)
    body = np.zeros((H, W), bool)
    n, base = int(small.max()) + 1, np.inf
    foot = z[min(H - 1, y0 + NR.ARROW_TALL), int(x0)]
    for y in ys:
        r = y0 + y
        if not 0 <= r < H:
            continue
        on = (cols >= round(mid[y] - west[y])) & (cols <= round(mid[y] + east[y])) & (y >= np.maximum(0, (cols - x0 + 5) * 0.55))
        on &= y <= NR.ARROW_TALL - 14 + (cols - x0) * 0.36 + ragged[y] * 2
        off = cols - corner[y]
        face = np.where(off < 0, 0.55 * off, -1.5 * off)
        bump = sum(1.5 * (y > at) for at, _a, _b, ledge in NR.ARROW_JOINTS if ledge)
        base = min(base, foot + 26)
        z[r, on] = np.maximum(base + bump + face, z[r] + 3)[on]
        block = sum(int(y > at + (off / 10.0 if side == 0 else -off / 8.0).mean()) for side, (at, *_r) in enumerate(NR.ARROW_JOINTS))
        small[r, on] = (n + block * 2 + (off > 0))[on]
        body[r] = on
    return body


def above_job(land, rim, solid):
    """The whole wall and the floor below it."""
    v = NR.from_above(land, rim)
    H, W = v.z.shape
    across = float(1.0 / np.median(np.gradient(land.e)))
    keep = ndi.binary_dilation(solid, iterations=30)
    floor = Floor(land, v, NR.SEED)
    c, s = math.cos(PITCH), math.sin(PITCH)
    x, y, t = B.SUN
    job = B.Job("north_rim", "", keep, v, 1.0, 1.0, np.full(W, 1e6), FAR_ROCK, NR.SEED, None, (), woods=floor.woods, tree=9.5, far=deep(v), fade=FADE,
                sun=(x, c * y - s * t, s * y + c * t), seen=turned(v, across), talus=False)
    return job, floor


def sheer_job(land, rim, c0, c1, r1, front):
    """The wall beside the falls trail, straight on."""
    v = NR.face_on(land, rim, c0, c1, NR.TOP, r1)
    H, W = v.z.shape
    drop = np.zeros((H, W), bool)
    walls = NR.drop_of("falls_trail_walls")
    a, b = 1792 - NR.TOP, NR.TRAIL_AT - c0
    n = min(H - a, walls.shape[0])
    drop[a:a + n, b:b + walls.shape[1]] = walls[:n]
    drop[:front.shape[0]] |= front
    keep = ndi.binary_dilation(drop, iterations=30)
    m_px = float(np.median(np.gradient(land.e)))
    down = float(np.median(np.abs(np.diff(v.z[a:, ::50], axis=0))))
    woods = ((land_cover(v) == 10) & (v.slope < 50)).astype(np.float32)
    return B.Job("falls_trail_walls", "", keep, v, m_px, max(1.0, m_px / max(down, 0.1)), np.full(W, 1e6), SHEER, NR.SEED + 9, None, (), woods=woods,
                 tree=12.0, far=deep(v), fade=FADE, talus=False)


def light_of(job, renders, again):
    """The job's renders, kept in [renders]."""
    kept = os.path.join(renders, job.name + ".npz") if renders else ""
    if again and kept and os.path.exists(kept):
        return dict(np.load(kept))
    with tempfile.TemporaryDirectory() as folder:
        a = B.model_of(job, folder)
    if kept:
        os.makedirs(renders, exist_ok=True)
        np.savez(kept, **a)
    return a


def three(job, a, floor=None, spire=None):
    """Summer and winter without their alpha, and the light map."""
    pic = B.picture(job, a)
    if floor:
        floor.lay(pic)
    if spire is not None:
        pic.dye(spire, "gold")
    summer = pic.summer(job.yellow)[..., :3]
    up = shape.normals(job.view, job.keep, job.tall, 1.5)[1]
    winter = pic.winter(a["z"], job.yellow, up if floor else None)[..., :3]
    if floor:  # the Merced runs open all winter
        open_ = floor.river & pic.light.stone
        winter[open_] = summer[open_]
    return [summer, winter, pic.tilts(a["z"], shape.normals(job.view, job.keep, job.tall, 2.5)[0])]


def save(img, solid, name, out, folder="", tail=""):
    a = np.dstack([img[..., :3], np.where(solid, 255, 0).astype(np.uint8)])
    a[~solid] = 0
    if folder == "normals":
        path = os.path.join(out, "normals", tail + name + ".png") if out else normals.normal_path(os.path.join(NR.SPRITES, tail + name + ".png"))
    else:
        path = os.path.join(out or NR.SPRITES, tail + name + ".png")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Image.fromarray(a, "RGBA").save(path, optimize=not out)
    if folder == "normals" and not out:
        normals.write_import(path)
    print("  " + path, flush=True)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--out", default="")
    p.add_argument("--renders", default="", help="keep the renders here")
    p.add_argument("--again", action="store_true", help="only paint, from the renders kept before")
    args = p.parse_args()
    land = NR.Land()
    rim = NR.rims()
    H, W = NR.BOTTOM - NR.TOP, NR.WIDE
    solid = np.zeros((H, W), bool)
    for name, (x0, h) in NR.MAPS.items():
        a = NR.drop_of(name + "_drop")
        solid[:h - NR.TOP, x0:x0 + a.shape[1]] = a[NR.TOP:h]
    # the walls beside the trail stand out in front of the rest
    c0, c1, r1 = NR.TRAIL_AT - 130, NR.TRAIL_AT + NR.TRAIL_SIZE[0] + 130, 1792 + 2000
    rows, x = np.arange(H)[:, None], np.arange(W)[None, :]
    rag = (calm.fold(1, H, 1, 26, NR.SEED + 5) - 0.5) * 34 + (calm.fold(1, H, 1, 7, NR.SEED + 6) - 0.5) * 12
    left, right = NR.TRAIL_AT - 44 - rows * 0.12 + rag, NR.TRAIL_AT + NR.TRAIL_SIZE[0] + 44 + rows * 0.12 + rag
    front = (x > left) & (x < right)
    front[:, :c0] = front[:, c1:] = False

    far, floor = above_job(land, rim, solid)
    spire = []

    def stand(z, small):
        spire.append(arrow_into(z, small, NR.ARROW_AT[0], NR.ARROW_AT[1] - NR.TOP))
    far.edit = stand
    wall = light_of(far, args.renders, args.again)
    if not spire:
        stand(wall["z"].copy(), wall["small"].copy())
    near = sheer_job(land, rim, c0, c1, r1, front[:, c0:c1])
    wall = three(far, wall, floor, spire[0])
    sheer = three(near, light_of(near, args.renders, args.again))
    for i, (img, part) in enumerate(zip(wall, sheer)):
        on = front[:, c0:c1]
        img[:, c0:c1][on] = part[:H][on]
        if i < 2:
            for side, f in ((x > right - 3) & front, 0.74), ((x < left + 2) & front, 1.12), ((x >= right) & (x < right + 7), 0.82):
                img[side] = np.clip(np.round(img[side] * f), 0, 255).astype(np.uint8)
    trail = NR.drop_of("falls_trail_walls")
    for i, tail in enumerate(("", "seasons/", "")):
        kind, end = ("normals" if i == 2 else ""), ("_snow" if i == 1 else "")
        for name, (x0, h) in NR.MAPS.items():
            on = NR.drop_of(name + "_drop")
            img = np.zeros((*on.shape, 3), np.uint8)
            img[NR.TOP:h] = wall[i][:h - NR.TOP, x0:x0 + on.shape[1], :3]
            if i < 2:
                NR.lip(img, on, NR.SEED + x0, i == 1)
            else:  # the lip is broken every way
                img[on & (ndi.distance_transform_edt(np.pad(on, ((1, 0), (0, 0))))[1:] < 12)] = (128, 128, 255)
                save(img, on, name + "_drop_snow", args.out, kind, "seasons/")
            save(img, on, name + "_drop" + end, args.out, kind, tail)
        img = np.zeros((*trail.shape, 3), np.uint8)
        part = sheer[i][1792 - NR.TOP:, NR.TRAIL_AT - c0:NR.TRAIL_AT - c0 + NR.TRAIL_SIZE[0], :3]
        img[:len(part)] = part
        if i == 2:
            save(img, trail, "falls_trail_walls_snow", args.out, kind, "seasons/")
        save(img, trail, "falls_trail_walls" + end, args.out, kind, tail)


if __name__ == "__main__":
    main()
