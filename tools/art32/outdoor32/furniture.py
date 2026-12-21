"""Tables, benches, bear boxes, crates, barrels and other everyday things."""
from __future__ import annotations

from draw import noise, rgba
from paint import prop


# ------------------------------------------------------------- picnic tables
def _picnic(cv, x0, y0, w, h, ramp):
    """A plank picnic table from the front and a little above."""
    foot = y0 + h
    top_h = max(10, h * 42 // 100)
    ty = y0 + 4
    cv.plank(x0 + 6, y0, w - 12, 7, ramp, 2)                    # far bench
    for lx in (x0 + 9, x0 + w - 14):                            # legs
        cv.box(lx, ty + top_h, 5, foot - ty - top_h, ramp, 2)
    cv.plank(x0 + 2, ty, w - 4, top_h, ramp, 3)
    planks = max(2, top_h // 5)
    step = (top_h - 2) / planks
    for i in range(1, planks):
        py = ty + 1 + round(i * step)
        cv.hl(x0 + 3, py - 1, w - 6, rgba(ramp, 1))
        cv.hl(x0 + 3, py, w - 6, rgba(ramp, 4))
    for bx in (x0 + 7, x0 + w - 9):
        for i in range(planks):
            cv.px(bx, ty + 3 + round(i * step), rgba(ramp, 0))
    cv.plank(x0 + 2, ty + top_h - 1, w - 4, 5, ramp, 2, grain=False)   # its front edge
    by = foot - max(10, h * 27 // 100)
    for lx in (x0 + 3, x0 + w - 8):
        cv.box(lx, by + 4, 5, foot - by - 4, ramp, 2)
    cv.plank(x0, by, w, 7, ramp, 3)


@prop("buildings/camp4_table", ramp="wood")
@prop("clutter/picnic_table", ramp="oldwood")
@prop("crane_flat/picnic_table", ramp="darkwood")
def picnic(cv, x0, y0, w, h, ramp):
    _picnic(cv, x0, y0, w, h, ramp)


@prop("buildings/camp4_table_cook")
def picnic_cook(cv, x0, y0, w, h):
    _picnic(cv, x0, y0, w, h, "wood")
    tx, ty = x0 + 8, y0 + 5
    cv.box(tx, ty + 2, 22, 11, "green", 3)                      # stove
    cv.rect(tx + 2, ty + 4, 18, 3, "iron1")
    for bx in (tx + 5, tx + 15):
        cv.hl(bx - 2, ty + 5, 5, "steel4")
    cv.box(tx + 11, ty - 4, 11, 9, "steel", 3)                  # pot
    cv.hl(tx + 11, ty - 4, 11, "ink")
    cv.hl(tx + 12, ty - 3, 9, "steel5")
    cv.rect(tx + 22, ty - 1, 4, 2, "iron2")
    cv.box(x0 + w - 24, ty + 4, 7, 9, "red", 3)                 # mug
    cv.px(x0 + w - 17, ty + 7, "ink")
    cv.box(x0 + w - 16, ty - 2, 8, 14, "glow", 3)               # lantern
    cv.box(x0 + w - 17, ty - 4, 10, 4, "green", 2)
    cv.box(x0 + w - 17, ty + 10, 10, 4, "green", 2)


@prop("buildings/camp4_table_rack")
def picnic_rack(cv, x0, y0, w, h):
    _picnic(cv, x0, y0, w, h, "wood")
    ty = y0 + 6
    cv.ellipse(x0 + 17, ty + 7, 10, 7, "ink")                   # rope
    for r, k in ((9, 3), (7, 4), (5, 2), (4, 4)):
        cv.ellipse(x0 + 17, ty + 7, r, r * 0.65, rgba("blue", k))
    cv.ellipse(x0 + 17, ty + 7, 2, 1.3, "ink")
    cv.hl(x0 + 31, ty + 3, 24, "ink")                           # a rack of nuts and cams
    for i in range(6):
        sx = x0 + 32 + i * 4
        cv.vl(sx, ty + 4, 5 + i % 3, "steel4")
        cv.rect(sx - 1, ty + 9 + i % 3, 3, 3, rgba(["red", "gold", "blue", "green", "purple", "steel"][i], 3))
    cv.box(x0 + w - 15, ty + 3, 9, 9, "orange", 3)              # chalk bag
    cv.rect(x0 + w - 13, ty + 4, 5, 2, "white4")


@prop("curry/patio_table")
def patio_table(cv, x0, y0, w, h):
    """A round table under a striped umbrella, two log stools."""
    cx = x0 + w // 2
    foot = y0 + h
    cv.pole(cx - 3, y0 + 18, 6, h - 24, "wood", cap=False)
    for sx in (x0, x0 + w - 12):
        cv.box(sx, foot - 15, 12, 15, "darkwood", 3)
        cv.ellipse(sx + 5.5, foot - 15, 6, 3.4, "ink")
        cv.ellipse(sx + 5.5, foot - 15, 5, 2.4, "wood4")
    cv.ellipse(cx - 0.5, foot - 18, w * 0.34, 7, "ink")
    cv.ellipse(cx - 0.5, foot - 19, w * 0.34 - 1, 5.5, "wood4")
    cv.ellipse(cx - 2.5, foot - 20, w * 0.22, 3, "wood5")
    cv.box(cx - 8, foot - 6, 16, 6, "darkwood", 3)
    # canopy
    ch = h * 40 // 100
    m = cv.mask_ellipse(cx - 0.5, y0 + ch, w / 2 - 0.5, ch - 1)
    import numpy as np
    ys, xs = np.mgrid[0:cv.h, 0:cv.w]
    m &= ys <= y0 + ch - 4
    grown = m.copy()
    grown[1:] |= m[:-1]
    grown[:-1] |= m[1:]
    grown[:, 1:] |= m[:, :-1]
    grown[:, :-1] |= m[:, 1:]
    cv.fill(grown, "ink")
    u = np.round((xs - cx) / np.maximum(0.25, (ys - y0 + 3) / ch)).astype(int)
    red = m & (((u + 500) // 11) % 2 == 0)
    cv.fill(m, "white4")
    cv.fill(red, "red3")
    cv.shade(m & (xs > cx + w // 5), -1)
    for sx in range(x0 + 2, x0 + w - 5, 7):                      # scalloped valance
        ramp = "red" if ((sx - x0) // 7) % 2 == 0 else "white"
        cv.box(sx, y0 + ch - 5, 7, 5, ramp, 3)
    cv.rect(cx - 2, y0 - 0, 3, 3, "ink")


@prop("tuolumne/glen_aulin_log_bench")
def log_bench(cv, x0, y0, w, h):
    """A split log on two rounds."""
    for lx in (x0 + 5, x0 + w - 13):
        cv.box(lx, y0 + 8, 8, h - 8, "darkwood", 3)
    cv.rail(x0, y0 + 1, w, h - 9, "wood", ends=True)


# ------------------------------------------------------------- bear boxes
def bear_locker(cv, x, y, w, h):
    """A park food locker: brown plate steel, two doors, a latch guard, on a pad."""
    cv.box(x, y + h - 5, w, 5, "stone", 3)
    body = h - 4
    cv.box(x + 1, y, w - 2, body, "darkwood", 3)
    cv.box(x, y, w, 6, "darkwood", 4)
    cv.hl(x + 2, y + 1, w - 4, "darkwood5")
    mid = x + w // 2
    cv.vl(mid, y + 6, body - 7, "ink")
    for dx, dw in ((x + 3, mid - x - 4), (mid + 2, x + w - mid - 5)):
        cv.hl(dx, y + 8, dw, "darkwood4")
        cv.vl(dx, y + 9, body - 12, "darkwood4")
        cv.vl(dx + dw - 1, y + 9, body - 12, "darkwood1")
        cv.hl(dx + 1, y + body - 4, dw - 1, "darkwood1")
        cv.px(dx + 2, y + 10, "steel3")
        cv.px(dx + dw - 3, y + 10, "steel3")
    cv.box(mid - 5, y + 9, 10, 5, "steel", 3)
    cv.hl(mid - 3, y + 11, 6, "iron1")
    cv.rect(mid - 3, y + 16, 6, 4, "white3")            # the bear notice
    cv.rect(mid - 1, y + 17, 2, 2, "darkwood1")


# the park's one locker, wherever it stands
LOCKER_W, LOCKER_H = 34, 30


@prop("buildings/bear_box", size=(36, 32))
def bear_camp(cv, x0, y0, w, h):
    bear_locker(cv, 1, cv.h - 1 - LOCKER_H, LOCKER_W, LOCKER_H)


@prop("tuolumne/glen_aulin_bear_box")
def bear_one(cv, x0, y0, w, h):
    bear_locker(cv, x0 + (w - LOCKER_W) // 2, y0 + h - LOCKER_H, LOCKER_W, LOCKER_H)


@prop("vogelsang/bear_box")
def bear_two(cv, x0, y0, w, h):
    """Two lockers side by side."""
    left = x0 + (w - LOCKER_W * 2) // 2
    for i in range(2):
        bear_locker(cv, left + i * LOCKER_W, y0 + h - LOCKER_H, LOCKER_W, LOCKER_H)


# ------------------------------------------------------------- crates, barrels
def _crate(cv, x, y, w, h, base=3):
    cv.box(x, y, w, h, "wood", base)
    lid = max(5, h // 4)
    cv.plank(x, y, w, lid, "wood", base + 1, grain=False)
    for yy in range(y + lid + 1, y + h - 2, 6):
        cv.hl(x + 1, yy + 4, w - 2, rgba("wood", base - 2))
        cv.hl(x + 1, yy + 5, w - 2, rgba("wood", base))
    cv.line(x + 4, y + h - 6, x + w - 6, y + lid + 2, rgba("wood", base - 2), 3)
    cv.line(x + 4, y + h - 6, x + w - 6, y + lid + 2, rgba("wood", base + 1), 2)
    for sx in (x + 1, x + w - 5):
        cv.rect(sx, y + lid, 4, h - lid - 1, rgba("wood", base - 1))
        cv.vl(sx, y + lid, h - lid - 1, rgba("wood", base + 1))
        cv.px(sx + 2, y + lid + 2, "iron3")
        cv.px(sx + 2, y + h - 4, "iron3")


@prop("clutter/crate")
def crate(cv, x0, y0, w, h):
    _crate(cv, x0, y0, w, h)


@prop("clutter/crate_stack")
def crate_stack(cv, x0, y0, w, h):
    s = w // 2
    _crate(cv, x0 + 3, y0, w * 45 // 100, h * 48 // 100, 2)
    _crate(cv, x0, y0 + h - h * 54 // 100, w * 42 // 100, h * 54 // 100, 3)
    _crate(cv, x0 + s - 3, y0 + h * 36 // 100, w - s + 3, h - h * 36 // 100, 3)


@prop("clutter/barrel")
def barrel(cv, x0, y0, w, h):
    cx = x0 + (w - 1) / 2
    m = cv.mask_ellipse(cx, y0 + h / 2, w / 2 + 0.5, h * 0.72)
    m[:y0 + 3] = False
    m[y0 + h:] = False
    cv.fill(m, "ink")
    for i in range(1, w - 1):
        t = i / w
        k = 4 if t < 0.3 else 3 if t < 0.62 else 2 if t < 0.84 else 1
        col = m[:, x0 + i].nonzero()[0]
        if len(col) > 2:
            cv.vl(x0 + i, col[0] + 1, len(col) - 2, rgba("wood", k))
    for i in range(5, w - 3, 5):
        cv.vl(x0 + i, y0 + 6, h - 8, "wood1")
    for yy in (y0 + 7, y0 + h - 8):
        row = m[yy].nonzero()[0]
        cv.rect(row[0], yy - 1, len(row), 4, "ink")
        cv.hl(row[0] + 1, yy, len(row) - 2, "steel3")
        cv.hl(row[0] + 1, yy + 1, len(row) - 2, "steel1")
    cv.ellipse(cx, y0 + 4, w / 2 - 2, 3.6, "ink")
    cv.ellipse(cx, y0 + 4, w / 2 - 3, 2.6, "wood4")
    cv.hl(x0 + w // 2 - 4, y0 + 4, 8, "wood2")


@prop("clutter/milk_cans")
def milk_cans(cv, x0, y0, w, h):
    half = w // 2
    for i, bx in enumerate((x0, x0 + half)):
        d = 2 if i else 0
        cv.box(bx, y0 + 9 + d, half, h - 9 - d, "steel", 3)
        cv.box(bx + 2, y0 + 5 + d, half - 4, 6, "steel", 3)
        cv.box(bx + 4, y0 + 1 + d, half - 8, 5, "steel", 4)
        cv.box(bx + 3, y0 + d, half - 6, 3, "steel", 4)
        cv.vl(bx + 3, y0 + 11 + d, h - 14 - d, "steel5")
        for yy in (y0 + 14 + d, y0 + h - 6):
            cv.hl(bx + 1, yy, half - 2, "steel1")
            cv.hl(bx + 1, yy + 1, half - 2, "steel4")


@prop("clutter/trash_can")
def trash_can(cv, x0, y0, w, h):
    """A bear-proof park can: a hooded lid with a chute."""
    cv.box(x0 + 1, y0 + 9, w - 2, h - 9, "green", 2)
    for xx in range(x0 + 5, x0 + w - 3, 5):
        cv.vl(xx, y0 + 11, h - 14, "green1")
        cv.vl(xx + 1, y0 + 11, h - 14, "green3")
    cv.box(x0, y0, w, 11, "green", 3)
    cv.hl(x0 + 2, y0 + 1, w - 4, "green5")
    cv.box(x0 + 5, y0 + 3, w - 10, 6, "iron", 1)
    cv.hl(x0 + 7, y0 + 4, w - 14, "steel3")
    cv.hl(x0 + 2, y0 + h - 4, w - 4, "green0")


@prop("clutter/mailbox")
def mailbox(cv, x0, y0, w, h):
    cx = x0 + w // 2
    for lx in (x0 + 3, x0 + w - 7):
        cv.box(lx, y0 + h - 9, 4, 9, "iron", 2)
    m = cv.mask_ellipse(cx - 0.5, y0 + 9, w / 2 - 0.5, 9)
    cv.fill(m, "ink")
    cv.box(x0, y0 + 8, w, h - 16, "blue", 2)
    cv.ellipse(cx - 0.5, y0 + 9, w / 2 - 1.5, 8, "blue3")
    cv.rect(x0 + 1, y0 + 9, w - 2, 4, "blue3")
    cv.ellipse(cx - 4, y0 + 5, 3, 2, "blue5")
    cv.rect(x0 + 4, y0 + 12, w - 8, 3, "ink")            # slot
    cv.hl(x0 + 4, y0 + 15, w - 8, "blue4")
    cv.rect(x0 + 5, y0 + 19, w - 10, 6, "white4")
    cv.hl(x0 + 7, y0 + 21, w - 14, "red3")
    cv.hl(x0 + 7, y0 + 23, w - 14, "blue1")


@prop("clutter/newspaper_rack")
def newspaper_rack(cv, x0, y0, w, h):
    for lx in (x0 + 2, x0 + w - 5):
        cv.box(lx, y0 + h - 7, 3, 7, "iron", 2)
    cv.box(x0, y0, w, h - 6, "red", 3)
    cv.box(x0 + 2, y0 + 3, w - 4, 13, "steel", 3)
    cv.rect(x0 + 4, y0 + 5, w - 8, 9, "white4")
    cv.hl(x0 + 5, y0 + 6, w - 10, "ink")
    for yy in (y0 + 9, y0 + 11):
        cv.hl(x0 + 5, yy, w - 10, "steel1")
    cv.box(x0 + w // 2 - 3, y0 + 17, 6, 4, "steel", 3)


@prop("clutter/sandwich_board")
def sandwich_board(cv, x0, y0, w, h):
    for lx in (x0 + 2, x0 + w - 5):
        cv.box(lx, y0 + h - 7, 3, 7, "wood", 2)
    cv.box(x0, y0, w, h - 6, "wood", 3)
    cv.box(x0 + 2, y0 + 3, w - 4, h - 13, "green", 1)
    for i, c in enumerate(("white4", "gold4", "white3", "white3")):
        yy = y0 + 7 + i * 4
        cv.hl(x0 + 5 + i % 2, yy, w - 10 - (i * 3) % 5, c)


@prop("clutter/bicycle")
def bicycle(cv, x0, y0, w, h):
    r = h * 0.34
    wheels = ((x0 + r + 0.5, y0 + h - r - 1), (x0 + w - r - 1.5, y0 + h - r - 1))
    for cx, cy in wheels:
        ring = cv.mask_ellipse(cx, cy, r + 0.6, r + 0.6) & ~cv.mask_ellipse(cx, cy, r - 2.4, r - 2.4)
        cv.fill(ring, "ink")
        cv.fill(cv.mask_ellipse(cx, cy, r - 1.4, r - 1.4) & ~cv.mask_ellipse(cx, cy, r - 2.4, r - 2.4), "steel3")
        for dx, dy in ((1, 0), (0, 1), (0.7, 0.7), (0.7, -0.7)):
            cv.line(cx - dx * (r - 3), cy - dy * (r - 3), cx + dx * (r - 3), cy + dy * (r - 3), "steel2")
        cv.rect(cx - 1, cy - 1, 3, 3, "steel5")
    (ax, ay), (bx, by) = wheels
    seat = (x0 + w * 0.34, y0 + h * 0.28)
    crank = (x0 + w * 0.47, ay)
    head = (x0 + w * 0.68, y0 + h * 0.3)
    for p, q in (((ax, ay), seat), ((ax, ay), crank), (crank, seat), (seat, head), (crank, head), (head, (bx, by))):
        cv.line(p[0], p[1], q[0], q[1], "ink", 3)
    for p, q in (((ax, ay), seat), ((ax, ay), crank), (crank, seat), (seat, head), (crank, head), (head, (bx, by))):
        cv.line(p[0] + 1, p[1] + 1, q[0] + 1, q[1] + 1, "red3")
    cv.box(seat[0] - 5, seat[1] - 4, 11, 4, "darkwood", 2)
    cv.line(head[0], head[1], head[0] + 1, y0 + 3, "steel3", 2)
    cv.box(head[0] - 3, y0 + 1, 11, 4, "iron", 2)
    cv.ellipse(crank[0] + 0.5, crank[1] + 0.5, 3, 3, "steel4")


@prop("curry/bike_rack")
def bike_rack(cv, x0, y0, w, h):
    """Two camp bikes side by side in a steel rack."""
    from draw import Canvas
    for i, ramp in enumerate(("red", "blue")):
        one = Canvas(36, 30, cv.seed)
        bicycle(one, 1, 1, 34, 28)
        if ramp == "blue":
            for k in range(6):
                one.a[(one.a == rgba("red", k)).all(axis=-1)] = rgba("blue", k)
        m = one.a[..., 3] > 0
        cv.a[cv.h - 30:cv.h, x0 + i * (w - 36):x0 + i * (w - 36) + 36][m] = one.a[m]
    for sx in range(x0 + 6, x0 + w - 4, 12):
        cv.rect(sx, y0 + h - 14, 4, 13, "ink")
        cv.vl(sx + 1, y0 + h - 13, 11, "steel4")
        cv.vl(sx + 2, y0 + h - 13, 11, "steel2")
    cv.rail(x0, y0 + h - 5, w, 4, "steel")


@prop("clutter/wheelbarrow")
def wheelbarrow(cv, x0, y0, w, h):
    foot = y0 + h
    cv.line(x0 + w - 14, y0 + 7, x0 + w - 2, y0 + 9, "ink", 4)
    cv.line(x0 + w - 14, y0 + 8, x0 + w - 2, y0 + 10, "wood3", 2)
    cv.box(x0 + w - 17, y0 + 12, 4, foot - y0 - 12, "wood", 3)
    cv.ellipse(x0 + 9, foot - 8, 8, 8, "ink")
    cv.ellipse(x0 + 9, foot - 8, 6, 6, "iron1")
    cv.ellipse(x0 + 9, foot - 8, 2, 2, "steel4")
    tray = [(x0 + 3, y0 + 2), (x0 + w - 8, y0 + 2), (x0 + w - 15, y0 + h - 11), (x0 + 13, y0 + h - 11)]
    cv.poly([(x - 1 if x < x0 + w / 2 else x + 1, y) for x, y in tray], "ink")
    cv.poly(tray, "green2")
    cv.hl(x0 + 4, y0 + 2, w - 12, "ink")
    cv.hl(x0 + 4, y0 + 3, w - 12, "green5")
    cv.hl(x0 + 7, y0 + 6, w - 18, "green3")
    cv.ellipse(x0 + w / 2 - 3, y0 + 2, 10, 2.6, "soil3")
    cv.hl(x0 + w // 2 - 9, y0 + 1, 9, "soil4")


@prop("tuolumne/firewood_rack")
def firewood_rack(cv, x0, y0, w, h):
    """The store's firewood: split rounds stacked under a lettered board."""
    cv.plank(x0, y0, w, 14, "darkwood", 3)
    from signs import text
    text(cv, "FIREWOOD", x0 + w // 2, y0 + 3, "white4", bold=True)
    cv.rect(x0 + 2, y0 + 13, w - 4, h - 13, "char1")
    _stack(cv, x0 + 6, y0 + 16, w - 12, h - 20, 6)
    for px in (x0, x0 + w - 6):
        cv.pole(px, y0 + 12, 6, h - 12, "darkwood", cap=False)
    cv.plank(x0, y0 + h - 6, w, 6, "darkwood", 2, grain=False)


def _stack(cv, x, y, w, h, r, ramp="wood"):
    """Log ends stacked in offset rows, filling x, y, w, h from the ground up."""
    d = r * 2
    row = 0
    cy = y + h - r - 1
    while cy - r >= y - 2:
        cx = x + r + (r if row % 2 else 0)
        while cx + r <= x + w:
            cv.log_end(cx + int(noise(cx, row, cv.seed) * 2), cy, r - 0.6, ramp)
            cx += d
        cy -= d - 2
        row += 1


@prop("curry/woodpile")
def woodpile(cv, x0, y0, w, h):
    r = 5
    rows = 0
    cy = y0 + h - r - 1
    n = (w - 2) // (r * 2)
    while cy - r >= y0 - 2 and n > 0:
        start = x0 + (w - n * r * 2) // 2 + r
        for i in range(n):
            cv.log_end(start + i * r * 2, cy, r - 0.4)
        cy -= r * 2 - 2
        n -= 1
        rows += 1


@prop("tuolumne/woodpile")
def woodpile_long(cv, x0, y0, w, h):
    """A long pile between two stakes, a chopping block and axe at its end."""
    _stack(cv, x0 + 6, y0 + 2, w - 30, h - 2, 6)
    for px in (x0, x0 + w - 24):
        cv.pole(px, y0 + 3, 6, h - 3, "darkwood")
    bx = x0 + w - 17
    cv.box(bx, y0 + h - 14, 17, 14, "darkwood", 3)
    cv.ellipse(bx + 8, y0 + h - 14, 8.5, 3, "ink")
    cv.ellipse(bx + 8, y0 + h - 14, 7.5, 2, "wood5")
    cv.line(bx + 10, y0 + h - 33, bx + 7, y0 + h - 16, "ink", 4)
    cv.line(bx + 11, y0 + h - 33, bx + 8, y0 + h - 17, "wood4", 2)
    cv.box(bx + 3, y0 + h - 21, 9, 7, "steel", 3)


@prop("clutter/firewood")
def firewood(cv, x0, y0, w, h):
    _stack(cv, x0, y0 + 8, w - 4, h - 8, 5)
    cv.pole(x0 + w - 12, y0, 6, h - 10, "wood", cap=True)
    cv.box(x0 + w - 11, y0 + 1, 10, 7, "steel", 3)


@prop("clutter/flower_bed_0", "clutter/flower_bed_1", "clutter/flower_bed_2")
def flower_bed(cv, x0, y0, w, h):
    wall = 9
    foot = y0 + h
    sets = {0: ("white", "gold", "purple", "red"), 1: ("gold", "orange", "gold", "white"),
            2: ("purple", "white", "red", "purple")}
    blooms = sets[cv.seed % 3]
    for x in range(x0 + 3, x0 + w - 3, 5):
        cy = y0 + 8 + int(noise(x, 1, cv.seed) * 4)
        cv.ellipse(x, cy, 4, 5, "leaf2" if noise(x, 2, cv.seed) < 0.5 else "leaf3")
        cv.px(x - 1, cy - 3, "leaf4")
        cv.px(x + 2, cy, "leaf1")
    for i, x in enumerate(range(x0 + 4, x0 + w - 4, 7)):
        ramp = blooms[i % len(blooms)]
        cy = y0 + 3 + int(noise(x, 3, cv.seed) * 7)
        cv.ellipse(x, cy, 2.4, 2.4, rgba(ramp, 3))
        cv.px(x - 1, cy - 1, rgba(ramp, 5))
        cv.px(x, cy, "gold4" if ramp != "gold" else "orange3")
    bw = 12
    for i, x in enumerate(range(x0, x0 + w - 3, bw)):
        cv.stone(x + min(bw, x0 + w - x) / 2 - 0.5, foot - wall / 2 - 0.5, min(bw, x0 + w - x) / 2 - 0.5,
                 wall / 2 - 0.5, "stone", 3, i)


@prop("curry/planter_0", "curry/planter_1", "curry/planter_2", "curry/planter_3")
def planter(cv, x0, y0, w, h):
    """A half barrel full of flowers."""
    ramp = ["purple", "red", "gold", "white"][cv.seed % 4]
    top = y0 + h * 45 // 100
    cv.box(x0 + 3, top, w - 6, y0 + h - top, "wood", 3)
    for xx in range(x0 + 8, x0 + w - 5, 6):
        cv.vl(xx, top + 1, y0 + h - top - 2, "wood1")
    for yy in (top + 4, y0 + h - 6):
        cv.hl(x0 + 4, yy, w - 8, "steel3")
        cv.hl(x0 + 4, yy + 1, w - 8, "steel1")
    for i in range(9):
        cx = x0 + 6 + (i * (w - 12)) // 8
        cy = top - 3 - (i % 2) * 3
        cv.ellipse(cx, cy, 5, 4, "leaf2")
        cv.px(cx - 2, cy - 2, "leaf4")
    for i in range(7):
        cx = x0 + 6 + int(noise(i, 1, cv.seed) * (w - 12))
        cy = y0 + 3 + int(noise(i, 2, cv.seed) * (top - y0 - 5))
        r = ["white", ramp][i % 3 > 0]
        cv.ellipse(cx, cy, 2.6, 2.6, "ink")
        cv.ellipse(cx, cy, 2, 2, rgba(r, 3))
        cv.px(cx - 1, cy - 1, rgba(r, 5))
        cv.px(cx, cy, "gold4" if r != "gold" else "orange3")
    cv.hl(x0 + 3, top, w - 6, "wood5")


@prop("clutter/edging")
def edging(cv, x0, y0, w, h):
    n = max(1, w // 13)
    for i in range(n):
        cv.stone(x0 + (i + 0.5) * w / n, y0 + h / 2, w / n / 2 - 0.5, h / 2 - 0.5, "stone", 3, i)


@prop("tuolumne/porch_bench")
def bench(cv, x0, y0, w, h, ramp="wood"):
    for lx in (x0 + 4, x0 + w - 9):
        cv.box(lx, y0 + 4, 5, h - 4, ramp, 2)
    cv.plank(x0 + 1, y0, w - 2, 7, ramp, 3)
    cv.plank(x0 + 1, y0 + 8, w - 2, 7, ramp, 3)
    cv.plank(x0, y0 + h - 14, w, 9, ramp, 3)
    cv.hl(x0 + 2, y0 + h - 8, w - 4, rgba(ramp, 2))
