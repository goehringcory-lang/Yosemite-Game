"""The walking figure, 32x48 to a frame: a body posed on the same joints the
sheet has always used, so hands, props and seats stay where the game expects
them. A unit is one art pixel here. The clothes and limbs are the portrait's
own (clothes.py), carried onto a big-headed little body by the skeleton.

A sheet is every pose in four facings, laid out as the game's (FigurePainter
.COLUMNS then ACTED). Joints are given as they were drawn, by column and row
in the frame: from the front, and side on facing left.
"""
from __future__ import annotations

import math
from functools import lru_cache

import numpy as np

import clothes as C
import head as D
import human as H
import pixels
import portrait as P
import scene
from parts import *

FW, FH = 32, 48
## Frames are rendered this far apart, so nothing reaches into the next.
PX, PY = 44, 56
SS = 5
POSES = [("walk", 0), ("walk", 1), ("walk", 2), ("blink", 0), ("run", 1), ("run", 2), ("crouch", 0), ("arms_up", 0), ("reach", 0),
         ("carry", 0), ("carry", 1), ("carry", 2), ("talk", 0),
         ("sit", 0), ("sit_blink", 0), ("wave_a", 0), ("wave_b", 0), ("chop_up", 0), ("chop_down", 0), ("stir_a", 0), ("stir_b", 0),
         ("coil_a", 0), ("coil_b", 0), ("haul", 0), ("haul", 1), ("haul", 2), ("half", 1), ("half", 2)]
## The same walk with something in one hand, for the tops only (a lantern, a
## book: FigurePainter32 paints it in).
HOLDS = [("hold", 0), ("hold", 1), ("hold", 2), ("hold_half", 1), ("hold_half", 2)]
DOWN, UP, LEFT, RIGHT = range(4)
TURNS = {DOWN: np.eye(3), UP: np.diag([-1.0, 1, -1]), LEFT: np.array([[0, 0, -1.0], [0, 1, 0], [1, 0, 0]]), RIGHT: np.array([[0, 0, 1.0], [0, 1, 0], [-1, 0, 0]])}
## Kit units to pixels.
TRUNK = np.array([3.55, 1.92, 4.0])
HEAD = 6.3


WALKS = {"hold": "walk", "hold_half": "half"}


def lean(pose, step, side):
    """Where the upper body goes: (toward the way they face, down)."""
    k = 1 if side else 0
    return {"run": (2 * k, -1), "crouch": (2 * k, 5), "carry": (2 * k, 2 if step == 0 else 1), "sit": (-k, 8), "sit_blink": (-k, 8),
            "chop_down": (2 * k, 4), "stir_a": (k, 2), "stir_b": (k, 2), "haul": (-k, 0)}.get(pose, (0, -1 if step and pose != "half" else 0))


def front_arms(pose, step):
    """[(elbow, hand)] of the arm on the left of the frame, then the right."""
    if pose in WALKS:
        return front_arms(WALKS[pose], step)[0], [(23.8, 28.4), (22.6, 30.6)]
    flip = lambda a: [(31 - x, y) for x, y in a]
    l = [(7.6, 28), (7.6, 31.6)]
    r = flip(l)
    lead = trail = None
    if pose == "half":
        lead, trail = [(7.3, 28), (8.3, 31)], [(7.2, 27.8), (7.1, 31.1)]
    elif pose in ("walk", "blink", "talk") and step:
        lead, trail = [(7, 28), (9, 30.4)], [(6.8, 27.6), (6.6, 30.6)]
    elif pose == "run":
        lead, trail = [(6.2, 28), (10, 26.4)], [(5.6, 27), (6.6, 30)]
    if lead:
        return (lead, flip(trail)) if step == 1 else (trail, flip(lead))
    both = {"crouch": [(7.4, 29), (11, 32.4)], "arms_up": [(5.4, 18.6), (4.6, 11.4)], "reach": [(7.4, 27.6), (11.6, 27)],
            "carry": [(6.6, 28), (9, 30.6)], "sit": [(6.6, 27.4), (12.6, 27)], "sit_blink": [(6.6, 27.4), (12.6, 27)], "haul": [(6.6, 28), (8.4, 31.4)]}
    if pose in both:
        return both[pose], flip(both[pose])
    return {"wave_a": (l, [(26, 20.6), (27.6, 13.4)]), "wave_b": (l, [(25.4, 20.4), (25.4, 12.6)]),
            "chop_up": ([(6, 17), (12.4, 5.4)], [(25, 17), (17.4, 4.4)]), "chop_down": ([(8.4, 28.6), (14, 32)], [(22.6, 28.6), (17, 33.4)]),
            "stir_a": ([(7, 28), (10.4, 30.6)], [(23.6, 28.6), (18.6, 28.4)]), "stir_b": ([(7, 28), (10.4, 30.6)], [(23.6, 28.6), (13.6, 28)]),
            "coil_a": ([(7, 28), (10.6, 26)], [(24.4, 27.6), (24, 30)]), "coil_b": ([(7, 28), (10.6, 26)], [(24.4, 27.6), (16, 25.4)])}.get(pose, (l, r))


def side_arms(pose, step):
    """The near arm, then the far one, facing left."""
    if pose in WALKS:
        return [(16.4, 29), (10.4, 30)], side_arms(WALKS[pose], step)[1]
    near, far = [(17, 28.6), (16, 32)], [(15.6, 28.6), (14.4, 32)]
    fore, aft = [(15, 28.6), (11.6, 30.6)], [(19, 28), (20.4, 31)]
    if pose == "half":
        fore, aft = [(16, 28.6), (13.8, 31.3)], [(18, 28.3), (18.2, 31.5)]
    if pose == "run":
        fore, aft = [(14.6, 29), (10.6, 26.6)], [(21, 27.4), (21.4, 31)]
        return (aft, fore) if step == 1 else (fore, aft)
    if pose in ("walk", "blink", "talk", "half"):
        return (near, far) if not step else (fore, aft) if step == 1 else (aft, fore)
    return {"crouch": ([(13.6, 29), (9.6, 33)], [(12, 28.6), (8, 32)]), "arms_up": ([(19.6, 18.6), (20.6, 11)], [(17, 18), (17, 11)]),
            "reach": ([(12, 25.6), (7, 25)], [(12, 26.6), (7, 27)]), "carry": ([(18.6, 28.4), (23, 29.6)],) * 2,
            "sit": ([(13.6, 28), (9, 27)], [(12, 27), (8, 27.6)]), "sit_blink": ([(13.6, 28), (9, 27)], [(12, 27), (8, 27.6)]),
            "wave_a": ([(10.4, 24), (6.4, 17)], far), "wave_b": ([(10.4, 24), (4.4, 19)], far), "chop_up": ([(19.4, 18), (20.8, 9.6)], [(18, 18), (20.0, 9.0)]),
            "chop_down": ([(12.6, 28), (7.4, 31)], [(12, 27), (6.4, 32)]), "stir_a": ([(14.4, 29), (8.6, 28.6)], [(13.6, 29.6), (12, 31.6)]),
            "stir_b": ([(14.4, 29), (11.6, 28.6)], [(13.6, 29.6), (12, 31.6)]), "coil_a": ([(14.4, 28.6), (9, 25.6)], [(19, 28.6), (20.6, 31)]),
            "coil_b": ([(14.4, 28.6), (9, 25.6)], [(12.4, 25), (9.6, 22.6)]), "haul": ([(15.6, 29.4), (11, 31.4)],) * 2}[pose]


def side_legs(pose, step):
    """(hip, near, far); a leg is (knee, ankle, foot): the foot flat (0),
    pushing off (1) or kicked up behind (2)."""
    hip = (15.8, 33.4)
    near, far = ((15.4, 37), (15.8, 40), 0), ((15.8, 37), (16.6, 40), 0)
    fore, aft = ((13.4, 36.6), (11.4, 40), 0), ((17.6, 37), (20, 39.4), 1)
    if pose == "run":
        fore, aft = ((11.8, 35.6), (9.8, 39.4), 0), ((17.4, 38), (21.6, 37.4), 2)
        return (hip, fore, aft) if step == 1 else (hip, aft, fore)
    if pose == "crouch":
        return (17, 38), ((10.6, 37), (11.6, 40), 0), ((14, 41), (19, 41), 1)
    if pose in ("sit", "sit_blink"):
        return (17.6, 41), ((11.4, 35.6), (10.0, 40), 0), ((10.0, 35.6), (8.6, 40), 0)
    if pose == "half":
        back, front = ((16.8, 36.8), (18.2, 39.2), 0), ((14.4, 36.8), (13.6, 40), 0)
        return (hip, back, front) if step == 1 else (hip, front, back)
    if pose in ("chop_down", "carry", "stir_a", "stir_b"):
        hip = (15.8, 33.4 + lean(pose, step, True)[1] - 1)
        near, far = ((13, 37.6), (14.4, 40), 0), ((15.4, 38), (18.4, 40), 0)
    if step:
        return (hip, aft, fore) if step == 1 else (hip, fore, aft)
    return hip, near, far


MID = 15.5
GROUND = 44.5


def _v(x, row, z):
    return np.array([x, GROUND - row, z], float)


def joints(pose, step, facing):
    """Where every joint is, x to their left, y up from the ground, z the way
    they face; "body" is the upper body's offset."""
    side = facing in (LEFT, RIGHT)
    held, pose_arms = pose in WALKS, pose
    pose = WALKS.get(pose, pose)
    fwd, down = lean(pose, step, side)
    body = np.array([0, -down, fwd], float)
    J = {"body": body}
    fa, sa = front_arms(pose_arms, step), side_arms(pose_arms, step)
    ahead = lambda col: 16.2 - col
    for i, s in enumerate("rl"):
        # from the front their right arm is on the left; from the side the
        # near arm is their left (facing left) or their right
        front = [(x - MID, y) for x, y in fa[i]]
        if side:
            n = sa[0] if (s == "l") == (facing == LEFT) else sa[1]
            sh = _v((6.0 if s == "l" else -6.0), 25.0, -0.4)
            pts = [_v(front[k][0], n[k][1], ahead(n[k][0])) for k in (0, 1)]
            if pose in ("walk", "blink", "talk", "half", "run", "carry"):
                pts = [_v((6.8 if s == "l" else -6.8), n[k][1], ahead(n[k][0])) for k in (0, 1)]
        else:
            swing = 0
            if step and pose in ("walk", "half", "run"):
                swing = 1 if (i == 0) == (step == 1) else -1
            z = {"wave_a": 1.5, "wave_b": 1.5, "chop_up": 6.5, "arms_up": 0.0}.get(pose)
            if z is None:
                n = sa[0] if swing == 0 else None
                zz = [ahead(n[k][0]) for k in (0, 1)] if n else [1.5 * swing, 4.0 * swing]
                if pose in ("sit", "sit_blink", "reach", "chop_down", "stir_a", "stir_b", "coil_a", "coil_b", "haul", "crouch"):
                    zz[1] = max(zz[1], 6.0)
            else:
                zz = [z * 0.5, z]
            if pose in ("wave_a", "wave_b") and i == 0:
                zz = [0, 0.5]
            if held and i == 1:
                zz = [0.5, 5.5]
            sh = _v(-6.3 if s == "r" else 6.3, 24.7, 0)
            pts = [_v(front[k][0], front[k][1], zz[k]) for k in (0, 1)]
        J["arm_" + s] = [sh + body, pts[0] + body, pts[1] + body]
    hip, near, far = side_legs(pose, step)
    for i, s in enumerate("rl"):
        k = -1 if s == "r" else 1
        n = near if (s == "l") == (facing != RIGHT) else far
        if side:
            J["leg_" + s] = [_v(k * 2.6, hip[1], ahead(hip[0])), _v(k * 2.8, n[0][1], ahead(n[0][0])), _v(k * 2.8, n[1][1], ahead(n[1][0])), n[2]]
            continue
        out = 2 if pose in ("crouch", "chop_down") else 0
        up = 0
        if step and (i == 0) == (step == 1):
            up = 3 if pose == "run" else 1 if pose == "half" else 2
        drop = down if pose in ("crouch", "chop_down", "carry", "stir_a", "stir_b") else 0
        z = 0.0 if not step else (-2.0 if up else 1.0)
        if pose in ("sit", "sit_blink"):
            J["leg_" + s] = [_v(k * 3.0, 41, -1), _v(k * 5.2, 36.5, 5.5), _v(k * 5.6, 40, 5.0), 0]
        else:
            J["leg_" + s] = [_v(k * 2.9, 33 + drop, 0), _v(k * (3.2 + out), 37 - up * 0.6 + drop * 0.4, 1.0 if not out else 3.0), _v(k * (3.9 + out), 40 - up, z), 1 if up and pose == "run" else 0]
    return J


class Affine:
    def __init__(self, rest, to, m):
        self.rest, self.to, self.m = np.asarray(rest, float), np.asarray(to, float), np.asarray(m, float)

    def __call__(self, p):
        return (p - self.rest) @ self.m.T + self.to


def bones(J):
    R = H.joints(D._plain())
    b = {"pelvis": Affine([0, 0.30, 0.1], np.array([0, GROUND - 32.0, 0.3]) + J["body"], np.diag(TRUNK))}
    b["head"] = Affine(HEAD_AT[0], HEAD_AT[1] + J["body"], np.eye(3) * HEAD)
    for s in "lr":
        sh, el, ha = J["arm_" + s]
        b["upperarm_" + s] = H.Bone(R["upperarm_" + s], sh, el, thick=4.1)
        wrist = el + (ha - el) * 0.78
        b["lowerarm_" + s] = H.Bone(R["lowerarm_" + s], el, wrist, thick=4.3)
        b["hand_" + s] = H.Bone(R["hand_" + s], wrist, ha + (ha - el) * 0.05, thick=3.7, long=3.0)
        hip, knee, ankle, _ = J["leg_" + s]
        b["thigh_" + s] = H.Bone(R["thigh_" + s], hip, knee, thick=3.7)
        b["calf_" + s] = H.Bone(R["calf_" + s], knee, ankle, thick=4.2)
        b["foot_" + s] = H.Bone(R["foot_" + s], ankle, thick=3.0)
    return b


## The chin (kit) and where it goes: the head is set on the shoulders.
HEAD_AT = (np.array([0, 5.45, 0.40]), np.array([0, 23.6, 0.9]))


def head_place(facing):
    """Puts a point of the kit's head in a frame; side on, the face is turned
    a little to us."""
    yaw = {LEFT: H.spin("y", 14), RIGHT: H.spin("y", -14)}.get(facing, np.eye(3))
    return lambda p: ((np.asarray(p, float) - HEAD_AT[0]) @ yaw.T * HEAD + HEAD_AT[1]) @ TURNS[facing].T


def cell(col, row):
    return np.array([col * PX, -row * PY, 0.0])


def new_scene(cols, rows, ss=SS):
    w, h = cols * PX, rows * PY
    # frame (0, 0) runs from the middle column; rows count down from the top
    mid = ((cols - 1) * PX / 2, -(rows - 1) * PY / 2 + GROUND - FH / 2)
    return scene.Scene(w, h, 1.0, ss, center=mid, samples=10, sun=(-0.60, 0.62, 0.95), fill=0.80, soft=0.35)


def crop(a, cols, rows):
    """The sheet's 32x48 frames out of the picture's wider ones."""
    out = np.zeros((rows * FH, cols * FW) + a.shape[2:], a.dtype)
    x0, y0 = (PX - FW) // 2, (PY - FH) // 2
    for r in range(rows):
        for c in range(cols):
            out[r * FH:(r + 1) * FH, c * FW:(c + 1) * FW] = a[r * PY + y0:r * PY + y0 + FH, c * PX + x0:c * PX + x0 + FW]
    return out


# ------------------------------------------------------------------ pieces

def boots(J):
    out = []
    for s in "lr":
        ankle, foot = J["leg_" + s][2], J["leg_" + s][3]
        pitch = H.spin("x", (0, 34, 100)[foot])
        toe = H.spin("y", 7 if s == "l" else -7)
        v, f = D.ball(np.zeros(3), 1.0, n=14)
        # a boot: long and flat-soled, higher at the heel
        p = np.sign(v) * np.abs(v) ** [0.8, 0.75, 0.85] * [2.25, 1.9, 3.3]
        p[:, 1] *= np.where(p[:, 1] > 0, 1.0 - 0.22 * np.clip(p[:, 2] / 3.3, -1, 1), 1.0)
        p[:, 1] = np.maximum(p[:, 1], -1.9) - 2.1
        p[:, 2] += 1.35
        out.append((p @ toe.T @ pitch.T + ankle, f, np.where(p[np.array(f)][:, :, 1].mean(1) < -3.35, SOLE, SHOE)))
        u = np.arange(13) * math.pi / 6
        ring = lambda r, y: np.stack([np.cos(u) * r, np.full(13, y), np.sin(u) * r], 1)
        path = np.stack([ring(1.8, -0.3), ring(2.0, -1.0), ring(1.9, -2.4)])
        i = np.arange(39).reshape(3, 13)
        q = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4).tolist()
        out.append((path.reshape(-1, 3) @ pitch.T + ankle, q, SHOE))
    return out


@lru_cache(None)
def trousers():
    v = D._plain()
    leg = C._along_leg()
    x = np.abs(v[:, 0])
    on = (v[:, 1] < 0.75) & (C._along_arm() < 0) & (leg < 1.97) & (x < 2.6)
    v2, f, _, _, _ = C.shell(v, on, np.interp(leg, [0, 1, 2], [0.06, 0.16, 0.20]), 12, BOTTOM)
    m = leg[np.array(f)].mean(1)
    return v2, f, np.where(m > 1.18, SHIN, np.where(m > 0.30, THIGH, BOTTOM))


def skirt(J, pose, step, kind, side):
    """A cone of cloth from the waist, in folds, swaying with the step."""
    coat = kind == "coat"
    drop = max(-J["body"][1], 0)
    fwd = J["body"][2]
    top, low = GROUND - 31.6 - drop, GROUND - (39.6 if coat else 41.7)
    if pose in ("sit", "sit_blink"):
        # over the knees, to the ground
        v, f = D.ball(np.zeros(3), 1.0, n=20)
        u = np.arctan2(v[:, 0], v[:, 2])
        p = np.sign(v) * np.abs(v) ** 0.8 * [8.0, 4.6, 6.6] + [0, 4.4, 2.0]
        p *= 1 + 0.05 * np.cos(9 * u)[:, None] * np.array([1, 0, 1]) * (p[:, 1:2] < 6)
        p[:, 1] = np.maximum(p[:, 1], 0.3)
        return [(p, f, BOTTOM)]
    n, m = 49, 9
    a, t = np.meshgrid(np.linspace(0, 2 * math.pi, n), np.linspace(0, 1, m), indexing="ij")
    wide = 2.6 if coat else 4.6
    sway = {0: 0, 1: -1, 2: 1}[step]
    rx = 4.9 + wide * np.sqrt(t) * (1 + 0.10 * np.cos(a * 9 + 0.6) * t)
    rz = 3.7 + wide * 0.85 * np.sqrt(t) * (1 + 0.10 * np.cos(a * 9 + 0.6) * t)
    x, z = np.sin(a) * rx, np.cos(a) * rz
    if side:
        z = z + sway * t * 1.0 * -1 + fwd * (1 - t)
    else:
        x = x + sway * t
    y = top + (low - top) * t
    p = np.stack([x, y, z], -1).reshape(-1, 3)
    i = np.arange(n * m).reshape(n, m)
    f = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
    if coat:
        # open down the front
        mid = a.reshape(-1)[f].mean(1)
        f = f[(mid > 0.16) & (mid < 2 * math.pi - 0.16)]
    return [(p, f.tolist(), BOTTOM)]


@lru_cache(None)
def garment(style):
    """The top's trunk and sleeves, and the bare arms and neck under it."""
    v = D._plain()
    out = [p for p in C.top(style, v, coarse=True) if p[2] is not BUTTON]
    f = D._faces()[0]
    arm = C._along_arm()[f].mean(1)
    out.append((v, f[(arm > 0.7) & (arm < 2.0)].tolist(), FOREARM, None, 0))
    out.append((v, f[arm >= 1.9].tolist(), GLOVE, None, 0))
    keep = []
    for p in out:
        if isinstance(p[2], (int, np.integer)) and p[2] in (BUTTON,):
            continue
        w = P.weights(p[0]) if p[3] is None and len(p[0]) != len(v) else None
        keep.append((p, w))
    return keep


def pose_piece(piece, b, W=None):
    v, f, part, bone, _ = piece
    if bone is None and W is None:
        W = H.rig()[2]
    return P.carry(v, b, bone, W), f, part, v


def neck(J, facing):
    v, f = D.ball(np.zeros(3), 1.0, (2.0, 3.2, 1.9), 8)
    return v + [0, 22.4, 0.2] + J["body"], f, SKIN


# ---------------------------------------------------------------- sheets

## The light a little figure is read in: brighter than the portraits', as
## clothes this small must keep their color.
LIGHT = [0.10, 0.24, 0.38, 0.52, 0.68, 0.88, 1.02, 1.18]


def flat(part, lum, near, cols, rows, seams=True, thin=None):
    """Whole tones of the ramp, a frame at a time: (part, tone, near). Where
    one thing lies in front of another, what's behind is a tone darker."""
    p, t, z = pixels.reduce(part, lum, near, SS, light=LIGHT, depth=True, thin=thin or THIN)
    p, t, z = (crop(a, cols, rows) for a in (p, t, z))
    t = np.rint((t - 5) / 2).astype(int) * 2 + 5
    if seams:
        big = np.pad(np.where(p > 0, z, -99), 1, constant_values=-99)
        front = np.zeros(p.shape, bool)
        for dy, dx in ((-1, 0), (0, -1), (0, 1)):
            q = big[1 + dy:big.shape[0] - 1 + dy, 1 + dx:big.shape[1] - 1 + dx]
            front |= q > z + 1.7
        front &= p > 0
        # not across two frames
        t = np.where(front, t - 2, t)
    t = np.clip(t, 1, 9)
    return p, t, z


THIN = {GOLD: 0.35, BUTTON: 0.6, LIP: 0.4}


def figures(kind):
    """The sheet of a top (trunk, arms and hands) or of what the legs wear."""
    top = kind.startswith("top_")
    poses = POSES + HOLDS if top else POSES
    n = len(poses)
    sc = new_scene(n, 4)
    style = kind[4:]
    pieces = garment(style if top else "shirt")
    tr = trousers()
    for r in range(4):
        T, side = TURNS[r], r in (LEFT, RIGHT)
        for c, (pose, step) in enumerate(poses):
            J = joints(pose, step, r)
            b = bones(J)
            at = cell(c, r)
            made = []
            for p, w in pieces:
                v, f, part, bind = pose_piece(p, b, w)
                made.append((v, f, part, bind, top))
            v, f, part = neck(J, r)
            made.append((v, f, part, None, top))
            if kind != "skirt":
                v, f, part = tr
                made.append((P.carry(v, b, None, H.rig()[2]), f, part, v, not top))
            for v, f, part in boots(J):
                made.append((v, f, part, None, not top))
            if kind in ("skirt", "coat"):
                for v, f, part in skirt(J, pose, step, kind, side):
                    made.append((v, f, part, None, True))
            for v, f, part, bind, seen in made:
                ob = sc.add(v @ T.T + at, f, part, bind if bind is not None else np.zeros((len(v), 3)))
                ob.visible_camera = seen
    lum, part, bind, near = sc.render()
    if top:
        part, lum = C.marks(part, bind, lum, style, coarse=True)
        # the hem, or a belt
        part[(part == TOP) & (bind[..., 1] < 0.42)] = BELT
    return flat(part, lum, near, n, 4)


def worn():
    """Everything carried on the trunk: {name: (part, tone, near)}, each in
    its four facings, on a body standing still."""
    names = ["straps", "apron", "bandana", "rope", "chalk_bag", "binoculars", "pack", "frame_pack", "backpacking", "haul_bag"]
    sc = new_scene(len(names), 4)
    for r in range(4):
        for c, k in enumerate(names):
            for piece in extras(k):
                v, f, part = piece[:3]
                sc.add(np.asarray(v) @ TURNS[r].T + cell(c, r), f, part)
            # the body hides what's behind it
            J = joints("walk", 0, r)
            b = bones(J)
            for p, w in garment("shirt"):
                v, f, part, bind = pose_piece(p, b, w)
                if not np.isscalar(part) or part not in (FOREARM, GLOVE):
                    sc.add(v @ TURNS[r].T + cell(c, r), f, INK, bind)
    lum, part, bind, near = sc.render()
    p, t, z = flat(np.where(part == INK, NONE, part), lum, near, len(names), 4)
    return {k: tuple(a[:, c * FW:(c + 1) * FW] for a in (p, t, z)) for c, k in enumerate(names)}


# ------------------------------------------------------- what rides along

def _box(x0, x1, y0, y1, z0, z1, part, soft=0.72, n=14):
    """A box with rounded edges."""
    v, f = D.ball(np.zeros(3), 1.0, n=n)
    v = np.sign(v) * np.abs(v) ** soft
    v /= np.abs(v).max(0)
    return v * [(x1 - x0) / 2, (y1 - y0) / 2, (z1 - z0) / 2] + [(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2], f, part


def _roll(x0, x1, y, z, r, part, n=14):
    """A roll lying across."""
    a = np.arange(n + 1) * 2 * math.pi / n
    xs = [x0, x0, x1, x1]
    rs = [0.01, r, r, 0.01]
    p = np.stack([np.stack([np.full(n + 1, x), y + np.sin(a) * q, z + np.cos(a) * q], 1) for x, q in zip(xs, rs)])
    i = np.arange(4 * (n + 1)).reshape(4, n + 1)
    return p.reshape(-1, 3), np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4).tolist(), part


def _y(row):
    return GROUND - row


def packs(kind):
    """A pack on the back: z behind the shoulders."""
    if kind == "pack":
        return [_box(-5.6, 5.6, _y(32), _y(22.6), -8.6, -3.0, PACK), _box(-4.6, 4.6, _y(25.6), _y(22.2), -9.2, -3.4, PACK, 0.8),
                _box(-3.4, 3.4, _y(31.4), _y(27.4), -10.2, -7.6, PACK), _box(-3.6, -2.4, _y(27.2), _y(23.2), -9.7, -8.2, LEATHER), _box(2.4, 3.6, _y(27.2), _y(23.2), -9.7, -8.2, LEATHER),
                _box(-3.6, -2.4, _y(28.2), _y(27.0), -10.0, -8.6, GOLD), _box(2.4, 3.6, _y(28.2), _y(27.0), -10.0, -8.6, GOLD)]
    if kind == "haul_bag":
        rope = _roll(-3.4, 3.4, _y(18.6), -6.0, 0.8, ROPE)
        return [_box(-6.0, 6.0, _y(35), _y(18.6), -10.0, -3.0, PACK, 0.6), rope, _box(-5.4, 5.4, _y(25.4), _y(24.2), -10.4, -7.0, LEATHER), _box(-5.4, 5.4, _y(31.4), _y(30.2), -10.4, -7.0, LEATHER)]
    out = [_box(-6.0, 6.0, _y(34), _y(19.5), -9.4, -3.6, PACK, 0.62), _box(-5.2, 5.2, _y(24.0), _y(19.6), -10.2, -4.0, PACK, 0.8), _box(-4.0, 4.0, _y(32.6), _y(26.6), -11.0, -8.0, PACK)]
    for x in (-3.2, 3.2):
        out += [_box(x - 0.55, x + 0.55, _y(26.4), _y(20.6), -10.9, -9.0, LEATHER), _box(x - 0.6, x + 0.6, _y(27.4), _y(26.2), -11.2, -9.6, GOLD)]
    for x in (-6.6, 6.6):
        out.append((*D.tubes(np.array([[x, _y(35.4), -4.2], [x, _y(19), -4.2]])[:, None], [0.55], 0, 8), STEEL))
    full = kind == "backpacking"
    out.append(_roll(-8.4 if full else -7.6, 8.4 if full else 7.6, _y(17.8), -6.4, 2.3, PAD))
    for x in (-4.6, 4.6):
        out.append(_roll(x - 0.55, x + 0.55, _y(17.8), -6.4, 2.55, LEATHER))
    if full:
        out.append(_roll(-6.4, 6.4, _y(35.6), -6.4, 1.8, TENT))
    return out


def extras(kind):
    """What's worn on the trunk, in pixels, standing."""
    shirt = garment("shirt")[0][0]
    J = joints("walk", 0, DOWN)
    b = bones(J)
    def on_trunk(pieces):
        return [(b["pelvis"](p[0]), p[1], p[2]) for p in pieces]
    d = C.Drape(shirt)
    if kind in ("pack", "frame_pack", "backpacking", "haul_bag"):
        return packs(kind)
    if kind == "straps":
        out = []
        for s in (-1, 1):
            t = np.linspace(-0.5, 1, 14)
            # over the shoulder and down the chest, back under the arm
            y = np.interp(t, [-0.5, -0.1, 0.1, 1], [20.0, 22.6, 22.6, 13.8])
            z = np.interp(t, [-0.5, -0.1, 0.1, 0.35, 1], [-3.4, -1.6, 1.4, 3.7, 3.4])
            x = s * np.interp(t, [-0.5, 0.1, 1], [3.6, 3.7, 4.4])
            for o in (-0.5, 0.5):
                out.append((*D.tubes(np.stack([x + o, y, z], 1)[:, None], [0.8], 0, 7), PACK))
            out.append(_box(s * 4.0 - 0.9, s * 4.0 + 0.9, 16.4, 17.4, 3.0, 4.9, GOLD))
        return out
    if kind == "apron":
        t = np.linspace(-1, 1, 15)
        rows = [(20.6, 2.9), (17.6, 3.9), (14.0, 4.6), (12.6, 4.9), (9.0, 5.4), (5.6, 5.6)]
        p = np.stack([np.stack([t * w, np.full(15, y), 4.35 - 1.5 * np.abs(t) ** 2.5 + (0.22 * np.cos(t * 11) if y < 12 else 0) + (0.5 if y < 12 else 1.3)], 1) for y, w in rows])
        i = np.arange(len(rows) * 15).reshape(len(rows), 15)
        f = np.stack([i[1:, :-1], i[1:, 1:], i[:-1, 1:], i[:-1, :-1]], -1).reshape(-1, 4).tolist()
        out = [(p.reshape(-1, 3), f, APRON)]
        for s in (-1, 1):
            out.append((*D.tubes(np.array([[s * 2.3, 19.2, 4.2], [s * 2.8, 22.4, 1.6], [s * 1.2, 22.6, -2.4]])[:, None], [0.55], 0, 6), APRON))
        u = np.arange(25) * 2 * math.pi / 24
        out.append((*D.tubes(np.stack([np.sin(u) * 5.2, np.full(25, 13.0), np.cos(u) * 4.0], 1)[:, None], [0.6], 0, 6), APRON))
        out.append(_box(-3.0, 3.0, 8.4, 11.2, 4.4, 5.7, APRON))
        # the bow behind
        for s in (-1, 1):
            out.append((*D.ball(np.array([s * 1.4, 12.8, -4.4]), 1.0, (1.4, 0.9, 0.6), 7), APRON))
            out.append((*D.tubes(np.array([[s * 0.5, 12.6, -4.4], [s * 1.2, 8.6, -4.8]])[:, None], [0.6], 0, 6), APRON))
        return out
    if kind == "bandana":
        u = np.arange(25) * 2 * math.pi / 24
        out = [(*D.tubes(np.stack([np.sin(u) * 3.4, 22.2 - np.cos(u) * 0.7, np.cos(u) * 3.0 + 0.6], 1)[:, None], [0.95], 0, 7), BANDANA)]
        p = np.array([[-2.8, 21.9, 3.4], [2.8, 21.9, 3.4], [0, 21.8, 4.7], [0.2, 17.6, 4.6]])
        return out + [(p, [[0, 3, 2], [2, 3, 1]], BANDANA)]
    if kind == "rope":
        u = np.linspace(0, 2 * math.pi, 41)
        out = []
        for k in range(3):
            r = 1 + 0.03 * k
            x, z = np.sin(u) * 6.0 * r, np.cos(u) * 4.5 * r
            y = 17.4 - np.sin(u) * 5.0 + (k - 1) * 1.15
            out.append((*D.tubes(np.stack([x, y, z + 0.1], 1)[:, None], [0.72], 0, 6), ROPE))
        return out
    if kind == "chalk_bag":
        return [_box(-2.2, 2.2, 9.6, 13.6, -6.6, -3.4, CHALK, 0.75), _roll(-1.9, 1.9, 13.4, -5.0, 0.8, DOT)]
    if kind == "binoculars":
        out = []
        for s in (-1, 1):
            out.append(_box(s * 1.25 - 1.0, s * 1.25 + 1.0, 16.0, 19.2, 3.6, 5.8, LENS, 0.8))
            out.append((*D.tubes(np.array([[s * 1.4, 18.8, 4.4], [s * 2.6, 22.4, 2.0]])[:, None], [0.4], 0, 6), LEATHER))
        return out
    raise ValueError(kind)
