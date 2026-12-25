"""Head and shoulders, 160x160, posed for the conversation box."""
from __future__ import annotations

import math
from functools import lru_cache

import numpy as np
from scipy.spatial import cKDTree

import clothes as C
import head as D
import human as H
import scene
from parts import *

SIZE, SCALE, SS = 160, 35.0, 3
TURN = H.spin("x", 3) @ H.spin("y", -13)
AT = np.array([0, 5.62, 0.5])


@lru_cache(None)
def _bones():
    """Arms down at the sides."""
    J = H.joints(D._plain())
    b = {"pelvis": H.Bone(J["pelvis"], J["pelvis"][0])}
    for s, k in (("l", 1), ("r", -1)):
        sh = J["upperarm_" + s][0] * [0.88, 1, 1] + [0, -0.08, -0.12]
        el = sh + np.array([k * 0.34, -2.2, -0.22])
        b["upperarm_" + s] = H.Bone(J["upperarm_" + s], sh, el)
        b["lowerarm_" + s] = H.Bone(J["lowerarm_" + s], b["upperarm_" + s](J["upperarm_" + s][1][None])[0], el + np.array([-k * 0.1, -1.8, 0.7]))
    return b


@lru_cache(None)
def _tree():
    i = H.group_verts("body")
    return cKDTree(D._plain()[i]), i


def weights(p):
    tree, i = _tree()
    d, k = tree.query(p, k=4)
    w = 1 / (d + 0.02) ** 2
    W = H.rig()[2]
    return (W[i[k]] * (w / w.sum(1, keepdims=True))[..., None]).sum(1)


def carry(p, bones, bone=None, W=None):
    """Points of a garment moved with the skeleton."""
    if bone is not None:
        return bones[_up(bone, bones)](p)
    names, _, body = H.rig()
    W = (body if len(p) == len(body) else weights(p)) if W is None else W
    out = np.zeros_like(p)
    for j, n in enumerate(names):
        w = W[:, j]
        on = w > 1e-4
        if on.any():
            out[on] += bones[_up(n, bones)](p[on]) * w[on, None]
    loose = W.sum(1) < 1e-4
    out[loose] = bones[_up("head", bones)](p[loose])
    return out


def _up(b, bones):
    table = H.rig()[1]
    while b not in bones:
        b = table[b]["parent"]
    return b


## How this person is built: shoulders wider or narrower than the common
## ones, and a child is smaller all over (measured from the bottom edge).
BUILD = {"wide": 1.0, "tall": 1.0}


def build(face):
    kid = face.get("age", 0.5) < 0.3
    BUILD.update(wide=0.76 if kid else 0.90 + 0.14 * face.get("gender", 0.5) + 0.16 * (face.get("weight", 0.5) - 0.5), tall=0.88 if kid else 1.0)


def place(p):
    q = (np.asarray(p, float) - AT) @ TURN.T
    return (q + [0, 2.3, 0]) * BUILD["tall"] - [0, 2.3, 0]


def new_scene():
    # head's crown near row 36, the shoulders cut by the bottom edge
    return scene.Scene(SIZE, SIZE, SCALE, SS, center=(0, 0.02), samples=14, sun=(-0.62, 0.66, 0.85), fill=0.74, soft=0.25)


def add_pieces(sc, pieces):
    b = _bones()
    for v, f, part, bone, sub in pieces:
        p = carry(v, b, bone)
        x = np.abs(p[:, 0])
        p[:, 0] = np.sign(p[:, 0]) * (np.minimum(x, 0.75) + np.maximum(x - 0.75, 0) * BUILD["wide"])
        sc.add(place(p), f, part, v, subdiv=sub)


def add_head(sc, face, mood="neutral", frame="still"):
    v = D.express(face, mood, frame)
    D.add_face(sc, v, place)
    return v


BROW_Y = 6.60


def paint_face(part, b, lum, gender=0.5):
    """Irises looking at you, brows; a woman's are finer and her lips rosier."""
    heavy = 0.82 + 0.3 * gender
    part, lum = part.copy(), lum.copy()
    eye = part == WHITE
    side = np.where(b[..., 0] > 0, 1.0, -1.0)
    look = np.stack([b[..., 0] - side * 20, b[..., 1], b[..., 2]], -1)
    # where the eye must look, in the head's own axes, to meet yours
    gaze = TURN.T @ np.array([0, 0.0, 1.0])
    r = np.linalg.norm(look, axis=-1)
    ang = np.degrees(np.arccos(np.clip((look @ gaze) / np.maximum(r, 1e-6), -1, 1)))
    part[eye & (ang < 27)] = IRIS
    part[eye & (ang < 13)] = PUPIL
    lum[eye & (part == WHITE)] = np.maximum(lum[eye & (part == WHITE)] * 1.25, 0.80)
    lum[part == TEETH] = np.maximum(lum[part == TEETH] * 1.3, 0.75)
    x, y, z = np.abs(b[..., 0]), b[..., 1], b[..., 2]
    t = np.clip((x - 0.10) / 0.45, 0, 1)
    mid = BROW_Y + 0.02 + 0.06 * np.sin(np.clip(t * 1.15, 0, 1.15) * math.pi * 0.72) - 0.06 * t ** 3
    thick = (0.040 - 0.020 * t) * heavy
    brow = (part == SKIN) & (x > 0.09) & (x < 0.56) & (z > 0.6) & (np.abs(y - mid) < thick)
    part[brow] = BROW
    if gender < 0.3:
        part[part == LIP] = ROSE
    return part, lum


def lashes(part, tone, shut=False):
    """Long dark lashes along the top of each open eye, out past its corner,
    and only a soft shade under it. [param shut]: nothing shows but the lid."""
    part, tone = part.copy(), tone.copy()
    eye = np.isin(part, (WHITE, IRIS, PUPIL))
    if shut:
        part[eye], tone[eye] = SKIN, 4
        return part, tone
    cols = np.flatnonzero(eye.any(0))
    if not len(cols):
        return part, tone
    for xs in np.split(cols, np.flatnonzero(np.diff(cols) > 3) + 1):
        top = [np.flatnonzero(eye[:, x])[0] - 1 for x in xs]
        for x in xs:
            y = np.flatnonzero(eye[:, x])[-1] + 1
            while part[y, x] == LASH:
                part[y, x], tone[y, x] = SKIN, 2
                y += 1
        outer = -1 if xs is cols or xs[0] == cols[0] else 1
        end = 0 if outer < 0 else -1
        for x, y in [*zip(xs, top), (xs[end] + outer, top[end]), (xs[end] + 2 * outer, top[end] - 1)]:
            if part[y, x] == SKIN:
                part[y, x], tone[y, x] = LASH, 5
    return part, tone


def teeth(part, tone):
    """An open mouth at the size of the art: a row of upper teeth, dark
    below, and the tongue if there's room."""
    part, tone = part.copy(), tone.copy()
    inside = np.isin(part, (TEETH, MOUTH, TIE))
    cols = np.flatnonzero(inside.any(0))
    if not len(cols):
        return part, tone
    tall = inside.sum(0)
    big = tall.max()
    grin = (part == TEETH).sum() > 0.45 * inside.sum()
    for x in cols:
        rows = np.flatnonzero(inside[:, x])
        n = len(rows)
        if big <= 3 and grin:
            upper = n
        elif big <= 2:
            upper = 0
        else:
            upper = 0 if x in (cols[0], cols[-1]) and n < 3 else min(max(1, round(n * 0.34)), 3)
        part[rows, x] = MOUTH
        tone[rows, x] = 4
        part[rows[:upper], x] = TEETH
        tone[rows[:upper], x] = np.where(x > cols[len(cols) * 3 // 4], 3, 5)
        if big >= 6 and n >= big - 1:
            part[rows[-2:], x] = TIE
            tone[rows[-2:], x] = 4
    return part, tone
