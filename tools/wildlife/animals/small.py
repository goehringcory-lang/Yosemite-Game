"""The small ground animals (squirrels, pika, marmot, lizard, frogs) and the
two fish, facing right. See pose.py for the kit and looks.py for colours."""
from __future__ import annotations

import math

from mammals import SMALL_FOOT, SMALL_H, SMALL_OX, SMALL_W
from pose import EYE, GLINT, NOSE, PUPIL, Fig, add, mix

## A bound: stretched out in the air, landing on the forefeet, hind feet
## swung past them, and the push off; then standing on all fours. (hip y, shoulder y, body half length,
## hind foot, fore foot, tail lift.)
BOUND = [
    (-6.4, -6.8, 1.12, (-4.6, -2.6), (4.8, -2.8), 0.0),
    (-7.0, -4.8, 1.0, (-2.0, -3.4), (2.6, 0.0), 1.0),
    (-6.4, -5.4, 0.72, (3.6, 0.0), (-0.8, -0.8), 2.4),
    (-4.8, -6.8, 1.04, (-2.6, 0.0), (3.4, -2.6), 0.8),
    (-4.6, -4.8, 0.86, (0.2, 0.0), (0.4, 0.0), 1.0),
]


def _fig():
    return Fig(SMALL_W, SMALL_H, SMALL_FOOT, SMALL_OX)


def _paw(f, a, b, r, color, dim=0, line=None, toe=1.2):
    f.paint(f.join(f.cap(a, (b[0], b[1] - r), r * 1.1, r), f.cap((b[0], b[1] - r), (b[0] + toe, b[1] - r), r, r * 0.9), k=0.5), color, 2, dim, line)


def _plume(f, way, r, look):
    """A bushy tail with a pale fringe along its outer edge."""
    rs = [r * 0.7] + [r] * (len(way) - 2) + [r * 0.62]
    m = f.paint(f.path(way, [q + 0.7 for q in rs]), look["fringe"], 2.6)
    f.mark(f.path(way, [q * 0.72 for q in rs]), look["tail"], m)


def squirrel(look: dict, pose: str, n: int = 0):
    f = _fig()
    s = look["size"] * 1.04
    coat, legs, belly = look["coat"], look["legs"], look["belly"]
    hc = look.get("head", coat)
    tl, r = look.get("tail_len", 1.0), look["bushy"] * s * 0.92
    cx = 20.0
    if pose in ("nibble", "alert"):
        up = look.get("stand", 1.0) if pose == "alert" else 0.0
        if tl < 1.0:
            _plume(f, [(cx - 3 * s, -1.8), (cx - 7 * s, -1.6), (cx - 11 * s, -2.2)], r, look)
        else:
            # up close behind the back, the tip curling away: a question mark
            flick = 1.2 if pose == "alert" else 0.0
            top = -16.0 * s - up
            _plume(f, [(cx - 4 * s, -2.4), (cx - 7.4 * s - r * 0.3, -6 * s), (cx - 6.0 * s - r * 0.3, top + 4 * s), (cx - 6.4 * s, top - flick),
                       (cx - 9.6 * s, top + 0.6 - flick)], r, look)
        sh = (cx + 1.8 * s, -11.0 * s - up)
        head = (cx + 3.4 * s, -16.2 * s - up)
        m = f.paint(f.join(f.ell((cx - 0.6 * s, -4.5 * s), 5.0 * s, 4.4 * s), f.cap((cx + 0.6 * s, -6 * s), sh, 3.9 * s, 2.9 * s), k=1.6), coat, 4 * s)
        f.mark(f.cap((cx + 3.8 * s, -4 * s), add(sh, (2.4 * s, 0)), 1.5 * s), belly, m, 1)
        _marks(f, look, m, [(cx - 2.4 * s, -3.4), add(sh, (-1.8 * s, 0.4))], s)
        # the haunch, the long hind foot, and the forepaws
        f.paint(f.ell((cx + 0.4 * s, -3.4 * s), 3.0 * s, 2.9 * s), coat, 3, line=True)
        f.paint(f.cap((cx + 0.6 * s, -0.9), (cx + 4.0 * s, -0.9), 0.95), legs, 1.4)
        _squirrel_head(f, look, head, s)
        if pose == "nibble":
            food = look.get("food", "8a5c34")
            f.paint(f.cap(add(sh, (1.0 * s, 1.0)), add(head, (2.0 * s, 3.8 * s)), 1.05 * s, 1.0), legs, 1.6, line=True)
            if food:
                f.dot(head[0] + 3.0 * s, head[1] + 2.6 * s, food)
                f.dot(head[0] + 3.0 * s + 1, head[1] + 2.6 * s, food)
        else:
            f.paint(f.cap(add(sh, (0.8 * s, 1.0)), add(sh, (2.8 * s, 3.2 * s)), 1.05 * s, 0.9), legs, 1.6, line=True)
        return f.image()
    hy, sy, k, hind, fore, lift = BOUND[n]
    hip, sho = (cx - 3.3 * s * k, (hy - 0.9) * s), (cx + 3.1 * s * k, (sy - 0.9) * s)
    back = add(mix(hip, sho, 0.5), (0, (-0.6 if n == 0 else -1.4) * s))
    if tl < 1.0:
        _plume(f, [add(hip, (-2.4 * s, 0)), add(hip, (-5.4 * s, -0.8 - lift * 0.4)), add(hip, (-8.4 * s, -1.2 - lift * 0.6))], r, look)
    else:
        _plume(f, [add(hip, (-2.0 * s, -0.4)), add(hip, (-5.6 * s, -1.0 - lift * 0.8)), add(hip, (-8.8 * s, -2.4 - lift * 1.4)), add(hip, (-11.4 * s, -2.0 - lift * 1.0))], r, look)
    foot = lambda at, off: (at[0] + off[0] * s, off[1] * s)
    _paw(f, add(hip, (1.2, 1)), add(foot(hip, hind), (1.6, -1)), 1.1 * s, legs, 1)
    _paw(f, add(sho, (1.0, 1)), add(foot(sho, fore), (1.6, -1)), 0.95 * s, legs, 1)
    m = f.paint(f.join(f.cap(hip, back, 3.2 * s, 3.0 * s), f.cap(back, sho, 3.0 * s, 2.7 * s), k=1), coat, 3.2 * s)
    f.mark(f.cap(add(hip, (1.6 * s, 2.8 * s)), add(sho, (1.0 * s, 2.4 * s)), 0.9 * s), belly, m, 1)
    _marks(f, look, m, [add(hip, (-0.6, -0.8 * s)), add(sho, (0.4, -0.6 * s))], s)
    f.paint(f.ell(add(hip, (0.2, 0.8)), 2.7 * s, 2.5 * s), coat, 2.8, line=hip[1] + 1)
    _paw(f, add(hip, (0, 1.2 * s)), foot(hip, hind), 1.15 * s, legs, 0, hip[1] + 2, 1.8 * s)
    _paw(f, add(sho, (0, 1.2 * s)), foot(sho, fore), 1.0 * s, legs, 0, sho[1] + 2)
    _squirrel_head(f, look, add(sho, (4.4 * s, -2.6 * s)), s)
    return f.image()


def _marks(f, look, m, along, s):
    """Down the back or the side, from the rump to the shoulder."""
    a, b = along
    dx, dy = b[0] - a[0], b[1] - a[1]
    n = math.hypot(dx, dy) or 1.0
    out = (-dy / n, dx / n)
    if look.get("mottle"):
        pts = []
        for i in range(12):
            t, o = (i * 0.37) % 1.0, ((i * 0.61) % 1.0 - 0.45) * 5.0 * s
            p = mix(a, b, t)
            pts.append((p[0] + out[0] * o, p[1] + out[1] * o))
        f.speckle(pts, look["mottle"], [look["coat"]])
        f.mark(f.ell(add(b, (0.6, 0.4)), 1.9, 1.7), look["mantle"], m)
    if look.get("back"):
        f.mark(f.cap(add(a, (-out[0] * 1.8, -out[1] * 1.8)), add(b, (-out[0] * 1.8, -out[1] * 1.8)), 1.1), look["back"], m)
    if look.get("side"):
        f.mark(f.cap(add(a, (out[0] * 1.6, out[1] * 1.6)), add(b, (out[0] * 1.8, out[1] * 1.8)), 0.62), look["side"], m)
    if look.get("stripes"):
        for o, c in ((-1.0, "2a2226"), (1.0, "2a2226"), (0.0, "f6efdf")):
            f.mark(f.cap(add(a, (out[0] * o, out[1] * o)), add(b, (out[0] * o, out[1] * o)), 0.55), c, m, 1 if o == 0 else 0)


def _squirrel_head(f, look, head, s):
    c = look.get("head", look["coat"])
    f.paint(f.ell(add(head, (0.6 * s, -2.9 * s)), 1.1, 1.5), c, 2, 1)
    m = f.paint(f.join(f.ell(head, 3.5 * s, 3.1 * s), f.ell(add(head, (2.5 * s, 0.9 * s)), 1.7 * s, 1.5 * s), k=0.8), c, 3 * s)
    f.mark(f.ell(add(head, (1.6 * s, 2.3 * s)), 2.0 * s, 1.0 * s), look["belly"], m, 1)
    f.paint(f.ell(add(head, (-1.4 * s, -2.8 * s)), 1.2, 1.6), c, 2, 0, True)
    x, y = head[0] + 1.0 * s, head[1] - 0.8
    if look.get("face_stripes"):
        for i in (-2, -1, 1):
            f.dot(x + i, y, "4a3430")
            f.dot(x + i, y + 1, "f6efdf")
        f.dot(x, y - 1, "f6efdf")
        f.dot(x + 1, y - 1, "f6efdf")
    elif look.get("side") or "tree" in look:
        f.dot(x, y - 1, GLINT)
    f.dot(x, y, EYE)
    if s > 0.9:
        f.dot(x, y + 1, PUPIL)
        f.dot(x - 1, y - 1, GLINT)
    f.dot(head[0] + 4.0 * s, head[1] + 0.2, NOSE)


def pika(pose: str, n: int = 0):
    """A round ball of fur with big round ears and no tail to see."""
    f = _fig()
    coat, belly, ear, legs = "ae9a7c", "dccdb0", "7c6a58", "857260"
    if pose == "run":
        k = [1.1, 1.0, 0.84, 1.0, 0.94][n]
        y = [-5.6, -5.0, -4.8, -5.2, -4.8][n]
        body, head = (18.0, y), (18.0 + 6.4 * k, y - 1.8)
        for x, off, dim in ((14.6, BOUND[n][3], 1), (21.4, BOUND[n][4], 1), (13.6, BOUND[n][3], 0), (20.4, BOUND[n][4], 0)):
            _paw(f, (x, y + 2.0), (x + off[0] * 0.6, off[1] * 0.5), 1.0, legs, dim, None, 0.8)
        d = f.ell(body, 6.4 * k, 4.2 / k ** 0.5)
    else:
        up = 1.8 if pose == "call" else 0.0
        body, head = (18.4, -4.8), (24.0, -7.2 - up)
        d = f.join(f.ell(body, 6.0, 4.8), f.ell((21.4, -5.4 - up * 0.5), 3.8, 4.0), k=1.5)
    f.paint(f.ell(add(head, (0.4, -3.2)), 1.9, 2.0), ear, 2, 1)
    m = f.paint(d, coat, 4.6)
    f.mark(f.ell(add(body, (1.4, 3.4)), 4.6, 1.8), belly, m, 1)
    if pose != "run":
        f.paint(f.cap((19.6, -0.8), (22.8, -0.8), 0.9), legs, 1.4)
        f.paint(f.cap((14.0, -0.8), (15.6, -0.8), 0.9), legs, 1.4)
    f.paint(f.join(f.ell(head, 3.7, 3.4), f.ell(add(head, (2.4, 0.9)), 1.8, 1.6), k=1), coat, 3.4)
    e = f.paint(f.ell(add(head, (-1.9, -2.9)), 2.3, 2.3), "ece2cc", 2.4, line=True)
    f.mark(f.ell(add(head, (-1.8, -2.6)), 1.5, 1.5), ear, e)
    x, y = head
    f.dot(x + 1, y - 0.8, EYE)
    f.dot(x + 1, y + 0.2, PUPIL)
    f.dot(x + 0, y - 0.8, GLINT)
    f.dot(x + 4, y + 0.4, NOSE)
    if pose == "call":
        f.dot(x + 3, y + 1.8, "7a3038")  # mouth open: "eenk!"
        f.dot(x + 4, y + 1.8, "7a3038")
    if pose == "run":
        mx, my = x + 3.4, y + 1.6
        for tx, ty, c in ((4, -4, "e080b4"), (5.4, -0.6, "f6d850"), (3.6, 2.6, "f8f4ea")):
            f.stroke((mx, my), (mx + tx, my + ty), "b4d460")
            f.dot(mx + tx, my + ty, c)
            f.dot(mx + tx + 1, my + ty, c)
    return f.image()


def marmot(pose: str, n: int = 0):
    """Heavy, grizzled, yellow-bellied, with a pale band over the nose."""
    f = _fig()
    coat, belly, dark, frost, tail = "8e7050", "e0ac4c", "5e4638", "cbb48c", "69493a"
    s = {"tail": tail, "fringe": "8a6448"}
    if pose == "sprawl":
        _plume(f, [(9.4, -3.0), (6.0, -2.6), (2.4, -2.4)], 1.8, s)
        m = f.paint(f.join(f.ell((14.6, -4.6), 6.8, 4.6), f.ell((23.0, -4.2), 5.8, 4.0), k=3), coat, 4.6)
        f.mark(f.ell((19.0, -0.6), 9.0, 1.4), belly, m, 1)
        f.paint(f.cap((28.6, -1.0), (33.0, -1.0), 1.0), dark, 1.5)
        f.paint(f.cap((8.6, -1.0), (11.6, -1.0), 1.0), dark, 1.5)
        head, rows = (30.2, -4.6), [(12, -8), (15, -8.4), (18, -7.4), (22, -7.2), (13.4, -6), (17, -5.6), (21, -5.4), (25, -6.6)]
    elif pose == "whistle":
        _plume(f, [(13.0, -2.0), (9.0, -1.8), (5.6, -2.6)], 1.8, s)
        m = f.paint(f.join(f.ell((18.0, -5.6), 7.0, 5.6), f.cap((19.0, -8.0), (20.6, -15.6), 5.4, 3.8), k=2), coat, 5)
        f.mark(f.cap((22.8, -5.0), (23.2, -14.0), 2.4, 1.9), belly, m, 1)
        f.paint(f.cap((18.6, -0.9), (24.4, -0.9), 1.0), dark, 1.5)
        f.paint(f.cap((21.4, -13.4), (24.4, -11.4), 1.4, 1.2), dark, 1.8, line=True)
        head, rows = (21.8, -20.4), [(15, -9), (17, -12), (16, -6), (18.4, -15), (14, -4.6), (18, -9)]
    else:
        hy, sy, k, hind, fore, lift = BOUND[n]
        hip, sho = (19.0 - 5.0 * k, -7.6 + (hy + 6) * 0.7), (19.0 + 5.4 * k, -7.4 + (sy + 6) * 0.7)
        _plume(f, [add(hip, (-4, -0.6)), add(hip, (-7.4, -1.0 - lift * 0.6)), add(hip, (-10.4, -1.6 - lift))], 1.8, s)
        _paw(f, add(hip, (2.0, 2)), (hip[0] + hind[0] + 2.2, hind[1] * 0.7 - 1), 1.7, dark, 1, None, 1.6)
        _paw(f, add(sho, (1.6, 2)), (sho[0] + fore[0] + 2.0, fore[1] * 0.7 - 1), 1.5, dark, 1, None, 1.2)
        m = f.paint(f.join(f.cap(hip, sho, 5.0, 4.4), k=1), coat, 4.8)
        f.mark(f.cap(add(hip, (2, 4.4)), add(sho, (0, 4.0)), 1.4), belly, m, 1)
        _paw(f, add(hip, (0, 2.4)), (hip[0] + hind[0], hind[1] * 0.7), 1.8, dark, 0, hip[1] + 3, 1.8)
        _paw(f, add(sho, (0, 2.4)), (sho[0] + fore[0], fore[1] * 0.7), 1.6, dark, 0, sho[1] + 3, 1.4)
        head = add(sho, (5.4, -2.0))
        rows = [add(hip, p) for p in ((-2, -3), (1, -3.4), (4, -2.6), (7, -3), (0, -0.8), (3, -0.4), (6, -0.6))]
    f.speckle(rows, frost, [coat])
    f.speckle([(x + 1, y) for x, y in rows[::2]], frost, [coat])
    f.paint(f.ell(add(head, (0.4, -3.0)), 1.2, 1.2), "745a42", 1.5, 1)
    m = f.paint(f.join(f.ell(head, 4.0, 3.5), f.ell(add(head, (2.8, 0.8)), 2.2, 1.9), k=1), "7c5f45", 3.6)
    f.mark(f.ell(add(head, (3.8, 1.4)), 1.7, 1.5), "eadcbc", m, 1)
    f.mark(f.ell(add(head, (-1.4, 2.6)), 2.4, 1.4), "d8a860", m)
    f.mark(f.cap(add(head, (2.0, -1.9)), add(head, (3.0, -1.0)), 0.7), "eadcbc", m)
    f.paint(f.ell(add(head, (-2.2, -2.6)), 1.4, 1.4), "745a42", 1.6, line=True)
    f.dot(head[0] + 1, head[1] - 0.8, EYE)
    f.dot(head[0] + 1, head[1] + 0.2, PUPIL)
    f.dot(head[0] + 0, head[1] - 0.8, GLINT)
    f.dot(head[0] + 5, head[1] + 0.2, NOSE)
    if pose == "whistle":
        f.dot(head[0] + 4, head[1] + 2.2, "7a3038")
        f.dot(head[0] + 5, head[1] + 2.2, "7a3038")
    return f.image()


def lizard(pose: str, n: int = 0):
    """A western fence lizard: basking, a push-up that shows the blue belly,
    and a run with the body bending side to side."""
    f = _fig()
    back, dark, blue = "8a7e64", "574c44", "3f7fd0"
    up = 3.0 if pose == "pushup" else 0.0
    wave = [0, 1, 0, -1, 0][n] if pose == "run" else 0
    y = -2.6
    f.paint(f.path([(16, y), (11, y + 0.4 - wave * 0.8), (6, y + 0.8 + wave * 0.8), (0.4, -1.2 - wave * 0.5)], [2.0, 1.5, 1.0, 0.5]), back, 2)
    for x, dx, dim in ((18.6, -wave, 1), (25.6, wave, 1)):
        f.paint(f.path([(x, y - up * (0.8 if x > 20 else 0.2)), (x + 1.8 + dx * 1.6, -1.6), (x + 3.0 + dx * 2.0, -0.7)], [0.9, 0.75, 0.7]), back, 1.5, dim)
    m = f.paint(f.path([(16, y), (20, y - 0.2 - up * 0.3), (26, y - 0.4 - up), (29.6, y - 1.0 - up)], [2.1, 2.5, 2.1, 2.2]), back, 2.4)
    if pose == "pushup":
        f.mark(f.cap((18.0, y + 1.4), (25.4, y + 0.8 - up * 0.8), 1.1), blue, m, 1)
    f.paint(f.join(f.ell((30.4, y - 1.4 - up), 2.8, 2.1), f.ell((32.6, y - 1.0 - up), 1.7, 1.3), k=0.6), back, 2)
    for x, dx in ((17.0, wave), (24.4, -wave)):
        f.paint(f.path([(x, y + 0.4 - up * (0.8 if x > 20 else 0.2)), (x - 1.0 + dx * 1.6, -1.6), (x + 0.6 + dx * 2.0, -0.6)], [1.0, 0.8, 0.75]), back, 1.5, 0, y)
    f.speckle([(17 + i * 2.6, y - 1.6 - up * i * 0.2) for i in range(5)] + [(12, y - 0.6), (8.6, y)], dark, [back])
    f.speckle([(18.4 + i * 2.6, y - 0.4 - up * i * 0.2) for i in range(4)], "b3a684", [back])
    f.dot(31, y - 2.2 - up, EYE)
    f.dot(30, y - 2.2 - up, "e8d8a0")
    return f.image()


def frog(look: dict, pose: str = "sit", n: int = 0):
    f = _fig()
    skin = look["skin"]
    if pose == "hop" and n in (1, 2):
        # stretched out in the air, hind legs trailing
        y = -8.0 - (1.0 if n == 1 else 0.0)
        legs = look.get("legs", skin)
        for dim, d in ((1, -1.0), (0, 1.0)):
            f.paint(f.path([(14.0, y + d), (9.0, y + d + 2.4), (3.6, y + d + 2.0)], [2.0, 1.2, 0.8]), legs if dim else skin, 2, dim)
        m = f.paint(f.join(f.ell((18.0, y), 6.4, 3.4, -10), f.ell((24.0, y - 1.6), 3.8, 3.0), k=2), skin, 3.4, 0, True)
        f.mark(f.ell((20.0, y + 2.6), 5.4, 1.4), look["belly"], m, 1)
        if look.get("blotch"):
            for x, dy in ((15, -1), (18, 0), (21, -2)):
                f.speckle([(x, y + dy), (x + 1, y + dy)], look["blotch"])
        f.paint(f.path([(22.0, y + 1.6), (25.0, y + 4.0)], [1.1, 0.8]), skin, 1.6, 0, True)
        f.dot(25, y - 4, "f0c850")
        f.dot(26, y - 4, EYE)
        return f.image()
    f.paint(f.path([(14, -4.4), (10.4, -2.4), (15.4, -1.0)], [2.6, 1.6, 0.9]), skin, 2.4, 1)
    m = f.paint(f.join(f.ell((17.6, -5.6), 6.6, 4.4, -18), f.ell((23.6, -8.6), 4.2, 3.5), k=2), skin, 4.2)
    f.mark(f.ell((21.6, -3.2), 5.0, 2.0, -14), look["belly"], m, 1)
    f.mark(f.ell((26.0, -6.4), 2.6, 1.3), look["belly"], m, 1)
    f.paint(f.path([(14.6, -3.8), (19.2, -3.4), (13.6, -1.0), (17.6, -0.9)], [2.4, 1.7, 1.0, 0.9]), skin, 2.2, 0, True)
    f.paint(f.path([(22.4, -4.4), (23.4, -1.4), (25.8, -0.8)], [1.5, 1.0, 0.85]), skin, 1.8, 0, True)
    f.paint(f.ell((24.6, -11.6), 1.9, 1.7), skin, 1.8)
    if look.get("mask"):
        f.mark(f.cap((21.6, -8.4), (27.2, -8.8), 0.7), look["mask"], None)
    if look.get("legs"):
        f.mark(f.path([(14.6, -2.6), (19.2, -2.6), (13.6, -0.6), (17.6, -0.6)], [1.0, 0.9, 0.8, 0.8]), look["legs"], None)
    if look.get("blotch"):
        for x, y, r in ((14.4, -7.0, 1.4), (18.4, -8.4, 1.3), (20.8, -6.2, 1.1), (16.8, -4.2, 1.0), (22.0, -10.6, 0.9)):
            k = f.mark(f.ell((x, y), r + 0.8, r + 0.5), "c9bf8c", m)
            f.mark(f.ell((x, y), r, r * 0.8), look["blotch"], m)
    if pose == "alert":
        # its throat puffed
        f.paint(f.ell((26.4, -6.0), 2.0, 1.8), look["belly"], 2, 0, True)
    f.dot(24, -12, "f0c850")
    f.dot(25, -12, EYE)
    f.dot(25, -11, PUPIL)
    f.dot(27.6, -9.4, NOSE)
    return f.image()


def fish(look: dict):
    """A trout or a sucker side on, for the Wildlife journal."""
    f = _fig()
    cy = -14.0
    back, side, belly = look["back"], look["side"], look["belly"]
    fin = look.get("fin", side)
    f.paint(f.poly([(9.0, cy - 1.0), (2.2, cy - 5.8), (4.6, cy - 0.2), (2.2, cy + 5.6), (9.0, cy + 1.0)]), back, 2.4)
    f.paint(f.poly([(17.0, cy - 4.2), (18.8, cy - 8.6), (24.8, cy - 6.8), (25.0, cy - 4.0)]), back, 2)
    if not look.get("sucker"):
        # the little fleshy fin only the salmon family has
        f.paint(f.poly([(11.6, cy - 2.6), (10.4, cy - 5.4), (13.8, cy - 3.4)]), back, 1.5)
    for a in ((15.6, 12.8, 18.4), (23.2, 20.4, 26.0)):
        m = f.paint(f.poly([(a[0] - 1, cy + 3.6), (a[1], cy + 7.6), (a[2], cy + 4.0)]), fin, 2, 0)
        if look.get("fin_edge"):
            f.mark(f.cap((a[0] - 1.4, cy + 4.4), (a[1], cy + 7.6), 0.9), look["fin_edge"], m, 1)
    m = f.paint(f.join(f.cap((8.4, cy), (20.0, cy), 1.4, 5.1), f.cap((20.0, cy), (32.4, cy + 0.6), 5.1, 2.8), k=2), side, 4.8)
    f.mark(f.poly([(4, cy - 9), (38, cy - 9), (38, cy - 0.8), (30, cy - 2.0), (20, cy - 2.0), (8, cy - 0.4)]), back, m)
    f.mark(f.poly([(7, cy + 1.4), (20, cy + 2.6), (31, cy + 2.0), (36, cy + 8), (6, cy + 8)]), belly, m, 1)
    if look.get("stripe"):
        f.mark(f.cap((10, cy + 0.3), (29.6, cy + 0.3), 1.1), look["stripe"], m, 1)
        f.mark(f.ell((28.8, cy + 0.8), 1.9, 1.9), look["stripe"], m)
    if look.get("spots"):
        f.speckle([(11 + i * 2.3, cy - 2.2 - (i % 3) * 0.9) for i in range(8)] + [(4.6, cy - 3), (4.4, cy + 2), (21, cy - 6), (23, cy - 5.6)], look.get("spot", "2f3230"))
    if look.get("worms"):
        # the brook trout's marbled back
        for i in range(7):
            x, y = 11 + i * 2.8, cy - 3.6 + (i % 2)
            f.speckle([(x, y), (x + 1, y - 1), (x + 2, y - 1)], look["worms"])
    for x, y, halo in look.get("red_spots", []):
        for d in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            f.speckle([(x + d[0], cy + y + d[1])], halo)
        f.speckle([(x, cy + y)], "d83a2c")
    if look.get("sucker"):
        f.speckle([(11 + i * 2.2, cy - 1.4 + (i % 2) * 1.2) for i in range(8)], "6b5a44")
    f.mark(f.path([(27.6, cy - 3.6), (26.4, cy), (27.6, cy + 3.6)], [0.55, 0.6, 0.55]), back, m)
    f.paint(f.poly([(25.4, cy + 1.6), (20.6, cy + 4.6), (24.4, cy + 0.6)]), fin, 1.5, 0, True)
    f.dot(31, cy - 1.4, EYE)
    f.dot(30, cy - 1.4, "f0e6b0")
    f.dot(31, cy - 0.4, "f0e6b0")
    if look.get("sucker"):
        f.dot(34, cy + 3.2, NOSE)
        f.dot(33, cy + 4.0, "e0b0a0")
        f.dot(34, cy + 4.0, "e0b0a0")
    else:
        f.dot(33, cy + 1.6, NOSE)
        f.dot(34, cy + 1.2, NOSE)
    return f.image()
