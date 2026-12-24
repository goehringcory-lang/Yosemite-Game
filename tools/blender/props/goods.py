"""Tables, benches, bear boxes, crates, barrels and other everyday things."""
from __future__ import annotations

import math

from kit import prop
from studio import *  # noqa: F403
from camp import coil, lamp_head


# ---------------------------------------------------------------- tables
def picnic(w, h, ramp):
    """A plank picnic table: three broad boards, a bench each side, A legs."""
    top = h * .52
    for x in (w * .13, w * .87):
        for a, b in ((4, 13), (26, 17)):
            with at(x - 1.6, 0, 0):
                side([(a, 0), (a + 4, 0), (b + 3, top - 1), (b - 1, top - 1)], 0, 3.2, ramp + ":z")
        box(x - 1.4, 0, h * .24, 2.8, 32, 2.6, ramp + ":y")
    box(3, 8, top - .4, w - 6, 18, .6, Mat("darkwood", gain=.3), 0)
    for y in (0, 27):
        plank(0 if y == 0 else 2, y, h * .29, w - (0 if y == 0 else 4), 6, 2.6, ramp)
    for k in range(4):
        plank(1.4, 7 + k * 5.4, top, w - 2.8, 4.0, 2.6, ramp)
    for x in (w * .13, w * .87):
        for k in range(4):
            lathe(x, 9 + k * 5.4, [(.7, top + 2.4), (.5, top + 2.9)], "iron", 6)
    return top + 2.6


@prop("buildings/camp4_table", ramp="wood")
@prop("clutter/picnic_table", ramp="oldwood")
@prop("crane_flat/picnic_table", ramp="darkwood")
def table(w, h, ramp):
    picnic(w, h, ramp)


@prop("buildings/camp4_table_cook")
def table_cook(w, h):
    z = picnic(w, h - 3, "wood")
    box(9, 11, z, 21, 9, 4, "green", .5)
    box(10, 11.6, z + 3.8, 19, 8, .7, "iron", 0)
    lathe(24, 15, [(4.8, z + 4.5), (5, z + 9.5), (4.3, z + 9.6), (4.2, z + 9)], "steel", 20)
    rod((28.5, 14, z + 8.4), (34, 13, z + 9), .8, "iron")
    lathe(w - 20, 12, [(2.8, z), (3, z + 6), (2.4, z + 6), (2.3, z + 4)], "red", 16)
    with at(w - 11, 15, z):
        lamp_head(4.2, 11)


@prop("buildings/camp4_table_rack")
def table_rack(w, h):
    z = picnic(w, h - 1, "wood")
    coil(17, 17, z, 9.6, Mat("blue", "cloth", gain=1.15), 3, 1.2, .9)
    for i in range(6):
        x = 33 + i * 4.2
        c = ("red", "gold", "blue", "green", "purple", "orange")[i]
        rod((x, 21, z + 1.6), (x, 14, z + 1.6), .6, Mat("steel", thin=1.4), sides=6)
        ball((x, 21, z + 1.8), (1.5, 1.8, 1.3), "steel", 8)
        ball((x, 11.6, z + 1.8), (1.5, 2.6, 1.2), Mat(c, "matte"), 8)
    lathe(w - 11, 14, [(3.6, z), (4.4, z + 5.5), (4.4, z + 7)], Mat("orange", "cloth"), 18)
    lathe(w - 11, 14, [(4.5, z + 6.2), (4.5, z + 7.6), (2.8, z + 7.8)], "white", 18)


@prop("curry/patio_table")
def patio(w, h):
    """A round table under a striped umbrella, two log stools."""
    cx = w / 2
    for x in (6, w - 6):
        log((x, 6, 0), (x, 6, 12), 5.6, sides=18)
    lathe(cx, 11, [(7, 0), (7, 2), (1.8, 3), (1.6, 13)], "darkwood:z")
    lathe(cx, 11, [(w * .31, 13), (w * .33, 14), (w * .33, 15.4), (w * .31, 16)], "wood")
    rod((cx, 11, 15), (cx, 11, h - 4), 1.4, "wood:z")
    umbrella(cx, 11, h * .62, h - 7, w / 2, "red", 12)


def umbrella(cx, cy, z0, z1, r, ramp, n):
    """Striped canvas on ribs, a scalloped valance hanging from its rim."""
    for k in range(n):
        m = ramp if k % 2 and not isinstance(ramp, str) else Mat(ramp if k % 2 else "white", "cloth", gain=1.1)
        a0, a1 = k / n * math.tau, (k + 1) / n * math.tau

        def panel(u, v):
            a = a0 + (a1 - a0) * u
            sag = .06 * math.sin(u * math.pi) * v
            rr = r * (v - sag * .5) * math.cos((a1 - a0) / 2) / math.cos(a - (a0 + a1) / 2) * 1.02
            return (cx + rr * math.cos(a), cy + rr * math.sin(a) * .9, z1 - (z1 - z0) * v ** 1.5 - sag * r * .4)

        def lace(u, v):
            p = Vector(panel(u, 1))
            return p - Vector((0, 0, v * (3.0 + 1.4 * math.sin(u * math.pi))))
        sheet(panel, 6, 10, m, .4)
        sheet(lace, 6, 2, m, .4)
    lathe(cx, cy, [(1.2, z1 - .5), (1.4, z1 + 1), (.4, z1 + 2.6)], "brass", 10)


@prop("tuolumne/glen_aulin_log_bench")
def log_bench(w, h):
    """A split log on two rounds."""
    for x in (w * .14, w * .82):
        log((x, 4, 0), (x + 1.5, 4, h * .5), 4, sides=14)
    tube([(0, 5, h * .5 + 2), (w, 5, h * .5 + 2)], 4.6, "bark:x", 16)
    plank(.2, .2, h * .5 + 1.6, w - .4, 9.6, 3.6, "wood", 1.4)


@prop("tuolumne/porch_bench")
def porch_bench(w, h):
    s = h * .44
    for x in (5, w - 8):
        box(x, 0, 0, 3.4, 3, s, "wood:z")
        box(x, 14, 0, 3.4, 3, h - 7.6, "wood:z")
        box(x, 0, s - 3, 3.4, 15, 2.4, "wood:y")
    for k in range(3):
        plank(0, k * 4.6, s, w, 3.2, 2.2, "wood")
    for k in range(2):
        plank(1, 13, s + 3.4 + k * 5.6, w - 2, 1.8, 4.2, "wood")


# ---------------------------------------------------------------- bear boxes
def locker(x0, w, h):
    """The park's food locker: brown plate steel, two doors, a latch guard."""
    m, lit = Mat("darkwood", "paint"), Mat("darkwood", "paint", gain=1.3)
    d = 10
    b = h - d / 2 - .8
    box(x0 - .4, -1, 0, w + .8, d + 1, 2.6, "stone", .5)
    box(x0 + 1, .8, 2.6, w - 2, d - 1, b - 4.4, Mat("darkwood", "paint", gain=.7), .4)
    box(x0, -.6, b - 2, w, d + .4, 2.6, lit, .6)
    q = w / 2
    for s in (0, 1):
        box(x0 + 1.6 + s * (q - .7), 0, 3.6, q - 2.4, 1, b - 6.2, m, .5)
        for z in (6, b - 6):
            rod((x0 + (2 if s == 0 else w - 2), -.3, z), (x0 + (2 if s == 0 else w - 2), -.3, z + 2.4), .7, "iron", sides=8)
    box(x0 + q - 4.6, -1, b - 9.5, 9.2, 1.6, 4.4, "steel", .7)
    box(x0 + q - 2.6, -1.4, b - 8.6, 5.2, .6, 1.4, "iron", 0)
    box(x0 + q + 3, -.5, 5.5, 6, .6, 5, "white", 0)
    after(lambda cv: (cv.rect(int(x0 + q + 5), int(h - 9), 2, 2, "darkwood1"),))


@prop("buildings/bear_box", fit=False)
@prop("tuolumne/glen_aulin_bear_box", fit=False)
def bear_one(w, h):
    locker(0, w, h)


@prop("vogelsang/bear_box", fit=False)
def bear_two(w, h):
    locker(0, w / 2 - .3, h)
    locker(w / 2 + .3, w / 2 - .3, h)


# ---------------------------------------------------------------- crates, barrels, cans
def crate_at(x, y, z, w, d, h, ramp="wood"):
    """Slatted sides, corner posts, a brace, a boarded lid."""
    box(x + .8, y + .8, z, w - 1.6, d - 1.6, h - 1, Mat(ramp, gain=.45), 0)
    n = max(3, round(h / 5))
    for k in range(n):
        plank(x + .5, y + .4, z + k * h / n + .1, w - 1, 1, h / n - 1, ramp, .3)
    for q in (x, x + w - 3):
        box(q, y - .5, z, 3, 1.4, h, ramp + ":z", .4)
    with at(x + w / 2, y - .6, z + h / 2, (0, -math.degrees(math.atan2(h - 5, w - 6)), 0)):
        L = math.hypot(w - 6, h - 5)
        plank(-L / 2, 0, -1.4, L, 1.2, 2.8, ramp, .4)
    m = max(2, round(d / 4))
    for k in range(m):
        plank(x - .3, y - .4 + k * (d + .6) / m, z + h, w + .6, (d + .6) / m - .3, 1.4, ramp, .3)


@prop("clutter/crate")
def crate(w, h):
    crate_at(0, 0, 0, w, 12, h - 7.6)


@prop("clutter/crate_stack")
def crate_stack(w, h):
    crate_at(3, 10, 0, w * .42, 11, h * .62, "darkwood")
    crate_at(0, 2, 0, w * .4, 10, h * .42)
    crate_at(w * .46, 0, 0, w * .53, 12, h * .53)


def cask(x, y, r, h, mat="wood:z", hoops=(.16, .78)):
    prof = [(r * (.84 + .16 * math.sin(math.pi * (k / 10 * .86 + .07))), h * k / 10) for k in range(11)]
    lathe(x, y, prof, Mat("wood", axis="z", gain=.4), 24)
    n = 13
    for k in range(n):                  # staves
        a0, a1 = 360 / n * k + 1.6, 360 / n * (k + 1) - 1.6
        lathe(x, y, [(q + .5, z) for q, z in prof], mat, 3, a0=a0, a1=a1)
    lathe(x, y, [(r * .84, h - 1), (r * .84, h + .3), (.1, h + .3)], Mat("wood", gain=1.35), 24)
    for f in hoops:
        k = r * (.84 + .16 * math.sin(math.pi * (f * .86 + .07))) + 1
        lathe(x, y, [(k, h * f - 1.2), (k + .1, h * f + 1.2)], "steel", 28)


@prop("clutter/barrel")
def barrel(w, h):
    cask(w / 2, w * .4, w / 2 - 1.2, h * .8)


@prop("clutter/milk_cans")
def milk_cans(w, h):
    r = w * .25
    for x, y, k in ((r * .98, 5, .96), (w - r, 3, .88)):
        z = (h - 3) * k
        lathe(x, y, [(r * .94, 0), (r, 1), (r, z * .5), (r * .92, z * .6), (r * .5, z * .76), (r * .48, z * .86)], "steel")
        lathe(x, y, [(r * .66, z * .84), (r * .7, z * .9), (r * .6, z * .97), (r * .2, z)], Mat("steel", gain=1.2))
        lathe(x, y, [(r * 1.04, z * .12), (r * 1.04, z * .17)], "steel")
        for s in (-1, 1):
            tube([(x + s * r * .6, y - 1, z * .72), (x + s * r * 1.02, y - 1.4, z * .7), (x + s * r * 1.0, y - 1.4, z * .56)], .6, "iron", 6)


@prop("clutter/trash_can")
def trash_can(w, h):
    """A bear-proof park can: a hooded lid with a chute."""
    d = 10
    b = h - d / 2
    box(1, .6, 0, w - 2, d - 1, b * .66, Mat("green", gain=.85), .8)
    for x in range(3, int(w) - 2, 4):
        box(x, 0, 1.4, 1.6, 1, b * .6, Mat("green", gain=1.0), .3)
    side([(0, b * .66), (d, b * .66), (d, b), (3.4, b), (-.6, b * .86)], 0, w, Mat("green", gain=1.15), .7)
    box(w * .2, -1, b * .7, w * .6, 1.4, b * .14, "iron", .3)
    rod((w * .28, -1.4, b * .74), (w * .72, -1.4, b * .74), .6, "steel")


@prop("clutter/mailbox")
def mailbox(w, h):
    d = 9
    b = h - 5
    for x in (2, w - 5):
        for y in (0, d - 3):
            box(x, y, 0, 3, 3, 6, "iron", .3)
    arch = [(0, 5), (w, 5), (w, b * .62)] + [(w / 2 + w / 2 * math.cos(a / 12 * math.pi), b * .62 + b * .38 * math.sin(a / 12 * math.pi)) for a in range(1, 12)] + [(0, b * .62)]
    plate(arch, 0, d, "blue", .8)
    box(w * .16, -.9, b * .58, w * .68, 1.4, 1.4, "iron", 0)
    box(w * .12, -1.4, b * .64, w * .76, 1.8, 1.2, Mat("blue", gain=1.3), .3)
    box(w * .18, -.5, b * .28, w * .64, .8, b * .22, "white", .1)
    after(lambda cv: (cv.hl(int(w * .28), int(h * .67), int(w * .46), "red3"),))


@prop("clutter/newspaper_rack")
def newspaper(w, h):
    d = 7
    b = h - d / 2
    for x in (1.4, w - 3.6):
        box(x, 1, 0, 2.2, 4, 6, "iron", .2)
    box(0, 0, 5, w, d, b - 5, "red", 1)
    box(1.8, -.7, b * .42, w - 3.6, 1.2, b * .5, "steel", .4)
    box(3, -1, b * .47, w - 6, .8, b * .4, "white", 0)
    box(w * .36, -.8, b * .28, w * .28, 1, 2.6, "steel", .3)
    def print_(cv):
        y = int(h - b * .85)
        cv.hl(4, y, w - 8, "iron1")
        for k in (3, 5):
            cv.hl(4, y + k, w - 8 - k % 3, "iron3")
    after(print_)


@prop("clutter/sandwich_board")
def sandwich(w, h):
    with at(0, 0, 0, (-8, 0, 0)):
        for x in (0, w - 2.6):
            box(x, 0, 0, 2.6, 2, h - 2, "wood:z", .4)
        plank(0, 0, h - 5, w, 2, 3, "wood")
        plank(0, 0, 5, w, 2, 2.6, "wood")
        box(2, .8, 7, w - 4, 1, h - 12, Mat("green", "matte", gain=.42), 0)
    def chalk(cv):
        for i, c in enumerate(("white4", "gold4", "white3", "white3")):
            cv.hl(4 + i % 2, 5 + i * 4, w - 8 - (i * 3) % 5, c)
    after(chalk)


@prop("clutter/wheelbarrow")
def wheelbarrow(w, h):
    r = h * .3
    wheel(r + .5, 0, r, r, "steel", 6, 1.7)
    for y in (0, 9):
        rod((r, y, r), (w, y - 1, h * .56), 1.2, "wood:x")
        rod((w * .66, y, 0), (w * .6, y, h * .44), 1.2, "wood:z")
    v = [(w * .28, .5, h * .4), (w * .62, .5, h * .4), (w * .62, 9, h * .4), (w * .28, 9, h * .4),
         (w * .1, .5, h * .8), (w * .82, .5, h * .76), (w * .82, 9, h * .76), (w * .1, 9, h * .8)]
    f = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (3, 2, 1, 0)]
    import studio  # noqa: PLC0415
    ob = studio._object(v, f, "green")
    t = ob.modifiers.new("t", "SOLIDIFY")
    t.thickness = .9
    ball((w * .44, 4.6, h * .72), (w * .32, 4.4, h * .2), "soil")


def wheel(x, y, z, r, rim="steel", spokes=10, tyre=1.5, wood=None):
    """A wheel standing in the picture plane."""
    pts = [(x + (r - tyre) * math.cos(a / 26 * math.tau), y, z + (r - tyre) * math.sin(a / 26 * math.tau)) for a in range(26)]
    tube(pts, tyre, "rubber" if wood is None else wood, 8, close=True)
    if wood is None:
        k = r - tyre * 2.1
        tube([(x + k * math.cos(a / 22 * math.tau), y, z + k * math.sin(a / 22 * math.tau)) for a in range(22)], .5, rim, 6, close=True)
    for i in range(spokes):
        a = i / spokes * math.tau + .2
        rod((x, y, z), (x + (r - tyre) * math.cos(a), y, z + (r - tyre) * math.sin(a)), .34 if wood is None else .7, wood or Mat(rim, thin=1.2), sides=6)
    rod((x, y - 1.8, z), (x, y + 1.8, z), max(1.2, r * .14), rim, sides=12)


# ---------------------------------------------------------------- firewood
def stack(x, z, w, h, r, d=12, y=0, pyramid=False):
    """Rounds of wood laid end-on in offset rows."""
    n = max(1, int(w // (2 * r)))
    row, zc = 0, z + r
    while zc + r <= z + h + r * .8 and n - (row if pyramid else row % 2) > 0:
        m = n - (row if pyramid else row % 2)
        x0 = x + (w - m * 2 * r) / 2 + r
        for i in range(m):
            k = r * (.86 + .14 * rnd(row, i, 2))
            log((x0 + i * 2 * r + rnd(i, row) - .5, y + rnd(i, row, 5) * 1.6, zc), (x0 + i * 2 * r, y + d, zc), k)
        zc += r * 1.76
        row += 1


@prop("tuolumne/firewood_rack")
def firewood_rack(w, h):
    """The store's firewood: split rounds stacked under a lettered board."""
    from signs import text  # noqa: PLC0415
    box(3, 13, 0, w - 6, 1, h - 16, Mat("darkwood", axis="z", gain=.4), 0)
    for x in (0, w - 5):
        box(x, 0, 0, 5, 13, h - 14, "darkwood:z")
    plank(0, 0, 0, w, 13, 3, "darkwood")
    stack(5, 3, w - 10, h * .44, 5.6, 9, 2)
    plank(-.4, -1, h - 14.5, w + .8, 3, 13, Mat("darkwood").ramp)
    plank(-1, -1.4, h - 7.4, w + 2, 15, 1.6, "oldwood")
    after(lambda cv: text(cv, "FIREWOOD", w // 2, 4, "white4", bold=True))


@prop("curry/woodpile")
def woodpile(w, h):
    stack(0, 0, w, h, w / 8.2, 12, pyramid=True)


@prop("tuolumne/woodpile")
def woodpile_long(w, h):
    """A long pile between two stakes, a chopping block and axe at its end."""
    stack(5, 0, w - 29, h * .8, 5.4)
    for x in (2.6, w - 21):
        post(x, 1, 0, 2.4, h - 4)
    axe(w - 8, 8, 13)


def axe(x, y, tall, r=7.6):
    log((x, y, 0), (x, y, tall), r, sides=20)
    with at(x + 1, y - 1, tall, (0, 14, 0)):
        rod((0, 0, 4), (0, 0, 19), .95, "cut:z", sides=8)
        plate([(-6.4, .2), (1.6, 2.6), (1.6, 6.4), (-6.4, 7.4)], -1, 2, "steel", .5)


@prop("clutter/firewood")
def firewood(w, h):
    stack(0, 0, w - 7, h * .5, 4.4, 9)
    axe(w - 6, 4, h * .32, 5.4)


# ---------------------------------------------------------------- bales and fuel
def bale(x, y, z, w, d, h):
    box(x, y, z, w, d, h, "hay:x", 1.2)
    for k in range(int(w * 1.6)):
        a = x + rnd(k, x, 1) * w
        q = z + rnd(k, x, 2) * h
        rod((a, y - .3, q), (a + 3 * rnd(k, 4) + 1, y - .9, q + rnd(k, 5) * 2 - 1), .32, Mat("hay", gain=1.25), sides=4)
        b = y + rnd(k, 6) * d
        rod((a, b, z + h + .2), (a + 2.4, b + 2 * rnd(k, 7) - 1, z + h + .9), .32, Mat("hay", gain=1.25), sides=4)
    for f in (.27, .73):
        box(x + w * f, y - .8, z, .9, d + 1, h + .7, "darkwood:z", 0)


@prop("may_lake/hay_bales")
def hay_bales(w, h):
    b = h * .42
    bale(0, 0, 0, w * .49, 11, b)
    bale(w * .5, 1, 0, w * .49, 11, b)
    bale(w * .25, 1.6, b, w * .52, 10, b)


@prop("el_portal/gas_pump", ramp="white", trim="red")
@prop("tuolumne/gas_pump", ramp="red", trim="white")
def gas_pump(w, h, ramp, trim):
    cx, b = w / 2 - 2, w - 9
    d = 9
    box(cx - b / 2 - 2, -1, 0, b + 4, d + 2, h * .1, "iron", .6)
    box(cx - b / 2, 0, h * .1, b, d, h * .58, ramp, 1.6)
    box(cx - b / 2 + 1.6, -.8, h * .46, b - 3.2, 1.2, h * .18, "steel", .5)
    box(cx - b / 2 + 2.8, -1.1, h * .48, b - 5.6, .8, h * .14, "white", 0)
    box(cx - b / 2 - .2, -.5, h * .3, b + .4, d + .6, h * .08, trim, .2)
    lathe(cx, d / 2, [(3.6, h * .66), (2.6, h * .7), (2.6, h * .74), (4, h * .75)], "steel", 16)
    ball((cx, d / 2, h * .85), 6.4, Mat("white", "light", light=.6) if False else Mat("white", gain=1.2))
    x = w - 1.2
    tube([(cx + b / 2, 3, h * .26), (x - .4, 2, h * .16), (x, 1.4, h * .3), (x, 1.4, h * .5), (cx + b / 2, 2, h * .56)], .8, Mat("rubber", thin=1.4), 8)
    box(x - 2.4, .4, h * .42, 3, 2, h * .13, "iron", .5)
    def dial(cv):
        y = int(h * .38)
        for k in (0, 2):
            cv.hl(int(cx - b / 2 + 4), y + k + 3, int(b - 8), "iron1" if k == 0 else "iron3")
        cv.hl(int(cx - 3), int(h * .13), 7, "red3")
    after(dial)


@prop("el_portal/mailboxes")
def mailboxes(w, h):
    for x in (7, w - 10):
        box(x, 2, 0, 3.6, 3.6, h * .42, "darkwood:z")
    plank(0, 0, h * .4, w, 9, 2.6, "darkwood")
    q = (w - 3) / 4
    for i, (ramp, g) in enumerate((("steel", 1), ("iron", 1), ("steel", .72), ("green", 1))):
        x, r = 1.5 + i * q, q / 2 - .8
        z, t = h * .4 + 2.6, h * .5 - 7 - (i % 3)
        arch = [(x, z), (x + 2 * r, z), (x + 2 * r, z + t)] + [(x + r + r * math.cos(a / 10 * math.pi), z + t + r * .9 * math.sin(a / 10 * math.pi)) for a in range(1, 10)] + [(x, z + t)]
        plate(arch, 0, 9, Mat(ramp, "metal", gain=g, spots=("rust", .08, 3)), .5)
        lathe(x + r, -.6, [(.9, z + t * .8), (.9, z + t * .8 + 1.4)], "brass", 8)
        if i % 2 == 0:
            box(x + 2 * r, 2, z + t * .6, .9, 1, r + 2, "iron", 0)
            box(x + 2 * r, 2, z + t * .6 + r + .6, 3.2, 1, 2.6, "red", .1)


@prop("el_portal/freight_platform")
def freight(w, h):
    """The depot's loading platform with its waiting freight."""
    deck = h * .38
    for i in range(7):
        post(4 + i * (w - 8) / 6, 2, 0, 2.6, deck, "darkwood:z", False)
        post(4 + i * (w - 8) / 6, 18, 0, 2.6, deck, "darkwood:z", False)
    plank(0, 0, deck - 4, w, 2, 4, "darkwood")
    n = int(w / 6)
    for k in range(n):
        box(k * w / n + .15, -.8, deck, w / n - .3, 22, 2, "wood:y", .4)
    z = deck + 2
    crate_at(9, 7, z, 24, 10, h * .3)
    crate_at(35, 6, z, 16, 9, h * .19, "darkwood")
    for i, (x, y, q) in enumerate(((60, 8, 0), (72, 8, 0), (82, 9, 0), (66, 9, 6), (77, 9, 6))):
        ball((x, y, z + 3.6 + q), (6.8, 5, 3.9), Mat("canvas", "cloth", gain=1 + .12 * (i % 2)))
    with at(w - 24, 10, z):
        cask(0, 0, 8, h * .34)


@prop("high_sierra/festival/recycling_cage")
def recycling(w, h):
    """The can cage: wire doors, a season of cans behind them."""
    from signs import text  # noqa: PLC0415
    d, b = 12, h - 17
    box(0, d - 1, 0, w, 1, b, "char", 0)
    box(0, 0, 0, w, d, 2, "iron", .3)
    for i in range(110):
        x, z = 4 + rnd(i, 1) * (w - 8), 2.5 + rnd(i, 2) ** 1.7 * b * .6
        a = rnd(i, 3) * 3
        c = ("steel", "gold", "blue", "red", "steel", "white")[i % 6]
        y = 3 + rnd(i, 4) * 5
        rod((x - 1.4 * math.cos(a), y, z - 1.4 * math.sin(a)), (x + 1.4 * math.cos(a), y, z + 1.4 * math.sin(a)), 1.2, Mat(c, "metal"), sides=8)
    for x in (0, w / 2 - 1.4, w - 2.6):
        box(x, -.6, 0, 2.6, 2, b, "steel", .3)
    for z in (0, b - 2.4):
        box(0, -.7, z, w, 2, 2.4, "steel", .3)
    for k in range(1, int(w / 5)):
        rod((k * 5, 0, 1), (k * 5, 0, b), .34, Mat("steel", thin=1.2), sides=5)
    for k in range(1, int(b / 5)):
        rod((1, 0, k * 5), (w - 1, 0, k * 5), .34, Mat("steel", thin=1.2), sides=5)
    box(-.4, -.8, b, w + .8, d + 1, 1.6, "iron", .3)
    box(w * .12, 1, b + 1.2, w * .76, 1.6, 10, "white", .4)
    after(lambda cv: text(cv, "CANS", w // 2, 2, "green1", bold=True, shadow=None))
