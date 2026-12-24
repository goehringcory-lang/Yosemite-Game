"""The pack string (scripts/world/mule_string.gd): five mules, loaded and
bare, and the packer's saddle horse with the packer up. See pose.py.

Drawn from the real thing: a Yosemite string is five or so mules tied head to
tail behind a packer on a saddle horse. The mules carry sawbuck pack saddles
(crossbucks over a pad, britching round the rump, a breast collar) with a
load hung each side: canvas pack bags, wooden boxes, the camps' propane
bottles slung lengthwise, the crew's duffels; a low top pack under a tarp
over the spine, all lashed with a diamond. A mule has long ears, a short
roached mane, a mealy nose and a heavier head than a horse."""
from __future__ import annotations

import numpy as np

from mammals import WALK_FRAMES, eye, leaf, quad
from pose import BASE, DEEP, LIGHT, NOSE, PUPIL, SHADE, STILL, Fig, add, gait, mix

W, MULE_H, HORSE_H = 48, 44, 60

MULES = [
    {"coat": "7f5234", "mane": "33222a", "muzzle": "d0b48c", "points": "3c2a2c", "load": "kyacks"},
    {"coat": "b26c3a", "mane": "7a4630", "muzzle": "e6c898", "load": "panniers"},
    {"coat": "443a40", "mane": "2a2230", "muzzle": "a8957f", "load": "propane"},
    {"coat": "a09690", "mane": "58505a", "muzzle": "e2dace", "load": "kyacks"},
    {"coat": "6c4232", "mane": "2e2028", "muzzle": "c4a884", "points": "33262a", "load": "duffels"},
]
HORSE = {"coat": "713a28", "mane": "2e2028", "blaze": "f4ece0", "points": "33242a"}
PACKER = {"hat": "a88a62", "band": "4a3028", "skin": "e0a070", "hair": "5a3a2a", "jacket": "5c8fc4", "chaps": "94623c", "boot": "4e3028",
          "bandana": "d0483a", "blanket": "7a96ac"}
ROPE, ROPE_DARK = "d8c898", "9c8a66"
LEATHER, LEATHER_DARK = "825030", "5c3628"
CANVAS, WOOD, STEEL = "ece2c4", "a67c4e", "ccd2d8"


def _build(look, mule):
    s = {
        "coat": look["coat"], "legs": look["coat"], "sole": "33282e", "sole_h": 1.7,
        "hip": (13.0, -19.0), "sho": (28.4, -18.6), "rr": 6.2, "rb": 6.2, "rs": 6.0, "sag": 0.6, "round": 6.0,
        "neck": (4.9, 3.1), "neck_at": (1.8, -2.4), "neck_to": (-2.0, 1.0), "head": (39.6, -22.8) if mule else (39.0, -27.6),
        "hind": {"at": (-1.4, 2.4), "len": (7.4, 7.6), "bend": -1, "r": (4.3, 1.45, 1.15), "set": 0.0, "give": 1.02},
        "fore": {"at": (1.4, 2.6), "len": (7.0, 7.2), "bend": 1, "r": (3.1, 1.4, 1.15), "set": 0.2, "give": 1.004},
        "far": (2.0, -1.0),
    }
    if look.get("points"):
        s["points"] = (look["points"], 8.0)
    return s


def equine(look: dict, pose: str, n: int, mule: bool):
    h = MULE_H if mule else HORSE_H
    f = Fig(W, h, h - 2)
    s = _build(look, mule)
    feet, hip, sho, head, run = STILL, (0, 0), (0, 0), s["head"], (4.0, 3.0)
    swish = 0.0
    ears = "up"
    if pose == "walk":
        feet = gait(n, WALK_FRAMES, 4.6, 2.8, 0.62)
        up = -1.0 if n % 4 in (1, 2) else 0.0
        hip, sho = (0, up), (0, up)
        # the head nods as each forefoot lands
        head = add(head, (0, [0, -1, -1, 0, 0, -1, -1, 0][n]))
        swish = [0, 0.6, 1.2, 0.8, 0, -0.4, -0.6, -0.4][n]
    elif pose == "rest":
        # a hind foot cocked, the head low, an ear laid back
        head, sho = add((40.0, -16.4), (0, 0.8 * (n == 1))), (0, 0.2)
        feet = [(0.8, -0.8), (0, 0), (0, 0), (0, 0)]
        ears = "back" if n == 0 else "flop"
        swish = 0.0 if n == 0 else 2.4
    elif pose == "stand" and n == 1:
        ears, swish = "back", 1.8
    mane = look["mane"]

    def tail(h_, c):
        t = add(h_, (-5.6, -2.8))
        if mule:
            f.paint(f.path([t, add(t, (-1.6, 3.4)), add(t, (-1.8 - swish * 0.5, 8.6))], [1.2, 1.1, 1.2]), look["coat"], 2, 1)
            f.paint(f.path([add(t, (-1.8 - swish * 0.5, 8.0)), add(t, (-1.6 - swish, 13.6))], [1.5, 1.0]), mane, 2)
        else:
            f.paint(f.path([t, add(t, (-2.0, 3.0)), add(t, (-2.4 - swish * 0.5, 9.0)), add(t, (-1.6 - swish, 14.4))], [1.6, 2.2, 2.2, 1.0]), mane, 2.6)

    def over(h_, c, m):
        if mule:
            f.mark(f.cap(add(h_, (4, 6.6)), add(c, (-2, 6.4)), 1.4), look["muzzle"], m, 0)

    h_, c, _ = quad(f, s, feet, hip, sho, head, under=tail, over=over)
    # the mane, from the withers to the poll
    a, b = add(c, (2.4, -6.4) if pose != "rest" else (5.0, -4.6)), add(head, (-2.6, -2.4))
    if mule:
        f.paint(f.cap(add(a, (1.4, 0.4)), b, 0.9, 1.1), mane, 1.6)
    else:
        f.paint(f.path([add(a, (0.6, 1.0)), mix(a, b, 0.5), b], [1.0, 1.6, 1.4]), mane, 2)
        f.mark(f.cap(mix(a, b, 0.2), add(b, (-0.6, 3.0)), 1.3), mane)
    # head: long, heavy in the jaw; a mule's nose mealy pale
    ear_len = 9.4 if mule else 4.4
    r = 1.7 if mule else 1.4
    near = {"up": (-2.6, -ear_len), "back": (-6.4, -ear_len * 0.62), "flop": (-7.0, -ear_len * 0.24)}[ears]
    f.paint(leaf(f, add(head, (0.0, -1.8)), add(head, (1.0, -1.6 - ear_len)), r), look["coat"], 2, 1)
    tip = add(head, run if pose != "rest" else (3.2, 3.8))
    m = f.paint(f.join(f.ell(head, 3.6, 3.2), f.cap(add(head, (0.4, 0.4)), tip, 2.8, 2.0), k=1), look["coat"], 3.4)
    if mule:
        f.mark(f.ell(add(tip, (0.5, 0.5)), 2.3, 2.1), look["muzzle"], m, 1)
        f.mark(f.ell(add(head, (0.8, -0.6)), 1.7, 1.5), look["muzzle"], m)
    else:
        f.mark(f.cap(add(head, (2.4, -1.0)), add(tip, (0.8, -0.8)), 0.8), look["blaze"], m, 1)
    e = f.paint(leaf(f, add(head, (-1.6, -1.4)), add(head, near), r), look["coat"], 2, 0, True)
    f.shade(leaf(f, add(head, (-1.6, -2.4)), add(head, (near[0] * 0.85, near[1] * 0.85)), r * 0.45), -1, e)
    tack = ROPE_DARK if mule else LEATHER_DARK
    hx, hy = head
    f.stroke((hx + 2.4, hy + 0.2), (hx + 1.6, hy + 4.2), ROPE if mule else LEATHER)
    f.stroke((hx - 1.6, hy - 1.6), (hx - 1.0, hy + 2.6), ROPE if mule else LEATHER)
    f.stroke((hx - 0.4, hy + 2.8), (hx + 1.4, hy + 3.4), tack)
    eye(f, hx + 0.8, hy - 1.0)
    f.dot(tip[0] + 1.2, tip[1] - 0.2, NOSE)
    return f, h_, c, head


def mule(look: dict, pose: str, n: int = 0, load=True):
    f, hip, sho, _ = equine(look, pose, n, True)
    if load:
        _pack(f, look["load"], int(hip[1] + 19.0))
    return f.image()


def _pack(f, load, dy):
    bx, by = 21, -18 + dy
    # pad, britching, breast collar
    f.box(bx - 11, by - 7, 22, 2, "a84836", BASE)
    for a, b, c in (((bx - 11, by - 4), (bx - 15, by + 1), LEATHER), ((bx - 15, by + 1), (bx - 10, by + 4), LEATHER_DARK),
                    ((bx + 10, by - 4), (bx + 14, by + 1), LEATHER), ((bx + 14, by + 1), (bx + 10, by + 4), LEATHER_DARK)):
        f.stroke(a, b, c)
    top, h = by - 8, 13
    left, w = bx - 10, 20
    if load == "kyacks":
        # canvas pack bags, a darker tan than the tarp over them
        m = f.paint(_round_box(f, left, top, w, h, 2.0), "cfa968", 4, line=True)
        f.shade(f.cap((left + 3, top + 3.5), (left + w - 3, top + 3.5), 0.6), -1, m)
        for x in (left + 5, left + w - 6):
            f.mark(f.cap((x + 0.5, top + 3), (x + 0.5, top + 8), 0.55), LEATHER, m)
    elif load == "panniers":
        f.paint(_round_box(f, left, top, w, h, 0.6), WOOD, 1.0, line=True)
        for y in (top + 4, top + 8):
            f.box(left + 1, y, w - 2, 1, WOOD, DEEP)
        for x in (left + 1, left + w - 3):
            f.box(x, top, 2, h, WOOD, SHADE)
            f.box(x, top, 1, h, WOOD, LIGHT)
    elif load == "propane":
        # a gas bottle slung lengthwise each side, in a canvas sling
        f.paint(_round_box(f, left, top + 1, w, 6, 1.0), "c8bc98", 2, line=True)
        f.paint(f.cap((left + 5, by), (left + w - 6, by), 4.1), STEEL, 4, line=True)
        f.box(left + w - 3, by - 2, 3, 4, "4a4650")
        for x in (left + 5, left + w - 8):
            f.box(x, by - 4, 1, 9, ROPE_DARK, BASE)
    else:
        f.paint(f.ell((bx + 5.4, by - 2.0), 5.4, 5.4), "c04a40", 4.6, line=True)
        f.paint(f.ell((bx - 4.4, by - 2.0), 6.0, 5.6), "4f9076", 4.8, line=True)
        f.box(bx - 6, by - 6, 1, 9, "33604f", BASE)
    # the top pack, low and rounded under a tarp
    tarp = CANVAS if load != "duffels" else "8d7a4c"
    f.paint(f.ell((bx, top - 0.6), 10.0, 3.4), tarp, 3, line=True)
    # the lash rope: a diamond over the side load and the top pack
    bottom = by + 4
    pts = [(left, by - 2), (bx, top - 2), (left + w - 1, by - 2), (bx, bottom - 1)]
    for a, b in zip(pts, pts[1:] + pts[:1]):
        f.stroke(a, b, ROPE_DARK)


def _round_box(f, x, y, w, h, r):
    qx = abs(f.X - (x + w / 2)) - (w / 2 - r)
    qy = abs(f.Y - (y + h / 2)) - (h / 2 - r)
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r


def horse(pose: str, n: int = 0):
    f, hip, sho, head = equine(HORSE, pose, n, False)
    p = PACKER
    dy = int(round(hip[1] + 19.0))
    sx, sy = 21.0, -25.0 + dy
    # blanket, seat, cantle and horn
    f.paint(_round_box(f, sx - 8, sy + 0.4, 16, 5, 1.0), p["blanket"], 2, line=True)
    f.box(int(sx) - 8, int(sy) + 3, 16, 1, "f0e4c8", BASE)
    f.paint(f.path([(sx - 6.4, sy - 2.0), (sx - 4, sy + 0.6), (sx + 4, sy + 0.6), (sx + 6.2, sy - 1.6)], [1.3, 1.6, 1.6, 1.2]), LEATHER, 2, line=True)
    # the near leg: thigh along the saddle, chaps down the horse's side
    f.paint(f.path([(sx - 0.6, sy - 1.6), (sx + 4.4, sy + 1.6), (sx + 3.2, sy + 9.4)], [2.9, 2.7, 1.9]), p["chaps"], 3, line=True)
    f.paint(f.path([(sx + 3.0, sy + 10.6), (sx + 6.6, sy + 11.0)], [1.7, 1.3]), p["boot"], 2, line=True)
    f.box(int(sx) + 3, int(sy) + 13, 5, 1, STEEL, SHADE)
    # torso, the arm forward to the reins; it sways with the walk
    sway = 0
    if pose == "walk":
        sway = [0, 0, 1, 1, 0, 0, 1, 1][n]
    ty = sy - 2.4 + sway
    f.paint(f.path([(sx - 0.8, ty), (sx - 0.6, ty - 6.4)], [4.2, 4.0]), p["jacket"], 4, line=True)
    hand = (sx + 7.6, ty - 2.4)
    f.paint(f.path([(sx + 0.4, ty - 6.0), (sx + 3.2, ty - 2.2), hand], [2.1, 1.8, 1.4]), p["jacket"], 2.4, line=True)
    f.paint(f.ell(add(hand, (0.9, 0)), 1.4, 1.3), p["skin"], 1.4)
    # head: long in the jaw, an ear and a sideburn; a felt hat, brim curled
    hx, hy = sx + 0.4, ty - 11.6
    f.paint(f.cap((hx - 1.8, hy + 3.4), (hx + 1.8, hy + 3.8), 1.3), p["bandana"], 1.8)
    m = f.paint(f.join(f.ell((hx - 0.2, hy - 1.0), 3.7, 3.6), f.cap((hx + 0.4, hy), (hx + 1.4, hy + 1.8), 2.6, 1.7), k=1), p["skin"], 3, line=True)
    f.mark(f.join(f.ell((hx - 2.8, hy - 1.4), 1.7, 3.2), f.cap((hx - 1.0, hy - 3), (hx - 1.0, hy - 0.4), 0.7), k=0.2), p["hair"], m)
    f.shade(f.ell((hx + 1.4, hy + 2.6), 2.4, 1.1), -0.7, m)
    f.paint(_round_box(f, hx - 3.4, hy - 7.6, 6.8, 5.0, 1.8), p["hat"], 3, line=True)
    f.swell((hx, hy - 7.4), 1.6, 1.8, -1.0)
    f.box(int(hx) - 3, int(hy) - 4, 7, 1, p["band"], BASE)
    f.paint(f.path([(hx - 6.4, hy - 4.0), (hx - 4, hy - 2.8), (hx + 4.6, hy - 2.8), (hx + 6.8, hy - 3.8)], [0.8, 0.9, 0.9, 0.8]), p["hat"], 1.2, line=True)
    f.dot(hx + 2, hy - 0.4, PUPIL)
    f.dot(hx + 3.6, hy + 0.6, p["skin"])
    # the reins, and the lead rope dallied at the horn
    f.stroke(add(hand, (1.4, 0.4)), add(head, (1.4, 3.6)), LEATHER_DARK)
    f.dot(sx + 6, sy - 3, LEATHER_DARK)
    f.dot(sx + 7, sy - 3, LEATHER_DARK)
    f.dot(sx + 6, sy - 2, ROPE)
    return f.image()
