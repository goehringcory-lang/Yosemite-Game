"""The trees that tell you how high you are: the species the park's life
zones turn on, painted with the same kit as the Valley's.

- red fir (Abies magnifica): the 6,500-9,000 ft belt of Glacier Point Road,
  the north rim and White Wolf.
- Jeffrey pine (Pinus jeffreyi): the ponderosa's mountain cousin, on the rims
  and the granite of the Tioga Road.
- Sierra juniper (Juniperus grandis): squat and ancient on bare granite.
- western white pine (Pinus monticola): with the red fir and the lodgepole,
  7,500-10,000 ft.
- mountain hemlock (Tsuga mertensiana): cold north slopes and lake basins up
  to treeline, its leader nodding.
- whitebark pine (Pinus albicaulis): treeline.
- Douglas-fir (Pseudotsuga menziesii): the Valley's shaded south side and the
  lower canyons.
- bigleaf maple, black cottonwood, quaking aspen: the broadleaves of talus,
  river bank and high wet meadow.
- more white firs, so a fir forest isn't one tree repeated.
"""
from __future__ import annotations

import math

import numpy as np

import pines
from broadleaf import Broadleaf, Look, Plan
from conifers import snow_cover
from kit import FOOT, Art, value_noise


def white_fir(W: int, H: int, variant: str, season: str = "summer") -> Art:
    """Abies concolor again. b: a young tree, limbs to the ground; c: an old
    one, the trunk bare below and the top rounded off."""
    if variant == "b":
        return pines.fir(W, H, 9111, needle="white_fir_needle", bark="white_fir_bark", top=3, crown_bottom=H - 8,
                         env=[(0, 14), (0.25, 12.5), (0.55, 9), (0.8, 5.5), (1.0, 1.8)], r_base=2.0, whorl=3.2,
                         per_whorl=5, stubs=0, season=season)
    return pines.fir(W, H, 9121, needle="white_fir_needle", bark="white_fir_bark", top=4, crown_bottom=H - 34,
                     env=[(0, 13), (0.2, 17), (0.5, 14.5), (0.8, 9.5), (1.0, 4.5)], r_base=3.2, whorl=4.0,
                     per_whorl=5, stubs=4, spire=3, plates=(2.4, 5.0), fissure_w=0.42, season=season)


def red_fir(W: int, H: int, variant: str, season: str = "summer") -> Art:
    """Abies magnifica: a tall, strict spire of short, level limbs in neat
    tiers, deep blue-green, on a column of furrowed red-purple bark. a: an
    old tree, bare below; b: mature; c: a young 'silvertip'."""
    spec = {
        "a": dict(seed=9212, cb=H - 40, env=[(0, 10), (0.2, 14), (0.5, 12), (0.8, 7.5), (1.0, 2.2)], r=3.2, whorl=3.6, stubs=4),
        "b": dict(seed=9313, cb=H - 22, env=[(0, 12.5), (0.25, 13.5), (0.55, 10), (0.8, 6), (1.0, 1.8)], r=2.6, whorl=3.3, stubs=2),
        "c": dict(seed=9414, cb=H - 9, env=[(0, 12), (0.25, 10), (0.55, 7), (0.8, 4), (1.0, 1.4)], r=1.7, whorl=2.9, stubs=0),
    }[variant]
    return pines.fir(W, H, spec["seed"], needle="red_fir_needle", bark="red_fir_bark", top=2, crown_bottom=spec["cb"],
                     env=spec["env"], r_base=spec["r"], whorl=spec["whorl"], per_whorl=5, tuft_r=(1.6, 2.5),
                     stubs=spec["stubs"], plates=(2.2, 5.0), fissure_w=0.5, droop=0.12, season=season)


def jeffrey(W: int, H: int, variant: str, season: str = "summer") -> Art:
    """Pinus jeffreyi. a: an old tree, a tall column of pink-brown plates
    under an open, rounded crown of blue-grey-green tufts; b: mature; c: the
    tree of the granite domes, short and stout, its crown flagged out to
    leeward by the wind."""
    kw = dict(needle="jeffrey_needle", bark="jeffrey_bark", fissure="ponderosa_fissure", season=season)
    if variant == "a":
        return pines.pine(W, H, 5111, top=5, crown_bottom=H * 0.52, env=[(0, 16), (0.25, 23), (0.55, 25), (0.8, 21), (1.0, 11)],
                          r_base=3.8, r_top=1.1, lean=1.2, spacing=2.9, tuft_r=(2.4, 3.8), flat_top=0.4, stubs=3,
                          droop=(0.5, 0.1), upturn=(1.0, 0.6), cones=5, plates=(4.2, 8.0), **kw)
    if variant == "b":
        return pines.pine(W, H, 5212, top=6, crown_bottom=H * 0.62, env=[(0, 18), (0.3, 22), (0.6, 19), (0.85, 13), (1.0, 5)],
                          r_base=3.3, r_top=1.0, lean=-0.8, spacing=2.9, tuft_r=(2.2, 3.5), stubs=2,
                          droop=(0.45, 0.05), upturn=(0.95, 0.55), cones=4, plates=(3.6, 7.0), **kw)
    return pines.pine(W, H, 5313, top=8, crown_bottom=H * 0.6, env=[(0, 20), (0.3, 26), (0.65, 24), (1.0, 12)],
                      r_base=4.2, r_top=1.4, lean=7.0, spacing=3.4, tuft_r=(2.2, 3.5), flat_top=0.75, stubs=2,
                      droop=(0.3, 0.0), upturn=(0.6, 0.3), cones=3, plates=(3.6, 6.0), side_bias=0.55, long_limbs=2,
                      limb_r=1.6, **kw)


def western_white_pine(W: int, H: int, variant: str, season: str = "summer") -> Art:
    """Pinus monticola: a slender column of dark bark broken into small square
    plates, short level limbs with upswept tips, blue-green and soft, and the
    long cones hanging from the highest limbs."""
    if variant == "a":
        return pines.pine(W, H, 6311, needle="wwp_needle", bark="wwp_bark", fissure="ponderosa_fissure", top=4,
                          crown_bottom=H * 0.6, env=[(0, 11), (0.3, 15), (0.6, 14), (0.85, 12), (1.0, 8)], r_base=3.0,
                          r_top=1.0, lean=0.4, spacing=4.2, tuft_r=(1.9, 3.0), stubs=4, droop=(0.15, 0.0),
                          upturn=(0.7, 0.5), plates=(2.4, 2.8), fissure_w=0.5, long_limbs=2, hang_cones=2,
                          flat_top=0.4, limb_r=1.1, plate_light=0.3, season=season)
    return pines.pine(W, H, 6412, needle="wwp_needle", bark="wwp_bark", fissure="ponderosa_fissure", top=5,
                      crown_bottom=H * 0.7, env=[(0, 12), (0.3, 14), (0.6, 12), (0.85, 8), (1.0, 4)], r_base=2.5,
                      r_top=0.9, lean=-0.5, spacing=3.8, tuft_r=(1.8, 2.8), stubs=3, droop=(0.15, 0.0),
                      upturn=(0.7, 0.5), plates=(2.2, 2.6), fissure_w=0.5, long_limbs=1, hang_cones=2, limb_r=1.0,
                      plate_light=0.3, season=season)


def douglas_fir(W: int, H: int, variant: str, season: str = "summer") -> Art:
    """Pseudotsuga menziesii: a broad, dense pyramid of dark yellow-green,
    the long limbs sweeping down and the branchlets hanging from them, on a
    trunk of thick, corky, deep-furrowed brown bark."""
    if variant == "a":
        return pines.pine(W, H, 6611, needle="douglas_needle", bark="douglas_bark", fissure="ponderosa_fissure", top=4,
                          crown_bottom=H * 0.7, env=[(0, 21), (0.2, 23), (0.5, 18), (0.8, 10), (1.0, 3)], r_base=3.8,
                          r_top=0.9, lean=0.6, spacing=3.0, tuft_r=(2.0, 3.1), tuft_spacing=2.2, stubs=3,
                          droop=(0.6, 0.25), upturn=(0.5, 0.2), plates=(2.6, 9.0), fissure_w=0.6, spikes=9, spike=0.6,
                          start=0.2, top_tufts=3, limb_r=1.2, plate_light=0.2, season=season)
    return pines.pine(W, H, 6712, needle="douglas_needle", bark="douglas_bark", fissure="ponderosa_fissure", top=5,
                      crown_bottom=H * 0.8, env=[(0, 20), (0.25, 19), (0.55, 14), (0.8, 8), (1.0, 2.5)], r_base=3.0,
                      r_top=0.8, lean=-0.5, spacing=2.8, tuft_r=(1.9, 2.9), tuft_spacing=2.2, stubs=1,
                      droop=(0.55, 0.2), upturn=(0.5, 0.2), plates=(2.4, 8.0), fissure_w=0.55, spikes=9, spike=0.6,
                      start=0.2, top_tufts=3, limb_r=1.1, plate_light=0.2, season=season)


def hemlock(W: int, H: int, variant: str, season: str = "summer") -> Art:
    """Tsuga mertensiana: a narrow, dark, blue-grey spire, every limb
    drooping and its tip hanging, and the leader at the very top nodding
    over to one side, which no other Sierra conifer does."""
    spec = {
        "a": dict(seed=9511, cb=H - 20, env=[(0, 12), (0.2, 13.5), (0.5, 10), (0.8, 6), (1.0, 2)], r=2.9, whorl=2.9, stubs=2),
        "b": dict(seed=9612, cb=H - 12, env=[(0, 11.5), (0.25, 11), (0.55, 8), (0.8, 4.5), (1.0, 1.6)], r=2.2, whorl=2.7, stubs=1),
        "c": dict(seed=9713, cb=H - 8, env=[(0, 10), (0.3, 8.5), (0.6, 5.5), (1.0, 1.4)], r=1.6, whorl=2.5, stubs=0),
    }[variant]
    art = pines.fir(W, H, spec["seed"], needle="hemlock_needle", bark="hemlock_bark", top=7, crown_bottom=spec["cb"],
                    env=spec["env"], r_base=spec["r"], whorl=spec["whorl"], per_whorl=6, tuft_r=(1.5, 2.4), droop=0.75,
                    stubs=spec["stubs"], plates=(1.8, 6.0), fissure_w=0.45, spire=4)
    # the nodding leader
    side = 1 if variant != "b" else -1
    cx = W / 2.0
    m, info = art.polyline([(cx, 9), (cx + side * 0.6, 5), (cx + side * 2.2, 2.6), (cx + side * 4.2, 3.6)], 1.2, 0.6)
    art.put(m, "needle", 0.45 + 0.4 * Art.diffuse(info[1], info[2]))
    if season == "winter":
        snow_cover(art, spec["seed"], 0.7)
    return art


def juniper(W: int, H: int, variant: str, season: str = "summer") -> Art:
    """Juniperus grandis on the granite: a trunk far too thick for its
    height, cinnamon and shreddy, twisted, forking low into a few great
    limbs; a dense, rounded crown of grey-green scale leaves; and a dead,
    silver spike or two where lightning and wind have killed the top."""
    seed = 1811 if variant == "a" else 1822
    plan = Plan(trunk_h=13 if variant == "a" else 10, trunk_r=5.6 if variant == "a" else 4.8,
                lean=4.0 if variant == "a" else -5.0, levels=3, children=(3, 2, 2), spread=((0.5, 0.95), (0.4, 0.8), (0.3, 0.6)),
                first_len=20, thin=0.6, tropism=0.05, wobble=0.3)
    t = Broadleaf(W, H, seed, plan, "juniper_bark", {"deadlimb": "deadlimb"}, crown_w=W * 0.92, crown_top=9,
                  lobe=(4.5, 6.5), clump_r=(2.2, 3.4), per_lobe=(5, 8), bark_plates=(1.5, 9.0), fissure="cedar_fissure",
                  spikes=7, spike=0.3, twigs=0, along=0.8, fissure_w=0.35)
    art = t.paint(Look(leaves=[("juniper_leaf", 1.0)], snow=0.0))
    # the dead top: bleached wood standing out of the crown
    sx = t.cx + (3 if variant == "a" else -4)
    pts = [(sx, t.cy), (sx + 1.0, t.cy - t.ry * 0.7), (sx - 0.5, 2.5)]
    m, info = art.polyline(pts, 2.0, 0.5)
    art.put(m, "deadlimb", 0.3 + 0.6 * Art.diffuse(info[1], info[2]))
    for dy, dx, ln in ((0.55, -1, 5), (0.35, 1, 4)):
        yy = 2.5 + (t.cy - t.ry * 0.7 - 2.5) * dy + 3
        m, info = art.capsule(sx, yy, sx + dx * ln, yy - 2.5, 0.8, 0.4)
        art.put(m, "deadlimb", 0.35 + 0.5 * Art.diffuse(info[1], info[2]))
    # a strip of the trunk the wind has barked: silver
    strip = (art.mat == art.m("bark")) & (np.abs(art.X - (t.bx + 1.5)) < 1.2) & (art.Y > t.by - plan.trunk_h * t.fy * 0.9)
    art.recolor(strip & (value_noise(W, H, 4, seed) > 0.35), "deadlimb")
    if season == "winter":
        up = (art.mat == art.m("juniper_leaf"))
        top = up & ~np.roll(up, 2, axis=0) | (up & (value_noise(W, H, 3, seed + 4) > 0.62) & (art.Y < t.cy))
        art.put(top, "snow", 0.8)
    return art


def whitebark(W: int, H: int, variant: str, season: str = "summer") -> Art:
    """Pinus albicaulis again. b: a sheltered tree, several pale stems
    standing well up; c: a tree on a ridge, flagged flat to leeward."""
    if variant == "b":
        plan = Plan(trunk_h=24, trunk_r=1.9, levels=2, children=(2, 2, 2), spread=((0.2, 0.45), (0.25, 0.5)),
                    first_len=16, thin=0.65, tropism=0.1, wobble=0.2, stems=4, stem_spread=0.32)
        t = Broadleaf(W, H, 1612, plan, "whitebark_bark", {}, crown_w=W * 0.95, crown_top=3, lobe=(3.0, 4.6),
                      clump_r=(1.8, 2.8), per_lobe=(4, 6), along=0.8, spikes=13, spike=0.9, twigs=0, wide=1.0)
    else:
        plan = Plan(trunk_h=9, trunk_r=2.0, lean=14.0, levels=2, children=(2, 2, 2), spread=((0.3, 0.6), (0.3, 0.6)),
                    first_len=14, thin=0.65, tropism=-0.02, wobble=0.22, stems=3, stem_spread=0.9)
        t = Broadleaf(W, H, 1623, plan, "whitebark_bark", {}, crown_w=W * 0.96, crown_top=4, lobe=(3.0, 4.4),
                      clump_r=(1.7, 2.6), per_lobe=(4, 6), along=0.8, spikes=13, spike=0.9, twigs=0, wide=2.4)
    return t.paint(Look(leaves=[("whitebark_needle", 1.0)]))


def maple(W: int, H: int, variant: str, season: str = "summer") -> Art:
    """Acer macrophyllum on the Valley's talus and stream banks: several
    mossy trunks leaning out from one base under a broad dome of the biggest
    leaves in the park; clear gold in October, bare in winter."""
    seed = 2511 if variant == "a" else 2522
    plan = Plan(trunk_h=17, trunk_r=2.6, levels=3, children=(2, 3, 2), spread=((0.3, 0.6), (0.35, 0.7), (0.3, 0.6)),
                first_len=24, thin=0.62, tropism=0.07, wobble=0.18, stems=3 if variant == "a" else 2, stem_spread=0.4)
    t = Broadleaf(W, H, seed, plan, "maple_bark", {"moss": "moss"}, crown_w=W * 0.97, crown_top=3, lobe=(7.0, 10.0),
                  clump_r=(2.9, 4.4), per_lobe=(5, 8), bark_plates=(2.0, 5.0), fissure="ponderosa_fissure", spikes=6,
                  spike=0.5, twigs=4, twig_len=5.0)
    looks = {
        "summer": Look(leaves=[("maple_leaf", 1.0)]),
        "fall": Look(leaves=[("maple_fall", 0.85), ("maple_leaf", 0.15)], density=0.9),
        "winter": Look(leaves=[], snow=0.25),
    }
    art = t.paint(looks.get(season, looks["summer"]))
    # moss on the lit side of the trunks
    bark = art.mat == art.m("bark")
    art.recolor(bark & (value_noise(W, H, 3.0, seed + 2) > 0.58) & (art.Y > H * 0.45), "moss")
    return art


def cottonwood(W: int, H: int, variant: str, season: str = "summer") -> Art:
    """Populus trichocarpa along the Merced: the Valley's tallest broadleaf,
    a straight grey furrowed trunk and a tall, open crown of upswept limbs,
    the leaves dark above and silver below; yellow in fall."""
    seed = 2611 if variant == "a" else 2622
    plan = Plan(trunk_h=24, trunk_r=3.6 if variant == "a" else 3.0, lean=1.0 if variant == "a" else -1.5, levels=3,
                children=(3, 3, 2), spread=((0.2, 0.5), (0.25, 0.55), (0.3, 0.6)), first_len=44, thin=0.6, tropism=0.14,
                wobble=0.16)
    t = Broadleaf(W, H, seed, plan, "cottonwood_bark", {}, crown_w=W * 0.95, crown_top=3, lobe=(5.5, 8.0),
                  clump_r=(2.2, 3.5), per_lobe=(5, 8), bark_plates=(2.4, 8.0), fissure="ponderosa_fissure", spikes=8,
                  spike=0.42, twigs=4, twig_len=5.0, along=0.9, wide=1.0, fissure_w=0.45)
    looks = {
        "summer": Look(leaves=[("cottonwood_leaf", 1.0)]),
        "fall": Look(leaves=[("cottonwood_fall", 0.8), ("cottonwood_leaf", 0.2)], density=0.85),
        "winter": Look(leaves=[], snow=0.2),
    }
    return t.paint(looks.get(season, looks["summer"]))


def aspen(W: int, H: int, variant: str, season: str = "summer") -> Art:
    """Populus tremuloides at the edge of a high wet meadow: a slim white
    trunk marked with black scars, and a small, light crown of round leaves
    that never hold still; pure gold for two weeks in fall."""
    seed = {"a": 2711, "b": 2722, "c": 2733}[variant]
    plan = Plan(trunk_h=15, trunk_r=1.7 if variant != "c" else 1.3, lean={"a": 0.6, "b": -1.2, "c": 0.3}[variant], levels=3,
                children=(3, 3, 2), spread=((0.25, 0.55), (0.3, 0.6), (0.3, 0.6)), first_len=26, thin=0.6, tropism=0.12,
                wobble=0.14)
    t = Broadleaf(W, H, seed, plan, "aspen_bark", {"scar": "aspen_scar"}, crown_w=W * 0.97, crown_top=3, lobe=(5.0, 7.0),
                  clump_r=(1.9, 2.9), per_lobe=(6, 9), spikes=7, spike=0.3, twigs=3, twig_len=3.5, along=1.0, wide=1.3)
    looks = {
        "summer": Look(leaves=[("aspen_leaf", 1.0)]),
        "fall": Look(leaves=[("aspen_fall", 1.0)], density=0.92),
        "winter": Look(leaves=[]),
    }
    art = t.paint(looks.get(season, looks["summer"]))
    # the black scars where old limbs were shed, and the dark, rough foot
    rng = np.random.default_rng(seed + 1)
    bark = art.mat == art.m("bark")
    for _ in range(9):
        y = rng.uniform(H * 0.3, H - FOOT - 3)
        row = bark & (np.abs(art.Y - y) < 0.8)
        xs = np.where(row.any(axis=0))[0]
        if xs.size:
            x = art.X[0, rng.choice(xs)]
            art.put(row & (np.abs(art.X - x) < 1.4), "scar", 0.4)
    art.recolor(bark & (art.Y > H - FOOT - 4) & (value_noise(W, H, 2, seed) > 0.4), "scar")
    return art
