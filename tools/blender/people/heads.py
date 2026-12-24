"""The little figure's head in layers: the face, and each beard, head of hair,
hat and pair of glasses on it, in four facings. Modelled as for the portraits
and lit with the head they sit on; eyes, brows and mouths are a pixel or two
at this size, so those are set by hand where the model has them.
"""
from __future__ import annotations

import numpy as np

import body as B
import cast
import head as D
import pixels
from parts import *

HATS = ("wide", "campaign", "fedora", "bowler", "top", "cowboy", "cap", "painter_cap", "beanie", "toboggan", "helmet", "headband", "scarf",
        "bucket", "toque", "bonnet", "headphones", "trapper", "tassel", "crown", "bike")
HAIRS = ("short", "long", "braid", "bun", "wild", "bald", "balding")
BEARDS = ("mustache", "goatee", "short", "long")
## Pictures side by side in one render.
BATCH = 9
MOUTH_Y = 5.88


def _place(facing):
    put = B.head_place(facing)

    def go(p):
        p = np.array(p, float)
        # what hangs below the chin is shorter on a body this short
        low = p[:, 1] < 5.45
        p[low, 1] = 5.45 + (p[low, 1] - 5.45) * 0.62
        return put(p)
    return go


def _spot(facing, p):
    """The (column, row) in the frame of a point on the head."""
    q = _place(facing)(np.array([p]))[0]
    return B.MID + q[0], B.GROUND - q[1]


def _bake(columns):
    """[param columns]: a list of pieces ([(vertices, faces, part, subdivisions)]) for each picture; the first is the bare head."""
    face = D.person(cast.face("player"))
    v = D.express(face, "neutral", "still")
    n = len(columns)
    sc = B.new_scene(n, 4)
    for r in range(4):
        go = _place(r)
        for c, pieces in enumerate(columns):
            at = B.cell(c, r)
            D.add_face(sc, v, lambda p: go(p) + at, neck=False, detail=0)
            for piece in pieces:
                sc.add(go(piece[0]) + at, piece[1], piece[2], piece[0])
    lum, part, bind, near = sc.render()
    part = np.where(np.isin(part, (WHITE, LASH, TEETH, MOUTH, TIE)), SKIN, part)
    return lum, part, near


def _split(lum, part, near, n):
    """The bare head's pixels, then for each other picture its own pixels and
    the tones its shadow takes off the head."""
    w = B.PX * B.SS
    bare = part[:, :w], lum[:, :w], near[:, :w]
    head = B.flat(*bare, 1, 4)
    out = []
    for c in range(1, n):
        p, l, z = (a[:, c * w:(c + 1) * w] for a in (part, lum, near))
        mine = (p > 0) & ((bare[0] == 0) | (z > bare[2] + 0.03))
        own = B.flat(np.where(mine, p, 0), l, z, 1, 4)
        under = B.flat(bare[0], np.where(mine, bare[1], l), bare[2], 1, 4)[1]
        fell = np.where((head[0] > 0) & (own[0] == 0), np.clip(head[1] - under, 0, 4), 0)
        out.append((own, fell))
    return head, out


def _eyes(p, t, talk, shut):
    """Sets the features on the bare head's four pictures."""
    p, t = p.copy(), t.copy()

    def dot(r, x, y, part, tone):
        if p[r * B.FH + y, x]:
            p[r * B.FH + y, x], t[r * B.FH + y, x] = part, tone

    row = int(round(_spot(0, (0.30, D.EYE_Y, 1.35))[1] - 0.5))
    lip = int(round(_spot(0, (0, MOUTH_Y, 1.4))[1]))
    for s in (-1, 1):
        inner, outer = (14, 13) if s < 0 else (17, 18)
        for x in (inner, outer):
            dot(0, x, row - 2, BROW, 5)
            dot(0, x, row - 1 + 0, SKIN, 5)
        if shut:
            dot(0, inner, row + 1, LASH, 5)
            dot(0, outer, row + 1, LASH, 5)
            dot(0, inner, row, SKIN, 5)
        else:
            dot(0, inner, row, PUPIL, 5)
            dot(0, inner, row + 1, PUPIL, 5)
            dot(0, outer, row, WHITE, 5)
            dot(0, outer, row + 1, WHITE, 5)
    for x in (15, 16):
        dot(0, x, lip, MOUTH if talk else LIP, 5 if not talk else 3)
        if talk:
            dot(0, x, lip + 1, MOUTH, 5)
    dot(0, 16, lip - 2, SKIN, 3)
    for r, s, back in ((B.LEFT, 1, 1), (B.RIGHT, -1, -1)):
        x = int(round(_spot(r, (s * 0.34, D.EYE_Y, 1.30))[0]))
        for k in (0, 1):
            dot(r, x + back * k, row - 2, BROW, 5)
        if shut:
            dot(r, x, row + 1, LASH, 5)
            dot(r, x + back, row + 1, LASH, 5)
        else:
            dot(r, x, row, PUPIL, 5)
            dot(r, x, row + 1, PUPIL, 5)
            dot(r, x + back, row, WHITE, 5)
            dot(r, x + back, row + 1, WHITE, 5)
        cols = np.flatnonzero(p[r * B.FH + lip])
        if len(cols):
            m = cols[0] if back > 0 else cols[-1]
            for k in (0, 1):
                dot(r, m + back * k, lip, MOUTH if talk else LIP, 5)
                if talk:
                    dot(r, m + back * k, lip + 1, MOUTH, 5)
    return p, t


def _glasses(kind):
    p, t = np.zeros((4 * B.FH, B.FW), int), np.zeros((4 * B.FH, B.FW), int)
    row = int(round(_spot(0, (0.30, D.EYE_Y, 1.35))[1] - 0.5))

    def dot(r, x, y, part, tone=5):
        p[r * B.FH + y, x], t[r * B.FH + y, x] = part, tone

    dark = kind != "round"
    for s in (-1, 1):
        a = 13 if s < 0 else 17
        if dark:
            for y in (row, row + 1):
                for x in (a, a + 1):
                    dot(0, x, y, LENS, 7 if (x, y) == (a, row) else 5)
            if kind == "aviators":
                dot(0, a if s < 0 else a + 1, row + 2, LENS)
        else:
            for x in (a, a + 1):
                dot(0, x, row - 1, WIRE)
                dot(0, x, row + 2, WIRE)
        for y in (row, row + 1):
            dot(0, a - 1 if s < 0 else a + 2, y, WIRE)
    for x in (15, 16):
        dot(0, x, row, WIRE)
    if not dark:
        for x in (15, 16):
            dot(0, x, row + 1, WIRE) if False else None
    for r, s, back in ((B.LEFT, 1, 1), (B.RIGHT, -1, -1)):
        x = int(round(_spot(r, (s * 0.34, D.EYE_Y, 1.30))[0]))
        for k in range(2, 5):
            dot(r, x + back * k, row, WIRE)
        if dark:
            for y in (row, row + 1):
                for k in (0, 1):
                    dot(r, x + back * k, y, LENS, 7 if (k == 0 and y == row) else 5)
        else:
            for k in (0, 1):
                dot(r, x + back * k, row - 1, WIRE)
                dot(r, x + back * k, row + 2, WIRE)
            dot(r, x - back, row, WIRE)
            dot(r, x - back, row + 1, WIRE)
    return p, t, np.where(p > 0, 9.5, -99.0)


def _bill(a):
    """A cap's bill, head on, is one thin dark row: drawn a pixel wider each
    side and catching the sun, so it reads as a cap and not a helmet."""
    r = np.nonzero((a[:B.FH, :, 0] == BAND).sum(1) > 4)[0][0]
    x = np.nonzero(a[r, :, 0] == BAND)[0]
    lo, hi, z = x[0] - 1, x[-1] + 1, a[r, x, 2].max()
    a[r, lo:hi + 1] = [[BAND, 7 if n < (hi - lo) * 0.6 else 5, z, 255] for n in range(hi - lo + 1)]
    return a


def heads():
    """{name: picture} of every layer of the head. The face has three: eyes
    open, shut, and talking; hair two: bare and under a hat."""
    from bake import code
    face = D.person(cast.face("player"))
    v = D.express(face, "neutral", "still")
    todo = [("hair_" + h, D.hair(h, under)) for h in HAIRS for under in (False, True)]
    todo += [("beard_" + b, D.beard(b, v)) for b in BEARDS] + [("hat_" + h, D.hat(h)) for h in HATS]
    out = {}
    for k in range(0, len(todo), BATCH - 1):
        some = todo[k:k + BATCH - 1]
        head, got = _split(*_bake([[]] + [pieces for _, pieces in some]), len(some) + 1)
        for (name, _), (own, fell) in zip(some, got):
            a = code(*own)
            a[..., 1] = np.where(own[0] > 0, a[..., 1], fell)
            a[..., 3] = np.where((own[0] > 0) | (fell > 0), 255, 0)
            out.setdefault(name, []).append(_bill(a) if name == "hat_cap" else a)
    p, t, z = head
    out["face"] = [code(*_eyes(p, t, talk, shut), z) for talk, shut in ((False, False), (False, True), (True, False))]
    for g in ("round", "shades", "aviators"):
        out["glasses_" + g] = [code(*_glasses(g))]
    return {k: np.concatenate(a, 1) for k, a in out.items()}
