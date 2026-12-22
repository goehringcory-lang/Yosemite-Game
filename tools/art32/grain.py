#!/usr/bin/env python3
"""Finds art painted at half size and doubled (a 2 px grain). The game's rule
is 1 art pixel = 1 game pixel, as the people in assets/sprites/npcs are drawn.

The score is the share of a picture's detail pixels (those that differ from a
neighbour) that a half-size copy, doubled again (nearest or Scale2x), gets
right. Native 1 px art scores about 0.5 to 0.75, doubled art 0.9 to 1.0.
FAIL and up is a failure.

    python3 tools/art32/grain.py                  # check; exit 1 on new failures
    python3 tools/art32/grain.py FILE...          # score these files
    python3 tools/art32/grain.py --list           # every failing picture
    python3 tools/art32/grain.py --accept         # rewrite the known list

grain_known.txt lists pictures still waiting to be redrawn. The check fails
only for a failing picture that is not on it, so finished art cannot slip back.
It can't see art that is doubled on screen (a node or a UI layer with scale 2).
"""
from __future__ import annotations

import glob
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
KNOWN = os.path.join(os.path.dirname(__file__), "grain_known.txt")
FAIL = 0.85
# Never seen as a picture: the collision marker tile.
EXEMPT = {"assets/sprites/blocker.png"}


def _scale2x(s):
    p = np.pad(s, 1, mode="edge")
    b, d, e = p[:-2, 1:-1], p[1:-1, :-2], p[1:-1, 1:-1]
    f, h = p[1:-1, 2:], p[2:, 1:-1]
    out = np.empty((s.shape[0] * 2, s.shape[1] * 2), s.dtype)
    c = (b != h) & (d != f)
    out[0::2, 0::2] = np.where(c & (d == b), d, e)
    out[0::2, 1::2] = np.where(c & (b == f), f, e)
    out[1::2, 0::2] = np.where(c & (d == h), d, e)
    out[1::2, 1::2] = np.where(c & (h == f), f, e)
    return out


def score(path: str, enough: float = 2.0) -> float | None:
    """0..1, or None for a picture too small or plain to judge. Stops looking
    once the score reaches [enough]."""
    a = np.asarray(Image.open(path).convert("RGBA")).astype(np.uint32)
    v = (a[..., 0] << 24) | (a[..., 1] << 16) | (a[..., 2] << 8) | a[..., 3]
    v[a[..., 3] == 0] = 0
    if min(v.shape) < 8:
        return None
    p = np.pad(v, 1, mode="edge")
    detail = np.zeros(v.shape, bool)
    for dy, dx in ((0, 1), (2, 1), (1, 0), (1, 2)):
        detail |= p[dy:dy + v.shape[0], dx:dx + v.shape[1]] != v
    best = None
    for py, px in ((0, 0), (0, 1), (1, 0), (1, 1)):
        s = v[py:, px:]
        h, w = s.shape[0] // 2 * 2, s.shape[1] // 2 * 2
        s = s[:h, :w]
        d = detail[py:, px:][:h, :w]
        if d.sum() < 12:
            continue
        b = s.reshape(h // 2, 2, w // 2, 2).transpose(0, 2, 1, 3).reshape(h // 2, w // 2, 4)
        m = b[..., 0].copy()
        for i in range(4):
            m = np.where((b == b[..., i:i + 1]).sum(2) >= 3, b[..., i], m)
        for r in (_scale2x(m), m.repeat(2, 0).repeat(2, 1)):
            got = float((r[d] == s[d]).mean())
            best = got if best is None else max(best, got)
            if best >= enough:
                return best
    return best


def failing(enough: float = 2.0) -> dict[str, float]:
    out = {}
    for path in sorted(glob.glob(os.path.join(ROOT, "assets", "**", "*.png"), recursive=True)):
        rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
        if rel.startswith("assets/normals/") or rel in EXEMPT:
            continue
        s = score(path, enough)
        if s is not None and s >= FAIL:
            out[rel] = s
    return out


def main(args: list[str]) -> int:
    if args and not args[0].startswith("--"):
        for path in args:
            s = score(path)
            print(f"{'  -  ' if s is None else f'{s:.2f} '} {'FAIL' if s is not None and s >= FAIL else 'ok  '}  {path}")
        return 0
    bad = failing(2.0 if "--list" in args else FAIL)
    if "--list" in args:
        for rel, s in bad.items():
            print(f"{s:.2f}  {rel}")
        return 0
    if "--accept" in args:
        with open(KNOWN, "w") as f:
            f.write("".join(rel + "\n" for rel in bad))
        print(f"{len(bad)} pictures written to {os.path.relpath(KNOWN, ROOT)}")
        return 0
    known = set()
    if os.path.exists(KNOWN):
        with open(KNOWN) as f:
            known = set(f.read().split())
    new = {rel: s for rel, s in bad.items() if rel not in known}
    fixed = known - set(bad)
    for rel, s in new.items():
        print(f"FAIL  {s:.2f}  {rel}: doubled art, draw it at 1 px")
    print(f"{len(bad)} doubled pictures, {len(new)} new, {len(fixed)} on the known list now pass")
    return 1 if new else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
