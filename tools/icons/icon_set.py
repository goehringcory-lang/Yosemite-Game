#!/usr/bin/env python3
"""Draws every backpack, shop and journal icon as one set, by one set of rules
(agreed with Fable, 2026-12-05):

- one 16x16 master per icon; the 32 px picture the game shows is Scale2x of
  the master, so every icon has the same 2-px grain as the world;
- one outer rim, 1 master px, closed, always bark 2a1b14; lines inside use
  the darkest step of their own material's ramp, never the rim colour;
- light from the upper left, three tones per material, at most a 1-2 px
  highlight on glossy, metal or wet things;
- the drawing with its rim fits 14x14 master px with a clear 1-px margin;
  things that stand (mugs, jars, boots, packs, dishes) sit on master row 14,
  the rest are centred; nothing is drawn under 10 px;
- only the 46 palette colours, no part-clear pixels, no drop shadow.

Each icon comes from one of two places:

- a hand-drawn master in tools/icons/masters/*.py (MASTERS: key -> a pixel
  grid or a function returning one), for the icons a filter can't save
  (64 px gear, thin 1-px things, paper notes, cams);
- otherwise the finish pass: the shipped picture as it was at SOURCE_REV,
  taken back to its 16 px grid (majority of each 2x2, or 4x4 for 64 px
  gear), old rim removed, snapped to the palette, shrunk by dropping its
  most repeated rows/columns until it fits, re-rimmed.

Both are read from fixed sources, so a rerun gives the same pixels.

    python3 tools/icons/icon_set.py                    # write every icon
    python3 tools/icons/icon_set.py --only cam,rope    # just these keys
    python3 tools/icons/icon_set.py --preview out.png  # before/after sheet, writes nothing
    python3 tools/icons/icon_set.py --check            # rules check on what's written

targets.json lists every picture (key, source PNG, its 32x32 frame, which
items/gear/finds use it). It was made from tools/icons/icon_dump.tscn; make
it again the same way when new icons are added (see README in this folder).
"""
from __future__ import annotations

import importlib
import io
import json
import os
import pkgutil
import subprocess
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art32"))
sys.path.insert(0, HERE)
import palette as P  # noqa: E402
import pixel32 as K  # noqa: E402

# main when the set was redrawn: the pictures the finish pass starts from.
SOURCE_REV = "4f7deae8"
TARGETS = os.path.join(HERE, "targets.json")
RIM = np.array([0x2a, 0x1b, 0x14], np.uint8)
MASTER = 16
BOX = 14          # rim included
CONTENT = BOX - 2  # without the rim
MIN_SIDE = 10     # rim included

# palette name -> rgb, e.g. "bark0" (darkest) .. "bark3"
NAMED: dict[str, tuple[int, int, int]] = {}
for (ramp, step), rgb in zip(P.RAMP_OF, P.COLORS):
    NAMED["%s%d" % (ramp, step)] = rgb
RAMP_LEN = {r: len(h) for r, h in P.RAMPS.items()}
PALETTE_SET = {(r << 16) | (g << 8) | b for r, g, b in P.COLORS}

# the line colour inside each accent colour: lupine, pink, poppy red, snow
ACCENT_DARK = ["night1", "accent0", "amber0", "granite3"]

# Kinds that stand on the bottom of the box, and single keys that do.
STAND_CATS = {"dish"}


def lum(rgb: np.ndarray) -> np.ndarray:
    return (0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]) / 255.0


# ------------------------------------------------------------------ masters

def load_masters() -> dict:
    """Every hand-drawn master: key -> {"art": 16x16-or-smaller RGBA, "stand": bool}."""
    import masters  # noqa: F401
    out: dict = {}
    for mod in pkgutil.iter_modules([os.path.join(HERE, "masters")]):
        m = importlib.import_module("masters." + mod.name)
        for key, spec in getattr(m, "MASTERS", {}).items():
            if key in out:
                raise SystemExit("master %s drawn twice (%s)" % (key, mod.name))
            out[key] = {"art": draw(spec, key), "stand": bool(getattr(m, "STAND", {}) and key in m.STAND),
                        "from": mod.name}
    return out


def draw(spec, key: str) -> np.ndarray:
    """A master from a pixel grid {"legend": {char: "ramp<step>"}, "rows": [...]}
    ('.' or ' ' clear) or a function returning an RGBA array."""
    if callable(spec):
        a = np.asarray(spec(), np.uint8)
    else:
        rows = spec["rows"]
        legend = spec["legend"]
        h, w = len(rows), max(len(r) for r in rows)
        a = np.zeros((h, w, 4), np.uint8)
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch in ". ":
                    continue
                if ch not in legend:
                    raise SystemExit("master %s: '%s' not in legend" % (key, ch))
                a[y, x, :3] = NAMED[legend[ch]]
                a[y, x, 3] = 255
    return trim(a)


# ------------------------------------------------------------------ finish pass

def read_source(t: dict) -> np.ndarray:
    blob = subprocess.check_output(["git", "show", "%s:%s" % (SOURCE_REV, t["src"])], cwd=ROOT)
    a = np.asarray(Image.open(io.BytesIO(blob)).convert("RGBA"))
    x, y, w, h = t["region"] if t["region"] else (0, 0, a.shape[1], a.shape[0])
    return a[y:y + h, x:x + w].copy()


def to_master(a: np.ndarray) -> np.ndarray:
    """Back to the 16 px grid: each block's most common colour (clear wins
    only if it is the majority)."""
    n = a.shape[0] // MASTER
    if n <= 1:
        return a.copy()
    h, w = a.shape[0] // n, a.shape[1] // n
    out = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        for x in range(w):
            block = a[y * n:(y + 1) * n, x * n:(x + 1) * n].reshape(-1, 4)
            solid = block[block[:, 3] >= 128]
            if len(solid) * 2 < len(block):
                continue
            packed = (solid[:, 0].astype(np.int64) << 16) | (solid[:, 1].astype(np.int64) << 8) | solid[:, 2]
            vals, counts = np.unique(packed, return_counts=True)
            best = vals[counts == counts.max()]
            # a tie: the darker one keeps thin dark lines
            pick = min(best, key=lambda v: ((v >> 16) & 255) + ((v >> 8) & 255) + (v & 255))
            out[y, x] = ((pick >> 16) & 255, (pick >> 8) & 255, pick & 255, 255)
    return out


def edge_mask(solid: np.ndarray) -> np.ndarray:
    p = np.pad(solid, 1)
    inner = p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
    return solid & ~inner


def strip_rim(a: np.ndarray) -> np.ndarray:
    """Removes the old outline: dark pixels on the silhouette's edge."""
    a = a.copy()
    solid = a[..., 3] >= 128
    edge = edge_mask(solid)
    dark = lum(a[..., :3].astype(np.float32)) < 0.24
    rim = edge & dark
    # only if most of the edge is rim (a dark thing's own body isn't a rim)
    if rim.sum() >= 0.5 * edge.sum():
        a[rim] = 0
    return a


def ramp_darkest(idx: np.ndarray) -> np.ndarray:
    out = np.zeros_like(idx)
    for i, (ramp, _s) in enumerate(P.RAMP_OF):
        first = [k for k, (r, s) in enumerate(P.RAMP_OF) if r == ramp and s == 0][0]
        out[idx == i] = first
    return out


def inner_lines(a: np.ndarray) -> np.ndarray:
    """Near-black lines inside the drawing take the darkest step of the
    material around them (the rim colour is only for the rim)."""
    a = a.copy()
    solid = a[..., 3] >= 128
    L = lum(a[..., :3].astype(np.float32))
    dark = solid & (L < 0.2)
    if not dark.any():
        return a
    idx = K.indices(a)
    h, w = solid.shape
    for y, x in zip(*np.nonzero(dark)):
        votes: dict[int, int] = {}
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                yy, xx = y + dy, x + dx
                if 0 <= yy < h and 0 <= xx < w and solid[yy, xx] and not dark[yy, xx]:
                    votes[int(idx[yy, xx])] = votes.get(int(idx[yy, xx]), 0) + 1
        if not votes:
            continue
        ramp, step = P.RAMP_OF[max(votes, key=votes.get)]
        # the accent "ramp" is four separate colours (lupine, pink, poppy
        # red, snow), so each has its own darkest
        darkest = NAMED[ACCENT_DARK[step]] if ramp == "accent" else NAMED["%s0" % ramp]
        # a darkest step much lighter than the line would wash it out
        if lum(np.array(darkest, np.float32)) - L[y, x] < 0.35:
            a[y, x, :3] = darkest
    return a


def trim(a: np.ndarray) -> np.ndarray:
    solid = a[..., 3] >= 128
    if not solid.any():
        return a[:0, :0]
    ys, xs = np.nonzero(solid)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()


def _drop_one(a: np.ndarray, axis: int) -> np.ndarray:
    """Drops the row (axis 0) or column (axis 1) most like its neighbour,
    keeping the first and last so the outline's ends survive."""
    n = a.shape[axis]
    best, score = None, None
    for i in range(1, n - 1):
        cur = np.take(a, i, axis=axis)
        nb = np.take(a, i + 1, axis=axis)
        diff = int((np.abs(cur.astype(np.int32) - nb.astype(np.int32)).sum(-1) > 0).sum())
        # prefer the middle so the shape stays balanced
        s = diff * 100 + abs(i - n / 2)
        if score is None or s < score:
            best, score = i, s
    return np.delete(a, best, axis=axis)


def shrink_to(a: np.ndarray, side: int) -> np.ndarray:
    while a.shape[0] > side:
        a = _drop_one(a, 0)
    while a.shape[1] > side:
        a = _drop_one(a, 1)
    return a


def finish(a: np.ndarray) -> np.ndarray:
    m = to_master(a)
    m = strip_rim(m)
    m = K.remap(m)
    m = inner_lines(m)
    m = trim(m)
    return m


# ------------------------------------------------------------------ the set's rules

def rim(a: np.ndarray) -> np.ndarray:
    solid = a[..., 3] >= 128
    p = np.pad(solid, 1)
    ring = ~solid & (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:])
    out = a.copy()
    out[ring, :3] = RIM
    out[ring, 3] = 255
    return out


def place(content: np.ndarray, stand: bool) -> np.ndarray:
    """Fits the content (no rim) into the 12x12 box, rims it, and puts it
    on the 16 px master: centred, or standing on row 14."""
    c = shrink_to(trim(content), CONTENT)
    if max(c.shape[:2]) + 2 < MIN_SIDE and max(c.shape[:2]) * 2 <= CONTENT:
        c = c.repeat(2, 0).repeat(2, 1)
    h, w = c.shape[:2]
    m = np.zeros((MASTER, MASTER, 4), np.uint8)
    x = 2 + (CONTENT - w) // 2
    y = 2 + (CONTENT - h) if stand else 2 + (CONTENT - h) // 2
    m[y:y + h, x:x + w] = c
    m[..., 3] = np.where(m[..., 3] >= 128, 255, 0)
    return rim(m)


def to_slot(master: np.ndarray) -> np.ndarray:
    return K.scale2x(master)


def check(master: np.ndarray) -> list[str]:
    """What breaks the rules on a finished master."""
    bad = []
    solid = master[..., 3] > 0
    if ((master[..., 3] > 0) & (master[..., 3] < 255)).any():
        bad.append("part-clear pixels")
    ys, xs = np.nonzero(solid)
    if ys.min() < 1 or xs.min() < 1 or ys.max() > 14 or xs.max() > 14:
        bad.append("outside the 14 px box")
    if max(ys.max() - ys.min(), xs.max() - xs.min()) + 1 < MIN_SIDE:
        bad.append("under %d px" % MIN_SIDE)
    rgb = master[solid][:, :3].astype(np.int64)
    packed = (rgb[:, 0] << 16) | (rgb[:, 1] << 8) | rgb[:, 2]
    if not np.isin(packed, list(PALETTE_SET)).all():
        bad.append("off palette")
    edge = edge_mask(solid)
    if not (master[edge][:, :3] == RIM).all():
        bad.append("rim not closed")
    if len(np.unique(packed)) > 14:
        bad.append("%d colours" % len(np.unique(packed)))
    return bad


# ------------------------------------------------------------------ writing

def build(targets: list[dict], masters: dict) -> dict[str, np.ndarray]:
    """key -> finished 16 px master."""
    out = {}
    for t in targets:
        if t["key"] in masters:
            m = masters[t["key"]]
            out[t["key"]] = place(m["art"], m["stand"])
        else:
            stand = t["cat"] in STAND_CATS or t.get("stand", False)
            out[t["key"]] = place(finish(read_source(t)), stand)
    return out


def write(targets: list[dict], built: dict[str, np.ndarray]) -> None:
    sheets: dict[str, np.ndarray] = {}
    for t in targets:
        slot = to_slot(built[t["key"]])
        path = os.path.join(ROOT, t["src"])
        if t["region"]:
            if t["src"] not in sheets:
                sheets[t["src"]] = np.array(Image.open(path).convert("RGBA"))
            x, y, w, h = t["region"]
            assert (w, h) == (32, 32), t
            sheets[t["src"]][y:y + h, x:x + w] = slot
        else:
            K.save(slot, path)
    for src, a in sheets.items():
        K.save(a, os.path.join(ROOT, src))


def main() -> int:
    args = sys.argv[1:]
    # the HUD glyphs drawn in code (no source PNG) are listed for the audit only
    targets = [t for t in json.load(open(TARGETS)) if t["src"]]
    if "--only" in args:
        keys = set(args[args.index("--only") + 1].split(","))
        targets = [t for t in targets if t["key"] in keys]
    masters = load_masters()
    unknown = set(masters) - {t["key"] for t in json.load(open(TARGETS))}
    if unknown:
        raise SystemExit("masters with no target: %s" % ", ".join(sorted(unknown)))
    built = build(targets, masters)
    problems = {k: check(m) for k, m in built.items()}
    for k, p in problems.items():
        if p:
            print("%-28s %s" % (k, ", ".join(p)))
    if "--preview" in args:
        import icon_audit as A
        before = {t["key"]: read_source(t) for t in targets}
        rows = [{"cat": t["cat"], "name": t["name"], "file": t["key"]} for t in targets]
        after = {k: to_slot(m) for k, m in built.items()}
        notes = {t["key"]: ("drawn" if t["key"] in masters else "") for t in targets}
        A.sheet(rows, before, args[args.index("--preview") + 1], zoom=2, cols=16,
                title="Icons: before (top) and after (bottom)", notes=notes, after=after)
        return 0
    if "--check" in args:
        return 1 if any(problems.values()) else 0
    write(targets, built)
    print("wrote %d icons (%d drawn masters)" % (len(built), sum(1 for t in targets if t["key"] in masters)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
