"""Paints a formation's picture from its Blender renders (formation_model.py),
one art pixel a render pixel, in the game's own colours
(tools/art32/walls32/calm.py's ramps: warm in the sun, slate blue in shade).

So it reads as painted and not as a photo:
- every plane of rock is one flat tone, cut from a short ramp, no dither;
- cast shadows are drawn from the sun's own render, in three blue tones of
  their own, deepest where least open sky reaches;
- rock just before a shadow, on the sunny side, catches the light;
- lone pixels and slivers take the tone round them.
"""

import os
import sys

import numpy as np
from scipy import ndimage as ndi

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../art32/walls32"))
import calm  # noqa: E402
from formation_shape import fold  # noqa: E402

DARK = 0.13  # less sun than this is shade
SHARE = (0.13, 0.25, 0.30, 0.22, 0.10)  # how much of the sunlit rock has each tone, 4 (dim) to 8
RAMPS = dict(calm.ROCK)
# iron stain and lichen gold, on the faces no water washes
RAMPS["gold"] = ["2c2a3f", "443f52", "615663", "80706f", "a18a78", "bfa384", "d3b890", "e4cda3", "f0e0bf"]
# the dark rock let into El Capitan's pale granite
RAMPS["diorite"] = ["1c1f30", "272b3f", "343950", "454a60", "5b5e70", "72737f", "8a888e", "a3a09f", "bab4af"]
NAMES = list(RAMPS)
# forest: the ramp the far trees have, and a warmer, yellower one for pines
WOODS = (calm.PINE, ["1a3630", "24493a", "33603f", "487a45", "679650", "8fb45f"])


def clean(t, use, passes=2):
    """Lone pixels and slivers take the commonest tone among their neighbours."""
    h, w = t.shape
    for _ in range(passes):
        p = np.pad(t, 1, mode="edge")
        n = np.stack([p[1 + dy:h + 1 + dy, 1 + dx:w + 1 + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx])
        ys, xs = np.nonzero(use & ((n == t).sum(0) <= 1))
        q = n[:, ys, xs]
        most = np.stack([(q == q[k]).sum(0) for k in range(8)]).argmax(0)
        t = t.copy()
        t[ys, xs] = q[most, np.arange(len(ys))]
    return t


def middling(v, lab, use, least=10):
    """Each piece's middle value over the pixels of [use]; v where it has few."""
    m = use & (lab >= 0)
    l, x = lab[m], v[m]
    n = int(lab.max()) + 1
    o = np.lexsort((x, l))
    l, x = l[o], x[o]
    a, b = np.searchsorted(l, np.arange(n)), np.searchsorted(l, np.arange(n), side="right")
    mid = np.where(b - a >= least, x[np.minimum((a + b) // 2, max(len(x) - 1, 0))], np.nan)[np.maximum(lab, 0)]
    return np.where((lab >= 0) & np.isfinite(mid), mid, v)


def share_of(mask, lab):
    """How much of each piece is in [mask], at every pixel."""
    n = int(lab.max()) + 1
    m = lab >= 0
    c = np.maximum(np.bincount(lab[m], minlength=n), 1)
    return np.where(m, (np.bincount(lab[m], mask[m].astype(np.float32), n) / c)[np.maximum(lab, 0)], 0.0)


class Light:
    """The renders, cut into tones: 0 (deepest shade) to 8 (full sun)."""

    def __init__(self, sun, sky, tag, lab, judge, share=SHARE, flat=0.75):
        """[lab]: the planes, each to be one tone; [judge]: the rock whose
        brightness sets the cuts."""
        self.stone = (tag > 0.02) & (tag < 0.45)
        self.block = self.stone & (tag > 0.15)
        self.tree = tag >= 0.45
        self.tag, self.lab = tag, lab
        self.sun, self.sky = sun, sky
        face = self.stone & ~self.block
        s3 = ndi.median_filter(sun, 3)
        self.shade = np.where(self.block, sun < DARK, calm.tidy(face & (s3 < DARK), 12))
        lit = self.stone & ~self.shade
        v = ndi.median_filter(sun + 0.18 * sky, 3)
        v = flat * middling(v, lab, face & lit) + (1 - flat) * v
        if self.block.any():  # a boulder's faces, each flat
            own = np.unique(np.round(tag[self.block] * 60000).astype(np.int32), return_inverse=True)[1]
            faces = np.full(tag.shape, -1, np.int32)
            faces[self.block] = own
            v = np.where(self.block, middling(sun + 0.18 * sky, faces, self.block & lit, 3), v)
        judge = judge & face & lit
        judge = judge if judge.sum() > 500 else face & lit
        self.cuts = np.quantile(v[judge], np.cumsum(share)[:-1])
        t = np.where(lit, 4 + np.searchsorted(self.cuts, v), 3)
        s5 = ndi.median_filter(sky, 5)
        q = np.quantile(s5[self.shade], (0.10, 0.50)) if self.shade.any() else (0, 0)
        t = np.where(self.shade, 1 + (s5 > q[0]) + (s5 > q[1]), t)
        t = clean(t, self.stone)
        # the last rock before a shadow, on its sunny side, catches the light
        below = np.vstack([self.shade[1:], np.zeros((1, t.shape[1]), bool)])
        right = np.hstack([self.shade[:, 1:], np.zeros((t.shape[0], 1), bool)])
        t = np.where(lit & (below | right) & (t >= 5), np.minimum(t + 1, 8), t)
        self.tone = clean(t, self.stone, 1)


class Picture:
    def __init__(self, light, ramp, steep, seed):
        """[steep]: 0 (a slope) to 1 (a cliff)."""
        self.light, self.steep, self.seed = light, steep, seed
        self.tone = light.tone.copy()
        self.h, self.w = self.tone.shape
        self.ramp = np.full(self.tone.shape, NAMES.index(ramp), np.int8)

    def dye(self, mask, ramp, less=0):
        """Rock of another colour, [less] tones darker."""
        mask = mask & self.light.stone
        self.ramp[mask] = NAMES.index(ramp)
        if less:
            self.tone[mask] = np.maximum(self.tone[mask] - less, 0)

    def scree(self, less=1):
        """Broken ground at the foot of a cliff is rougher, so darker, than
        the clean rock over it."""
        m = self.light.stone & ~self.light.block & ~self.light.shade & (self.steep < 0.35)
        self.tone[m] = np.maximum(self.tone[m] - less, 4)

    def warmth(self, share, seed, ramp="gold"):
        """Iron stain down the driest upright faces, plane by plane."""
        on = self.light.stone & ~self.light.block & (self.steep > 0.55)
        if share <= 0 or not on.any():
            return
        v = fold(self.w, self.h, 40, 130, seed) + 0.5 * fold(self.w, self.h, 13, 60, seed + 1)
        v = 0.8 * middling(v, self.light.lab, on) + 0.2 * v
        self.dye(calm.tidy((v > np.quantile(v[on], 1 - share)) & on, 40), ramp)

    def streaks(self, tops, much, seed, long=(50, 190)):
        """Where water runs down the rock: groups of dark bands hung from the
        rim and from the lips of roofs ([tops]: pixels they may start at),
        each a few pixels wide, running plumb and tapering out."""
        H, W = self.h, self.w
        rng = np.random.default_rng(seed)
        acc = np.zeros((H, W), np.int8)
        ys, xs = np.nonzero(tops)
        if not len(ys):
            return
        for _ in range(int(much * W / 85)):
            i = rng.integers(len(ys))
            x, y, run = float(xs[i]), int(ys[i]), rng.uniform(*long)
            for _ in range(rng.integers(2, 7)):
                x += rng.uniform(4, 13)
                wide, fall, turn = rng.uniform(1.6, 5.0), run * rng.uniform(0.4, 1.2), rng.uniform(0, 6.28)
                col = int(np.clip(x, 0, W - 1))
                near = np.nonzero(tops[max(0, y - 40):y + 40, col])[0]
                at = max(0, y - 40) + int(near[0]) if len(near) else y
                n = int(min(fall, H - at))
                if n < 12:
                    continue
                k = np.arange(n) / fall
                w = wide * np.minimum(1, 0.5 + k * 6) * (1 - k) ** 0.6 + 0.3
                c = x + np.sin(k * 6 + turn) * 1.5
                for j in range(n):
                    a, b = int(round(c[j] - w[j] / 2)), int(round(c[j] + w[j] / 2))
                    acc[at + j, max(0, a):min(W, b + 1)] += 1
        lt = self.light
        m = calm.tidy((acc > 0) & (self.steep > 0.6) & lt.stone & ~lt.block, 14)
        lit = m & (self.tone >= 4)
        self.tone[lit] = np.maximum(self.tone[lit] - 1 - (acc[lit] > 1), 3)
        self.dye(lit, "stain")
        dim = m & ~lit & (acc > 1)
        self.tone[dim] = np.maximum(self.tone[dim] - 1, 0)

    def wet(self, x, bottom, seed):
        """The rock a waterfall keeps wet: dark, down either side of it."""
        xs, ys = np.arange(self.w)[None], np.arange(self.h)[:, None]
        half = 20 + fold(self.w, self.h, 7, 22, seed) * 11
        m = calm.tidy((np.abs(xs - x) < half) & (ys < bottom), 30) & ~self.light.block
        self.dye(m, "stain", less=1)

    def _woods(self, warm):
        """The trees' tones, 0 to 5, and which of the greens each tree is."""
        lt = self.light
        m = lt.tree
        v = lt.sun + 0.35 * lt.sky
        t = np.where(m, np.searchsorted(np.quantile(v[m], (0.17, 0.42, 0.66, 0.85, 0.95)), v), 0) if m.any() else np.zeros(m.shape, int)
        own = np.modf(lt.tag * 997.0)[0]
        yellow = (fold(self.w, self.h, 60, 40, self.seed + 70) * 0.5 + 0.5) * 0.6 + own * 0.4 < warm
        return clean(t, m, 1), yellow.astype(int)

    def summer(self, warm=0.35):
        cols = np.stack([calm.hexes(r) for r in RAMPS.values()])
        rgb = cols[self.ramp, np.clip(self.tone, 0, 8)]
        t, which = self._woods(warm)
        m = self.light.tree
        rgb[m] = np.stack([calm.hexes(r) for r in WOODS])[which, t][m]
        return np.dstack([rgb, np.where(m | self.light.stone, 255, 0)]).astype(np.uint8)

    def winter(self, z, warm=0.35):
        """The same picture under snow: on slopes and benches, in a white lip
        along the top of every step in the rock, and on the trees' boughs."""
        lt = self.light
        H, W = self.h, self.w
        out = self.summer(warm)
        white = calm.hexes(calm.SNOW)
        zs = ndi.gaussian_filter(z, 1.2)
        down, side = np.gradient(zs)
        up = down / np.sqrt(1 + down * down + side * side)  # 1 for level ground, 0 for a wall
        lies = ndi.gaussian_filter(up, 1.0) + fold(W, H, 26, 9, self.seed + 80) * 0.16
        deep = calm.tidy(lt.stone & ~lt.block & (lies > 0.50), 20)
        step = np.zeros((H, W), np.float32)
        step[1:] = z[1:] - z[:-1]
        lip = lt.stone & ~lt.block & (step > 2.2)
        lip |= np.vstack([np.zeros((1, W), bool), lip[:-1]]) & lt.stone & (fold(W, H, 14, 8, self.seed + 81) > 0.0)
        lip = calm.tidy(lip, 4)
        # by how much light there is: blue in the shade, white in the sun
        k = np.where(lt.shade, np.where(self.light.tone >= 3, 1, 0), np.clip(self.light.tone - 4 + 2, 2, 4))
        snow = deep | lip
        out[..., :3][snow] = white[k][snow]
        # a block carries it on the faces that look up into the light
        cap = lt.block & (lt.tone >= 6)
        out[..., :3][cap] = white[np.clip(lt.tone - 4, 2, 4)][cap]
        t, _ = self._woods(warm)
        m = lt.tree
        bare = m & (t <= 2)
        out[..., :3][bare] = np.clip(out[..., :3][bare] * np.array([0.82, 0.88, 0.96]), 0, 255).astype(np.uint8)
        clump = fold(W, H, 9, 7, self.seed + 82) > 0.05
        for on, c in ((m & (t == 2) & clump, 2), (m & (t == 3), 3), (m & (t >= 4), 4)):
            out[..., :3][on] = white[c]
        return out
