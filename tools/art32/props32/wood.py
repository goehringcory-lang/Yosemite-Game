"""Wooden props: fences, hitch rails, picnic tables, benches, the notice
board, crates, barrels, firewood, fallen logs and stumps.

Every board is drawn the same way: a dark warm outline, a lit top edge, a
shaded underside, a few grain marks, and its ends a step darker. Posts are
lit on their left face and shaded on their right, with a lit cap.
"""
from __future__ import annotations

import numpy as np

from canvas import Art, rgba, rng

# warm sawn wood (tables, fences, rails, crates): the palette's oak golds
WARM = {"o": "B0", "s": "B1", "d": "B2", "b": "O0", "l": "O1", "h": "O2"}
# weathered grey-brown wood (old rails, log furniture, bark)
GREY = {"o": "B0", "s": "B1", "d": "B2", "b": "B3", "l": "T2", "h": "T3"}
# dark stained wood (Park Service signs and boards)
STAIN = {"o": "B0", "s": "B0", "d": "B1", "b": "B2", "l": "B3", "h": "O1"}


def board(art: Art, x: int, y: int, w: int, h: int, r: dict, g: np.random.Generator | None = None,
          grain: float = 0.12, ends: bool = True) -> None:
    """A horizontal board (outline included)."""
    art.box(x, y, w, h, r["b"], r["o"])
    if w < 3 or h < 3:
        return
    art.hline(x + 1, x + w - 2, y + 1, r["l"])
    if h >= 4:
        art.hline(x + 1, x + w - 2, y + h - 2, r["d"])
        art.put(x + 1, y + 1, r["h"])
    if g is not None and h >= 4:
        for yy in range(y + 2, y + h - 2):
            xx = x + 2
            while xx < x + w - 3:
                if g.random() < grain:
                    n = int(g.integers(2, 5))
                    art.hline(xx, min(xx + n - 1, x + w - 3), yy, r["d"])
                    xx += n + 2
                else:
                    xx += 1
    if ends and h >= 4:
        art.vline(x + w - 2, y + 2, y + h - 2, r["d"])


def post(art: Art, x: int, y: int, w: int, h: int, r: dict, cap: bool = True) -> None:
    """A vertical post (outline included), lit on the left, rounded cap."""
    art.box(x, y, w, h, r["b"], r["o"])
    if w >= 3:
        art.vline(x + 1, y + 1, y + h - 2, r["l"])
    if w >= 4:
        art.vline(x + w - 2, y + 1, y + h - 2, r["d"])
    if cap and w >= 3:
        art.clear(x, y)
        art.clear(x + w - 1, y)
        art.put(x + 1, y, r["o"])
        art.put(x + w - 2, y, r["o"])
        art.hline(x + 1, x + w - 2, y + 1, r["h"])
    # the foot sinks into shade
    if h >= 4:
        art.hline(x + 1, x + w - 2, y + h - 2, r["s"])


# ---------------------------------------------------------------- fences

def fence_h(W: int, H: int, posts: list[int], pw: int, post_top: int, post_bot: int,
            rails: list[tuple[int, int]], r: dict, seed: str) -> Art:
    """A run of fence that tiles sideways: the rails cross the picture's
    edges, the posts stand at the given columns."""
    art = Art(W, H)
    g = rng(seed)
    for (ry, rh) in rails:
        board(art, -1, ry, W + 2, rh, r, g, grain=0.08, ends=False)
    for px in posts:
        post(art, px, post_top, pw, post_bot - post_top + 1, r)
        # a nail head where each rail meets the post
        for (ry, rh) in rails:
            art.put(px + pw // 2, ry + rh // 2, r["s"])
    return art


def fence_v(W: int, H: int, r: dict, pw: int = 4) -> Art:
    """A fence seen end on (running north-south), tiling downwards: the top
    rail running away from us and one post with a lit cap per picture."""
    art = Art(W, H)
    x = (W - pw) // 2
    # the rail, running on past both ends so the pictures join
    art.rect(x, 0, pw, H, r["o"])
    art.rect(x + 1, 0, pw - 2, H, r["b"])
    art.vline(x + 1, 0, H - 1, r["l"])
    if pw >= 4:
        art.vline(x + pw - 2, 0, H - 1, r["d"])
    # the post, wider, its cap lit and its side falling into shade
    py, ph = 1, 6
    art.box(x - 1, py, pw + 2, ph, r["b"], r["o"])
    art.hline(x, x + pw - 1, py + 1, r["h"])
    art.hline(x, x + pw - 1, py + 2, r["l"])
    art.hline(x, x + pw - 1, py + ph - 2, r["d"])
    art.clear(x - 1, py)
    art.clear(x + pw, py)
    art.put(x, py, r["o"])
    art.put(x + pw - 1, py, r["o"])
    return art


# ---------------------------------------------------------------- furniture

def picnic(W: int, H: int, r: dict, seed: str, top_frac: float = 0.42, pad_top: int = 0,
           pad_bot: int = 0) -> Art:
    """A picnic table seen from the front and above: the far bench, the top
    of planks, its front edge, the near bench and the legs. The pads keep its
    top and foot where the old picture had them."""
    full = Art(W, H)
    H -= pad_top + pad_bot
    art = Art(W, H)
    g = rng(seed)
    y0 = 1
    # far bench, mostly hidden behind the top
    board(art, 3, y0, W - 6, 3, r, g)
    top_y = y0 + 2
    top_h = max(5, int(H * top_frac))
    # the top: planks running the long way, lit warm from above
    art.box(1, top_y, W - 2, top_h + 2, r["b"], r["o"])
    planks = max(2, (top_h - 1) // 3)
    ph = top_h // planks
    for i in range(planks):
        py = top_y + 1 + i * ph
        if i > 0:
            art.hline(2, W - 3, py, r["d"])  # the gap between planks
            art.hline(2, W - 3, py + 1, r["l"])  # the next plank's lit edge
        for _ in range(max(1, (W - 6) // 9)):
            gx = int(g.integers(3, W - 7))
            art.hline(gx, gx + int(g.integers(1, 4)), py + max(2, ph // 2), r["d"])
    art.hline(2, W - 3, top_y + 1, r["l"])
    art.hline(2, W // 3, top_y + 1, r["h"])
    art.vline(W - 3, top_y + 1, top_y + top_h - 1, r["d"])
    # the front edge of the top, in shade
    art.hline(2, W - 3, top_y + top_h, r["b"])
    art.hline(2, W - 3, top_y + top_h + 1, r["d"])
    # legs under the top, down to the ground, and the near bench
    leg_top = top_y + top_h + 2
    bench_y = leg_top + max(1, (H - leg_top - 5) // 2)
    for lx in (5, W - 8):
        art.box(lx, leg_top - 1, 3, H - leg_top, r["s"], r["o"])
        art.box(lx - 1, H - 3, 5, 2, r["s"], r["o"])
    board(art, 2, bench_y, W - 4, 4, r, g)
    art.outline("B0")
    full.a[pad_top:pad_top + H] = art.a
    return full


def log_bench(W: int, H: int, seed: str) -> Art:
    """A split log on two rounds: the flat face up, bark down the front."""
    art = Art(W, H)
    g = rng(seed)
    for lx in (3, W - 9):
        art.box(lx, H - 6, 6, 6, "B2", "B0")
        art.hline(lx + 1, lx + 4, H - 5, "O1")
    art.box(0, 1, W, 6, "B2", "B0")
    art.hline(1, W - 2, 2, "O2")
    art.hline(1, W - 2, 3, "O1")
    art.hline(1, W - 2, 4, "B3")
    art.hline(1, W - 2, 5, "B1")
    for _ in range(W // 5):
        x = int(g.integers(2, W - 4))
        art.hline(x, x + 2, 4, "B1")
    art.box(0, 1, 3, 6, "T2", "B0")
    art.put(1, 3, "B3")
    art.outline("B0")
    return art


def notice_board(W: int, H: int, seed: str) -> Art:
    """The Park Service's little notice board: a green shingled cap, a framed
    cork board with pinned notices, on two posts."""
    art = Art(W, H)
    g = rng(seed)
    for px in (2, W - 5):
        post(art, px, 10, 3, H - 10, STAIN, cap=False)
    # the board: a lit frame round warm cork
    by, bh = 3, H - 6
    art.box(0, by, W, bh, "T1", "B0")
    art.hline(1, W - 2, by + 1, "B3")
    art.vline(1, by + 1, by + bh - 2, "B3")
    art.hline(1, W - 2, by + bh - 2, "B1")
    art.vline(W - 2, by + 1, by + bh - 2, "B1")
    # notices: a cream sheet with lines, a green Park Service card, a map
    art.box(2, by + 2, 6, bh - 4, "X3", "B1")
    for ly in range(by + 4, by + bh - 3, 2):
        art.hline(3, 3 + int(g.integers(2, 4)), ly, "G2")
    art.put(4, by + 2, "X2")
    art.box(9, by + 2, 5, 4, "P3", "P0")
    art.hline(10, 12, by + 3, "M3")
    art.box(9, by + 6, 5, 3, "T3", "B1")
    art.put(11, by + 7, "W2")
    # the cap: a little shingled roof over the board
    art.box(-1, 0, W + 2, 4, "P2", "P0")
    art.hline(0, W - 1, 1, "M0")
    art.hline(0, W - 1, 2, "P3")
    art.outline("B0")
    return art


# ---------------------------------------------------------------- goods

def crate(art: Art, x: int, y: int, w: int, h: int, r: dict, g: np.random.Generator, lid: int = 3) -> None:
    """A slatted crate seen from the front and a little above."""
    # the lid
    art.box(x, y, w, lid + 1, r["l"], r["o"])
    art.hline(x + 1, x + w - 2, y + 1, r["h"])
    # the front
    art.box(x, y + lid, w, h - lid, r["b"], r["o"])
    for sy in range(y + lid + 1, y + h - 1, 3):
        art.hline(x + 1, x + w - 2, sy, r["l"])
    # corner battens and a diagonal brace
    art.vline(x + 1, y + lid + 1, y + h - 2, r["d"])
    art.vline(x + w - 2, y + lid + 1, y + h - 2, r["s"])
    art.line(x + 2, y + h - 2, x + w - 3, y + lid + 1, r["d"])
    art.hline(x + 1, x + w - 2, y + h - 2, r["s"])


def barrel(W: int, H: int) -> Art:
    art = Art(W, H)
    cx = W / 2
    art.ellipse(cx, H / 2 + 0.5, W / 2 - 0.5, H / 2 - 0.5, "O0")
    art.rect(1, 3, W - 2, H - 5, "O0")
    m = art.mask()
    xs = np.arange(W)
    # staves lit on the left, rounding into shade on the right
    for x in range(W):
        col = m[:, x]
        if not col.any():
            continue
        t = (x + 0.5) / W
        c = "O1" if t < 0.3 else ("O0" if t < 0.62 else ("B2" if t < 0.85 else "B1"))
        art.a[col, x] = rgba(c)
    for x in range(2, W - 1, 3):
        for y in range(3, H - 2):
            if m[y, x]:
                art.put(x, y, "B2" if x < W * 0.6 else "B1")
    # iron hoops
    for hy in (3, H // 2, H - 4):
        for x in range(W):
            if m[hy, x]:
                art.put(x, hy, "G2" if x < W * 0.4 else "G1")
    # the lid, seen from above
    art.ellipse(cx, 2.5, W / 2 - 1.5, 1.6, "B3")
    art.hline(2, W // 2, 2, "T2")
    art.outline("B0")
    return art


def log(W: int, H: int, seed: str, moss: bool = True) -> Art:
    """A fallen log lying across the view: bark ridges along its length, its
    sawn end toward the light, moss along the top."""
    art = Art(W, H)
    g = rng(seed)
    y0, lh = 2, H - 6
    art.box(2, y0, W - 4, lh, "B3", "B0")
    # bark ridges, lit along the top, deep in the furrows
    art.hline(3, W - 4, y0 + 1, "T2")
    art.hline(3, W - 4, y0 + lh - 3, "B2")
    for yy in range(y0 + 2, y0 + lh - 1):
        xx = 3
        while xx < W - 4:
            n = int(g.integers(3, 9))
            if g.random() < 0.45:
                c = "B1" if yy > y0 + lh * 0.6 else "B2"
                art.hline(xx, min(xx + n, W - 4), yy, c)
            elif yy < y0 + lh // 2 and g.random() < 0.3:
                art.hline(xx, min(xx + n // 2, W - 4), yy, "T2")
            xx += n + 1
    art.hline(2, W - 3, y0 + lh - 2, "B1")
    # the sawn end: rings
    ex = 2
    art.ellipse(ex + 3, y0 + lh / 2, 3.2, lh / 2, "B0")
    art.ellipse(ex + 3, y0 + lh / 2, 2.4, lh / 2 - 1, "T3")
    art.ellipse(ex + 3, y0 + lh / 2, 1.4, lh / 2 - 2.2, "T2")
    art.put(ex + 3, int(y0 + lh / 2), "O1")
    if moss:
        x = 8
        while x < W - 6:
            n = int(g.integers(4, 12))
            if g.random() < 0.55:
                art.hline(x, min(x + n, W - 4), y0, "M1")
                art.hline(x + 1, min(x + n - 1, W - 4), y0 + 1, "P3")
                if g.random() < 0.5:
                    art.put(x + n // 2, y0 + 2, "P2")
            x += n + 3
    # a broken branch stub
    sx = int(W * 0.6)
    art.box(sx, y0 - 2, 3, 3, "B3", "B0")
    art.outline("B0")
    return art


def stump(W: int, H: int, seed: str) -> Art:
    """A sawn stump: the cut top with its rings, bark down the sides, roots."""
    art = Art(W, H)
    g = rng(seed)
    cx = W / 2
    top_ry = max(2.5, H * 0.16)
    body_top = int(2 + top_ry)
    # roots flaring at the foot
    art.ellipse(cx, H - 2.5, W / 2 - 0.5, 2.5, "B1")
    art.rect(int(cx - W * 0.33), body_top, int(W * 0.66), H - body_top - 2, "B2")
    # bark: lit left, shaded right, vertical furrows
    x0, x1 = int(cx - W * 0.33), int(cx - W * 0.33) + int(W * 0.66)
    for x in range(x0, x1):
        t = (x - x0) / max(x1 - x0, 1)
        c = "B3" if t < 0.3 else ("B2" if t < 0.7 else "B1")
        art.vline(x, body_top, H - 3, c)
    for x in range(x0 + 1, x1 - 1, 3):
        art.vline(x, body_top + 1 + int(g.integers(0, 2)), H - 4, "B1" if x < cx else "B0")
    # the cut top
    art.ellipse(cx, 2 + top_ry, W * 0.36, top_ry, "B0")
    art.ellipse(cx, 2 + top_ry, W * 0.36 - 1, top_ry - 0.8, "T3")
    art.ellipse(cx, 2 + top_ry, W * 0.36 - 2.6, top_ry - 1.6, "T2")
    art.ellipse(cx, 2 + top_ry, W * 0.36 - 4.2, max(top_ry - 2.4, 0.6), "T3")
    art.put(int(cx), int(2 + top_ry), "O1")
    art.outline("B0")
    return art
