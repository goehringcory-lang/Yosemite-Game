#!/usr/bin/env python3
"""Paints the Guardian's looking-glass (assets/sprites/cave/mirror.png) and
the way into the cave (cave_mouth.png) natively at 32px, over the doubled
16px pictures cave_art.gd draws, at the same sizes so nothing in the scenes
moves. Run it after cave_art.gd, then paint_cave_seal.py for the shut gap:

    python3 tools/hubs/cave_props32.py && python3 tools/hubs/paint_cave_seal.py
"""
from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "ahwahnee32"))

from kit import ROOT, Canvas, hash2  # noqa: E402

OUT = os.path.join(ROOT, "assets", "sprites", "cave")
GAP = (21, 20, 28)  # paint_cave_seal.py stacks stones into exactly this color


def block(cv: Canvas, pts: list[tuple[int, int]], face: str, lit: str, dark: str, seed: int) -> None:
    """A broken granite block: a flat face, a lit top-left edge, a shaded
    foot, mica flecks and a crack or two."""
    cv.poly(pts, face)
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    mask = (cv.a[..., 3] > 0)
    for y in range(y0, y1):
        for x in range(x0, x1):
            if not (0 <= x < cv.w and 0 <= y < cv.h) or not mask[y, x] or tuple(cv.a[y, x, :3]) != tuple(_rgb(face)):
                continue
            up_ = y - 3 < 0 or not mask[y - 3, x]
            left = x - 3 < 0 or not mask[y, x - 3]
            if up_ or left:
                cv.px(x, y, lit)
            elif y > y1 - (y1 - y0) * 0.22 or x > x1 - 4:
                cv.px(x, y, dark)
            elif hash2(x, y, seed) > 0.975:
                cv.px(x, y, lit)
            elif hash2(x, y, seed + 1) > 0.98:
                cv.px(x, y, dark)


def _rgb(c):
    from kit import col
    return col(c)


def crack(cv: Canvas, pts: list[tuple[int, int]], dark: str, lit: str) -> None:
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        cv.line(x0 + 1, y0, x1 + 1, y1, lit)
        cv.line(x0, y0, x1, y1, dark)


def tuft(cv: Canvas, x: int, y: int, ramp: tuple[str, str, str], seed: int) -> None:
    for k in range(9):
        dx = k - 4
        h = 4 + int(hash2(k, seed, 5) * 6)
        cv.line(x + dx // 2, y, x + dx, y - h + abs(dx) // 2, ramp[k % 3])


def mouth() -> Canvas:
    cv = Canvas(80, 68)
    # the gap first, then the two blocks leaning over it
    cv.poly([(34, 14), (46, 14), (62, 68), (18, 68)], GAP)
    block(cv, [(3, 67), (6, 40), (10, 22), (18, 11), (34, 10), (33, 24), (28, 36), (27, 48), (21, 60), (19, 67)],
          "G2", "G3", "G1", 3)
    block(cv, [(46, 10), (62, 13), (71, 24), (74, 42), (78, 67), (61, 67), (56, 54), (54, 40), (48, 28), (46, 18)],
          "G1", "G2", "G0", 11)
    # the capstone wedged across the top
    block(cv, [(12, 12), (19, 3), (44, 1), (63, 5), (67, 13), (58, 17), (40, 15), (22, 18)],
          "G3", "G4", "G2", 19)
    crack(cv, [(12, 30), (17, 37), (15, 45), (19, 52)], "G0", "G3")
    crack(cv, [(66, 30), (63, 40), (68, 48)], "G0", "G2")
    crack(cv, [(30, 4), (33, 9), (31, 14)], "G1", "G4")
    # lichen rosettes
    for x, y, c in ((13, 24, "M2"), (24, 7, "M1"), (52, 8, "O2"), (68, 33, "M1"), (10, 46, "O2")):
        cv.ellipse(x, y, 3, 2, c)
        cv.px(x - 1, y - 1, "M3" if c[0] == "M" else "O3")
        cv.px(x + 3, y + 1, c)
    tuft(cv, 9, 66, ("P2", "M0", "P3"), 1)
    tuft(cv, 70, 66, ("P1", "P2", "M0"), 2)
    cv.outline("K0")
    return cv


def mirror() -> Canvas:
    cv = Canvas(68, 92)
    # the shelf of rock it stands over
    block(cv, [(2, 90), (3, 72), (9, 66), (58, 66), (65, 72), (66, 90)], "G2", "G3", "G1", 23)
    cv.rect(5, 66, 58, 4, "G3")
    cv.hline(7, 66, 54, "G4")
    crack(cv, [(52, 72), (55, 80), (51, 88)], "G0", "G3")
    # the nail and its wire
    cv.line(34, 2, 24, 8, "G1")
    cv.line(34, 2, 44, 8, "G1")
    cv.rect(33, 1, 3, 3, "G3")
    # the frame: old oak, carved corners
    cv.rect(17, 7, 34, 43, "B1")
    cv.rect(19, 9, 30, 39, "B3")
    cv.hline(19, 9, 30, "T1")
    cv.vline(19, 9, 39, "T1")
    cv.rect(22, 12, 24, 33, "B0")
    for x, y in ((17, 7), (46, 7), (17, 45), (46, 45)):
        cv.rect(x, y, 5, 5, "B2")
        cv.px(x + 2, y + 2, "O2")
    for y in (8, 47):
        for x in range(25, 44, 4):
            cv.hline(x, y, 2, "O1")
    # the glass, the sky of the chimney light in it
    cv.rect(23, 13, 22, 31, "W3")
    cv.rect(23, 13, 22, 10, "W4")
    cv.rect(23, 36, 22, 8, "W2")
    cv.line(24, 30, 35, 14, "W5")
    cv.line(25, 31, 36, 15, "N")
    cv.line(28, 36, 40, 18, "W5")
    for x, y in ((41, 40), (42, 41), (25, 42), (26, 41), (43, 39)):
        cv.px(x, y, "G3")  # the silvering gone in spots
    # the tin box, lid stood open, the last sheet lying in it
    cv.poly([(16, 57), (19, 49), (49, 49), (52, 57)], "G3")
    cv.hline(20, 49, 29, "G5")
    cv.rect(20, 51, 28, 5, "G2")
    cv.rect(11, 57, 46, 16, "G1")
    cv.hline(11, 57, 46, "G4")
    cv.vline(11, 57, 16, "G3")
    cv.rect(14, 59, 40, 9, "K1")
    cv.poly([(16, 59), (50, 60), (49, 67), (17, 66)], "N")
    for y, n in ((61, 26), (63, 22)):
        for x in range(20, 20 + n, 2):
            if hash2(x, y, 4) > 0.25:
                cv.px(x, y, "B2")
    cv.rect(38, 64, 10, 3, "T2")
    cv.rect(30, 70, 8, 4, "O1")
    cv.hline(30, 70, 8, "O3")
    for x, y in ((12, 70), (13, 71), (54, 68), (55, 70), (53, 71)):
        cv.px(x, y, "A0")  # rust
    cv.outline("K0")
    return cv


def main() -> None:
    mouth().save(os.path.join(OUT, "cave_mouth.png"))
    mirror().save(os.path.join(OUT, "mirror.png"))
    print("painted the cave mouth and the looking-glass")


if __name__ == "__main__":
    main()
