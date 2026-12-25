"""Someone on a bike: the same figure as the walking sheets (../people/, whose
README has the setup), sat on BikePainter's bike with their hands on the grips
and their feet on the pedals. What's baked is layers, as theirs are: what each
pixel is, how lit and how near, not its color, so anyone can ride in anything
(scripts/bike/bike_rider.gd puts them together).

    POSES_OUT=/tmp/bikes/poses.json godot --headless --path . -s res://tools/blender/bikes/poses.gd
    python tools/blender/bikes/rider.py /tmp/bikes/poses.json                 # everything, about 10 minutes
    python tools/blender/bikes/rider.py /tmp/bikes/poses.json legs top_plaid  # by name
    godot --headless --path . --import

A layer has a row for each heading (BikePainter.HEADINGS) and a column for
each pose (BikeRider.LEGS or TOPS). The helmet is one of the walking figure's
hats ("bike" in ../people/head.py).
"""
from __future__ import annotations

import json
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "people"))
import bake  # noqa: E402
import body as B  # noqa: E402
import clothes as C  # noqa: E402
import head as D  # noqa: E402
import human as H  # noqa: E402
import portrait as P  # noqa: E402
from body import GROUND, LEFT, RIGHT  # noqa: E402
from parts import *  # noqa: E402,F403

OUT = os.path.join(ROOT, "assets/sprites/bikes/rider")
## BikeRider.TALL: a frame's rows, with room between it and the next.
B.FH, B.PY = 60, 68
## Hip to knee, knee to ankle, shoulder to elbow, elbow to hand.
THIGH, SHIN, UPPER, FORE = 5.6, 5.4, 4.7, 4.9
HIP = 33.4
## How far each pose leans over the bars, in degrees, and sinks with a breath.
## BikeRider.HEAD_ON has the pixels that comes to at the head.
LEAN = {"pedal": 5.0, "push": 16.0, "stop": 5.0, "stop_breathe": 5.0}
## The ball of the foot from the ankle: down to the sole, and ahead.
BALL = np.array([-4.0, 2.4])

_v = B._v


# --------------------------------------------------------------------- poses

def bent(a, b, l1, l2, out):
    """The joint between [param a] and [param b], bones [param l1] and [param
    l2] long, bent toward [param out]."""
    to = b - a
    d = np.linalg.norm(to)
    to = to / d
    long = max(1.0, d / (l1 + l2 - 0.05))
    l1, l2 = l1 * long, l2 * long
    along = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
    out = np.asarray(out, float)
    out = out - to * (out @ to)
    return a + to * along + out / np.linalg.norm(out) * math.sqrt(max(l1 * l1 - along * along, 0.0))


def rider(at):
    """The joints of someone on the bike, as body.joints gives them, and how
    the trunk leans."""
    side = at["facing"] in (LEFT, RIGHT)
    lean = H.spin("x", LEAN[at["pose"]])
    hip = np.array([0, GROUND - 32.0, 0.3])
    J = {"body": np.array([0, -0.8 if at["pose"] == "stop_breathe" else 0.0, 0.0]), "lean": lean, "hip": hip}
    # end on, what's ahead of the body is lower on the screen (or higher)
    fall = lambda p: p - [0, at["tilt"] * p[2], 0]
    for i, s in enumerate("rl"):
        k = -1 if s == "r" else 1
        x, row, z = at["hands"][i]
        sh = _v(k * 6.2, 24.8, -0.3) + J["body"]
        sh = hip + lean @ (sh - hip)
        hand = _v(x, row, z)
        # the elbows drop, and stand out a little
        elbow = bent(sh, hand, UPPER, FORE, [k * 0.55, -1.0, -0.25])
        J["arm_" + s] = [sh, elbow, hand]
        x, row, z, turn = at["feet"][i]
        down = turn < 0
        pitch = 0.0 if down else 8.0 + 14.0 * math.cos(math.tau * (turn - 5.2) / 8)
        a = math.radians(pitch)
        ball = np.array([BALL[0] * math.cos(a) - BALL[1] * math.sin(a), BALL[1] * math.cos(a) - (-BALL[0]) * math.sin(a)])
        ankle = _v(x, row, z) - [0, ball[0], ball[1] if not down else 0]
        start = _v(k * 2.8, HIP, 0.4)
        if side or at["tilt"] == 0:
            knee = bent(start, ankle, THIGH, SHIN, [k * 0.10, 0.1, 1.0])
        else:
            # worked out level, then seen from above
            level = ankle + [0, at["tilt"] * ankle[2], 0]
            knee = fall(bent(start, level, THIGH, SHIN, [k * 0.35, 0.1, 1.0]))
        J["leg_" + s] = [start, knee, ankle, pitch]
    return J


def bones(J):
    b = B.bones(J)
    to = J["hip"] + J["body"]
    b["pelvis"] = B.Affine([0, 0.30, 0.1], to, J["lean"] @ np.diag(B.TRUNK))
    b["head"] = B.Affine(B.HEAD_AT[0], B.HEAD_AT[1] + shift(J), np.eye(3) * B.HEAD)
    return b


def shift(J):
    """How far the head and neck are from standing."""
    to = J["hip"] + J["body"]
    top = B.HEAD_AT[1] + J["body"]
    return to + J["lean"] @ (top - to) - B.HEAD_AT[1]


# -------------------------------------------------------------------- pieces

def boots(J):
    """The walking figure's, on ankles bent to the pedal."""
    flat = {"leg_" + s: [None, None, np.zeros(3), 0] for s in "lr"}
    out = []
    for n, (v, f, part) in enumerate(B.boots(flat)):
        leg = J["leg_" + "lr"[n // 2]]
        out.append((v @ H.spin("x", leg[3]).T + leg[2], f, part))
    return out


def stretched(J, kind):
    """A skirt over the knees, or the tails of a long coat: cloth from hip to
    knee and across from one leg to the other, with a hem hanging off it."""
    out = []
    a, b = J["leg_r"], J["leg_l"]
    for t in np.linspace(0, 1, 9):
        hip, knee, foot = (p + (q - p) * t for p, q in zip(a[:3], b[:3]))
        wide = 2.9 + 0.35 * abs(2 * t - 1)
        way = (knee - hip) / np.linalg.norm(knee - hip)
        end = knee + way * 0.8
        path = np.stack([hip - way * 2.2, hip - way * 0.6, hip + (end - hip) * 0.5, end])
        out.append((*D.tubes(path[:, None], [wide], 0.0, 12), BOTTOM))
        # the hem falls from the knee, a little in folds, and trails
        low = end + (foot - end) * (0.62 if kind == "skirt" else 0.40) + [0, 0, -1.3 + 0.5 * math.cos(t * 23)]
        out.append((*D.tubes(np.stack([end, (end + low) / 2, low])[:, None], [wide * 1.06], 0.0, 12), BOTTOM))
    return out


def figure(J, r, style, seen, cloth=""):
    """Everything one rider is made of: "top" or "legs" shows, the rest only
    throws its shadow."""
    b = bones(J)
    made = []
    for p, w in B.garment(style):
        v, f, part, bind = B.pose_piece(p, b, w)
        made.append((v, f, part, bind, seen == "top"))
    v, f, part = B.neck(J, r)
    made.append((v - J["body"] + shift(J), f, part, None, seen == "top"))
    v, f, part = B.trousers()
    if cloth == "skirt":
        # dark stockings under it
        part = np.where(part == SHIN, WIRE, BOTTOM)
    made.append((P.carry(v, b, None, H.rig()[2]), f, part, v, seen == "legs"))
    for v, f, part in boots(J) + (stretched(J, cloth) if cloth else []):
        made.append((v, f, part, None, seen == "legs"))
    return made


# --------------------------------------------------------------------- bakes

def layer(name, places):
    """(part, tone, near) of one layer: a row for each heading."""
    top = name.startswith("top_")
    style = name[4:] if top else "shirt"
    lines = places["tops" if top else "legs"]
    cols, rows = len(lines[0]), len(lines)
    sc = B.new_scene(cols, rows)
    for r, line in enumerate(lines):
        for c, at in enumerate(line):
            turn, to = B.TURNS[at["facing"]], B.cell(c, r)
            for v, f, part, bind, seen in figure(rider(at), at["facing"], style, "top" if top else "legs", "" if top or name == "legs" else name):
                ob = sc.add(v @ turn.T + to, f, part, np.zeros((len(v), 3)) if bind is None else bind)
                ob.visible_camera = seen
    lum, part, bind, near = sc.render()
    if top:
        part, lum = C.marks(part, bind, lum, style, coarse=True)
        part[(part == TOP) & (bind[..., 1] < 0.42)] = BELT
    return B.flat(part, lum, near, cols, rows)


ALL = ["top_" + t for t in bake.TOPS] + ["legs", "skirt", "coat"]


def main():
    names, out = sys.argv[2:], OUT
    if "--out" in names:
        i = names.index("--out")
        out = names[i + 1]
        del names[i:i + 2]
    places = json.load(open(sys.argv[1]))
    os.makedirs(out, exist_ok=True)
    i, n = (int(a) for a in os.environ.get("SHARE", "0/1").split("/"))
    for name in (names or ALL)[i::n]:
        Image.fromarray(bake.code(*layer(name, places))).save(os.path.join(out, name + ".png"))
        print(name, flush=True)


if __name__ == "__main__":
    main()
