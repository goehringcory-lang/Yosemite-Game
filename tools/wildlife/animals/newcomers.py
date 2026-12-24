"""The ducks, the heron, the hummingbird and the raccoon, facing right. See
pose.py for the kit."""
from __future__ import annotations

import birds
from mammals import SMALL_FOOT, SMALL_H, SMALL_OX, SMALL_W, WALK_FRAMES, _lying, eye, quad
from pose import EYE, NOSE, PUPIL, STILL, Fig, add, gait, mix


def _fig():
    return Fig(SMALL_W, SMALL_H, SMALL_FOOT, SMALL_OX)


# ------------------------------------------------------------ ducks

## Drakes, in their breeding dress.
DUCKS = {
    # common merganser: dark green head, a thin red bill, a white body with a
    # black back
    "common_merganser": {"body": "ece8dc", "head": "1e4a3a", "breast": "f2eee0", "back": "26262c", "tail": "80848c", "bill": "d8402c", "long_bill": 5, "wing": "30303a", "patch": "f4f2ea", "legs": "e0502c"},
    # mallard: green head, white collar, chestnut breast, gray body, a
    # yellow bill and the curled black tail
    "mallard": {"body": "b4b2ac", "head": "1f6a48", "breast": "7a3c2c", "back": "7a6a58", "tail": "eeeae0", "bill": "e8c030", "long_bill": 4, "collar": "f4f2ea", "curl": "26222a", "wing": "8a8078", "patch": "4a5ac8", "legs": "e8802c"},
}


def duck_fly_look(d: dict) -> dict:
    """The same bird for birds.bird's flight."""
    return {"body": d["body"], "head": d["head"], "breast": d["breast"], "wing": d["wing"], "tail": d["tail"], "beak": d["bill"],
            "size": [8.4, 5.2], "long_beak": True, "patch": d["patch"], "tail_len": 0.6, "tail_rise": 1.0, "legs": 1,
            "leg_color": d["legs"]}


def duck(d: dict, pose: str, n: int = 0):
    """On the water (the hull cut off at the waterline): "float" (n bobs the
    head), "dab" (head under) and "doze" (bill in its back feathers)."""
    f = _fig()
    cx, y = 18.0, -5.0
    if pose == "dab":
        # tipped up, tail to the sky
        m = f.paint(f.join(f.ell((cx + 1, y - 1), 6.4, 5.6, 40), f.cap((cx - 1, y - 3), (cx - 6.0, y - 8.6), 3.2, 0.8), k=1.5), d["body"], 4.6)
        f.mark(f.ell((cx - 4.0, y - 6.0), 3.2, 3.4), d["back"], m)
        f.mark(f.ell((cx + 4.0, y + 1.0), 4.0, 3.0), d["breast"], m)
        if d.get("curl"):
            f.stroke((cx - 6.0, y - 9.0), (cx - 4.8, y - 10.4), d["curl"])
    else:
        m = f.paint(f.join(f.ell((cx, y), 9.6, 4.8), f.cap((cx - 6, y - 1), (cx - 12.0, y - 3.4), 2.6, 0.7), k=2), d["body"], 4.6)
        f.mark(f.ell((cx - 2.0, y - 4.0), 8.6, 2.6), d["back"], m)
        f.mark(f.ell((cx + 7.6, y + 0.4), 3.8, 4.2), d["breast"], m)
        f.mark(f.ell((cx - 11.0, y - 2.8), 2.6, 1.8), d["tail"], m)
        w = f.paint(f.join(f.cap((cx + 3.0, y - 2.4), (cx - 3.0, y - 2.4), 2.4, 2.0), f.cap((cx - 3.0, y - 2.4), (cx - 9.0, y - 2.8), 2.0, 0.4), k=0.8), d["wing"], 2.4)
        f.mark(f.ell((cx - 1.4, y - 1.8), 2.0, 1.0), d["patch"], w, 1)
        if d.get("curl"):
            f.stroke((cx - 11.4, y - 4.0), (cx - 10.2, y - 5.6), d["curl"])
        if pose == "doze":
            head = (cx + 3.0, y - 5.4)
            f.paint(f.ell(head, 3.8, 3.2), d["head"], 3.0, 0, True)
            f.dot(head[0] - 3.6, head[1] + 0.6, d["bill"])
            f.dot(head[0] - 4.6, head[1] + 1.0, d["bill"])
            f.dot(head[0] - 0.4, head[1] - 0.6, "8d7a82")
        else:
            head = (cx + 9.4, y - 8.4 + n * 0.8)
            h = f.paint(f.join(f.ell(head, 3.6, 3.2), f.cap((cx + 7.0, y - 2.0), head, 2.3, 2.2), k=1), d["head"], 3.4, 0, True)
            if d.get("collar"):
                f.mark(f.cap((cx + 5.6, y - 3.4), (cx + 10.0, y - 4.2), 0.7), d["collar"], h, 1)
            f.dot(head[0] + 1.0, head[1] - 0.8, EYE)
            for i in range(d["long_bill"]):
                f.dot(head[0] + 3.6 + i, head[1] + 0.4, d["bill"])
                if i < d["long_bill"] - 2:
                    f.dot(head[0] + 3.6 + i, head[1] + 1.4, d["bill"])
    img = f.image()
    # nothing below the waterline
    img[f.foot - 2:, :, :] = 0
    return img


# ------------------------------------------------------------ great blue heron

HERON = {"body": "7c8ea4", "neck": "a8a4ae", "wing": "66788e", "dark": "2a2e3a", "pale": "f2f0e8", "bill": "e0b040", "legs": "6e5c36", "thigh": "a85a3a"}


def heron(pose: str, n: int = 0):
    """Tall and slate blue: "stand", "strike", "step", "look" (neck up),
    "rest" (hunched) and "fly" (neck folded, legs trailing)."""
    f = _fig()
    h = HERON
    if pose == "fly":
        c = (19.0, -15.0)
        beat = [-9.0, -1.0, 7.0, -2.0][n]
        f.paint(f.poly([add(c, (4, -1)), add(c, (-1, beat - 1.0 if beat < 0 else beat)), add(c, (-9, beat * 1.05)), add(c, (-6, 0))]), h["wing"], 2.4, 1)
        f.stroke(add(c, (-6, 1.0)), add(c, (-18, 2.6)), h["legs"])
        f.stroke(add(c, (-6, 2.0)), add(c, (-18, 3.6)), h["legs"])
        f.paint(f.join(f.ell(c, 7.4, 3.2), f.cap(add(c, (-5, 0)), add(c, (-9, 0.4)), 1.8, 0.6), k=1.5), h["body"], 3)
        f.paint(f.path([add(c, (5, -0.4)), add(c, (10.0, 1.2)), add(c, (10.4, -3.0))], [2.0, 2.0, 1.4]), h["neck"], 2, 0, True)
        head = add(c, (11.6, -3.8))
        _heron_head(f, head)
        pts = [add(c, (5, -1.6)), add(c, (2, beat)), add(c, (-7, beat * 1.15)), add(c, (-4.6, 0.6))]
        m = f.paint(f.poly(pts), h["wing"], 2.6, 0, True)
        f.mark(f.cap(mix(pts[1], pts[2], 0.3), pts[2], 2.0), h["dark"], m)
        return f.image()
    lift = 2.4 if pose == "step" else 0.0
    low = 3.0 if pose == "rest" else 0.0
    body = (17.0, -13.4 + low * 0.6)
    for x, up, dim in ((18.6, lift, 1), (16.2, 0.0, 0)):
        knee = (x - 1.6 - up, -5.6 - up * 0.6 + low * 0.4)
        f.paint(f.cap((x, body[1] + 2.0), knee, 0.9, 0.6), h["thigh"], 1.0, dim)
        f.stroke(knee, (x + up * 0.6, -1.0 - up), h["legs"])
        f.stroke((x + up * 0.6, -1.0 - up), (x + up * 0.6 + 2.0, -1.0 - up), h["legs"])
    m = f.paint(f.join(f.ell(body, 6.8, 4.2, -18), f.cap(add(body, (-4, 1.0)), add(body, (-10.0, 5.0 - low)), 2.4, 0.5), k=1.8), h["body"], 3.8)
    w = f.paint(f.join(f.cap(add(body, (3.0, -2.0)), add(body, (-3.0, 0.4)), 2.8, 2.4), f.cap(add(body, (-3.0, 0.4)), add(body, (-9.4, 4.4 - low)), 2.2, 0.4), k=1), h["wing"], 2.6)
    f.shade(f.cap(add(body, (-4.0, 1.6)), add(body, (-9.4, 4.4 - low)), 1.0), -1, w)
    f.mark(f.ell(add(body, (4.2, -0.8)), 1.3, 1.3), h["dark"], None)
    base = add(body, (4.6, -2.4))
    way = {"stand": [base, add(base, (4.0, -4.0)), add(base, (1.6, -9.0))],
           "step": [base, add(base, (4.4, -3.6)), add(base, (2.8, -8.6))],
           "look": [base, add(base, (2.0, -5.6)), add(base, (2.0, -11.0))],
           "rest": [base, add(base, (1.4, -1.6)), add(base, (0.6, -3.4))],
           "strike": [base, add(base, (6.0, 1.0)), add(base, (10.4, 7.6))]}[pose]
    n_ = f.paint(f.path(way, [2.2, 1.4, 1.2]), h["neck"], 1.8, 0, True)
    for i, t in enumerate((0.3, 0.6, 0.9)):
        f.speckle([add(mix(way[0], way[1], t), (1, 0))], h["dark"])
    head = add(way[2], (1.0, -0.8)) if pose != "strike" else add(way[2], (0.8, 0.6))
    _heron_head(f, head, down=pose == "strike", shut=pose == "rest")
    return f.image()


def _heron_head(f, head, down=False, shut=False):
    h = HERON
    m = f.paint(f.ell(head, 2.5, 2.0), h["pale"], 2.0, 0, True)
    f.mark(f.cap(add(head, (-2.4, -1.6)), add(head, (1.6, -1.2)), 0.8), h["dark"], m)
    f.stroke(add(head, (-1.6, -1.6)), add(head, (-6.0, -1.0)), h["dark"])  # the plume
    for i in range(7):
        x, y = head[0] + 2.4 + i * (0.6 if down else 1.0), head[1] + 0.2 + i * (0.8 if down else 0.0)
        f.dot(x, y, h["bill"])
        if i < 4:
            f.dot(x, y + 1, h["bill"])
    f.dot(head[0] + 0.6, head[1] - 0.4, "8d7a82" if shut else EYE)
    if not shut:
        f.dot(head[0] + 1.6, head[1] - 0.4, "f0d040")


# ------------------------------------------------------------ calliope hummingbird

def hummingbird(pose: str, n: int = 0):
    """The smallest bird on the continent: green back, pale front, and the
    male's streaked magenta throat. "perch", "hover" (its wings a blur) and
    "rest"."""
    f = _fig()
    green, pale, gorget, dark = "4a8a4c", "e8e2d2", "c83a8c", "2e2a34"
    c = (19.0, -10.0) if pose == "hover" else (19.0, -5.0)
    wm = None
    if pose == "hover":
        tip = [(-5.0, -7.0), (-7.0, -1.6), (-5.6, 4.0), (-7.0, -1.6)][n]
        wm = f.paint(f.poly([add(c, (1.0, -1.6)), add(c, tip), add(c, (tip[0] + 3.6, tip[1] + (1.6 if tip[1] < 0 else -1.6))), add(c, (-1.0, 0.0))]), "c4ccd4", 1.0)
    f.paint(f.poly([add(c, (-2.6, 0.4)), add(c, (-7.4, 2.4)), add(c, (-6.4, 4.0)), add(c, (-2.0, 2.0))]), dark, 1.0)
    tilt = -34 if pose == "hover" else -16
    m = f.paint(f.join(f.ell(c, 3.6, 2.6, tilt), f.ell(add(c, (3.0, -2.6)), 2.4, 2.2), k=1.0), green, 2.6, 0, True)
    f.mark(f.ell(add(c, (1.2, 1.4)), 2.8, 2.0, tilt), pale, m, 0)
    f.mark(f.ell(add(c, (3.8, -0.9)), 1.8, 1.3), gorget, m, 0)
    head = add(c, (3.0, -2.6))
    f.dot(head[0] + 0.6, head[1] - 0.6, "8d7a82" if pose == "rest" else EYE)
    for i in range(5):
        f.dot(head[0] + 2.4 + i, head[1] - 0.2 + i * 0.15, dark)
    if pose != "hover":
        f.paint(f.cap(add(c, (1.0, -0.6)), add(c, (-5.0, 1.6)), 1.3, 0.4), "3a5a3e", 1.2, 0, True)
        f.stroke(add(c, (0, 2.6)), add(c, (0, 4.6)), dark)
    img = f.image()
    if wm is not None:
        blur = f.whole(wm) & (img[..., 2].astype(int) > 160)
        img[blur, 3] = 170
    return img


# ------------------------------------------------------------ raccoon

RACCOON = {"coat": "8a8488", "legs": "55505a", "pale": "e6e0d6", "mask": "2a2228", "saddle": "6a646c",
           "hip": (13.0, -10.6), "sho": (23.0, -9.4), "rr": 5.0, "rb": 4.6, "rs": 3.9, "sag": 0.4, "round": 4.8,
           "neck": (3.4, 3.0), "neck_at": (0.8, -0.6), "head": (29.6, -11.4), "toe": 1.2,
           "hind": {"at": (-0.8, 1.6), "len": (4.4, 4.6), "bend": -1, "r": (2.8, 1.4, 1.2)},
           "fore": {"at": (0.8, 1.4), "len": (4.0, 4.2), "bend": -1, "r": (2.2, 1.3, 1.1)},
           "far": (2.0, -1.0)}


def _coon_head(f, s, head, front=False):
    coat = s["coat"]
    if front:
        for sd in (-1, 1):
            e = f.paint(f.ell(add(head, (sd * 3.2, -3.2)), 1.7, 1.8), coat, 2)
            f.mark(f.ell(add(head, (sd * 3.2, -3.0)), 0.8, 0.9), s["pale"], e)
        m = f.paint(f.join(f.ell(head, 4.4, 3.6), f.ell(add(head, (0, 2.6)), 2.2, 1.8), k=1), coat, 3.6, line=True)
        f.mark(f.cap(add(head, (-3.0, -0.2)), add(head, (3.0, -0.2)), 1.3), s["mask"], m)
        f.mark(f.cap(add(head, (-3.0, -2.2)), add(head, (3.0, -2.2)), 0.6), s["pale"], m, 1)
        f.mark(f.ell(add(head, (0, 2.6)), 2.0, 1.7), s["pale"], m, 1)
        f.mark(f.cap(add(head, (0, -2.6)), add(head, (0, 0.6)), 0.6), s["mask"], m)
        for x in (-3, 2):
            f.dot(head[0] + x, head[1] - 0.6, EYE)
        f.dot(head[0] - 1, head[1] + 2.4, NOSE)
        f.dot(head[0], head[1] + 2.4, NOSE)
        return
    f.paint(f.ell(add(head, (0.8, -3.6)), 1.6, 1.7), coat, 2, 1)
    m = f.paint(f.join(f.ell(head, 3.9, 3.4), f.cap(head, add(head, (4.6, 1.6)), 2.2, 0.9), k=1.2), coat, 3.2)
    f.mark(f.cap(add(head, (-2.0, 0.6)), add(head, (2.6, -0.2)), 1.3), s["mask"], m)
    f.mark(f.cap(add(head, (-1.0, -2.0)), add(head, (2.8, -1.8)), 0.6), s["pale"], m, 1)
    f.mark(f.cap(add(head, (2.0, 2.2)), add(head, (4.8, 2.0)), 0.9), s["pale"], m, 1)
    e = f.paint(f.ell(add(head, (-1.8, -3.0)), 1.8, 1.9), coat, 2, 0, True)
    f.mark(f.ell(add(head, (-1.6, -2.8)), 0.8, 0.9), s["pale"], e)
    eye(f, head[0] + 1.4, head[1] - 0.6, False)
    f.dot(head[0] + 5.4, head[1] + 1.2, NOSE)


def _ringed_tail(f, s, way):
    m = f.paint(f.path(way, [1.9, 2.3, 2.2, 1.4]), "c4bcb0", 2.6, 0, True)
    for i, t in ((0, 0.8), (1, 0.6), (2, 0.4), (2, 1.0)):
        p = mix(way[i], way[i + 1], t)
        f.mark(f.ell(p, 1.1, 3.2, -15), s["mask"], m)


def raccoon(pose: str, n: int = 0):
    """Humped, masked, ringed tail; it washes its food at the water."""
    f = _fig()
    s = RACCOON
    feet, hip, sho, head, front = STILL, (0, 0), (0, 0), s["head"], False
    tail = [(-3.0, 0.0), (-6.4, 0.8), (-9.0, 2.6), (-10.4, 4.6)]
    if pose == "walk":
        feet = gait(n, WALK_FRAMES, 3.0, 2.0, 0.64)
        up = -1.0 if n % 4 in (1, 2) else 0.0
        hip, sho, head = (0, up), (0, up), add(head, (0, up))
    elif pose == "lope":
        hip, sho = [((0, 0.6), (0, -1.4)), ((0, -1.8), (0, -1.0)), ((1, -1.4), (0, 0.8)), ((1.2, 0.2), (-0.6, -0.8))][n]
        feet = [[(-3, 0), (3.4, -2.4), (-2, 0), (3.8, -1.8)], [(-4, -2.2), (3.4, -0.4), (-3.6, -2.6), (4.2, -1)],
                [(0.6, -2.6), (-1, 0), (0, -2.8), (0, 0)], [(3.4, 0), (-2, -2), (2.6, 0), (-1.4, -2.4)]][n]
        head = add(head, [(0.8, -0.8), (0.8, 0.0), (0, 1.0), (0, 0)][n])
    elif pose in ("nose", "drink"):
        # both hands busy at the ground, or washing at the water's edge
        head, sho = (30.4, -6.0 + 0.8 * n), (0.2, 0.8)
        feet = [(0, 0), (2.6, -1.6 - n), (0, 0), (3.6, -0.4)]
    elif pose == "look":
        head, front = (29.0, -12.6), True
    elif pose == "rest":
        return _lying(f, s, 0.9, _coon_head, curl=False)
    elif pose == "sit":
        # up on its haunches, hands together, looking
        x = 17.0
        _ringed_tail(f, s, [(x - 3, -2.4), (x - 6.6, -1.8), (x - 9.6, -1.8), (x - 11.6, -2.4)])
        m = f.paint(f.join(f.ell((x, -6.0), 5.4, 5.8), f.cap((x + 1, -8), (x + 4.0, -13.0), 4.0, 3.0), k=2), s["coat"], 4.6)
        f.mark(f.ell((x + 3.6, -8.0), 2.2, 4.4), s["pale"], m, 0)
        f.paint(f.cap((x + 0.6, -1.4), (x + 5.0, -1.2), 1.4), s["legs"], 1.6, 0, True)
        f.paint(f.cap((x + 4.0, -10.4), (x + 7.4, -8.6), 1.1, 1.2), s["legs"], 1.6, 0, True)
        _coon_head(f, s, (x + 5.0, -15.6), True)
        return f.image()

    def under(h, c):
        _ringed_tail(f, s, [add(h, p) for p in tail])

    def over(h, c, m):
        f.mark(f.cap(add(h, (0, -3.8)), add(c, (0, -3.0)), 1.4), s["saddle"], m)

    quad(f, s, feet, hip, sho, head, under=under, over=over)
    _coon_head(f, s, head, front)
    return f.image()
