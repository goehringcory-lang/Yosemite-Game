"""The birds, side on and facing right: standing, pecking, looking up, and a
four-beat flight. Field marks come from looks.py; see pose.py for the kit."""
from __future__ import annotations

import math

from mammals import SMALL_FOOT, SMALL_H, SMALL_OX, SMALL_W
from pose import EYE, GLINT, PUPIL, Fig, add, mix

FLY = ["up", "out", "down", "in"]


def _fig():
    return Fig(SMALL_W, SMALL_H, SMALL_FOOT, SMALL_OX)


def _wing(f, look, at, rx, beat, far=False):
    """A wing at one point of the beat: raised, spread level (toward you),
    pushed down, and drawn in on the way back up."""
    L = rx * (1.75 if rx < 8 else 1.5)
    c = rx * 0.62
    x, y = at
    shape = {
        "up": [(c, 0.8), (c * 0.75, -L * 0.42), (-c * 0.75, -L * 1.02), (-c * 1.45, -L * 0.98), (-c * 1.6, -L * 0.45), (-c * 1.0, 1.2)],
        "out": [(c, -0.8), (c * 0.7, 2.4), (-c * 0.9, L * 0.44), (-c * 2.0, L * 0.4), (-c * 1.9, 0.6), (-c * 0.8, -1.2)],
        "down": [(c, -0.8), (c * 1.05, L * 0.4), (-c * 0.1, L * 0.92), (-c * 0.75, L * 0.86), (-c * 1.3, L * 0.34), (-c * 0.9, -1.0)],
        "in": [(c, -0.4), (c * 0.6, -L * 0.36), (-c * 0.5, -L * 0.42), (-c * 2.3, -L * 0.3), (-c * 1.6, 0.2), (-c * 0.7, 1.2)],
    }[beat]
    pts = [(x + p[0], y + p[1]) for p in shape]
    under = look.get("underwing") if (beat == "up") != far else None
    m = f.paint(f.poly(pts), under or look["wing"], 2.6, 1 if far else 0, None if far else True)
    # the long flight feathers darker, along the trailing edge and the tip
    tip = mix(pts[2], pts[3], 0.5)
    f.shade(f.join(f.ell(tip, c * 0.8, c * 0.7), f.cap(pts[3], pts[4], 0.9), k=0.6), -1, m)
    if far:
        return
    # the gaps between the flight feathers
    for t in (0.35, 0.7):
        a = mix(pts[3], pts[4], t)
        f.shade(f.cap(a, mix(a, pts[1], 0.42), 0.5), -1, m)
    mid = mix(mix(pts[1], pts[2], 0.45), mix(pts[3], pts[4], 0.45), 0.5)
    if look.get("patch"):
        f.mark(f.ell(mid, 1.5, 1.2), look["patch"], m, 1)
    if look.get("wing_bars"):
        a, b = mix(pts[1], pts[2], 0.2), mix(pts[4], pts[3], 0.2)
        f.mark(f.cap(a, b, 0.6), look["wing_bars"], m)
    if look.get("wing_spots"):
        f.speckle([mix(mid, p, 0.4) for p in pts[1:5:2]], look["wing_spots"])


def bird(look: dict, pose: str, n: int = 0):
    f = _fig()
    rx, ry = look["size"]
    flying = pose == "fly"
    bob = pose == "bob"
    legs = 1 if bob else look.get("legs", 2)
    big = look.get("big_head", False)
    rest = pose == "rest"
    if rest:
        legs = 0
    hr = 4.4 if big else min(max(rx * 0.6, 3.0), 4.2)
    cx = 19.0
    by = -(legs + ry - 0.2) if not flying else -(6.4 + ry) + (0.0, -1.0, -1.0, 0.0)[n]
    beat = FLY[n] if flying else ""
    c = (cx, by)
    # the tail
    tl, rise = look.get("tail_len", 1.0), look.get("tail_rise", 4.0) + (2.0 if bob else 0.0)
    if flying:
        rise *= 0.35
    if pose == "peck":
        rise += 2.0
    if rest:
        rise *= 0.15
    root = (cx - rx * 0.55, by + 0.2)
    tip = (root[0] - 8.4 * tl, root[1] - rise)
    wide = 1.7 if not flying else 2.3
    if flying and beat != "down":
        _wing(f, look, (cx + 1.0, by - ry * 0.45), rx * 0.92, "up" if beat != "in" else "in", True)
    m = f.paint(f.poly([(root[0] + 1, root[1] - 1.9), (tip[0], tip[1] - wide), (tip[0] - 0.4, tip[1] + wide * 0.7), (root[0] + 1, root[1] + 2.0)]),
                look["tail"], 2.0)
    if look.get("tail_edge"):
        f.mark(f.cap((tip[0] - 1, tip[1] + wide * 0.5), (root[0] - 1.0, root[1] + 1.6), 0.7), look["tail_edge"], m, 1)
    if look.get("wing_bars") and look["wing_bars"] != "f4e88a":
        for t in (0.3, 0.55, 0.8):
            p = mix(root, tip, t)
            f.speckle([p, add(p, (0, 1))], look["wing_bars"])
    # body and head, one egg
    if pose == "peck":
        head = (cx + rx * 0.98, by + 1.0)
    elif pose == "up":
        head = (cx + rx * 0.62, by - ry * 1.0 - 1.2)
    elif flying:
        head = (cx + rx * 0.98, by - ry * 0.62)
    elif rest:
        head = (cx + rx * 0.6, by - ry * 0.7)
    else:
        head = (cx + rx * 0.74, by - ry * 1.02)
    if bob:
        head = add(head, (0.4, 1.0))
    body = f.ell(c, rx, ry, 0 if flying or pose == "peck" else -8)
    m = f.paint(f.join(body, f.cap((cx + rx * 0.45, by - ry * 0.2), head, ry * 0.62, hr * 0.8), k=1.5), look["body"], ry)
    bs = look.get("breast_size", 0.6)
    f.mark(f.ell((cx + 1.9, by + ry * (1.0 - bs) * 0.9 + 0.2), rx * (bs + 0.08), ry * (bs + 0.08)), look["breast"], m)
    if look.get("flank"):
        f.mark(f.ell((cx - 0.5, by + ry * 0.5), rx * 0.62, ry * 0.42), look["flank"], m)
    if look.get("vent"):
        f.mark(f.ell((cx - rx * 0.45, by + ry * 0.75), rx * 0.45, ry * 0.36), look["vent"], m, 1)
    if look.get("hood"):
        f.mark(f.ell((cx + rx * 0.62, by - ry * 0.3), rx * 0.42, ry * 0.8), look["breast"] if look.get("face") else look["head"], m)
    if look.get("mantle"):
        f.mark(f.ell((cx + rx * 0.05, by - ry * 0.75), rx * 0.62, ry * 0.42), look["mantle"], m)
    # crests lie behind the head
    if look.get("crest"):
        col = look.get("crest_color", look["head"])
        low = pose == "peck" or flying
        f.paint(f.poly([add(head, (1.8, -hr * 0.7)), add(head, (-4.6, -3.6 if low else -6.2)), add(head, (-hr * 0.8, 0.4))]), col, 2.0)
        if big:
            f.paint(f.poly([add(head, (-1.0, -hr * 0.7)), add(head, (-6.2, -1.6)), add(head, (-hr * 0.8, 1.4))]), col, 2.0)
    hm = f.paint(f.ell(head, hr, hr * 0.92), look["head"], hr * 0.95)
    if look.get("face_blend"):
        f.mark(f.ell(add(head, (-1.4, 2.6)), 2.8, 1.6), look["face_blend"], hm)
    if look.get("crown"):
        f.mark(f.ell(add(head, (-1.4, -hr * 0.6)), hr * 0.85, hr * 0.5), look["crown"], hm)
    if look.get("face"):
        f.mark(f.ell(add(head, (1.0, 0.7)), hr * 0.72, hr * 0.62), look["face"], hm, 0)
    if look.get("throat"):
        f.mark(f.ell(add(head, (0.6, hr * 0.8)), 2.4, 1.0), look["throat"], None)
    if look.get("throat_patch"):
        f.mark(f.ell(add(head, (0.7, hr * 0.85)), 2.3, 2.0), look["throat_patch"], None)
        f.speckle([add(head, (-2, 1)), add(head, (-1.6, 2)), add(head, (-1.2, 3)), add(head, (-0.6, 4))], "f0ece0")
    if look.get("cap"):
        f.mark(f.ell(add(head, (0.0, -hr * 0.72)), hr * 0.8, hr * 0.5), look["cap"], hm)
    if look.get("crest_color"):
        f.mark(f.ell(add(head, (-0.6, -hr * 0.72)), hr * 0.9, hr * 0.55), look["crest_color"], hm)
    if look.get("neck_stripe"):
        f.mark(f.path([add(head, (2.6, 1.4)), add(head, (-0.4, 1.8)), add(head, (-1.8, 5.6))], [0.7, 0.8, 0.8]), look["neck_stripe"], None, 1)
    # markings on the body
    if not flying:
        if look.get("bars"):
            for i in range(3):
                x = cx - 2.6 + i * 2.8
                f.mark(f.cap((x, by + ry * 0.15), (x + 0.8, by + ry * 0.8), 0.6), look["bars"], m, 1)
        if look.get("spots"):
            f.speckle([(cx + x, by + y) for x, y in ((2, 1), (4, 2), (1, 3), (3.4, 3.6), (5, 0.4), (-1, 3.4))], look["spots"], [look["breast"], look["body"]])
        if look.get("bib") and pose != "peck":
            f.mark(f.cap(add(head, (-1.4, hr + 0.9)), add(head, (2.0, hr + 0.7)), 0.9), look["bib"], None, 0)
        if look.get("scaled"):
            f.speckle([(cx - 3 + i * 2, by + ry * 0.62 + i % 2) for i in range(5)], look["scaled"])
            f.speckle([(cx - 4 + i * 3, by + ry * 0.2) for i in range(3)], look["streaks"])
        # the folded wing: a leaf from the shoulder back over the tail
        sh, end = (cx + rx * 0.34, by - ry * 0.32), (cx - rx * 1.02, by + ry * 0.05 - (rise * 0.12))
        w = f.paint(f.join(f.cap(sh, mix(sh, end, 0.45), ry * 0.44, ry * 0.5), f.cap(mix(sh, end, 0.45), end, ry * 0.5, 0.5), k=0.8), look["wing"], 2.6)
        f.shade(f.cap(mix(sh, end, 0.55), end, 1.1, 0.5), -1, w)
        if look.get("patch"):
            f.mark(f.ell(mix(sh, end, 0.5), 1.5, 0.9), look["patch"], w, 1)
        if look.get("wing_bars"):
            if look["wing_bars"] == "f4e88a":
                for t in (0.22, 0.5):
                    p = mix(sh, end, t)
                    f.mark(f.cap(add(p, (0.4, -1.6)), add(p, (-0.4, 1.4)), 0.55), look["wing_bars"], w, 1)
            else:
                for t in (0.3, 0.5, 0.7):
                    p = mix(sh, end, t)
                    f.speckle([p, add(p, (0, 1))], look["wing_bars"])
        if look.get("wing_spots"):
            f.speckle([mix(sh, end, t) if i % 2 else add(mix(sh, end, t), (0, -1.6)) for i, t in enumerate((0.05, 0.25, 0.45, 0.65, 0.8))], look["wing_spots"])
        if look.get("back_bars"):
            f.speckle([add(mix(sh, end, t), (0, -1.4 if i % 2 else 0.6)) for i, t in enumerate((0.1, 0.25, 0.4, 0.55, 0.7, 0.85))], look["back_bars"])
        if look.get("mottle"):
            f.speckle([add(mix(sh, end, t), (0, (-1.6, 0.4, 1.8)[i % 3])) for i, t in enumerate((0, 0.12, 0.24, 0.36, 0.48, 0.6, 0.72, 0.84))], look["mottle"])
            f.speckle([(cx - 2 + i * 3, by + ry * 0.66) for i in range(3)], "eeeae0")
    else:
        _wing(f, look, (cx + 0.4, by - ry * 0.2), rx, beat)
    if look.get("collar"):
        # a kingfisher's white collar, and the band across its breast
        f.mark(f.cap(add(head, (-3.2, 3.2)), add(head, (1.4, 4.6)), 1.2), look["collar"], None, 1)
    if look.get("band") and pose != "peck":
        f.mark(f.cap((cx + rx * 0.3, by + 0.2), (cx + rx * 1.05, by - 0.2), 1.1), look["band"])
    if look.get("plume"):
        lean = (-5.0, -7.0) if flying else (-2.4, -8.0)
        for o in (-1.0, 0.8):
            f.stroke(add(head, (o, -hr)), add(head, (o + lean[0], -hr * 0.4 + lean[1])), look["plume"])
    if look.get("topknot"):
        f.paint(f.join(f.cap(add(head, (0, -hr * 0.7)), add(head, (0.8, -hr - 3.0)), 0.6), f.ell(add(head, (2.0, -hr - 3.2)), 1.7, 1.3), k=0.4), look["topknot"], 1.5)
    _face(f, look, head, hr, pose, big, rx)
    if not flying and not rest:
        leg = look.get("leg_color", "4a3a3c")
        for x, dx in ((cx - 1, 0), (cx + 2, 0)):
            for y in range(int(math.floor(by + ry * 0.92)), 0):
                if not f.seen(x, y):
                    f.dot(x, y, leg)
            f.dot(x + 1, -1, leg)
    return f.image()


def _face(f, look, head, hr, pose, big, rx):
    x, y = head
    ex, ey = x + 1.2, y - 0.9
    if look.get("brow"):
        f.dot(ex - 0.2, ey - 1.4, look["brow"])
        f.dot(ex + 1, ey - 0.6, look["brow"])
    if look.get("face_edge"):
        for a, b in ((-2, -1), (-1, -2), (0, -2), (1, -2), (2, -1), (-2, 0), (-2, 1), (-1, 2), (0, 3), (1, 3), (2, 3)):
            f.dot(x + a, y + b, look["face_edge"])
    if look.get("comb"):
        for i in range(3):
            f.dot(ex - 1 + i, ey - 1, look["comb"])
    if look.get("malar"):
        f.dot(x + 2, y + 1.2, look["malar"])
        f.dot(x + 1, y + 1.2, look["malar"])
        f.dot(x, y + 2.0, look["malar"])
    if pose == "rest":
        # dozing: the lid shut
        f.dot(ex, ey, "8d7a82")
        f.dot(ex - 1, ey, "5a4a52")
    elif look.get("cap"):
        f.dot(ex, ey, "f4f0d8")
        f.dot(ex + 1, ey, EYE)
    elif look.get("eye"):
        f.dot(ex, ey, look["eye"])
    elif pose == "bob" and not big:
        f.dot(ex, ey, GLINT)  # the dipper's white eyelid
    else:
        dark = sum(int(look["head"][i:i + 2], 16) for i in (0, 2, 4)) < 200
        f.dot(ex, ey, EYE)
        if (dark and not look.get("eye_ring")) or look.get("face_edge"):
            f.dot(ex - 1, ey, "a99a96" if look.get("face_edge") else "8d8a92")
        if look.get("eye_ring"):
            f.dot(ex, ey - 1, GLINT)
            f.dot(ex, ey + 1, GLINT)
    # the bill
    n = 6 if big else (4 if look.get("long_beak") else (2 if hr < 3.3 else 3))
    slope = {"peck": 0.5, "up": -0.5}.get(pose, 0.0)
    bx = int(math.floor(x + hr))
    for i in range(n):
        f.dot(bx + i, y + 0.1 + i * slope, look["beak"])
        if i < n - 1:
            f.dot(bx + i, y + 1.1 + i * slope, _lighter(look["beak"]))


def _lighter(c):
    return "".join("%02x" % min(255, int(int(c[i:i + 2], 16) * 0.8 + 52)) for i in (0, 2, 4))


def cling(look: dict, drumming: bool):
    """A woodpecker on a trunk (just off the right of the bird): upright,
    braced on its stiff tail; or the head thrown forward into the bark."""
    f = _fig()
    rx, ry = look["size"][1] * 0.92, look["size"][0] * 1.02
    c = (20.0, -12.6)
    f.paint(f.poly([(c[0] - 1.8, c[1] + ry - 2.4), (c[0] + 2.4, c[1] + ry - 2.4), (c[0] + 5.4, c[1] + ry + 5.0), (c[0] + 3.4, c[1] + ry + 5.2)]), look["tail"], 2)
    head = (c[0] + 0.8, c[1] - ry - 1.2) if not drumming else (c[0] + 2.8, c[1] - ry - 0.4)
    m = f.paint(f.join(f.ell(c, rx, ry, -8), f.cap(c, head, rx * 0.7, 2.8), k=1.4), look["body"], 4)
    f.mark(f.ell((c[0] + 2.0, c[1] + 0.8), rx * 0.62, ry * 0.7), look["breast"], m)
    w = f.paint(f.join(f.cap((c[0] - 0.4, c[1] - ry * 0.4), (c[0] - 1.0, c[1] + ry * 0.3), rx * 0.52), f.cap((c[0] - 1.0, c[1] + ry * 0.3), (c[0] + 1.2, c[1] + ry + 1.0), rx * 0.5, 0.6), k=0.8), look["wing"], 2.6)
    f.shade(f.cap((c[0] - 0.4, c[1] + ry * 0.6), (c[0] + 1.2, c[1] + ry + 1.0), 1.2, 0.6), -1, w)
    if look.get("patch"):
        f.mark(f.ell((c[0] - 1.0, c[1] + ry * 0.35), 1.0, 1.7), look["patch"], w, 1)
    if look.get("crest_color"):
        f.paint(f.poly([add(head, (2.2, -2.2)), add(head, (-4.8, -5.2)), add(head, (-3.0, 0.2))]), look["crest_color"], 2)
    hm = f.paint(f.ell(head, 3.9, 3.6), look["head"], 3.6)
    if look.get("face"):
        f.mark(f.ell(add(head, (1.2, 0.8)), 2.6, 2.1), look["face"], hm)
    if look.get("throat"):
        f.mark(f.ell(add(head, (0.8, 2.8)), 2.2, 0.9), look["throat"])
    if look.get("cap"):
        f.mark(f.ell(add(head, (-0.2, -2.6)), 3.0, 1.8), look["cap"], hm)
    if look.get("crown"):
        f.mark(f.ell(add(head, (-1.6, -2.0)), 2.6, 1.7), look["crown"], hm)
    if look.get("crest_color"):
        f.mark(f.ell(add(head, (-0.2, -2.6)), 3.4, 1.8), look["crest_color"], hm)
    if look.get("neck_stripe"):
        f.mark(f.path([add(head, (2.6, 1.4)), add(head, (0, 1.8)), add(head, (0, 5.4))], [0.7, 0.8, 0.8]), look["neck_stripe"], None, 1)
    x, y = head
    if look.get("malar"):
        f.dot(x + 2, y + 1.2, look["malar"])
        f.dot(x + 1, y + 1.2, look["malar"])
    if look.get("cap"):
        f.dot(x + 1.2, y - 0.9, "f4f0d8")
        f.dot(x + 2.2, y - 0.9, EYE)
    else:
        f.dot(x + 1.2, y - 0.9, EYE)
        if look.get("crest_color"):
            f.dot(x + 0.2, y - 0.9, "d8d4b0")
    for i in range(3):
        f.dot(math.floor(x + 3.9) + i, y + 0.2, look["beak"])
    for y in (0, 3):
        f.dot(c[0] + rx + 0.6, c[1] + y, "4a3a3c")
        f.dot(c[0] + rx + 1.6, c[1] + y, "4a3a3c")
    return f.image()


# ------------------------------------------------------------ peregrine

def falcon(pose: str):
    """From above as it flies: gliding, beating, stooping; or perched."""
    f = _fig()
    back, wing, tips, helmet = "667a92", "566a82", "2f3646", "2a2c38"
    cy = -15.0
    if pose in ("glide", "up", "down"):
        span, sweep = {"glide": (14.4, 9.0), "up": (9.4, 4.0), "down": (12.4, 6.4)}[pose]
        for sd in (-1, 1):
            tip = (21.4 - sweep, cy + sd * span)
            m = f.paint(f.poly([(25.0, cy + sd * 0.8), (24.0, cy + sd * span * 0.5), (tip[0] + 1.4, tip[1]), (tip[0] - 1.4, tip[1] - sd * 0.6),
                                (18.4, cy + sd * span * 0.46), (16.4, cy + sd * 0.8)]), wing, 2.4)
            f.mark(f.cap(tip, (21.0, cy + sd * span * 0.62), 1.3), tips, m)
            f.speckle([(19.6, cy + sd * span * 0.34), (21, cy + sd * span * 0.42)], "7f93aa")
        m = f.paint(f.poly([(15, cy - 1.8), (6.4, cy - 2.6), (5.6, cy), (6.4, cy + 2.6), (15, cy + 1.8)]), back, 2.4)
        for x in (8, 10, 12):
            f.mark(f.cap((x, cy - 3), (x, cy + 3), 0.4), tips, m)
        f.paint(f.ell((19.6, cy), 6.6, 2.9), back, 3)
        f.paint(f.ell((26.6, cy), 2.9, 2.5), helmet, 2.6)
        f.dot(27, cy - 1.6, "f0cc48")
        f.dot(27, cy + 1.4, "f0cc48")
        f.dot(29, cy, "f0cc48")
        f.dot(30, cy, PUPIL)
        return f.image()
    if pose == "stoop":
        for sd, dim in ((1, 1), (-1, 0)):
            f.paint(f.poly([(25.4, cy + sd * 1.6), (12, cy + sd * 4.2), (7.4, cy + sd * 2.8), (20, cy)]), wing, 2.2, dim)
        f.paint(f.poly([(13, cy - 1), (5.4, cy - 1.4), (5.4, cy + 1.4), (13, cy + 1)]), back, 2, 1)
        f.paint(f.ell((19.2, cy), 7.2, 2.5), back, 2.6)
        f.paint(f.ell((27.0, cy), 2.7, 2.3), helmet, 2.4)
        f.dot(27, cy - 1.4, "f0cc48")
        f.dot(29, cy, "f0cc48")
        return f.image()
    f.paint(f.poly([(17, -8), (15, 0), (19, 0), (21, -8)]), back, 2, 1)
    m = f.paint(f.ell((19.4, -10.0), 5.2, 7.6, 8), back, 5)
    b = f.mark(f.ell((21.8, -9.0), 3.0, 6.0, 6), "f0eadc", m)
    for i in range(4):
        f.speckle([(21, -12 + i * 2.2), (22, -11 + i * 2.2), (23, -12 + i * 2.2)], "8f8c98", ["f0eadc"])
    hm = f.paint(f.ell((20.4, -18.8), 4.0, 3.7), helmet, 3.6)
    f.mark(f.ell((21.8, -17.0), 1.8, 1.7), "f4efe6", hm)
    f.speckle([(21, -17.4), (21, -16.4)], helmet)
    f.dot(21, -20, "f0cc48")
    f.dot(22, -20, EYE)
    f.dot(24, -19, "f0cc48")
    f.dot(25, -18, PUPIL)
    f.dot(24, -18, "5c6470")
    for x in (19, 20, 22, 23):
        f.dot(x, -1, "f0cc48")
    return f.image()


# ------------------------------------------------------------ owls

GRAY = {"coat": "8b8880", "dark": "5d5a55", "disk": "cbc7bd", "pale": "dedad0"}


def _owl_face(f, at, r, turned=False):
    m = f.paint(f.ell(at, r + 0.7, r), GRAY["coat"], 4, line=True)
    f.mark(f.ell(add(at, (0, 0.4)), r - 0.4, r - 1.0), GRAY["disk"], m)
    for a in range(0, 360, 30):
        # the rings of a great gray's face
        f.speckle([(at[0] + math.cos(math.radians(a)) * (r - 1.8) - 0.5, at[1] + 0.4 + math.sin(math.radians(a)) * (r - 2.3) - 0.5)], "a3a096", [GRAY["disk"]])
    x, y = at
    if turned:
        f.dot(x + 1, y - 1, "f0d840")
        f.dot(x + 2, y - 1, EYE)
        f.dot(x + 4, y + 1, "ecd878")
        f.dot(x + 4, y + 2, "ecd878")
    else:
        for a, b in ((-3, -2), (2, 1)):
            f.dot(x + a, y - 1, "f0d840")
            f.dot(x + b, y - 1, EYE)
            f.dot(x + a, y, "c8a838")
            f.dot(x + b, y, "f0d840")
        f.dot(x - 1, y + 1, "ecd878")
        f.dot(x, y + 1, "ecd878")
        f.dot(x - 1, y + 2, "ecd878")
        f.dot(x, y + 2, "ecd878")
    for a in (-3, -2, 1, 2):
        f.dot(x + a, y + r - 0.4, "f8f6f0")  # the white bow tie
    f.dot(x - 1, y + r - 0.4, PUPIL)
    f.dot(x, y + r - 0.4, PUPIL)


def great_gray(pose: str, n: int = 0):
    f = _fig()
    streaks = [(-4, -9), (-2, -7), (0, -10), (2, -8), (4, -9), (-3, -4), (0, -5), (3, -4), (-1, -2), (1.5, -2), (-5, -6), (5, -6)]
    if pose in ("sit", "listen", "blink", "plunge"):
        if pose == "plunge":
            for sd in (-1, 1):
                m = f.paint(f.poly([(20 + sd * 3, -17), (20 + sd * 11, -27), (20 + sd * 18, -26), (20 + sd * 18.6, -20), (20 + sd * 13, -12.6), (20 + sd * 4, -9)]), GRAY["coat"], 3.5)
                for k in range(3):
                    a = (20 + sd * (17.6 - k * 2.4), -20.5 + k * 3.2)
                    f.mark(f.cap(a, (a[0] - sd * 3.4, a[1] - 4), 0.7), GRAY["dark"], m)
        m = f.paint(f.join(f.ell((20, -11.0), 7.2, 7.4), f.ell((20, -5.0), 5.2, 4.8), k=2), GRAY["coat"], 6)
        f.mark(f.ell((20, -7.0), 4.6, 6.0), GRAY["pale"], m)
        for x, y in streaks:
            f.speckle([(20 + x, y - 1), (20 + x, y)], GRAY["dark"])
        for x in (17, 18, 21, 22):
            f.dot(x, -1, "4a3c3a")
        at = {"sit": (20, -18.8), "blink": (20, -18.8), "listen": (21, -18.2), "plunge": (20, -16.6)}[pose]
        _owl_face(f, at, 6.8, pose == "listen")
        if pose == "blink":
            for x in (17, 18, 21, 22):
                f.dot(x, at[1] - 1, GRAY["dark"])
                f.dot(x, at[1], "a3a096")
        return f.image()
    # on the wing, side on: great broad wings, slow deep beats
    c = (18.0, -14.0 + (0, 1, 0, -1)[n])
    L = 15.0
    wing = {
        0: [(5, 1), (4.2, -8), (-1.6, -L), (-7.4, -L + 0.4), (-9.0, -6), (-6, 1)],
        1: [(5.4, 0), (5.0, 4.6), (-2.6, 9.4), (-12.4, 8.4), (-12.0, 2.0), (-5.4, -1.2)],
        2: [(5, -1), (5.6, 6.4), (0.6, L - 1.6), (-5.2, L - 1.8), (-7.6, 5), (-5.6, -1)],
        3: [(5, 1), (4.0, -5.4), (-4.0, -9.6), (-12.4, -8.2), (-10.4, -2.0), (-5.6, 1)],
    }[n]
    if n != 2:
        far = [(p[0] * 0.86 + 1.6, -abs(p[1]) * 0.8 if n == 1 else p[1] * 0.9) for p in wing]
        f.paint(f.poly([add(c, p) for p in far]), GRAY["coat"], 3, 1)
    f.paint(f.poly([add(c, (-5, -2.4)), add(c, (-14, -3.0)), add(c, (-14.6, 1.6)), add(c, (-5, 2.2))]), GRAY["coat"], 2.6)
    f.speckle([add(c, p) for p in ((-9, -2), (-9, -1), (-9, 0), (-12, -2), (-12, -1), (-12, 0))], GRAY["dark"])
    m = f.paint(f.join(f.ell(c, 8.2, 4.6), f.ell(add(c, (7.6, -1.2)), 5.2, 5.2), k=2), GRAY["coat"], 4.6)
    f.mark(f.ell(add(c, (0, 3.0)), 6.4, 1.8), GRAY["pale"], m)
    f.speckle([add(c, p) for p in ((-3, 2.2), (0, 2.6), (3, 2.2), (-5, 0))], GRAY["dark"])
    hc = add(c, (8.4, -1.2))
    f.mark(f.ell(add(hc, (1.2, 0.4)), 3.7, 4.0), GRAY["disk"], m)
    f.speckle([add(hc, (-2.4, -2)), add(hc, (-2.8, 0)), add(hc, (-2.2, 2.4))], GRAY["dark"])
    f.dot(hc[0] + 2, hc[1] - 1, "f0d840")
    f.dot(hc[0] + 3, hc[1] - 1, EYE)
    f.dot(hc[0] + 4, hc[1] + 1, "ecd878")
    f.dot(hc[0] + 1, hc[1] + 3.6, "f8f6f0")
    f.dot(hc[0] + 2, hc[1] + 3.6, "f8f6f0")
    pts = [add(c, p) for p in wing]
    m = f.paint(f.poly(pts), GRAY["coat"], 3.2, 0, True)
    for t in (0.2, 0.5, 0.8):
        a = mix(pts[2], pts[3], t)
        f.mark(f.cap(a, mix(a, mix(pts[0], pts[5], 0.5), 0.3), 0.7), GRAY["dark"], m)
    f.mark(f.cap(mix(pts[1], pts[2], 0.3), mix(pts[4], pts[3], 0.3), 0.7), GRAY["pale"], m)
    return f.image()


def horned_owl():
    f = _fig()
    brown, dark, pale = "94704c", "5a4030", "d0ac7c"
    for sd in (-1, 1):
        f.paint(f.poly([(20 + sd * 1.4, -21), (20 + sd * 4.8, -19), (20 + sd * 5.0, -26.6)]), brown, 2)
    m = f.paint(f.ell((20, -9.6), 6.8, 9.0), brown, 6)
    f.mark(f.ell((20, -7.4), 4.6, 6.4), pale, m)
    for r in range(4):
        for x in (-3, -1, 1, 3):
            f.speckle([(20 + x + (r % 2), -10.5 + r * 2.6)], dark)
    f.speckle([(14.6, -12), (15, -8), (24.6, -12), (24.4, -8), (14.8, -5)], dark)
    m = f.paint(f.ell((20, -19), 6.0, 5.0), brown, 4.6, line=True)
    f.mark(f.ell((20, -18.6), 4.6, 3.7), "d89a58", m)
    f.mark(f.cap((16.6, -13.8), (23.4, -13.8), 1.1), "f4eee2", None, 1)
    for a, b in ((17, 18), (22, 21)):
        f.dot(a, -20, "f4b83a")
        f.dot(b, -20, EYE)
        f.dot(a, -19, "f4b83a")
        f.dot(b, -19, PUPIL)
        f.dot(a, -21, dark)
        f.dot(b, -21, dark)
    f.dot(19, -18, "4a3c3a")
    f.dot(20, -18, "4a3c3a")
    f.dot(19, -17, "4a3c3a")
    f.dot(20, -17, "4a3c3a")
    for x in (17, 18, 21, 22):
        f.dot(x, -1, "4a3c3a")
    return f.image()


## A mountain chickadee: a black cap and bib round white cheeks.
CHICKADEE = {"body": "9a9ca4", "head": "26242c", "breast": "ece8dc", "wing": "787a84", "tail": "6e7078", "beak": "2e2a30", "size": [5.6, 4.2],
             "face": "f6f3ec", "tail_len": 0.9, "tail_rise": 1.0}


def chickadee():
    return bird(CHICKADEE, "stand")
