"""Drawing kit for the native 32px trees.

A tree is painted on art pixels (half the sprite's size, the two-pixel grain of
every sprite in the game) and doubled with Scale2x at the end, as the ground is.
Nothing is painted as a colour straight away: every pixel gets a material (a
colour ramp: needles, bark, fissure...) and a shade from 0 (deepest shadow) to
1 (full sun), and only `render` turns shades into ramp steps, with a narrow
ordered-dither seam where one step gives way to the next. So the light on each
material falls into a few clean bands, the way a pixel artist would shade it.

The light is the game's one light: from the upper left, a little toward the
viewer (the golden-hour sun low in the southwest).
"""
from __future__ import annotations

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import vivid  # noqa: E402

# Canvas pixels to a painting unit. The painters think in units of two game
# pixels (the sizes of clumps, limbs and blades); the canvas under them is at
# game resolution, one art pixel to one pixel like the people, so every edge,
# fold and outline is a single pixel.
S = 2


def cells(i: float) -> int:
    """A painting unit's first canvas row or column."""
    return int(i) * S


# The trunk's foot: this many painting units above the bottom edge, where the
# 16px-era sprites stood (the scenes' offsets and collision assume it).
FOOT = 4.0
LIGHT = np.array([-0.56, -0.66, 0.5], dtype=np.float32)
LIGHT /= np.linalg.norm(LIGHT)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], dtype=np.float32) / 16.0


def rgb(h: str) -> tuple[int, int, int]:
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


class Art:
    """An art-pixel canvas of materials and shades. [param ramps] maps each
    material name to its colours, dark to light."""

    def __init__(self, w: int, h: int, ramps: dict[str, list[str]], seed: int) -> None:
        self.w, self.h = w, h
        self.names = list(ramps)
        self.ramps = [np.array([rgb(c) for c in ramps[n]], dtype=np.uint8) for n in self.names]
        self.pw, self.ph = w * S, h * S
        self.mat = np.full((self.ph, self.pw), -1, np.int16)
        self.val = np.zeros((self.ph, self.pw), np.float32)
        # the y of the surface normal where foliage was painted (-1 faces up),
        # for snow to settle on
        self.up = np.zeros((self.ph, self.pw), np.float32)
        self.rng = np.random.default_rng(seed)
        self.Y, self.X = grid(w, h)
        # per-material dither strength (fraction of a ramp step)
        self.dither = {n: 0.32 for n in self.names}
        # which shape painted each pixel (one number per put(), counting up
        # as the painter works back to front), for the finish's creases
        self.layer = np.full((self.ph, self.pw), -1, np.int32)
        self._shapes = 0
        # materials that are flowers and fruit: they keep every pixel
        self.accents = {n for n in self.names if accent(n)}
        # a crown or a bush is lit as big soft forms (planes()); blades,
        # fronds and stems keep their own light: False there
        self.massed = True
        self.soft = PLANE_SOFT

    def inside(self, x: int, y: int) -> bool:
        """Whether canvas pixel (x, y) is on the canvas."""
        return 0 <= x < self.pw and 0 <= y < self.ph

    def m(self, name: str) -> int:
        return self.names.index(name)

    # ------------------------------------------------------------ painting

    def put(self, mask: np.ndarray, mat: str, val) -> None:
        if not mask.any():
            return
        self.mat[mask] = self.m(mat)
        self._shapes += 1
        self.layer[mask] = self._shapes
        if isinstance(val, np.ndarray):
            self.val[mask] = val[mask]
        else:
            self.val[mask] = val

    def shade(self, mask: np.ndarray, delta) -> None:
        """Moves the shade of what is already painted under [param mask]."""
        m = mask & (self.mat >= 0)
        if isinstance(delta, np.ndarray):
            self.val[m] += delta[m]
        else:
            self.val[m] += delta

    def recolor(self, mask: np.ndarray, mat: str) -> None:
        m = mask & (self.mat >= 0)
        self.mat[m] = self.m(mat)

    # ------------------------------------------------------------ shapes

    def ellipse(self, cx: float, cy: float, rx: float, ry: float) -> np.ndarray:
        return ((self.X + 0.5 - cx) / rx) ** 2 + ((self.Y + 0.5 - cy) / ry) ** 2 <= 1.0

    def capsule(self, x0: float, y0: float, x1: float, y1: float, r0: float, r1: float | None = None) -> tuple[np.ndarray, np.ndarray]:
        """A stroke from (x0, y0) to (x1, y1), r0 thick at the start and r1 at
        the end (half widths). Returns the mask and, for every pixel, how far
        along the stroke it lies (0..1) and the x and y of the surface normal
        there, as if the stroke were a round rod (for shading)."""
        if r1 is None:
            r1 = r0
        px, py = self.X + 0.5 - x0, self.Y + 0.5 - y0
        dx, dy = x1 - x0, y1 - y0
        ll = dx * dx + dy * dy
        t = np.clip((px * dx + py * dy) / ll, 0.0, 1.0) if ll > 0 else np.zeros_like(px)
        cxp, cyp = px - t * dx, py - t * dy
        r = r0 + (r1 - r0) * t
        d = np.sqrt(cxp * cxp + cyp * cyp)
        mask = d <= r
        # the surface normal of the stroke as a round rod: from its axis out
        # to the pixel, in half widths
        nx = cxp / np.maximum(r, 0.01)
        ny = cyp / np.maximum(r, 0.01)
        return mask, np.stack([t, np.clip(nx, -1, 1), np.clip(ny, -1, 1)])

    def polyline(self, pts: list[tuple[float, float]], r0: float, r1: float) -> tuple[np.ndarray, np.ndarray]:
        """A tapering stroke through [param pts]: the union of its segments,
        with t running 0..1 over the whole length."""
        lens = [math.dist(pts[i], pts[i + 1]) for i in range(len(pts) - 1)]
        total = sum(lens) or 1.0
        mask = np.zeros((self.ph, self.pw), bool)
        tt = np.zeros((self.ph, self.pw), np.float32)
        nx = np.zeros((self.ph, self.pw), np.float32)
        ny = np.zeros((self.ph, self.pw), np.float32)
        best = np.full((self.ph, self.pw), 1e9, np.float32)
        run = 0.0
        for i, ln in enumerate(lens):
            ta, tb = run / total, (run + ln) / total
            ra, rb = r0 + (r1 - r0) * ta, r0 + (r1 - r0) * tb
            m, info = self.capsule(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], ra, rb)
            d = info[1] ** 2 + info[2] ** 2
            take = m & (d < best)
            tt[take] = ta + (tb - ta) * info[0][take]
            nx[take] = info[1][take]
            ny[take] = info[2][take]
            best[take] = d[take]
            mask |= m
            run += ln
        return mask, np.stack([tt, nx, ny])

    def blob(self, cx: float, cy: float, r: float, spikes: int, spike: float, seed: int, squash: float = 1.0) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
        """A ragged round clump: radius r, its rim broken into [param spikes]
        points that reach out by up to [param spike] of r (needle tips, leaf
        edges). Returns the mask and the normal's x and y over it."""
        rng = np.random.default_rng(seed)
        x0, x1 = int(max(0, cx - r * 1.6 - 1)) * S, int(min(self.w, cx + r * 1.6 + 2)) * S
        y0, y1 = int(max(0, cy - r * 1.6 * squash - 1)) * S, int(min(self.h, cy + r * 1.6 * squash + 2)) * S
        mask = np.zeros((self.ph, self.pw), bool)
        nx = np.zeros((self.ph, self.pw), np.float32)
        ny = np.zeros((self.ph, self.pw), np.float32)
        if x1 <= x0 or y1 <= y0:
            return mask, nx, ny
        X = self.X[y0:y1, x0:x1] + 0.5 - cx
        Y = (self.Y[y0:y1, x0:x1] + 0.5 - cy) / squash
        ang = np.arctan2(Y, X)
        d = np.sqrt(X * X + Y * Y)
        k = max(3, int(round(spikes * FINE_SPIKES)))
        phase = rng.random() * 6.283
        amp = rng.random(k) * spike * 0.85
        # a spike at each of k angles, sharpened
        a = (ang + phase) / 6.283 * k
        i0 = np.floor(a).astype(int) % k
        f = a - np.floor(a)
        tri = 1.0 - np.abs(f - 0.5) * 2.0
        rim = r * (1.0 - spike * 0.35 + amp[i0] * tri ** 2.2)
        inside = d <= rim
        mask[y0:y1, x0:x1] = inside
        nx[y0:y1, x0:x1] = np.clip(X / np.maximum(rim, 0.5), -1, 1)
        ny[y0:y1, x0:x1] = np.clip(Y / np.maximum(rim, 0.5), -1, 1)
        return mask, nx, ny

    # ------------------------------------------------------------ light

    @staticmethod
    def diffuse(nx: np.ndarray, ny: np.ndarray, nz: np.ndarray | None = None) -> np.ndarray:
        """Lambert light for a normal (screen x right, y down, z to the viewer),
        0..1."""
        if nz is None:
            nz = np.sqrt(np.clip(1.0 - nx * nx - ny * ny, 0.0, 1.0))
        return np.clip(nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2], 0.0, 1.0)

    # ------------------------------------------------------------ output

    def render(self, outline: bool = True, outline_mats: dict[str, str] | None = None) -> np.ndarray:
        """Turns shades into colours: each material's ramp, with an ordered
        dither seam between steps, and an outline one pixel outside the shape
        in the darkest colour of the material it borders. With FINISH on
        (the default) the storybook finish is laid on first: see finish()."""
        h, w = self.ph, self.pw
        ramps = self.ramps
        val = self.val
        dither = self.dither
        if CLEAN:
            self.quiet_scraps()
            self.quiet_snow()
            ramps = [plane_ramp(r, leafy(n)) for n, r in zip(self.names, self.ramps)]
            val = self.planes()
            dither = {n: 0.0 for n in self.dither}
        elif FINISH:
            ramps = [restyle(r, 1.0 if leafy(n) else 0.45) for n, r in zip(self.names, self.ramps)]
            val = self.finish()
            dither = {n: d * FINISH_DITHER for n, d in self.dither.items()}
        out = np.zeros((h, w, 4), np.uint8)
        bay = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w] - 0.47
        step = np.full((h, w), -1, np.int16)
        for i, name in enumerate(self.names):
            m = self.mat == i
            if not m.any():
                continue
            n = len(ramps[i])
            v = np.clip(val, 0.0, 1.0) * (n - 1) + bay * dither[name]
            step[m] = np.clip(np.floor(v + 0.5), 0, n - 1).astype(np.int16)[m]
        if CLEAN:
            step = self.settle(step)
            step = self.grain(step)
        for i in range(len(self.names)):
            m = self.mat == i
            if m.any():
                out[m, :3] = ramps[i][step[m]]
                out[m, 3] = 255
        if outline:
            opaque = self.mat >= 0
            p = np.pad(opaque, 1)
            pm = np.pad(self.mat, 1, constant_values=-1)
            edge = ~opaque & (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:])
            # prefer the neighbour below / right (the shaded side)
            src = np.where(p[:-2, 1:-1], pm[:-2, 1:-1], -1)
            src = np.where(p[1:-1, :-2], pm[1:-1, :-2], src)
            src = np.where(p[1:-1, 2:], pm[1:-1, 2:], src)
            src = np.where(p[2:, 1:-1], pm[2:, 1:-1], src)
            # a gap a pixel wide between two stems or leaves is their shade,
            # not an outline
            hole = edge & p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
            gap = edge & ((p[:-2, 1:-1] & p[2:, 1:-1]) | (p[1:-1, :-2] & p[1:-1, 2:]))
            for i, name in enumerate(self.names):
                e = edge & (src == i)
                if not e.any():
                    continue
                target = outline_mats.get(name, name) if outline_mats else name
                ink = ramps[self.m(target)][0]
                if CLEAN:
                    ink = plane_ink(ink)
                elif FINISH:
                    ink = outline_ink(ink)
                out[e, :3] = ink
                out[e, 3] = 255
                if CLEAN and leafy(name) and name not in self.accents:
                    out[e & gap, :3] = ramps[i][0]
                    out[e & hole, :3] = ramps[i][min(1, len(ramps[i]) - 1)]
        return out

    def _leaf_ids(self) -> list[int]:
        return [i for i, n in enumerate(self.names) if leafy(n) and n not in self.accents]

    def quiet_scraps(self) -> None:
        """Bits of limb a few pixels big that show between the leaves read as
        dirt, not as wood: they take the leaf beside them."""
        leaf = np.isin(self.mat, self._leaf_ids())
        wood = (self.mat >= 0) & np.isin(self.mat, [i for i, n in enumerate(self.names) if n in SCRAP_WOOD])
        if not leaf.any() or not wood.any():
            return
        for ys, xs in components(wood):
            if len(ys) > SCRAP_SIZE * S * S:
                continue
            near: list[tuple[int, int]] = []
            open_side = 0
            for y, x in zip(ys, xs):
                for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    a, b = y + dy, x + dx
                    if not self.inside(b, a) or self.mat[a, b] < 0:
                        open_side += 1
                    elif leaf[a, b]:
                        near.append((a, b))
            if len(near) < len(ys) or open_side > len(ys) // 2:
                continue
            v = float(np.mean([self.val[p] for p in near]))
            a, b = near[len(near) // 2]
            self.mat[ys, xs] = self.mat[a, b]
            self.layer[ys, xs] = self.layer[a, b]
            self.val[ys, xs] = v - 0.08

    def quiet_snow(self) -> None:
        """Snow lies in drifts, not in specks: a crumb of it a pixel or three
        big goes back to the needles it lay on, and a crumb of needles inside
        a drift goes under."""
        if "snow" not in self.names:
            return
        leaf_ids = self._leaf_ids()
        for of, others in ((self.mat == self.m("snow"), leaf_ids), (np.isin(self.mat, leaf_ids), [self.m("snow")])):
            if not of.any():
                continue
            limit = (SNOW_CRUMB if len(others) != 1 or others[0] != self.m("snow") else 2) * S * S
            for ys, xs in components(of):
                if len(ys) > limit:
                    continue
                near = [(a, b) for y, x in zip(ys, xs) for a, b in ((y + 1, x), (y - 1, x), (y, x - 1), (y, x + 1))
                        if self.inside(b, a) and self.mat[a, b] in others]
                if near:
                    a, b = near[0]
                    self.mat[ys, xs], self.layer[ys, xs], self.val[ys, xs] = self.mat[a, b], self.layer[a, b], self.val[a, b]

    def planes(self) -> np.ndarray:
        """The shades for the clean look (docs/LOOK_TEST.md, stage 3): the
        crown is first lit as a few big soft forms, each clump only leans on
        that a little, and in the shade the clumps fold together into one
        quiet mass. A clump in the light still gets a thin fold below the one
        that overhangs it, so foliage reads as clumps and not as speckle."""
        v = np.clip(0.5 + (self.val - 0.5) * 1.12, 0.0, 1.0)
        leaf = np.isin(self.mat, self._leaf_ids())
        if not leaf.any() or not self.massed:
            return v.astype(np.float32)
        broad = masked_blur(v, leaf, self.soft * S)
        lit = np.clip((broad - 0.22) / 0.3, 0.0, 1.0)
        own = PLANE_OWN * (0.6 + 0.4 * lit)
        v = np.where(leaf, broad + (v - broad) * own, v)
        lay = np.where(self.mat >= 0, self.layer, -2)
        up = np.full_like(lay, -2)
        up[S:] = lay[:-S]
        leaf_up = np.zeros_like(leaf)
        leaf_up[S:] = leaf[:-S]
        fold = leaf & leaf_up & (up > lay)
        v = np.where(fold, v - PLANE_FOLD * (0.45 + 0.55 * lit), v)
        return np.clip(v, 0.0, 1.0).astype(np.float32)

    def settle(self, step: np.ndarray) -> np.ndarray:
        """Lone pixels and nicks inside a plane of leaves take the tone most
        of their neighbours have."""
        leaf = np.isin(self.mat, self._leaf_ids())
        for _ in range(2):
            ps = np.pad(np.where(leaf, step, -9), 1, constant_values=-9)
            near = np.stack([ps[1 + dy:self.ph + 1 + dy, 1 + dx:self.pw + 1 + dx]
                             for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx])
            same = (near == step).sum(axis=0)
            count = np.stack([(near == k).sum(axis=0) for k in range(PLANE_STEPS)])
            step = np.where(leaf & (same <= (1 if self.massed else 0)), count.argmax(axis=0), step).astype(np.int16)
        # bark: a plate or a crack is never one stray pixel
        for i, name in enumerate(self.names):
            if name != "bark":
                continue
            wood = self.mat == i
            for k in range(PLANE_STEPS):
                for ys, xs in components(wood & (step == k)):
                    if len(ys) <= 2 * S:
                        beside = [step[a, b] for y, x in zip(ys, xs) for a, b in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1))
                                  if self.inside(b, a) and wood[a, b] and step[a, b] != k]
                        if beside:
                            step[ys, xs] = max(set(beside), key=beside.count)
        return step

    def grain(self, step: np.ndarray) -> np.ndarray:
        """The detail only game resolution can carry: inside each plane of
        foliage, small leaves (or needle pairs) set on a loose jittered grid,
        lit on the upper left and shaded under, so a crown is made of leaves
        and not of smooth paint. Edges, folds and flowers are left alone."""
        leaf = np.isin(self.mat, self._leaf_ids())
        if not leaf.any() or not self.massed:
            return step
        rng = np.random.default_rng(self.pw * 31 + self.ph * 7 + len(self.names))
        out = step.copy()
        for i in self._leaf_ids():
            name = self.names[i]
            if name in self.accents:
                continue
            of = self.mat == i
            top = len(self.ramps[i])
            top = min(top, PLANE_STEPS) - 1
            needles = "needle" in name
            marks = NEEDLE_MARKS if needles else LEAF_MARKS
            for gy in range(1, self.ph - 4, GRAIN_DY):
                for gx in range(1 + (gy // GRAIN_DY % 2) * (GRAIN_DX // 2), self.pw - 4, GRAIN_DX):
                    y = gy + int(rng.integers(2))
                    x = gx + int(rng.integers(2))
                    mark = marks[int(rng.integers(len(marks)))]
                    pts = [(y + dy, x + dx, d) for dx, dy, d in mark]
                    if not all(self.inside(b, a) and of[a, b] for a, b, _d in pts):
                        continue
                    base = step[y, x]
                    if any(abs(int(step[a, b]) - int(base)) > 0 for a, b, _d in pts):
                        continue
                    for a, b, d in pts:
                        out[a, b] = max(0, min(top, base + d))
        return out

    def finish(self) -> np.ndarray:
        """The storybook finish, on the shades (the colours come after):

        - more contrast between the lit and the shaded side of the crown;
        - a crease: where a shape painted later (in front) overhangs one
          behind it, the pixel just below its lower edge falls into its
          shadow, so every clump of needles or leaves reads on its own;
        - a rim: the pixels of a shape that face the light (open air or a
          shape behind above them or to their left) step up toward full sun.
        Returns the new shades; self.val is left as painted."""
        v = np.clip(0.5 + (self.val - 0.5) * FINISH_CONTRAST, 0.0, 1.0)
        opaque = self.mat >= 0
        lay = np.where(opaque, self.layer, -2)
        leaf_ids = [i for i, n in enumerate(self.names) if leafy(n)]
        leaf = np.isin(self.mat, leaf_ids)

        def shifted(a: np.ndarray, dy: int, dx: int, fill) -> np.ndarray:
            out = np.full_like(a, fill)
            ys = slice(max(dy, 0), self.ph + min(dy, 0))
            yd = slice(max(-dy, 0), self.ph + min(-dy, 0))
            xs = slice(max(dx, 0), self.pw + min(dx, 0))
            xd = slice(max(-dx, 0), self.pw + min(-dx, 0))
            out[ys, xs] = a[yd, xd]
            return out

        up = shifted(lay, 1, 0, -2)
        upleft = shifted(lay, 1, 1, -2)
        left = shifted(lay, 0, 1, -2)
        # crease: the shape above (or above-left) is in front of this one
        leaf_up = shifted(leaf, 1, 0, False)
        front = ((up > lay) & leaf_up) | ((upleft > lay) & shifted(leaf, 1, 1, False) & (up >= 0))
        crease = leaf & front
        v = np.where(crease, np.minimum(v * 0.45, 0.16), v)
        # rim: open to the light above or to the left, on the lit side
        open_up = (up < lay)
        open_left = (left < lay)
        rim = opaque & ~crease & (open_up | (open_left & (upleft < lay))) & (v > 0.38)
        v = np.where(rim, np.minimum(v + FINISH_RIM, 1.0), v)
        return v.astype(np.float32)


# The storybook finish (Art.render): saturated, hue-shifted ramps in fewer,
# bigger steps; cleaner bands; creases under every clump; lit rims; a dark,
# tinted outline. FINISH = False paints the trees as they were before it.
FINISH = True
FINISH_STEPS = 6          # a long ramp is cut down to this many colours
FINISH_DITHER = 0.4       # of the painter's dither
FINISH_CONTRAST = 1.18
FINISH_RIM = 0.2
WARM_HUE = 52 / 360       # sunlit steps lean toward yellow
COOL_HUE = 205 / 360      # shaded steps lean toward blue


# materials that are wood, snow or ground, not foliage or flowers: no creases,
# and a gentler recolour (bark keeps its own colour)
WOODY = {"bark", "fissure", "limb", "deadlimb", "twig", "stem", "cone", "snow", "soil", "root", "cut", "char",
         "patch", "snag", "trunk", "wood", "rock", "dead", "scar"}


# The clean look (docs/LOOK_TEST.md, Look Test C stage 3): no dither, few and
# big planes of colour, and a shade side that stays quiet and never goes
# black. CLEAN = False paints the storybook finish above instead.
CLEAN = True
PLANE_STEPS = 5     # colours in a material's ramp
PLANE_SOFT = 2.2    # how wide the big forms are blurred (art pixels)
PLANE_OWN = 1.15    # how much of its own light a clump keeps
PLANE_LOW = 0.2     # where in the painter's ramp the darkest leaf colour sits
PLANE_FOLD = 0.3    # how dark the fold under a clump is
SCRAP_WOOD = {"bark", "limb", "fissure", "twig", "deadlimb"}
SCRAP_SIZE = 14
SNOW_CRUMB = 4
FINE_SPIKES = 1.7   # rim teeth for each one the painter asks for
# one small leaf or needle pair: (dx, dy, steps up or down the ramp)
LEAF_MARKS = [((0, 0, 1), (1, 0, 1), (0, 1, 1), (2, 1, -1), (1, 2, -1)),
              ((1, 0, 1), (2, 0, 1), (0, 1, 1), (1, 2, -1), (2, 1, -1)),
              ((0, 0, 1), (1, 1, 1), (0, 1, -1), (1, 2, -1))]
NEEDLE_MARKS = [((0, 0, 1), (1, 1, 1), (2, 2, -1)), ((2, 0, 1), (1, 1, 1), (0, 2, -1)),
                ((1, 0, 1), (1, 1, 1), (2, 2, -1), (0, 2, -1))]
GRAIN_DX, GRAIN_DY = 5, 4


def accent(name: str) -> bool:
    """Flowers, fruit and the like, by material name."""
    return name.startswith("f_") or name in {"flower", "center", "berry", "bract", "redbud_bloom", "buckeye_flower", "apple_bloom",
                                             "apple_fruit", "buckeye_fruit", "pod", "fluff", "bur", "catkin", "cone", "snow"}


def components(mask: np.ndarray) -> list[tuple[np.ndarray, np.ndarray]]:
    """The 8-connected pieces of a mask, each as its (rows, columns)."""
    todo = mask.copy()
    h, w = mask.shape
    out = []
    for y0, x0 in zip(*np.nonzero(mask)):
        if not todo[y0, x0]:
            continue
        todo[y0, x0] = False
        stack, got = [(y0, x0)], []
        while stack:
            y, x = stack.pop()
            got.append((y, x))
            for a in range(max(0, y - 1), min(h, y + 2)):
                for b in range(max(0, x - 1), min(w, x + 2)):
                    if todo[a, b]:
                        todo[a, b] = False
                        stack.append((a, b))
        out.append((np.array([p[0] for p in got]), np.array([p[1] for p in got])))
    return out


def masked_blur(v: np.ndarray, mask: np.ndarray, sigma: float) -> np.ndarray:
    """A gaussian blur that only looks at the pixels in [param mask]."""
    r = max(1, int(math.ceil(sigma * 2.5)))
    k = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2)

    def blur(a: np.ndarray) -> np.ndarray:
        p = np.pad(a, r)
        p = np.apply_along_axis(np.convolve, 0, p, k, "same")
        p = np.apply_along_axis(np.convolve, 1, p, k, "same")
        return p[r:-r, r:-r]
    m = mask.astype(np.float64)
    return blur(np.where(mask, v, 0.0)) / np.maximum(blur(m), 1e-6)


def plane_ramp(ramp: np.ndarray, leaf: bool) -> np.ndarray:
    """A material's ramp for the clean look: PLANE_STEPS colours, spread over
    the painter's own ramp but starting above its deepest shade, then given
    the game's colour rule (tools/art32/vivid.py)."""
    n = len(ramp)
    lo = PLANE_LOW if leaf else 0.14
    mid = ramp[n // 2].astype(int)
    warm = leaf and mid[0] >= mid[1]
    if warm:
        lo = 0.32  # fall colours: their deep end is maroon, not shade
    at = np.linspace(lo, 1.0, min(PLANE_STEPS, n)) * (n - 1)
    i0 = np.floor(at).astype(int)
    i1 = np.minimum(i0 + 1, n - 1)
    f = (at - i0)[:, None]
    mixed = np.round(ramp[i0] * (1 - f) + ramp[i1] * f).astype(np.uint8)
    if warm:
        # gold and russet stay gold and russet in the shade: a cool shade, or
        # the rule's turn from olive to spring green, would make them green
        return restyle(mixed, 0.15)
    return vivid.vivid_rgb8(restyle(mixed, 0.8 if leaf else 0.4), include_road_foam=False)


def plane_ink(c: np.ndarray) -> np.ndarray:
    """The outline: the shade colour pulled toward the plum ink that people
    and props are outlined in, so all of them share an edge."""
    ink = np.array([38.0, 30.0, 40.0])
    return np.round(c * 0.42 + ink * 0.42).astype(np.uint8)


def leafy(name: str) -> bool:
    return not any(k in WOODY for k in name.split("_"))


def _toward(h: float, target: float, amount: float) -> float:
    d = (target - h + 0.5) % 1.0 - 0.5
    return (h + d * amount) % 1.0


def restyle(ramp: np.ndarray, k: float = 1.0) -> np.ndarray:
    """A ramp dark to light, recoloured the way a pixel artist would ramp
    it: the shade cooler and bluer, the light warmer and yellower, more
    saturated through the middle, the top step brighter, and a long ramp
    cut to FINISH_STEPS colours so the light falls in a few clear bands."""
    import colorsys
    n = len(ramp)
    if n > FINISH_STEPS + 1:
        pick = np.round(np.linspace(0, n - 1, FINISH_STEPS)).astype(int)
        ramp = ramp[pick]
        n = len(ramp)
    out = np.zeros_like(ramp)
    for i, c in enumerate(ramp):
        t = i / max(1, n - 1)
        hh, ss, vv = colorsys.rgb_to_hsv(*(c / 255.0))
        if ss > 0.08:
            if t < 0.5:
                hh = _toward(hh, COOL_HUE, (0.5 - t) * 2 * 0.16 * k)
            else:
                hh = _toward(hh, WARM_HUE, (t - 0.5) * 2 * 0.14 * k)
            ss = min(1.0, ss * (1.0 + k * (0.12 + 0.22 * math.sin(math.pi * t))))
        vv = min(1.0, vv * (1.0 + k * (-0.1 + 0.2 * t ** 1.5)))
        out[i] = np.round(np.array(colorsys.hsv_to_rgb(hh, ss, vv)) * 255)
    return out


def outline_ink(c: np.ndarray) -> np.ndarray:
    """The outline: the material's darkest colour, darker still and a little
    more saturated, so the silhouette reads against any ground."""
    import colorsys
    hh, ss, vv = colorsys.rgb_to_hsv(*(c / 255.0))
    return np.round(np.array(colorsys.hsv_to_rgb(hh, min(1.0, ss * 1.15), vv * 0.62)) * 255).astype(np.uint8)


def scale2x(a: np.ndarray) -> np.ndarray:
    """EPX / Scale2x, as the rest of the game's art was doubled."""
    h, w = a.shape[:2]
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), mode="edge")
    c = p[1:-1, 1:-1]
    up, down = p[:-2, 1:-1], p[2:, 1:-1]
    left, right = p[1:-1, :-2], p[1:-1, 2:]

    def eq(x: np.ndarray, y: np.ndarray) -> np.ndarray:
        return np.all(x == y, axis=-1)

    ul, ur, dl, dr = c.copy(), c.copy(), c.copy(), c.copy()
    m = eq(left, up) & ~eq(left, down) & ~eq(up, right)
    ul[m] = up[m]
    m = eq(up, right) & ~eq(up, left) & ~eq(right, down)
    ur[m] = right[m]
    m = eq(down, left) & ~eq(down, right) & ~eq(left, up)
    dl[m] = left[m]
    m = eq(right, down) & ~eq(right, up) & ~eq(down, left)
    dr[m] = down[m]
    out = np.zeros((h * 2, w * 2, 4), dtype=np.uint8)
    out[0::2, 0::2], out[0::2, 1::2], out[1::2, 0::2], out[1::2, 1::2] = ul, ur, dl, dr
    return out


def grid(w: int, h: int) -> tuple[np.ndarray, np.ndarray]:
    """The y and x, in painting units, of every canvas pixel of a w by h
    painting; adding 0.5 gives the pixel's centre."""
    Y, X = np.mgrid[0:h * S, 0:w * S].astype(np.float32)
    return (Y + 0.5) / S - 0.5, (X + 0.5) / S - 0.5


def voronoi(w: int, h: int, cell_w: float, cell_h: float, seed: int, jitter: float = 0.8, warp: float = 0.0) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Cells of a jittered grid (bark plates, granite blocks): for every pixel,
    the cell it is in, the distance to the cell's edge (in pixels, roughly) and
    the cell's random value 0..1."""
    rng = np.random.default_rng(seed)
    gw, gh = int(w / cell_w) + 3, int(h / cell_h) + 3
    sx = (np.arange(gw)[None, :] - 1 + 0.5 + (rng.random((gh, gw)) - 0.5) * jitter) * cell_w
    sy = (np.arange(gh)[:, None] - 1 + 0.5 + (rng.random((gh, gw)) - 0.5) * jitter) * cell_h
    sx = sx.ravel()
    sy = sy.ravel()
    rv = rng.random(sx.size)
    Y, X = grid(w, h)
    X = X + 0.5
    Y = Y + 0.5
    if warp:
        # wobble the cells so their edges wander like real plates and joints
        X = X + (value_noise(w, h, max(2.0, cell_w * 0.8), seed + 7) - 0.5) * warp * cell_w
        Y = Y + (value_noise(w, h, max(2.0, cell_h * 0.6), seed + 8) - 0.5) * warp * cell_h
    # anisotropic distance: plates are taller than wide
    ax = 1.0 / cell_w
    ay = 1.0 / cell_h
    d1 = np.full((h * S, w * S), 1e9, np.float32)
    d2 = np.full((h * S, w * S), 1e9, np.float32)
    idx = np.zeros((h * S, w * S), np.int32)
    for k in range(sx.size):
        d = ((X - sx[k]) * ax) ** 2 + ((Y - sy[k]) * ay) ** 2
        closer = d < d1
        d2 = np.where(closer, d1, np.minimum(d2, d))
        idx = np.where(closer, k, idx)
        d1 = np.where(closer, d, d1)
    edge = (np.sqrt(d2) - np.sqrt(d1)) * min(cell_w, cell_h) * 0.5
    return idx, edge, rv[idx]


def value_noise(w: int, h: int, cell: float, seed: int) -> np.ndarray:
    """Smooth noise 0..1 with one lattice point every [param cell] pixels."""
    rng = np.random.default_rng(seed)
    gh, gw = int(h / cell) + 3, int(w / cell) + 3
    lat = rng.random((gh, gw)).astype(np.float32)
    ys = np.maximum((np.arange(h * S) + 0.5) / S - 0.5, 0) / cell
    xs = np.maximum((np.arange(w * S) + 0.5) / S - 0.5, 0) / cell
    y0 = ys.astype(int)
    x0 = xs.astype(int)
    fy = ys - y0
    fx = xs - x0
    fy = (fy * fy * (3 - 2 * fy))[:, None]
    fx = (fx * fx * (3 - 2 * fx))[None, :]
    a = lat[y0][:, x0] * (1 - fx) + lat[y0][:, x0 + 1] * fx
    b = lat[y0 + 1][:, x0] * (1 - fx) + lat[y0 + 1][:, x0 + 1] * fx
    return (a * (1 - fy) + b * fy).astype(np.float32)
