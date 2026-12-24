"""The park's plants, kind by kind: what each looks like, season by season.

KINDS maps a picture's name to its Kind: where the picture goes, its size, and
the function that grows it for a season. Sizes, feet and names are those the
scenes already use, so nothing in the maps moves.
"""
from __future__ import annotations

import math
import zlib
from dataclasses import dataclass, field
from typing import Callable

import numpy as np

import grow as G
from mesh import UP, Mesh, norm

A = "assets/sprites/ahwahnee/"
GP = "assets/sprites/glacier/"
MG = "assets/sprites/mariposa_grove/"
SPRING, SUMMER, FALL, WINTER = "spring", "summer", "fall", "winter"
TREE_FOOT, PLANT_FOOT = 6, 2


@dataclass
class Kind:
    name: str
    size: tuple[int, int]
    grow: Callable
    base: str = SUMMER              # the season the plain picture shows
    extra: tuple[str, ...] = ()     # the seasons with a picture of their own
    folder: str = A
    seasons: str = A + "seasons/"
    foot: int = TREE_FOOT           # rows under the foot, the outline's among them
    pitch: float = 12.0             # how far down you look on it, in degrees
    snow: bool = False              # green in winter, with snow lying on it
    look: dict = field(default_factory=dict)  # for pixels.draw()
    seed: int = 0

    def rng(self):
        return np.random.default_rng(self.seed or zlib.crc32(self.name.encode()))

    def path(self, season: str) -> str:
        if season == self.base:
            return self.folder + self.name + ".png"
        if "/" in self.name:
            place, _, file = self.name.rpartition("/")
            return self.folder + "%s/seasons/%s_%s.png" % (place, file, season)
        return self.seasons + "%s_%s.png" % (self.name, season)


KINDS: dict[str, Kind] = {}


def add(name: str, size, grow, **kw) -> None:
    KINDS[name] = Kind(name, size, grow, **kw)


def room(size, foot=TREE_FOOT) -> tuple[float, float]:
    """Half the width and the height a plant has, in units."""
    return size[0] / 2 / 2 - 1.2, (size[1] - foot) / 2 - 1.2


# ------------------------------------------------------------------ the pines

def pine_kind(name, size, extra=(WINTER,), **spec) -> None:
    half, tall = room(size)
    low = spec.pop("low")
    bark = spec.pop("bark")
    kw = dict(top=tall * spec.pop("reach", 0.97), low=tall * low, half=half)
    folder, snow = spec.pop("folder", A), bool(extra)

    def grow(rng, season):
        m = G.pine(rng, relief=bark[0](rng, **bark[2]), **kw, **spec)
        return rename(m, bark=bark[1], fissure=bark[3])
    add(name, size, grow, extra=tuple(extra), folder=folder, snow=snow)


def rename(m: Mesh, **names) -> Mesh:
    m.mats = [names.get(n, n) for n in m.mats]
    return m


PUZZLE = (G.plates, "ponderosa_bark", dict(wide=3.0, tall=7.5, deep=0.45, gap=0.26, vary=0.22), "ponderosa_fissure")
PINK = (G.plates, "jeffrey_bark", dict(wide=2.7, tall=6.5, deep=0.45, gap=0.27, vary=0.2), "ponderosa_fissure")
BLACKJACK = (G.plates, "blackjack_bark", dict(wide=1.9, tall=4.0, deep=0.5, gap=0.3), "ponderosa_fissure")
SUGAR = (G.plates, "sugar_bark", dict(wide=1.9, tall=7.0, deep=0.45, gap=0.26), "ponderosa_fissure")
SCALY = (G.plates, "lodgepole_bark", dict(wide=1.5, tall=2.4, deep=0.18, gap=0.12, vary=0.2), "ponderosa_fissure")
SQUARES = (G.plates, "wwp_bark", dict(wide=1.7, tall=2.2, deep=0.4, gap=0.2, vary=0.2), "ponderosa_fissure")
CORKY = (G.plates, "douglas_bark", dict(wide=1.7, tall=8.0, deep=0.6, gap=0.3), "ponderosa_fissure")
GRAY = (G.plates, "gray_bark", dict(wide=1.7, tall=3.6, deep=0.4, gap=0.26), "ponderosa_fissure")

# ponderosa: long needles in brushes at the ends of open, crooked limbs over a
# bole of cinnamon plates; the young "blackjack" (c) dark-barked and pointed
POND = dict(needle="ponderosa_needle", tuft=(2.7, 4.0), per=40, wide=0.17, gap=2.7, tufts=5, start=0.42)
pine_kind("tree_ponderosa_a", (128, 256), low=0.47, shape=[(0, 18), (0.25, 24), (0.55, 26), (0.8, 21), (1, 9)], r0=3.7, lean=-1.5, flat_top=0.5,
          bark=PUZZLE, cones=6, thin=0.12, **POND)
pine_kind("tree_ponderosa_b", (128, 256), low=0.43, shape=[(0, 20), (0.3, 24), (0.6, 20), (0.85, 13), (1, 5)], r0=3.5, lean=1, bark=PUZZLE, cones=5,
          thin=0.1, **POND)
pine_kind("tree_ponderosa_c", (128, 256), low=0.22, reach=0.92, shape=[(0, 19), (0.3, 18), (0.6, 13), (0.85, 7.5), (1, 3)], r0=2.8, bark=BLACKJACK,
          drop=(0.3, -0.1), **{**POND, "gap": 2.3, "tuft": (2.3, 3.3)})
pine_kind("tree_ponderosa_d", (128, 256), low=0.56, shape=[(0, 13), (0.3, 20), (0.6, 21), (0.85, 13), (1, 5)], r0=3.2, lean=2.5, side=0.3, bark=PUZZLE,
          stubs=7, cones=4, thin=0.15, **POND)

JEFF = dict(needle="jeffrey_needle", tuft=(2.5, 3.8), per=38, wide=0.17, gap=2.6, tufts=5, start=0.42)
pine_kind("tree_jeffrey_a", (128, 252), low=0.46, shape=[(0, 16), (0.25, 23), (0.55, 25), (0.8, 20), (1, 10)], r0=3.8, lean=1.2, flat_top=0.4, bark=PINK,
          cones=7, thin=0.1, **JEFF)
pine_kind("tree_jeffrey_b", (116, 220), low=0.36, shape=[(0, 18), (0.3, 22), (0.6, 18), (0.85, 12), (1, 5)], r0=3.3, lean=-0.8, bark=PINK, cones=5, **JEFF)
# the tree of the granite domes, its crown flagged out to leeward
pine_kind("tree_jeffrey_c", (140, 172), low=0.36, shape=[(0, 18), (0.3, 25), (0.65, 23), (1, 11)], r0=4.2, r1=1.2, lean=7, side=0.5, arms=2, flat_top=0.75,
          bark=PINK, drop=(0.2, -0.05), limb_r=1.1, cones=4, thin=0.1, **{**JEFF, "gap": 3.0})
pine_kind("gp_jeffrey_a", (76, 132), extra=(), folder=GP, low=0.34, shape=[(0, 11), (0.35, 15), (0.7, 12.5), (1, 5)], r0=2.8, lean=-1, flat_top=0.3, side=0.2,
          bark=PINK, cones=3, **{**JEFF, "tuft": (1.9, 2.9), "gap": 2.6, "per": 30})
pine_kind("gp_jeffrey_b", (68, 116), extra=(), folder=GP, low=0.3, shape=[(0, 11), (0.4, 13), (0.75, 9.5), (1, 3.5)], r0=2.5, lean=1.2, side=-0.25, bark=PINK,
          cones=2, **{**JEFF, "tuft": (1.8, 2.8), "gap": 2.5, "per": 30})

# sugar pine: a few great level arms reaching out, the long cones at their tips
SUG = dict(needle="sugar_needle", tuft=(2.1, 3.2), per=36, wide=0.16, gap=2.9, tufts=7, start=0.3, drop=(0.16, 0.0), lift=(0.16, 0.2), limb_r=1.05, bark=SUGAR,
           stubs=5, stand=0.35, flat=0.8)
pine_kind("tree_sugar_pine_a", (128, 320), low=0.47, shape=[(0, 17), (0.3, 21), (0.6, 21), (0.85, 17), (1, 8)], r0=4.1, r1=1.0, side=0.35, arms=5, hang=3,
          flat_top=0.6, **SUG)
pine_kind("tree_sugar_pine_b", (128, 320), low=0.42, shape=[(0, 19), (0.3, 20), (0.6, 18), (0.85, 13), (1, 6)], r0=3.8, r1=0.9, lean=-0.8, side=-0.3, arms=4, hang=3,
          **SUG)

# western white pine: slender, short level limbs, long cones high up
WWP = dict(needle="wwp_needle", tuft=(1.8, 2.8), per=32, wide=0.15, gap=2.2, tufts=5, start=0.4, drop=(0.12, 0.0), lift=(0.3, 0.3), limb_r=0.8, bark=SQUARES,
           stand=0.35, flat=0.8)
pine_kind("tree_western_white_pine_a", (88, 264), low=0.38, shape=[(0, 10), (0.3, 14), (0.6, 13), (0.85, 11), (1, 6)], r0=3.0, flat_top=0.4, arms=3, hang=2, **WWP)
pine_kind("tree_western_white_pine_b", (80, 228), low=0.28, shape=[(0, 11), (0.3, 13), (0.6, 11), (0.85, 7.5), (1, 3.5)], r0=2.5, arms=2, hang=2, **WWP)

# lodgepole: ruler-straight, thin scaly bark, a narrow ragged crown
LODGE = dict(needle="lodgepole_needle", tuft=(1.5, 2.3), per=26, wide=0.16, gap=1.75, tufts=5, start=0.4, drop=(0.25, 0.0), lift=(0.4, 0.45), limb_r=0.55, bark=SCALY,
             side_twigs=0.4, flare=0.4, r1=0.5)
for v, size, spec in (
        ("a", (68, 232), dict(low=0.27, shape=[(0, 8), (0.3, 11), (0.7, 8.5), (1, 3)], r0=2.4, stubs=9)),
        ("b", (60, 200), dict(low=0.13, shape=[(0, 10), (0.35, 10), (0.75, 7), (1, 2.6)], r0=2.2, stubs=6)),
        ("c", (52, 152), dict(low=0.07, shape=[(0, 10.5), (0.35, 8), (0.75, 4.6), (1, 1.8)], r0=1.8, stubs=0)),
        ("d", (52, 224), dict(low=0.36, shape=[(0, 6), (0.4, 7.5), (0.8, 5.5), (1, 2.6)], r0=1.8, stubs=12)),
        ("e", (68, 232), dict(low=0.33, shape=[(0, 7), (0.3, 11), (0.65, 11), (0.9, 7), (1, 3)], r0=2.5, stubs=10, lean=4.5))):
    pine_kind("tree_lodgepole_" + v, size, **spec, **LODGE)
YOUNG = {**LODGE, "gap": 1.35, "tuft": (1.2, 1.8), "limb_r": 0.35, "r1": 0.25, "flare": 0.2, "stubs": 0, "per": 22}
pine_kind("tree_lodgepole_sapling_1", (36, 96), low=0.07, shape=[(0, 7.5), (0.4, 5.5), (0.8, 2.6), (1, 1)], r0=0.9, **YOUNG)
pine_kind("tree_lodgepole_sapling_2", (32, 76), low=0.08, shape=[(0, 6.5), (0.45, 4.6), (0.8, 2.2), (1, 0.9)], r0=0.8, **YOUNG)
pine_kind("gp_lodgepole", (36, 112), extra=(), folder=GP, low=0.27, shape=[(0, 6.5), (0.4, 7), (0.8, 5), (1, 2)], r0=1.6, stubs=5, **{**LODGE, "tuft": (1.3, 2.0)})

# gray pine: a leaning, forked trunk and a thin, wispy crown the sky shows through
WISPY = dict(needle="gray_needle", tuft=(2.2, 3.3), per=26, wide=0.13, gap=4.0, tufts=4, start=0.55, drop=(0.35, 0.1), lift=(0.75, 0.6), limb_r=0.75, bark=GRAY,
             thin=0.2, side_twigs=0.4, soft=0.35)
pine_kind("tree_gray_pine_a", (104, 216), extra=(), low=0.34, shape=[(0, 15), (0.4, 19), (0.75, 16), (1, 7)], r0=2.5, lean=7, fork=0.42, cones=7, **WISPY)
pine_kind("tree_gray_pine_b", (104, 216), extra=(), low=0.36, shape=[(0, 14), (0.4, 18), (0.75, 15), (1, 6)], r0=2.4, lean=-6, fork=0.5, cones=6, **WISPY)

# Douglas-fir: a broad dark pyramid, long limbs sweeping down, twigs hanging
DOUG = dict(needle="douglas_needle", tuft=(1.7, 2.5), per=26, wide=0.2, gap=1.9, tufts=6, start=0.2, drop=(0.5, 0.15), lift=(0.35, 0.2), limb_r=0.8, bark=CORKY,
            stand=-0.1, flat=0.8, side_twigs=0.42)
pine_kind("tree_douglas_fir_a", (108, 264), low=0.32, shape=[(0, 20), (0.2, 22), (0.5, 17), (0.8, 9.5), (1, 2.5)], r0=3.8, **DOUG)
pine_kind("tree_douglas_fir_b", (96, 224), low=0.2, shape=[(0, 19), (0.25, 18), (0.55, 13), (0.8, 7.5), (1, 2)], r0=3.0, **DOUG)


# -------------------------------------------------------------- firs, hemlocks

def fir_kind(name, size, extra=(WINTER,), folder=A, **spec) -> None:
    half, tall = room(size)
    low, bark = spec.pop("low"), spec.pop("bark")
    look = spec.pop("look", {})

    def grow(rng, season):
        return rename(G.fir(rng, top=tall * 0.985, low=tall * low, half=half, relief=G.plates(rng, **bark[1]), **spec), bark=bark[0], fissure="ponderosa_fissure")
    add(name, size, grow, extra=tuple(extra), folder=folder, snow=bool(extra), look=look)


SILVER = ("white_fir_bark", dict(wide=1.7, tall=6.0, deep=0.35, gap=0.22))
RED = ("red_fir_bark", dict(wide=1.6, tall=6.5, deep=0.5, gap=0.26))
PURPLE = ("hemlock_bark", dict(wide=1.3, tall=7.0, deep=0.4, gap=0.24))
WF = dict(needle="white_fir_needle", bark=SILVER)
fir_kind("tree_white_fir", (72, 220), low=0.1, shape=[(0, 14.5), (0.25, 13.5), (0.55, 10), (0.8, 6), (1, 1.6)], r0=2.6, whorl=3.7, **WF)
fir_kind("tree_white_fir_b", (64, 184), low=0.05, shape=[(0, 13), (0.25, 12), (0.55, 8.5), (0.8, 5), (1, 1.4)], r0=2.0, whorl=3.3, stubs=0, **WF)
fir_kind("tree_white_fir_c", (84, 252), low=0.24, shape=[(0, 12.5), (0.2, 16.5), (0.5, 14), (0.8, 9.5), (1, 4)], r0=3.2, whorl=4.2, stubs=6, round_top=0.8, **WF)
RF = dict(needle="red_fir_needle", bark=RED, droop=0.05, tip=0.06, flat=0.38)
fir_kind("tree_red_fir_a", (76, 252), low=0.27, shape=[(0, 10), (0.2, 13.5), (0.5, 11.5), (0.8, 7), (1, 1.8)], r0=3.2, whorl=4.0, stubs=7, **RF)
fir_kind("tree_red_fir_b", (68, 216), low=0.16, shape=[(0, 12), (0.25, 13), (0.55, 9.5), (0.8, 5.5), (1, 1.5)], r0=2.6, whorl=3.7, stubs=3, **RF)
fir_kind("tree_red_fir_c", (56, 156), low=0.05, shape=[(0, 11.5), (0.25, 9.5), (0.55, 6.5), (0.8, 3.7), (1, 1.1)], r0=1.7, whorl=3.3, stubs=0, **RF)
fir_kind("gp_red_fir_a", (60, 140), extra=(), folder=GP, low=0.2, shape=[(0, 11.5), (0.3, 10.5), (0.6, 7.5), (0.85, 4.5), (1, 1.3)], r0=2.3, whorl=3.2, **RF)
fir_kind("gp_red_fir_b", (52, 120), extra=(), folder=GP, low=0.2, shape=[(0, 10), (0.3, 9.5), (0.6, 6.5), (0.85, 4), (1, 1.2)], r0=2.1, whorl=3.0, **RF)
# mountain hemlock: every tip hanging, the leader nodding over
HEM = dict(needle="hemlock_needle", bark=PURPLE, droop=0.42, tip=-0.12, flat=0.7, hang=0.5, tuft=(1.4, 2.1), whorl=2.9)
for v, size, spec in (
        ("a", (68, 224), dict(low=0.11, shape=[(0, 11), (0.2, 12.5), (0.5, 9.5), (0.8, 5.5), (1, 1.6)], r0=2.9, nod=5.0)),
        ("b", (60, 184), dict(low=0.06, shape=[(0, 11), (0.25, 10.5), (0.55, 7.5), (0.8, 4), (1, 1.3)], r0=2.2, nod=-4.5)),
        ("c", (52, 132), dict(low=0.05, shape=[(0, 9.5), (0.3, 8), (0.6, 5), (1, 1.2)], r0=1.6, stubs=0, nod=4.0))):
    fir_kind("tree_hemlock_" + v, size, **spec, **HEM)
for v, h, nod in (("a", 118, 3.5), ("b", 100, -3.0), ("c", 84, 3.0)):
    fir_kind("tree_mountain_hemlock_" + v, (40, h), extra=(), folder="assets/sprites/may_lake/", low=0.06,
             shape=[(0, 7.2), (0.3, 6.6), (0.6, 4.4), (1, 1.1)], r0=1.4, stubs=0, nod=nod, **{**HEM, "whorl": 2.6, "tuft": (1.2, 1.8)})


def cedar_kind(name, size, **spec) -> None:
    half, tall = room(size)
    low, reach = spec.pop("low"), spec.pop("reach", 0.98)
    add(name, size, lambda rng, season: rename(G.cedar(rng, top=tall * reach, low=tall * low, half=half, **spec), bark="cedar_bark", fissure="cedar_fissure"),
        extra=(WINTER,), snow=True)


cedar_kind("tree_incense_cedar_a", (80, 224), low=0.28, shape=[(0, 15), (0.2, 16.5), (0.5, 13), (0.78, 8.5), (1, 2.5)], r0=3.6)
cedar_kind("tree_incense_cedar_b", (80, 224), low=0.07, reach=0.95, shape=[(0, 14.5), (0.25, 14.5), (0.55, 11), (0.8, 6.5), (1, 2)], r0=3.0)
cedar_kind("tree_incense_cedar_c", (80, 224), low=0.03, reach=0.77, shape=[(0, 13), (0.3, 13.5), (0.6, 9.5), (0.85, 5), (1, 1.6)], r0=2.4)


# ------------------------------------------------------------------- sequoias

def giant_kind(name, size, extra=(WINTER,), folder=A, after=None, **spec) -> None:
    half, tall = room(size)

    def grow(rng, season):
        kw = dict(spec)
        m = G.giant(rng, top=tall, low=tall * kw.pop("low", 0.5), half=half, **kw)
        if after:
            after(m, rng, half, tall)
        return rename(m, bark="sequoia_bark", fissure="sequoia_fissure")
    add(name, size, grow, extra=tuple(extra), folder=folder, snow=bool(extra))


giant_kind("tree_sequoia_giant_a", (208, 428), r0=15.0, crown_w=42, scars=[(0.35, 78, 2.9)], spike=True)
giant_kind("tree_sequoia_giant_b", (184, 392), r0=13.2, crown_w=37, scars=[(-0.4, 62, 1.9)])
giant_kind("tree_sequoia_giant_c", (160, 352), r0=11.6, crown_w=33, scars=[(0.35, 56, 1.8)])
giant_kind("tree_grizzly_giant", (272, 460), extra=(), r0=20.0, crown_w=38, lean=-16, low=0.6, scars=[(0.4, 80, 4.2), (-0.45, 58, 2.8)], spike=True,
           elbow=(0.52, 1, 0.3), gap=3.8, r1=0.34)
giant_kind("tree_tunnel", (200, 400), extra=(), r0=16.0, crown_w=40, lean=-2, tunnel=(18.0, 22.0), flare=0.42)


def silver_top(a, z0):
    """Bare wood showing where the bark has gone, more of it higher up."""
    def relief(rng, base):
        patch = G.wrap_noise(rng, 6, 9.0)

        def at(ang, s, r):
            out, val, crack = base(ang, s, r)
            return out, val, np.where(patch(ang, s) < (s / a - z0) * 2.0, 2.0, crack)
        return at
    return relief


def snag_kind(name, size, folder=A, bark="snag", crack="snag_dark", **spec) -> None:
    half, tall = room(size)
    reach = spec.pop("reach", 0.93)
    add(name, size, lambda rng, season: rename(G.snag(rng, top=tall * reach, half=half, **spec), bark=bark, fissure=crack), folder=folder)


snag_kind("tree_snag", (48, 160), r0=2.9, r1=1.3)
snag_kind("gp_snag", (44, 108), folder=GP, r0=2.7, r1=1.2, limbs=6, reach=0.9)
snag_kind("tree_burned_snag", (80, 240), folder=MG, bark="burnt", crack="char", r0=6.6, r1=2.6, limbs=7, length=(8, 16), holes=0)


# --------------------------------------------------------------- broadleaf trees

def leafy_kind(name, size, looks: dict, *, base=SUMMER, trunk=16.0, lean=0.0, lobes=16, lobe=(5.5, 8.5), shape=(0.98, 0.98), stems=0, splay=0.5, shell=0.5,
               tiers=0.0, r0=3.0, bark=None, bark_mat="", crack="fissure", crown_low=0.0, taper=0.0, foot=TREE_FOOT, pitch=12.0, snow=False, folder=A, seed=0,
               after=None, look=None, cx=0.0, seasons=None, dome=False, **kw) -> None:
    """[shape]: how much of the room's width and height the crown fills;
    [crown_low]: how far up the crown's lowest leaves hang."""
    half, tall = room(size, foot)
    order = [s for s in (SPRING, SUMMER, FALL, WINTER) if s in looks and s != base]

    def grow(rng, season):
        w, top = half * shape[0], tall * shape[1]
        low = tall * crown_low if crown_low else trunk * 0.8
        centre = [cx * half + lean * 0.5, 0, (low + top) / 2]
        size3 = [w - abs(cx) * half * 0.5, w * 0.8, (top - low) / 2]
        if dome:
            centre[2], size3 = low, [w, w * 0.6, top - low]
        crown = G.clumps(rng, lobes, centre, size3, lobe, shell=shell, floor=0 if dome else low * 0.9, tiers=tiers, taper=taper, dome=dome)
        roots = []
        n = max(1, stems)
        for i in range(n):
            f = (i + 0.5) / n - 0.5 if stems else 0
            s = np.linspace(0, 1, 7)[:, None]
            off = np.array([lean + f * 2 * splay * trunk, rng.normal() * splay * trunk * 0.3 if stems else 0, trunk * (rng.uniform(0.8, 1.1) if stems else 1)])
            p = np.array([f * r0 * 2.2, 0, 0]) + off * np.concatenate([s ** 1.3, s ** 1.3, s], 1)
            p[1:-1] += rng.normal(size=(5, 3)) * [0.35, 0.35, 0] * min(1.0, trunk / 14)
            roots.append(p)
        dress = looks.get(season) or looks[base]
        m = G.broadleaf(rng, dress, roots=roots, crown=crown, bark="bark", r0=r0, relief=bark(rng) if bark else None, half=half, **kw)
        if after:
            after(m, rng, season, half, tall)
        return rename(m, bark=bark_mat, fissure=crack)
    add(name, size, grow, base=base, extra=tuple(order) if seasons is None else seasons, folder=folder, foot=foot, pitch=pitch, snow=snow, look=look or {}, seed=seed)


def on_trees(*pairs, density=1.0, **more) -> dict:
    return dict(leaves=list(pairs), density=density, **more)


BARE = dict(leaves=[])
OAK_BARK = lambda rng: G.plates(rng, 1.7, 3.6, 0.4, 0.17)
for v, lean, cx, tr in (("a", -3.0, 0.04, 17), ("b", 3.5, -0.03, 19), ("c", 2.0, 0.0, 17)):
    leafy_kind("tree_black_oak_" + v, (184, 192), {
        SPRING: on_trees(("oak_spring", 0.93), ("oak_bronze", 0.07), density=0.95), SUMMER: on_trees(("black_oak_leaf", 1)),
        FALL: on_trees(("oak_gold", 0.66), ("oak_russet", 0.34), density=0.93), WINTER: BARE},
        trunk=tr, lean=lean, cx=cx, lobes=24, lobe=(7.5, 11), r0=4.6, bark=OAK_BARK, bark_mat="black_oak_bark", crack="ponderosa_fissure", tuft=2.7, wide=0.5, per=26,
        crown_low=0.26, flare=1.4, shell=0.3, goals=34)
leafy_kind("tree_blue_oak_a", (128, 144), {SUMMER: on_trees(("blue_oak_leaf", 1)), FALL: on_trees(("oak_gold", 0.5), ("oak_russet", 0.5), density=0.9), WINTER: BARE},
           trunk=16, lean=-2, lobes=13, lobe=(5.5, 8.5), r0=3.3, bark=lambda r: G.plates(r, 1.7, 2.2, 0.3, 0.17), bark_mat="blue_oak_bark", crack="blue_oak_check",
           tuft=1.6, per=22, wide=0.3, crown_low=0.32, shape=(0.86, 0.97))
leafy_kind("tree_blue_oak_b", (128, 144), {SUMMER: on_trees(("blue_oak_leaf", 1)), FALL: on_trees(("oak_gold", 0.5), ("oak_russet", 0.5), density=0.9), WINTER: BARE},
           trunk=15, lean=2.5, lobes=12, lobe=(5.5, 8.5), r0=3.3, bark=lambda r: G.plates(r, 1.7, 2.2, 0.3, 0.17), bark_mat="blue_oak_bark", crack="blue_oak_check",
           tuft=1.6, per=22, wide=0.3, crown_low=0.32, shape=(0.94, 0.92))
for v, lean, st in (("a", 0, 3), ("b", 0, 4)):
    leafy_kind("tree_live_oak_" + v, (160, 144), {SUMMER: on_trees(("live_oak_leaf", 1))}, trunk=13, stems=st, splay=0.5, lobes=18, lobe=(6.5, 9.5), r0=2.9,
               bark=lambda r: G.plates(r, 1.7, 2.6, 0.3, 0.18), bark_mat="live_oak_bark", crack="ponderosa_fissure", tuft=1.6, per=26, wide=0.32, crown_low=0.2,
               shape=(0.98, 0.93 if v == "a" else 1.0))
for v, lean in (("a", 0.8), ("b", -0.8)):
    leafy_kind("tree_alder_" + v, (84, 176), {SUMMER: on_trees(("alder_leaf", 1)), FALL: on_trees(("alder_fall", 0.7), ("alder_leaf", 0.3), density=0.85),
                                              WINTER: dict(leaves=[], hang=("catkin", 0.3, 0.75))},
               trunk=27, lean=lean, stems=2, splay=0.09, lobes=14, lobe=(4.5, 7), r0=1.9, bark=lambda r: G.smooth(r, 0.12), bark_mat="alder_bark", crack="live_oak_bark",
               tuft=1.6, per=22, wide=0.34, crown_low=0.36, rise=0.35)


def bracts(n, size=2.4):
    return [("bract", n, size, "bract")]


for v, lean in (("a", 1), ("b", -1.5)):
    leafy_kind("tree_dogwood_bloom_" + v, (96, 112), {
        SPRING: on_trees(("dogwood_leaf", 1), density=0.95, flowers=bracts(26)), SUMMER: on_trees(("dogwood_leaf", 1)),
        FALL: on_trees(("dogwood_fall", 1), density=0.95, flowers=[("berry", 9, 0.8, "berry")]), WINTER: BARE},
        base=SPRING, trunk=14, lean=lean, lobes=13, lobe=(4.6, 6.8), r0=1.8, bark=lambda r: G.smooth(r, 0.05), bark_mat="dogwood_bark", crack="ponderosa_fissure",
        tiers=6.5, tuft=1.6, per=20, wide=0.42, crown_low=0.3, squash=0.5, shape=(0.95, 0.94), flare=0.5)
leafy_kind("tree_redbud", (80, 76), {
    SPRING: on_trees(("redbud_bloom", 1)), SUMMER: on_trees(("redbud_leaf", 1)),
    FALL: on_trees(("redbud_fall", 0.8), ("redbud_leaf", 0.2), density=0.9, hang=("pod", 0.05, 0.9)), WINTER: dict(leaves=[], hang=("pod", 0.16, 0.9))},
    trunk=10, stems=5, splay=0.55, lobes=13, lobe=(3.8, 5.6), r0=1.0, bark_mat="redbud_bark", tuft=1.4, per=16, wide=0.45, crown_low=0.2, flare=0.3)
leafy_kind("tree_buckeye", (128, 100), {
    SPRING: on_trees(("buckeye_leaf", 1), flowers=[("buckeye_flower", 24, 2.2, "candle")]), SUMMER: on_trees(("buckeye_dry", 0.85), ("buckeye_leaf", 0.15), density=0.85),
    FALL: dict(leaves=[], hang=("buckeye_fruit", 0.10, 1.1)), WINTER: dict(leaves=[], hang=("buckeye_fruit", 0.06, 1.1))},
    base=SPRING, trunk=11, stems=4, splay=0.75, lobes=15, lobe=(5, 7.5), r0=1.9, bark=lambda r: G.smooth(r, 0.08), bark_mat="buckeye_bark", crack="live_oak_bark",
    tuft=1.8, per=17, wide=0.5, crown_low=0.18, shape=(0.95, 0.88), flare=0.4)
for v, sh in (("a", (0.96, 0.98)), ("b", (0.84, 1.0))):
    leafy_kind("tree_willow_" + v, (128, 128), {SUMMER: on_trees(("willow_leaf", 1)), FALL: on_trees(("willow_fall", 0.8), ("willow_leaf", 0.2), density=0.95), WINTER: BARE},
               trunk=24, stems=8, splay=0.42, lobes=20, lobe=(4.5, 7), r0=0.95, bark_mat="willow_bark", tuft=2.1, per=22, wide=0.2, crown_low=0.34, rise=0.3, squash=1.3,
               shape=sh, flare=0.2, taper=0.2)
leafy_kind("tree_apple_old", (96, 112), {
    SPRING: on_trees(("apple_bloom", 0.72), ("apple_leaf", 0.28)), SUMMER: on_trees(("apple_leaf", 1), flowers=[("apple_fruit", 12, 0.95, "berry")]),
    FALL: on_trees(("oak_gold", 0.5), ("apple_leaf", 0.5), density=0.92, flowers=[("apple_fruit", 24, 1.35, "berry")]), WINTER: BARE},
    trunk=13, lean=3, lobes=14, lobe=(4.8, 7), r0=2.4, bark=lambda r: G.plates(r, 1.5, 2.6, 0.3, 0.18), bark_mat="apple_bark", crack="ponderosa_fissure", tuft=1.6, per=20,
    wide=0.38, crown_low=0.24, shape=(0.92, 0.86), wobble=0.3)
WB = dict(tuft=2.0, per=30, wide=0.16, bark=lambda r: G.plates(r, 1.4, 2.2, 0.15, 0.1), bark_mat="whitebark_bark", crack="live_oak_bark", soft=0.45, inner=0.1, step=1.7)
leafy_kind("tree_whitebark", (112, 120), {SUMMER: on_trees(("whitebark_needle", 1))}, trunk=17, stems=4, splay=0.6, lobes=13, lobe=(4.2, 6), r0=1.7, crown_low=0.36, shape=(0.88, 0.95), **WB)
leafy_kind("tree_whitebark_b", (96, 148), {SUMMER: on_trees(("whitebark_needle", 1))}, trunk=27, stems=3, splay=0.28, lobes=13, lobe=(4.2, 6), r0=1.7, crown_low=0.42, snow=True,
           seasons=(WINTER,), shape=(0.82, 0.97), **WB)
leafy_kind("tree_whitebark_c", (136, 100), {SUMMER: on_trees(("whitebark_needle", 1))}, trunk=12, stems=4, splay=0.9, lean=5, lobes=13, lobe=(3.9, 5.6), r0=1.7, crown_low=0.26,
           snow=True, seasons=(WINTER,), shape=(0.86, 0.9), cx=0.05, **WB)
MOSSY = lambda r: G.plates(r, 1.6, 4.5, 0.3, 0.17)
for v, size, tr in (("a", (172, 188), 25), ("b", (148, 164), 22)):
    leafy_kind("tree_maple_" + v, size, {SUMMER: on_trees(("maple_leaf", 1)), FALL: on_trees(("maple_fall", 1), density=0.96), WINTER: BARE},
               trunk=tr, lean=1.5, stems=2, splay=0.12, lobes=17, lobe=(7.5, 11), r0=2.7, bark=MOSSY, bark_mat="maple_bark", crack="moss", tuft=2.3, per=20, wide=0.56,
               crown_low=0.3, shape=(0.95, 0.97), goals=28)
for v, size, tr in (("a", (124, 260), 44), ("b", (108, 228), 37)):
    leafy_kind("tree_cottonwood_" + v, size, {SUMMER: on_trees(("cottonwood_leaf", 1)), FALL: on_trees(("cottonwood_fall", 1), density=0.95), WINTER: BARE},
               trunk=tr, lean=-1.5, lobes=18, lobe=(6.5, 9.5), r0=4.2, bark=lambda r: G.plates(r, 1.9, 7.0, 0.6, 0.28), bark_mat="cottonwood_bark", crack="ponderosa_fissure", tuft=1.9,
               per=22, wide=0.42, crown_low=0.4, shape=(0.9, 0.98), rise=0.22, goals=28)
for v, size, tr, r in (("a", (72, 180), 38, 1.7), ("b", (64, 156), 31, 1.5), ("c", (56, 128), 23, 1.3)):
    leafy_kind("tree_aspen_" + v, size, {SUMMER: on_trees(("aspen_leaf", 1)), FALL: on_trees(("aspen_fall", 1), density=0.95), WINTER: BARE},
               trunk=tr, lean=0.8, lobes=19, lobe=(4, 6), r0=r, bark=lambda q: G.smooth(q, 0.1, 0.5, 4.2), bark_mat="aspen_bark", crack="aspen_scar", tuft=2.0, per=24, wide=0.42, tip=0.1,
               crown_low=0.44, shape=(0.84, 0.98), rise=0.25, flare=0.4)


def dead_top(x, h0, h1):
    def after(m, rng, season, half, tall):
        a, b = np.array([x, -3.0, tall * h0]), np.array([x + 0.8, -2.0, tall * h1])
        m.tube(np.stack([a, (a + b) / 2 + [0.7, 0, 0], b]), [1.8, 1.1, 0.3], "deadlimb", 8)
        for f, sd, ln in ((0.5, -1, 5), (0.7, 1, 4)):
            c = a + (b - a) * f
            m.tube(np.stack([c, c + [sd * ln * 0.6, -0.4, 1.2], c + [sd * ln, -0.5, 3.4]]), [0.7, 0.45, 0.2], "deadlimb", 5)
    return after


for v, size, r, lean, x in (("a", (132, 156), 5.6, 4, 4), ("b", (116, 132), 4.8, -5, -5)):
    leafy_kind("tree_juniper_" + v, size, {SUMMER: on_trees(("juniper_leaf", 1))}, trunk=17 if v == "a" else 13, lean=lean, lobes=15, lobe=(5.5, 8), r0=r,
               bark=lambda q: G.fibres(q, 1.7, 12, 0.7, 0.24, 0.3), bark_mat="juniper_bark", crack="cedar_fissure", tuft=1.6, per=30, wide=0.3, crown_low=0.26, flare=1.6,
               shape=(0.88, 0.86), after=dead_top(x, 0.5, 0.99), snow=True, seasons=(WINTER,), soft=0.6)


# -------------------------------------------------------------------- shrubs
# Lower than the trees and seen a little more from above; each on its own
# canvas with the foot where it was.

def shrub(name, size, looks, *, stems=6, lobes=11, lobe=(3.6, 5.2), wood="twig", splay=1.1, trunk=None, low=0.14, tuft=1.75, per=22, wide=0.36, r0=0.36, fill=(0.97, 0.98),
          **kw) -> None:
    half, tall = room(size)
    kw.setdefault("shell", 0.12)
    # seen from above, the near side of a bush lies lower than its foot
    leafy_kind(name, size, looks, dome=True, stems=stems, splay=splay, trunk=trunk or tall * 0.22, lobes=int(lobes * 2), lobe=lobe, r0=r0, bark_mat=wood, crown_low=low, tuft=tuft, per=per,
               wide=wide, shape=fill, flare=0.1, step=1.2, goals=16, pitch=14, tip=0.12, **kw)


def green(leaf, *flowers, **more) -> dict:
    return on_trees((leaf, 1), flowers=list(flowers), **more)


for v, size, n in (("a", (76, 60), 11), ("b", (60, 48), 9)):
    shrub("plant_greenleaf_manzanita_" + v, size, {SUMMER: green("manz_green"), SPRING: green("manz_green", ("f_pink", 16 if v == "a" else 11, 0.62, "bell"))},
          wood="manz_bark", lobes=n, r0=0.62, low=0.34, snow=True, seasons=(SPRING, WINTER), wide=0.42)
shrub("plant_whiteleaf_manzanita", (84, 72), {SUMMER: green("manz_white"), SPRING: green("manz_white", ("f_pink", 16, 0.62, "bell"))}, wood="manz_bark", lobes=12, stems=5,
      lobe=(3.8, 5.6), r0=0.75, low=0.42, splay=0.8, snow=True, seasons=(SPRING, WINTER), wide=0.42)
shrub("plant_manzanita", (72, 60), {SUMMER: green("manz_green", ("f_pink", 9, 0.62, "bell"))}, wood="manz_bark", lobes=10, stems=5, r0=0.7, low=0.44, splay=0.8, wide=0.42, fill=(0.97, 1.06))
shrub("plant_huckleberry_oak_a", (88, 52), {SUMMER: green("hucko_leaf")}, lobes=17, stems=9, splay=1.2, tuft=1.6, snow=True, seasons=(WINTER,))
shrub("plant_huckleberry_oak_b", (64, 44), {SUMMER: green("hucko_leaf")}, lobes=12, stems=7, splay=1.0, tuft=1.6, snow=True, seasons=(WINTER,))
shrub("plant_chinquapin", (72, 48), {SUMMER: on_trees(("chinq_leaf", 0.84), ("chinq_gold", 0.16), flowers=[("bur", 8, 0.95, "berry")])}, lobes=12, splay=1.0, snow=True,
      seasons=(WINTER,), wide=0.3)
shrub("plant_whitethorn", (72, 44), {SUMMER: green("thorn_leaf"), SPRING: green("thorn_leaf", ("f_white", 14, 1.3, "puff"))}, lobes=13, stems=8, splay=1.2, tuft=1.5, wide=0.24,
      snow=True, seasons=(SPRING, WINTER), fill=(0.95, 0.94))
shrub("plant_deerbrush", (76, 76), {SUMMER: green("deer_leaf"), SPRING: green("deer_leaf", ("f_white", 13, 1.5, "puff"), ("f_blue", 5, 1.3, "puff")),
                                    FALL: on_trees(("deer_leaf", 0.5), ("azalea_fall", 0.5), density=0.85), WINTER: BARE},
      lobes=12, lobe=(3.8, 5.8), stems=6, splay=0.5, low=0.3, r0=0.45, trunk=10)
for v, size, n, k in (("a", (72, 60), 12, 15), ("b", (56, 48), 9, 9)):
    shrub("plant_azalea_" + v, size, {SUMMER: green("azalea_leaf"), SPRING: green("azalea_leaf", ("f_white", k, 1.7, "star"), ("f_pink", k // 3, 1.6, "star")),
                                      FALL: on_trees(("azalea_fall", 0.85), ("azalea_leaf", 0.15), density=0.95), WINTER: BARE}, lobes=n, stems=6, low=0.16, wide=0.42)
shrub("plant_sagebrush", (56, 40), {SUMMER: green("sage_leaf")}, lobes=11, stems=7, tuft=1.3, wide=0.17, per=24, snow=True, seasons=(WINTER,), splay=1.0)


def candles(n, name, tip, size=6.0, w=1.05):
    """Spikes of blossom standing up out of a bush."""
    def after(m, rng, season, half, tall):
        if season != SPRING:
            return
        head = G.spike(size, w, name, tip)
        for i in range(n):
            x = half * (-0.78 + 1.56 * (i + 0.5) / n) + rng.normal() * 0.5
            y = rng.uniform(-6, -1)
            z = tall * 0.66 * math.sqrt(max(0.1, 1 - (x / half) ** 2 * 0.75)) + rng.uniform(-2.5, 0.8)
            m.tube(np.array([[x * 0.9, y, z - 4], [x, y, z + 1]]), [0.3, 0.25], "herb_grey", 4)
            head(m, rng, np.array([x, y, z + 2.5]), 0.05)
    return after


shrub("plant_bush_lupine", (64, 60), {SUMMER: green("herb_grey"), SPRING: green("herb_grey")}, lobes=12, stems=7, tuft=1.4, wide=0.2, per=22, fill=(0.95, 0.76),
      after=candles(11, "f_purple", "f_white"))
shrub("plant_toyon", (60, 48), {SUMMER: green("toyon_leaf", ("berry", 11, 1.15, "puff"))}, lobes=11, low=0.14, tuft=1.5, wide=0.4)
for v, size, n in (("a", (56, 40), 11), ("b", (44, 34), 8)):
    shrub("plant_chamise_" + v, size, {SUMMER: green("chamise_leaf", ("f_cream", 9 if v == "a" else 6, 1.1, "puff"))}, lobes=n, stems=8, tuft=1.4, wide=0.13, per=30, splay=1.1)
shrub("plant_shrub_a", (60, 44), {SUMMER: green("goose_leaf"), FALL: on_trees(("goose_fall", 0.88), ("goose_leaf", 0.12)), WINTER: BARE}, lobes=11, stems=7, splay=1.0, fill=(0.97, 1.06))
shrub("plant_shrub_b", (60, 44), {SUMMER: green("rose_leaf", ("f_pink", 10, 1.5, "star")),
                                  FALL: on_trees(("rose_fall", 0.88), ("rose_leaf", 0.12), flowers=[("berry", 9, 0.8, "berry")]), WINTER: BARE},
      lobes=11, stems=7, splay=1.0, wood="stem_red")
for v, size, n in (("a", (64, 44), 12), ("b", (48, 36), 9)):
    shrub("plant_willow_low_" + v, size, {SUMMER: green("willow_leaf"), FALL: on_trees(("willow_fall", 0.88), ("willow_leaf", 0.12)), WINTER: BARE}, lobes=n, stems=8,
          wood="willow_bark", tuft=1.6, wide=0.19, per=20, rise=0.3, splay=0.8)


# ------------------------------------------------------------- ground covers

def cover_kind(name, size, looks, *, tall=0.75, snow=False, seasons=None, folder=A, lift=0, after=None, foot=PLANT_FOOT, **kw) -> None:
    half, room_up = room(size, foot + lift)
    pitch = kw.pop("pitch", 24)
    deep = min(half * 0.25, room_up * tall * 0.36)

    def grow(rng, season):
        m = G.mat(rng, looks.get(season) or looks[SUMMER], wide=half - 0.6, tall=room_up * tall - 2 * deep * math.sin(math.radians(pitch)), deep=deep, **kw)
        if after:
            after(m, rng, season, half, room_up * tall)
        return m
    extra = seasons if seasons is not None else tuple(s for s in (SPRING, FALL, WINTER) if s in looks)
    add(name, size, grow, extra=extra, foot=foot + lift, pitch=pitch, snow=snow, folder=folder)


for v, size, n in (("a", (76, 28), 90), ("b", (52, 24), 60)):
    cover_kind("plant_pinemat_" + v, size, {SUMMER: green("manz_green"), SPRING: green("manz_green", ("f_pink", 9 if v == "a" else 6, 0.6, "bell"))}, tall=0.8, n=n, leaf="",
               twig="manz_bark", tuft=1.35, blade_w=0.42, per=12, snow=True, seasons=(SPRING, WINTER))
for v, size, n in (("a", (72, 24), 90), ("b", (52, 20), 60)):
    cover_kind("plant_mountain_misery_" + v, size, {SUMMER: green("misery_leaf"), SPRING: green("misery_leaf", ("f_white", 9 if v == "a" else 6, 1.0, "star"))}, tall=0.9, n=n,
               leaf="", tuft=1.5, blade_w=0.2, per=20, snow=True, seasons=(SPRING, WINTER))
cover_kind("plant_red_heather", (56, 28), {SUMMER: green("heather_leaf", ("f_pink", 15, 0.95, "bell"), ("f_magenta", 6, 0.9, "bell")), FALL: green("heather_leaf")}, n=70, leaf="",
           tuft=1.6, blade_w=0.17, per=22)
cover_kind("plant_bilberry", (60, 20), {SUMMER: green("bilberry"), FALL: green("bilberry_fall")}, n=80, leaf="", tuft=1.2, blade_w=0.36, per=12, tall=0.72)
cover_kind("plant_cushion_a", (48, 20), {SUMMER: green("herb_grey", ("f_white", 14, 0.95, "star"), ("f_pink", 6, 0.95, "star")), FALL: green("herb_grey")}, n=80, leaf="", tuft=0.95,
           blade_w=0.25, per=14, tall=0.68, bumps=4)
cover_kind("plant_cushion_b", (40, 20), {SUMMER: green("herb_grey", ("f_yellow", 12, 1.0, "puff"), ("f_cream", 4, 0.9, "puff")), FALL: green("herb_grey")}, n=70, leaf="", tuft=0.95,
           blade_w=0.25, per=14, tall=0.68, bumps=4)
cover_kind("plant_mountain_pride", (52, 32), {SUMMER: green("hucko_leaf", ("f_magenta", 17, 1.3, "star")), FALL: green("hucko_leaf")}, n=70, leaf="", tuft=1.4, blade_w=0.34, per=14)


def stubby(m, rng, season, half, tall):
    if season == SUMMER:
        for i in range(6):
            x = half * (-0.75 + 1.5 * (i + 0.5) / 6)
            G.spike(4.6, 0.95, "f_blue", "f_white")(m, rng, np.array([x, -2 - rng.random() * 2, tall * 0.75 + 2.4 + (i % 2) * 1.8]), 0)


cover_kind("plant_lupine_high", (56, 32), {SUMMER: green("herb_grey"), FALL: green("herb_grey")}, n=80, leaf="", tuft=1.4, blade_w=0.2, per=18, tall=0.55, after=stubby)


def bleached(m, rng, season, half, tall):
    """One dead leader, forked and leaning downwind, and a broken stub."""
    a = np.array([half * rng.uniform(-0.15, 0.3), -1.5, tall * 0.5])
    tip = a + [4.4, -0.3, tall * 0.44]
    m.tube(np.stack([a, a + [1.0, -0.3, tall * 0.26], tip]), [0.6, 0.45, 0.2], "deadlimb", 5)
    m.tube(np.stack([a + [1.0, -0.3, tall * 0.26], a + [0.2, -0.3, tall * 0.42]]), [0.4, 0.2], "deadlimb", 5)
    c = np.array([half * -0.42, -2.0, tall * 0.4])
    m.tube(np.stack([c, c + [1.6, -0.2, tall * 0.2]]), [0.5, 0.25], "deadlimb", 5)


# the last trees at timberline, pruned to a mat by the wind: low to windward,
# a few bleached twigs standing out
for v, size, high, foot in (("0", (80, 44), 1.0, 2), ("1", (96, 48), 0.92, 6), ("2", (112, 52), 0.86, 6)):
    for place, seas in (("vogelsang", (WINTER,)), ("lyell", ())):
        cover_kind(place + "/krummholz_" + v, size, {SUMMER: green("whitebark_needle")}, folder="assets/sprites/", foot=foot, tall=high, n=130, leaf="", tuft=2.1, blade_w=0.19,
                   per=30, lop=0.5, bumps=4 if v == "2" else 6, after=bleached, snow=True, seasons=seas, pitch=18, soft=0.5)
        KINDS[place + "/krummholz_" + v].seed = 4870 + int(v)


# --------------------------------------------------------------------- herbs

def herb_kind(name, size, builds: dict, *, base=SUMMER, pitch=16, foot=PLANT_FOOT, folder=A, **look) -> None:
    """[builds]: season -> function(rng, half, tall) that grows it."""
    half, tall = room(size, foot)
    add(name, size, lambda rng, season: builds[season](rng, half, tall), base=base, extra=tuple(s for s in builds if s != base), foot=foot, pitch=pitch, folder=folder,
        look=dict(least=1, gamma=0.9, holes=1, **look))


def herbs(top=1.0, **kw):
    """[top]: how much of the height the stems reach; the flower needs the rest."""
    return lambda rng, half, tall: G.herb(rng, tall=tall * top, half=half - 1.5, **kw)


# --- ferns and grasses

def fern(leaf, winter=False):
    def build(rng, half, tall):
        m = Mesh()
        n = 6 if winter else 13
        for i in range(n):
            az = i * 2.4 + rng.normal() * 0.2
            out = abs(math.cos(az))
            # tall in the middle, arching out to the sides: a vase, not a mat
            ln = tall * (0.9 + 0.16 * out) * rng.uniform(0.85, 1.0) if not winter else (0.92 + 0.32 * out) * half * 1.2 * rng.uniform(0.85, 1.0)
            p = G.blade(Mesh(), [math.cos(az) * 0.8, math.sin(az) * 0.8, 0], (0.08 if not winter else 0.18) + 0.32 * out, az, ln, 0.3, leaf, bend=1.05 if not winter else 2.3, n=10)
            p[:, 0] = np.clip(p[:, 0], -half + 1.5, half - 1.5)
            G.frond(m, rng, p, (3.5 if not winter else 2.0), leaf, n=15 if not winter else 10, val=0.42 + 0.16 * rng.random())
        return m
    return build


for v in "ab":
    herb_kind("plant_fern_" + v, (80, 64), {SUMMER: fern("fern_leaf"), FALL: fern("fern_fall"), WINTER: fern("fern_dead", True)}, detail=0.8)


def bracken(leaf, stalk, winter=False):
    def build(rng, half, tall):
        m = Mesh()
        spots = [(-0.5, 0.66), (0.02, 1.0), (0.48, 0.78), (-0.24, 0.86), (0.26, 0.6), (-0.74, 0.42), (0.74, 0.46), (0.0, 0.42)]
        for fx, fz in spots[:4] if winter else spots:
            z = tall * fz * (0.86 if not winter else 0.5)
            y = -4 * (1 - fz)
            c = np.array([fx * half * 0.9, y, z])
            G.stem(m, [fx * half * 0.5, y, 0], c, 0.3, stalk)
            for az, k in ((math.pi * 0.98, 1.0), (0.02, 1.0), (-1.9, 0.8), (-1.2, 0.8)):
                ln = 7.6 * k
                p = G.blade(Mesh(), c, 1.05 if not winter else 1.6, az, ln, 0.3, leaf, bend=0.8, n=8)
                p[:, 0] = np.clip(p[:, 0], -half + 1.2, half - 1.2)
                G.frond(m, rng, p, 3.0 if not winter else 1.8, leaf, n=10, val=0.44 + 0.14 * rng.random())
        return m
    return build


herb_kind("plant_bracken", (68, 60), {SUMMER: bracken("brack_leaf", "stem"), FALL: bracken("brack_fall", "stem"), WINTER: bracken("fern_dead", "fern_dead", True)}, detail=0.8,
          pitch=26)


def grass(leaf, seed_mat, n=46, high=1.0, w=0.36, lean=0.75, heads=7, width=0.35):
    def build(rng, half, tall):
        m = Mesh()
        for i in range(n):
            f = rng.normal() * 0.42
            az = (0 if f > 0 else math.pi) + rng.normal() * 0.7
            ln = tall * high * rng.uniform(0.62, 1.08) * (1 - 0.22 * min(1, abs(f)))
            p = G.blade(m, [f * half * width, rng.uniform(-2, 2), 0], abs(f) * lean + rng.uniform(0, 0.12), az, ln, w * rng.uniform(0.8, 1.2), leaf,
                        bend=rng.uniform(0.25, 1.05), val=0.36 + 0.3 * rng.random(), n=7)
            if i < heads:
                d = norm(p[-1] - p[-3])
                for k in range(6):
                    m.ellipsoid(p[-1] - d * k * 0.55, [0.42, 0.42, 0.6], seed_mat, 0.5 + 0.1 * (k % 2), 4, 6)
        return m
    return build


for v in "ab":
    herb_kind("plant_tall_grass_" + v, (48, 44), {SUMMER: grass("grass_leaf", "grass_seed"), FALL: grass("grass_fall", "grass_fall"),
                                                  WINTER: grass("grass_winter", "grass_winter", n=26, high=0.85, heads=3)}, detail=1.0)
herb_kind("plant_sedge", (48, 32), {SUMMER: grass("sedge", "sedge", n=50, w=0.32, heads=0, high=0.95, lean=1.0), FALL: grass("sedge_fall", "sedge_fall", n=50, w=0.32, heads=0, high=0.95, lean=1.0),
                                    WINTER: grass("sedge_winter", "sedge_winter", n=34, w=0.32, heads=0, high=0.8, lean=1.2)}, detail=1.0)


def cattails(leaf):
    def build(rng, half, tall):
        m = Mesh()
        for i in range(20):
            f = (i + 0.5) / 20 - 0.5
            G.blade(m, [f * half * 1.25, rng.uniform(-2, 2), 0], abs(f) * 0.3, 0 if f > 0 else math.pi, tall * rng.uniform(0.6, 0.86), 0.75, leaf, bend=rng.uniform(0.1, 0.45),
                    val=0.38 + 0.26 * rng.random(), n=8, belly=0.45)
        for fx, h in ((-0.55, 0.8), (0.05, 0.98), (0.58, 0.74), (-0.2, 0.64)):
            x, z = fx * half * 0.85, tall * h
            G.stem(m, [x * 0.8, -2.2, 0], [x, -2.4, z], 0.36, leaf)
            m.tube([[x, -2.4, z - 8.0], [x, -2.4, z - 7.6], [x, -2.4, z - 2.6], [x, -2.4, z - 2.2]], [0.5, 1.25, 1.25, 0.5], "cat_head", 10)
            m.tube([[x, -2.4, z - 2.4], [x, -2.4, z]], [0.34, 0.22], "grass_seed", 5)
        return m
    return build


herb_kind("plant_cattails", (52, 72), {SUMMER: cattails("grass_leaf"), FALL: cattails("grass_fall"), WINTER: cattails("grass_winter")}, detail=1.0)


# --- flowers

def lupine(leaf, stalk, bloom, tip, k=1.0):
    def build(rng, half, tall):
        m = Mesh()
        for i in range(16):
            # a lupine's leaf: narrow fingers spread from one point
            a = rng.random() * TAU
            c = np.array([math.cos(a) * half * 0.62 * rng.random() ** 0.5, math.sin(a) * 3.0, tall * rng.uniform(0.08, 0.3)])
            G.stem(m, [c[0] * 0.4, c[1] * 0.4, 0], c, 0.22, stalk)
            for j in range(7):
                t = j / 7 * TAU
                G.blade(m, c, 1.05, t, 3.1, 0.5, leaf, bend=0.3, val=0.42 + 0.14 * rng.random(), n=4)
        for fx, h, s in ((-0.12, 0.98, 1.0), (0.34, 0.86, 0.95), (-0.56, 0.72, 0.85), (0.66, 0.62, 0.8), (0.1, 0.62, 0.85)):
            ln = 10.5 * s * k
            c = np.array([fx * half * 0.86, rng.uniform(-3, 0), tall * h - ln * 0.66])
            G.stem(m, [fx * half * 0.45, 0, 0], c + UP * ln * 0.4, 0.34, stalk)
            G.spike(ln, 1.85 * s * k ** 0.5, bloom, tip, rows=1.05)(m, rng, c, 0.02)
        return m
    return build


TAU = G.TAU
herb_kind("plant_lupine", (48, 60), {SUMMER: lupine("herb_leaf", "stem", "f_purple", "f_white"), FALL: lupine("herb_dry", "herb_dry", "grass_fall", "", 0.7)})


def brush(size, name, tip):
    """An Indian paintbrush's brush: ragged bracts fanned up and out."""
    def head(m, rng, c, a):
        for j in range(5):
            z = -size * 0.75 + j * size * 0.32
            for k in range(6):
                t = k * TAU / 6 + j * 0.5
                G.blade(m, c + UP * z, 0.65 - 0.1 * j, t, size * (0.72 - 0.04 * j), 0.55, name if j < 4 or k % 2 else tip, bend=-0.35, val=0.46 + 0.12 * rng.random(), n=4)
    return head


herb_kind("plant_paintbrush", (48, 56), {
    SUMMER: herbs(0.86, stems=6, height=(0.55, 0.98), fan=0.36, spread=6, stem_mat="stem_red", leaves="blade", leaf_len=3.8, leaf_w=0.55, leaf_to=0.66, basal=6, basal_len=5,
                  head=brush(4.6, "f_red", "f_orange")),
    FALL: herbs(0.86, stems=6, height=(0.55, 0.98), fan=0.36, spread=6, stem_mat="herb_dry", leaf="herb_dry", leaves="blade", leaf_len=3.4, leaf_w=0.5, leaf_to=0.6, basal=5,
                basal_len=4, head=brush(3.2, "grass_fall", "grass_fall"))})


def cornlily(leaf, bloom, droop=0.0):
    def build(rng, half, tall):
        m = Mesh()
        m.tube([[0, 0, 0], [0.3, 0, tall * 0.5], [0, 0, tall * 0.8]], [1.1, 0.8, 0.45], leaf, 8, val=0.42)
        for i in range(12):
            f = i / 11
            az = i * 2.4 + 0.3
            ln = (12.5 - 6.0 * abs(f - 0.3)) * (0.75 + 0.35 * abs(math.cos(az)))
            G.blade(m, [0, 0, tall * (0.04 + 0.5 * f)], 0.62 + droop - 0.25 * f, az, ln, 2.35 - 0.9 * f, leaf, bend=0.75 + droop, val=0.42 + 0.14 * rng.random(), n=9, fold=0.4)
        c = np.array([0, 0, tall * 0.78])
        G.spike(tall * 0.34, 1.7, bloom, rows=1.0)(m, rng, c, 0)
        if not droop:
            for sd in (-1, 1):
                for z, ln in ((0.6, 5.0), (0.69, 4.0)):
                    b = np.array([sd * 3.1, -0.4, tall * z + 3.0])
                    m.tube(np.stack([[0, 0, tall * z], b]), [0.35, 0.25], leaf, 4)
                    G.spike(ln, 1.0, bloom, rows=1.0)(m, rng, b, 0.3 * sd)
        return m
    return build


herb_kind("plant_cornlily", (60, 76), {SUMMER: cornlily("corn_leaf", "f_cream"), FALL: cornlily("corn_fall", "grass_fall", 0.45)}, detail=0.9)


def meadow(mix, leaf, stalk, n=13, fall=False):
    """A patch of mixed flowers over low leaves. mix: (kind, petals, eye, size)."""
    def build(rng, half, tall):
        m = Mesh()
        for i in range(34):
            x = rng.uniform(-1, 1) * (half - 2.5)
            G.blade(m, [x, rng.uniform(-3, 3), 0], rng.uniform(0.1, 0.8), rng.random() * TAU, rng.uniform(4, 7.5), 0.6, leaf, bend=0.7, val=0.4 + 0.2 * rng.random(), n=6)
        for i in range(n):
            kind, name, eye, size = mix[0 if i % 3 else 1]
            x = (half - 3.2) * (2 * (i + 0.5) / n - 1)
            z = (tall - 2.0) * (1 - 0.32 * abs(x / half)) * (0.97 if i % 2 else 0.68) * rng.uniform(0.9, 1.0)
            c = np.array([x + rng.normal() * 0.4, -1.5 if i % 2 else -3.5, z])
            G.stem(m, [x * 0.92, c[1], 0], c, 0.3, stalk)
            G.bloom(m, rng, c, size * (0.62 if fall else 1.0), "grass_fall" if fall else name, "puff" if fall else kind, "" if fall else eye)
        return m
    return build


for v, mix in (("a", (("daisy", "f_purple", "f_yellow", 2.35), ("star", "f_white", "f_yellow", 2.0))),
               ("b", (("star", "f_orange", "f_yellow", 2.2), ("daisy", "f_blue", "f_white", 2.2))),
               ("c", (("star", "f_pink", "f_white", 2.1), ("star", "f_white", "f_yellow", 2.1)))):
    herb_kind("plant_wildflowers_" + v, (64, 36), {SUMMER: meadow(mix, "herb_leaf", "stem"), FALL: meadow(mix, "herb_dry", "herb_dry", fall=True)})


def mushrooms(rng, half, tall):
    m = Mesh()
    for x, y, z, r in ((3.0, 1.5, 7.6, 3.6), (-4.0, 0.5, 6.4, 3.3), (0.0, -2.0, 4.0, 3.0)):
        m.tube([[x * 0.85, y, 0], [x, y, z * 0.5], [x, y, z]], [1.25, 0.95, 1.0], "gill", 9, val=0.55)
        t, a = np.linspace(0.02, 1.0, 8), np.linspace(0, TAU, 15)
        p = np.stack([x + np.outer(np.sin(t * 1.5) * r, np.cos(a)), y + np.outer(np.sin(t * 1.5) * r, np.sin(a)), z - 0.6 + np.outer(np.cos(t * 1.5) * r * 0.72, np.ones(15))], -1)
        m.grid(p, "cap", 0.5, norm((p - [x, y, z - 1.2]) / [r, r, r * 0.8]))
        m.ellipsoid([x, y, z - 0.4], [r * 0.9, r * 0.9, 0.45], "gill", 0.4)
    return m


herb_kind("plant_mushrooms", (36, 28), {SUMMER: mushrooms}, foot=1)


def snow_plant(rng, half, tall):
    m = Mesh()
    for x, h in ((-3.4, 0.62), (0.6, 0.97), (4.4, 0.46)):
        z = tall * h
        m.tube([[x, 0, 0], [x, 0, z * 0.6], [x, 0, z]], [1.55, 1.5, 0.5], "snowp", 9, val=0.42)
        for i in range(int(z / 1.15)):
            f = i / (z / 1.15)
            for k in range(6):
                t = k * TAU / 6 + i * 0.55
                r = 1.5 * (1 - f ** 3)
                m.ellipsoid([x + math.cos(t) * r, math.sin(t) * r, 0.8 + i * 1.15], [0.62, 0.62, 0.8], "snowp", 0.5 + 0.12 * (i % 2), 5, 7)
    return m


herb_kind("plant_snow_plant", (32, 36), {SUMMER: snow_plant}, foot=1)
herb_kind("plant_shooting_star", (44, 44), {SUMMER: herbs(0.88, stems=8, height=(0.5, 0.97), fan=0.42, spread=6, leaves="none", basal=10, basal_len=6, basal_w=0.9,
                                                          head=G.lantern(2.1, "f_pink", "f_dark", back=0.75), nod=2.0, stem_r=0.36)})
MILK = dict(stems=5, height=(0.6, 0.97), fan=0.32, spread=5, leaf_w=1.05, basal=5, basal_len=5)
herb_kind("plant_milkweed", (48, 64), {SUMMER: herbs(0.86, leaf="herb_grey", leaf_len=5.0, head=G.umbel(2.6, "f_pink", flat=0.9, n=30, bead=0.62), **MILK),
                                       FALL: herbs(0.84, leaf="herb_dry", stem_mat="stem_red", leaf_len=4.6, head=lambda m, r, c, a: (
                                           m.ellipsoid(c + UP * 0.6, [0.95, 0.8, 2.2], "pod", 0.5), G.bloom(m, r, c + UP * 2.6, 1.5, "fluff", "puff")), **MILK)})
PARS = dict(stems=4, height=(0.66, 0.99), fan=0.34, spread=5, leaves="alt", leaf_len=8.5, leaf_w=2.0, basal=7, basal_len=11, basal_w=2.4)
herb_kind("plant_cow_parsnip", (64, 76), {SUMMER: herbs(0.84, head=G.umbel(4.4, "f_white", n=46, bead=0.78), **PARS), SPRING: herbs(0.8, **PARS),
                                          FALL: herbs(0.82, leaf="herb_dry", stem_mat="twig", head=G.umbel(3.7, "herb_dry", n=22, bead=0.5, ribs="twig"),
                                                      **{**PARS, "leaf_w": 1.4})})
herb_kind("plant_goldenrod", (48, 60), {SUMMER: herbs(0.84, stems=9, height=(0.55, 0.98), fan=0.38, spread=6, leaves="blade", leaf_len=3.8, leaf_w=0.5, basal=6, basal_len=5,
                                                      head=G.plume(3.0, "f_yellow"))})
EARS = dict(spread=5, leaves="none", basal=14, basal_len=13.5, basal_w=1.9, basal_lean=(0.05, 0.65), fan=0.42)
herb_kind("plant_mules_ears", (64, 48), {SUMMER: herbs(0.88, stems=4, height=(0.66, 0.98), leaf="herb_grey", head=G.flower(3.5, "f_yellow", "daisy", "f_orange"), **EARS),
                                         FALL: herbs(0.7, stems=2, height=(0.5, 0.7), leaf="herb_dry", stem_mat="twig", bloom_on=False, **EARS)}, detail=0.85)
herb_kind("plant_monkeyflower", (44, 36), {SUMMER: herbs(0.84, stems=8, height=(0.45, 0.97), fan=0.6, spread=6, leaf_len=3.0, leaf_w=0.85, basal=8, basal_len=5,
                                                         head=G.flower(1.95, "f_yellow", "star", "f_red"))})
herb_kind("plant_leopard_lily", (44, 76), {SUMMER: herbs(0.9, stems=4, height=(0.66, 0.99), fan=0.2, spread=5, leaves="pair", leaf_len=5.0, leaf_w=0.75, basal=6, basal_len=6,
                                                         head=lambda m, r, c, a: [G.lantern(2.7, "f_orange", "f_dark", back=0.55, n=6)(m, r, c + d, a) for d in
                                                                                  (np.zeros(3), np.array([-2.6 * np.sign(a + 0.01), -0.4, -5.0]))], nod=1.8)})
FIRE = dict(stems=6, height=(0.55, 0.98), fan=0.24, spread=6, stem_mat="stem_red", leaves="blade", leaf_w=0.5, basal=4, basal_len=5, leaf_to=0.7)
herb_kind("plant_fireweed", (40, 72), {SUMMER: herbs(0.82, leaf_len=4.2, head=G.spike(9.5, 1.7, "f_magenta", "f_pink", rows=1.1), **FIRE),
                                       FALL: herbs(0.82, leaf_len=4.0, leaf="f_red", head=G.spike(7.5, 1.3, "fluff", rows=1.1), **FIRE)})
herb_kind("plant_elephant_heads", (40, 52), {SUMMER: herbs(0.84, stems=6, height=(0.5, 0.98), fan=0.3, spread=6, leaves="alt", leaf_len=3.0, leaf_w=0.45, leaf_to=0.4, basal=9,
                                                           basal_len=5.5, basal_w=0.6, stem_mat="stem_red", head=G.spike(8.0, 1.3, "f_pink", "f_magenta", rows=1.0))})
herb_kind("plant_aster", (48, 40), {SUMMER: herbs(0.88, stems=8, height=(0.5, 0.98), fan=0.55, spread=6, leaves="blade", leaf_len=3.2, leaf_w=0.5, basal=8, basal_len=5,
                                                  head=G.flower(2.6, "f_purple", "daisy", "f_yellow"))})
herb_kind("plant_columbine", (44, 56), {SUMMER: herbs(0.9, stems=7, height=(0.5, 0.98), fan=0.45, spread=6, leaves="alt", leaf_len=3.0, leaf_w=1.0, leaf_to=0.5, basal=11,
                                                      basal_len=6.5, basal_w=1.5, stem_mat="stem_red", head=G.lantern(2.3, "f_red", "f_yellow"), nod=1.9, stem_r=0.36)})
herb_kind("plant_camas", (36, 48), {SPRING: herbs(0.86, stems=5, height=(0.6, 0.98), fan=0.22, spread=5, leaves="none", basal=11, basal_len=11, basal_w=0.7, basal_lean=(0.1, 0.7),
                                                  head=G.spike(8.0, 1.6, "f_blue", "f_purple", rows=1.2))}, base=SPRING)
herb_kind("plant_poppy", (44, 32), {SPRING: herbs(0.84, stems=8, height=(0.55, 0.98), fan=0.62, spread=6, leaf="herb_grey", leaves="alt", leaf_len=2.6, leaf_w=0.5, basal=11,
                                                  basal_len=5.5, basal_w=0.7, head=G.flower(2.2, "f_orange", "star", "f_yellow", up=0.9))}, base=SPRING)
herb_kind("plant_alpine_gold", (40, 32), {SUMMER: herbs(0.86, stems=5, height=(0.45, 0.98), fan=0.5, spread=6, leaf="herb_grey", leaves="none", basal=14, basal_len=6, basal_w=0.9,
                                                        head=G.flower(2.7, "f_yellow", "daisy", "f_orange"))})


# ------------------------------------------------------ the famous and fallen

def clothespin_legs(tw, th):
    """Fire has eaten clean through the foot: two great legs, and the daylight
    between them (cut away in the picture, so you can see the ground)."""
    def after(m, rng, half, tall):
        for sd in (-1, 1):
            s = np.linspace(0, 1, 30)
            x = sd * tw * (1 - s) ** 0.55
            p = np.stack([np.stack([x + sd * k, np.full(30, -28.0 + abs(k)), s * th], 1) for k in (0.0, 1.0, 2.0 + 0.4)], 1)
            m.grid(p, "char", 0.5 if sd > 0 else 0.3, np.broadcast_to(norm(np.array([-0.4 * sd, -0.8, 0.3])), p.shape))
        s = np.linspace(0, 1, 30)
        w = tw * (1 - s) ** 0.55
        p = np.stack([np.stack([w * k, np.full(30, -28.2), s * th], 1) for k in (-1.0, 0.0, 1.0)], 1)
        m.grid(p, "void", 0.5, np.broadcast_to(np.array([0.0, -1.0, 0.0]), p.shape))
    return after


giant_kind("tree_telescope", (184, 408), extra=(), folder=MG, r0=14.0, crown_w=37, lean=1, scars=[(0.0, 66, 6.2)])
giant_kind("tree_clothespin", (208, 420), extra=(), folder=MG, r0=16.6, crown_w=43, after=clothespin_legs(8.5, 70.0))
for n in ("tree_telescope", "tree_clothespin"):
    KINDS[n].foot = 5


def couple(rng, season):
    m = Mesh()
    half, tall = room((264, 432), 5)
    for dx, reach, lean in ((-13, 1.0, -7.0), (13, 0.93, 7.0)):
        one = G.giant(rng, top=tall * reach, low=tall * 0.5, half=half, r0=13.5, crown_w=36, lean=lean, gap=3.4)
        for name in one.mats:
            m.mat(name)
        remap = np.array([m.mat(n) for n in one.mats])
        for v, n, mm, val in zip(one.v, one.n, one.m, one.val):
            m.v.append(v + np.array([dx, 0, 0], np.float32))
            m.n.append(n)
            m.m.append(remap[mm].astype(np.int32))
            m.val.append(val)
    s = np.linspace(0, 1, 24)
    w = 4.6 * (1 - s) ** 0.8
    p = np.stack([np.stack([w * k, np.full(24, -24.0), s * 40], 1) for k in (-1.0, 0.0, 1.0)], 1)
    m.grid(p, "char", 0.4, np.broadcast_to(norm(np.array([-0.3, -0.9, 0.2])), p.shape))
    return rename(m, bark="sequoia_bark", fissure="sequoia_fissure")


add("tree_faithful_couple", (264, 432), couple, folder=MG, foot=5)
giant_kind("tree_sequoia", (68, 156), extra=(), folder="assets/sprites/buildings/", r0=4.6, crown_w=14.5, low=0.24, gap=2.2, clump=(2.2, 3.4), flare=0.35, r1=0.2)
KINDS["tree_sequoia"].foot = 3


def dead_giant(rng, season):
    """The Tuolumne Grove's Dead Giant: a vast sequoia snag, its top gone
    silver, a stage road's tunnel cut through its foot in 1878."""
    half, tall = room((184, 300), 5)
    m = Mesh()
    path = G.bole(rng, tall * 0.95, 0.0, 0.6)
    rope = G.fibres(rng, 2.8, 26, 1.5, 0.22, 0.26)

    def bark(ang, s, r):
        out, val, crack = rope(ang, s, r)
        return out + np.cos(ang * 5 + 1) * r * 0.08 * np.clip(1 - s / 34, 0, 1), val, crack
    G.trunk(m, path, 25.0, 17.0, bark, "bark", "fissure", flare=17, flare_h=36, fine=0.55, power=1.0)
    # the weathered top: bare wood streaking down into the bark
    noise = G.wrap_noise(rng, 26, 30.0)
    ang, s = np.meshgrid(np.linspace(0, TAU, 150), np.linspace(0.46, 1.0, 120))
    z = s * tall * 0.95
    r = 25.0 - 8.0 * s + 0.9 + np.sin(ang * 17 + np.sin(z * 0.06) * 2) * 0.55
    show = noise(ang, z) < (s - 0.5) * 2.6
    p = np.stack([np.cos(ang) * r, np.sin(ang) * r, z], -1)
    n = norm(np.stack([np.cos(ang) - np.sin(ang) * np.cos(ang * 17) * 0.6, np.sin(ang) + np.cos(ang) * np.cos(ang * 17) * 0.6, ang * 0], -1))
    p[~show] *= [0.8, 0.8, 1]
    m.grid(p, "deadlimb", 0.5 + np.sin(ang * 17) * 0.12, n)
    top = path[-1]
    for k in range(13):
        x = (k / 12 - 0.5) * 32
        m.tube(np.stack([top + [x, -4, -4], top + [x * 0.98, -4, rng.uniform(-1.5, tall * 0.05)]]), [2.0, 0.4], "deadlimb", 6)
    tw, th, front = 25.0, 31.0, -45.0
    lift = -front * math.sin(math.radians(12))
    for grow, name, y, v in ((1.16, "cut_wood", front, 0.5), (1.0, "char", front - 0.4, 0.12)):
        a = np.linspace(0, math.pi, 15)
        xs = np.concatenate([[tw / 2 * grow], tw / 2 * grow * np.cos(a), [-tw / 2 * grow]])
        zs = np.concatenate([[0], th * 0.6 + th * 0.4 * grow * np.sin(a), [0]])
        q = np.stack([np.stack([xs, np.full(17, y), zs + lift], 1), np.stack([xs * 0, np.full(17, y), np.minimum(zs, th * 0.6) + lift], 1)])
        m.grid(q, name, v, np.broadcast_to(norm(np.array([-0.3, -0.9, 0.3])), q.shape))
    for z0, z1, name in ((lift, lift + 6, "tunnel_grass"), (lift + 6, lift + 15, "tunnel_light")):
        q = np.array([[[-5.5, front - 0.8, z0], [5.5, front - 0.8, z0]], [[-5.5, front - 0.8, z1], [5.5, front - 0.8, z1]]])
        m.grid(q, name, 0.6, np.broadcast_to(norm(np.array([-0.5, -0.6, 0.6])), q.shape))
    return rename(m, bark="sequoia_bark", fissure="sequoia_fissure")


add("dead_giant", (184, 300), dead_giant, folder="assets/sprites/crane_flat/", foot=5)


def log_kind(name, size, r0, r1, *, bark, bark_mat, crack, foot, folder=A, ends=(3, 3), cut=True, moss=0.0, stub=0.0, plate=0.0, arch=None, rounds=0, pitch=14.0,
             seed=0) -> None:
    """A tree lying across the picture, its butt at the left. plate: the size
    of the root plate standing on end; arch: (x, width, height) of a tunnel."""
    half, tall = room(size, foot)

    def grow(rng, season):
        m = Mesh()
        x0, x1 = -half + ends[0], half - ends[1]
        path = np.array([[x0, 0, r0], [x0 * 0.4 + x1 * 0.6, 0, r0 * 0.4 + r1 * 0.6], [x1, 0, r1]])
        s = np.linspace(0, 1, int((x1 - x0) / 0.5))
        p = np.stack([np.interp(s, [0, 0.6, 1], path[:, k]) for k in range(3)], 1)
        m.tube(p, np.linspace(r0, r1, len(p)), "bark", int(TAU * r0 / 0.5), bark(rng), crack="fissure")
        for x, r, sd in ((x0, r0, -1), (x1, r1, 1)):
            # the ends: pale wood in rings
            rr, a = np.meshgrid(np.linspace(0, 1, 14), np.linspace(0, TAU, 25))
            q = np.stack([np.full(rr.shape, x + sd * 0.2) - sd * rr * 0.4 * 0, np.cos(a) * rr * r, r + np.sin(a) * rr * r], -1)
            m.grid(q, "cut", 0.45 + 0.13 * np.sin(rr * r * 3.0), np.broadcast_to(norm(np.array([sd, -0.5, 0.4])), q.shape))
        if cut:
            # turned a little toward you, so the sawn face shows
            rr, a = np.meshgrid(np.linspace(0, 1, 14), np.linspace(0, TAU, 25))
            q = np.stack([x0 + np.cos(a) * rr * r0 * 0.42 + 0.6, -r0 - 1.2 + np.cos(a) * rr * 0.6, r0 + np.sin(a) * rr * r0 * 0.96], -1)
            nn = np.broadcast_to(norm(np.array([-0.75, -0.6, 0.25])), q.shape)
            m.grid(q, "log_cut", 0.48 + 0.16 * np.sign(np.sin(rr * r0 * 3.4)) * (rr < 0.88) - 0.3 * (rr > 0.9), nn)
        if moss:
            c = np.stack([rng.uniform(x0 + 6, x1 - 2, 190), rng.normal(size=190) * r0 * 0.45, np.zeros(190)], 1)
            keep = np.sin(c[:, 0] * 0.35 + 1) + rng.normal(size=190) * 0.5 > 1 - 2 * moss
            c = c[keep]
            rr = np.interp(c[:, 0], [x0, x1], [r0, r1])
            c[:, 2] = rr + np.sqrt(np.maximum(rr ** 2 - c[:, 1] ** 2, 0.1))
            m.tufts(c, 1.0, "moss", rng, per=12, wide=0.4, out=np.repeat([[0, -0.3, 1.0]], len(c), 0), flat=0.6)
        if stub:
            a = np.array([x0 + (x1 - x0) * stub, 0, r0 * 1.5])
            m.tube(np.stack([a, a + [2.0, -0.4, r0 * 0.7], a + [3.4, -0.6, r0 * 1.0]]), [1.6, 1.2, 0.8], "bark", 8)
        if plate:
            # clear of the butt's near side, and set down on the ground
            c = np.array([x0 + plate * 0.3, -r0 - 2, plate * 0.98 + (r0 + 6) * math.sin(math.radians(pitch))])
            t, a = np.meshgrid(np.linspace(0, 1, 16), np.linspace(0, TAU, 40))
            lump = G.wrap_noise(rng, 14, 0.3)(a, t) - 0.5
            q = np.stack([c[0] + np.cos(a) * t * plate * 0.62 * (1 + lump * 0.25), c[1] - 2.5 - (1 - t ** 2) * 3 - lump * 3.5, c[2] + np.sin(a) * t * plate * 0.95 * (1 + lump * 0.25)], -1)
            m.grid(q, "root_soil", 0.5 + lump * 0.5)
            for k in range(18):
                b = k * TAU / 18 + rng.normal() * 0.15
                d = np.array([math.cos(b) * 0.66, 0, math.sin(b)])
                u = c + d * plate * 0.35 - np.array([0, 5.0, 0])
                e = c + d * plate * rng.uniform(1.0, 1.2) + np.array([rng.normal() * 1.2, -4.5, 0])
                e[0], e[2] = np.clip(e[0], -half + 0.5, half), np.clip(e[2], 0.6, tall - 0.4)
                m.tube(np.stack([u, (u + e) / 2 + rng.normal(size=3) * 1.2, e]), [1.7, 1.1, 0.35], "limb_red", 6)
        if arch:
            ax, tw, th = arch
            for k, name, y, v in ((1.24, "cut_wood", -r0 - 1.5, 0.5), (1.0, "char", -r0 - 2.0, 0.14)):
                a = np.linspace(0, math.pi, 15)
                xs = ax + np.concatenate([[tw / 2 * k], tw / 2 * k * np.cos(a), [-tw / 2 * k]])
                zs = np.concatenate([[0], th * 0.62 + th * 0.38 * k * np.sin(a), [0]]) - y * math.sin(math.radians(pitch))
                q = np.stack([np.stack([xs, np.full(17, y), zs], 1), np.stack([xs * 0 + ax, np.full(17, y), np.minimum(zs, th * 0.75)], 1)])
                m.grid(q, name, v, np.broadcast_to(norm(np.array([-0.3, -0.9, 0.3])), q.shape))
        for k in range(rounds):
            x, h = x1 + 6 + k * 8.4, (9, 8, 12, 8)[k % 4]
            m.tube([[x, 0, 0], [x, 0, h]], [4.1, 4.0], "bark", 26, G.fibres(rng, 1.6, 20, 0.6))
            rr, a = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, TAU, 22))
            m.grid(np.stack([x + np.cos(a) * rr * 4, np.sin(a) * rr * 4, np.full(rr.shape, h + 0.1)], -1), "cut", 0.5 + 0.14 * np.sin(rr * 12), np.broadcast_to(UP, rr.shape + (3,)))
        return rename(m, bark=bark_mat, fissure=crack, cut="log_cut" if cut else "cut_wood")
    add(name, size, grow, folder=folder, foot=foot, pitch=pitch, seed=seed)


ROPES = lambda rng: G.fibres(rng, 2.6, 30, 1.1, 0.24, 0.24)
FURROWS = lambda rng: G.plates(rng, 1.8, 7.0, 0.45, 0.2)
log_kind("tree_fallen_monarch", (300, 104), 15.0, 7.5, bark=ROPES, bark_mat="sequoia_bark", crack="sequoia_fissure", foot=8, cut=False, plate=23.0, ends=(9, 1))
log_kind("tree_fallen_wawona_tunnel", (392, 120), 20.5, 10.0, bark=ROPES, bark_mat="sequoia_bark", crack="sequoia_fissure", foot=1, cut=False, plate=24.0, ends=(13, 36),
         folder=MG, arch=(-46.0, 22.0, 34.0), rounds=4)
log_kind("log_fallen_a", (128, 40), 6.6, 5.0, bark=FURROWS, bark_mat="log_bark", crack="snag_dark", foot=7, moss=0.55, stub=0.62, ends=(4, 3))
log_kind("log_fallen_b", (104, 36), 5.8, 4.4, bark=FURROWS, bark_mat="log_bark", crack="snag_dark", foot=7, moss=0.12, stub=0.34, ends=(4, 3))


def stump(rng, season, size, foot):
    half, tall = room(size, foot)
    m = Mesh()
    r, h = half * 0.72, tall * 0.62
    G.trunk(m, [[0, 0, 0], [0, 0, h]], r, r * 0.94, G.plates(rng, 1.7, 6.0, 0.4, 0.2), flare=r * 0.32, flare_h=h * 0.7)
    rr, a = np.meshgrid(np.linspace(0, 1, 16), np.linspace(0, TAU, 34))
    m.grid(np.stack([np.cos(a) * rr * r * 0.95, np.sin(a) * rr * r * 0.95, np.full(rr.shape, h + 0.15)], -1), "log_cut",
           0.5 + 0.15 * np.sign(np.sin(rr * r * 3.2)) - 0.35 * (rr > 0.92), np.broadcast_to(norm(np.array([-0.2, -0.2, 1])), rr.shape + (3,)))
    c = np.stack([rng.uniform(-1, 0.1, 26) * r, np.full(26, 0.0), rng.uniform(0, h * 0.4, 26)], 1)
    c[:, 1] = -np.sqrt(np.maximum((r * 1.15) ** 2 - c[:, 0] ** 2, 0.2))
    m.tufts(c, 0.9, "moss", rng, per=10, wide=0.4, out=np.repeat([[-0.4, -0.6, 0.7]], 26, 0))
    return rename(m, bark="log_bark", fissure="snag_dark")


for name, size, folder in (("log_stump", (52, 44), A), ("stump", (32, 28), "assets/sprites/curry/")):
    add(name, size, lambda rng, season, size=size: stump(rng, season, size, 1), folder=folder, foot=1, pitch=30)


def sentinel(rng, season):
    """The Jeffrey pine that stood on Sentinel Dome, lying where it fell in
    2003: silver, twisted, its dead limbs still swept by the wind."""
    half, tall = room((144, 48), 5)
    m = Mesh()
    f = np.linspace(0, 1, 40)
    x = -half + 4 + f * (half * 1.45)
    z = 3.4 + np.sin(f * 2.6) * 2.6
    p = np.stack([x, np.sin(f * 5) * 1.2, z], 1)
    m.tube(p, 3.3 - 2.1 * f, "bark", 24, G.fibres(rng, 1.2, 12, 0.5, 0.24, 0.24), crack="fissure")
    for k in range(9):
        a = k / 9 * TAU
        e = p[0] + np.array([-abs(math.cos(a)) * 3.0, math.sin(a) * 2 - 1, math.sin(a * 1.3) * 5.5 + 1])
        e[2] = max(e[2], 0.4)
        m.tube(np.stack([p[1], (p[1] + e) / 2, e]), [1.7, 1.0, 0.3], "bark", 6)
    for s, ln, up, y in ((0.3, 9, 0.75, -1), (0.44, 15, 0.95, -0.5), (0.56, 12, 0.55, -1.4), (0.66, 17, 0.8, 0.4), (0.76, 15, 0.45, -1), (0.86, 16, 0.7, 0.5), (0.95, 13, 0.35, -0.6), (1.0, 12, 0.12, 0)):
        c = G.on(p, s)
        q = np.linspace(0, 1, 7)[:, None]
        e = np.array([ln, y * 2, ln * up])
        path = c + e * np.concatenate([q, q, q ** 1.2], 1) + np.concatenate([np.zeros((7, 2)), np.sin(q * 6 + s * 9) * 0.6], 1)
        path[:, 0], path[:, 2] = np.minimum(path[:, 0], half - 0.6), np.clip(path[:, 2], 0.4, tall - 0.5)
        m.tube(path, np.linspace(0.95, 0.24, 7), "bark", 6)
        for j in (3, 5):
            d = np.array([rng.uniform(1.5, 3.5), -0.5, rng.uniform(1.2, 3.2) * (1 if j % 2 else -0.6)])
            g = path[j] + d
            g[0], g[2] = min(g[0], half - 0.5), np.clip(g[2], 0.4, tall - 0.4)
            m.tube(np.stack([path[j], g]), [0.42, 0.18], "bark", 4)
    return rename(m, bark="snag", fissure="snag_dark")


add("sentinel_jeffrey", (144, 48), sentinel, folder=GP, foot=5, pitch=14)
leafy_kind("apple_tree", (72, 84), {SUMMER: on_trees(("apple_leaf", 1), flowers=[("apple_fruit", 14, 1.2, "berry")])}, trunk=11, lean=1.5, lobes=12, lobe=(4, 6), r0=1.7,
           bark=lambda r: G.plates(r, 1.4, 2.4, 0.25, 0.16), bark_mat="apple_bark", crack="ponderosa_fissure", tuft=1.5, per=20, wide=0.38, crown_low=0.24, shape=(0.92, 0.88),
           folder="assets/sprites/curry/", foot=5)


# ----------------------------------------------------- what lies between them

C = "assets/sprites/clutter/"
herb_kind("wild_dry_grass", (20, 18), {SUMMER: grass("grass_fall", "grass_seed", n=16, w=0.32, heads=3, high=0.95, width=0.3)}, folder=C, foot=3, detail=1.0)
herb_kind("wild_sedge", (20, 18), {SUMMER: grass("grass_leaf", "grass_leaf", n=18, w=0.32, heads=0, high=0.95, width=0.3)}, folder=C, foot=3, detail=1.0)
pine_kind("wild_seedling", (18, 26), extra=(), folder=C, low=0.16, shape=[(0, 3.6), (0.5, 2.6), (1, 0.8)], r0=0.45, r1=0.2, needle="ponderosa_needle", tuft=(1.1, 1.6), per=22,
          wide=0.15, gap=1.1, tufts=6, start=0.4, limb_r=0.25, stubs=0, bark=BLACKJACK, flare=0.1, side_twigs=0.3)
KINDS["wild_seedling"].foot = 1


def bed(flowers, leaf, season_of):
    """A raised bed edged in river stones, planted thick."""
    def build(rng, half, tall):
        m = Mesh()
        deep = half * 0.42
        t, a = np.meshgrid(np.linspace(0, 1, 9), np.linspace(0, TAU, 34))
        q = np.stack([np.cos(a) * t * (half - 1.5), np.sin(a) * t * (deep - 0.8), 1.0 + (1 - t ** 2) * 1.1], -1)
        m.grid(q, "soil", 0.45, np.broadcast_to(UP, q.shape))
        ring = max(14, int(half * 2 * 1.35))
        for i in range(ring):
            b = i / ring * TAU
            m.ellipsoid([math.cos(b) * (half - 1.4), math.sin(b) * (deep - 0.6), 0.9], [rng.uniform(1.3, 1.8), 1.3, rng.uniform(1.0, 1.45)], "stone", rng.uniform(0.4, 0.62), 7, 9)
        high = max(1.0, tall - deep)
        for i in range(int(half * 3.4)):
            b, d = rng.random() * TAU, math.sqrt(rng.random())
            c = np.array([math.cos(b) * d * (half - 4.2), math.sin(b) * d * (deep - 2.4), 1.4])
            if season_of == WINTER:
                if i % 3 == 0:
                    m.ellipsoid(c, [rng.uniform(1.5, 3.2), 1.4, 0.8], "snow", 0.55, 6, 9)
                continue
            for _ in range(5):
                G.blade(m, c, rng.uniform(0.2, 1.0), rng.random() * TAU, rng.uniform(2.6, 4.2), 0.6, leaf, bend=0.5, val=0.4 + 0.2 * rng.random(), n=5)
            if (season_of == SUMMER and i % 5 < 3) or (season_of == FALL and i % 7 == 0):
                name = flowers[int((c[0] + half) / (half * 2) * len(flowers) * 2) % len(flowers)]
                e = c + [rng.normal() * 0.5, 0, rng.uniform(0.45, 0.8) * high * 0.72]
                m.tube(np.stack([c, e]), [0.25, 0.2], leaf, 4)
                G.bloom(m, rng, e, rng.uniform(1.35, 1.7), name, "star" if i % 2 else "puff", "f_yellow" if i % 2 and name != "f_yellow" else "")
        for v in m.v:  # so the front stones, not the middle, stand at the foot
            v[..., 1] += deep + 0.9
        return m
    return build


for i, f in enumerate((("f_red", "f_yellow", "f_white"), ("f_purple", "f_white", "f_pink"), ("f_yellow", "f_orange", "f_red"))):
    herb_kind("flower_bed_%d" % i, (68, 24), {SUMMER: bed(f, "rose_leaf", SUMMER)}, folder=C, foot=3, pitch=26)
for v, f in zip("abc", (("f_purple", "f_white"), ("f_orange", "f_yellow", "f_red"), ("f_pink", "f_white", "f_purple"))):
    herb_kind("garden_flowerbed_" + v, (104, 48), {SUMMER: bed(f, "rose_leaf", SUMMER), FALL: bed(f, "brack_fall", FALL), WINTER: bed(f, "fern_dead", WINTER)}, foot=1, pitch=30)


# ------------------------------------------------------------------- litter

def litter_kind(name, size, scatter, **look) -> None:
    """Small things lying flat, looked down on more steeply than a tree is, and
    as big as the litter modelled into the ground they lie on."""
    half, tall = room(size, 1)
    pitch = 38
    deep = (tall - 2.2) / math.sin(math.radians(pitch))  # how far back the ground goes

    def grow(rng, season):
        m = Mesh()
        scatter(m, rng, half, deep)
        return m
    add(name, size, grow, folder=C, foot=1, pitch=pitch, look=look)


def fallen_leaves(m, rng, half, deep):
    """Oak and maple leaves, lobed and curling at the edge as they dry."""
    for k, (x, y, mat) in enumerate(((-0.66, 0.5, "litter_a"), (-0.18, 0.86, "litter_b"), (0.06, 0.34, "litter_a"), (0.42, 0.8, "litter_c"), (0.7, 0.28, "litter_b"), (-0.36, 0.06, "litter_b"))):
        a = rng.uniform(-0.5, 0.5) + (math.pi if k % 2 else 0)
        ln, wd = rng.uniform(4.0, 4.8), rng.uniform(1.25, 1.55)
        s, t = np.meshgrid(np.linspace(0, 1, 22), np.linspace(-1, 1, 9))
        w = wd * np.sin(np.pi * np.clip(s * 0.94 + 0.05, 0, 1)) ** 0.6 * (1 + 0.3 * np.cos(s * TAU * 2.5 + 0.6))
        u, v = (s - 0.5) * ln, t * w
        z = 0.35 + 0.75 * np.abs(t) ** 2 * (0.6 + 0.4 * np.sin(s * 5 + k)) + 0.5 * (s - 0.5) ** 2 + 0.12 * k
        p = np.stack([x * half + u * math.cos(a) - v * math.sin(a), y * deep + 1.0 + (u * math.sin(a) + v * math.cos(a)) * 1.0, z], -1)
        p[..., 0] = np.clip(p[..., 0], -half + 0.8, half - 0.8)
        n = norm(np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0)))
        # dark along the midrib
        m.grid(p, mat, np.where(np.abs(t) < 0.16, 0.2, 0.5), np.where(n[..., 2:] < 0, -n, n))
        m.tube(np.stack([p[4, 0], p[4, 0] - [math.cos(a) * 0.9, math.sin(a) * 0.9, 0]]), [0.3, 0.25], mat, 4, val=0.3)


def fallen_needles(n: int, spread: float):
    """Pine needles as they drop: in threes, still held in their sheath."""
    def scatter(m, rng, half, deep):
        for i in range(n):
            x = half * spread * (-1 + 2 * (i + 0.5) / n) + rng.normal() * 0.5
            y, a = deep * ((i * 0.618) % 1), rng.uniform(-0.5, 0.5) + (math.pi if rng.random() < 0.5 else 0)
            for k in (-1, 0, 1):
                b = a + k * rng.uniform(0.3, 0.42)
                ln = rng.uniform(4.0, 5.0)
                s = np.linspace(0, 1, 6)
                p = np.stack([x + np.cos(b + s * k * 0.25) * s * ln - math.cos(a) * ln * 0.5, y + np.sin(b + s * k * 0.25) * s * ln * 1.3, 0.3 + s * 0.4 + 0.1 * i], 1)
                p[:, 0] = np.clip(p[:, 0], -half + 0.6, half - 0.6)
                m.tube(p, [0.34, 0.32, 0.3, 0.3, 0.28, 0.26], "litter_a" if i % 3 else "litter_b", 5, val=0.42 + 0.12 * k)
    return scatter


def fallen_cones(m, rng, half, deep):
    """Two pine cones on their sides, their scales in crossing spirals."""
    for x, y, a, ln, r in ((-0.42, 0.75, 0.25, 4.6, 1.6), (0.42, 0.2, -0.3, 3.9, 1.35)):
        c, d = np.array([x * half, y * deep, r * 0.9]), np.array([math.cos(a), math.sin(a), 0.0])
        side = np.array([-d[1], d[0], 0.0])
        body = lambda s: r * np.sin(np.pi * (0.12 + 0.82 * s)) ** 0.7 * (1 - 0.35 * s)
        s = np.linspace(0, 1, 10)
        m.tube(c + d * (s[:, None] - 0.5) * ln, body(s) * 0.8, "cone", 12, val=0.15)
        n = int(ln * 7)
        for i in range(n):
            s, b = (i + 0.5) / n, i * 2.39996
            out = side * math.cos(b) + UP * math.sin(b)
            m.ellipsoid(c + d * (s - 0.5) * ln + out * body(s) * 0.92 + d * 0.25, [0.5, 0.5, 0.36], "cone", 0.75 if i % 2 else 0.4, 5, 7)


def fallen_twigs(m, rng, half, deep):
    """A weathered branch and the odd stick off it."""
    for pts, r, mat in ((((-17, 5, 0.8), (-9, 7.5, 1.2), (0, 6, 1.0), (9, 8.6, 1.3), (16.5, 9.6, 0.8)), 0.62, "deadlimb"), (((-9, 7.5, 1.2), (-5, 11, 1.8), (-3, 12.4, 1.6)), 0.42, "deadlimb"),
                        (((0, 6, 1.0), (5, 3.4, 1.0), (12, 2.4, 0.6)), 0.45, "deadlimb"), (((9, 8.6, 1.3), (12, 6.4, 1.4)), 0.36, "deadlimb"), (((-14, 11.4, 0.6), (-7.5, 10.6, 0.7)), 0.5, "limb")):
        p = np.array(pts, float) * [half / 18.5, deep / 13.0, 1]
        s = np.linspace(0, 1, 14)
        q = np.stack([np.interp(s, np.linspace(0, 1, len(p)), p[:, k]) for k in range(3)], 1)
        q[1:-1] += rng.normal(size=(12, 3)) * [0.12, 0.2, 0.1]
        m.tube(q, np.linspace(r, r * 0.55, 14), mat, 8)


def lichen_stone(m, rng, half, deep):
    """A pale stone lying in the duff, crusted with map lichen in rings."""
    a, t = np.meshgrid(np.linspace(0, TAU, 72), np.linspace(0, 1, 30))
    lump = G.wrap_noise(rng, 7, 0.5)(a, t) - 0.5
    rx, ry, hi = half - 1.4, deep * 0.5, 2.6
    r = np.sin(t * np.pi / 2)
    p = np.stack([np.cos(a) * r * rx * (1 + 0.12 * lump), deep * 0.44 + np.sin(a) * r * ry * (1 + 0.12 * lump), np.cos(t * np.pi / 2) ** 0.7 * hi * (1 + 0.25 * lump)], -1)
    n = norm(np.stack([p[..., 0] / rx ** 2, (p[..., 1] - deep * 0.44) / ry ** 2, p[..., 2] / hi ** 2 + 0.02], -1))
    m.grid(p, "stone", 0.55 + 0.3 * lump, n)
    for x, y, big, mat in ((-0.5, 0.1, 1.7, "moss"), (0.34, 0.5, 1.5, "moss"), (0.5, -0.3, 1.3, "litter_a"), (-0.12, 0.6, 1.1, "litter_a"), (-0.05, -0.45, 1.3, "moss")):
        d = np.hypot(p[..., 0] - x * rx, (p[..., 1] - deep * 0.44 - y * ry) * 1.15) + (G.wrap_noise(rng, 24, 0.16)(a, t) - 0.5) * 1.5
        q = p + n * np.where(d < big, 0.2, -0.3)[..., None]
        m.grid(q, mat, np.where(d > big * 0.62, 0.75, 0.45), n)


litter_kind("wild_leaves", (32, 16), fallen_leaves, least=2)
litter_kind("wild_needles_a", (36, 16), fallen_needles(5, 0.72), outline=False, least=1)
litter_kind("wild_needles_b", (26, 12), fallen_needles(3, 0.5), outline=False, least=1)
litter_kind("wild_cones", (24, 14), fallen_cones, least=1)
litter_kind("wild_twigs", (40, 16), fallen_twigs, least=2)
litter_kind("wild_lichen", (28, 14), lichen_stone, least=2)
