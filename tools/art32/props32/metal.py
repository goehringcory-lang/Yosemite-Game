"""Metal and stone camp props: bear boxes, trash cans, cold fire rings."""
from __future__ import annotations

from canvas import Art, rng


def bear_box(W: int, H: int, seed: str, pad_top: int = 0, pad_bot: int = 0) -> Art:
    """A Park Service food locker: a brown steel box seen from the front and
    above, its lid lit, ribbed doors and a latch bar, on a concrete pad."""
    full = Art(W, H)
    H -= pad_top + pad_bot
    art = Art(W, H)
    lid = max(3, H // 4)
    # concrete pad
    art.box(0, H - 3, W, 3, "G3", "G0")
    art.hline(1, W - 2, H - 2, "G2")
    body_h = H - 2
    # lid seen from above
    art.box(0, 0, W, lid + 1, "B3", "B0")
    art.hline(1, W - 2, 1, "T2")
    art.put(1, 1, "T3")
    # the doors
    art.box(0, lid, W, body_h - lid, "B2", "B0")
    art.hline(1, W - 2, lid + 1, "B3")
    mid = W // 2
    art.vline(mid, lid + 1, body_h - 2, "B0")
    # ribs pressed into the steel
    for x in range(2, W - 2, 3):
        if abs(x - mid) <= 1:
            continue
        art.vline(x, lid + 2, body_h - 3, "B1")
    art.hline(1, W - 2, body_h - 2, "B1")
    # latch handles, bright steel either side of the seam
    hy = lid + max(2, (body_h - lid) // 3)
    # the latch bar across both doors
    art.box(mid - 4, hy, 8, 3, "G4", "G0")
    art.hline(mid - 3, mid - 1, hy + 1, "G5")
    art.put(mid + 2, hy + 1, "G3")
    art.outline("B0")
    full.a[pad_top:pad_top + H] = art.a
    return full


def fire_ring_cold(W: int, H: int, top: int, seed: str) -> Art:
    """A steel campground fire ring in a circle of stones, cold: ash and two
    charred logs inside, the cooking grate folded back at the rear."""
    art = Art(W, H)
    g = rng(seed)
    cx = W / 2
    ry = (H - top) / 2 - 0.5
    cy = top + ry + 0.5
    rx = W / 2 - 0.5
    # stones round the ring
    art.ellipse(cx, cy, rx, ry, "B0")
    # steel ring wall: the far inside face lit, the near outside face dark
    art.ellipse(cx, cy, rx - 1.5, ry - 1.2, "N1")
    art.ellipse(cx, cy - 0.6, rx - 2.4, ry - 1.9, "G2")
    art.ellipse(cx, cy - 0.2, rx - 3.0, ry - 2.5, "G1")
    # the ash bed
    art.ellipse(cx, cy + 0.5, rx - 3.6, ry - 3.0, "G3")
    # two charred logs, an ember still in one
    lx = int(cx - rx / 2) + 1
    art.box(lx, int(cy) - 2, int(rx * 0.8), 3, "B1", "N0")
    art.hline(lx + 1, lx + int(rx * 0.8) - 2, int(cy) - 1, "B2")
    art.box(int(cx) - 1, int(cy), int(rx * 0.7), 3, "B1", "N0")
    art.hline(int(cx), int(cx) + int(rx * 0.7) - 2, int(cy) + 1, "B2")
    art.put(int(cx) + int(rx * 0.7) - 2, int(cy) + 1, "A1")
    # a ring of warm granite stones round the outside, lit from the upper left
    import math
    n = max(7, int(W * 0.36))
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        sx = cx + math.cos(a) * (rx - 1.2)
        sy = cy + math.sin(a) * (ry - 0.9)
        lit = math.cos(a + 2.4) > 0.1
        srx, sry = 2.0 + g.random() * 0.6, 1.5 + g.random() * 0.4
        art.ellipse(sx, sy, srx + 0.8, sry + 0.8, "B0")
        art.ellipse(sx, sy, srx, sry, "T1" if not lit else "T2")
        art.put(int(sx - srx / 2), int(sy - sry / 2), "T3" if lit else "T2")
    # the grate, folded up at the back
    gx = int(cx - rx / 2)
    art.box(gx, top - 3, int(rx), 4, "G1", "G0")
    for x in range(gx + 1, gx + int(rx) - 1, 2):
        art.vline(x, top - 2, top - 1, "G3")
    art.outline("B0")
    return art
