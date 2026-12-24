"""Turns a plant's render into native pixel art: one art pixel is one game
pixel, each material in a few flat tones of the game's own colours, cast
shadow and sun as clean shapes, no gradients and no lone pixels.
"""
from __future__ import annotations

import os
import sys

import numpy as np
from scipy import ndimage as ndi

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../art32/trees32"))
import broadleaf  # noqa: E402
import conifers  # noqa: E402
import kit  # noqa: E402
import plants32  # noqa: E402,F401  (adds its ramps)
import named  # noqa: E402,F401  (the same)
import valley_plants  # noqa: E402,F401  (the same)

from scene import FINE  # noqa: E402

RAMPS = {**conifers.RAMPS, **broadleaf.RAMPS}
STEPS = 7
# materials thin or small enough that a sliver of them must still show
SCRAPS = {"bark", "fissure", "limb", "limb_red", "twig", "deadlimb"}
KEEN = {"twig", "stem", "deadlimb", "limb", "limb_red"}


# how far a crown's tones are evened out, so no side of it is one flat dark
EVEN = 0.4


def ramp(name: str) -> np.ndarray:
    """The material's colours, dark to light."""
    full = np.array([kit.rgb(c) for c in RAMPS[name]], np.uint8)
    n = STEPS if len(full) >= 7 else len(full)
    old, kit.PLANE_STEPS = kit.PLANE_STEPS, n
    try:
        return kit.plane_ramp(full, kit.leafy(name) and not kit.accent(name))
    finally:
        kit.PLANE_STEPS = old


def soft(name: str) -> bool:
    """Leaves and needles: lit in masses, where bark and petals stay crisp."""
    return kit.leafy(name) and not kit.accent(name)


def blocks(a: np.ndarray) -> np.ndarray:
    """(h, w, FINE * FINE, ...): each picture pixel's render pixels."""
    h, w = a.shape[0] // FINE, a.shape[1] // FINE
    return a.reshape((h, FINE, w, FINE) + a.shape[2:]).swapaxes(1, 2).reshape((h, w, FINE * FINE) + a.shape[2:])


def settle(step: np.ndarray, group: np.ndarray, least: int, passes: int = 2) -> np.ndarray:
    """A tone patch of fewer than [least] pixels takes the tone round it."""
    for _ in range(passes):
        out = step.copy()
        for t in np.unique(step[group]):
            lab, n = ndi.label(group & (step == t), np.ones((3, 3)))
            if not n:
                continue
            size = ndi.sum_labels(np.ones_like(lab), lab, np.arange(n + 1))
            small = (lab > 0) & (size[lab] < least)
            if small.any():
                p = np.pad(np.where(group, step, -9), 1, constant_values=-9)
                near = np.stack([p[1 + dy:p.shape[0] - 1 + dy, 1 + dx:p.shape[1] - 1 + dx]
                                 for dy, dx in ((-1, 0), (0, -1), (1, 0), (0, 1), (-1, -1), (-1, 1), (1, -1), (1, 1))])
                tones = np.arange(0, STEPS + 1)
                count = np.stack([((near == k) & (near != t)).sum(0) for k in tones])
                best = count.argmax(0)
                out = np.where(small & (count.max(0) > 0), best, out)
        step = out
    return step


def draw(names: list[str], light: np.ndarray, what: np.ndarray, snow: np.ndarray | None = None, *, cover: float = 0.42,
         expose: float = 1.0, snowy: float = 0.42, bare_snow: float = 0.75, detail: float = 0.55, gamma: float = 0.85,
         least: int = 3, holes: int = 3, outline: bool = True) -> np.ndarray:
    """[names]: what each material number is. [cover]: how much of a pixel
    must be plant for it to be drawn. Returns RGBA."""
    ids = blocks(what[..., 0]).astype(int)
    val, lit = blocks(what[..., 1]), blocks(light)
    solid = ids >= 0
    h, w = ids.shape[:2]
    share = np.stack([(ids == i).sum(-1) for i in range(len(names))], -1).astype(float)
    keen = np.array([1.8 if n in KEEN or kit.accent(n) else 1.0 for n in names])
    mat = (share * keen).argmax(-1)
    need = np.where(keen[mat] > 1, cover * 0.75, cover)
    opaque = solid.mean(-1) >= need
    mine = ids == mat[..., None]
    count = np.maximum(mine.sum(-1), 1)
    v = (lit * mine).sum(-1) / count
    own = (val * mine).sum(-1) / count
    # what is cut clean away
    opaque &= ~np.isin(mat, [i for i, nm in enumerate(names) if nm == "void"])
    mat = np.where(opaque, mat, -1)

    # a scrap of plant floating by itself is dust, a pinhole is shade
    opaque &= _sizes(opaque, True) >= 5
    mat = np.where(opaque, mat, -1)
    for y, x in zip(*np.nonzero(~opaque & (_sizes(~opaque) <= holes))):
        near = [(a, b) for a, b in ((y - 1, x), (y, x + 1), (y, x - 1), (y + 1, x)) if 0 <= a < h and 0 <= b < w and mat[a, b] >= 0]
        if near:
            mat[y, x], own[y, x] = mat[near[0]], own[near[0]]
            v[y, x] = v[near[0]] * 0.6
    opaque = mat >= 0

    leafy = [i for i, nm in enumerate(names) if soft(nm)]
    _fold_in(mat, v, own, leafy, [i for i, nm in enumerate(names) if nm in SCRAPS or nm.endswith(("_bark", "_scar", "_fissure"))])
    leaf = np.isin(mat, leafy)
    # a crack a few pixels long is a speck on the bark
    for i in [i for i, nm in enumerate(names) if nm == "fissure" or nm.endswith("_fissure")]:
        bits = (mat == i) & (_sizes(mat == i, True) < 7)
        wood = (mat >= 0) & (mat != i) & ~leaf
        if bits.any() and wood.any():
            a, b = ndi.distance_transform_edt(~wood, return_distances=False, return_indices=True)
            mat[bits], v[bits] = mat[a, b][bits], v[bits] * 0.8
            own[bits] = np.maximum(own[bits], 0.4)

    lay = np.zeros((h, w), bool)
    if snow is not None:
        fall = _calm((blocks(snow) * mine).sum(-1) / count, opaque, 0.9)
        level = (blocks(what[..., 2]) * mine).sum(-1) / count
        takes = opaque & np.isin(mat, [i for i, nm in enumerate(names) if not kit.accent(nm)]) & (leaf | (level > 0.3))
        # what is most open to the sky, out of what could hold it
        lay = takes & (fall > (np.quantile(fall[leaf], 1 - snowy) if leaf.any() else bare_snow))
        lay &= _sizes(lay) >= 5
        lay |= leaf & ~lay & (_sizes(leaf & ~lay) < 4)

    step = np.zeros((h, w), int)
    # each kind's crown is shown from its own deepest shade to its own sun
    if leaf.any():
        lo, hi = np.quantile(v[leaf], (0.04, 0.96))
        form = _calm(v, leaf, 1.0)
        v = np.where(leaf, form + (v - form) * detail, v)
        v = np.where(leaf, np.clip((v - lo) / max(hi - lo, 0.12), 0, 1.15) ** gamma, v)
        # the shaded side still has its boughs: spread its tones out a little
        rank = np.zeros((h, w))
        rank[leaf] = np.argsort(np.argsort(v[leaf] + own[leaf] * 1e-3)) / leaf.sum()
        v = np.where(leaf, v * (1 - EVEN) + rank * EVEN, v)
    v = v * expose * (0.55 + 0.9 * own)
    v = np.where(leaf, v, np.clip(v, 0, 1.2) ** 0.75)
    out = np.zeros((h, w, 4), np.uint8)
    for i, nm in enumerate(names):
        m = (mat == i) & ~lay
        if m.any():
            k = len(ramp(nm))
            s = np.clip(np.floor(v * (k - 0.2)), 0, k - 1).astype(int)
            step[m] = s[m]
            if soft(nm):
                _boughs(step, m, v, own)
            step = np.where(m, settle(step, m, least if not kit.accent(nm) else 1), step)
            out[m, :3] = ramp(nm)[step[m]]
    if lay.any():
        r = ramp("snow")
        sv = np.clip(_calm(v, lay, 0.7) * 1.15 + 0.12, 0, 1)
        step[lay] = np.clip(np.floor(sv * len(r)), 1, len(r) - 1).astype(int)[lay]
        step = np.where(lay, settle(step, lay, 3), step)
        out[lay, :3] = r[step[lay]]
    out[opaque, 3] = 255
    if outline:
        _outline(out, opaque, mat, lay, names)
    return out


def _boughs(step, m, v, own, most: int = 60) -> None:
    """A big patch of a crown all in its deepest shade still shows its boughs:
    the parts of it that catch more of the sky go one tone up."""
    dark = m & (step == 0)
    dark &= _sizes(dark) > most
    if dark.any():
        sky = _calm(own, dark, 0.8) + 2.0 * _calm(v, dark, 0.8)
        lift = _calm(sky, dark, 0.6) - _calm(sky, dark, 4.0)
        step[dark & (lift > np.quantile(lift[dark], 0.62))] = 1


def _sizes(m: np.ndarray, corners: bool = False) -> np.ndarray:
    """How big the patch each pixel of the mask belongs to is."""
    lab, n = ndi.label(m, np.ones((3, 3)) if corners else None)
    return ndi.sum_labels(m.astype(int), lab, np.arange(n + 1))[lab] * m


def _fold_in(mat, v, own, leafy: list[int], wood: list[int], most: int = 18) -> None:
    """Bits of twig a few pixels big between the leaves read as dirt: they
    take the leaf beside them, in shade."""
    leaf, bits = np.isin(mat, leafy), np.isin(mat, wood)
    if not leaf.any() or not bits.any():
        return
    small = bits & (_sizes(bits, True) <= most)
    beside = ndi.convolve(leaf.astype(int), np.ones((3, 3), int), mode="constant")
    small &= beside >= 3
    if small.any():
        i, j = ndi.distance_transform_edt(~leaf, return_distances=False, return_indices=True)
        mat[small], own[small] = mat[i, j][small], 0.5
        v[small] = v[i, j][small] * 0.75


def _calm(v: np.ndarray, m: np.ndarray, sigma: float) -> np.ndarray:
    """A blur that stays inside the mask."""
    f = m.astype(float)
    return ndi.gaussian_filter(np.where(m, v, 0.0), sigma) / np.maximum(ndi.gaussian_filter(f, sigma), 1e-6)


def _outline(out, opaque, mat, lay, names) -> None:
    """The game's plum-tinted edge, one pixel outside the shape."""
    p = np.pad(opaque, 1)
    pm = np.pad(mat, 1, constant_values=-1)
    edge = ~opaque & (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:])
    src = np.full(mat.shape, -1)
    for a, b in ((p[:-2, 1:-1], pm[:-2, 1:-1]), (p[1:-1, :-2], pm[1:-1, :-2]), (p[1:-1, 2:], pm[1:-1, 2:]), (p[2:, 1:-1], pm[2:, 1:-1])):
        src = np.where(a, b, src)
    around = p[:-2, 1:-1].astype(int) + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]
    for i, nm in enumerate(names):
        e = edge & (src == i)
        if not e.any():
            continue
        r = ramp(nm)
        out[e, :3] = kit.plane_ink(r[0])
        # a pinhole between leaves is their shade, not an outline
        out[e & (around >= 3), :3] = r[0]
        out[e, 3] = 255
