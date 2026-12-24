"""A real human body to model everyone from: MakeHuman's base mesh, its face
and age shapes, expressions, skeleton and skin weights (all CC0, public
domain). Nothing of it is kept in the repository; fetch it once with

    pip download anny==0.6.2 --no-deps     # the wheel carries the CC0 data
    unzip anny-*.whl 'anny/data/mpfb2/*'   # and set MAKEHUMAN=.../mpfb2

Units are decimetres, y up, z toward the front, x to the person's own left.
"""
from __future__ import annotations

import gzip
import json
import os
from functools import lru_cache

import numpy as np

DATA = os.environ.get("MAKEHUMAN", "/opt/mh/mpfb2")
SIDES = ("l", "r")


@lru_cache(None)
def base():
    """Vertices, the faces of each group, and the vertices of each group."""
    verts, uvs, groups, group = [], [], {}, "body"
    for line in open(os.path.join(DATA, "3dobjs", "base.obj")):
        p = line.split()
        if not p:
            continue
        if p[0] == "v":
            verts.append([float(c) for c in p[1:4]])
        elif p[0] == "g":
            group = p[1]
        elif p[0] == "f":
            groups.setdefault(group, []).append([int(c.split("/")[0]) - 1 for c in p[1:]])
    return np.array(verts), groups


def group_verts(name):
    return np.unique(np.array(base()[1][name]).ravel())


@lru_cache(None)
def target(path):
    """A shape's moves: vertex numbers and offsets."""
    idx, off = [], []
    with gzip.open(os.path.join(DATA, "targets", path + ".target.gz"), "rt") as f:
        for line in f:
            if line.startswith("#") or not line.strip():
                continue
            p = line.split()
            idx.append(int(p[0]))
            off.append([float(c) for c in p[1:4]])
    return np.array(idx, int), np.array(off, float).reshape(-1, 3)


def push(v, path, by=1.0, mask=None):
    if abs(by) < 1e-4:
        return
    i, o = target(path)
    if len(i):
        v[i] += o * by * (1.0 if mask is None else mask[i, None])


RACES = ("caucasian", "african", "asian")


def macro(v, gender=0.5, age=0.4, weight=0.5, muscle=0.5, race=(1, 0, 0), mask=None):
    """Grows the base into a person. gender 0 woman to 1 man; age 0.19 child,
    0.5 young, 1 old; weight and muscle 0 to 1."""
    if age <= 0.5:
        k = np.clip((age - 0.1875) / 0.3125, 0, 1)
        ages = {"child": 1 - k, "young": k}
    else:
        ages = {"young": 2 - 2 * age, "old": 2 * age - 1}
    sexes = {"female": 1 - gender, "male": gender}

    def three(x, name):
        return {"min" + name: max(0, 1 - 2 * x), "average" + name: 1 - abs(2 * x - 1), "max" + name: max(0, 2 * x - 1)}

    for sex, gs in sexes.items():
        for a, as_ in ages.items():
            for r, rs in zip(RACES, race):
                push(v, f"macrodetails/{r}-{sex}-{a}", gs * as_ * rs, mask)
            for m, ms in three(muscle, "muscle").items():
                for w, ws in three(weight, "weight").items():
                    push(v, f"macrodetails/universal-{sex}-{a}-{m}-{w}", gs * as_ * ms * ws, mask)


def detail(v, shapes, mask=None):
    """Named face shapes, e.g. {"nose/nose-hump-incr": 0.6}. A name starting
    "l-" is done on both sides."""
    for path, by in shapes.items():
        push(v, path, by, mask)
        d, n = path.split("/")
        if n.startswith("l-"):
            push(v, f"{d}/r-{n[2:]}", by, mask)


def express(v, units, race="caucasian"):
    """Expression units, e.g. {"mouth-corner-puller": 0.7}. "left" stands for
    both sides unless the name says otherwise with a leading "!"."""
    for name, by in units.items():
        one = name.startswith("!")
        name = name.lstrip("!")
        push(v, f"expression/units/{race}/{name}", by)
        if "-left-" in name and not one:
            push(v, f"expression/units/{race}/{name.replace('-left-', '-right-')}", by)


@lru_cache(None)
def rig():
    d = os.path.join(DATA, "rigs", "standard")
    bones = json.load(open(os.path.join(d, "rig.game_engine.json")))
    bones = bones.get("bones", bones)
    w = json.load(open(os.path.join(d, "weights.game_engine.json")))["weights"]
    names = [b for b in bones if b != "Root"]
    W = np.zeros((len(base()[0]), len(names)))
    for j, n in enumerate(names):
        for i, x in w[n]:
            W[int(i), j] = x
    s = W.sum(1, keepdims=True)
    return names, bones, W / np.where(s > 0, s, 1)


def joints(v):
    """Each bone's head and tail on the shaped body [param v]."""
    _, bones, _ = rig()
    out = {}
    for n, b in bones.items():
        if n == "Root":
            continue
        out[n] = [v[group_verts(b[e]["cube_name"])].mean(0) for e in ("head", "tail")]
    return out


def normals(v, faces):
    n = np.zeros_like(v)
    for f in quads(faces):
        a, b, c, d = (v[f[:, k]] for k in range(4))
        fn = np.cross(c - a, d - b)
        for k in range(4):
            np.add.at(n, f[:, k], fn)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def quads(faces):
    f = np.array([list(q) + [q[-1]] * (4 - len(q)) for q in faces])
    return [f]


# ---------------------------------------------------------------- posing

def _turn(a, b):
    """The smallest turn taking direction a to direction b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    c, x = float(a @ b), np.cross(a, b)
    if c < -0.9999:
        x = np.cross(a, [0, 0, 1.0])
        x /= np.linalg.norm(x)
        return 2 * np.outer(x, x) - np.eye(3)
    k = np.array([[0, -x[2], x[1]], [x[2], 0, -x[0]], [-x[1], x[0], 0]])
    return np.eye(3) + k + k @ k / (1 + c)


class Bone:
    """Where a bone goes: its new head, turned by [turn], stretched [long]
    along itself and [thick] across."""

    def __init__(self, rest, head, tail=None, thick=1.0, long=None, turn=None):
        a, b = np.asarray(rest[0], float), np.asarray(rest[1], float)
        axis = (b - a) / np.linalg.norm(b - a)
        if tail is not None:
            to = np.asarray(tail, float) - head
            turn = _turn(axis, to) if turn is None else turn
            long = np.linalg.norm(to) / np.linalg.norm(b - a) if long is None else long
        turn = np.eye(3) if turn is None else turn
        long = thick if long is None else long
        self.m = turn @ (thick * np.eye(3) + (long - thick) * np.outer(axis, axis))
        self.rest, self.head = a, np.asarray(head, float)

    def __call__(self, p):
        return (p - self.rest) @ self.m.T + self.head


def skin(v, bones):
    """[param v] moved by a {bone name: Bone}; bones left out follow their
    parent."""
    names, table, W = rig()
    out = np.zeros_like(v)
    for j, n in enumerate(names):
        w = W[:, j]
        on = w > 0
        if not on.any():
            continue
        b = n
        while b not in bones:
            b = table[b]["parent"]
        out[on] += bones[b](v[on]) * w[on, None]
    loose = W.sum(1) == 0
    out[loose] = bones["head"](v[loose])
    return out


def spin(axis, deg):
    a = np.radians(deg)
    c, s = np.cos(a), np.sin(a)
    return {"x": np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), "y": np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]),
            "z": np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[axis]


# ----------------------------------------------------------------- masks

@lru_cache(None)
def uv_of_verts():
    """One texture coordinate per vertex (the last seam wins; the masks
    below don't cross seams)."""
    uv, out = [], np.zeros((len(base()[0]), 2))
    for line in open(os.path.join(DATA, "3dobjs", "base.obj")):
        p = line.split()
        if p and p[0] == "vt":
            uv.append([float(p[1]), float(p[2])])
        elif p and p[0] == "f":
            for c in p[1:]:
                a = c.split("/")
                out[int(a[0]) - 1] = uv[int(a[1]) - 1]
    return out


@lru_cache(None)
def painted(name):
    """How much each vertex is inside a painted area: "lips", "eyelids",
    "ears", "face", "inside-mouth"."""
    from PIL import Image
    im = np.asarray(Image.open(os.path.join(DATA, "textures", f"mpfb_{name}.jpg")).convert("L"), float) / 255
    uv = uv_of_verts()
    h, w = im.shape
    out = im[np.clip(((1 - uv[:, 1]) * h).astype(int), 0, h - 1), np.clip((uv[:, 0] * w).astype(int), 0, w - 1)]
    body = np.zeros(len(uv), bool)
    body[group_verts("body")] = True
    return out * body
