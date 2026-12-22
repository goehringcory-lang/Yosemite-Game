"""The Ahwahnee garden, Camp Curry's yard pieces, campfires, the stables'
corral and the junction sign on the Sunrise saddle."""
from __future__ import annotations

import numpy as np

from draw import grown, noise, rgba
from paint import old, prop


def _blob(cv, m, ramp="stone", base=3):
    """A shape in stone or metal: ink rim, lit left, shaded right."""
    cv.fill(grown(m), "ink")
    cv.fill(m, rgba(ramp, base))
    xs = np.where(m.any(axis=0))[0]
    if not len(xs):
        return
    grid = np.mgrid[0:cv.h, 0:cv.w][1]
    span = xs[-1] - xs[0]
    cv.fill(m & (grid < xs[0] + span * 0.35), rgba(ramp, base + 1))
    cv.fill(m & (grid < xs[0] + span * 0.15), rgba(ramp, base + 2))
    cv.fill(m & (grid > xs[0] + span * 0.72), rgba(ramp, base - 1))


def _leaves(cv, cx, cy, r, i):
    cv.ellipse(cx, cy, r, r * 0.85, "leaf1")
    cv.ellipse(cx - 1, cy - 1, r - 1.5, r * 0.85 - 1.5, "leaf2" if i % 3 else "leaf3")
    for k in range(4):
        lx = cx - r + 2 + noise(i, k, 3) * (r * 2 - 4)
        ly = cy - r + 2 + noise(k, i, 4) * (r * 1.5 - 3)
        cv.rect(lx, ly, 2, 1, "leaf4" if ly < cy else "leaf1")


@prop("ahwahnee/garden_arbor")
def arbor(cv, x0, y0, w, h):
    for px in (x0 + 8, x0 + w - 17):
        cv.pole(px, y0 + 12, 9, h - 12, "darkwood", cap=False)
    path = []
    for i in range(12):                                     # up one side, over, down
        path.append((x0 + 11 + (i % 2) * 3, y0 + h - 7 - i * (h - 22) / 11))
    for i in range(1, 7):
        path.append((x0 + 11 + i * (w - 24) / 7, y0 + 9 + (i % 2) * 3))
    for i in range(12):
        path.append((x0 + w - 13 - (i % 2) * 3, y0 + 15 + i * (h - 22) / 11))
    for i, (cx, cy) in enumerate(path):
        cv.ellipse(cx, cy, 9, 8, "ink")
    for i, (cx, cy) in enumerate(path):
        _leaves(cv, cx, cy, 8, i)
    for i, (cx, cy) in enumerate(path):
        if i % 3 == 1:
            ramp = ("pink", "white", "red")[i % 3 if i < 15 else (i // 3) % 3]
            bx, by = cx - 3 + noise(i, 9) * 6, cy - 3 + noise(9, i) * 5
            cv.ellipse(bx, by, 2.4, 2.4, rgba(ramp, 3))
            cv.px(bx - 1, by - 1, rgba(ramp, 5))
            cv.px(bx, by, "gold4")


@prop("ahwahnee/garden_bench")
def garden_bench(cv, x0, y0, w, h):
    for lx in (x0, x0 + w - 14):
        cv.box(lx, y0 + h - 14, 14, 14, "stone", 3)
        cv.hl(lx + 2, y0 + h - 8, 10, "stone1")
    cv.plank(x0 + 4, y0, w - 8, 6, "wood", 4, grain=False)
    for xx in range(x0 + 7, x0 + w - 10, 7):
        cv.box(xx, y0 + 5, 5, h - 24, "wood", 3)
    for sx in (x0 + 3, x0 + w - 8):
        cv.pole(sx, y0 + 2, 5, h - 16, "wood", cap=False)
    cv.plank(x0 + 1, y0 + h - 21, w - 2, 8, "wood", 3)
    for sx in (x0, x0 + w - 8):                             # armrests
        cv.plank(sx, y0 + h - 27, 8, 5, "wood", 4, grain=False)


def _pedestal(cv, cx, top, foot, w):
    m = cv.mask_poly([(cx - w / 2, foot - 8), (cx - w / 2 + 3, foot - 12), (cx - w / 4, top + 8), (cx - w / 2 + 2, top),
                      (cx + w / 2 - 2, top), (cx + w / 4, top + 8), (cx + w / 2 - 3, foot - 12), (cx + w / 2, foot - 8)])
    _blob(cv, m, "stone", 3)
    cv.box(cx - w // 2 - 1, foot - 9, w + 2, 9, "stone", 3)


def _bowl(cv, cx, y, rx, ry, depth):
    m = cv.mask_ellipse(cx, y, rx, ry) | cv.mask_poly([(cx - rx, y), (cx + rx, y), (cx + rx * 0.55, y + depth),
                                                        (cx - rx * 0.55, y + depth)])
    _blob(cv, m, "stone", 3)
    cv.ellipse(cx, y, rx - 1, ry - 0.6, "stone5")
    cv.ellipse(cx, y + 0.6, rx - 4, ry - 2, "stone1")


@prop("ahwahnee/garden_birdbath")
def birdbath(cv, x0, y0, w, h):
    cx = x0 + (w - 1) / 2
    top = y0 + 19
    _pedestal(cv, x0 + w // 2, top + 5, y0 + h, 24)
    _bowl(cv, cx, top, w / 2 - 1, 7, 9)
    cv.ellipse(cx, top + 0.8, w / 2 - 5, 4.4, "blue3")
    cv.hl(cx - 10, top + 1, 7, "blue5")
    # a Steller's jay on the rim
    bx, by = int(cx) + 7, y0 + 2
    body = cv.mask_ellipse(bx, by + 10, 5, 6) | cv.mask_ellipse(bx - 2, by + 5, 3.6, 3.6)
    body |= cv.mask_poly([(bx + 2, by + 11), (bx + 9, by + 18), (bx + 6, by + 18), (bx, by + 14)])
    cv.fill(grown(body), "ink")
    cv.fill(body, "blue2")
    cv.fill(body & cv.mask_ellipse(bx - 2, by + 4, 4.5, 4.5), "iron1")
    cv.line(bx - 3, by + 2, bx - 1, by, "iron2", 2)
    cv.px(bx - 3, by + 4, "white5")
    cv.rect(bx - 8, by + 5, 3, 2, "ink")
    cv.line(bx - 1, by + 9, bx + 2, by + 13, "blue4")


@prop("ahwahnee/garden_sundial")
def sundial(cv, x0, y0, w, h):
    cx = x0 + (w - 1) / 2
    _pedestal(cv, x0 + w // 2, y0 + 15, y0 + h, 24)
    m = cv.mask_ellipse(cx, y0 + 11, w / 2 - 1, 8)
    _blob(cv, m, "stone", 3)
    cv.ellipse(cx, y0 + 9, w / 2 - 3, 6, "gold3")
    cv.ellipse(cx - 2, y0 + 8, w / 2 - 8, 3.4, "gold4")
    for i in range(12):
        a = i / 12 * 6.2832
        cv.px(cx + np.cos(a) * (w / 2 - 5), y0 + 9 + np.sin(a) * 4.6, "gold0")
    cv.poly([(cx - 1, y0 + 10), (cx + 2, y0), (cx + 4, y0 + 10)], "gold1")
    cv.line(cx - 1, y0 + 10, cx + 2, y0, "ink")
    cv.line(cx + 1, y0 + 10, cx + 9, y0 + 12, "gold0")


@prop("ahwahnee/garden_fountain")
def fountain(cv, x0, y0, w, h):
    cx = x0 + (w - 1) / 2
    py = y0 + h - 26
    wall = cv.mask_ellipse(cx, py, w / 2 - 1, 19) | cv.mask_ellipse(cx, py + 8, w / 2 - 4, 18)
    _blob(cv, wall, "stone", 3)
    for xx in range(x0 + 14, x0 + w - 10, 15):
        col = np.where(wall[:, xx])[0]
        cv.vl(xx, py + 14, max(0, col[-1] - py - 14), "stone1")
    cv.ellipse(cx, py, w / 2 - 3, 17, "stone5")
    cv.ellipse(cx, py + 1, w / 2 - 9, 13, "blue2")
    cv.ellipse(cx, py + 2.5, w / 2 - 12, 11, "blue3")
    for i in range(40):
        a, r = noise(i, 1) * 6.2832, 0.3 + noise(i, 2) * 0.65
        cv.hl(cx + np.cos(a) * r * (w / 2 - 14), py + 2 + np.sin(a) * r * 10, 4, "blue5" if i % 3 == 0 else "blue4")
    _pedestal(cv, x0 + w // 2, y0 + 48, py + 6, 24)
    _bowl(cv, cx, y0 + 46, 30, 9, 10)
    cv.ellipse(cx, y0 + 46, 26, 6, "blue4")
    _pedestal(cv, x0 + w // 2, y0 + 20, y0 + 46, 14)
    _bowl(cv, cx, y0 + 20, 17, 6, 7)
    cv.ellipse(cx, y0 + 20, 13, 3.6, "blue4")
    for dx in (-24, -17, -9, 9, 17, 24):                    # falling water
        for yy in range(y0 + 52, py - 2 - abs(dx) // 4):
            if (yy + dx) % 5:
                cv.px(cx + dx, yy, "blue5" if (yy + dx) % 5 < 3 else "blue4")
    for dx in (-13, -7, 7, 13):
        for yy in range(y0 + 25, y0 + 42):
            if (yy + dx) % 4:
                cv.px(cx + dx, yy, "blue5")
    cv.box(cx - 3, y0 + 8, 7, 12, "stone", 4)
    for dx, top in ((0, 0), (-3, 4), (3, 4)):               # the jet
        cv.vl(cx + dx, y0 + top, 10 - top, "blue5")
    for dx, dy in ((-6, 9), (6, 9), (-8, 14), (8, 14), (-2, 1), (2, 1)):
        cv.rect(cx + dx, y0 + dy, 2, 2, "blue5")


@prop("ahwahnee/garden_urn_a", ramp="red")
@prop("ahwahnee/garden_urn_b", ramp="purple")
def urn(cv, x0, y0, w, h, ramp):
    cx = x0 + (w - 1) / 2
    m = cv.mask_ellipse(cx, y0 + 32, w / 2 - 2, 13)
    m |= cv.mask_poly([(cx - 6, y0 + 40), (cx + 6, y0 + 40), (cx + 10, y0 + h - 7), (cx - 10, y0 + h - 7)])
    _blob(cv, m, "stone", 3)
    cv.box(x0 + 4, y0 + h - 8, w - 8, 8, "stone", 3)
    cv.box(x0 + 1, y0 + 18, w - 2, 7, "stone", 4)
    cv.hl(x0 + 6, y0 + 34, w - 12, "stone2")
    cv.hl(x0 + 6, y0 + 35, w - 12, "stone5")
    for i, (dx, dy) in enumerate(((-9, 14), (9, 14), (0, 8), (-4, 15), (5, 13))):
        _leaves(cv, cx + dx, y0 + dy, 7, i)
    for i in range(7):
        bx = cx - 10 + noise(i, 1, 8) * 20
        by = y0 + 4 + noise(i, 2, 8) * 13
        cv.ellipse(bx, by, 2.2, 2.2, rgba(ramp, 3))
        cv.px(bx - 1, by - 1, rgba(ramp, 5))
    if ramp == "purple":                                    # trailing stems
        for dx, n in ((-10, 16), (6, 22), (11, 12)):
            for k in range(n):
                cv.rect(cx + dx + (k // 3) % 2, y0 + 20 + k, 2, 1, "leaf3" if k % 4 else "leaf4")


@prop("ahwahnee/gate_post_a", lit=True)
@prop("ahwahnee/gate_post_b", lit=False)
def gate_post(cv, x0, y0, w, h, lit):
    cv.rect(x0 + 1, y0 + 18, w - 2, h - 18, "ink")
    yy, row = y0 + 19, 0
    while yy < y0 + h - 8:
        rh = min(10, y0 + h - 8 - yy)
        split = x0 + w // 2 + (4 if row % 2 else -4)
        for a, b in ((x0 + 2, split), (split, x0 + w - 2)):
            cv.box(a, yy, b - a, rh, "stone", 3 if noise(a, row, cv.seed) < 0.55 else 2, edge=False)
            cv.vl(b - 1, yy, rh, "stone0")
            cv.hl(a, yy + rh - 1, b - a, "stone0")
        yy += rh
        row += 1
    cv.box(x0, y0 + h - 9, w, 9, "stone", 3)
    cv.box(x0, y0 + 16, w, 6, "stone", 4)
    cv.box(x0 + 7, y0 + 3, w - 14, 14, "iron", 2)
    cv.rect(x0 + 10, y0 + 6, w - 20, 9, "glow3" if lit else "char2")
    cv.rect(x0 + 13, y0 + 8, w - 26, 5, "glow5" if lit else "char3")
    cv.box(x0 + 5, y0, w - 10, 4, "iron", 3)


# ------------------------------------------------------------- campfires
def _flames(cv, cx, base, size, frame):
    """Three tongues that sway with the frame, and two sparks."""
    for col, k in (("orange2", 1.0), ("orange3", 0.82), ("glow3", 0.58), ("glow4", 0.34)):
        for t, (dx, tall) in enumerate(((-0.55, 0.7), (0.05, 1.0), (0.6, 0.62))):
            sway = (-2, 1, 2, -1)[(frame + t) % 4]
            hh = size * tall * k * (1 + ((frame + t * 2) % 4 - 1.5) * 0.09)
            half = max(1.5, size * 0.32 * k)
            x = cx + dx * size * 0.6
            cv.poly([(x - half, base), (x - half * 0.7, base - hh * 0.4), (x + sway, base - hh),
                     (x + half * 0.7, base - hh * 0.35), (x + half, base)], col)
        cv.ellipse(cx, base - 1, size * 0.62 * k, 3.4 * k + 1, col)
    for i in range(2):
        cv.rect(cx - 9 + ((frame * 7 + i * 13) % 18), base - size - 4 - (frame * 3 + i * 5) % 8, 2, 2,
                "glow4" if i else "orange4")


def _fire(cv, cx, cy, rx, ry, size, frame):
    n = max(8, int(rx / 3))
    for back in (True, False):
        if not back:
            cv.line(cx - rx * 0.6, cy + 2, cx + rx * 0.45, cy - 3, "ink", 5)
            cv.line(cx - rx * 0.6, cy + 2, cx + rx * 0.45, cy - 3, "darkwood2", 3)
            cv.line(cx - rx * 0.4, cy - 3, cx + rx * 0.55, cy + 2, "ink", 5)
            cv.line(cx - rx * 0.4, cy - 3, cx + rx * 0.55, cy + 2, "darkwood3", 3)
            _flames(cv, cx, cy, size, frame)
        for i in range(n):
            a = (i + 0.5) / n * 6.2832
            if (np.sin(a) < 0) == back:
                cv.stone(cx + np.cos(a) * rx, cy + np.sin(a) * ry, 5, 3.6, "stone", 3, i)
        if back:
            cv.ellipse(cx, cy, rx - 2, ry - 1, "char1")
            cv.ellipse(cx, cy, rx * 0.6, ry * 0.55, "orange1")


@prop("lamon/campfire", frames=4, whole=True)
def campfire(cv, x0, y0, w, h, frame):
    _fire(cv, w / 2 - 0.5, h - 14, w / 2 - 8, 8, 30, frame)


@prop("buildings/camp4_fire_ring", frames=4, whole=True)
def camp4_fire(cv, x0, y0, w, h, frame):
    _fire(cv, w / 2 - 0.5, h - 13, w / 2 - 7, 8, 27, frame)


# ------------------------------------------------------------- the stables
def _fence(cv, x0, y0, w, h, posts):
    for ry in (y0 + 4, y0 + 13):
        cv.rail(x0, ry, w, 4, "wood")
    for px in posts:
        cv.pole(px, y0, 7, h, "wood")


@prop("buildings/stables_corral_front")
def corral_front(cv, x0, y0, w, h):
    n = 5
    _fence(cv, x0, y0, w, h, [x0 + round(i * (w - 7) / n) for i in range(n + 1)])
    a, b = x0 + round(2 * (w - 7) / n) + 7, x0 + round(3 * (w - 7) / n)
    cv.line(a, y0 + h - 5, b - 2, y0 + 3, "ink", 5)          # the gate's brace
    cv.line(a, y0 + h - 4, b - 2, y0 + 4, "wood4", 3)


@prop("buildings/stables_corral_back")
def corral_back(cv, x0, y0, w, h):
    n = 5
    _fence(cv, x0, y0, w, 26, [x0 + round(i * (w - 7) / n) for i in range(n + 1)])
    for px in (x0, x0 + w - 7):                             # the sides, going away
        cv.rect(px + 1, y0 + 24, 5, h - 24, "ink")
        cv.rect(px + 2, y0 + 24, 3, h - 24, "wood2")
        cv.vl(px + 2, y0 + 24, h - 24, "wood4")
        for yy in (y0 + 30, y0 + 52, y0 + h - 12):
            cv.pole(px, yy, 7, 12, "wood")
    cv.box(x0 + 14, y0 + 30, 34, 20, "gold", 3)             # hay
    for i in range(30):
        cv.hl(x0 + 16 + int(noise(i, 1) * 27), y0 + 32 + int(noise(i, 2) * 15), 3, "gold4" if i % 3 else "gold2")
    cv.vl(x0 + 25, y0 + 31, 18, "wood2")
    cv.vl(x0 + 37, y0 + 31, 18, "wood2")
    cv.box(x0 + w - 52, y0 + 32, 40, 17, "oldwood", 3)      # trough
    cv.rect(x0 + w - 49, y0 + 35, 34, 7, "blue2")
    cv.rect(x0 + w - 49, y0 + 37, 34, 5, "blue3")
    cv.hl(x0 + w - 45, y0 + 37, 12, "blue5")


@prop("buildings/stables_loads")
def loads(cv, x0, y0, w, h):
    """Mule loads waiting: two wooden panniers and a canvas pack."""
    bw = w * 34 // 100
    for i in range(2):
        x = x0 + i * bw
        cv.box(x, y0, bw, h, "wood", 3 - i)
        cv.hl(x + 1, y0 + h // 2, bw - 2, rgba("wood", 1))
        cv.hl(x + 1, y0 + h // 2 + 1, bw - 2, rgba("wood", 4 - i))
        cv.rect(x + bw // 2 - 3, y0 + 4, 6, 5, "gold3")
        cv.hl(x + bw // 2 - 2, y0 + 5, 4, "gold5")
    x = x0 + bw * 2
    cv.box(x, y0 + 5, w - bw * 2, h - 5, "canvas", 3)
    for sx in (x + 4, x + w - bw * 2 - 6):
        cv.vl(sx, y0 + 6, h - 7, "wood2")


# ------------------------------------------------------------- Camp Curry
@prop("curry/firefall_board")
def firefall_board(cv, x0, y0, w, h):
    """The evening's Firefall, painted on a board."""
    for px in (x0 + 8, x0 + w - 17):
        cv.pole(px, y0 + h - 18, 9, 18, "wood", cap=False)
    cv.box(x0, y0, w, h - 14, "wood", 3)
    ix, iy, iw, ih = x0 + 4, y0 + 4, w - 8, h - 22
    cv.rect(ix, iy, iw, ih, "blue0")
    for i in range(14):
        cv.px(ix + int(noise(i, 1, cv.seed) * iw), iy + int(noise(i, 2, cv.seed) * ih * 0.4), "white4")
    cv.poly([(ix, iy + 14), (ix + 16, iy + 9), (ix + 30, iy + 11), (ix + 34, iy + ih - 1), (ix, iy + ih - 1)], "iron1")
    cv.poly([(ix + iw - 1, iy + 16), (ix + iw - 14, iy + 20), (ix + iw - 8, iy + ih - 1), (ix + iw - 1, iy + ih - 1)],
            "char1")
    for yy in range(iy + 11, iy + ih - 3):
        t = (yy - iy - 11) / max(1, ih - 14)
        half = 1 + int(t * 4)
        fx = ix + 31 + int(t * 3)
        cv.hl(fx - half, yy, half * 2 + 1, "orange2")
        cv.hl(fx - half // 2, yy, half + 1, "orange4")
        if yy % 3:
            cv.px(fx, yy, "glow4")
    cv.ellipse(ix + 34, iy + ih - 3, 9, 3, "glow3")
    for xx in range(ix + 2, ix + iw - 2, 7):
        cv.poly([(xx, iy + ih - 1), (xx + 3, iy + ih - 8), (xx + 6, iy + ih - 1)], "green0")


@prop("curry/ice_rink")
def ice_rink(cv, x0, y0, w, h):
    cv.rect(x0, y0, w, h, "white4")
    cv.rect(x0 + 6, y0 + 5, w - 12, h - 26, "ink")
    cv.rect(x0 + 7, y0 + 6, w - 14, h - 28, "wood3")
    cv.hl(x0 + 7, y0 + 6, w - 14, "wood4")
    cv.rect(x0 + 12, y0 + 11, w - 24, h - 38, "blue5")
    for i in range(34):                                     # skate marks
        sx = x0 + 16 + int(noise(i, 1) * (w - 48))
        sy = y0 + 15 + int(noise(i, 2) * (h - 48))
        cv.line(sx, sy, sx + 6 + i % 7, sy + (i % 3) - 1, "white5" if i % 2 else "white3")
    for xx in range(x0 + 12, x0 + w - 8, 14):
        cv.rect(xx, y0 + 6, 2, 4, "wood1")
        cv.rect(xx, y0 + h - 26, 2, 4, "wood1")
    cv.plank(x0 + 12, y0 + h - 17, 30, 7, "wood", 3)        # a bench for lacing
    for lx in (x0 + 15, x0 + 35):
        cv.box(lx, y0 + h - 11, 4, 8, "darkwood", 3)
    bx = x0 + w - 30                                        # the fire barrel
    cv.box(bx, y0 + h - 24, 16, 18, "iron", 2)
    cv.hl(bx + 1, y0 + h - 17, 14, "iron4")
    cv.poly([(bx + 3, y0 + h - 23), (bx + 6, y0 + h - 32), (bx + 8, y0 + h - 27), (bx + 11, y0 + h - 34),
             (bx + 13, y0 + h - 23)], "orange3")
    cv.poly([(bx + 6, y0 + h - 23), (bx + 8, y0 + h - 29), (bx + 11, y0 + h - 23)], "glow4")


@prop("curry/pool")
def pool(cv, x0, y0, w, h):
    cv.rect(x0, y0, w, h, "stone4")
    for yy in range(y0 + 13, y0 + h, 14):                    # deck flags
        cv.hl(x0, yy, w, "stone3")
    for row, yy in enumerate(range(y0, y0 + h, 14)):
        for xx in range(x0 + 8 + (row % 2) * 11, x0 + w, 22):
            cv.vl(xx, yy, 13, "stone3")
    cv.box(x0 + 12, y0 + 9, w - 24, h - 34, "white", 4)
    cv.rect(x0 + 17, y0 + 14, w - 34, h - 44, "blue2")
    cv.rect(x0 + 19, y0 + 18, w - 36, h - 48, "blue3")
    for i in range(44):
        sx = x0 + 22 + int(noise(i, 1) * (w - 52))
        sy = y0 + 21 + int(noise(i, 2) * (h - 56))
        cv.hl(sx, sy, 6, "blue4")
        cv.hl(sx + 2, sy - 1, 3, "blue5" if i % 3 == 0 else "blue4")
    for xx in (x0 + w - 44, x0 + w - 34):                    # ladder
        cv.vl(xx, y0 + 6, 16, "steel1")
        cv.vl(xx + 1, y0 + 6, 16, "steel5")
    for yy in (y0 + 13, y0 + 18):
        cv.hl(x0 + w - 42, yy, 8, "steel4")
    for i, xx in enumerate((x0 + 22, x0 + 54)):              # towels
        cv.box(xx, y0 + h - 19, 26, 10, "red" if i == 0 else "gold", 3)
        cv.rect(xx + 14, y0 + h - 18, 10, 8, "white4")
    cv.pole(x0 + w - 20, y0 + h - 22, 5, 18, "wood", cap=False)
    cv.ellipse(x0 + w - 18, y0 + h - 22, 9, 6, "ink")
    cv.ellipse(x0 + w - 18, y0 + h - 23, 8, 5, "gold3")


@prop("curry/string_lights", "curry/string_lights_112", "curry/string_lights_176", "curry/string_lights_224")
def string_lights(cv, x0, y0, w, h):
    """The wire and its bulbs, each bulb where the night glow expects it."""
    name = {192: "", 224: "_112", 352: "_176", 448: "_224"}[cv.w]
    a = old("curry/string_lights" + name)
    lit = (a[..., 3] > 0) & (a[..., 0] > 200) & (a[..., 1] > 140)
    top = {}
    for x in range(cv.w):
        ys = np.where(a[:, x, 3] > 0)[0]
        if len(ys):
            top[x] = int(ys[0]) + 1
    xs = sorted(top)
    for x in xs:
        cv.px(x, top[x], "iron1")
    cols = np.where(lit.any(axis=0))[0]
    runs = []
    for x in cols:
        if runs and x - runs[-1][-1] <= 2:
            runs[-1].append(x)
        else:
            runs.append([x])
    for run in runs:
        x = int(run[len(run) // 2])
        y = int(np.where(lit[:, x])[0].min()) if lit[:, x].any() else top.get(x, 0) + 2
        cv.rect(x - 1, y - 2, 3, 2, "iron2")
        cv.rect(x - 2, y, 5, 4, "ink")
        cv.rect(x - 1, y, 3, 5, "glow3")
        cv.px(x, y + 1, "glow5")
        cv.px(x, y + 2, "glow4")


# ------------------------------------------------------------- banner, signs
@prop("high_sierra/festival/prom_banner")
def prom_banner(cv, x0, y0, w, h):
    from signs import text, width
    for px in (x0 + 1, x0 + w - 9):
        cv.pole(px, y0, 8, h, "wood")
    for yy, d in ((y0 + 8, 1), (y0 + 34, -1)):
        cv.line(x0 + 8, yy, x0 + 14, yy + d * 2, "canvas3")
        cv.line(x0 + w - 9, yy, x0 + w - 15, yy + d * 2, "canvas3")
    cv.box(x0 + 12, y0 + 6, w - 24, 32, "white", 4)
    cv.hl(x0 + 14, y0 + 8, w - 28, "white5")
    total = width("SUNRISE", True) * 1 + 8 + width("PROM", True)
    a = x0 + w // 2 - total // 2
    for word, ramp in (("SUNRISE", "pink"), ("PROM", "blue")):
        ww = width(word, True)
        text(cv, word, a + ww // 2, y0 + 18, rgba(ramp, 3), bold=True, shadow=rgba(ramp, 1))
        a += ww + 8
    for i, xx in enumerate(range(x0 + 18, x0 + w - 18, 13)):
        ramp = ("gold", "pink", "teal")[i % 3]
        cv.vl(xx, y0 + 38, 3, "canvas3")
        cv.poly([(xx, y0 + 40), (xx + 4, y0 + 44), (xx, y0 + 49), (xx - 4, y0 + 44)], "ink")
        cv.poly([(xx, y0 + 42), (xx + 2, y0 + 44), (xx, y0 + 47), (xx - 2, y0 + 44)], rgba(ramp, 4))


@prop("may_lake/water_sign")
def water_sign(cv, x0, y0, w, h):
    from signs import board, text
    cv.pole(x0 + w // 2 - 5, y0 + 26, 10, h - 26, "wood", cap=False)
    board(cv, x0, y0, w, 36, "darkwood")
    text(cv, "NO SWIM", x0 + w // 2, y0 + 8, "white4", bold=True)
    text(cv, "WATER", x0 + w // 2, y0 + 20, "white4", bold=True)


@prop("sunrise_lakes/saddle_sign")
def saddle_sign(cv, x0, y0, w, h):
    """The saddle's junction post: two rust-steel plates, the park's way."""
    from signs import text, width
    a = old("sunrise_lakes/saddle_sign")[..., 3] > 0
    post = x0 + int(np.argmax(a.sum(axis=0) > h * 0.6)) - x0 if (a.sum(axis=0) > h * 0.6).any() else w // 2
    cv.box(post - 1, y0 + 2, 8, h - 2, "darkwood", 1)
    plates = [(("SUNRISE LAKES TR", "SUNRISE HSC 2.5"), post - 1, 1),
              (("CLOUDS REST 2.4", "TENAYA LAKE 2.6"), post + 7, -1)]
    for i, (rows, edge, way) in enumerate(plates):
        pw = max(width(t) for t in rows) + 10
        px = edge if way > 0 else edge - pw
        py = y0 + i * (h // 3)
        cv.rect(px, py, pw, 24, "ink")
        cv.rect(px + 1, py + 1, pw - 2, 22, (95, 48, 31, 255))
        cv.hl(px + 1, py + 1, pw - 2, (154, 90, 51, 255))
        cv.hl(px + 1, py + 22, pw - 2, (46, 23, 15, 255))
        for k in range(pw // 3):
            cv.rect(px + 2 + int(noise(k, i) * (pw - 6)), py + 3 + int(noise(i, k) * 18), 2, 1,
                    (74, 36, 22, 255) if k % 2 else (138, 75, 38, 255))
        for j, t in enumerate(rows):
            text(cv, t, px + pw // 2, py + 4 + j * 10, (234, 223, 196, 255), shadow=(46, 23, 15, 255))
