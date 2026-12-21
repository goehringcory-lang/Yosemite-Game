"""The garden's hedges and beds, a few yard pieces, and the old wooden way
signs the area builders still make."""
from __future__ import annotations

import numpy as np

from draw import noise, rgba
from paint import old, prop


def _foliage(cv, m, seed=0):
    """Clipped leaves filling a mask: little clusters lit from above."""
    if not m.any():
        return
    cv.fill(m, "leaf2")
    ys, xs = np.where(m)
    for y in range(ys.min() + 2, ys.max(), 4):
        for x in range(xs.min() + 2 + (y // 4 % 2) * 2, xs.max(), 5):
            jx, jy = x + int(noise(x, y, seed) * 3) - 1, y + int(noise(y, x, seed) * 3) - 1
            if 0 <= jx < cv.w - 2 and 0 <= jy < cv.h - 2 and m[jy, jx]:
                cv.rect(jx, jy, 2, 1, "leaf4")
                cv.px(jx - 1, jy + 1, "leaf3")
                cv.rect(jx + 1, jy + 2, 2, 1, "leaf1")


def _hedge(cv, x0, y0, w, h, front=True):
    cv.rect(x0, y0, w, h, "ink")
    m = np.zeros((cv.h, cv.w), bool)
    m[y0 + 1:y0 + h - 1, x0 + 1:x0 + w - 1] = True
    _foliage(cv, m, cv.seed)
    if front:                                               # the clipped face below the top
        face = m.copy()
        face[:y0 + h * 55 // 100] = False
        cv.shade(face, -1)
        cv.hl(x0 + 1, y0 + h * 55 // 100, w - 2, "leaf4")
    cv.hl(x0 + 1, y0 + h - 2, w - 2, "leaf0")


@prop("ahwahnee/garden_hedge_h")
def hedge_h(cv, x0, y0, w, h):
    _hedge(cv, x0, y0, w, h)


@prop("ahwahnee/garden_hedge_v")
def hedge_v(cv, x0, y0, w, h):
    _hedge(cv, x0, y0, w, h, front=False)
    cv.vl(x0 + 1, y0, h, "leaf4")
    cv.vl(x0 + w - 2, y0, h, "leaf1")


@prop("ahwahnee/garden_hedge_corner")
def hedge_corner(cv, x0, y0, w, h):
    _hedge(cv, x0, y0, w, h)


@prop("ahwahnee/garden_topiary")
def topiary(cv, x0, y0, w, h):
    cx = x0 + (w - 1) / 2
    pot = y0 + h - 18
    cv.pole(x0 + w // 2 - 3, pot - 10, 6, 12, "darkwood", cap=False)
    tiers = [(y0 + h - 30, w / 2 - 1, 10), (y0 + h - 43, w / 2 - 5, 10), (y0 + 18, w / 2 - 9, 9), (y0 + 7, 6, 7)]
    for cy, rx, ry in tiers:
        cv.ellipse(cx, cy, rx + 1, ry + 1, "ink")
        m = cv.mask_ellipse(cx, cy, rx, ry)
        _foliage(cv, m, int(cy))
        cv.shade(m & ~cv.mask_ellipse(cx - 2, cy - 3, rx, ry), -1)
    cv.poly([(x0 + 3, pot + 3), (x0 + w - 4, pot + 3), (x0 + w - 8, y0 + h - 1), (x0 + 7, y0 + h - 1)], "ink")
    cv.poly([(x0 + 5, pot + 4), (x0 + w - 6, pot + 4), (x0 + w - 9, y0 + h - 2), (x0 + 8, y0 + h - 2)], "orange2")
    cv.vl(x0 + 10, pot + 6, 9, "orange3")
    cv.box(x0 + 2, pot, w - 4, 6, "orange", 3)


@prop("ahwahnee/garden_flowerbed_a", blooms=("red", "pink"))
@prop("ahwahnee/garden_flowerbed_b", blooms=("purple", "white"))
@prop("ahwahnee/garden_flowerbed_c", blooms=("gold", "orange"))
def flowerbed(cv, x0, y0, w, h, blooms):
    cx, cy = x0 + (w - 1) / 2, y0 + (h - 1) / 2
    cv.ellipse(cx, cy, w / 2, h / 2, "ink")
    cv.ellipse(cx, cy, w / 2 - 5, h / 2 - 5, "soil2")
    m = cv.mask_ellipse(cx, cy - 1, w / 2 - 6, h / 2 - 6)
    _foliage(cv, m, cv.seed)
    for i in range(46):
        a, r = noise(i, 1, cv.seed) * 6.2832, noise(i, 2, cv.seed) ** 0.5
        bx = cx + np.cos(a) * r * (w / 2 - 10)
        by = cy - 2 + np.sin(a) * r * (h / 2 - 9)
        ramp = blooms[i % 2]
        cv.ellipse(bx, by, 1.6, 1.6, rgba(ramp, 3))
        cv.px(bx - 1, by - 1, rgba(ramp, 5))
    n = 20
    for i in range(n):                                      # the stone kerb
        a = i / n * 6.2832
        cv.stone(cx + np.cos(a) * (w / 2 - 5), cy + np.sin(a) * (h / 2 - 5), 5, 3.6, "stone", 3, i)


@prop("ahwahnee/garden_table_umbrella")
def table_umbrella(cv, x0, y0, w, h):
    cx = x0 + w // 2
    foot = y0 + h
    for sx in (x0 + 8, x0 + w - 28):                        # iron chairs
        cv.box(sx, foot - 38, 20, 16, "green", 2)
        for k in range(sx + 4, sx + 17, 4):
            cv.vl(k, foot - 36, 12, "green0")
        cv.box(sx - 1, foot - 21, 22, 8, "white", 3)
        for lx in (sx, sx + 17):
            cv.box(lx, foot - 14, 4, 14, "green", 1)
    cv.pole(cx - 3, y0 + 24, 6, h - 30, "steel", cap=False)
    cv.ellipse(cx - 0.5, foot - 5, 14, 5, "ink")
    cv.ellipse(cx - 0.5, foot - 6, 12, 4, "green1")
    cv.ellipse(cx - 0.5, foot - 27, 28, 9, "ink")
    cv.ellipse(cx - 0.5, foot - 28, 27, 7.5, "white4")
    cv.ellipse(cx - 6, foot - 30, 14, 3.4, "white5")
    cv.box(cx + 7, foot - 34, 6, 6, "blue", 3)
    top = y0 + 4
    rim = y0 + h * 44 // 100
    m = cv.mask_ellipse(cx - 0.5, rim, w / 2 - 0.5, rim - top)
    ys, xs = np.mgrid[0:cv.h, 0:cv.w]
    m &= ys <= rim
    cv.fill(m, "ink")
    inner = cv.mask_ellipse(cx - 0.5, rim, w / 2 - 1.5, rim - top - 1) & (ys < rim)
    u = np.floor((xs - cx) / np.maximum(0.2, (ys - top + 6) / (rim - top + 6)) / 13).astype(int)
    cv.fill(inner, "white4")
    cv.fill(inner & (u % 2 == 0), "green3")
    cv.shade(inner & (xs > cx + w // 5), -1)
    for i, sx in enumerate(range(x0 + 1, x0 + w - 7, 9)):
        cv.box(sx, rim - 1, 9, 8, "green" if i % 2 == 0 else "white", 3)
    cv.rect(cx - 2, y0, 4, 6, "ink")
    cv.rect(cx - 1, y0 + 1, 2, 4, "gold4")


@prop("ahwahnee/garden_steps", "tuolumne/sunrise_stone_stair", whole=False)
def steps(cv, x0, y0, w, h):
    rise = 11
    for row, yy in enumerate(range(y0, y0 + h, rise)):
        rh = min(rise, y0 + h - yy)
        cv.rect(x0, yy, w, rh, "stone4")
        cv.hl(x0, yy, w, "stone5")
        if rh > 6:
            cv.rect(x0, yy + rh - 4, w, 4, "stone2")
            cv.hl(x0, yy + rh - 1, w, "stone0")
        xx = x0 + 8 + int(noise(row, 1, cv.seed) * 14)
        while xx < x0 + w - 4:
            cv.vl(xx, yy, rh - 1, "stone1")
            xx += 16 + int(noise(xx, row, cv.seed) * 14)
        for i in range(w // 8):
            cv.rect(x0 + 2 + int(noise(i, row, 3) * (w - 5)), yy + 2 + int(noise(row, i, 4) * max(1, rh - 6)), 2, 1,
                    "stone3")
    cv.vl(x0, y0, h, "ink")
    cv.vl(x0 + w - 1, y0, h, "ink")
    cv.hl(x0, y0 + h - 1, w, "ink")


@prop("buildings/camp4_duff_0", "buildings/camp4_duff_1", "buildings/camp4_duff_2", whole=True)
def duff(cv, x0, y0, w, h):
    """Fallen needles and bark flecks on the ground."""
    name = old("buildings/camp4_duff_0")
    for i in range(46):
        cx = 4 + noise(i, 1, cv.seed) * (w - 9)
        cy = 4 + noise(i, 2, cv.seed) * (h - 9)
        if ((cx - w / 2) / (w / 2)) ** 2 + ((cy - h / 2) / (h / 2)) ** 2 > 0.9:
            continue
        dx, dy = ((3, 1), (3, -1), (2, 2), (4, 0))[i % 4]
        cv.line(cx, cy, cx + dx, cy + dy, ("wood2", "wood3", "soil3", "gold2")[int(noise(i, 3, cv.seed) * 4)])
    del name


@prop("badger_pass/lift_line", "badger_pass/lift_rope", whole=True)
def lift_rope(cv, x0, y0, w, h):
    """The chair lift's two ropes and chairs, traced where the old ones ran."""
    name = "badger_pass/lift_line" if cv.w == 52 else "badger_pass/lift_rope"
    a = old(name)
    al = a[..., 3] > 0
    cols = al.sum(axis=0)
    ropes = [x for x in range(cv.w) if cols[x] > cv.h * 0.55]
    keep = []
    for x in ropes:
        if not keep or x - keep[-1] > 3:
            keep.append(x + 1)
    for x in keep:
        ys = np.where(al[:, min(x, cv.w - 1)])[0]
        if len(ys):
            cv.vl(x, ys.min(), ys.max() - ys.min() + 1, "iron3")
            cv.vl(x + 1, ys.min(), ys.max() - ys.min() + 1, "iron0")
    # chairs: the rows where the old picture was wider than its ropes
    for rope in keep:
        side = al[:, max(0, rope - 9):min(cv.w, rope + 9)].sum(axis=1)
        y = 0
        while y < cv.h:
            if side[y] >= 5:
                cv.vl(rope, y, 4, "iron1")
                cv.box(rope - 5, y + 3, 11, 7, "blue", 2)
                cv.hl(rope - 3, y + 6, 7, "iron1")
                y += 12
            else:
                y += 1
    if name.endswith("lift_line"):
        for y in (0, cv.h - 14):
            cv.ellipse((keep[0] + keep[-1]) / 2 if keep else w / 2, y + 7, 12, 6, "ink")
            cv.ellipse((keep[0] + keep[-1]) / 2 if keep else w / 2, y + 6, 10, 4.4, "steel3")


@prop("curry/bench")
def curry_bench(cv, x0, y0, w, h):
    for lx in (x0 + 4, x0 + w - 9):
        cv.box(lx, y0 + 4, 5, h - 4, "darkwood", 3)
    cv.plank(x0 + 1, y0, w - 2, 6, "green", 3, grain=False)
    cv.plank(x0 + 1, y0 + 6, w - 2, 6, "green", 3, grain=False)
    cv.plank(x0, y0 + h - 13, w, 9, "wood", 4)


@prop("curry/gear_rack")
def gear_rack(cv, x0, y0, w, h):
    for px in (x0, x0 + w - 7):
        cv.pole(px, y0 + 2, 7, h - 2, "wood", cap=False)
    cv.plank(x0, y0, w, 7, "wood", 4)
    cv.plank(x0 + 3, y0 + h - 22, w - 6, 6, "wood", 3)
    for cx in (x0 + 15, x0 + 27):                           # coiled ropes
        cv.ellipse(cx, y0 + 17, 6.5, 11, "ink")
        cv.ellipse(cx, y0 + 17, 5.5, 10, "red3")
        cv.ellipse(cx, y0 + 17, 3.5, 7, "red4")
        cv.ellipse(cx, y0 + 17, 2, 4.5, "ink")
    for i, ramp in enumerate(("steel", "gold", "blue", "green", "steel")):
        sx = x0 + 36 + i * 5
        cv.vl(sx, y0 + 7, 14, "steel4")
        cv.vl(sx + 1, y0 + 7, 14, "steel1")
        cv.rect(sx - 1, y0 + 19, 4, 5, rgba(ramp, 3))
    for x, ramp in ((x0 + 10, "orange"), (x0 + w - 33, "blue")):
        cv.box(x, y0 + h - 16, 24, 14, ramp, 3)
        cv.hl(x + 4, y0 + h - 10, 16, rgba(ramp, 1))
    for xx in range(x0 + 12, x0 + w - 10, 5):
        cv.vl(xx, y0 + h - 17, 3, "steel3")


@prop("curry/planter")
def planter_one(cv, x0, y0, w, h):
    from furniture import planter
    planter(cv, x0, y0, w, h)


def _way_board(cv, x, y, w, h, way, words):
    """A sawn finger board pointed one way."""
    pts = [(x, y), (x + w - 6, y), (x + w - 1, y + h // 2), (x + w - 6, y + h - 1), (x, y + h - 1)]
    if way < 0:
        pts = [(2 * x + w - 1 - px, py) for px, py in pts]
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        cv.poly([(px + dx, py + dy) for px, py in pts], "ink")
    cv.poly(pts, "darkwood3")
    cv.hl(x + 5, y + 1, w - 10, "darkwood5")
    cv.hl(x + 5, y + h - 2, w - 10, "darkwood1")
    from signs import text, width
    if words and width(words, False) <= w - 8:
        text(cv, words, x + w // 2 - way * 2, y + (h - 7) // 2, "white4")
    else:
        for xx in range(x + 8, x + w - 10, 6):
            cv.rect(xx, y + h // 2 - 1, 4, 2, "white4")


def _way_post(cv, x0, y0, w, h, rows):
    cx = x0 + w // 2
    cv.pole(cx - 4, y0 + 2, 8, h - 2, "wood")
    bh = min(16, (h - 14) // max(1, len(rows)) - 2)
    for i, words in enumerate(rows):
        way = 1 if i % 2 == 0 else -1
        _way_board(cv, x0 + 1, y0 + 4 + i * (bh + 2), w - 2, bh, way, words)


@prop("curry/trail_post", rows=("APRON", "4 MILE"))
@prop("curry/trail_post_apron", rows=("APRON", "TRAIL"))
@prop("curry/trail_post_cabins", rows=("CABINS",))
@prop("curry/trail_post_home", rows=("HOME",))
@prop("glacier/trail_post", rows=("", "", ""))
def way_post(cv, x0, y0, w, h, rows):
    _way_post(cv, x0, y0, w, h, rows)


# ------------------------------------------------- signs the builders still make
# Scenes now show the baked rust-steel signs over these, but a builder rerun
# makes them again, so they are kept in the same steel.
OLD_SIGNS = [
    "echo_creek/echo_valley_sign", "echo_creek/high_trail_sign", "fletcher_creek/emeric_sign",
    "fletcher_creek/lewis_sign", "long_meadow/pass_sign", "lyell/junction_canyon", "lyell/junction_head",
    "mariposa_grove/trail_sign_arrival", "mariposa_grove/trail_sign_plaza", "mariposa_grove/trail_sign_point",
    "may_lake/trail_sign", "mcgee_lake/murphy_sign", "mcgee_lake/ten_lakes_sign", "merced_lake/trail_sign",
    "merced_river/lost_valley_sign", "tioga/sign_dana", "tioga/sign_gaylor", "tioga/sign_mono", "tioga/sign_parker",
    "tioga/sign_spillway", "tuolumne/glen_aulin_junction_sign", "tuolumne/glen_aulin_mcgee_sign",
    "tuolumne/junction_sign", "tuolumne_canyon/glen_sign", "tuolumne_canyon/pate_junction_sign",
    "vogelsang/junction_steel", "white_wolf/sign_campground", "white_wolf/sign_harden", "white_wolf/sign_lukens",
    "white_wolf/sign_pass", "white_wolf/sign_ten_lakes", "white_wolf/sign_white_wolf",
    "white_wolf/sign_yosemite_creek",
]


@prop(*OLD_SIGNS)
def steel_sign(cv, x0, y0, w, h):
    cv.box(x0 + w // 2 - 4, y0 + 2, 8, h - 2, "darkwood", 1)
    ph = max(12, min(h - 10, h * 62 // 100))
    cv.rect(x0, y0, w, ph, "ink")
    cv.rect(x0 + 1, y0 + 1, w - 2, ph - 2, (95, 48, 31, 255))
    cv.hl(x0 + 1, y0 + 1, w - 2, (154, 90, 51, 255))
    cv.hl(x0 + 1, y0 + ph - 2, w - 2, (46, 23, 15, 255))
    for k in range(w * ph // 40):
        cv.rect(x0 + 2 + int(noise(k, 1, cv.seed) * (w - 5)), y0 + 3 + int(noise(k, 2, cv.seed) * (ph - 6)), 2, 1,
                (74, 36, 22, 255) if k % 2 else (138, 75, 38, 255))
    for j, yy in enumerate(range(y0 + 5, y0 + ph - 5, 8)):
        xx = x0 + 5
        end = x0 + w - 6 - int(noise(j, 5, cv.seed) * w * 0.3)
        while xx < end:
            n = 3 + int(noise(xx, j, cv.seed) * 7)
            cv.rect(xx, yy + 1, min(n, end - xx), 3, (46, 23, 15, 255))
            cv.rect(xx, yy, min(n, end - xx), 3, (234, 223, 196, 255))
            xx += n + 3
