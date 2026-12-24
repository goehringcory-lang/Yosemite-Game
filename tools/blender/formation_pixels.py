"""Paints a formation's picture from its Blender renders (formation_model.py),
one art pixel a render pixel, in the game's own colours
(tools/art32/walls32/calm.py's ramps: warm in the sun, slate blue in shade).

So it reads as painted and not as a photo:
- every plane of rock is one flat tone, cut from a short ramp, no dither;
- cast shadows are drawn from the sun's own render, in three blue tones of
  their own, deepest where least open sky reaches; a plane that in the real
  park looks away from the sun is in shade too, though the model's relief is
  too low to turn it so far;
- rock just before a shadow, on the sunny side, catches the light;
- rock far behind the rest is paler and bluer, in three steps;
- lone pixels and slivers take the tone round them.
"""

import os
import sys

import numpy as np
from scipy import ndimage as ndi

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../art32/walls32"))
import calm  # noqa: E402
from formation_shape import fold, pieces, runs  # noqa: E402

DARK = 0.13  # less sun than this is shade
AWAY = 0.05  # and so is rock that really faces the sun no more than this
SPECK = 18  # a shadow of fewer pixels is left out
HAZE = np.array([146, 176, 200], np.float32)  # what far rock fades to
FADE = (0.0, 0.15, 0.28, 0.40)  # and how far, by how far off it is
SHARE = (0.13, 0.25, 0.30, 0.22, 0.10)  # how much of the sunlit rock has each tone, 4 (dim) to 8
RAMPS = dict(calm.ROCK)
# iron stain and lichen gold, on the faces no water washes
RAMPS["gold"] = ["2b2b40", "403f54", "5a5567", "777079", "9f8c80", "bda388", "d2b791", "e3cca4", "f0e0bf"]
# the dark rock let into El Capitan's pale granite
RAMPS["diorite"] = ["1c1f30", "272b3f", "343950", "454a60", "5b5e70", "72737f", "8a888e", "a3a09f", "bab4af"]
# the foothills' grass, cured gold by June
RAMPS["grass"] = ["34384a", "4a4a50", "655d52", "857650", "a08d5a", "b8a263", "cdb873", "dfcd8b", "eee0a9"]
# the Valley floor from the rim: the ground under its woods, its meadows and the Merced
RAMPS["duff"] = ["14292e", "183236", "1c3a3b", "1f4140", "264c45", "2a5147", "37644e", "3f7053", "467a56"]
RAMPS["meadow"] = ["2c5548", "35654c", "417550", "4a8052", "4f8a54", "5c9858", "69a35c", "88b968", "a5c979"]
RAMPS["river"] = ["1d4f69", "235d75", "2b6f86", "2f7890", "3a8b9d", "4a9ba7", "63b0b4", "8cc4bd", "d9cfa6"]
# glaciers, and what is left of last winter in the high hollows
RAMPS["snow"] = ["6685b0", "7696bf", "8aabcd", "a3bfd9", "b6cfe2", "c6dae8", "d6e6ee", "e4eff4", "f8fafa"]
NAMES = list(RAMPS)
# forest: the ramp the far trees have, and a warmer, yellower one for pines
WOODS = {"conifer": (calm.PINE, ["1a3630", "24493a", "33603f", "487a45", "679650", "8fb45f"]),
         # live oak, and the gray pines and brush among them
         "foothill": (["1c352d", "294737", "3c5d3d", "557545", "768f50", "9aac62"], ["25383a", "35504a", "4b6856", "688260", "8a9c6e", "b0b982"])}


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


def mean_of(v, lab, use):
    """Each piece's mean over the pixels of [use]; v off them."""
    m = use & (lab >= 0)
    n = int(lab.max()) + 1
    c = np.bincount(lab[m], minlength=n)
    mean = np.bincount(lab[m], v[m], n) / np.maximum(c, 1)
    return np.where((lab >= 0) & (c > 0)[np.maximum(lab, 0)], mean[np.maximum(lab, 0)], v)


def each(tag, use):
    """Every boulder's face, or every tree, of [use] by its own number (-1
    off it), from what formation_model.tags() painted it. Two far apart may
    have the same tag, so each has to hang together."""
    n = pieces(np.where(use, np.round(tag * 65535), -1).astype(np.int32))
    out = np.full(tag.shape, -1, np.int32)
    out[use] = np.unique(n[use], return_inverse=True)[1]
    return out


def share_of(mask, lab):
    """How much of each piece is in [mask], at every pixel."""
    n = int(lab.max()) + 1
    m = lab >= 0
    c = np.maximum(np.bincount(lab[m], minlength=n), 1)
    return np.where(m, (np.bincount(lab[m], mask[m].astype(np.float32), n) / c)[np.maximum(lab, 0)], 0.0)


def edged(img):
    """A snowy picture with a thin blue line along its open edges: white
    against white ground, a peak would have no outline."""
    snow = calm.hexes(calm.SNOW)
    pale = (img[..., :3][..., None, :] == snow[2:]).all(-1).any(-1) & (img[..., 3] > 0)
    clear = np.pad(img[..., 3] == 0, ((2, 0), (2, 2)))
    h, w = pale.shape
    for k in (2, 1):  # two pixels in, then the edge itself
        near = clear[2 - k:2 - k + h, 2:2 + w] | clear[2:, 2 - k:2 - k + w] | clear[2:, 2 + k:2 + k + w]
        img[..., :3][pale & near] = snow[k]
    return img


def leaves(sun, sky, tag, seed, warm):
    """The trees' tones, 0 to 5, and which of the greens (WOODS) each tree
    is. [warm]: how much of the woods is the yellower one."""
    m = tag >= 0.45
    v = sun + 0.35 * sky
    t = np.where(m, np.searchsorted(np.quantile(v[m], (0.17, 0.42, 0.66, 0.85, 0.95)), v), 0) if m.any() else np.zeros(m.shape, int)
    own = np.modf(tag * 997.0)[0]
    yellow = (fold(m.shape[1], m.shape[0], 60, 40, seed + 70) * 0.5 + 0.5) * 0.6 + own * 0.4 < warm
    return clean(t, m, 1), yellow.astype(int)


class Light:
    """The renders, cut into tones: 0 (deepest shade) to 8 (full sun)."""

    def __init__(self, sun, sky, tag, lab, judge, facing, share=SHARE, flat=0.75):
        """[lab]: the planes, each to be one tone; [judge]: the rock whose
        brightness sets the cuts; [facing]: how squarely the real rock faces
        the sun, -1..1."""
        self.stone = (tag > 0.02) & (tag < 0.45)
        self.block = self.stone & (tag > 0.15)
        self.tree = tag >= 0.45
        self.tag, self.lab, self.trees = tag, lab, each(tag, self.tree)
        self.sun, self.sky = sun, sky
        face = self.stone & ~self.block
        turned = 0.75 * mean_of(facing, lab, face) + 0.25 * facing
        s3 = ndi.median_filter(sun, 3)
        away = calm.tidy(face & (turned < AWAY), 60)
        self.shade = np.where(self.block, sun < DARK, calm.tidy(face & ((s3 < DARK) | away), SPECK))
        lit = self.stone & ~self.shade
        judge = judge & face & lit
        judge = judge if judge.sum() > 500 else face & lit
        bright = np.clip(turned / max(0.2, float(np.quantile(turned[judge], 0.8))), 0, 1.15)
        v = sun * (0.45 + 0.55 * np.where(face, bright, 1.0)) + 0.18 * sky
        v = ndi.median_filter(v, 3)
        v = flat * middling(v, lab, face & lit) + (1 - flat) * v
        if self.block.any():  # a boulder's faces, each flat
            v = np.where(self.block, middling(sun + 0.18 * sky, each(tag, self.block), self.block & lit, 3), v)
        self.cuts = np.quantile(v[judge], np.cumsum(share)[:-1])
        t = np.where(lit, 4 + np.searchsorted(self.cuts, v), 3)
        s5 = ndi.median_filter(sky, 5)
        s5 = np.where(face, 0.5 * s5 + 0.5 * middling(sky, lab, face & self.shade) + 0.22 * turned, s5)
        q = np.quantile(s5[self.shade], (0.13, 0.58)) if self.shade.any() else (0, 0)
        t = np.where(self.shade, 1 + (s5 > q[0]) + (s5 > q[1]), t)
        t = clean(t, self.stone)
        # the last rock before a shadow, on its sunny side, catches the light
        below = np.vstack([self.shade[1:], np.zeros((1, t.shape[1]), bool)])
        right = np.hstack([self.shade[:, 1:], np.zeros((t.shape[0], 1), bool)])
        t = np.where(lit & (below | right) & (t >= 5), np.minimum(t + 1, 8), t)
        self.tone = clean(t, self.stone, 1)


class Picture:
    def __init__(self, light, ramp, steep, seed, far=None, flora="conifer", fade=FADE):
        """[steep]: 0 (a slope) to 1 (a cliff); [far]: 0 (near), 1, 2..., which
        of [fade]'s steps of air lies in front; [flora]: which of WOODS grow
        on it."""
        self.light, self.steep, self.seed, self.flora, self.fade = light, steep, seed, flora, np.array(fade, np.float32)
        self.far = None
        if far is not None:  # one step for a whole plane, and for a whole tree
            v = mean_of(far.astype(np.float32), light.lab, light.stone)
            if light.tree.any():
                v = np.where(light.tree, mean_of(v, light.trees, light.tree), v)
            self.far = np.clip(np.round(v), 0, len(fade) - 1).astype(np.int8)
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

    def slopes(self, marks):
        """The open slopes' gullies, ribs and chutes, a tone darker or paler
        than the rest. [marks]: formation_shape.slope_marks()."""
        lt = self.light
        m = lt.stone & ~lt.block & (self.steep < 0.6)
        if m.sum() < 400:
            return
        dark, pale = (calm.tidy(m & on, 40) for on in (marks < np.quantile(marks[m], 0.24), marks > np.quantile(marks[m], 0.83)))
        t, lit = self.tone, ~lt.shade
        t[dark & lit] = np.maximum(t[dark & lit] - 1, 4)
        t[pale & lit] = np.minimum(t[pale & lit] + 1, 8)
        t[dark & lt.shade] = np.maximum(t[dark & lt.shade] - 1, 1)

    def grass(self, seed):
        """Dry grass on whatever slopes hold soil."""
        lt = self.light
        lies = self.steep + fold(self.w, self.h, 30, 18, seed) * 0.35 < 0.55
        self.dye(calm.tidy(lies & lt.stone & ~lt.block, 30), "grass")

    def tilts(self, z, across):
        """The light map (tools/normals/normals.py): which way each pixel
        leans, east or west. A cliff stands facing the viewer, so the noon
        sun, which is in front of it, strikes all of it alike. [across]: how
        far the real rock faces to the right."""
        lt = self.light
        gx = np.zeros_like(z)
        gx[:, 1:-1] = np.clip((z[:, :-2] - z[:, 2:]) / 2, -2, 2)
        local = middling(gx / np.sqrt(1 + gx * gx), lt.lab, lt.stone & ~lt.block)
        x = 0.7 * mean_of(across, lt.lab, lt.stone & ~lt.block) + 0.3 * local
        x = np.where(lt.block, 0.55 - 1.1 * np.clip(lt.sun / 0.7, 0, 1), x)
        if lt.tree.any():  # a tree is round: its left side leans left
            own = lt.trees[lt.tree]
            col = np.nonzero(lt.tree)[1].astype(np.float64)
            c = np.bincount(own)
            mid = np.bincount(own, col) / c
            wide = np.sqrt(np.bincount(own, (col - mid[own]) ** 2) / c) + 1.0
            x[lt.tree] = np.clip((col - mid[own]) / wide[own], -1, 1) * 0.6
        x = np.clip(x * 0.55, -0.40, 0.40)
        if self.far is not None:
            x = x * (1 - self.fade[self.far] * 1.5)
        n = np.stack([x, np.zeros_like(x), np.sqrt(1 - x * x)], -1)
        out = np.dstack([np.round((n * 0.5 + 0.5) * 255 / 8) * 8, np.full(x.shape, 255)])
        flat = ~(lt.stone | lt.tree) | (np.abs(x) < 0.02)
        out[flat] = (128, 128, 255, 255)
        return np.clip(out, 0, 255).astype(np.uint8)

    def warmth(self, share, seed, ramp="gold"):
        """Iron stain down the driest upright faces, plane by plane."""
        on = self.light.stone & ~self.light.block & (self.steep > 0.55)
        if share <= 0 or not on.any():
            return
        v = fold(self.w, self.h, 40, 130, seed) + 0.5 * fold(self.w, self.h, 13, 60, seed + 1)
        v = 0.8 * middling(v, self.light.lab, on) + 0.2 * v
        self.dye(calm.tidy((v > np.quantile(v[on], 1 - share)) & on, 40), ramp)

    def streaks(self, tops, much, seed, long=(45, 200)):
        """Water stains down the rock, hung from [tops] (formation_shape.py's
        runs())."""
        acc = runs(tops, much, seed, long)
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
        lt = self.light
        return leaves(lt.sun, lt.sky, lt.tag, self.seed, warm)

    def summer(self, warm=0.35):
        cols = np.stack([calm.hexes(r) for r in RAMPS.values()])
        rgb = cols[self.ramp, np.clip(self.tone, 0, 8)]
        t, which = self._woods(warm)
        m = self.light.tree
        rgb[m] = np.stack([calm.hexes(r) for r in WOODS[self.flora]])[which, t][m]
        return np.dstack([self._air(rgb), np.where(m | self.light.stone, 255, 0)]).astype(np.uint8)

    def _air(self, rgb):
        """[rgb] with the air in front of far rock."""
        if self.far is None:
            return rgb
        k = self.fade[self.far][..., None]
        return np.round(rgb * (1 - k) + HAZE * k)

    def winter(self, z, warm=0.35, level=None, left=1.0):
        """The same picture under snow: on slopes and benches, in a white lip
        along the top of every step in the rock, and on the trees' boughs.
        [level]: 1 for level ground to 0 for a wall, where [z] doesn't show
        it. [left]: how much of it hasn't melted yet. It goes from the trees
        and the sunny slopes first, and lies longest in the gullies, under
        the walls and in the shade."""
        lt = self.light
        H, W = self.h, self.w
        far, self.far = self.far, None
        out = self.summer(warm)
        self.far = far
        white = calm.hexes(calm.SNOW)
        zs = ndi.gaussian_filter(z, 1.2)
        down, side = np.gradient(zs)
        up = down / np.sqrt(1 + down * down + side * side) if level is None else level
        lies = ndi.gaussian_filter(up, 1.0) + fold(W, H, 26, 9, self.seed + 80) * 0.16
        lies = np.where(self.ramp == NAMES.index("duff"), 1.0, lies)  # under trees it is all white
        rock = lt.stone & ~lt.block
        deep = calm.tidy(rock & (lies > 0.50), 20)
        step = np.zeros((H, W), np.float32)
        step[1:] = z[1:] - z[:-1]
        lip = rock & (step > 2.2)
        lip |= np.vstack([np.zeros((1, W), bool), lip[:-1]]) & rock & (fold(W, H, 14, 8, self.seed + 81) > 0.0)
        lip = calm.tidy(lip, 4)
        # by how much light there is: blue in the shade, white in the sun
        k = np.where(lt.shade, np.where(self.light.tone >= 3, 1, 0), np.clip(self.light.tone - 4 + 2, 2, 4))
        open_ = deep & ~lt.shade
        if open_.sum() > 400:
            # a snowfield is smoother than the rock under it, and still turns:
            # its paler and bluer slopes, or a white peak is lost on white ground
            v = ndi.gaussian_filter(lt.sun + 0.3 * lt.sky, 2.5) + 0.5 * mean_of(lt.sun, lt.lab, rock & ~lt.shade)
            k = np.where(open_, clean(2 + np.searchsorted(np.quantile(v[open_], (0.24, 0.56)), v), open_), k)
        if left < 1 and deep.any():
            gully = np.clip((ndi.gaussian_filter(z, 16.0) - z) / 9.0, -1, 1) * 0.6 + np.clip((ndi.gaussian_filter(z, (34.0, 7.0)) - z) / 6.0, -1, 1) * 0.6
            holds = ndi.gaussian_filter(lies * 0.45 + gully * 0.6 + lt.shade * 0.30, 1.6) + fold(W, H, 60, 40, self.seed + 83) * 0.16 + fold(W, H, 9, 7, self.seed + 84) * 0.06
            stays = holds > np.quantile(holds[deep], 1 - left)
            deep, lip = calm.tidy(deep & stays, 60), calm.tidy(lip & stays, 6)
            k = np.where(deep & ~np.vstack([deep[1:], deep[-1:]]), np.minimum(k, 1), k)  # the thick lower edge of a drift
        snow = (deep | lip) & rock  # (tidied, it would run over the lone trees)
        out[..., :3][snow] = white[k][snow]
        t, _ = self._woods(warm)
        m = lt.tree
        if left == 1:
            # a block carries it on the faces that look up into the light
            cap = lt.block & (lt.tone >= 6)
            out[..., :3][cap] = white[np.clip(lt.tone - 4, 2, 4)][cap]
            bare = m & (t <= 2)
            out[..., :3][bare] = np.clip(out[..., :3][bare] * np.array([0.82, 0.88, 0.96]), 0, 255).astype(np.uint8)
            # a far tree a pixel or two wide keeps its dark side, or it is lost
            clump = (fold(W, H, 9, 7, self.seed + 82) > 0.05) & ndi.binary_dilation(ndi.binary_opening(m, np.ones((3, 3), bool)))
            for on, c in ((m & (t == 2) & clump, 2), (m & (t == 3), 3), (m & (t >= 4), 4)):
                out[..., :3][on] = white[c]
        out[..., :3] = self._air(out[..., :3])
        return out
