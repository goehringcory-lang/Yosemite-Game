#!/usr/bin/env python3
"""The small landmarks scattered through the quieter areas: glacial erratics,
lightning and ghost snags, fallen giants, a spring, an old camp. Drawn at
full size, one art pixel to one game pixel, in the game's granite and wood
colours, flat planes of light from the upper left and a one-pixel ink edge.

    python3 tools/art32/scenery/paint.py          # all of them
    python3 tools/art32/scenery/paint.py NAME...  # just these

Writes assets/sprites/scenery/NAME.png, and for rocks and logs
seasons/NAME_snow.png (the same thing without its grass and flowers, which
SeasonalDressing shows under snow). place.tscn puts them in the world.
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "trees32"))
from kit import value_noise, voronoi  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "..", "assets", "sprites", "scenery")

# dark to light; the first colour of each is its shade, the outline is darker
RAMPS = {
    "granite": "4c4c56 62626b 79797f a29f9d c5beb0 e7dfc7",
    "wood": "4c3222 65412a 865532 ae7939 c1a157 d8c182",
    "bark": "331d1b 4c3222 624435 865532 9a6a40",
    "sequoia": "4a2019 6e2f22 93412a b45a34 cd7a45 dfa066",
    "silver": "3e3d38 62605a 8a857a a89f8f bfb5a3 ddd5c2",
    "char": "17141a 27232a 3b353b 554c4e 776a66",
    "moss": "1f5444 2e7549 51964f 6ca449 8ebf56",
    "leaf": "2e7549 51964f 8ebf56 b9d566",
    "soil": "2c1b1a 45291f 5f3b28 7d5535 9a7247",
    "water": "0b5560 10727c 1d929a 46b4b4 9fdcd6",
    "rust": "4a2318 74361f 9c4f27 bd7335",
    "brass": "5e4318 8f6a20 c08c21 e8c24e",
    "f_yellow": "c08c21 f2c531 ffe46b",
    "f_red": "8c2a22 c8432c e86a44",
}
NAMES = list(RAMPS)
COLS = [np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in RAMPS[n].split()], np.uint8) for n in NAMES]
INK = np.array([38, 30, 40], np.float32)
LIGHT = np.array([-0.55, -0.68, 0.49])
LIGHT /= np.linalg.norm(LIGHT)


class Pic:
    def __init__(self, w: int, h: int, seed: int, winter: bool = False) -> None:
        self.winter = winter
        self.w, self.h = w, h
        self.seed = seed
        self.rng = np.random.default_rng(seed)
        self.mat = np.full((h, w), -1, np.int16)
        self.val = np.zeros((h, w), np.float32)
        self.part = np.zeros((h, w), np.int32)
        self.parts = 0
        yy, xx = np.mgrid[0:h, 0:w]
        self.X, self.Y = xx + 0.5, yy + 0.5

    def put(self, mask: np.ndarray, mat: str, val) -> None:
        if not mask.any():
            return
        self.parts += 1
        self.mat[mask] = NAMES.index(mat)
        self.part[mask] = self.parts
        self.val[mask] = val[mask] if isinstance(val, np.ndarray) else val

    def ellipse(self, cx, cy, rx, ry):
        return ((self.X - cx) / rx) ** 2 + ((self.Y - cy) / ry) ** 2 <= 1.0

    def poly(self, pts):
        inside = np.zeros((self.h, self.w), bool)
        j = len(pts) - 1
        for i in range(len(pts)):
            (xi, yi), (xj, yj) = pts[i], pts[j]
            if yi != yj:
                cross = ((yi > self.Y) != (yj > self.Y)) & (self.X < (xj - xi) * (self.Y - yi) / (yj - yi) + xi)
                inside ^= cross
            j = i
        return inside

    def light(self, nx, ny):
        nz = np.sqrt(np.clip(1.0 - nx * nx - ny * ny, 0.0, 1.0))
        return np.clip(nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2], 0, 1)

    # ------------------------------------------------------------ things

    def rock(self, cx, cy, rx, ry, flat=0.82, facet=18.0, mat="granite", moss=0.0):
        """A boulder sitting with its foot at cy + ry * flat: a lumpy dome
        broken into a few big faces, a darker skirt where it meets ground."""
        ang = np.arctan2((self.Y - cy) / ry, (self.X - cx) / rx)
        r = np.ones_like(ang)
        for k, a in ((3, 0.07), (5, 0.05), (8, 0.025)):
            r += a * np.sin(k * ang + self.rng.uniform(0, 6.28))
        d = np.sqrt(((self.X - cx) / rx) ** 2 + ((self.Y - cy) / ry) ** 2)
        foot = cy + ry * flat
        mask = (d <= r) & (self.Y <= foot)
        idx, edge, rv = voronoi(self.w, self.h, facet, facet * 0.8, int(self.rng.integers(1 << 30)), 0.9)
        sx, sy, n = (np.zeros(idx.max() + 1) for _ in range(3))
        np.add.at(sx, idx[mask], ((self.X - cx) / rx)[mask])
        np.add.at(sy, idx[mask], ((self.Y - cy) / ry)[mask])
        np.add.at(n, idx[mask], 1)
        nx = np.clip(sx / np.maximum(n, 1), -0.9, 0.9)[idx]
        ny = np.clip(sy / np.maximum(n, 1) - 0.25, -0.9, 0.9)[idx]
        v = 0.12 + 0.86 * self.light(nx * 0.85, ny * 0.85) + (rv - 0.5) * 0.14
        v = np.where(self.Y > foot - 5, v - 0.22, v)
        self.put(mask, mat, np.clip(v, 0, 1))
        # the faces that turn from the light show a crack below them
        below = np.zeros_like(mask)
        below[1:] = idx[1:] != idx[:-1]
        crack = mask & below & (rv < 0.35) & (self.Y > cy - ry * 0.3)
        self.val[crack] -= 0.25
        if moss:
            nz = value_noise(self.w, self.h, 9, int(self.rng.integers(1 << 30)))
            top = mask & ((self.Y - cy) / ry < -1 + moss * 2 * nz + 0.15)
            self.put(top, "moss", np.clip(self.val + 0.05, 0, 1))
        return mask

    def limb(self, x0, y0, x1, y1, r0, r1, mat, grain=0.0, twist=0.0):
        """A trunk or branch: a tapering round rod, lit across, with grain
        running along it (twisted round it for a wind-grown snag)."""
        dx, dy = x1 - x0, y1 - y0
        length = math.hypot(dx, dy)
        ux, uy = dx / length, dy / length
        px, py = self.X - x0, self.Y - y0
        t = np.clip((px * ux + py * uy) / length, 0, 1)
        across = px * -uy + py * ux
        r = r0 + (r1 - r0) * t
        along = px * ux + py * uy
        mask = (np.abs(across) <= r) & (along >= -0.5) & (along <= length + 0.5)
        s = np.clip(across / np.maximum(r, 0.5), -1, 1)
        nx, ny = s * -uy, s * ux
        v = 0.1 + 0.9 * self.light(nx * 0.95, ny * 0.95)
        if grain:
            lanes = np.floor((across + twist * along) / 3.0).astype(int)
            runs = np.floor((along + lanes * 7) / 11.0).astype(int)
            h = ((lanes * 92821 + runs * 68917 + self.seed * 31) % 101) / 101.0
            v = v + np.where(h < 0.22, -grain, np.where(h > 0.82, grain * 0.7, 0.0))
        self.put(mask, mat, np.clip(v, 0, 1))
        return mask

    def cut(self, cx, cy, rx, ry, mat="wood", hollow=False):
        """The sawn or broken end of a log, rings and all."""
        m = self.ellipse(cx, cy, rx, ry)
        d = np.sqrt(((self.X - cx) / rx) ** 2 + ((self.Y - cy) / ry) ** 2)
        v = np.where((d * 4).astype(int) % 2 == 0, 0.9, 0.68)
        v = np.where(d > 0.8, 0.15, v)
        self.put(m, mat, v)
        if hollow:
            inner = self.ellipse(cx + 1, cy + 1, rx * 0.55, ry * 0.62)
            self.put(inner, "char", np.where(self.Y > cy + ry * 0.25, 0.35, 0.05))

    def tuft(self, x, y, mat="leaf", n=5, h=7):
        for i in range(n):
            if self.winter:
                # buried, but the same random draws, so nothing else moves
                self.rng.uniform(), self.rng.uniform(), self.rng.uniform()
                continue
            bx = x + (i - n / 2) * 2.2 + self.rng.uniform(-1, 1)
            tip = bx + self.rng.uniform(-3, 3)
            self.limb(bx, y, tip, y - h * self.rng.uniform(0.6, 1.0), 1.0, 0.6, mat)

    def flower(self, x, y, mat="f_yellow"):
        if self.winter:
            return
        self.put(self.ellipse(x, y, 2.0, 1.6), mat, 0.6)
        self.put(self.ellipse(x - 0.5, y - 0.5, 0.9, 0.9), mat, 1.0)

    def spread(self, mat, xs, y, rx, n):
        """Pebbles or chips lying about a foot."""
        for _ in range(n):
            x = xs + self.rng.uniform(-rx, rx)
            r = self.rng.uniform(2.0, 4.5)
            self.rock(x, y - r * 0.6 + self.rng.uniform(-2, 1), r, r * 0.75, facet=4.0, mat=mat)

    # ------------------------------------------------------------ picture

    def image(self) -> Image.Image:
        out = np.zeros((self.h, self.w, 4), np.uint8)
        opaque = self.mat >= 0
        for i, ramp in enumerate(COLS):
            m = self.mat == i
            if m.any():
                step = np.clip(np.floor(self.val * (len(ramp) - 1) + 0.5), 0, len(ramp) - 1).astype(int)
                out[m, :3] = ramp[step[m]]
        out[opaque, 3] = 255
        # a part drawn over another casts one dark pixel onto it
        for dy, dx in ((1, 0), (0, 1), (0, -1)):
            nb = np.roll(self.part, (dy, dx), (0, 1))
            nm = np.roll(self.mat, (dy, dx), (0, 1))
            under = opaque & (nm >= 0) & (nb > self.part) & (nm != self.mat)
            out[under, :3] = np.round(out[under, :3] * 0.62 + INK * 0.2).astype(np.uint8)
        p = np.pad(opaque, 1)
        pc = np.pad(out[..., :3].astype(np.float32), ((1, 1), (1, 1), (0, 0)))
        edge = ~opaque & (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:])
        near = np.zeros((self.h, self.w, 3), np.float32)
        for dy, dx in ((0, 1), (1, 0), (1, 2), (2, 1)):
            has = p[dy:dy + self.h, dx:dx + self.w]
            near = np.where((edge & has)[..., None], pc[dy:dy + self.h, dx:dx + self.w], near)
        out[edge, :3] = np.round(near[edge] * 0.28 + INK * 0.58).astype(np.uint8)
        out[edge, 3] = 255
        return Image.fromarray(out)


# ---------------------------------------------------------------- the things
# Each is (width, height, painter). The foot is at the bottom of the picture:
# the lowest thing drawn sits 2 pixels above its edge.

def erratic(p):
    p.spread("granite", 48, 77, 36, 4)
    p.rock(22, 72, 10, 7, facet=7)
    p.rock(74, 73, 9, 6, facet=7)
    p.rock(48, 41, 40, 36, flat=0.84, facet=26)
    p.rock(64, 74, 7, 5, facet=5)
    p.tuft(14, 77)
    p.tuft(84, 76, n=4)


def split_erratic(p):
    p.rock(36, 46, 32, 36, flat=0.9, facet=24)
    p.rock(84, 52, 28, 30, flat=0.86, facet=22)
    cleft = p.poly([(58, 12), (62, 12), (60, 40), (65, 58), (61, 80), (57, 80), (60, 58), (55, 40)])
    p.mat[cleft] = -1
    p.tuft(60, 79, n=6, h=12)
    p.spread("granite", 100, 78, 10, 3)
    p.spread("granite", 12, 78, 8, 2)


def balanced_rock(p):
    p.rock(35, 79, 20, 16, flat=0.85, facet=12)
    p.rock(31, 39, 32, 27, flat=0.94, facet=20)
    p.tuft(10, 92, n=4)
    p.spread("granite", 50, 92, 9, 3)


def lightning_snag(p):
    cx = 32
    p.limb(cx, 150, cx + 2, 40, 11, 6.5, "silver", grain=0.3, twist=0.22)
    p.limb(cx - 1, 46, cx - 8, 6, 5, 0.8, "silver", grain=0.25, twist=0.2)
    p.limb(cx + 5, 46, cx + 11, 19, 3.5, 0.6, "silver")
    scar = p.poly([(cx - 1, 30), (cx + 3, 46), (cx - 3, 66), (cx + 5, 90), (cx - 1, 112), (cx + 6, 140), (cx + 1, 141),
                   (cx - 7, 112), (cx - 1, 90), (cx - 8, 66), (cx - 3, 46)])
    p.put(scar & (p.mat >= 0), "char", np.where(p.X < cx - 1, 0.7, 0.3))
    for (x0, y0, x1, y1) in ((cx - 8, 72, 8, 60), (cx + 8, 58, 56, 50), (cx + 9, 98, 50, 96), (cx - 9, 112, 12, 108)):
        p.limb(x0, y0, x1, y1, 2.6, 0.8, "silver")
    for dx, dy in ((-20, 0), (18, -2), (-9, 1)):
        p.limb(cx, 146, cx + dx, 153 + dy, 4.5, 1.2, "silver")
    p.spread("wood", cx + 14, 155, 10, 4)


def ghost_snags(p):
    for x, top, r, lean in ((30, 34, 4.5, -3), (78, 4, 6.0, 2), (56, 58, 4.0, 5), (100, 46, 4.5, -2)):
        foot = 138 if x != 56 else 130
        p.limb(x, foot, x + lean, top, r, 1.0, "silver", grain=0.2, twist=0.1)
        for k in range(int((foot - top) / 16)):
            y = top + 12 + k * 15 + p.rng.uniform(-3, 3)
            side = -1 if (k + x) % 2 else 1
            bx = x + lean * (foot - y) / (foot - top)
            p.limb(bx, y, bx + side * p.rng.uniform(8, 17), y - p.rng.uniform(1, 8), 1.7, 0.7, "silver")
        p.limb(x, foot - 3, x - 9, foot + 2, 2.8, 1.0, "silver")
        p.limb(x, foot - 3, x + 9, foot + 1, 2.8, 1.0, "silver")
    p.limb(14, 137, 66, 142, 4, 3, "silver", grain=0.2)


def burnt_snags(p):
    for x, top, r, lean in ((26, 30, 6.0, 2), (60, 6, 8.0, -3), (88, 62, 5.0, 4)):
        p.limb(x, 134, x + lean, top, r, r * 0.45, "char", grain=0.22)
        p.limb(x + lean - 1, top + 4, x + lean - 4, top - 4, 2.2, 0.5, "char")
        p.limb(x + lean + 1, top + 5, x + lean + 3, top, 1.8, 0.5, "char")
        p.limb(x, top + 34, x - 13, top + 26, 2.2, 0.8, "char")
        p.limb(x, top + 52, x + 12, top + 47, 2.0, 0.8, "char")
        p.limb(x, 131, x - 11, 137, 3.6, 1.0, "char")
        p.limb(x, 131, x + 11, 136, 3.6, 1.0, "char")
    p.limb(34, 140, 84, 133, 5, 4, "char", grain=0.25)


def fallen_fir(p):
    p.limb(14, 36, 180, 42, 17, 13, "bark", grain=0.26)
    p.limb(70, 26, 82, 6, 4.5, 2.5, "bark")
    p.limb(128, 28, 146, 12, 3.5, 1.5, "bark")
    # where it broke: a splintered butt
    for y, x in ((24, 5), (32, 2), (40, 8), (47, 4)):
        p.limb(18, y, x, y - 2, 4.5, 0.6, "wood", grain=0.25)
    p.cut(182, 42, 7, 13.5)
    nz = value_noise(p.w, p.h, 11, 5)
    moss = (p.mat == NAMES.index("bark")) & (p.Y < 26 + nz * 18) & (value_noise(p.w, p.h, 24, 9) > 0.42)
    p.put(moss, "moss", np.clip(p.val, 0.2, 1))
    for x, y in ((100, 44), (108, 48), (116, 45), (48, 45)):
        p.put(p.ellipse(x, y, 6, 3) & (p.Y <= y + 1), "wood", np.where(p.Y < y - 1, 1.0, 0.55))
    for x in (24, 62, 96, 152, 172):
        p.tuft(x, 59, n=4, h=10)
    p.spread("wood", 40, 59, 20, 3)


def sequoia_log(p):
    p.limb(34, 44, 190, 52, 32, 25, "sequoia", grain=0.24)
    # deep furrows in the old bark
    for k in range(6):
        y = 20 + k * 9
        p.limb(52 + (k % 3) * 22, y, 128 + (k % 2) * 40, y + 3, 1.3, 0.8, "bark")
    p.limb(146, 30, 158, 8, 8, 6, "sequoia", grain=0.2)
    p.cut(158, 8, 6, 4)
    p.cut(190, 52, 9, 25)
    p.cut(32, 44, 22, 32, hollow=True)
    ring = p.ellipse(32, 44, 24, 34) & ~p.ellipse(32, 44, 20, 30)
    p.put(ring & (p.mat >= 0), "sequoia", np.where(p.Y < 36, 0.75, 0.3))
    moss = (p.mat == NAMES.index("sequoia")) & (p.Y < 16 + value_noise(p.w, p.h, 10, 3) * 18) & (p.X > 70) & (value_noise(p.w, p.h, 30, 4) > 0.5)
    p.put(moss, "moss", np.clip(p.val, 0.2, 1))
    for x in (62, 90, 138, 188):
        p.tuft(x, 80, n=5, h=12)
    p.spread("sequoia", 40, 79, 26, 5)


def rootwad(p):
    # the trunk running off behind, then the plate of roots and earth it
    # tore up standing on edge
    p.limb(64, 66, 176, 74, 15, 11, "bark", grain=0.26)
    p.cut(176, 74, 5, 11)
    for i in range(11):
        a = math.tau * i / 11 + p.rng.uniform(-0.22, 0.22)
        if math.sin(a) > 0.7:
            continue
        r = p.rng.uniform(37, 48)
        # each root leaves the plate, kinks, and droops at its tip
        mx, my = 52 + math.cos(a) * 30, 52 + math.sin(a) * 31
        kx = 52 + math.cos(a + p.rng.uniform(-0.35, 0.35)) * (r - 4)
        ky = 52 + math.sin(a + p.rng.uniform(-0.35, 0.35)) * (r - 4)
        p.limb(52, 52, mx, my, 9, 5.5, "bark", grain=0.2)
        p.limb(mx, my, kx, ky, 5.5, 2.5, "bark")
        p.limb(kx, ky, kx + math.cos(a) * 4, ky + 7, 2.2, 0.8, "bark")
    earth = p.ellipse(52, 53, 35, 36) & (p.Y < 87)
    nz = value_noise(p.w, p.h, 7, 11)
    p.put(earth, "soil", np.clip(0.75 - (p.Y - 20) / 100 - (p.X - 30) / 160 + (nz - 0.5) * 0.7, 0, 1))
    for x, y, r in ((40, 40, 7), (62, 62, 9), (36, 68, 5), (64, 34, 4)):
        p.rock(x, y, r, r * 0.8, facet=6)
    for x0, y0, x1, y1, x2, y2 in ((50, 34, 40, 46, 26, 50), (58, 48, 72, 56, 76, 70), (46, 62, 52, 74, 44, 82)):
        p.limb(x0, y0, x1, y1, 4.0, 2.8, "bark")
        p.limb(x1, y1, x2, y2, 2.8, 0.9, "bark")
    p.spread("soil", 52, 92, 34, 6)
    for x in (16, 88, 130):
        p.tuft(x, 93, n=4, h=10)


def charred_log(p):
    p.limb(8, 24, 118, 32, 12, 9, "char", grain=0.3)
    p.limb(52, 18, 60, 4, 3.5, 1.2, "char")
    p.cut(119, 32, 5, 9)
    for y, x in ((15, 4), (23, 1), (31, 6)):
        p.limb(12, y, x, y - 1, 3.5, 0.6, "char")
    check = (p.mat == NAMES.index("char")) & (value_noise(p.w, p.h, 4, 7) > 0.72) & (p.Y > 24) & (p.X < 110)
    p.val[check] = 0.0
    for x in (20, 46, 90, 108):
        p.tuft(x, 45, n=4, h=9)
    p.flower(47, 34)
    p.flower(91, 35, "f_red")


def jackstraw(p):
    p.limb(8, 60, 138, 30, 8, 5, "silver", grain=0.22)
    p.limb(20, 24, 150, 66, 9, 6, "bark", grain=0.26)
    p.limb(4, 72, 118, 58, 8, 7, "silver", grain=0.22)
    p.limb(60, 76, 154, 46, 7, 5, "wood", grain=0.24)
    p.limb(40, 70, 92, 14, 5, 2, "bark", grain=0.2)
    for x0, y0, x1, y1 in ((60, 46, 52, 30), (104, 38, 116, 22), (130, 59, 140, 50), (36, 66, 28, 50)):
        p.limb(x0, y0, x1, y1, 2.2, 0.7, "silver")
    p.cut(150, 66, 4, 6)
    p.cut(118, 58, 4, 7)
    p.rock(78, 68, 15, 11, facet=9)
    for x in (16, 50, 108, 140):
        p.tuft(x, 77, n=4, h=10)


def spring(p):
    cx, cy = 48, 38
    wet = p.ellipse(cx, cy, 42, 20)
    p.put(wet, "moss", np.clip(0.45 + (value_noise(p.w, p.h, 7, 2) - 0.5) * 0.8, 0, 1))
    pool = p.ellipse(cx + 2, cy + 2, 27, 12)
    d = np.sqrt(((p.X - cx - 2) / 27) ** 2 + ((p.Y - cy - 2) / 12) ** 2)
    p.put(pool, "water", np.where(d > 0.8, 0.75, np.where(p.Y < cy - 4, 0.05, 0.3)))
    for y, x0, x1 in ((34, 44, 56), (40, 34, 42), (44, 52, 64)):
        p.put((np.abs(p.Y - y - 0.5) < 0.6) & (p.X >= x0) & (p.X <= x1), "water", 1.0)
    # the trickle that leaves it
    p.limb(70, 46, 84, 54, 3, 1.5, "water")
    for x, y, rx, ry in ((24, 26, 11, 9), (44, 20, 13, 11), (66, 24, 10, 8), (18, 40, 8, 6), (78, 36, 9, 7),
                         (30, 52, 7, 5), (60, 54, 8, 6)):
        p.rock(x, y, rx, ry, facet=7, moss=0.45)
    for x, y in ((9, 46), (86, 46), (56, 15), (13, 30), (46, 55)):
        p.tuft(x, y, n=4, h=9)
    for x, y in ((11, 36), (15, 41), (84, 33), (89, 40), (33, 15), (43, 49)):
        p.flower(x, y)


def old_camp(p):
    # a fire ring gone cold, a log to sit on, a rusted pan and tins
    p.limb(12, 18, 66, 12, 8, 7, "silver", grain=0.22)
    p.cut(67, 12, 3.5, 6.5)
    p.put(p.ellipse(44, 40, 16, 9), "char", np.clip(0.35 + (value_noise(p.w, p.h, 4, 3) - 0.5), 0, 1))
    p.limb(36, 40, 52, 36, 2, 1.5, "char")
    p.limb(40, 36, 50, 43, 1.8, 1.2, "char")
    for i in range(11):
        a = math.tau * i / 11
        p.rock(44 + math.cos(a) * 18, 40 + math.sin(a) * 11, 5.5, 4.2, facet=4)
    p.put(p.ellipse(76, 38, 9, 5), "rust", 0.7)
    p.put(p.ellipse(76, 37.5, 6.5, 3), "rust", 0.1)
    p.limb(83, 37, 93, 32, 1.4, 1.2, "rust")
    for x, y in ((14, 44), (21, 48)):
        p.put((np.abs(p.X - x) <= 4) & (p.Y >= y - 9) & (p.Y <= y), "rust", np.where(p.X < x - 1, 0.95, 0.4))
        p.put(p.ellipse(x, y - 9, 4.2, 2), "rust", 0.15)
    for x, y in ((6, 34), (86, 52), (62, 56)):
        p.tuft(x, y, n=4, h=8)


def blaze_snag(p):
    cx = 20
    p.limb(cx, 92, cx, 20, 12, 9, "bark", grain=0.3)
    for x, top in ((13, 8), (18, 15), (24, 5), (28, 17)):
        p.limb(x, 26, x + p.rng.uniform(-1, 1), top, 3.5, 0.6, "wood", grain=0.2)
    p.limb(cx - 2, 90, 5, 93, 4.5, 1.5, "bark")
    p.limb(cx + 2, 90, 36, 93, 4.5, 1.5, "bark")
    # the old cavalry trail blaze: a T cut through the bark
    face = p.ellipse(cx, 48, 7, 15)
    p.put(face, "wood", 0.75)
    t = ((np.abs(p.Y - 40) <= 2) & (np.abs(p.X - cx) <= 5)) | ((np.abs(p.X - cx) <= 2) & (p.Y >= 40) & (p.Y <= 58))
    p.put(t, "bark", 0.05)


def benchmark_rock(p):
    p.rock(30, 26, 27, 19, flat=0.75, facet=17)
    p.put(p.ellipse(28, 17, 6.5, 4.5), "brass", 0.45)
    p.put(p.ellipse(27.5, 16.5, 4.5, 3), "brass", 0.85)
    p.put(p.ellipse(28, 17, 1.3, 1.0), "brass", 0.0)
    p.tuft(6, 40, n=4)
    p.tuft(52, 39, n=3)


THINGS = {
    "rock_erratic": (96, 80, erratic),
    "rock_split_erratic": (116, 82, split_erratic),
    "rock_balanced": (68, 96, balanced_rock),
    "rock_benchmark": (60, 42, benchmark_rock),
    "rock_spring": (96, 62, spring),
    "rock_old_camp": (96, 58, old_camp),
    "tree_snag_lightning": (64, 158, lightning_snag),
    "tree_snag_ghosts": (124, 146, ghost_snags),
    "tree_snag_burnt": (112, 146, burnt_snags),
    "tree_snag_blaze": (40, 96, blaze_snag),
    "log_fallen_fir": (192, 62, fallen_fir),
    "log_fallen_sequoia": (218, 84, sequoia_log),
    "log_fallen_rootwad": (184, 96, rootwad),
    "log_fallen_charred": (128, 48, charred_log),
    "log_jackstraw": (160, 80, jackstraw),
}


def draw(i: int, name: str, winter: bool) -> Image.Image:
    w, h, fn = THINGS[name]
    pic = Pic(w, h, 1000 + i, winter)
    fn(pic)
    return pic.image()


def main() -> None:
    os.makedirs(os.path.join(OUT, "seasons"), exist_ok=True)
    for i, name in enumerate(THINGS):
        if sys.argv[1:] and name not in sys.argv[1:]:
            continue
        draw(i, name, False).save(os.path.join(OUT, name + ".png"))
        if not name.startswith("tree_"):
            draw(i, name, True).save(os.path.join(OUT, "seasons", name + "_snow.png"))
        print(name, *THINGS[name][:2])


if __name__ == "__main__":
    main()
