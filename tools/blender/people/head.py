"""Heads: a face with its mood, hair and beards laid on lock by lock, hats
and glasses. Everything sits on the same skull, so any hair or hat fits any
face. Units and axes as in human.py."""
from __future__ import annotations

import math
from functools import lru_cache

import numpy as np

import human as H
from parts import *

UP = np.array([0.0, 1.0, 0.0])
## The middle of the skull, and its half width, height and depth.
SKULL = np.array([0.0, 6.52, 0.52])
SIZE = np.array([0.735, 0.90, 0.985])
EYE_Y = 6.345


# ------------------------------------------------------------------ face

@lru_cache(None)
def _plain():
    v = H.base()[0].copy()
    H.macro(v)
    return v


@lru_cache(None)
def _low():
    """1 on the face and jaw, fading to 0 up the skull and round the back:
    where one person's head may differ from another's."""
    v = _plain()
    up = np.clip((6.95 - v[:, 1]) / 0.35, 0, 1)
    front = np.clip((v[:, 2] - 0.0) / 0.45, 0, 1)
    # clothes are cut for the common shoulders
    neck = np.clip((v[:, 1] - 4.95) / 0.35, 0, 1)
    return neck * up * np.where(v[:, 1] < 5.9, 1.0, front)


def person(face=None):
    """The body and head of one person. [param face]: gender, age, weight,
    muscle, race for the whole, "shapes" for single features."""
    face = dict(face or {})
    shapes = face.pop("shapes", {})
    v = _plain().copy()
    if face:
        w = H.base()[0].copy()
        H.macro(w, **{**dict(gender=0.5, age=0.4), **face})
        # line the two up at the head's root, and keep the common skull
        w += H.joints(v)["head"][0] - H.joints(w)["head"][0]
        k = _low()[:, None]
        v = v + (w - v) * k
    # eyes a little larger than life, or they'd be lost at this size
    H.detail(v, {**EYES, **shapes})
    return v


EYES = {"eyes/l-eye-scale-incr": 0.75, "eyes/l-eye-height2-incr": 0.6, "eyes/l-eye-height1-incr": 0.35, "eyes/l-eye-height3-incr": 0.35}
MOODS = {
    "neutral": {"mouth-corner-puller": 0.45, "eyebrows-left-up": 0.15},
    "happy": {"mouth-corner-puller": 0.95, "eye-left-slit": 0.45, "mouth-part-later": 0.35, "eyebrows-left-up": 0.2},
    "sad": {"mouth-depression": 0.6, "eyebrows-left-inner-up": 1.0, "eye-left-slit": 0.3},
    "surprised": {"mouth-open": 0.38, "eye-left-opened-up": 0.8, "eyebrows-left-up": 1.0, "eyebrows-left-inner-up": 0.5},
    "laugh": {"mouth-corner-puller": 0.9, "mouth-open": 0.42, "eye-left-closure": 0.55, "eye-left-slit": 0.4,
              "eyebrows-left-up": 0.4, "mouth-upward-retraction": 0.3},
    "thinking": {"mouth-compression": 0.4, "!eyebrows-right-up": 0.9, "!eyebrows-left-down": 0.4, "!mouth-retraction": 0.3},
    "stern": {"mouth-compression": 0.5, "mouth-depression": 0.35, "eyebrows-left-down": 1.0, "eye-left-slit": 0.45},
}
BLINK = {"eye-left-closure": 1.0}
TALK = {"mouth-open": 0.24}


def express(v, mood="neutral", frame="still"):
    v = v.copy()
    units = dict(MOODS[mood])
    if frame == "blink":
        units.pop("eye-left-opened-up", 0)
        units.pop("eye-left-slit", 0)
        units.update(BLINK)
    elif frame == "talk":
        units["mouth-open"] = units.get("mouth-open", 0) + TALK["mouth-open"]
        units.pop("mouth-compression", 0)
    H.express(v, units)
    return v


@lru_cache(None)
def _faces():
    """The body's faces above the chest, and which part each is."""
    v, g = H.base()
    f = np.array([list(q) + [q[-1]] * (4 - len(q)) for q in g["body"]])
    y = _plain()[f][:, :, 1].mean(1)
    lips, mouth = H.painted("lips")[f].mean(1), H.painted("inside-mouth")[f].mean(1)
    part = np.full(len(f), SKIN)
    part[lips > 0.45] = LIP
    part[(mouth > 0.5) & (lips <= 0.45)] = MOUTH
    return f, part, y


def add_face(sc, v, place, neck=True, detail=1):
    """The head and neck of [param v]; [param place] puts a point of it in
    the scene."""
    f, part, y = _faces()
    x = np.abs(_plain()[f][:, :, 0]).mean(1)
    on = (y > 5.25) | (y > 4.35) & (x < 0.85) if neck else y > 5.05
    bind = _plain()
    p = place(v)
    sc.add(p, f[on].tolist(), part[on], bind, subdiv=detail)
    g = H.base()[1]
    for side, k in ((1, "helper-l-eye"), (-1, "helper-r-eye")):
        # part of the ball each spot is, by how far it looks from straight out
        i = H.group_verts(k)
        c = v[i].mean(0)
        fs = g[k]
        sc.add(p, fs, WHITE, v - c + [side * 20.0, 0, 0], subdiv=2)
    for k, part_ in (("helper-upper-teeth", TEETH), ("helper-lower-teeth", TEETH), ("helper-tongue", TIE)):
        sc.add(p, g[k], part_, v)
    for k in ("helper-l-eyelashes-1", "helper-r-eyelashes-1"):
        sc.add(p, g[k], LASH, v)


# ------------------------------------------------------------------ hair

def _rand(n, seed):
    return np.random.default_rng(seed).random(n)


@lru_cache(None)
def _scalp_points():
    """Points spread evenly over the head's skin, with their way out."""
    f, _, y = _faces()
    v = _plain()
    q = f[y > 5.2]
    nrm = H.normals(v, f.tolist())
    a = np.linalg.norm(np.cross(v[q[:, 2]] - v[q[:, 0]], v[q[:, 3]] - v[q[:, 1]]), axis=1)
    rng = np.random.default_rng(3)
    k = rng.choice(len(q), 30000, p=a / a.sum())
    s, t = rng.random((2, 30000, 1))
    mixv = lambda z: (z[q[k, 0]] * (1 - s) + z[q[k, 1]] * s) * (1 - t) + (z[q[k, 3]] * (1 - s) + z[q[k, 2]] * s) * t
    n = mixv(nrm)
    return mixv(v), n / np.linalg.norm(n, axis=1, keepdims=True), (q[k], s, t)


def on_face(v, roots):
    """The same spots on another face (or another mood)."""
    q, s, t = roots
    return (v[q[:, 0]] * (1 - s) + v[q[:, 1]] * s) * (1 - t) + (v[q[:, 3]] * (1 - s) + v[q[:, 2]] * s) * t


def hairline(p, high=0.0):
    """True where hair grows: over the forehead's line, behind the temples
    and round to the nape."""
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2] - SKULL[2]
    front = 6.98 + high - 0.10 * (x / 0.5) ** 2 + 0.05 * np.sin(p[:, 0] * 9)
    line = np.where(z > 0.42, front, np.where(z > 0.12, 6.98 + high - (0.42 - z) * 1.7, np.where(z > -0.18, 6.42, 5.75 + (z + 0.18) * 0.2)))
    burn = (z > 0.08) & (z < 0.30) & (y > 6.12)
    ear = (x > 0.70) & (z > -0.25) & (z < 0.14) & (y < 6.52)
    return ((y > line) | burn) & ~ear


def locks(roots, out, comb, length, radius=0.055, steps=9, fall=0.5, lift=0.05, seed=1, stray=0.12, keep=None, taper=0.75):
    """Hair, a lock at a time: from each root a tube is laid along the way
    it's combed ([param comb]: the direction at a point), hugging the skull
    and pulled down by [param fall] as it leaves it. Gives vertices, faces."""
    n = len(roots)
    rng = np.random.default_rng(seed)
    length = np.broadcast_to(np.asarray(length, float), (n,)) * (0.8 + 0.4 * rng.random(n))
    p, path = roots + out * 0.02, [roots - out * 0.03]
    d = out * 0.35 + comb(roots) + rng.normal(0, stray, (n, 3))
    bend = rng.normal(0, stray * 0.5, (n, 3))
    for k in range(steps):
        path.append(p)
        d = d / np.linalg.norm(d, axis=1, keepdims=True)
        p = p + d * (length / steps)[:, None]
        # stay out of the head
        rel = (p - SKULL) / (SIZE + lift)
        r = np.linalg.norm(rel, axis=1, keepdims=True)
        inside = (r < 1) & (p[:, 1:2] > 5.75)
        p = np.where(inside, SKULL + rel / np.maximum(r, 1e-6) * (SIZE + lift), p)
        if keep is not None:
            p = keep(p)
        d = d * 0.75 + comb(p) * 0.45 - UP * fall * (0.2 + k / steps) + bend
    return tubes(np.array(path), radius * (0.75 + 0.5 * rng.random(n)), taper)


def tubes(path, radius, taper=0.75, sides=5):
    """[param path]: steps x tubes x 3."""
    s, n, _ = path.shape
    t = np.gradient(path, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=2, keepdims=True), 1e-9)
    side = np.cross(t, UP + np.array([0.01, 0, 0.02]))
    side /= np.maximum(np.linalg.norm(side, axis=2, keepdims=True), 1e-9)
    up = np.cross(side, t)
    u = np.linspace(0, 1, s)
    r = np.asarray(radius)[None, :] * (np.minimum(1, 0.55 + u * 3) * (1 - np.clip((u - 0.45) / 0.55, 0, 1) ** 1.6 * taper))[:, None]
    a = np.arange(sides) * 2 * math.pi / sides
    ring = path[:, :, None] + r[:, :, None, None] * (np.cos(a)[None, None, :, None] * side[:, :, None] + np.sin(a)[None, None, :, None] * up[:, :, None])
    i = np.arange(s * n * sides).reshape(s, n, sides)
    j = np.roll(i, -1, axis=2)
    f = np.stack([i[:-1], j[:-1], j[1:], i[1:]], -1).reshape(-1, 4)
    ends = i[-1][:, ::-1]
    return ring.reshape(-1, 3), f.tolist() + ends.tolist()


def ball(c, r, squash=(1, 1, 1), n=16, turn=None):
    th, ph = np.meshgrid(np.linspace(0, math.pi, n), np.arange(2 * n) * math.pi / n, indexing="ij")
    p = np.stack([np.sin(th) * np.cos(ph), np.cos(th), np.sin(th) * np.sin(ph)], -1).reshape(-1, 3) * r * np.array(squash)
    if turn is not None:
        p = p @ turn.T
    i = np.arange(n * 2 * n).reshape(n, 2 * n)
    j = np.roll(i, -1, 1)
    return p + c, np.stack([i[:-1], j[:-1], j[1:], i[1:]], -1).reshape(-1, 4).tolist()


def _pick(mask, n, seed=5):
    i = np.flatnonzero(mask)
    return i[np.random.default_rng(seed).permutation(len(i))[:n]]


def _tangent(p, d):
    """Direction d laid flat on the skull at p."""
    n = (p - SKULL) / SIZE ** 2
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    d = np.broadcast_to(np.asarray(d, float), p.shape)
    d = d - n * (d * n).sum(1, keepdims=True)
    return d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-6)


PART_X = 0.26


def _side_part(p):
    """Combed across from a parting on their left, back at the sides."""
    x = p[:, 0:1]
    over = np.where(x > PART_X, 1.0, -1.0) * np.array([[1.0, 0, 0]])
    top = np.clip((p[:, 1:2] - 6.85) / 0.35, 0, 1)
    side = np.array([[0, -0.75, -0.55]])
    return _tangent(p, over * top * 0.9 + side * (1.15 - top) + np.array([[0, 0, 0.25]]) * top)


def _swept(p):
    """From a middle parting down behind the ears."""
    x = np.sign(p[:, 0:1] - 0.05)
    top = np.clip((p[:, 1:2] - 6.7) / 0.5, 0, 1)
    return _tangent(p, x * np.array([[1.0, 0, 0]]) * top + np.array([[0, -0.9, -0.45]]) * (1.1 - top) + np.array([[0, 0, -0.35]]))


def _parted(p):
    """From a parting on their left, over the crown and down in front of the
    shoulders."""
    x = np.where(p[:, 0:1] > PART_X, 1.0, -1.0)
    top = np.clip((p[:, 1:2] - 6.7) / 0.5, 0, 1)
    return _tangent(p, x * np.array([[1.0, 0, 0]]) * top + np.array([[0, -0.9, -0.12]]) * (1.1 - top) + np.array([[0, 0, -0.12]]))


def _back(to):
    def comb(p):
        return _tangent(p, np.asarray(to) - p)
    return comb


def _any_way(p):
    k = p * 7.0
    return _tangent(p, np.stack([np.sin(k[:, 1] * 1.7 + k[:, 2]), 0.35 + 0.4 * np.sin(k[:, 0] * 1.3), np.cos(k[:, 0] + k[:, 1])], 1))


def _cap():
    """The scalp itself, a shade of hair under the locks."""
    f, _, y = _faces()
    v = _plain()
    c = v[f].mean(1)
    on = (y > 5.6) & hairline(c, 0.05)
    n = H.normals(v, f.tolist())
    return v + n * 0.035, f[on].tolist()


def _hug(p):
    """Combed flat: hair can't stand off the skull."""
    rel = (p - SKULL) / (SIZE + 0.09)
    r = np.linalg.norm(rel, axis=1, keepdims=True)
    return np.where((r > 1) & (p[:, 1:2] < 7.42), SKULL + rel / np.maximum(r, 1e-6) * (SIZE + 0.09), p)


def _shoulders(p):
    """Long hair lies on the shoulders and chest instead of in them."""
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    top = 4.55 - 0.42 * np.clip(np.abs(x) - 0.55, 0, 2)
    deep = (y < top + 0.1) & (np.abs(z - 0.1) < 0.62)
    p = p.copy()
    p[:, 2] = np.where(deep, np.where(z > 0.12, 0.74, -0.62), z)
    return p


def _waves(v):
    """Loose waves, deeper toward the ends and out of step from side to side."""
    down = np.clip((6.55 - v[:, 1]) / 1.3, 0, 1)
    turn = v[:, 1] * 5.2 + np.arctan2(v[:, 0], v[:, 2] - SKULL[2] + 0.5) * 1.3
    v = v.copy()
    v[:, 0] += np.sign(v[:, 0]) * down * (0.10 + 0.13 * np.sin(turn))
    v[:, 2] += 0.12 * down * np.cos(turn)
    return v


def _either_side(p):
    """Down in front of the shoulders, clear of the throat."""
    p = _shoulders(p)
    low = np.clip((5.75 - p[:, 1]) / 0.5, 0, 1) * (p[:, 2] > -0.1)
    out = np.where(p[:, 0] > 0, 1.0, -1.0) * np.maximum(np.abs(p[:, 0]), 0.66)
    p[:, 0] += (out - p[:, 0]) * low
    return p


def hair(style, hat=False):
    """[(vertices, faces, part)] of a hair style; [param hat]: the hat's
    crown covers what's above the band."""
    out = _hair(style, hat)
    if not hat:
        return out
    turn = H.spin("x", -7.0)
    for k, (v, f, part) in enumerate(out):
        up = ((v - SKULL) @ turn)[:, 1] > 0.17
        if style == "wild":
            # a crown cut off leaves loose ends across the face
            up |= (v[:, 2] > SKULL[2] + 0.30) & (np.abs(v[:, 0]) < 0.80)
        f = [q for q in f if not up[q[0]]]
        out[k] = (v, f, part)
    return [o for o in out if o[1]]


def _hair(style, hat=False):
    if style == "none":
        return []
    p, n, _ = _scalp_points()
    grows = hairline(p)
    out = []

    def grow(mask, count, comb, length, seed=1, part=HAIR, **kw):
        i = _pick(mask, count, seed)
        ln = length(p[i]) if callable(length) else length
        v, f = locks(p[i], n[i], comb, ln, seed=seed, **kw)
        out.append((v, f, part))

    if style in ("bald", "balding"):
        z = p[:, 2] - SKULL[2]
        low = grows & (p[:, 1] < (6.62 if style == "bald" else 6.86) + np.clip(-z, 0, 1) * 0.12) & (z < 0.33)
        grow(low, 520, lambda q: _tangent(q, [0, -0.7, -0.8]), 0.3 if style == "bald" else 0.42, radius=0.04, lift=0.03)
        if style == "balding":
            grow(grows & (p[:, 1] > 7.0) & (z < 0.1), 60, lambda q: _tangent(q, [0.6, 0, -0.8]), 0.5, radius=0.02, lift=0.01, seed=8)
        return out
    out.append((*_cap(), HAIR))
    if style == "short":
        grow(grows, 1400, _side_part, lambda q: 0.30 + 0.32 * np.clip((q[:, 1] - 6.6) / 0.6, 0, 1), radius=0.042, lift=0.07)
    elif style == "wild":
        grow(grows, 1000, _any_way, 0.55, radius=0.055, lift=0.11, stray=0.45, fall=0.2)
        top = grows & (p[:, 1] > 6.6)
        i = _pick(top, 170, 9)
        out.append((*locks(p[i], n[i], lambda q: (q - SKULL) * 0.8 + _any_way(q) * 0.9, 0.52, radius=0.06, stray=0.4, fall=0.0, seed=4), HAIR))
    elif style == "long":
        grow(grows, 900, _swept, lambda q: 2.1 + 0.5 * (q[:, 1] - 6.0), radius=0.06, steps=16, lift=0.09, fall=0.95, stray=0.07, keep=_shoulders, taper=0.5)
    elif style == "waves":
        grow(grows, 900, _parted, lambda q: 2.75 + 0.6 * (q[:, 1] - 6.0), radius=0.062, steps=20, lift=0.10, fall=0.95, stray=0.05, keep=_either_side, taper=0.45)
        out[-1] = (_waves(out[-1][0]), *out[-1][1:])
    elif style == "bun":
        knot = np.array([0, 7.52, 0.16]) if not hat else np.array([0.44, 5.72, -0.50])
        grow(grows, 1100, _back(knot), lambda q: 0.2 + np.linalg.norm(q - knot, axis=1) * (0.62 if not hat else 0.35), radius=0.042, lift=0.05, fall=0.0, stray=0.02, keep=_hug)
        # the knot, wound round
        a = np.linspace(0, 2 * math.pi, 15)
        rings = []
        for k in range(9):
            tilt = H.spin("x", -28 if not hat else 70) @ H.spin("y", k * 40)
            r = 0.30 - 0.012 * k
            loop = np.stack([np.cos(a) * r, 0.17 * np.sin(a * 1.0 + k) * 0.6 + 0.10 * np.sin(k * 2.0), np.sin(a) * r], 1) @ tilt.T
            rings.append(loop + knot + [0, 0.12 if not hat else 0, 0])
        v, f = tubes(np.array(rings).transpose(1, 0, 2), np.full(9, 0.085), 0.0)
        out.append((v, f, HAIR))
        out.append((*ball(knot + [0, 0.12 if not hat else 0, 0], 0.30, (1, 0.8, 1)), HAIR))
    elif style == "braid":
        tie = np.array([0.45, 5.75, -0.28])
        grow(grows, 1100, lambda q: _swept(q) * 0.9 + _back(tie)(q) * 0.5, lambda q: 0.3 + np.linalg.norm(q - tie, axis=1) * 0.55, radius=0.045, lift=0.06, fall=0.12, stray=0.03, keep=_hug)
        # three strands over the left shoulder and down the front
        u = np.linspace(0, 1, 46)
        way = np.stack([np.interp(u, [0, 0.2, 0.45, 1], [0.5, 0.86, 0.98, 0.92]),
                        np.interp(u, [0, 0.2, 0.45, 1], [5.8, 5.2, 4.55, 2.95]),
                        np.interp(u, [0, 0.2, 0.45, 1], [-0.25, 0.02, 0.62, 0.86])], 1)
        strands = []
        for k in range(3):
            a = u * 2 * math.pi * 4.2 + k * 2 * math.pi / 3
            strands.append(way + np.stack([np.sin(a) * 0.12, np.zeros_like(a), np.sin(2 * a) * 0.07], 1) * (1 - 0.35 * u[:, None]))
        v, f = tubes(np.array(strands).transpose(1, 0, 2), np.full(3, 0.125), 0.25, 8)
        out.append((v, f, HAIR))
        out.append((*ball(way[-1] + [0, 0.05, 0], 0.115, (1, 0.7, 1)), TIE))
        i = np.linspace(-1, 1, 9)
        tuft = np.stack([way[-1] + np.stack([i * 0.03 * s, np.full(9, -0.06 * s), np.cos(i * 2) * 0.02 * s], 1) for s in range(6)])
        out.append((*tubes(tuft, np.full(9, 0.045), 0.6), HAIR))
    return out


# ----------------------------------------------------------------- beards

def beard(style, v):
    """A beard on face [param v] (as it is in its mood)."""
    if style == "none":
        return []
    p, n, spots = _scalp_points()
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    lip = (x < 0.05 + (y - 5.86) * -0.0 + 0.30) & (y > 5.80 - x * 0.35) & (y < 5.93 - x * 0.28) & (z > 1.1)
    chin = (y < 5.60) & (y > 5.18) & (x < 0.24) & (z > 0.85)
    cheek = 5.72 + np.clip(x - 0.28, 0, 1) * 1.35
    jaw = (y < np.minimum(cheek, 6.25)) & (y > 5.2 + np.clip(1.2 - z, 0, 1) * 0.12) & (z > 0.62) & ~((x < 0.27) & (y > 5.57) & (z > 1.1))
    burn = (z > 0.60) & (z < 0.82) & (y > 5.6) & (y < 6.35) & (x > 0.5)
    at = on_face(v, spots)
    out = []

    def grow(mask, count, comb, length, seed=2, **kw):
        i = _pick(mask, count, seed)
        out.append((*locks(at[i], n[i], comb, length(p[i]) if callable(length) else length, seed=seed, **kw), BEARD))

    side = lambda q: np.stack([np.sign(q[:, 0]) * 0.9, np.full(len(q), -0.45), np.full(len(q), 0.15)], 1)
    down = lambda q: np.stack([-q[:, 0] * 0.45, np.full(len(q), -1.0), np.full(len(q), 0.12)], 1)
    grow(lip, 170, side, 0.24 if style != "mustache" else 0.33, radius=0.034, fall=0.15, steps=6, stray=0.06)
    if style == "goatee":
        grow(chin, 520, down, lambda q: 0.36 - 0.75 * np.abs(q[:, 0]), radius=0.045, fall=0.3, steps=6, stray=0.04)
    elif style == "short":
        grow(jaw | burn, 900, down, 0.24, radius=0.034, fall=0.25, steps=5, stray=0.1)
    elif style == "long":
        grow(jaw | burn, 900, down, lambda q: 0.35 + 1.25 * np.clip((1.05 - np.abs(q[:, 0]) * 1.1) * (q[:, 2] - 0.3), 0, 1), radius=0.045,
             fall=0.35, steps=12, stray=0.06, taper=0.6)
    return out


# ------------------------------------------------------------------ hats

def lathe(rows, n=56, bend=None, center=SKULL, tilt=-7.0):
    """A shape turned round the head: rows of (half width, half depth, height
    above the ears), from the top or the rim. [param bend] moves the points:
    (angle from the front, row number, point) -> point."""
    a = np.arange(n) * 2 * math.pi / n
    pts = []
    for k, (rx, rz, y) in enumerate(rows):
        p = np.stack([np.sin(a) * rx, np.full(n, float(y)), np.cos(a) * rz], 1)
        pts.append(p if bend is None else bend(a, k, p))
    p = np.concatenate(pts) @ H.spin("x", tilt).T + center
    i = np.arange(len(rows) * n).reshape(len(rows), n)
    j = np.roll(i, -1, 1)
    return p, np.stack([i[:-1], i[1:], j[1:], j[:-1]], -1).reshape(-1, 4).tolist() + [i[0].tolist()]


def _round_top(rx, rz, y0, y1, n=7, flat=2.2):
    """Rows of a crown closing in a rounded top, top first."""
    t = np.linspace(0.06, 1, n)
    return [(rx * x, rz * x, y0 + (y1 - y0) * (1 - x ** flat)) for x in np.sin(t * math.pi / 2)]


## Hats that leave the crown of the head (and its hair) showing.
OPEN = ("", "none", "headband", "headphones", "crown")
W, Z = 0.845, 1.075  # a hat's inside: the skull and the hair on it


def hat(kind):
    """[(vertices, faces, part, subdivisions)] of a hat."""
    out = []

    def add(shape, part=HAT, sub=1):
        out.append((*shape, part, sub))

    def band(y0, y1, gx=0.03, part=BAND, taper=0.0, **kw):
        add(lathe([(W + gx - taper, Z + gx - taper, y1), (W + gx, Z + gx, y0)], **kw), part, 0)

    def crown(h, top=0.80, y0=0.28, bend=None, flat=5.0, **kw):
        t = np.linspace(0, 1, 7)
        rows = _round_top(W * top, Z * top, y0 + h - 0.12, y0 + h, 5, flat)
        rows += [(W * (top + (1 - top) * k ** 0.8), Z * (top + (1 - top) * k ** 0.8), y0 + (h - 0.12) * (1 - k)) for k in t[1:]]
        add(lathe(rows, bend=bend, **kw))

    def brim(wide, y=0.28, droop=0.05, bend=None, deep=None):
        deep = wide if deep is None else deep
        t = np.linspace(0, 1, 6)
        rows = [(W + wide * k, Z + deep * k, y - droop * k * k) for k in t]
        rows += [(r[0], r[1], r[2] - 0.05) for r in rows[::-1]]
        v, f = lathe(rows, bend=bend)
        add((v, f[:-1]))

    def pinch(front=0.16, crease=0.16, h=1.0):
        """A felt crown dented at the front and creased along the top."""
        def b(a, k, p):
            p = p.copy()
            up = np.clip((p[:, 1] - 0.35) / (h * 0.7), 0, 1)
            side = np.exp(-((np.abs(a - math.pi) - 2.5) / 0.35) ** 2)
            p[:, 0] *= 1 - front * side * up * 2.0
            p[:, 1] -= crease * np.exp(-(p[:, 0] / 0.20) ** 2) * np.clip((up - 0.6) / 0.4, 0, 1)
            p[:, 1] += 0.06 * up * np.cos(a)
            return p
        return b

    if kind == "wide":
        crown(0.92, 0.88, flat=2.6)
        band(0.27, 0.45)
        brim(0.92, droop=0.13, bend=lambda a, k, p: p + np.outer(np.cos(2 * a) * -0.05 * min(k, 11 - k) / 5, UP))
    elif kind == "fedora":
        crown(0.88, 0.80, bend=pinch(0.12, 0.2, 0.88), flat=4)
        band(0.27, 0.47)
        brim(0.46, droop=0.02, bend=lambda a, k, p: p + np.outer(-np.cos(a) * 0.10 * min(k, 11 - k) / 5, UP))
    elif kind == "cowboy":
        crown(1.0, 0.80, bend=pinch(0.14, 0.26, 1.0), flat=5)
        band(0.27, 0.41)

        def curl(a, k, p):
            t = min(k, 11 - k) / 5
            s = np.abs(np.sin(a)) ** 3
            p = p.copy()
            p[:, 0] *= 1 - 0.16 * s * t
            p[:, 1] += 0.52 * s * t ** 2 - 0.12 * np.abs(np.cos(a)) * t
            return p
        brim(0.86, droop=0.0, bend=curl)
    elif kind == "campaign":
        def peak(a, k, p):
            # the Montana pinch: four dents drawing up to a point
            p = p.copy()
            up = np.clip((p[:, 1] - 0.3) / 0.95, 0, 1)
            four = 0.5 + 0.5 * np.cos(4 * a)
            p[:, [0, 2]] *= (1 - (0.42 - 0.24 * four) * up ** 1.2)[:, None]
            return p
        crown(1.12, 0.82, bend=peak, flat=2.4)
        band(0.27, 0.36, 0.035)
        brim(0.86, droop=-0.02)
    elif kind == "bowler":
        add(lathe(_round_top(W * 1.0, Z * 1.0, 0.28, 1.20, 9, 2.6)))
        band(0.27, 0.42, 0.03)
        brim(0.34, droop=-0.10, bend=lambda a, k, p: p + np.outer(np.abs(np.sin(a)) * 0.10 * min(k, 11 - k) / 5, UP))
    elif kind == "top":
        crown(1.30, 1.02, flat=14)
        band(0.27, 0.52)
        brim(0.36, droop=-0.04, bend=lambda a, k, p: p + np.outer(np.abs(np.sin(a)) * 0.10 * min(k, 11 - k) / 5, UP))
    elif kind in ("cap", "painter_cap"):
        puff = 1.0
        add(lathe(_round_top(W * 1.02, Z * 1.02, 0.16, puff, 9, 3.0 if kind != "cap" else 3.8) + [(W * 1.01, Z * 1.01, 0.05)]))
        # the bill, curved over the brow
        a, t = np.linspace(-1.05, 1.05, 15), np.linspace(0, 1, 7)
        A, T = np.meshgrid(a, t, indexing="ij")
        reach = (0.62 if kind == "cap" else 0.46) * np.sqrt(np.clip(1 - (A / 1.12) ** 2, 0, 1)) * T
        p = np.stack([np.sin(A) * (W + reach * 0.35), 0.14 - (0.13 if kind == "cap" else 0.16) * T - 0.12 * (A / 1.05) ** 2 * T, np.cos(A) * Z + reach], -1).reshape(-1, 3)
        q = p - [0, 0.05, 0]
        i = np.arange(15 * 7).reshape(15, 7)
        f = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
        rot = H.spin("x", -7).T
        add((np.concatenate([p, q]) @ rot + SKULL, f.tolist() + (f[:, ::-1] + len(p)).tolist()), BAND if kind == "cap" else HAT)
        if kind == "cap":
            add(ball(np.array([0, puff + 0.01, 0]) @ rot + SKULL, 0.06, (1, 0.5, 1), 8), HAT, 0)
            # the seams between its panels
            u = np.linspace(0.12, 1, 14)
            for turn in (-1.05, 0.0, 1.05):
                r = np.sin(np.arccos(np.clip(1 - u, 0, 1)))
                line = np.stack([np.sin(turn) * W * 1.03 * r, 0.16 + (puff - 0.16) * (1 - r ** 3.8), np.cos(turn) * Z * 1.03 * r], 1)
                add(tubes((line @ rot + SKULL)[:, None], [0.022], 0.2), BAND, 0)
    elif kind in ("beanie", "toboggan"):
        rib = lambda a, k, p: p * (1 + 0.022 * np.cos(26 * a) * (k > 1))[:, None] ** np.array([1, 0, 1])
        add(lathe(_round_top(W * 1.05, Z * 1.03, 0.22, 1.10 if kind == "beanie" else 1.16, 10, 2.1), 104, rib))
        cuff = lathe([(W * 1.04, Z * 1.02, 0.42), (W * 1.12, Z * 1.09, 0.40), (W * 1.13, Z * 1.10, 0.10), (W * 1.04, Z * 1.02, 0.07)], 104, rib)
        add((cuff[0], cuff[1][:-1]), HAT if kind == "beanie" else BAND, 0)
        if kind == "toboggan":
            p, f = ball(SKULL + [0, 1.30, -0.12], 0.27, n=20)
            rng = np.random.default_rng(2)
            c = SKULL + [0, 1.30, -0.12]
            add((c + (p - c) * (1 + 0.16 * rng.random((len(p), 1))), f), BAND, 0)
    elif kind == "helmet":
        shell = _round_top(W * 1.13, Z * 1.09, 0.02, 1.15, 11, 2.2)
        add(lathe(shell))
        lip = lathe([(W * 1.13, Z * 1.09, 0.06), (W * 1.18, Z * 1.15, 0.0), (W * 1.13, Z * 1.09, -0.04)])
        add((lip[0], lip[1][:-1]))
        for x in (-0.34, 0.0, 0.34):
            t = np.linspace(-0.55, 0.55, 9)
            top = np.stack([np.full(9, x), 1.14 * np.sqrt(np.clip(1 - (x / 1.0) ** 2 - (t / 1.18) ** 2, 0, 1)) + 0.01, t], 1) @ H.spin("x", -7).T + SKULL
            add(tubes(top[:, None], [0.045], 0.3), DOT, 0)
        for s in (-1, 1):
            strap = np.array([[s * 0.84, 6.45, 0.75], [s * 0.72, 5.9, 0.80], [s * 0.42, 5.32, 0.95], [0, 5.16, 1.10]])
            u = np.linspace(0, 3, 14)
            add(tubes(np.stack([np.interp(u, range(4), strap[:, c]) for c in range(3)], 1)[:, None], [0.035], 0), LEATHER, 0)
    elif kind == "bike":
        # a cycling helmet: longer behind, vented along the top, with a band
        # in the bike's own color round its rim
        back = lambda a, k, p: p * np.where(p[:, 2:] < 0, 1.10, 1.0) ** np.array([0, 0, 1])
        add(lathe(_round_top(W * 1.12, Z * 1.08, 0.20, 1.17, 11, 2.3), bend=back))
        rim = lathe([(W * 1.12, Z * 1.08, 0.24), (W * 1.17, Z * 1.13, 0.20), (W * 1.17, Z * 1.13, 0.06), (W * 1.10, Z * 1.06, 0.02)], bend=back)
        add((rim[0], rim[1][:-1]), BAND)
        # the vents: one pair up over the crown, one along each side
        for x, spans in ((0.30, ((-0.62, 0.70),)), (0.80, ((-0.92, -0.16), (0.10, 0.66)))):
            for z0, z1 in spans:
                t = np.linspace(z0, z1, 9)
                up = 0.20 + 0.97 * np.clip(1 - (x / 0.95) ** 2 - (t / 1.24) ** 2, 0, 1) ** 0.45 + 0.02
                for s in (-1, 1):
                    slot = np.stack([np.full(9, s * x), up, t], 1) @ H.spin("x", -7).T + SKULL
                    add(tubes(slot[:, None], [0.07], 0.3), STEEL, 0)
        for s in (-1, 1):
            strap = np.array([[s * 0.86, 6.50, 0.55], [s * 0.74, 5.9, 0.72], [s * 0.42, 5.32, 0.95], [0, 5.16, 1.10]])
            u = np.linspace(0, 3, 14)
            add(tubes(np.stack([np.interp(u, range(4), strap[:, c]) for c in range(3)], 1)[:, None], [0.05], 0), WIRE, 0)
    elif kind == "headband":
        wrap = lathe([(W * 0.99, Z * 0.99, 0.50), (W * 1.04, Z * 1.02, 0.42), (W * 1.04, Z * 1.02, 0.25), (W * 0.99, Z * 0.99, 0.18)], tilt=-12)
        add((wrap[0], wrap[1][:-1]))
    elif kind == "scarf":
        add(lathe(_round_top(W * 1.05, Z * 1.04, 0.16, 1.07, 10, 2.2), bend=lambda a, k, p: p + np.outer(np.where(np.cos(a) < 0, 0.45 * np.cos(a) * (k > 7), 0), UP)))
        add(ball(SKULL + [0, -0.42, -1.12], 0.13), HAT, 0)
        for s in (-1, 1):
            t = np.linspace(0, 1, 8)
            add(tubes(np.stack([s * 0.22 * t, 6.05 - 0.62 * t, -0.62 - 0.05 * t], 1)[:, None], [0.13], 0.2), HAT, 0)
    elif kind == "bucket":
        crown(0.84, 0.88, y0=0.30, flat=6)
        band(0.30, 0.47)
        brim(0.42, y=0.30, droop=0.0, bend=lambda a, k, p: p - np.outer(np.full(len(a), 0.34 * (min(k, 11 - k) / 5) ** 0.8), UP))
    elif kind == "toque":
        rib = lambda a, k, p: p * (1 + 0.02 * np.cos(20 * a))[:, None] ** np.array([1, 0, 1])
        add(lathe([(W * 1.0, Z * 1.0, 0.70), (W * 1.02, Z * 1.02, 0.18)], 100, rib))
        puff = lambda a, k, p: p + np.outer(0.07 * np.sin(5 * a + k * 0.6), UP) * (k < 8)
        add(lathe(_round_top(W * 1.35, Z * 1.22, 0.92, 1.36, 8, 2.5) + [(W * 1.28, Z * 1.16, 0.76), (W * 1.0, Z * 1.0, 0.66)], 80, puff))
    elif kind == "bonnet":
        def open_front(a, k, p):
            p = p.copy()
            back = np.cos(a) < 0.25
            p[:, 1] -= np.where(back, 1.05 * (k / 10) ** 2 * np.clip(0.5 - np.cos(a), 0, 1), 0)
            return p
        add(lathe(_round_top(W * 1.08, Z * 1.04, 0.22, 1.10, 11, 2.2), bend=open_front))
        a = np.linspace(-2.05, 2.05, 90)
        rings = []
        for r, z in ((0.86, 0.10), (1.02, 0.40), (1.14, 0.62)):
            fr = 1 + 0.03 * np.sin(a * 22) * (r > 1)
            rings.append(np.stack([np.sin(a) * r * fr, np.cos(a) * r * 1.02 * fr + 0.02, np.full(90, z)], 1) + SKULL)
        i = np.arange(270).reshape(3, 90)
        add((np.concatenate(rings), np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4).tolist()))
        for s in (-1, 1):
            t = np.linspace(0, 1, 8)
            add(tubes(np.stack([s * (0.80 - 0.72 * t), 6.05 - 0.98 * t, 0.70 + 0.42 * t], 1)[:, None], [0.06], 0), BAND, 0)
            add(tubes(np.stack([s * 0.16 * t, 5.05 - 0.55 * t, 1.12 - 0.02 * t], 1)[:, None], [0.07], 0), BAND, 0)
    elif kind == "headphones":
        a = np.linspace(-1.45, 1.45, 24)
        add(tubes(np.stack([np.sin(a) * 0.99, np.cos(a) * 1.06 + SKULL[1] - 0.05, np.full(24, 0.40)], 1)[:, None], [0.085], 0), BAND, 0)
        for s in (-1, 1):
            add(ball(np.array([s * 0.92, 6.28, 0.42]), 0.36, (0.42, 1, 0.85)), HAT, 0)
            add(ball(np.array([s * 1.05, 6.28, 0.44]), 0.12, (0.5, 1, 1), 8), DOT, 0)
    elif kind == "trapper":
        add(lathe(_round_top(W * 1.06, Z * 1.04, 0.2, 1.06, 10, 2.3)))
        fluff = lambda a, k, p: p * (1 + 0.03 * np.sin(a * 23 + k * 2) + 0.02 * np.sin(a * 41))[:, None] ** np.array([1, 0, 1])
        cuff = lathe([(W * 1.04, Z * 1.03, 0.52), (W * 1.17, Z * 1.13, 0.46), (W * 1.19, Z * 1.15, 0.16), (W * 1.06, Z * 1.03, 0.08)], 90, fluff)
        add((cuff[0], cuff[1][:-1]), BAND, 0)
        for s in (-1, 1):
            p, f = ball(np.array([s * 0.88, 6.08, 0.36]), 0.52, (0.36, 1.2, 0.95), 18)
            add((p + 0.03 * np.sin(p[:, [1, 2, 0]] * 31), f), BAND, 0)
    elif kind == "tassel":
        add(lathe(_round_top(W * 1.04, Z * 1.03, 0.16, 1.07, 9, 2.8) + [(W * 1.03, Z * 1.02, 0.06)]))
        band(0.06, 0.24, 0.05)
        t = np.linspace(0, 1, 12)
        cord = np.stack([0.98 * np.sin(t * 1.5), 1.08 - 0.88 * t ** 3, 0.28 * np.sin(t * 2)], 1) + SKULL
        add(tubes(cord[:, None], [0.05], 0), BAND, 0)
        for k in range(7):
            q = np.linspace(0, 1, 5)
            add(tubes((cord[-1] + np.stack([0.07 * np.sin(k * 2.1) * q, -0.45 * q, 0.07 * np.cos(k * 2.1) * q], 1))[:, None], [0.05], 0.2), BAND, 0)
    elif kind == "crown":
        n = 80
        a = np.arange(n) * 2 * math.pi / n
        tip = np.abs(((a * 7 / (2 * math.pi)) % 1) - 0.5) * 2
        crumple = 0.02 * np.sin(a * 31) + 0.015 * np.sin(a * 53)
        rows = [np.stack([np.sin(a) * W * r, np.full(n, 0.0) + y, np.cos(a) * Z * r], 1) for r, y in ((1.06, 0.30), (1.07 + crumple, 0.52), (1.08 + crumple * 2, 0.62 + 0.55 * tip ** 1.2))]
        p = np.concatenate(rows) @ H.spin("x", -7).T + SKULL
        i = np.arange(3 * n).reshape(3, n)
        j = np.roll(i, -1, 1)
        f = np.stack([i[:-1], j[:-1], j[1:], i[1:]], -1).reshape(-1, 4)
        add((p, f.tolist()), HAT, 0)
        band(0.29, 0.40, 0.07)
    return out


# --------------------------------------------------------------- glasses

def glasses(kind):
    """"round" wire glasses, "shades" (the same, dark) or "aviators"."""
    out = []
    a = np.arange(28) * 2 * math.pi / 28
    for s in (-1, 1):
        c = np.array([s * 0.30, EYE_Y - (0.02 if kind != "aviators" else 0.05), 1.47])
        if kind == "aviators":
            x = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** 0.8 * 0.25
            y = np.where(np.sin(a) > 0, np.sin(a) * 0.155, np.sin(a) * 0.235)
            x = x * (1 - 0.18 * np.clip(-np.sin(a), 0, 1)) + s * 0.03 * np.clip(-np.sin(a), 0, 1)
        else:
            x, y = np.cos(a) * 0.235, np.sin(a) * 0.205
        z = -0.55 * (np.abs(c[0] + x) - 0.1) ** 2 * 0.9
        ring = np.stack([c[0] + x, c[1] + y, c[2] + z], 1)
        path = np.concatenate([ring, ring[:2]])
        v, f = tubes(path[:, None], [0.02 if kind != "shades" else 0.03], 0)
        out.append((v, f, WIRE, 0))
        if kind != "round":
            out.append((np.concatenate([ring, [ring.mean(0) + [0, 0, 0.03]]]), [[i, (i + 1) % 28, 28] for i in range(28)], LENS, 0))
        arm = np.array([ring[0 if s > 0 else 14], [s * 0.70, EYE_Y + 0.03, 1.0], [s * 0.80, EYE_Y + 0.03, 0.45]])
        t = np.linspace(0, 2, 9)
        out.append((*tubes(np.stack([np.interp(t, range(3), arm[:, c]) for c in range(3)], 1)[:, None], [0.02], 0), WIRE, 0))
    t = np.linspace(-1, 1, 7)
    y = EYE_Y + (0.03 if kind != "aviators" else 0.07)
    out.append((*tubes(np.stack([t * 0.075, y + 0.03 * (1 - t * t), np.full(7, 1.50)], 1)[:, None], [0.018], 0), WIRE, 0))
    return out
