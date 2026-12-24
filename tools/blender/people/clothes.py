"""Clothes and packs, cut on the unposed body and carried along by its
skeleton. A garment is the body's own surface let out and smoothed until it
hangs like cloth, with collars, lapels, straps and pockets laid on top.

Every piece is (vertices, faces, part, bone, subdivisions): bone None takes
its weights from the skin under it, a name fixes it to that bone.
"""
from __future__ import annotations

import math
from functools import lru_cache

import numpy as np
from scipy.sparse import coo_matrix, diags
from scipy.spatial import cKDTree

import head as D
import human as H
from parts import *

WAIST, HEM, NECK = 0.55, -0.35, 4.72
## How far up the arm a rolled sleeve ends (0 shoulder, 1 elbow, 2 wrist).
ROLL = 1.12


@lru_cache(None)
def _net():
    n = len(H.base()[0])
    f = D._faces()[0]
    a = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 3]], f[:, [3, 0]]])
    a = a[a[:, 0] != a[:, 1]]
    m = coo_matrix((np.ones(len(a) * 2), (np.r_[a[:, 0], a[:, 1]], np.r_[a[:, 1], a[:, 0]])), (n, n)).tocsr()
    m.data[:] = 1
    return diags(1 / np.maximum(np.asarray(m.sum(1)).ravel(), 1)) @ m


@lru_cache(None)
def _along_arm():
    """For every vertex: 0 at the shoulder, 1 at the elbow, 2 at the wrist,
    more on the hand (-1 off the arms)."""
    names, _, W = H.rig()
    v = D._plain()
    J = H.joints(v)
    out = np.full(len(v), -1.0)
    for s in H.SIDES:
        arm = sum(W[:, j] for j, n in enumerate(names) if n.endswith("_" + s) and n.split("_")[0] in ("upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky"))
        a, e, w = J["upperarm_" + s][0], J["lowerarm_" + s][0], J["hand_" + s][0]
        t1 = ((v - a) @ (e - a)) / ((e - a) @ (e - a))
        t2 = ((v - e) @ (w - e)) / ((w - e) @ (w - e))
        out = np.where(arm > 0.5, np.where(t2 > 0, 1 + t2, np.minimum(t1, 1.0)), out)
    return out


@lru_cache(None)
def _along_leg():
    """0 at the hip, 1 at the knee, 2 at the ankle, more on the foot."""
    v = D._plain()
    J = H.joints(v)
    hip, knee, ankle = (J[b + "_l"][0][1] for b in ("thigh", "calf", "foot"))
    y = v[:, 1]
    return np.where(y > knee, (hip - y) / (hip - knee), 1 + (knee - y) / (knee - ankle))


def shell(v, on, out, smooth=10, part=TOP):
    """The faces where [param on] (per vertex) holds, let [param out] off the
    skin and smoothed."""
    f = D._faces()[0]
    n = H.normals(v, f.tolist())
    net = _net()
    p = v + n * np.broadcast_to(out, (len(v),))[:, None]
    for _ in range(smooth):
        p = p * 0.45 + (net @ p) * 0.55
        n2 = net @ n
        # never sink back into the skin
        gap = ((p - v) * n).sum(1, keepdims=True)
        p += n * np.maximum(0.03 - gap, 0)
        n = n2 / np.maximum(np.linalg.norm(n2, axis=1, keepdims=True), 1e-9)
    faces = f[on[f].all(1)]
    return p, faces.tolist(), part, None, 1


class Drape:
    """Lays flat pieces on a garment: give (x, y) and it finds the front (or
    the back) of the cloth there."""

    def __init__(self, piece):
        v = piece[0][np.unique(np.array(piece[1]))]
        self.front, self.back = v[v[:, 2] > 0.25], v[v[:, 2] <= 0.25]
        self.trees = {s: cKDTree(q[:, :2]) for s, q in ((1, self.front), (-1, self.back))}

    def z(self, xy, side=1):
        q = self.front if side > 0 else self.back
        d, i = self.trees[side].query(xy, k=6)
        w = 1 / (d + 0.02) ** 2
        return (q[i, 2] * w).sum(1) / w.sum(1)

    def patch(self, outline, part, side=1, lift=0.05, sub=1):
        """A strip between two edges: [[left (x, y), right (x, y)], ...]."""
        rows = np.asarray(outline, float)
        t = np.linspace(0, 1, 5)
        u = np.linspace(0, len(rows) - 1, max(len(rows), 8))
        rows = np.stack([[np.interp(u, range(len(rows)), rows[:, e, c]) for c in range(2)] for e in range(2)]).transpose(2, 0, 1)
        xy = rows[:, 0][:, None] * (1 - t)[None, :, None] + rows[:, 1][:, None] * t[None, :, None]
        k, m, _ = xy.shape
        xy = xy.reshape(-1, 2)
        z = self.z(xy, side) + side * lift
        top = np.c_[xy, z]
        low = np.c_[xy, z - side * (lift + 0.06)]
        i = np.arange(k * m).reshape(k, m)
        f = np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4)
        edge = np.r_[i[0], i[1:, -1], i[-1, -2::-1], i[-2:0:-1, 0]]
        e2 = np.roll(edge, -1)
        rim = np.stack([edge, e2, e2 + k * m, edge + k * m], 1)
        return np.concatenate([top, low]), f.tolist() + rim.tolist(), part, None, sub


class Wrap:
    """Lays straps over the shoulders: a strap runs at some (x) from the
    front at one height, up over the top and down the back to another."""

    MID = np.array([3.0, 0.22])

    def __init__(self, piece):
        i = np.unique(np.array(piece[1]))
        p = D._plain()[i] if len(piece[0]) == len(D._plain()) else piece[0][i]
        on = np.abs(p[:, 0]) < 1.75
        v = piece[0][i][on]
        r = v[:, 1:] - self.MID
        self.th = np.arctan2(r[:, 1], r[:, 0])
        self.r = np.hypot(*r.T)
        self.tree = cKDTree(np.c_[v[:, 0], self.th * 1.6])

    def strap(self, xs, wide, front, back, part, lift=0.08, n=26, sub=1):
        """[param xs]: x at the front end, on top and at the back end."""
        a = math.atan2(1.05, front - self.MID[0])
        b = -math.atan2(0.75, back - self.MID[0])
        th = np.linspace(a, b, n)
        x = np.interp(th, [b, 0.0, a], xs[::-1])
        rows = []
        for e in (-1, -0.5, 0, 0.5, 1):
            q = np.c_[x + e * wide / 2, th * 1.6]
            d, i = self.tree.query(q, k=7)
            w = 1 / (d + 0.03) ** 2
            r = (self.r[i] * w).sum(1) / w.sum(1) + lift - (0.03 if abs(e) == 1 else 0)
            rows.append(np.c_[x + e * wide / 2, self.MID[0] + np.cos(th) * r, self.MID[1] + np.sin(th) * r])
        p = np.stack(rows, 1)
        low = p * [1, 0.97, 0.9] + [0, 0.09, 0.022]
        i = np.arange(n * 5).reshape(n, 5)
        f = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
        side = []
        for c in (0, 4):
            side += np.stack([i[:-1, c], i[1:, c], i[1:, c] + n * 5, i[:-1, c] + n * 5], 1).tolist()
        return np.concatenate([p.reshape(-1, 3), low.reshape(-1, 3)]), f.tolist() + side, part, None, sub


def ring(c, rx, rz, r, part, bone=None, tilt=0.0, start=0.0, stop=2 * math.pi, n=40, sag=None):
    """A rolled edge round the neck, waist, or wherever."""
    a = np.linspace(start, stop, n)
    p = np.stack([np.sin(a) * rx, np.zeros(n) if sag is None else sag(a), np.cos(a) * rz], 1) @ H.spin("x", tilt).T + c
    v, f = D.tubes(p[:, None], [r], 0.0, 7)
    return v, f, part, bone, 0


NECK_C = np.array([0.0, 4.90, 0.10])


def folded_collar(part=COLLAR, points=0.42, gap=0.16, rise=0.30):
    """A shirt collar: up round the neck, folded over, a point either side of
    the open throat."""
    out = []
    n = 34
    a = np.linspace(gap, 2 * math.pi - gap, n)
    front = np.clip((np.cos(a) - 0.2) / 0.8, 0, 1)
    rows = []
    for k, (r, y) in enumerate(((0.72, -0.05), (0.70, rise * 0.7), (0.75, rise), (0.88, rise * 0.62), (1.06, -0.04))):
        drop = front ** 2 * points * (k / 4) ** 2 * 1.0 + front * 0.17
        wide = r + (0.10 * front * (k > 2))
        rows.append(np.stack([np.sin(a) * wide * 1.02, y - drop, np.cos(a) * wide * 0.92 + 0.02], 1) @ H.spin("x", 14).T + NECK_C)
    # the points swing out from the throat
    for k, r in enumerate(rows):
        r[:, 0] += np.sign(np.sin(a)) * front ** 3 * 0.05 * k
    p = np.concatenate(rows)
    i = np.arange(5 * n).reshape(5, n)
    f = np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4)
    out.append((p, f.tolist(), part, None, 1))
    return out


def button(d, x, y, part=BUTTON, r=0.052, lift=0.09):
    z = d.z(np.array([[x, y]]))[0] + lift
    v, f = D.ball(np.array([x, y, z]), r, (1, 1, 0.5), 8)
    return v, f, part, None, 0


def _torso_mask(neck=0.0, hem=HEM):
    v = D._plain()
    x, y, z = np.abs(v[:, 0]), v[:, 1], v[:, 2]
    # the neckline runs round the root of the neck, lower in front
    return (y > hem) & (y < 5.12)


ROLLED = ("shirt", "plaid", "vest", "suspenders", "stripes")


def top(style, v, bare=False, long_sleeves=False, coarse=False):
    """A top on body [param v]. [param bare]: no sleeves at all."""
    arm = _along_arm()
    rolled = style in ROLLED and not long_sleeves
    end = 0.12 if bare else (ROLL if rolled else 1.93)
    on = _torso_mask(0.10 if style not in ("jacket", "coat", "vneck") else 0.0) & (arm < end)
    thick = {"puffy": 0.24, "jacket": 0.14, "coat": 0.17, "sweater": 0.12, "vneck": 0.11, "shawl": 0.09}.get(style, 0.085)
    loose = np.where(arm > 0, thick * 0.95, thick)
    out = [shell(v, on, loose, 14 if style != "puffy" else 6)]
    part = np.full(len(out[0][1]), TOP)
    f = np.array(out[0][1])
    part[arm[f].mean(1) > 0.35] = SLEEVE
    out[0] = (out[0][0], out[0][1], part, None, 1)
    d = Drape(out[0])
    J = H.joints(v)
    if rolled and not bare:
        for s in H.SIDES:
            a, b = J["lowerarm_" + s]
            axis = (b - a) / np.linalg.norm(b - a)
            c = a + axis * 0.22
            turn = H._turn(np.array([0, 1.0, 0]), axis)
            t = np.arange(17) * 2 * math.pi / 16
            r = 0.47
            p = np.stack([np.cos(t) * r, 0 * t, np.sin(t) * r], 1) @ turn.T + c
            out.append((*D.tubes(p[:, None], [0.10], 0.0, 7), SLEEVE, "lowerarm_" + s, 0))
    elif not bare:
        for s in H.SIDES:
            a, b = J["lowerarm_" + s]
            axis = (b - a) / np.linalg.norm(b - a)
            c = b - axis * 0.10
            t = np.arange(17) * 2 * math.pi / 16
            p = np.stack([np.cos(t) * 0.31, 0 * t, np.sin(t) * 0.31], 1) @ H._turn(np.array([0, 1.0, 0]), axis).T + c
            out.append((*D.tubes(p[:, None], [0.075 if style != "puffy" else 0.13], 0.0, 7), SLEEVE, "lowerarm_" + s, 0))

    def placket(y0=4.3, y1=HEM + 0.15, step=0.62):
        out.append(d.patch([[(-0.11, y0), (0.11, y0)], [(-0.11, y1), (0.11, y1)]], TOP, lift=0.035, sub=0))
        for y in np.arange(y0 - 0.18, y1, -step):
            out.append(button(d, 0.0, y))

    if style in ("shirt", "plaid", "suspenders", "stripes", "vest"):
        if style != "stripes":
            placket()
            out.extend(folded_collar())
        else:
            out.append(ring(NECK_C + [0, -0.12, 0.04], 0.84, 0.72, 0.09, COLLAR, tilt=16))
    if style in ("shirt", "plaid"):
        out.append(d.patch([[(0.42, 3.55), (1.02, 3.55)], [(0.42, 2.95), (1.02, 2.95)], [(0.58, 2.80), (0.88, 2.80)]], TOP, lift=0.045))
        out.append(d.patch([[(0.40, 3.62), (1.04, 3.62)], [(0.40, 3.46), (1.04, 3.46)]], TOP, lift=0.08))
        out.append(button(d, 0.72, 3.50, lift=0.11, r=0.045))
    if style == "suspenders":
        for s in (-1, 1):
            out.append(Wrap(out[0]).strap((s * 0.74, s * 0.98, s * 0.55), 0.26, 0.6, 0.6, TOP2, 0.05))
            out.append(d.patch([[(s * 0.78 - 0.15, 2.35), (s * 0.78 + 0.15, 2.35)], [(s * 0.78 - 0.15, 2.10), (s * 0.78 + 0.15, 2.10)]], GOLD, lift=0.10, sub=0))
    if style == "vest":
        w = shell(v, _torso_mask() & (arm < 0.45), 0.17, 14, TOP2)
        out.append(w)
        d2 = Drape(w)
        for s in (-1, 1):
            out.append(d2.patch([[(s * 0.45, 1.5), (s * 1.0, 1.5)], [(s * 0.45, 1.36), (s * 1.0, 1.36)]], TOP2, lift=0.05, sub=0))
        for y in (2.0, 1.45, 0.9, 0.35):
            out.append(button(d2, 0.10, y))
    if style in ("jacket", "coat"):
        deep = 2.0 if style == "jacket" else 2.6
        wide = 0.40
        # the shirt in the V, and its collar
        out.append(d.patch([[(-0.72, 4.45), (0.72, 4.45)], [(-0.45, 3.5), (0.45, 3.5)], [(-0.05, deep), (0.05, deep)]], TOP2 if style == "jacket" else COLLAR, lift=0.03))
        out.extend(folded_collar(COLLAR, 0.36, 0.14, 0.30))
        for s in (-1, 1):
            out.append(d.patch([[(s * 0.74, 4.55), (s * 1.02, 4.50)], [(s * 0.62, 4.0), (s * 1.22, 3.95)], [(s * 0.46, 3.45), (s * 1.02, 3.35)], [(s * 0.0, deep), (s * 0.12, deep - 0.05)]], TRIM, lift=0.10))
            out.append(d.patch([[(s * 0.55, 0.75), (s * 1.18, 0.75)], [(s * 0.55, 0.52), (s * 1.18, 0.52)]], TOP, lift=0.08))
        a = ring(NECK_C + [0, 0.02, -0.02], 0.84, 0.74, 0.13, TRIM, tilt=12, start=0.85, stop=2 * math.pi - 0.85)
        out.append(a)
        for y in np.arange(deep - 0.15, HEM + 0.3, -0.75):
            out.append(button(d, 0.10, y, lift=0.07, r=0.065))
        if style == "jacket":
            out.append(d.patch([[(0.62, 3.2), (1.12, 3.24)], [(0.62, 3.08), (1.12, 3.12)]], TOP, lift=0.06, sub=0))
    if style == "sweater":
        for k in range(2):
            out.append(ring(NECK_C + [0, -0.06 + 0.10 * k, 0.05], 0.83 - 0.05 * k, 0.72 - 0.03 * k, 0.09, COLLAR, tilt=16))
        out.append(ring(np.array([0, HEM + 0.12, 0.12]), 1.62, 1.12, 0.10, TOP2, "pelvis"))
    if style == "vneck":
        for k in range(3):
            out.append(ring(NECK_C + [0, -0.08 + 0.13 * k, 0.04 + 0.035 * k], 0.74 - 0.035 * k, 0.66 - 0.02 * k, 0.10, COLLAR, tilt=14))
        out.append(d.patch([[(-0.78, 4.55), (0.78, 4.55)], [(-0.46, 3.9), (0.46, 3.9)], [(-0.02, 3.05), (0.02, 3.05)]], TOP2, lift=0.03))
        for s in (-1, 1):
            out.append(d.patch([[(s * 0.78, 4.60), (s * 0.95, 4.60)], [(s * 0.46, 3.9), (s * 0.62, 3.88)], [(s * 0.0, 3.08), (s * 0.08, 2.92)]], TRIM, lift=0.07))
        out.append(ring(np.array([0, HEM + 0.12, 0.12]), 1.60, 1.10, 0.09, TOP, "pelvis"))
    if style == "puffy":
        out.append(ring(NECK_C + [0, -0.06, 0.05], 0.84, 0.74, 0.19, TRIM, tilt=14))
        out.append(ring(NECK_C + [0, 0.18, 0.12], 0.80, 0.70, 0.16, TRIM, tilt=14))
        out.append(d.patch([[(-0.05, 4.75), (0.05, 4.75)], [(-0.05, HEM + 0.1), (0.05, HEM + 0.1)]], TOP2, lift=0.05, sub=0))
        p = out[0][0]
        tor = arm < 0.05
        y = np.where(tor, D._plain()[:, 1] / 0.62, arm * 3.4)
        n = H.normals(p, out[0][1])
        out[0] = (p + n * (0.13 * np.abs(np.sin(y * math.pi)) ** 0.6 - 0.05)[:, None], out[0][1], out[0][2], None, 1)
    if style == "blouse":
        placket(4.2, WAIST, 0.55)
        # a rounded collar, two wings
        for s in (-1, 1):
            t = np.linspace(0.05, 1.9, 9)
            rows = []
            for a in t:
                r0, r1 = 0.62, 0.62 + 0.46 * math.sin(min(a * 1.9, math.pi / 2)) ** 0.5
                q = lambda r, y: H.spin("x", 14) @ np.array([s * math.sin(a) * r, y, math.cos(a) * r * 0.92 + 0.05]) + NECK_C
                rows.append([q(r0, 0.16), q((r0 + r1) / 2, 0.10), q(r1, -0.12 - 0.10 * math.cos(a))])
            p = np.array(rows).reshape(-1, 3)
            i = np.arange(27).reshape(9, 3)
            out.append((p, np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4).tolist(), COLLAR, None, 2))
        p = out[0][0]
        n = H.normals(p, out[0][1])
        g = D._plain()
        out[0] = (p + n * (0.035 * np.sin(g[:, 0] * 15) * np.clip(1 - np.abs(g[:, 1] - 3.0) / 1.4, 0, 1) * (arm < 0) + 0.10 * np.clip(1 - np.abs(arm - 1.5) / 0.4, 0, 1))[:, None], out[0][1], out[0][2], None, 1)
    if style == "shawl":
        out.append(shawl(v))
        out.append(ring(NECK_C + [0, -0.12, 0.04], 0.84, 0.72, 0.08, TRIM, tilt=16))
    return out


def shawl(v):
    arm = _along_arm()
    p = D._plain()
    on = _torso_mask(0.15, -9) & (arm < 1.05) & (p[:, 1] > 1.6 + np.clip(1.0 - np.abs(p[:, 0]), 0, 1) * -0.4 + np.clip(p[:, 2], 0, 1) * np.abs(p[:, 0]) * 0.2)
    s = shell(v, on, 0.22, 26, SHAWL)
    q = s[0].copy()
    n = H.normals(q, s[1])
    q += n * (0.05 * np.sin(p[:, 0] * 9 + p[:, 1] * 5))[:, None]
    return q, s[1], SHAWL, None, 1


# ------------------------------------------------------------ worn on top

def pack_straps(d, garment):
    out = []
    for s in (-1, 1):
        out.append(Wrap(garment).strap((s * 1.12, s * 1.06, s * 0.7), 0.40, 1.9, 2.4, PACK, 0.12))
        out.append(d.patch([[(s * 1.09 - 0.21, 3.05), (s * 1.09 + 0.21, 3.05)], [(s * 1.10 - 0.21, 2.82), (s * 1.10 + 0.21, 2.82)]], GOLD, lift=0.19, sub=0))
    return out


def apron(d, garment):
    out = [d.patch([[(-0.62, 3.75), (0.62, 3.75)], [(-0.72, 2.6), (0.72, 2.6)], [(-1.10, 1.5), (1.10, 1.5)], [(-1.20, 0.6), (1.20, 0.6)]], APRON, lift=0.10)]
    for s in (-1, 1):
        out.append(Wrap(garment).strap((s * 0.52, s * 0.92, s * 0.4), 0.17, 3.62, 1.2, APRON, 0.08))
    out.append(d.patch([[(-0.40, 3.15), (0.40, 3.15)], [(-0.40, 2.55), (0.40, 2.55)]], APRON, lift=0.13))
    return out


def bandana(v):
    """Knotted round the neck, the point down the chest."""
    out = [ring(NECK_C + [0, -0.08, 0.05], 0.84, 0.74, 0.13, BANDANA, tilt=16)]
    a = np.linspace(-0.95, 0.95, 11)
    rows = []
    for t in np.linspace(0, 1, 7):
        w = 1 - t
        rows.append(np.stack([np.sin(a) * 0.86 * w, 4.62 - 1.0 * t - 0.10 * np.cos(a) * w, 0.80 + 0.16 * t + np.cos(a) * 0.10 * w + 0.03 * np.sin(a * 7) * w], 1))
    p = np.concatenate(rows)
    i = np.arange(77).reshape(7, 11)
    out.append((p, np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4).tolist(), BANDANA, None, 1))
    return out


def pins(kind, d):
    if kind == "badge":
        a = np.arange(10) * math.pi / 5
        r = np.where(np.arange(10) % 2, 0.13, 0.27)
        x, y = 0.50 + np.sin(a) * r, 3.85 + np.cos(a) * r
        z = d.z(np.stack([x, y], 1)) + 0.09
        c = np.array([[0.50, 3.85, d.z(np.array([[0.50, 3.85]]))[0] + 0.17]])
        return [(np.concatenate([np.c_[x, y, z], c]), [[(i + 1) % 10, i, 10] for i in range(10)], GOLD, None, 0)]
    if kind == "patch":
        a = np.arange(20) * math.pi / 10
        x, y = 0.52 + np.sin(a) * 0.29, 3.82 + np.cos(a) * 0.29
        p = np.c_[x, y, d.z(np.stack([x, y], 1)) + 0.08]
        c = np.r_[p.mean(0)[:2], p[:, 2].mean() + 0.03][None]
        rim = np.concatenate([p, p[:2]])
        return [(np.concatenate([p, c]), [[(i + 1) % 20, i, 20] for i in range(20)], PATCH, None, 0), (*D.tubes(rim[:, None], [0.035], 0), GOLD, None, 0)]
    # a paper corsage
    out = [d.patch([[(-0.85, 3.60), (-0.20, 3.55)], [(-0.85, 3.47), (-0.20, 3.42)]], BANDANA, lift=0.08, sub=0)]
    for x, y, r in ((-0.67, 3.83, 0.23), (-0.35, 3.67, 0.20)):
        z = d.z(np.array([[x, y]]))[0]
        for k in range(6):
            a = k * math.pi / 3
            out.append((*D.ball(np.array([x + math.cos(a) * r * 0.62, y + math.sin(a) * r * 0.62, z + 0.10]), r * 0.52, (1, 1, 0.5), 7), FLOWER, None, 0))
        out.append((*D.ball(np.array([x, y, z + 0.17]), r * 0.35, (1, 1, 0.7), 7), GOLD, None, 0))
    z = d.z(np.array([[-0.65, 3.6]]))[0]
    for a in (2.6, 3.5):
        out.append((*D.ball(np.array([-0.65 + math.cos(a) * 0.36, 3.67 + math.sin(a) * 0.36, z + 0.08]), 0.17, (1, 0.45, 0.35), 7, H.spin("z", math.degrees(a))), GREEN, None, 0))
    return out


# --------------------------------------------------------------- drawing

def marks(part, b, lum, style, coarse=False, tattoos=False):
    """What's printed, woven or stitched on the cloth, from where each spot
    is on the unposed body ([param b])."""
    x, y, z = b[..., 0], b[..., 1], b[..., 2]
    part, lum = part.copy(), lum.copy()
    ax = np.abs(x)
    # where the neck comes out of the garment
    f = np.clip((z - 0.1) / 0.6, 0, 1)
    deep = {"shirt": 0.42, "plaid": 0.42, "suspenders": 0.42, "vest": 0.42, "blouse": 0.30, "stripes": 0.22, "sweater": 0.16}.get(style, 0.12)
    neck = (y > 4.98 - deep * f * np.clip(1.3 - ax / 0.62, 0, 1) - 0.10 * f) & (ax < (0.74 if style in ("blouse", "vest") else 1.0)) & np.isin(part, (TOP, TOP2, SLEEVE))
    part[neck & (b[..., 1] > 4.2)] = {"vneck": COLLAR, "puffy": TRIM}.get(style, SKIN)
    if style == "vneck":
        v = (part == TOP) & (z > 0) & (y > 3.05) & (ax < (y - 3.05) * 0.56)
        part[v] = TOP2
    if style == "puffy" and not coarse:
        # quilted: a stitched line under every baffle, each round and lit
        q = np.isin(part, (TOP, SLEEVE))
        run = np.where(part == SLEEVE, (np.abs(x) - 1.58 + 4.15 - y) * 0.7071, y) / 0.46 % 1
        lum[q] *= (0.80 + 0.34 * np.sin(np.clip(run, 0, 1) * math.pi * 0.62 + 0.1))[q]
        lum[q & (run < 0.10)] *= 0.55
    if style == "vest":
        # the armholes, and the shirt in the vest's opening
        hole = (ax - 1.58 + 4.15 - y) * 0.7071
        lum[(part == TOP2) & (np.abs(np.minimum(hole + 0.05, (ax - 1.24) * 1.2)) < 0.03) & (y > 2.6)] *= 0.6
        part[(part == TOP2) & (hole > -0.05) & (ax > 1.24) & (y > 2.6)] = SLEEVE
        w = np.clip((y - 2.15) * 0.36, 0, 0.92)
        v2 = (part == TOP2) & (z > 0.2)
        part[v2 & (ax < w)] = TOP
        lum[v2 & (np.abs(ax - w - 0.02) < 0.035)] *= 0.55
        lum[v2 & (np.abs(x + 0.02) < 0.022) & (y < 2.2)] *= 0.6
    if style == "shawl":
        s = part == SHAWL
        low = 2.35 - np.clip(1.2 - ax, 0, 1.2) * 0.9
        part[s & (y < low - 0.12)] = NONE if False else TOP
        fr = s & (y < low) & (y >= low - 0.12)
        lum[fr & ((x * 11) % 1 < 0.45)] *= 0.55
        lum[s & (((x + y) * 3.2) % 1 < 0.13)] *= 0.8
    cloth, sleeve = part == TOP, part == SLEEVE
    # across the arm, which hangs at 45 degrees unposed
    along = np.where(sleeve, (np.abs(x) - 1.58 + 4.15 - y) * 0.7071, y)
    over = np.where(sleeve, (np.abs(x) - 1.58 - 4.15 + y) * 0.7071 + z * 0.6, x + np.sign(x) * np.clip(0.7 - z, 0, 9) * 0.5)
    both = cloth | sleeve
    if style == "plaid":
        n = 1.15 if coarse else 0.56
        w = 0.29 if coarse else 0.34
        # the little figure's trunk is squat, its arms aren't
        tall = np.where(cloth, 2.08, 1.0) if coarse else n
        dn, ac = (over / n + 0.5) % 1 < w, (along / tall + 0.2) % 1 < w
        part[both & (dn | ac)] = TOP2
        lum[both & (dn & ac)] *= 0.74
        if not coarse:
            fine = (np.abs((over / n + 0.5) % 1 - 0.68) < 0.045) | (np.abs((along / n + 0.2) % 1 - 0.68) < 0.045)
            lum[both & fine & ~(dn | ac)] *= 0.78
    elif style == "stripes":
        n = np.where(cloth, 1.95, 0.95) if coarse else 0.52
        part[both & ((along / n + 0.3) % 1 < (0.42 if coarse else 0.45))] = TOP2
    elif style == "sweater":
        band = both & ~sleeve & (y > 2.85) & (y < 3.55) if not coarse else cloth & (y > 2.7) & (y < 3.7)
        zig = np.abs(((over / 0.44) % 1) - 0.5) * 0.55 + 3.05
        part[band & (np.abs(y - zig) < (0.075 if not coarse else 0.3))] = TOP2
        if not coarse:
            part[band & ((np.abs(y - 2.90) < 0.035) | (np.abs(y - 3.50) < 0.035))] = TOP2
            lum[both & (np.abs(((over / 0.16) % 1) - 0.5) < 0.16)] *= 0.90
    elif style in ("jacket", "coat") and not coarse:
        lum[cloth & (np.abs(x - 0.02) < 0.022) & (y < 2.0) & (z > 0.2)] *= 0.6
    if tattoos:
        # a wing on one shoulder, a sun and dots on the other, a line up the neck
        s = part == SKIN
        a, h = np.abs(x), y
        wing = (x < -1.2) & (np.abs(((a - 1.2) * 1.6 + (h - 4.4) * 0.8) % 0.34 - 0.17) < 0.06) & (h < 4.35 - (a - 1.4) * 0.3) & (h > 2.6)
        r = np.hypot(a - 1.95, h - 3.75)
        ang = np.arctan2(h - 3.75, a - 1.95)
        sun = (x > 1.2) & ((r < 0.17) | (r > 0.26) & (r < 0.42) & (np.cos(ang * 8) > 0.5))
        dots = (x > 1.2) & (np.hypot((a + h * 0.0) % 0.3 - 0.15, (h - 3.0) % 9 - 0.0) < 0.07)
        neck = (np.abs(x - 0.45 - 0.08 * np.sin(h * 9)) < 0.035) & (h > 4.75) & (h < 5.5) & (z > 0)
        part[s & (wing | sun | dots | neck)] = INK
    return part, lum
