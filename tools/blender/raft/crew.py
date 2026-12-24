"""The people in the rafts and a swimmer: the same figures as the walking
sheets (../people/, whose README has the setup), in the poses RaftCrew and
SwimSheet have. What's baked is layers, as theirs are: what each pixel is and
how lit, not its color, so a raft can carry anyone in anything
(FigurePainter32.paint_posed puts them together).

    python tools/blender/raft/crew.py                      # everything, about 5 minutes
    python tools/blender/raft/crew.py crew/top_plaid ...   # by name
    python tools/blender/raft/crew.py --out DIR ...        # somewhere else, to look at first

crew/: every top in RaftCrew's poses, on the left side of a raft and then on
the right; what the legs wear, sat on its tube; a life jacket. swim/: a shirt
and bare legs in SwimSheet's poses.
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
import head as D  # noqa: E402
import human as H  # noqa: E402
import portrait as P  # noqa: E402
import clothes as C  # noqa: E402
from body import DOWN, GROUND, LEFT, RIGHT, UP, _box, _v  # noqa: E402
from parts import *  # noqa: E402,F403

OUT = os.path.join(ROOT, "assets/sprites/raft")
TABLES = json.load(open(os.path.join(ROOT, "data/raft/crew_poses.json")))
## RaftCrew.POSES and SwimSheet.POSES.
RAFT = ["raft_rest", "raft_catch", "raft_pull", "raft_exit", "wave_a", "wave_b", "raft_point", "arms_up"]
SWIM = ["swim_reach", "swim_sweep", "swim_tuck", "tread_a", "tread_b", "under_a", "under_b"]
## RaftCrew.BENCH: how far down the body comes to sit on the tube.
BENCH = 4
ahead = lambda col: 16.2 - col
_y = lambda row: GROUND - row


# --------------------------------------------------------------------- poses

def rafter(pose, facing, starboard=False):
    """The joints of someone sat on a raft's side tube."""
    if starboard:
        return mirrored(rafter(pose, {LEFT: RIGHT, RIGHT: LEFT}.get(facing, facing)))
    side = facing in (LEFT, RIGHT)
    if pose in TABLES["raft"]:
        t = TABLES["raft"][pose]
        J = {}
        # their right arm is on the picture's left when they face you
        for i, s in enumerate("rl"):
            k = -1 if s == "r" else 1
            across = [x - B.MID for x, _ in t["front"][i]]
            hold = t["far"] if facing == RIGHT else t["near"]
            beside = hold[i] if facing == RIGHT else hold[1 - i]
            rows = [y for _, y in (beside if side else t["front"][i])]
            depth = [ahead(x) for x, _ in beside]
            sh = _v(k * 6.0, 25.0, -0.4)
            if not side:
                sh = _v(k * 6.3, 24.7, 0)
                if k * across[1] < 7:
                    # across the chest, clear of the life jacket
                    depth = [max(depth[0], 6.5), max(depth[1], 9.0)]
            J["arm_" + s] = [sh] + [_v(across[n], rows[n], depth[n]) for n in (0, 1)]
    else:
        J = B.joints(pose, 0, facing)
    J["body"] = np.array([0, -BENCH, -1.0 if side else 0])
    for s in "lr":
        J["arm_" + s] = [p + J["body"] for p in J["arm_" + s]]
        k = -1 if s == "r" else 1
        # thighs out level, shins down to the floor; the far leg a little on
        on = (0.8 if (s == "l") == (facing == LEFT) else -0.8) if side else 0
        J["leg_" + s] = [_v(k * 2.9, 37.4, -1.8 if side else -1), _v(k * 4.4, 36.4, 6.2 - on), _v(k * 4.7, 40.1, 6.4 - on), 0]
    return J


def mirrored(J):
    flip = lambda p: p * [-1, 1, 1] if isinstance(p, np.ndarray) else p
    out = {"body": flip(J["body"])}
    for limb in ("arm_", "leg_"):
        for s, o in ("lr", "rl"):
            out[limb + s] = [flip(p) for p in J[limb + o]]
    return out


## Legs in the water, each their left's (hip, knee, ankle) from the front; the
## right's is its mirror image, or the other of a pair. A foot points down.
LEGS = {
    "straight": ([2.7, 33.0, 0], [2.7, 37.4, 0.4], [2.6, 41.4, -0.4]),
    "kick": ([2.8, 33.0, 0], [4.6, 36.8, 0.6], [6.0, 40.6, -0.4]),
    "tuck": ([2.9, 33.0, 0], [6.6, 35.2, 3.0], [3.6, 38.8, 0.4]),
    "frog": ([2.9, 33.0, 0], [7.2, 34.8, 0.6], [3.4, 38.6, -0.4]),
    "up": ([2.8, 33.0, 0], [4.8, 35.2, 4.6], [4.2, 38.6, 2.0]),
    "down": ([2.8, 33.0, 0], [3.6, 37.0, 1.2], [4.4, 41.0, -0.8]),
}
PAIRS = {"tread_a": ("up", "down"), "tread_b": ("down", "up")}


def swimmer(pose, facing):
    side = facing in (LEFT, RIGHT)
    t = TABLES["swim"][pose]
    J = {"body": np.zeros(3)}
    under = not t["side"]
    if under:
        # room ahead of the head for the arms
        J["body"] = np.array([0, -2.0, 0])
    for s in "lr":
        k = -1 if s == "r" else 1
        across = [k * (B.MID - x) for x, _ in t["front"]]
        rows, depth = [y for _, y in t["front"]], [-1.0, -1.0]
        if not under:
            beside = t["side"][0 if (s == "l") == (facing != RIGHT) else 1]
            depth = [ahead(x) for x, _ in beside]
            if side:
                rows = [y for _, y in beside]
            else:
                depth[1] = max(depth[1], 3.0)
        J["arm_" + s] = [p + J["body"] for p in [_v(k * 6.3, 24.7, 0)] + [_v(across[n], rows[n], depth[n]) for n in (0, 1)]]
        legs = PAIRS.get(t["legs"], (t["legs"],) * 2)[0 if s == "l" else 1]
        J["leg_" + s] = [_v(k * x, row, z) + J["body"] for x, row, z in LEGS[legs]] + [2]
    return J


# -------------------------------------------------------------------- pieces

def bare_feet(J):
    out = []
    for s in "lr":
        k = 1 if s == "l" else -1
        v, f = D.ball(np.zeros(3), 1.0, (1.5, 1.05, 2.7), 12)
        v[:, 0] *= 1 + 0.25 * np.clip(v[:, 2] / 2.7, -1, 1)
        v = (v + [0, -0.6, 1.5]) @ H.spin("y", 24 * k).T @ H.spin("x", 78).T
        out.append((v + J["leg_" + s][2], f, SHOE))
    return out


def lap(kind):
    """A skirt over the knees of someone sitting, or the tails of a long coat
    hanging either side."""
    if kind == "coat":
        return [_box(k * 5.2 - 2.4, k * 5.2 + 2.4, _y(42.4), _y(34.6), -5.4, 3.4, BOTTOM, 0.8) for k in (-1, 1)]
    out = []
    for (x0, x1, y0, y1, z0, z1), folds in (((-7.4, 7.4, _y(41.0), _y(33.6), -5.2, 8.4), 0.03), ((-7.6, 7.6, _y(42.8), _y(34.2), 3.4, 9.2), 0.06)):
        v, f, part = _box(x0, x1, y0, y1, z0, z1, BOTTOM, 0.66, 24)
        mid = np.array([(x0 + x1) / 2, 0, (z0 + z1) / 2])
        u = np.arctan2(v[:, 0] - mid[0], v[:, 2] - mid[2])
        low = np.clip((_y(36.0) - v[:, 1]) / 5, 0, 1)
        v[:, [0, 2]] = (v[:, [0, 2]] - mid[[0, 2]]) * (1 + folds * np.cos(11 * u) * low)[:, None] + mid[[0, 2]]
        out.append((v, f, part))
    return out


def life_jacket():
    """Fat foam panels front and back, on a body standing; two straps buckled
    round them."""
    out = []
    for k in (-1, 1):
        out.append(_box(k * 3.35 - 2.95, k * 3.35 + 2.95, _y(30.8), _y(22.2), 1.6, 5.9, PACK, 0.62))
        out.append(_box(k * 5.6 - 1.3, k * 5.6 + 1.3, _y(30.6), _y(25.6), -3.4, 3.6, PACK, 0.7))
        # over the shoulder
        t = np.linspace(-1, 1, 11)
        path = np.stack([k * (4.0 + 0.3 * np.abs(t)), 22.9 - 2.4 * np.abs(t) ** 3, 0.4 + t * 3.6], 1)
        out.append((*D.tubes(path[:, None], [1.35], 0, 9), PACK))
    out.append(_box(-5.9, 5.9, _y(30.8), _y(22.0), -5.5, -1.8, PACK, 0.62))
    u = np.arange(33) * math.tau / 32
    for row in (25.6, 28.6):
        ring = np.stack([np.sin(u) * 6.9, np.full(33, _y(row)), 5.7 * np.sign(np.cos(u)) * np.abs(np.cos(u)) ** 0.4 + 0.1], 1)
        out.append((*D.tubes(ring[:, None], [0.55], 0, 6), WIRE))
        out.append(_box(-1.0, 1.0, _y(row + 0.6), _y(row - 0.6), 5.4, 6.8, STEEL, 0.8))
    return out


# --------------------------------------------------------------------- bakes

def shown(cells, style=None):
    """Renders [(column, facing, [(mesh, faces, part, unposed mesh, seen)])]
    as a layer: (part, tone, near)."""
    n = max(c for c, _, _ in cells) + 1
    sc = B.new_scene(n, 4)
    for c, r, made in cells:
        for v, f, part, bind, seen in made:
            ob = sc.add(v @ B.TURNS[r].T + B.cell(c, r), f, part, np.zeros((len(v), 3)) if bind is None else bind)
            ob.visible_camera = seen
    lum, part, bind, near = sc.render()
    if style:
        part, lum = C.marks(part, bind, lum, style, coarse=True)
        part[(part == TOP) & (bind[..., 1] < 0.42)] = BELT
    return B.flat(part, lum, near, n, 4)


def figure(J, r, style, seen, feet=B.boots, more=()):
    """Everything one figure is made of; [param seen] "top" or "legs" shows,
    the rest only throws its shadow."""
    b = B.bones(J)
    made = []
    for p, w in B.garment(style):
        v, f, part, bind = B.pose_piece(p, b, w)
        made.append((v, f, part, bind, seen == "top"))
    made.append((*B.neck(J, r), None, seen == "top"))
    v, f, part = B.trousers()
    made.append((P.carry(v, b, None, H.rig()[2]), f, part, v, seen == "legs" and not more or seen == "coat"))
    for v, f, part in feet(J):
        made.append((v, f, part, None, seen != "top"))
    for v, f, part in more:
        made.append((v, f, part, None, seen != "top"))
    return made


def crew(name):
    if name.startswith("top_"):
        style = name[4:]
        return shown([(c + 8 * starboard, r, figure(rafter(pose, r, starboard), r, style, "top"))
                for starboard in (0, 1) for c, pose in enumerate(RAFT) for r in range(4)], style)
    if name == "life_jacket":
        cells = []
        for r in range(4):
            J = B.joints("walk", 0, r)
            body = [(v, f, INK, None, True) for v, f, part, _, _ in figure(J, r, "shirt", "top") if not np.isscalar(part) or part not in (FOREARM, GLOVE)]
            cells.append((0, r, [(*p, None, True) for p in life_jacket()] + body))
        p, t, z = shown(cells)
        return np.where(p == INK, 0, p), t, z
    more = lap(name) if name != "legs" else ()
    return shown([(0, r, figure(rafter("raft_rest", r), r, "shirt", "coat" if name == "coat" else "legs", more=[(v + [0, 0, -1.0 if r in (LEFT, RIGHT) else 0], f, p) for v, f, p in more]))
            for r in range(4)])


def swim(name):
    cells = []
    for c, pose in enumerate(SWIM):
        # under water you're only seen from above
        for r in (range(4) if TABLES["swim"][pose]["side"] else [UP]):
            cells.append((c, r, figure(swimmer(pose, r), r, "shirt", "top" if name == "top_shirt" else "legs", bare_feet)))
    return shown(cells, "shirt" if name == "top_shirt" else None)


ALL = ["crew/top_" + t for t in bake.TOPS] + ["crew/legs", "crew/skirt", "crew/coat", "crew/life_jacket", "swim/top_shirt", "swim/legs"]


def main():
    names, out = sys.argv[1:], OUT
    if "--out" in names:
        i = names.index("--out")
        out = names[i + 1]
        del names[i:i + 2]
    for name in names or ALL:
        kind, piece = name.split("/")
        got = (crew if kind == "crew" else swim)(piece)
        path = os.path.join(out, kind + "_kit", piece + ".png")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        Image.fromarray(bake.code(*got)).save(path)
        print(name, flush=True)


if __name__ == "__main__":
    main()
