"""The four-footed animals, facing right: a shared body plan (quad) and what
makes each one itself. See pose.py for the drawing kit."""
from __future__ import annotations

import math

from pose import EYE, NOSE, PUPIL, STILL, TROT, Fig, add, gait, ik, lerp, mix

WALK_FRAMES = 8


def limb(f: Fig, top, foot, lens, bend, rs, color, dim=0, line=None, sole=None, sole_h=1.6, toe=0.0, round_=3.0, points=None):
    """A leg from the body to the ground. [toe] > 0 gives it a paw reaching
    that far forward; [sole] is the colour of the hoof or foot."""
    ankle = (foot[0], foot[1] - rs[2])
    knee = ik(top, ankle, lens[0], lens[1], bend)
    d = f.join(f.cap(top, knee, rs[0], rs[1]), f.cap(knee, ankle, rs[1], rs[2]), k=1.0)
    if toe:
        d = f.join(d, f.cap((foot[0], foot[1] - rs[2]), (foot[0] + toe, foot[1] - rs[2] * 0.9), rs[2], rs[2] * 0.9), k=0.6)
    m = f.paint(d, color, round_, dim, line)
    if points:
        # a bay's black points: the leg below the knee
        f.mark(foot[1] - points[1] - f.Y, points[0], m)
    if sole:
        f.mark(foot[1] - sole_h - f.Y, sole, m)
    return m


def eye(f: Fig, x, y, tall=True):
    """One eye that shows: one EYE pixel, a second dark one under it."""
    f.dot(x, y, EYE)
    if tall:
        f.dot(x, y + 1, PUPIL)


def quad(f: Fig, s: dict, feet=STILL, hip=(0, 0), sho=(0, 0), head=None, under=None, over=None):
    """Body, legs and neck. [s] is the animal's build; [feet], [hip], [sho]
    move it off its rest; [head] is where the skull goes. [under] draws after
    the far legs (a tail), [over] before the near ones (markings)."""
    h, c = add(s["hip"], hip), add(s["sho"], sho)
    head = head or s["head"]
    hind, fore = s["hind"], s["fore"]
    far = s.get("far", (2.0, -1.0))

    def leg(which, kind, offset, dim, line):
        top = add(h if kind is hind else c, kind["at"])
        rest = (s["hip"][0] if kind is hind else s["sho"][0]) + kind["at"][0] + kind.get("set", 0.0)
        o = far if offset else (0.0, 0.0)
        ft = feet[which]
        foot = (rest + o[0] + ft[0], ft[1] + (o[1] if offset else 0.0))
        # just long enough to stand on, with a little give in the hock
        a, b = kind["len"]
        k = (-s["hip" if kind is hind else "sho"][1] - kind["at"][1] - kind["r"][2]) / (a + b) * kind.get("give", 1.05 if kind is hind else 1.015)
        limb(f, add(top, (o[0], 0)), foot, (a * k, b * k), kind["bend"], kind["r"], s["legs"], dim, line,
             s.get("sole"), s.get("sole_h", 1.6), s.get("toe", 0.0), points=s.get("points"))

    leg(2, hind, True, 1, None)
    leg(3, fore, True, 1, None)
    if under:
        under(h, c)
    mid = mix(h, c, 0.5)
    mid = (mid[0], mid[1] + s.get("sag", 0.5))
    neck_at = add(c, s.get("neck_at", (1.5, -2.0)))
    # a deep chest and a tucked-up flank
    rr, rs = s["rr"], s["rs"]
    body = f.join(f.cap(h, mid, rr, s["rb"] * 0.97), f.cap(mid, c, s["rb"] * 0.97, rs),
                  f.ell(add(c, (-0.6, rs * 0.12)), rs * 1.05, rs * 1.02), k=1.5)
    if s.get("neck"):
        body = f.join(body, f.cap(neck_at, add(head, s.get("neck_to", (-1.0, 0.8))), s["neck"][0], s["neck"][1]), k=2.5)
    m = f.paint(body, s["coat"], s.get("round", 5.0))
    muscle = s.get("muscle", 1.0) * rr * 0.32
    f.swell(add(h, (0.4, 0.2)), rr * 1.15, rr * 1.05, muscle, m)
    f.swell(add(c, (0.4, 0.6)), rs * 0.95, rs * 1.15, muscle, m)
    f.swell(add(h, (rr * 1.45, rr * 0.35)), rr * 0.7, rr * 0.8, -muscle * 0.8, m)
    if over:
        over(h, c, m)
    line = max(h[1], c[1]) + s["rb"] - 1.2
    leg(0, hind, False, 0, line)
    leg(1, fore, False, 0, line)
    return h, c, head


def leaf(f: Fig, a, b, r):
    m = mix(a, b, 0.5)
    return f.join(f.cap(a, m, r * 0.55, r), f.cap(m, b, r, 0.35), k=0.5)


# ------------------------------------------------------------ mule deer

DEER_W, DEER_H, DEER_FOOT = 56, 52, 50
WHITE = "f2ece0"

DEER_LOOKS = [
    {"coat": "b8713f", "legs": "a5643a", "buck": False},
    {"coat": "8f8376", "legs": "7f7468", "buck": False},
    {"coat": "a96539", "legs": "955833", "buck": True, "velvet": True},
    {"coat": "857a6d", "legs": "756b60", "buck": True},
]


def deer_build(look):
    return {
        "coat": look["coat"], "legs": look["legs"], "sole": "3a2a2c", "sole_h": 1.7,
        "hip": (17.5, -19.0), "sho": (31.5, -18.8), "rr": 5.0, "rb": 4.6, "rs": 4.9, "sag": 0.1, "round": 5.0,
        "neck": (3.4, 2.3), "neck_at": (1.8, -2.4), "head": (39.0, -31.0),
        "hind": {"at": (-1.2, 1.4), "len": (9.0, 9.6), "bend": -1, "r": (3.4, 1.1, 0.85), "set": 0.0},
        "fore": {"at": (1.2, 1.6), "len": (8.6, 8.8), "bend": 1, "r": (2.5, 1.05, 0.85), "set": 0.0},
        "far": (2.4, -1.0),
    }


def antlers(f, at, side_on=True, velvet=False):
    """A mule deer's: each beam forks, and each fork forks again."""
    c = "b08c62" if velvet else "ead9b2"
    r = 0.95 if velvet else 0.72
    x, y = at

    def beam(sd, dim):
        def p(dx, dy):
            return (x + sd * (dx if side_on else 1.4 + dx * 1.15), y + dy)
        tines = [[p(0.5, 0.6), p(3.0, -3.4)], [p(3.0, -3.4), p(1.6, -8.6)], [p(2.4, -5.6), p(4.8, -9.4)],
                 [p(3.0, -3.4), p(7.0, -5.4)], [p(6.6, -5.0), p(8.6, -8.6)]]
        d = f.join(*[f.cap(a, b, r, r * 0.9) for a, b in tines], k=0.1)
        f.paint(d, c, 1.0, dim, True)
    if side_on:
        beam(1, 0)
    else:
        beam(-1, 0)
        beam(1, 0)


def deer(look: dict, pose: str, n: int = 0):
    f = Fig(DEER_W, DEER_H, DEER_FOOT)
    s = deer_build(look)
    feet, hip, sho, head = STILL, (0, 0), (0, 0), s["head"]
    face, tail, ear = "side", "down", "up"
    if pose == "walk":
        feet = gait(n, WALK_FRAMES, 4.6, 3.2, 0.62)
        up = -1.0 if n % 4 in (1, 2) else 0.0
        hip, sho = (0, up), (0, up)
        head = add(head, (0.0, [0, -1, -1, 0, 0, -1, -1, 0][n]))
        tail = "sway" if n in (2, 3, 4) else "down"
    elif pose == "graze":
        head = add((41.5, -4.6), [(0, 0), (0.8, 0.4), (0.4, -0.4)][n])
        sho = (0.6, 1.4)
        feet = [(0, 0), (-1.5, 0), (-1.5, 0), (3.0, 0)]
        ear = "back" if n == 2 else "graze"
    elif pose == "drink":
        # forelegs splayed, muzzle right down to the water, ears back
        head = add((43.0, -3.4), (0, 0.8 * n))
        sho = (1.0, 2.6)
        feet = [(0, 0), (-1.0, 0), (3.4, 0), (5.6, 0)]
        ear = "back"
    elif pose == "bed":
        return _deer_bed(f, look)
    elif pose == "look":
        head = (38.5, -32.0)
        face = "front"
        tail = "flag" if n == 2 else "down"
        ear = "cock" if n == 1 else "wide"
    elif pose == "stand":
        head = add(head, (0, -0.5))
    elif pose == "stot":
        # all four hooves leave and land together, legs stiff
        hip, sho = [((0.5, 2.5), (0.5, 2.8)), ((0, -1.5), (0, -2.6)), ((0, -4), (0, -4.5)), ((0, -2.4), (0, -1.0))][n]
        feet = [
            [(1.0, 0), (-1.0, 0), (1.5, 0), (-1.5, 0)],
            [(-3.5, 0), (-1.5, -3.6), (-3.0, 0), (-0.5, -4.0)],
            [(1.0, -5.0), (-0.5, -5.4), (2.0, -5.0), (-1.5, -5.4)],
            [(3.0, -3.5), (2.5, -0.6), (3.5, -3.8), (3.5, -0.6)],
        ][n]
        head = add(head, (0.5, [2.5, -2.0, -4.0, -1.2][n]))
        tail = "flag" if n else "down"
        ear = "back" if n in (1, 2) else "up"

    def rump(h, c, m):
        f.mark(f.ell((h[0] - 4.4, h[1] - 0.4), 2.9, 4.0), WHITE, m, lift=0)
        f.mark(f.ell((lerp(h[0], c[0], 0.5), h[1] + 5.0), 6.5, 1.5), "e4d6c2", m, lift=1)
        if pose != "graze":
            # a darker line down the back
            f.mark(f.ell((lerp(h[0], c[0], 0.45), h[1] - 5.0), 8.5, 1.1), look["legs"], m)

    h, c, head = quad(f, s, feet, hip, sho, head, over=rump)
    f.mark(f.ell((h[0] - 4.0, h[1] - 0.6), 2.6, 3.6), WHITE)
    # the tail: a thin white rope with a black tip, not a whitetail's flag
    t = add(h, (-4.6, -2.6))
    if tail == "flag":
        f.paint(f.path([t, add(t, (-1.6, -3.0)), add(t, (-1.6, -5.4))], [1.0, 1.1, 1.0]), WHITE)
        f.dot(t[0] - 2, t[1] - 6, "2c2024")
        f.dot(t[0] - 1, t[1] - 6, "2c2024")
        f.dot(t[0] - 2, t[1] - 7, "2c2024")
    else:
        x = t[0] - (1.4 if tail == "sway" else 0.4)
        f.paint(f.path([t, (x, t[1] + 4.2)], [1.0, 1.0]), WHITE, line=True)
        for i in range(2):
            f.dot(x, t[1] + 4 + i, "2c2024")
            f.dot(x - 1, t[1] + 4 + i, "2c2024")
    coat = look["coat"]
    if face == "front":
        lean = {"wide": 0, "cock": 1}[ear]
        for sd in (-1, 1):
            tip = (head[0] + sd * 8.2, head[1] - (5.4 if not (lean and sd < 0) else 1.6))
            e = f.paint(leaf(f, (head[0] + sd * 1.8, head[1] - 1.6), tip, 2.1), coat, 2.5)
            f.mark(leaf(f, (head[0] + sd * 2.8, head[1] - 1.8), mix(head, tip, 0.8), 0.9), "ecd2bc", e)
        d = f.join(f.ell((head[0], head[1] - 0.4), 3.3, 3.2), f.cap(head, (head[0], head[1] + 4.0), 2.4, 1.6), k=1.0)
        m = f.paint(d, coat, 3.4, line=True)
        f.mark(f.ell((head[0], head[1] - 3.2), 2.2, 1.6), look["legs"], m, -1)
        f.mark(f.ell((head[0], head[1] + 4.4), 2.0, 1.8), WHITE, m, 0)
        eye(f, head[0] - 2.5, head[1] - 0.6, False)
        eye(f, head[0] + 1.5, head[1] - 0.6, False)
        f.dot(head[0] - 2.5, head[1] + 0.4, PUPIL)
        f.dot(head[0] + 1.5, head[1] + 0.4, PUPIL)
        f.dot(head[0] - 1, head[1] + 3.6, NOSE)
        f.dot(head[0], head[1] + 3.6, NOSE)
        if look["buck"]:
            antlers(f, (head[0], head[1] - 4), False, look.get("velvet", False))
        return f.image()
    grazing = pose in ("graze", "drink")
    run = (4.2, 1.4) if not grazing else (3.0, 2.4)
    far_tip, near_tip = {
        "up": ((-0.6, -9.0), (-5.6, -7.6)), "back": ((-6.0, -4.6), (-8.0, -2.4)),
        "graze": ((-3.0, -7.4), (-6.6, -5.0))}[ear]
    f.paint(leaf(f, add(head, (-0.4, -1.8)), add(head, far_tip), 1.8), coat, 2.5, 1)
    d = f.join(f.ell(head, 3.4, 2.9), f.cap(head, add(head, run), 2.3, 1.45), k=1.2)
    m = f.paint(d, coat, 3.2)
    tip = add(head, run)
    f.mark(f.ell(add(tip, (-0.2, 0.9)), 1.9, 1.3), WHITE, m, 1)
    f.mark(f.ell(add(head, (0.8, -2.6)), 1.8, 0.9), look["legs"], m, -1)
    if not grazing:
        f.mark(f.ell(add(head, (-1.4, 4.2)), 1.6, 1.9), WHITE)
    e = f.paint(leaf(f, add(head, (-1.6, -1.4)), add(head, near_tip), 2.1), coat, 2.5, 0, True)
    f.mark(leaf(f, add(head, (-2.2, -2.0)), add(head, (near_tip[0] * 0.8, near_tip[1] * 0.8)), 0.8), "ecd2bc", e)
    if look["buck"]:
        antlers(f, add(head, (0.6, -3.0)), True, look.get("velvet", False))
    eye(f, head[0] + 0.8, head[1] - 1.0)
    f.dot(tip[0] + 1.0, tip[1] - 0.8, NOSE)
    f.dot(tip[0] + 1.0, tip[1] + 0.2, NOSE)
    return f.image()


def _folded_legs(f, legs, sole, fore, hind, r):
    """The legs of an animal lying down: the forelegs stretched out in front
    (or folded back on themselves), the hind foot showing under the haunch."""
    for (a, b), dim in ((fore, 0), (hind, 0)):
        m = f.paint(f.cap(a, b, r, r * 0.8), legs, 1.8, dim, True)
        if sole:
            f.mark(f.ell(b, r * 1.1, r * 1.1), sole, m)


def _deer_bed(f, look):
    """Bedded down, legs folded under, head up and chewing its cud."""
    coat, legs = look["coat"], look["legs"]
    head = (37.0, -20.4)
    m = f.paint(f.join(f.ell((19.0, -6.4), 8.4, 6.2), f.cap((20.0, -7.0), (30.0, -7.6), 5.6, 5.2),
                       f.cap((31.0, -9.0), add(head, (-1.4, 1.2)), 3.4, 2.3), k=2.5), coat, 5.4)
    f.mark(f.ell((11.4, -7.6), 2.8, 3.8), WHITE, m)
    f.mark(f.ell((24.0, -1.8), 8.0, 1.4), "e4d6c2", m, 1)
    f.paint(f.ell((16.6, -4.6), 5.2, 4.2), coat, 3.6, 0, True)
    _folded_legs(f, legs, "3a2a2c", ((32.0, -3.0), (40.0, -1.2)), ((15.0, -1.6), (23.0, -1.0)), 1.3)
    f.paint(leaf(f, add(head, (-0.4, -1.8)), add(head, (-0.6, -9.0)), 1.8), coat, 2.5, 1)
    m = f.paint(f.join(f.ell(head, 3.4, 2.9), f.cap(head, add(head, (4.2, 1.4)), 2.3, 1.45), k=1.2), coat, 3.2)
    tip = add(head, (4.2, 1.4))
    f.mark(f.ell(add(tip, (-0.2, 0.9)), 1.9, 1.3), WHITE, m, 1)
    e = f.paint(leaf(f, add(head, (-1.6, -1.4)), add(head, (-5.6, -7.6)), 2.1), coat, 2.5, 0, True)
    f.mark(leaf(f, add(head, (-2.2, -2.0)), add(head, (-4.5, -6.1)), 0.8), "ecd2bc", e)
    if look["buck"]:
        antlers(f, add(head, (0.6, -3.0)), True, look.get("velvet", False))
    eye(f, head[0] + 0.8, head[1] - 1.0)
    f.dot(tip[0] + 1.0, tip[1] - 0.8, NOSE)
    f.dot(tip[0] + 1.0, tip[1] + 0.2, NOSE)
    return f.image()


def _fawn_curl(f):
    """A fawn curled flat in the grass, the way it waits for its mother."""
    coat, legs = "c47a44", "ab683c"
    m = f.paint(f.join(f.ell((24.0, -4.4), 6.8, 4.2), f.ell((29.0, -4.0), 4.4, 3.6), k=2), coat, 3.8)
    for x, y in ((20, -6), (22.5, -6.6), (25, -6.2), (27.5, -6.4), (21.5, -4.4), (24, -4.6), (26.5, -4.2)):
        f.speckle([(x, y)], "f6e6cc")
    f.mark(f.ell((18.0, -4.6), 1.6, 2.4), WHITE, m)
    head = (32.4, -5.4)
    f.paint(leaf(f, add(head, (-0.2, -1.2)), add(head, (0.2, -5.4)), 1.3), coat, 2, 1)
    h = f.paint(f.join(f.ell(head, 2.6, 2.3), f.cap(head, add(head, (2.8, 1.8)), 1.7, 1.1), k=1.0), coat, 2.8, 0, True)
    f.mark(f.ell(add(head, (2.8, 2.6)), 1.4, 0.9), WHITE, h, 1)
    f.paint(leaf(f, add(head, (-1.0, -1.0)), add(head, (-4.2, -4.0)), 1.5), coat, 2, 0, True)
    _folded_legs(f, legs, "3a2a2c", ((28.0, -1.4), (34.6, -1.0)), ((19.0, -1.2), (25.0, -0.9)), 0.95)
    eye(f, head[0] + 0.6, head[1] - 0.6)
    f.dot(head[0] + 3.4, head[1] + 1.2, NOSE)
    return f.image()


def fawn(pose: str, n: int = 0):
    """All legs and ears, reddish and white-spotted."""
    f = Fig(DEER_W, DEER_H, DEER_FOOT)
    coat, legs = "c47a44", "ab683c"
    if pose == "bed":
        return _fawn_curl(f)
    s = {
        "coat": coat, "legs": legs, "sole": "3a2a2c", "sole_h": 1.2,
        "hip": (22.5, -11.6), "sho": (31.0, -11.6), "rr": 3.2, "rb": 2.9, "rs": 3.1, "sag": 0.3, "round": 3.4,
        "neck": (2.0, 1.7), "neck_at": (1.0, -1.4), "head": (35.6, -18.0),
        "hind": {"at": (-0.8, 0.8), "len": (5.6, 5.9), "bend": -1, "r": (2.1, 1.05, 0.9)},
        "fore": {"at": (0.8, 0.8), "len": (5.4, 5.6), "bend": 1, "r": (1.7, 1.0, 0.9)},
        "far": (1.6, -1.0),
    }
    feet, hip, sho, head, run = STILL, (0, 0), (0, 0), s["head"], (2.6, 0.9)
    if pose == "walk":
        feet = gait(n, WALK_FRAMES, 3.0, 2.2, 0.6)
        up = -1.0 if n % 4 in (1, 2) else 0.0
        hip, sho = (0, up), (0, up)
        head = add(head, (0, up))
    elif pose == "nose":
        head, run, sho = (37.2, -5.2), (2.0, 1.8), (0.3, 0.8)
    elif pose == "stot":
        hip, sho = [((0, 1.6), (0, 1.8)), ((0, -1), (0, -2)), ((0, -3), (0, -3.2)), ((0, -1.6), (0, -0.8))][n]
        feet = [[(0.8, 0), (-0.8, 0), (1, 0), (-1, 0)], [(-2.5, 0), (-1, -2.6), (-2, 0), (0, -3)],
                [(1, -3.6), (-0.4, -4), (1.6, -3.6), (-1, -4)], [(2, -2.4), (1.6, -0.4), (2.4, -2.6), (2.4, -0.4)]][n]
        head = add(head, (0, [1.6, -1.6, -3.0, -1.0][n]))

    def spots(h, c, m):
        f.mark(f.ell((h[0] - 2.8, h[1] + 0.2), 1.5, 2.2), WHITE, m)
        for i, (x, y) in enumerate([(-0.5, -1.5), (2, -1.8), (4.5, -1.5), (7, -1.8), (1, 0.4), (3.5, 0.2), (6, 0.4)]):
            f.speckle([(h[0] + x, h[1] + y)], "f6e6cc")

    quad(f, s, feet, hip, sho, head, over=spots)
    f.paint(leaf(f, add(head, (-0.2, -1.2)), add(head, (0.2, -6.0)), 1.3), coat, 2, 1)
    m = f.paint(f.join(f.ell(head, 2.6, 2.3), f.cap(head, add(head, run), 1.7, 1.1), k=1.0), coat, 2.8)
    f.mark(f.ell(add(head, (run[0], run[1] + 0.9)), 1.4, 0.9), WHITE, m, 1)
    f.paint(leaf(f, add(head, (-1.0, -1.0)), add(head, (-4.2, -4.8)), 1.5), coat, 2, 0, True)
    eye(f, head[0] + 0.6, head[1] - 0.8)
    f.dot(head[0] + run[0] + 0.6, head[1] + run[1] - 0.6, NOSE)
    return f.image()


# ------------------------------------------------------------ black bear

BEAR_W, BEAR_H, BEAR_FOOT = 52, 36, 34
BEAR_LOOKS = [
    {"coat": "7a4e30", "legs": "643e28", "muzzle": "c89c6c"},
    {"coat": "a9622f", "legs": "8b4d28", "muzzle": "dcac78"},
    {"coat": "c4965a", "legs": "a87c48", "muzzle": "ecd2a0"},
    {"coat": "3b3438", "legs": "312b30", "muzzle": "b08a60"},
]


def bear(look: dict, pose: str, n: int = 0):
    f = Fig(BEAR_W, BEAR_H, BEAR_FOOT)
    s = {
        "coat": look["coat"], "legs": look["legs"], "toe": 1.6,
        "hip": (15.0, -14.6), "sho": (30.0, -14.4), "rr": 7.6, "rb": 7.6, "rs": 7.0, "sag": 0.4, "round": 7.0,
        "neck": (5.4, 4.2), "neck_at": (2.0, -1.0), "neck_to": (-1.4, 0.2), "head": (39.4, -17.4),
        "hind": {"at": (-2.0, 4.0), "len": (6.0, 5.4), "bend": 1, "r": (4.6, 3.0, 2.0), "set": -0.6},
        "fore": {"at": (1.6, 3.6), "len": (6.0, 5.4), "bend": -1, "r": (3.8, 2.9, 2.1), "set": 0.0},
        "far": (3.2, -1.0),
    }
    feet, hip, sho, head = STILL, (0, 0), (0, 0), s["head"]
    face, run = "side", (4.0, 1.5)
    if pose == "walk":
        # a rolling, pigeon-toed walk, the head swinging low
        feet = gait(n, WALK_FRAMES, 4.4, 2.6, 0.64)
        hip = (0, -1.0 if n % 4 in (1, 2) else 0.0)
        sho = (0, -1.0 if n % 4 in (2, 3) else 0.0)
        head = add(head, (0, [1, 0, 0, 0, 1, 1, 1, 1][n]))
    elif pose == "root":
        head = add((39.6, -7.4), [(0, 0), (1.4, 0.6), (0.8, -0.8), (-0.4, 0.2)][n])
        sho = (0.4, 1.6)
        feet = [(0, 0), (-1.0, 0), (-1.0, 0), (2.4, 0)] if n != 2 else [(0, 0), (1.6, -1.2), (-1.0, 0), (2.4, 0)]
        run = (3.4, 2.4)
    elif pose == "drink":
        head = add((40.6, -4.6), (0, 0.9 * n))
        sho = (0.6, 3.0)
        feet = [(0, 0), (-0.6, 0), (2.0, 0), (3.6, 0)]
        run = (3.2, 2.2)
    elif pose == "rest":
        return _bear_rest(f, look)
    elif pose == "look":
        face, head = "front", (38.6, -20.0)
    elif pose == "sniff":
        head, run = (39.0, -20.4), (4.4, -1.2 - 0.6 * n)
    elif pose == "lope":
        hip, sho = [((-1, 0.6), (1, -1.4)), ((-1, -1.8), (1, -0.6)), ((1.5, -1.4), (-0.5, 1.2)), ((2.0, 0.4), (-1, -1.2))][n]
        feet = [[(-4.5, 0), (5.5, -3.4), (-3, 0), (6, -2.4)], [(-6.5, -2.6), (4.5, 0), (-6, -3.2), (6.5, -0.6)],
                [(1.5, -3.4), (-2.5, 0), (0, -3.6), (-0.5, 0)], [(5.5, 0), (-3.0, -3.0), (4, 0), (-2, -3.4)]][n]
        head = add(head, [(1.5, -1), (1.5, 0.8), (0, 2.2), (0, 0)][n])

    def under(h, c):
        f.paint(f.ell(add(h, (-7.4, -2.6)), 1.8, 1.8), look["coat"], 3, 1)

    quad(f, s, feet, hip, sho, head, under=under)
    coat = look["coat"]
    if face == "front":
        for sd in (-1, 1):
            e = f.paint(f.ell(add(head, (sd * 4.0, -4.0)), 2.1, 2.1), coat, 2.5)
            f.mark(f.ell(add(head, (sd * 4.0, -3.6)), 1.0, 1.0), look["legs"], e, -1)
        f.paint(f.ell(head, 5.3, 4.8), coat, 4.6, line=True)
        m = f.paint(f.ell(add(head, (0, 2.0)), 2.7, 2.1), look["muzzle"], 3)
        for sd in (-3, 2):
            f.dot(head[0] + sd, head[1] - 1, EYE)
            f.dot(head[0] + sd, head[1], PUPIL)
        f.dot(head[0] - 1, head[1] + 1, NOSE)
        f.dot(head[0], head[1] + 1, NOSE)
        f.dot(head[0] - 1, head[1] + 0, NOSE)
        f.dot(head[0], head[1] + 0, NOSE)
        return f.image()
    f.paint(f.ell(add(head, (0.6, -4.4)), 1.8, 1.9), coat, 2.5, 1)
    m = f.paint(f.join(f.ell(head, 4.8, 4.4), f.cap(head, add(head, run), 2.8, 2.0), k=1.2), coat, 4.4)
    tip = add(head, run)
    f.mark(f.join(f.ell(add(tip, (0.3, 0.3)), 2.6, 2.1), k=1), look["muzzle"], m)
    e = f.paint(f.ell(add(head, (-2.4, -3.8)), 2.1, 2.1), coat, 2.5, line=True)
    f.mark(f.ell(add(head, (-2.2, -3.4)), 1.0, 1.0), look["legs"], e, -1)
    eye(f, head[0] + 1.6, head[1] - 1.4)
    for d in ((1, -1), (1, 0), (0, -1)):
        f.dot(tip[0] + d[0], tip[1] + d[1] - 0.4, NOSE)
    return f.image()


def _bear_rest(f, look):
    """Sprawled on its belly, chin on its paws."""
    coat = look["coat"]
    f.paint(f.ell((8.6, -8.0), 1.8, 1.8), coat, 2, 1)
    f.paint(f.join(f.ell((19.0, -8.0), 11.0, 7.8), f.ell((30.0, -7.4), 8.0, 7.0), k=3), coat, 7.0)
    f.paint(f.ell((14.0, -5.6), 6.2, 5.4), coat, 4.6, 0, True)
    _folded_legs(f, look["legs"], None, ((31.0, -3.0), (45.0, -2.0)), ((11.0, -2.0), (21.0, -1.6)), 2.2)
    head = (40.0, -7.6)
    f.paint(f.ell(add(head, (0.6, -4.4)), 1.8, 1.9), coat, 2.5, 1)
    m = f.paint(f.join(f.ell(head, 4.8, 4.4), f.cap(head, add(head, (4.4, 2.0)), 2.8, 2.0), k=1.2), coat, 4.4, 0, True)
    tip = add(head, (4.4, 2.0))
    f.mark(f.ell(add(tip, (0.3, 0.3)), 2.6, 2.1), look["muzzle"], m)
    e = f.paint(f.ell(add(head, (-2.4, -3.8)), 2.1, 2.1), coat, 2.5, line=True)
    f.mark(f.ell(add(head, (-2.2, -3.4)), 1.0, 1.0), look["legs"], e, -1)
    eye(f, head[0] + 1.6, head[1] - 1.0, False)
    for d in ((1, -1), (1, 0), (0, -1)):
        f.dot(tip[0] + d[0], tip[1] + d[1] - 0.4, NOSE)
    return f.image()


def cub(look: dict, pose: str, n: int = 0):
    f = Fig(BEAR_W, BEAR_H, BEAR_FOOT)
    coat = look["coat"]
    if pose == "rest":
        # flopped in a heap
        m = f.paint(f.join(f.ell((23.0, -4.8), 7.0, 4.6), f.ell((29.0, -4.6), 4.6, 4.0), k=2), coat, 4.2)
        head = (33.0, -5.4)
        f.paint(f.ell(add(head, (0.6, -3.2)), 1.5, 1.6), coat, 2, 1)
        h = f.paint(f.join(f.ell(head, 3.7, 3.4), f.cap(head, add(head, (2.6, 1.6)), 2.0, 1.5), k=1.0), coat, 3.6, 0, True)
        f.mark(f.ell(add(head, (2.8, 1.8)), 1.9, 1.5), look["muzzle"], h)
        f.paint(f.ell(add(head, (-1.8, -2.8)), 1.7, 1.7), coat, 2, line=True)
        _folded_legs(f, look["legs"], None, ((27.0, -1.8), (35.0, -1.4)), ((18.0, -1.6), (24.0, -1.4)), 1.5)
        eye(f, head[0] + 1.2, head[1] - 0.6, False)
        f.dot(head[0] + 3.4, head[1] + 0.8, NOSE)
        f.dot(head[0] + 3.4, head[1] + 1.8, NOSE)
        return f.image()
    s = {
        "coat": coat, "legs": look["legs"], "toe": 0.8,
        "hip": (20.0, -8.4), "sho": (28.0, -8.2), "rr": 4.4, "rb": 4.3, "rs": 4.0, "sag": 0.2, "round": 4.4,
        "neck": (3.0, 2.8), "neck_at": (1.0, -0.8), "neck_to": (-1, 0.2), "head": (33.6, -11.6),
        "hind": {"at": (-1.2, 2.2), "len": (3.4, 3.2), "bend": 1, "r": (2.6, 1.9, 1.4)},
        "fore": {"at": (1.0, 2.2), "len": (3.4, 3.2), "bend": -1, "r": (2.3, 1.8, 1.4)},
        "far": (2.0, -1.0),
    }
    feet, hip, sho, head, run = STILL, (0, 0), (0, 0), s["head"], (2.6, 1.2)
    if pose == "walk":
        feet = gait(n, WALK_FRAMES, 2.8, 2.2, 0.58)
        up = -1.0 if n % 4 in (1, 2) else 0.0
        hip, sho, head = (0, up), (0, up), add(head, (0, up))
    elif pose == "nose":
        head, run, sho = (34.4, -5.4), (2.4, 1.6), (0.2, 0.8)
    elif pose == "lope":
        hip, sho = [((-0.6, 0.4), (0.6, -1.2)), ((-0.6, -1.4), (0.6, -0.4)), ((1, -1), (-0.4, 0.8)), ((1.2, 0.2), (-0.6, -1))][n]
        feet = [[(-2.8, 0), (3.4, -2.2), (-2, 0), (3.8, -1.6)], [(-4, -1.8), (2.8, 0), (-3.6, -2.2), (4, -0.4)],
                [(1, -2.2), (-1.6, 0), (0, -2.4), (-0.4, 0)], [(3.4, 0), (-2, -2), (2.6, 0), (-1.4, -2.2)]][n]
        head = add(head, [(0.8, -0.8), (0.8, 0.4), (0, 1.2), (0, 0)][n])
    quad(f, s, feet, hip, sho, head)
    f.paint(f.ell(add(head, (0.6, -3.4)), 1.5, 1.6), coat, 2, 1)
    m = f.paint(f.join(f.ell(head, 3.7, 3.4), f.cap(head, add(head, run), 2.0, 1.5), k=1.0), coat, 3.6)
    tip = add(head, run)
    f.mark(f.ell(add(tip, (0.2, 0.2)), 1.9, 1.5), look["muzzle"], m)
    f.paint(f.ell(add(head, (-1.8, -3.0)), 1.7, 1.7), coat, 2, line=True)
    eye(f, head[0] + 1.2, head[1] - 0.8)
    f.dot(tip[0] + 0.8, tip[1] - 0.8, NOSE)
    f.dot(tip[0] + 0.8, tip[1] + 0.2, NOSE)
    return f.image()


# ------------------------------------------------------------ the hunters

## Drawn on 40 pixels, in the middle of a 48 pixel cell, so a tail or a
## stretched gallop has room.
SMALL_W, SMALL_H, SMALL_FOOT, SMALL_OX = 48, 32, 30, 4

COYOTE = {
    "coat": "b09a78", "legs": "bd8450", "saddle": "85745f", "pale": "efe5d0", "tail": "96836a", "tip": "2c2428",
    "hip": (12.5, -13.0), "sho": (23.0, -13.0), "rr": 3.6, "rb": 3.2, "rs": 3.9, "sag": 0.0, "round": 4.0,
    "neck": (3.2, 2.5), "neck_at": (1.0, -1.4), "head": (29.6, -19.6), "toe": 0.9,
    "hind": {"at": (-0.8, 1.0), "len": (6.0, 6.8), "bend": -1, "r": (2.6, 1.15, 0.95)},
    "fore": {"at": (1.0, 1.4), "len": (5.8, 6.2), "bend": -1, "r": (2.2, 1.15, 0.95)},
    "far": (2.0, -1.0), "muzzle": (5.4, 1.6), "skull": (3.2, 2.8), "ear": 5.4, "brush": 1.9,
}
FOX = {
    "coat": "9a9ca4", "legs": "bd7242", "saddle": "74767f", "pale": "f2ece2", "tail": "8a8c94", "tip": "26222a",
    "hip": (14.0, -10.0), "sho": (23.0, -10.0), "rr": 3.0, "rb": 2.7, "rs": 3.1, "sag": 0.0, "round": 3.6,
    "neck": (2.6, 2.1), "neck_at": (0.8, -1.0), "head": (28.6, -14.8), "toe": 0.7,
    "hind": {"at": (-0.6, 0.8), "len": (4.6, 5.0), "bend": -1, "r": (2.1, 1.1, 0.9)},
    "fore": {"at": (0.8, 1.0), "len": (4.4, 4.8), "bend": -1, "r": (1.8, 1.05, 0.9)},
    "far": (1.8, -1.0), "muzzle": (4.0, 1.4), "skull": (2.9, 2.6), "ear": 4.4, "brush": 2.3,
}
BOBCAT = {
    "coat": "c69a68", "legs": "ad8354", "saddle": "a97f52", "pale": "f4e8d4", "spot": "6e4a34", "tip": "2a2026",
    "hip": (12.0, -11.4), "sho": (23.4, -11.0), "rr": 4.0, "rb": 3.5, "rs": 3.8, "sag": 0.4, "round": 4.2,
    "neck": (3.2, 3.0), "neck_at": (1.0, -1.0), "head": (29.8, -15.6), "toe": 1.2,
    "hind": {"at": (-0.8, 1.2), "len": (5.6, 5.6), "bend": -1, "r": (3.0, 1.6, 1.25)},
    "fore": {"at": (0.8, 1.2), "len": (5.2, 5.2), "bend": -1, "r": (2.4, 1.5, 1.3)},
    "far": (2.2, -1.0),
}
## The gallop: gathering to spring, stretched out in the air, forefeet down,
## hind feet swung through under the body. Hip, shoulder, then the feet.
GALLOP = [
    ((-0.5, 0.6), (0.5, -1.0), [(-4.5, 0), (4.0, -3.4), (-3.4, 0), (5.0, -2.6)], (0.6, -0.6)),
    ((-1.0, -1.4), (1.0, -1.2), [(-6.0, -4.0), (6.0, -4.0), (-6.4, -4.8), (6.6, -4.8)], (1.0, 0.4)),
    ((0.4, -1.4), (0.2, 0.8), [(-1.0, -4.4), (1.0, 0), (0.6, -5.0), (3.0, 0)], (0.4, 1.2)),
    ((1.4, 0.0), (-0.8, -0.8), [(5.6, 0), (-4.4, -2.6), (4.2, 0), (-3.4, -3.4)], (-0.4, 0.0)),
]


def _brush(f, s, root, pts, tip=True):
    """A bushy tail, dark at the tip (and along the top, on a gray fox)."""
    r = s["brush"]
    way = [root] + [add(root, p) for p in pts]
    d = f.path(way, [r * 0.55] + [r] * (len(way) - 2) + [r * 0.5])
    m = f.paint(d, s["tail"], 3.0)
    if s is FOX:
        for a, b in zip(way, way[1:]):
            f.mark(f.cap(add(a, (0, -r * 0.8)), add(b, (0, -r * 0.8)), 0.8), s["tip"], m)
        f.mark(f.cap(add(way[1], (0, r)), add(way[-1], (0, r)), 0.9), s["legs"], m)
    f.mark(f.ell(way[-1], r * 1.2, r * 1.2), s["tip"], m)


def _dog_head(f, s, head, front, run=None, ears="up"):
    coat, sk = s["coat"], s["skull"]
    ear_c = s["legs"]
    if front:
        for sd in (-1, 1):
            a = add(head, (sd * 1.0, -1.6))
            f.paint(f.poly([a, add(head, (sd * 3.4, 0.2)), add(head, (sd * 3.6, -1.8 - s["ear"]))]), ear_c, 2)
            f.speckle([(head[0] + (2 if sd > 0 else -3), head[1] - 3)], s["pale"])
        m = f.paint(f.join(f.ell(head, sk[0] + 0.5, sk[1]), f.cap(head, add(head, (0, 3.0)), 1.9, 1.2), k=1), coat, 3.2, line=True)
        for sd in (-1, 1):
            f.mark(f.ell(add(head, (sd * 2.8, 1.6)), 1.5, 1.4), s["pale"], m)
        f.mark(f.ell(add(head, (0, 3.4)), 1.6, 1.4), s["pale"], m)
        eye(f, head[0] - 2, head[1] - 0.6, False)
        eye(f, head[0] + 1, head[1] - 0.6, False)
        f.dot(head[0] - 1, head[1] + 2.6, NOSE)
        f.dot(head[0], head[1] + 2.6, NOSE)
        return
    run = run or s["muzzle"]
    tip = add(head, run)
    back = -2.6 if ears == "back" else 0.0
    f.paint(f.poly([add(head, (-0.4, -1.4)), add(head, (2.0, -1.6)), add(head, (0.9 + back, -2.0 - s["ear"]))]), ear_c, 2, 1)
    m = f.paint(f.join(f.ell(head, *sk), f.cap(head, tip, 1.9, 1.0), k=1.2), coat, 3.0)
    f.mark(f.cap(add(head, (1.6, 1.9)), add(tip, (0, 1.0)), 1.1, 0.7), s["pale"], m, 1)
    f.mark(f.cap(add(head, (2.2, -0.2)), add(tip, (-0.6, -0.7)), 0.9, 0.6), s["legs"], m)
    f.paint(f.poly([add(head, (-2.6, -0.6)), add(head, (0.2, -1.8)), add(head, (-1.6 + back, -2.2 - s["ear"]))]), ear_c, 2, 0, True)
    eye(f, head[0] + 1.0, head[1] - 1.0, False)
    f.dot(tip[0] + 0.6, tip[1] - 0.6, NOSE)
    f.dot(tip[0] + 0.6, tip[1] + 0.4, NOSE)


def canid(s: dict, pose: str, n: int = 0):
    f = Fig(SMALL_W, SMALL_H, SMALL_FOOT, SMALL_OX)
    feet, hip, sho, head = STILL, (0, 0), (0, 0), s["head"]
    big = s is COYOTE
    k = 1.0 if big else 0.8
    tail = [(-2.6, 2.0), (-5.0, 5.6), (-6.4, 9.0)] if big else [(-3.4, 0.8), (-7.6, 1.6), (-11.0, 2.2)]
    front, run, ears = False, None, "up"
    if pose == "trot":
        feet = gait(n, WALK_FRAMES, 4.6 * k, 3.0 * k, 0.5, TROT)
        up = -1.0 if n % 4 in (2, 3) else 0.0
        hip, sho, head = (0, up), (0, up), add(head, (0, up))
        sway = [0, 0.5, 1, 0.5, 0, 0.5, 1, 0.5][n]
        tail = [add(p, (-sway * i * 0.5, -sway * i * 0.6)) for i, p in enumerate(tail)]
    elif pose == "gallop":
        hip, sho, feet, dh = GALLOP[n]
        feet = [(x * k, y * k) for x, y in feet]
        head = add(head, add(dh, (1.0, 2.0)))
        wave = [0.0, -2.0, -1.0, 1.0][n]
        tail = [(-3.0, 0.2 + wave * 0.3), (-6.0, 0.6 + wave * 0.7), (-9.0 if big else -10.4, 0.6 + wave)]
        ears = "back"
    elif pose == "listen":
        # stopped dead, nose down, ears on the grass: a vole
        head, run = add(head, (1.0, 5.4)), (4.0, 3.4)
        feet = [(0, 0), (0, 0), (0, 0), (2.4, -4.0)]
        sho = (0, 0.6)
    elif pose == "nose":
        head, run = add(s["sho"], (6.6, 4.4)), (3.2, 2.4)
        sho = (0.2, 0.8)
        feet = [(0, 0), (-1, 0), (-0.6, 0), (2, 0)]
        ears = "up"
    elif pose == "drink":
        head, run = add(s["sho"], (6.0, 7.0 * k + 1.0 + 0.8 * n)), (3.0, 2.6)
        sho = (0.4, 2.4 * k)
        feet = [(0, 0), (-0.6, 0), (2.0, 0), (3.6, 0)]
        ears = "back"
    elif pose == "rest":
        return _lying(f, s, k, _dog_head, curl=not big)
    elif pose == "look":
        head, front = add(head, (-0.6, -0.6)), True
    elif pose == "pounce":
        # up and over: nose and forepaws coming down together
        hip, sho = (0, -9.0), (0, -4.6)
        feet = [(-2.4, -11.0), (3.6, -3.2), (-1.0, -12.4), (4.8, -4.4)]
        head, run = (30.0, -14.4), (2.6, 4.8)
        tail = [(-3.0, -1.6), (-5.6, -2.4), (-8.0, -1.0)]
        ears = "back"
    elif pose == "sit":
        return _dog_sit(f, s, n)

    def under(h, c):
        _brush(f, s, add(h, (-2.6, -1.0)), tail)

    def over(h, c, m):
        a, b = add(h, (0, -s["rr"] * 0.8)), add(c, (0, -s["rs"] * 0.8))
        f.mark(f.cap(a, b, 1.5), s["saddle"], m)
        f.mark(f.cap(add(h, (3, s["rb"] * 0.95)), add(c, (1.0, s["rs"] * 0.95)), 1.2), s["pale"], m, 1)
        f.mark(f.ell(mix(add(c, (3.6, -1.0)), head, 0.42), 1.8, 2.4), s["pale"] if big else s["legs"], m)

    quad(f, s, feet, hip, sho, head, under=under, over=over)
    _dog_head(f, s, head, front, run, ears)
    return f.image()


def _lying(f, s, k, head_of, curl=False):
    """A hunter lying down: on its belly with its forepaws out, or (a fox
    napping) curled up with its chin on its tail."""
    coat = s["coat"]
    x = 17.0
    if not curl:
        if "brush" in s:
            _brush(f, s, (x - 6 * k, -2.6), [(-3.4 * k, 1.0), (-7.0 * k, 1.2), (-10.0 * k, 0.6)])
        else:
            # a bobcat's bob, or a raccoon's ringed tail laid out behind
            t = f.paint(f.path([(x - 6, -2.0), (x - 9.4, -1.4)], [1.6, 1.4]), coat, 2)
            if "mask" in s:
                t = f.paint(f.path([(x - 6, -2.4), (x - 13, -1.6)], [2.0, 1.4]), coat, 2)
                for d in (8.0, 11.0):
                    f.mark(f.ell((x - d, -1.9), 0.8, 2.6), s["mask"], t)
    m = f.paint(f.join(f.ell((x - 1, -4.4 * k), 6.8 * k, 4.4 * k), f.cap((x, -5 * k), (x + 7 * k, -5.6 * k), 3.8 * k, 3.6 * k), k=2), coat, 4.0)
    f.mark(f.cap((x - 5 * k, -8 * k), (x + 6 * k, -9 * k), 1.3), s.get("saddle", coat), m)
    f.paint(f.ell((x - 3 * k, -3.0 * k), 3.8 * k, 3.0 * k), coat, 2.8, 0, True)
    if "spot" in s:
        f.speckle([(x - 5, -6), (x - 2, -7), (x + 1, -5), (x + 4, -7), (x - 3, -3)], s["spot"], [coat, s.get("saddle", coat)])
    if curl:
        head = (x + 8.0 * k, -5.0 * k)
        _brush(f, s, (x - 6 * k, -2.6), [(1.0 * k, 1.4), (7.0 * k, 1.2), (13.0 * k, 0.4)])
        head_of(f, s, head, False)
        return f.image()
    for a, b in (((x + 5 * k, -2.4), (x + 14 * k, -1.0)), ((x - 4 * k, -1.2), (x + 2 * k, -1.0))):
        g = f.paint(f.cap(a, b, 1.3 * k + 0.2, 1.1), s["legs"], 1.8, 0, True)
        f.mark(f.ell(b, 1.4, 1.3), s.get("pale", s["legs"]), g)
    neck, head = (x + 7 * k, -6 * k), (x + 10.0 * k, -12.4 * k)
    f.paint(f.cap(neck, add(head, (-1, 1)), 2.8 * k, 2.0 * k), coat, 2.6)
    head_of(f, s, head, False)
    return f.image()


def _dog_sit(f, s, n):
    big = s is COYOTE
    k = 1.0 if big else 0.8
    x = 15.0
    _brush(f, s, (x - 3 * k, -2.4), [(-3 * k, 0.6), (-6 * k, 0.6), (-9.0 * k, 0.2)])
    limb(f, (x + 7 * k, -10 * k), (x + 9.0 * k, -1.0), (5 * k, 5 * k), -1, (1.8 * k, 1.1, 0.95), s["legs"], 1, toe=0.8)
    top = (x + 6.4 * k, -14.0 * k)
    neck = (x + 8.4 * k, -20.4 * k)
    m = f.paint(f.join(f.ell((x, -4.6 * k), 4.8 * k, 4.5 * k), f.cap((x + 1, -6 * k), top, 4.0 * k, 3.2 * k),
                       f.cap(top, neck, 2.9 * k, 2.3 * k), k=2.0), s["coat"], 4.0)
    f.mark(f.cap((x - 2.4 * k, -9 * k), add(top, (-2.8 * k, 0)), 1.3), s["saddle"], m)
    f.mark(f.ell(add(top, (2.4 * k, 1.0)), 1.7 * k, 4.6 * k), s["pale"], m, 1)
    limb(f, (x + 1.0 * k, -3.6 * k), (x + 2.0 * k, 0), (3 * k, 3 * k), 1, (2.6 * k, 1.8 * k, 1.1), s["legs"], 0, -3.0, toe=1.4)
    limb(f, (x + 6.6 * k, -9.6 * k), (x + 7.0 * k, 0), (5 * k, 5 * k), -1, (2.0 * k, 1.1, 0.95), s["legs"], 0, -9.0 * k, toe=0.9)
    if big:
        # muzzle to the sky, howling
        h = add(neck, (0.8, -1.4))
        f.paint(f.poly([add(h, (-2.8, -0.4)), add(h, (-0.6, -2.2)), add(h, (-5.8, -3.4))]), s["legs"], 2)
        t = add(h, (3.6, -4.4))
        m = f.paint(f.join(f.ell(h, 3.0, 2.8), f.cap(h, t, 1.9, 0.9), k=1), s["coat"], 3)
        f.mark(f.cap(add(h, (1.8, 1.2)), add(t, (0.8, 0.8)), 1.1, 0.6), s["pale"], m, 1)
        eye(f, h[0] + 0.4, h[1] - 1.2, False)
        f.dot(t[0] + 0.3, t[1] - 1.0, NOSE)
        f.dot(t[0] - 0.6, t[1] - 1.0, NOSE)
    else:
        _dog_head(f, s, add(neck, (0.6, -1.0)), False)
    return f.image()


def _cat_head(f, s, head, front):
    coat = s["coat"]
    if front:
        for sd in (-1, 1):
            e = f.paint(f.poly([add(head, (sd * 0.8, -2.4)), add(head, (sd * 4.0, -1.0)), add(head, (sd * 3.5, -6.0))]), coat, 2)
            f.dot(head[0] + (3 if sd > 0 else -4), head[1] - 7.0, s["tip"])
            f.dot(head[0] + (3 if sd > 0 else -4), head[1] - 6.0, s["tip"])
            f.mark(f.ell(add(head, (sd * 2.8, -3.2)), 0.8, 1.2), s["pale"], e)
        d = f.join(f.ell(head, 4.2, 3.5), f.poly([add(head, (-4.8, 3.2)), add(head, (-3.4, -0.6)), add(head, (0, 2.4))]),
                   f.poly([add(head, (4.8, 3.2)), add(head, (3.4, -0.6)), add(head, (0, 2.4))]), k=0.6)
        m = f.paint(d, coat, 3.6, line=True)
        for sd in (-1, 1):
            f.mark(f.ell(add(head, (sd * 3.6, 2.2)), 1.3, 1.6), s["pale"], m, 1)
            f.speckle([(head[0] + sd * 2.4 - 0.5, head[1] + 2.0)], s["spot"])
        f.mark(f.ell(add(head, (0, 2.0)), 1.9, 1.5), s["pale"], m, 1)
        f.speckle([(head[0] - 1, head[1] - 2.6), (head[0], head[1] - 2.6)], s["spot"])
        for x in (-2, 1):
            f.dot(head[0] + x, head[1] - 0.6, EYE)
        f.dot(head[0] - 3, head[1] - 0.6, "d8cc4c")
        f.dot(head[0] + 2, head[1] - 0.6, "d8cc4c")
        f.dot(head[0] - 1, head[1] + 1.2, "9a4f4c")
        f.dot(head[0], head[1] + 1.2, "9a4f4c")
        return
    f.paint(f.poly([add(head, (0.0, -2.0)), add(head, (2.8, -1.8)), add(head, (1.9, -5.8))]), coat, 2, 1)
    d = f.join(f.ell(head, 3.9, 3.4), f.ell(add(head, (2.8, 1.0)), 2.0, 1.6), f.ell(add(head, (-1.6, 2.4)), 2.0, 1.6), k=1.0)
    m = f.paint(d, coat, 3.4)
    f.mark(f.ell(add(head, (3.0, 1.6)), 1.9, 1.3), s["pale"], m, 1)
    f.mark(f.ell(add(head, (-1.8, 3.0)), 1.6, 1.2), s["pale"], m, 1)
    f.paint(f.poly([add(head, (-3.4, -1.0)), add(head, (-0.4, -2.4)), add(head, (-2.2, -6.0))]), coat, 2, 0, True)
    f.dot(head[0] - 2.6, head[1] - 7.0, s["tip"])
    f.dot(head[0] - 2.6, head[1] - 6.0, s["tip"])
    f.dot(head[0] + 1.6, head[1] - 6.4, s["tip"])
    f.speckle([(head[0] - 1.2, head[1] + 0.6), (head[0] - 0.2, head[1] + 1.4)], s["spot"])
    f.dot(head[0] + 1.0, head[1] - 0.8, "d8cc4c")
    f.dot(head[0] + 2.0, head[1] - 0.8, EYE)
    f.dot(head[0] + 4.4, head[1] + 0.4, "9a4f4c")


def bobcat(pose: str, n: int = 0):
    f = Fig(SMALL_W, SMALL_H, SMALL_FOOT, SMALL_OX)
    s = dict(BOBCAT)
    feet, hip, sho, head, front = STILL, (0, 0), (0, 0), s["head"], False
    tail = [(-2.4, -0.6), (-4.0, 0.8)]
    if pose == "walk":
        feet = gait(n, WALK_FRAMES, 4.2, 2.6, 0.62)
        hip = (0, -1.0 if n % 4 in (1, 2) else 0.0)
        sho = (0, -1.0 if n % 4 in (2, 3) else 0.0)
        head = add(head, (0, [0, 0, 0, -1, 0, 0, 0, -1][n]))
    elif pose == "gallop":
        hip, sho, feet, dh = GALLOP[n]
        feet = [(x * 0.9, y * 0.85) for x, y in feet]
        head = add(head, add(dh, (0.4, 1.4)))
        tail = [(-2.4, -1.6), (-3.8, -2.6)]
    elif pose == "stalk":
        # belly to the grass, shoulder blades up, one slow paw at a time
        hip, sho, head = (0, 4.6), (0.4, 3.4), (31.0, -9.4)
        feet = [(-1.0, 0), (2.4, 0), (1.6, 0), (-1.0, 0)] if n == 0 else [(1.0, 0), (0.6, 0), (-0.6, 0), (2.6, -1.6)]
        tail = [(-2.6, 0.4), (-4.4, -0.4)]
    elif pose == "drink":
        hip, sho, head = (0, 1.8), (0.6, 3.8), (31.4, -6.4 + 0.8 * n)
        feet = [(0, 0), (-0.6, 0), (2.0, 0), (3.6, 0)]
        tail = [(-2.6, 0.2), (-4.4, -0.2)]
    elif pose == "rest":
        return _lying(f, s, 0.92, _cat_head)
    elif pose == "look":
        head, front = (28.8, -17.2), True
    elif pose == "pounce":
        hip, sho = (-0.6, -1.4), (0.6, -5.6)
        feet = [(-7.0, -2.4), (6.6, -7.4), (-6.0, -4.4), (7.4, -9.0)]
        head = (30.6, -20.4)
        tail = [(-2.4, 1.0), (-3.8, 2.0)]
    elif pose == "sit":
        x = 16.0
        limb(f, (x + 6.6, -8.0), (x + 9.0, -1.0), (4.5, 4.5), -1, (2.0, 1.4, 1.2), s["legs"], 1, toe=1.0)
        f.paint(f.path([(x - 3.4, -1.8), (x - 6.6, -1.6)], [1.5, 1.4]), s["coat"], 2)
        f.speckle([(x - 7, -2.4), (x - 6, -2.4)], s["tip"])
        top, neck = (x + 5.4, -12.4), (x + 7.0, -17.0)
        m = f.paint(f.join(f.ell((x, -5.0), 5.4, 5.0), f.cap((x + 1, -6), top, 4.4, 3.5), f.cap(top, neck, 3.2, 2.8), k=2), s["coat"], 4.4)
        f.mark(f.ell(add(top, (2.6, 1.6)), 1.8, 4.6), s["pale"], m, 1)
        f.speckle([(x - 3, -7), (x, -9), (x - 1, -5), (x + 2, -12), (x + 2, -7), (x - 4, -4), (x + 4, -10)], s["spot"], [s["coat"]])
        limb(f, (x + 0.6, -4.0), (x + 1.8, 0), (3, 3), 1, (3.0, 2.0, 1.3), s["legs"], 0, -3.4, toe=1.6)
        limb(f, (x + 5.8, -8.4), (x + 6.6, 0), (4.5, 4.5), -1, (2.2, 1.5, 1.25), s["legs"], 0, -8.0, toe=1.0)
        _cat_head(f, s, add(neck, (0.8, -2.0)), False)
        return f.image()

    def under(h, c):
        root = add(h, (-3.2, -1.4))
        m = f.paint(f.path([root] + [add(root, p) for p in tail], [1.5, 1.5, 1.3]), s["coat"], 2.4)
        t = add(root, tail[-1])
        f.speckle([(t[0] - 1, t[1] - 1), (t[0], t[1] - 1), (t[0] - 1, t[1] - 0.2)], s["tip"])
        f.speckle([(t[0] - 1, t[1] + 1), (t[0], t[1] + 1)], s["pale"])

    def over(h, c, m):
        f.mark(f.cap(add(h, (0, -3.4)), add(c, (0, -3.2)), 1.1), s["saddle"], m)
        f.mark(f.cap(add(h, (3, 3.8)), add(c, (0, 4.2)), 1.3), s["pale"], m, 1)
        f.speckle([add(h, p) for p in [(-2, -2), (0, 0), (2, -1.6), (4, 0.6), (5.4, -1.6), (7.4, 0.2), (-2.4, 1.6), (9.2, -1.8), (2, 1.8), (11, 0.4), (12, -2)]],
                  s["spot"], [s["coat"], s["saddle"]])

    quad(f, s, feet, hip, sho, head, under=under, over=over)
    _cat_head(f, s, head, front)
    return f.image()


# ------------------------------------------------------------ bighorn ram

BIGHORN = {
    "coat": "8a7058", "legs": "725a48", "pale": "f0e8da", "horn": "d8bd88", "horn_dark": "a8875c",
    "hip": (10.5, -14.4), "sho": (22.0, -14.4), "rr": 4.6, "rb": 4.6, "rs": 4.8, "sag": 0.4, "round": 4.8,
    "neck": (4.0, 3.0), "neck_at": (1.4, -1.8), "neck_to": (-1.4, 0.6), "head": (29.6, -21.6),
    "sole": "33282c", "sole_h": 1.5,
    "hind": {"at": (-0.8, 1.6), "len": (6.4, 7.0), "bend": -1, "r": (3.2, 1.5, 1.2)},
    "fore": {"at": (0.8, 1.8), "len": (6.2, 6.4), "bend": 1, "r": (2.6, 1.45, 1.2)},
    "far": (2.2, -1.0),
}


def bighorn(pose: str, n: int = 0):
    f = Fig(SMALL_W, SMALL_H, SMALL_FOOT, SMALL_OX)
    s = BIGHORN
    feet, hip, sho, head, front = STILL, (0, 0), (0, 0), s["head"], False
    run = (3.4, 1.8)
    if pose == "walk":
        feet = gait(n, WALK_FRAMES, 3.8, 2.6, 0.62)
        up = -1.0 if n % 4 in (1, 2) else 0.0
        hip, sho = (0, up), (0, up)
        head = add(head, (0, [0, 0, -1, -1, 0, 0, -1, -1][n]))
    elif pose == "graze":
        head, run, sho = (30.4, -7.4), (2.4, 3.2), (0.2, 1.0)
        feet = [(0, 0), (-1.2, 0), (-1, 0), (2, 0)]
    elif pose == "drink":
        head, run, sho = (31.4, -4.6 + 0.8 * n), (2.4, 2.4), (0.6, 2.4)
        feet = [(0, 0), (-0.6, 0), (2.4, 0), (4.0, 0)]
    elif pose == "rest":
        # bedded on a ledge: the same ram, its legs folded away under it
        hip, sho, head = (0, 8.4), (0, 8.2), (29.6, -13.8)
        feet = [(3.0, 0), (5.0, 0), (2.0, 0), (4.0, 0)]
    elif pose == "look":
        head, front = (29.0, -21.6), True
    elif pose == "spring":
        hip, sho = [((0, 1.0), (0.4, -3.6)), ((0, -2.6), (0.6, -4.0)), ((0.4, -2.4), (0.2, -0.6))][n]
        feet = [[(-1.0, 0), (4.0, -6.4), (0, 0), (5.0, -7.6)], [(-5.0, -3.4), (3.6, -5.4), (-4.2, -4.4), (4.6, -6.4)],
                [(1.0, -4.6), (2.0, 0), (2.0, -5.4), (3.4, 0)]][n]
        head = add(head, [(0, -1.8), (0.6, -2.0), (0.4, 0.8)][n])

    def over(h, c, m):
        f.mark(f.ell((h[0] - 4.2, h[1] - 0.2), 2.9, 3.8), s["pale"], m)
        f.mark(f.cap(add(h, (3, 4.9)), add(c, (-1, 5.0)), 1.3), s["pale"], m, 1)
    h, c, _ = quad(f, s, feet, hip, sho, head, over=over)
    f.paint(f.ell(add(h, (-4.8, -2.4)), 1.0, 1.6), s["legs"], 2, 1, True)
    horn, hd = s["horn"], s["horn_dark"]
    if front:
        m = f.paint(f.join(f.ell(head, 2.9, 3.0), f.cap(head, add(head, (0, 4.0)), 2.1, 1.6), k=1), s["coat"], 3.2, line=True)
        f.mark(f.ell(add(head, (0, 4.6)), 1.9, 1.5), s["pale"], m, 1)
        for sd in (-1, 1):
            way = [add(head, (sd * 1.2, -2.8)), add(head, (sd * 4.8, -4.0)), add(head, (sd * 6.6, -0.4)), add(head, (sd * 5.6, 2.6)), add(head, (sd * 7.4, 3.6))]
            k = f.paint(f.path(way, [1.9, 1.9, 1.6, 1.2, 0.6]), horn, 2.2, line=True)
            for p in (way[0], mix(way[1], way[2], 0.2), mix(way[1], way[2], 0.9), way[3]):
                f.speckle([p, add(p, (0, -1))], hd)
        eye(f, head[0] - 2, head[1] + 0.2, False)
        eye(f, head[0] + 1, head[1] + 0.2, False)
        f.dot(head[0] - 1, head[1] + 4.0, NOSE)
        f.dot(head[0], head[1] + 4.0, NOSE)
        return f.image()
    m = f.paint(f.join(f.ell(head, 3.0, 2.8), f.cap(head, add(head, run), 2.3, 1.6), k=1), s["coat"], 3.0)
    tip = add(head, run)
    f.mark(f.ell(add(tip, (0.4, 0.5)), 1.9, 1.6), s["pale"], m, 1)
    # a full curl: up off the brow, back, down round the cheek and forward
    o = add(head, (-2.6, 0.2))
    way = [add(head, (0.6, -2.6)), add(o, (-0.8, -4.2)), add(o, (-3.6, -1.8)), add(o, (-3.0, 2.0)), add(o, (0.2, 3.0)), add(o, (2.4, 1.4))]
    f.paint(f.path(way, [1.7, 1.9, 1.8, 1.5, 1.2, 0.6]), horn, 2.4, line=True)
    f.shade(f.ell(o, 1.3, 1.2), -2)
    for a, b, t in ((0, 1, 0.5), (1, 2, 0.3), (2, 3, 0.1), (2, 3, 0.8), (3, 4, 0.7)):
        p = mix(way[a], way[b], t)
        q = add(p, ((p[0] - o[0]) * 0.32, (p[1] - o[1]) * 0.32))
        f.speckle([p, q], hd, [horn])
    eye(f, head[0] + 1.2, head[1] - 0.8, False)
    f.dot(tip[0] + 1.4, tip[1] - 0.4, NOSE)
    return f.image()


# ------------------------------------------------------------ porcupine

def porcupine(pose: str, n: int = 0):
    f = Fig(SMALL_W, SMALL_H, SMALL_FOOT, SMALL_OX)
    coat, under, quill, legs = "54433f", "3f3335", "ead9a4", "3e3032"
    up = pose == "quills"
    ys = 0.0
    feet = STILL
    head = (28.6, -6.4)
    if pose == "walk":
        feet = gait(n, WALK_FRAMES, 2.4, 1.6, 0.64)
        ys = -1.0 if n % 4 in (1, 2) else 0.0
        head = add(head, (0, ys * 0.5))
    elif pose == "nibble":
        head = (29.2, -4.8 + 0.6 * n)
    elif pose == "drink":
        head = (30.0, -3.0 + 0.6 * n)
    elif pose == "rest":
        head, ys = (26.6, -5.0), 1.6
    tail = [(-6.0, 1.4), (-9.4, 2.2)] if not up else [(-6.0, -0.6), (-9.6, -1.4 + 2.0 * n)]
    for i, x in ((2, 14.0), (3, 25.0)):
        limb(f, (x + 1.6, -4.5), (x + 2.0 + feet[i][0], -1.0 + feet[i][1]), (2.4, 2.4), 1, (1.8, 1.5, 1.2), legs, 1, toe=0.8)
    c = (18.6, -8.6 + ys)
    root = (12.0, -5.2 + ys)
    f.paint(f.path([root] + [add(root, t) for t in tail], [2.6, 2.4, 1.4]), coat, 3)
    d = f.join(f.ell(c, 9.0, 6.4 + (1.6 if up else 0)), f.ell(add(c, (6.4, 1.6)), 4.4, 4.6), k=2)
    m = f.paint(d, coat, 6.0)
    f.mark(f.ell(add(c, (2, 6.6)), 8, 2.6), under, m)
    f.paint(f.join(f.ell(head, 3.5, 3.0), f.ell(add(head, (2.8, 0.9)), 1.8, 1.5), k=1), coat, 3, line=True)
    for i, x in ((0, 13.0), (1, 24.0)):
        limb(f, (x, -4.0), (x + 0.6 + feet[i][0], feet[i][1]), (2.4, 2.4), 1, (2.0, 1.7, 1.3), legs, 0, -4.0, toe=1.0)
    # the quills: pale shafts, dark-tipped, lying back over it, or all on end
    n_q = 13
    for ring, (rx, ry, off) in enumerate(((9.4, 6.8, 0.0), (6.8, 4.4, 0.5), (4.0, 2.0, 0.2))):
        for i in range(n_q - ring * 4):
            a = math.radians(196 + (i + off) * (146.0 / (n_q - ring * 4)))
            b = (c[0] + math.cos(a) * rx, c[1] + math.sin(a) * (ry + (1.4 if up else 0)))
            if up:
                L = 4.6 - ring * 0.6
                t = (b[0] + math.cos(a) * L, b[1] + math.sin(a) * L)
            else:
                L = 3.2 - ring * 0.4
                t = (b[0] - L * 0.95, b[1] - L * 0.25 + (0.5 if a < math.radians(230) else 0))
            f.stroke(b, t, quill if (i + ring) % 2 == 0 else "b39c78")
            if up or ring == 0:
                f.dot(t[0], t[1], "2f242a")
    f.stroke(add(root, tail[0]), add(add(root, tail[1]), (0.6, -1)), quill)
    f.speckle([(head[0] - 2, head[1] - 2.4)], "8a7266")
    f.paint(f.ell(add(head, (-1.2, -1.4)), 1.0, 1.1), under, 2, 0, None)
    eye(f, head[0] + 1.4, head[1] - 1.0, False)
    f.dot(head[0] + 4.0, head[1] + 0.2, NOSE)
    f.dot(head[0] + 4.0, head[1] + 1.2, NOSE)
    return f.image()
