"""The back of Half Dome: where its rock ends and the air begins, and how it
swells up out of the forest to the summit, in the map's own pixels. The ground
painter shades the granite by it, and the view past the summit
(tools/hubs/half_dome_view.py) hangs outside it.

The summit is a map of its own on top of the slab the cables climb: a low
crown, sheer along the north (the edge of the great face, with the Visor
jutting out over it), and round shoulders to either side that steepen until
they're out of sight.
"""
from __future__ import annotations

import numpy as np
from PIL import Image, ImageDraw

import field as F

# the edge of the rock, from the foot of the left shoulder up over the summit
# and down the right one; the bump at the top is the Visor
EDGE = [(0, 1060), (30, 980), (84, 850), (120, 710), (142, 570), (152, 440), (162, 330), (184, 240), (224, 166),
    (288, 114), (384, 80), (500, 56), (600, 44), (640, 34), (664, 16), (690, 6), (764, 6), (794, 14), (812, 36), (930, 36),
    (1080, 42), (1230, 54), (1350, 78), (1450, 110), (1536, 160), (1592, 228), (1620, 320), (1634, 430), (1646, 570),
    (1668, 710), (1706, 850), (1762, 980), (1792, 1060)]
# down the middle: the crown, the slab the cables climb, the saddle and Sub Dome
SUMMIT, SLAB_TOP, SADDLE, SUB_DOME = 60.0, 470.0, 1190.0, 1330.0
# how much higher the slab's foot and ledges are at its sides than in the middle
BOW = 130.0


def _round(points: list, times: int = 2) -> list:
    """The line through [param points] with its corners cut."""
    for _ in range(times):
        out = [points[0]]
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            out += [(ax * 0.75 + bx * 0.25, ay * 0.75 + by * 0.25), (ax * 0.25 + bx * 0.75, ay * 0.25 + by * 0.75)]
        points = out + [points[-1]]
    return points


def rock(h: int, w: int, above: int = 0) -> np.ndarray:
    """Where the dome is (True) and where there's only air, over the map's
    [param h] rows and [param above] more over its top."""
    im = Image.new("1", (w, h + above), 0)
    line = [(x, y + above) for x, y in _round(EDGE)]
    ImageDraw.Draw(im).polygon(line + [(w, h + above), (0, h + above)], fill=1)
    return np.array(im)


def _spread(h: int, w: int) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """For each pixel, how far out from the dome's middle it is (-1 its left
    edge, 1 its right), and its row as the middle's: the slab's ledges and its
    foot are arcs, lowest in the middle; and the half width of each row."""
    solid = rock(h, w)
    left = np.where(solid.any(axis=1), solid.argmax(axis=1), 0).astype(np.float32)
    right = np.where(solid.any(axis=1), w - solid[:, ::-1].argmax(axis=1), w).astype(np.float32)
    top = int(solid.any(axis=1).argmax())
    left[:top + 200], right[:top + 200] = left[top + 200], right[top + 200]
    kernel = np.ones(121, np.float32) / 121.0
    left, right = (np.convolve(np.pad(a, 60, mode="edge"), kernel, "valid") for a in (left, right))
    x = np.arange(w, dtype=np.float32)[None, :]
    half = (right - left) * 0.5
    u = (x - ((left + right) * 0.5)[:, None]) / half[:, None]
    down = np.arange(h, dtype=np.float32)[:, None] + BOW * np.clip(u * u, 0.0, 1.2)
    return u, down, half


def relief(h: int, w: int) -> np.ndarray:
    """How high the rock stands, in pixels."""
    u, down, _half = _spread(h, w)
    across = np.sqrt(np.clip(1.0 - np.abs(np.clip(u, -1.0, 1.0)) ** 2.8, 0.0, 1.0))
    rows = np.arange(h + 200, dtype=np.float32)
    fall = np.interp(rows, [0.0, SUMMIT, 270.0, SLAB_TOP, 620.0, 800.0, 1000.0, SADDLE, SUB_DOME, 1450.0, h + 200],
        [600.0, 612.0, 622.0, 596.0, 500.0, 352.0, 160.0, 26.0, 40.0, 0.0, 0.0])
    fall = np.convolve(np.pad(fall, 40, mode="edge"), np.ones(81) / 81.0, "valid")
    return (np.interp(down, rows, fall) + across * 230.0).astype(np.float32)


def sheets(h: int, w: int, seed: int) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """The shells the slab is peeling off in: great curved plates laid one over
    the next like an onion's, each ending in a ledge across the slab. Returns
    each plate's own shade (-1, 0 or 1), how many pixels each pixel is above
    the ledge its plate ends in, and how many below the ledge over it."""
    u, down, half = _spread(h, w)
    bow = down + (F.fbm(h, w, 150, seed, 2) - 0.5) * 90.0 + (F.fbm(h, w, 14, seed + 1, 2) - 0.5) * 5.0
    shade = np.zeros((h, w), np.int8)
    above = np.full((h, w), 999.0, np.float32)
    below = np.full((h, w), 999.0, np.float32)
    rnd = F.rng(seed + 2)
    y = SLAB_TOP - 40.0
    i = 0
    while y < SADDLE - 60.0:
        # a ledge runs part of the way across, bending down as it dies away
        reach = rnd.uniform(0.16, 0.42)
        mid = ((i * 0.618034) % 1.0) * 1.7 - 0.85
        ends = np.abs(u - mid) / reach
        line = y + 46.0 * ends ** 4
        here = (ends < 1.0) & (down > SLAB_TOP - 60.0)
        d = bow - line
        near = here & (d <= 0.0) & (-d < above)
        above[near] = -d[near]
        under = here & (d > 0.0) & (d < below)
        below[under] = d[under]
        plate = here & (d <= 0.0) & (d > -rnd.uniform(60.0, 140.0) * (1.0 - ends ** 2))
        shade[plate] = int(rnd.integers(0, 2)) if rnd.random() < 0.6 else -1
        y += rnd.uniform(16.0, 34.0)
        i += 1
    return shade, above, below


def streaks(h: int, w: int, seed: int) -> np.ndarray:
    """Where water has run down the slab and blackened it: ribbons that start
    under a ledge, follow the fall line (they spread as the dome does) and thin
    out. 0 none, 1 stained, 2 darkest."""
    u, down, half = _spread(h, w)
    mid_of = np.argmin(np.abs(u), axis=1).astype(np.float32)
    out = np.zeros((h, w), np.int8)
    rnd = F.rng(seed)
    # they come in families, a few side by side where a ledge spills
    families = [(rnd.uniform(-0.92, 0.92), rnd.uniform(SLAB_TOP + 10.0, SADDLE - 260.0)) for _ in range(26)]
    for _ in range(105):
        at, start = families[int(rnd.integers(0, len(families)))]
        at += rnd.normal(0.0, 0.035)
        start += rnd.uniform(-12.0, 60.0)
        long = min(rnd.uniform(70.0, 340.0), SADDLE - 60.0 - start)
        wide = rnd.uniform(1.2, 5.5)
        sway, bend = rnd.uniform(0, 6.28), rnd.uniform(1.0, 3.5)
        top = int(start - BOW * at * at)
        for i in range(max(int(long), 0)):
            row = top + i
            t = i / long
            mid = mid_of[row] + at * half[row] + np.sin(row / 23.0 + sway) * bend
            r = wide * min(1.0, t * 8.0 + 0.3) * (1.0 - t) ** 0.6 * (0.8 + 0.4 * F.hash2(np.array([row // 5]), np.array([int(at * 999)]), seed)[0])
            a, b = int(round(mid - r)), int(round(mid + r))
            if a < b:
                out[row, max(a, 0):b] = np.maximum(out[row, max(a, 0):b], 1)
            if r > 2.4:
                out[row, max(int(mid - r * 0.45), 0):int(mid + r * 0.35)] = 2
    return out
