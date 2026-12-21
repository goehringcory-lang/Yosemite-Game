"""Buildings that don't fit the plain front in paint.house(): the verandaed
hotel and cottages, the chapel, the lookout, the stables barn and so on.
Each takes the art-grid size, its spec and a seed, and returns a Canvas."""
from __future__ import annotations

import kit as T


def tall_window(cv: T.Canvas, cx: int, y: int, h: int, lit: bool, trim: str = "cream") -> None:
    """A tall sash between dark-green shutters."""
    for sx in (cx - 6, cx + 4):
        cv.rect(sx, y - 1, 3, h + 2, ("green", 1))
        for j in range(1, h, 2):
            cv.h_(sx, y + j, 3, ("green", 0))
        cv.v_(sx, y - 1, h + 2, ("green", 2))
    cv.rect(cx - 3, y - 1, 7, h + 2, (trim, 1))
    cv.rect(cx - 2, y, 5, h, ("glass", 1))
    for j in range(h):
        for i in range(5):
            if j < h // 2:
                cv.put(cx - 2 + i, y + j, ("glass", 3 if i + j in (2, 3) else 2))
    cv.put(cx - 2, y, ("glass", 4))
    if lit:
        cv.light(cx - 2, y, 5, h, y + h // 2)
    cv.v_(cx, y, h, (trim, 3))
    cv.h_(cx - 2, y + h // 2, 5, (trim, 3))
    cv.h_(cx - 3, y + h, 7, (trim, 4))
    cv.h_(cx - 3, y + h + 1, 7, (trim, 0))


def veranda_house(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """The white Victorian houses at Wawona: one or two verandaed storeys."""
    cv = T.Canvas(w, h)
    floors, bays = s["floors"], s["bays"]
    eave, ground = s["eave"], h - 2
    base = ground - 4
    top = eave + 1
    door_x = w // 2
    T.clapboard(cv, 3, top, w - 6, base - top)
    T.foundation(cv, 2, base, w - 4, 5, seed)
    story = (base - top) // floors
    xs = [round(10 + b * (w - 20) / (bays * 2 - 1)) for b in range(bays * 2)]
    for f in range(floors):
        fy = top + f * story
        cv.shade(3, fy, w - 6, 5, -1)
        for i, cx in enumerate(xs):
            if abs(cx - door_x) < 13 and f == floors - 1:
                continue
            tall_window(cv, cx, fy + 6, story - 13, T.h2(i, f, seed) < 0.55)
    cv.shade(w - 6, top, 3, base - top, -1)
    T.door(cv, door_x, base - 1, min(17, story - 6), "green", "cream", double=True)
    # galleries, rails and posts
    gap = 12
    for f in range(floors):
        fy = top + f * story + (story if f < floors - 1 else base - top - f * story)
        ground_floor = f == floors - 1
        ry = fy - 8
        if ground_floor:
            T.rail(cv, 4, door_x - gap, ry, 7, "cream")
            T.rail(cv, door_x + gap, w - 5, ry, 7, "cream")
            T.deck(cv, 2, fy - 1, w - 4, "cream")
        else:
            T.rail(cv, 4, w - 5, ry, 7, "cream")
            T.deck(cv, 2, fy - 1, w - 4, "cream")
    mids = [(a + b) // 2 for a, b in zip(xs, xs[1:])]
    posts = [3, w - 4, door_x - gap, door_x + gap] + [m for m in mids if abs(m - door_x) > gap + 5]
    for px in posts:
        cv.v_(px - 1, top, base - top - 1, ("cream", 4))
        cv.v_(px, top, base - top - 1, ("cream", 3))
        cv.v_(px + 1, top, base - top - 1, ("cream", 0))
        for f in range(floors):
            fy = top + f * story
            for k in range(3):
                cv.put(px - 4 + k, fy + 1 + k, ("cream", 3))
                cv.put(px + 4 - k, fy + 1 + k, ("cream", 2))
    T.eave_trim(cv, 1, w - 2, eave + 1, "cream", rafters=False)
    for x in range(4, w - 4, 4):
        cv.put(x, eave + 3, ("cream", 3))
    T.roof(cv, 1, w - 2, 5, eave, s["roof"], seed)
    if s.get("gable_h"):
        T.gable(cv, door_x, eave, s["gable_h"], s["roof"], "cream", "cream", seed, lit=True)
    for u in (0.2, 0.8):
        T.chimney(cv, round(w * u), 1, 14, seed=seed + int(u * 10), w=9)
    T.steps(cv, door_x, base, ground, w=19)
    if s.get("sign"):
        sy = eave + 3 if floors == 1 else top + story + 4
        T.sign(cv, door_x, sy, s["sign"], room=w - 6)
    cv.outline()
    return cv


def motor_lodge(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """The two-storey lodge at El Portal: stone below, boards above."""
    cv = T.Canvas(w, h)
    eave, ground = s["eave"], h - 3
    base, top = ground - 4, eave + 1
    mid = (top + base) // 2 + 1
    T.boards(cv, 3, top, w - 6, mid - top, "wood", seed)
    T.stones(cv, 3, mid, w - 6, base - mid, seed)
    T.foundation(cv, 2, base, w - 4, 5, seed)
    cv.shade(3, top, w - 6, 5, -1)
    xs = [11, 28, 45, 62, 80, 97, 114, 131]
    dx = 71
    for i, cx in enumerate(xs):
        T.window(cv, cx, top + 8, 8, "honey", T.h2(i, 1, seed) < 0.6, seed, curtain="crimson")
        if abs(cx - dx) > 10:
            T.window(cv, cx, mid + 7, 8, "honey", T.h2(i, 2, seed) < 0.6, seed, curtain="crimson")
    T.rail(cv, 4, w - 5, mid - 9, 7, "honey")
    T.deck(cv, 2, mid - 2, w - 4, "honey")
    cv.shade(3, mid + 1, w - 6, 3, -1)
    T.door(cv, dx, base - 1, 17, "green", "honey", double=True)
    for a, b in zip([-6] + xs, xs + [w + 5]):
        m = (a + b) // 2
        if m == dx or m < 0 or m > w:
            m = 4 if m < 4 else m
        T.post(cv, min(max(m, 4), w - 5), top, mid - 3 - top, "honey", brace=False)
        if abs(m - dx) > 10:
            T.post(cv, min(max(m, 4), w - 5), mid + 1, base - mid - 1, "honey", brace=False)
    cv.shade(w - 6, top, 3, base - top, -1)
    T.eave_trim(cv, 1, w - 2, eave + 1, "honey", rafters=False)
    T.roof(cv, 1, w - 2, 1, eave, "slate", seed)
    T.steps(cv, dx, base, ground, w=17)
    T.sign(cv, w // 2, eave + 3, s["sign"], room=w - 10)
    cv.outline()
    return cv


def arched(cv: T.Canvas, cx: int, y: int, h: int, lit: bool, trim: str = "cream") -> None:
    """A narrow church window with a pointed head and coloured panes."""
    cols = [("glass", 2), ("gold", 2), ("rose", 1), ("glass", 3), ("lupine", 1), ("leaf", 2)]
    cv.rect(cx - 4, y + 2, 9, h - 1, T.INK)
    cv.rect(cx - 2, y, 5, 2, T.INK)
    cv.rect(cx - 3, y + 1, 7, 2, T.INK)
    cv.rect(cx - 3, y + 3, 7, h - 3, (trim, 3))
    cv.rect(cx - 2, y + 2, 5, 1, (trim, 3))
    cv.h_(cx - 1, y + 1, 3, (trim, 4))
    for j in range(3, h - 1):
        for i in range(5):
            if (j == 3) and i in (0, 4):
                continue
            c = cols[(i // 3 + (j // 3) * 2 + (j // 3) // 2) % len(cols)]
            cv.put(cx - 2 + i, y + j, c)
    if lit:
        cv.light(cx - 2, y + 4, 5, h - 5, y + h // 2)
    cv.v_(cx, y + 3, h - 4, (trim, 1))
    cv.h_(cx - 4, y + h, 9, (trim, 4))
    cv.h_(cx - 4, y + h + 1, 9, T.INK)


def chapel(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    cv = T.Canvas(w, h)
    cx, ground = w // 2, h - 3
    base = ground - 4
    # the nave's front: a steep gable
    apex, half = 36, 28
    for y in range(apex, base):
        r = min(half, y - apex)
        for x in range(cx - r, cx + r + 1):
            k = (x - cx) % 5
            cv.put(x, y, ("wood", 0 if k == 0 else 3 if k == 1 else 2))
    # its roof edges: shingle band and a cream bargeboard, overhanging
    for y in range(apex - 6, apex + half + 3):
        r = y - apex + 3
        for d, c in ((0, ("green", 3)), (1, ("green", 2)), (2, ("green", 2)), (3, ("green", 1)), (4, T.INK),
                     (5, ("cream", 3)), (6, ("cream", 2)), (7, T.INK)):
            q = r - d
            if q < 0:
                continue
            for sx in (-1, 1):
                x = cx + sx * q
                if 1 <= x <= w - 2:
                    cv.put(x, y, c if sx < 0 or c == T.INK else T.step(c, -1))
                    if d < 4:
                        cv.roof[y, x] = True
    T.corner_posts(cv, cx - half, apex + half + 5, half * 2 + 1, base - apex - half - 5, "cream")
    T.foundation(cv, 2, base, w - 4, 5, seed)
    arched(cv, cx - 18, 78, 21, True)
    arched(cv, cx + 18, 78, 21, True)
    # the bell tower
    tx, tw = cx - 10, 21
    cv.rect(tx - 1, 32, tw + 2, base - 32, T.INK)
    T.boards(cv, tx, 32, tw, base - 32, "honey", seed + 1, plank=4)
    T.corner_posts(cv, tx, 32, tw, base - 32, "cream")
    cv.shade(tx + tw - 5, 32, 2, base - 32, -1)
    for lx in (cx - 6, cx + 1):             # louvred belfry openings
        cv.rect(lx, 38, 6, 12, T.INK)
        for j in range(39, 49, 2):
            cv.h_(lx + 1, j, 4, ("bark", 3))
        cv.put(lx, 38, ("honey", 2))
        cv.put(lx + 5, 38, ("honey", 2))
    for y in (34, 53):
        cv.h_(tx - 2, y - 1, tw + 4, T.INK)
        cv.h_(tx - 2, y, tw + 4, ("cream", 4))
        cv.h_(tx - 2, y + 1, tw + 4, ("cream", 1))
        cv.h_(tx - 2, y + 2, tw + 4, T.INK)
    # a round window over the door
    for dy in range(-4, 5):
        for dx in range(-4, 5):
            d = dx * dx + dy * dy
            if d <= 20:
                c = T.INK if d > 13 else ("cream", 3) if d > 8 else [("rose", 1), ("gold", 2), ("glass", 2), ("lupine", 1)][(dx > 0) + 2 * (dy > 0)]
                cv.put(cx + dx, 63 + dy, c)
                if d <= 8:
                    cv.light(cx + dx, 63 + dy, 1, 1, 64)
    T.door(cv, cx, base - 1, 22, "crimson", "cream", double=True)
    # the porch hood over it
    for i in range(6):
        y = base - 32 + i
        cv.rect(cx - 2 - i * 2, y, 5 + i * 4, 1, ("green", 3 if i < 2 else 2))
        cv.put(cx - 2 - i * 2, y, ("green", 4))
        cv.put(cx + 2 + i * 2, y, ("green", 1))
        cv.put(cx - 3 - i * 2, y, T.INK)
        cv.put(cx + 3 + i * 2, y, T.INK)
        cv.roof[y, cx - 2 - i * 2:cx + 3 + i * 2] = True
    cv.h_(cx - 13, base - 26, 27, ("cream", 4))
    cv.h_(cx - 13, base - 25, 27, T.INK)
    T.steps(cv, cx, base, ground, w=19)
    # the spire
    for y in range(5, 32):
        r = 1 + (y - 5) * 11 // 26
        for x in range(cx - r, cx + r + 1):
            cv.put(x, y, T.shingle("green", x, 31 - y, seed, course=4, tile=5))
        cv.put(cx - r, y, ("green", 4))
        cv.put(cx + r, y, ("green", 1))
        cv.put(cx + r - 1, y, ("green", 1))
        cv.roof[y, cx - r:cx + r + 1] = True
    cv.v_(cx, 1, 4, ("gold", 3))
    cv.h_(cx - 1, 2, 3, ("gold", 3))
    cv.outline()
    return cv


def lookout(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """The Crane Flat fire lookout: a glass cab over a boarded base."""
    cv = T.Canvas(w, h)
    ground = h - 3
    base = ground - 5
    T.boards(cv, 8, 56, 42, base - 56, "wood", seed)
    T.corner_posts(cv, 8, 56, 42, base - 56, "honey")
    cv.shade(8, 56, 42, 4, -1)
    T.foundation(cv, 7, base, 44, 6, seed)
    T.window(cv, 18, 66, 10, "honey", False, seed)
    T.door(cv, 36, base - 1, 17, "green", "honey")
    T.steps(cv, 36, base, ground, w=13)
    # the cab
    cv.rect(9, 34, 42, 16, T.INK)
    cv.rect(10, 34, 40, 15, ("honey", 2))
    for i, x in enumerate((12, 21, 30, 39)):
        T.pane(cv, x - 1, 36, 10, 12, "honey", True)
    # its catwalk, on braces
    for k in range(5):
        for x, c in ((8 - k, 3), (51 + k, 2)):
            cv.put(x, 60 - k, ("honey", c))
            cv.put(x, 61 - k, T.INK)
    T.deck(cv, 3, 54, w - 6, "honey")
    T.rail(cv, 3, w - 4, 47, 7, "honey")
    for x in (4, 17, 30, 43, w - 5):
        cv.v_(x, 46, 8, ("honey", 4))
    # a ladder down the near side
    for y in range(57, base + 1):
        cv.put(2, y, ("honey", 3))
        cv.put(6, y, ("honey", 2))
        if y % 4 == 1:
            cv.h_(3, y, 3, ("honey", 3))
    # hipped roof, mast and vent
    T.eave_trim(cv, 4, w - 6, 33, "honey", rafters=False)
    T.roof(cv, 3, w - 5, 22, 32, "cedar", seed, slope=1)
    cv.rect(37, 9, 1, 14, ("iron", 3))
    cv.h_(35, 12, 5, ("iron", 3))
    cv.h_(36, 16, 3, ("iron", 3))
    cv.put(37, 8, ("gold", 3))
    T.stovepipe(cv, 25, 17, 25)
    cv.outline()
    return cv


def barn(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """The stables barn: a tin roof, sliding doors and a hayloft."""
    cv = T.Canvas(w, h)
    eave, ground = 24, h - 2
    T.boards(cv, 5, eave + 1, w - 10, ground - eave, "wood", seed)
    T.corner_posts(cv, 5, eave + 1, w - 10, ground - eave, "honey")
    cv.shade(5, eave + 1, w - 10, 5, -1)
    cx = w // 2
    # the doorway, dark inside, a bale and an aisle light
    cv.rect(cx - 12, eave + 8, 24, ground - eave - 7, T.INK)
    cv.rect(cx - 11, eave + 9, 22, ground - eave - 8, ("bark", 0))
    cv.rect(cx - 11, eave + 9, 22, 2, ("bark", 1))
    hay(cv, cx - 9, ground, 1)
    hay(cv, cx + 1, ground, 1)
    # doors slid back on their rail
    cv.h_(cx - 28, eave + 6, 56, ("iron", 2))
    cv.h_(cx - 28, eave + 7, 56, T.INK)
    for x0 in (cx - 26, cx + 12):
        cv.rect(x0, eave + 8, 14, ground - eave - 7, T.INK)
        T.boards(cv, x0 + 1, eave + 9, 12, ground - eave - 8, "crimson", seed + 2, plank=4)
        for a, b in ((eave + 9, 2), (ground - 1, 2), (eave + 9 + (ground - eave - 9) // 2, 1)):
            cv.rect(x0 + 1, a, 12, b, ("cream", 3))
        cv.v_(x0 + 1, eave + 9, ground - eave - 8, ("cream", 3))
        cv.v_(x0 + 12, eave + 9, ground - eave - 8, ("cream", 2))
    # a tack-room door, a window, and saddles on a rail
    T.door(cv, 18, ground, 15, "bark", "honey", glass=False)
    T.window(cv, 95, eave + 9, 8, "honey", False, seed)
    hay(cv, w - 24, ground, 2)
    hay(cv, 26, ground, 1)
    T.eave_trim(cv, 1, w - 2, eave + 1, "honey", rafters=False)
    T.roof(cv, 1, w - 2, 1, eave, "tin", seed, slope=3, plain=True)
    # the loft door
    T.gable(cv, cx, eave, 15, "tin", "wood", "honey", seed, window=False)
    cv.rect(cx - 4, eave - 5, 9, 6, T.INK)
    cv.rect(cx - 3, eave - 4, 7, 5, ("gold", 1))
    cv.h_(cx - 3, eave - 4, 7, ("gold", 2))
    cv.outline()
    return cv


def hay(cv: T.Canvas, x: int, bottom: int, rows: int) -> None:
    for r in range(rows):
        y = bottom - 6 - r * 6
        cv.rect(x - 1, y - 1, 12, 8, T.INK)
        cv.rect(x, y, 10, 6, ("gold", 2))
        cv.h_(x, y, 10, ("gold", 3))
        cv.h_(x, y + 5, 10, ("gold", 1))
        for k in (2, 7):
            cv.v_(x + k, y, 6, ("gold", 0))


def pavilion(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """Camp Curry's open dining hall: tables and lamps behind the posts."""
    cv = T.Canvas(w, h)
    eave, ground = 30, h - 2
    base = ground - 6
    cv.rect(3, eave + 1, w - 6, base - eave, ("bark", 0))
    T.boards(cv, 4, eave + 3, w - 8, 13, "bark", seed)
    cv.shade(4, eave + 3, w - 8, 13, -1)
    n = 5
    step = (w - 10) / n
    for i in range(n):
        cx = round(5 + step * (i + 0.5))
        cv.v_(cx, eave + 3, 3, ("iron", 2))         # a hanging lamp
        cv.rect(cx - 2, eave + 6, 5, 3, ("gold", 3))
        cv.h_(cx - 1, eave + 5, 3, ("gold", 1))
        cv.h_(cx - 2, eave + 8, 5, ("gold", 2))
        cv.rect(cx - 7, base - 10, 14, 3, ("honey", 3))     # table, cloth, bench
        cv.h_(cx - 7, base - 10, 14, ("cream", 4))
        cv.h_(cx - 7, base - 8, 14, ("crimson", 3))
        cv.put(cx - 4, base - 11, ("cream", 3))
        cv.put(cx + 3, base - 11, ("glass", 3))
        cv.v_(cx - 5, base - 7, 5, ("honey", 1))
        cv.v_(cx + 4, base - 7, 5, ("honey", 1))
        cv.h_(cx - 7, base - 4, 14, ("honey", 2))
    T.foundation(cv, 2, base, w - 4, 7, seed)
    for i in range(n + 1):
        T.post(cv, round(5 + step * i) if i else 5, eave + 1, base - eave - 1, "honey")
    T.eave_trim(cv, 1, w - 2, eave + 1, "honey", rafters=False)
    T.roof(cv, 1, w - 2, 5, eave, "cedar", seed)
    T.chimney(cv, 93, 1, 15, seed=seed)
    T.sign(cv, w // 2, eave + 3, "PAVILION")
    cv.outline()
    return cv


def pizza(w: int, h: int, s: dict, seed: int) -> T.Canvas:
    """The pizza deck: a hatch under a striped awning, tables on the deck."""
    cv = T.Canvas(w, h)
    eave, ground = 17, h - 2
    T.boards(cv, 4, eave + 1, w - 8, 18, "honey", seed)
    T.corner_posts(cv, 4, eave + 1, w - 8, 18, "cream")
    cv.rect(12, eave + 8, w - 24, 11, T.INK)            # the hatch
    cv.rect(13, eave + 9, w - 26, 9, ("bark", 1))
    for i in range(3):                                   # pizzas on the pass
        x = 17 + i * 11
        cv.rect(x, eave + 14, 7, 2, ("gold", 2))
        cv.h_(x + 1, eave + 14, 5, ("crimson", 3))
    cv.h_(11, eave + 17, w - 22, ("honey", 4))
    cv.h_(11, eave + 18, w - 22, ("honey", 1))
    cv.rect(2, eave + 19, w - 4, ground - eave - 18, ("wood", 2))   # the deck
    for y in range(eave + 19, ground + 1):
        if (y - eave) % 3 == 1:
            cv.h_(2, y, w - 4, ("wood", 3))
        if (y - eave) % 3 == 0:
            cv.h_(2, y, w - 4, ("wood", 1))
    T.rail(cv, 3, w // 2 - 7, ground - 7, 7, "cream")
    T.rail(cv, w // 2 + 7, w - 4, ground - 7, 7, "cream")
    for px in (3, w // 2 - 7, w // 2 + 7, w - 4):
        cv.rect(px - 1, ground - 9, 3, 10, ("cream", 3))
        cv.v_(px + 1, ground - 9, 10, ("cream", 1))
    T.eave_trim(cv, 1, w - 2, eave + 1, "honey", rafters=False)
    T.roof(cv, 1, w - 2, 1, eave, "red", seed)
    T.awning(cv, 10, eave + 5, w - 20, 6, "crimson")
    T.sign(cv, w // 2, eave + 1, "PIZZA")
    cv.outline()
    return cv


def shop_window(cv: T.Canvas, m: dict) -> None:
    """The Mountain Shop's big window: ropes, a pack and skis inside."""
    x, y, w, h = 8, m["top"] + 5, 24, m["base"] - m["top"] - 9
    cv.rect(x - 1, y - 1, w + 2, h + 2, T.INK)
    cv.rect(x, y, w, h, ("honey", 3))
    cv.rect(x + 1, y + 1, w - 2, h - 2, ("glass", 3))
    cv.rect(x + 1, y + h // 2, w - 2, h - h // 2 - 1, ("glass", 2))
    for i in range(5):
        cv.put(x + 3 + i, y + 6 - i, ("glass", 4))
        cv.put(x + 4 + i, y + 6 - i, ("glass", 4))
    cv.light(x + 1, y + 1, w - 2, h - 2, y + h // 2)
    cv.v_(x + w // 2 - 1, y, h, ("honey", 2))
    cv.h_(x, y + 7, w, ("honey", 2))
    b = y + h - 2
    for cx, r in ((x + 5, "crimson"), (x + 18, "gold")):    # coiled ropes
        cv.rect(cx - 2, b - 5, 5, 6, (r, 2))
        cv.rect(cx - 1, b - 4, 3, 4, (r, 1))
        cv.h_(cx - 2, b - 5, 5, (r, 3))
    cv.rect(x + 12, b - 8, 4, 9, ("green", 2))               # a pack
    cv.h_(x + 12, b - 8, 4, ("green", 3))
    cv.rect(x + 13, b - 4, 2, 3, ("green", 1))
    cv.h_(x - 1, y + h, w + 2, ("honey", 4))
    cv.h_(x - 1, y + h + 1, w + 2, T.INK)


def number(text: str):
    """The cabin's number on a plate over its door."""
    def draw(cv: T.Canvas, m: dict) -> None:
        w = T.text_width(text)
        x, y = m["dx"] - w // 2, m["top"] - 5
        cv.rect(x - 3, y - 2, w + 6, 9, T.INK)
        cv.rect(x - 2, y - 1, w + 4, 7, ("cream", 3))
        T.letters(cv, x, y, text, ("bark", 1))
    return draw


def gear_bay(cv: T.Canvas, m: dict) -> None:
    """The search and rescue cache's open front: helmets, ropes and packs."""
    x, y, w = 13, m["top"] + 12, 25
    b = m["base"] - 1
    cv.rect(x - 2, y - 1, w + 4, b - y + 2, T.INK)
    cv.rect(x - 1, y, w + 2, b - y + 1, ("bark", 1))
    cv.h_(x - 1, y + 5, w + 2, ("honey", 3))
    for i, r in enumerate(("crimson", "gold", "cream", "crimson", "gold")):
        cv.rect(x + i * 5, y + 2, 4, 3, (r, 3))
        cv.h_(x + i * 5 + 1, y + 1, 2, (r, 3))
        cv.h_(x + i * 5, y + 4, 4, (r, 1))
    for i, r in enumerate(("glass", "crimson", "leaf")):
        cx = x + 3 + i * 9
        cv.rect(cx - 2, y + 8, 6, 9, (r, 2))
        cv.rect(cx, y + 10, 2, 5, ("bark", 0))
        cv.v_(cx - 2, y + 9, 7, (r, 3))
    T.lantern(cv, 43, 19)
