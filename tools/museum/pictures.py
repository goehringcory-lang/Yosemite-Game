#!/usr/bin/env python3
"""The Museum's other close-up pictures (assets/sprites/museum/, MuseumView):
polished samples of four rocks, a sequoia round, a cavalry campaign hat and
the old bear show.

    python3 tools/museum/pictures.py     # numpy, scipy, pillow
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "sprites", "museum")
W, H = 416, 312


def hexa(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float64)


def noise(h, w, scale, seed):
    rng = np.random.default_rng(seed)
    g = rng.random((int(h / scale) + 4, int(w / scale) + 4))
    z = ndimage.zoom(g, scale, order=3)[:h, :w]
    return (z - z.min()) / (z.max() - z.min())


def save(name, rgb, alpha=None, colors=40):
    q = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)).quantize(colors, dither=Image.Dither.NONE).convert("RGB")
    im = np.asarray(q)
    if alpha is not None:
        im = np.dstack([im, np.where(alpha, 255, 0).astype(np.uint8)])
    Image.fromarray(im).save(os.path.join(OUT, name + ".png"), optimize=True)


# feldspar, pink feldspar, quartz, dark (biotite), dark (hornblende): shares, and the size of a grain
ROCKS = {
    "el_capitan": ([.50, .12, .30, .07, .01], 7.0, 0),
    "half_dome": ([.50, .06, .24, .12, .08], 6.0, 0),
    "cathedral_peak": ([.46, .10, .28, .11, .05], 5.0, 13),
    "diorite": ([.36, .00, .08, .28, .28], 4.6, 0),
}
STUFF = [("e6e0d4", "fbf7ec"), ("dcc0ac", "efd8c6"), ("a3a09f", "c2c0be"), ("332c2e", "54484a"), ("27302f", "414e4b")]


def rock(name):
    """A polished face: each grain its own tone, flecks of mica long and thin."""
    shares, grain, giants = ROCKS[name]
    rng = np.random.default_rng(sum(map(ord, name)))
    n = int(W * H / grain ** 2)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float64)
    warp = (noise(H, W, 9, 3) - 0.5) * grain * 1.3, (noise(H, W, 9, 4) - 0.5) * grain * 1.3
    tree = cKDTree(rng.random((n, 2)) * (H, W))
    dist, who = tree.query(np.dstack([yy + warp[0], xx + warp[1]]), k=2)
    kind = rng.choice(5, n, p=shares)
    tone = rng.random(n)
    lo, hi = np.array([hexa(a) for a, _ in STUFF]), np.array([hexa(b) for _, b in STUFF])
    w = who[..., 0]
    col = lo[kind[w]] + (hi - lo)[kind[w]] * np.round(tone[w] * 3)[..., None] / 3
    seam = (dist[..., 1] - dist[..., 0] < 0.55) & (kind[w] != kind[who[..., 1]])
    col[seam] *= 0.86
    # a cleavage glint across some of the feldspar
    glint = (kind[w] < 2) & (tone[w] > 0.8) & ((xx + yy).astype(int) % 5 == 0)
    col[glint] = np.minimum(col[glint] + 12, 255)
    for _ in range(giants):
        cy, cx, a = rng.uniform(20, H - 20), rng.uniform(25, W - 25), rng.uniform(0, np.pi)
        ln, wd = rng.uniform(26, 46), rng.uniform(13, 21)
        u = (xx - cx) * np.cos(a) + (yy - cy) * np.sin(a)
        v = -(xx - cx) * np.sin(a) + (yy - cy) * np.cos(a)
        rag = (noise(H, W, 5, int(cx)) - 0.5) * 3
        inside = (np.abs(u) + rag < ln) & (np.abs(v) + rag < wd) & (np.abs(u) + np.abs(v) * 0.8 + rag < ln + wd * 0.42)
        rim = inside & ~ndimage.binary_erosion(inside, iterations=2)
        col[inside] = hexa("ecd9c6")
        col[inside & (v > 0)] = hexa("f6e8d8")   # the crystal's twin halves
        col[inside & (np.sin(v * 0.9 + rag) > 0.92)] = hexa("e4cdb9")   # cleavage
        col[rim] = hexa("a98f80")
    light = 1.05 - 0.13 * ((xx / W) * 0.6 + (yy / H) * 0.8)
    save("rock_" + name, col * light[..., None])



def rings():
    """The round, seen square on, 300 across. MuseumView lays the year's ring
    on it with the same wobble (RING_* there)."""
    s = 300
    yy, xx = np.mgrid[0:s, 0:s].astype(np.float64) + 0.5
    dx, dy = xx - s / 2, yy - s / 2
    a = np.arctan2(dy, dx)
    wob = 1 + 0.022 * np.sin(3 * a + 0.6) + 0.014 * np.sin(5 * a + 2.0) + 0.008 * np.sin(11 * a)
    r = np.hypot(dx, dy) / wob / 128.0       # 1 at the last ring, bark outside
    age = np.clip(r, 0, 1) ** 1.55           # 0 at the pith, 1 at the bark
    n = noise(s, s, 6, 8)
    heart, sap = hexa("a4572f"), hexa("e0b27c")
    col = np.where((r < 0.9)[..., None], heart + (hexa("bd6e3c") - heart) * r[..., None], sap)
    band = np.sin(r * 128 * 1.55 + 0.9 * np.sin(r * 23))
    col = col * np.where(band > 0.55, 0.80, np.where(band < -0.75, 1.08, 1.0))[..., None]
    col *= (0.95 + 0.1 * n)[..., None]
    # drying cracks
    for ca, ln in ((0.5, 0.75), (2.4, 0.6), (3.9, 0.5), (5.3, 0.82)):
        off = np.abs(np.angle(np.exp(1j * (a - ca - 0.05 * np.sin(r * 14)))))
        col[(off * r * 128 < 1.0 * (r + 0.2)) & (r > 1 - ln) & (r < 0.98)] = hexa("54291a")
    # fires: scars that heal over, close together until the 1850s
    rng = np.random.default_rng(5)
    for year in list(range(1010, 1855, 47)) + [1889]:
        at = ((year - 925) / 1100.0) ** (1 / 1.55)
        fa, wide = 1.75 + rng.uniform(-0.35, 0.35), rng.uniform(0.09, 0.24)
        off = np.abs(np.angle(np.exp(1j * (a - fa))))
        burn = (off < wide) & (np.abs(r - at + 0.10 * off) < 0.012)
        col[burn] = hexa("2f1a16")
    bark = (r >= 1) & (r < 1.13 + 0.012 * np.sin(a * 34) + 0.03 * n)
    col[bark] = np.where((np.sin(a * 90 + 5 * n) > 0.1)[..., None], hexa("7c3f28"), hexa("5a2c20"))[bark]
    col *= (1.05 - 0.10 * (xx + yy) / s)[..., None]
    alpha = (r < 1) | bark
    rim = alpha & ~ndimage.binary_erosion(alpha)
    col[rim] = hexa("2a1f1a")
    save("rings", col, alpha, 48)


def hat():
    """A cavalry campaign hat, its crown pinched in four, on a stand in the
    case with crossed sabers and a folded blanket under it."""
    col = np.zeros((H, W, 3))
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float64)
    n = noise(H, W, 3, 21)
    # green felt behind, lit from above, walnut below
    lamp = np.clip(1.15 - np.hypot((xx - W / 2) / 260, (yy + 10) / 330), 0.35, 1)
    col[:] = hexa("3c6550") * np.round(lamp * 7)[..., None] / 7
    shelf = yy > 236
    col[shelf] = hexa("7a4a2c")
    col[shelf & (np.sin(yy * 1.1 + 3 * n + xx * 0.01) > 0.6)] = hexa("693c24")
    col[(yy > 234) & (yy < 239)] = hexa("a56c3f")

    def lay(mask, base, shade):
        rim = mask & ~ndimage.binary_erosion(mask)
        t = np.round(shade * 5) / 5
        col[mask] = (np.asarray(base)[None, None] * t[..., None])[mask]
        col[rim] = hexa("2a1f1a")

    def shadow(mask, dx=7, dy=9):
        col[np.roll(mask, (dy, dx), (0, 1)) & ~mask] *= 0.66
    # sabers, crossed behind the hat
    for sgn in (-1, 1):
        t = np.clip((xx - W / 2) * sgn / 175 * 0.5 + 0.5, 0, 1)
        mid = 208 - 165 * t + 34 * t * (1 - t) * 2.2
        blade = (np.abs(yy - mid) < 4.2 - 2.2 * t) & ((xx - W / 2) * sgn > -128) & ((xx - W / 2) * sgn < 172)
        shadow(blade, 4, 6)
        lay(blade, hexa("c9d0d4"), 0.72 + 0.4 * ((yy - mid) < 0))
        gx = W / 2 - sgn * 134
        gy = 208 - 165 * 0.117 + 7
        grip = (np.abs((xx - gx) * 0.45 + (yy - gy) * sgn * 0.9) < 6) & (np.hypot(xx - gx, yy - gy) < 20)
        guard = (np.abs(np.hypot(xx - gx - sgn * 4, (yy - gy) * 1.1) - 21) < 2.6) & (yy > gy - 6)
        lay(guard, hexa("d8a63b"), 0.95 - 0.25 * (yy > gy + 10))
        lay(grip, hexa("3a2a22"), 1.0 + 0.2 * (n - 0.5))
    # a folded wool blanket, blue with a yellow stripe
    b = (np.abs(xx - W / 2) < 132 - 4 * (n > 0.7)) & (yy > 214) & (yy < 262)
    shadow(b)
    lay(b, hexa("35507a"), np.where((yy > 236) & (yy < 239), 0.55, 1.05 - 0.3 * ((yy - 214) % 24) / 24) + 0.12 * (n - 0.5))
    stripe = b & ((np.abs(np.abs(xx - W / 2) - 96) < 7))
    col[stripe] = hexa("dcae45") * (1 - 0.2 * ((yy[stripe] - 214) % 24 > 14))[:, None]
    # the hat: a wide flat brim, curled a touch, and the tall pinched crown
    cx, by = W / 2, 192
    brim = ((xx - cx) / 128) ** 2 + ((yy - by - 5 * ((xx - cx) / 128) ** 2) / 26) ** 2 < 1
    shadow(brim, 5, 12)
    felt = hexa("b08a58")
    lay(brim, felt, 0.98 - 0.32 * np.clip((yy - by) / 26, -1, 1) * -1 * 0.6 - 0.14 * (xx - cx) / 128 + 0.10 * (n - 0.5))
    under = brim & (((xx - cx) / 78) ** 2 + ((yy - by + 2) / 15) ** 2 < 1)
    col[under] *= 0.74
    u = (xx - cx)
    h = np.clip((by + 4 - yy) / 112, 0, 1)
    half = 66 - 16 * h ** 1.3 - 34 * np.clip(h - 0.72, 0, 1) ** 1.1 * 3.0
    base = by + 4 + 10 * np.sqrt(np.clip(1 - (u / 66) ** 2, 0, 1))
    crown = (np.abs(u) < half) & (yy < base) & (yy > by - 108 + 0.006 * u ** 2)
    dents = 0.0
    for px, wd in ((-25, 11), (25, 11)):
        dents = dents - 0.30 * np.exp(-((u - px * (1 - 0.45 * h)) / wd) ** 2) * np.clip((h - 0.28) * 1.8, 0, 1)
        dents = dents + 0.20 * np.exp(-((u - (px + 14) * (1 - 0.45 * h)) / 8) ** 2) * np.clip((h - 0.28) * 1.8, 0, 1)
    lay(crown, felt, 1.02 - 0.30 * u / 66 + dents + 0.10 * (n - 0.5))
    band = crown & (yy > base - 21) & (yy < base - 9 + 0)
    col[band] = hexa("5a3b26") * (1.1 - 0.35 * u[band] / 66)[:, None]
    # gold cord and its acorns
    cord = crown & (np.abs(yy - base + 8) < 2.4)
    col[cord] = np.where((np.floor(xx + yy) % 5 < 3)[..., None], hexa("f0c95a"), hexa("b98328"))[cord]
    for ax, ay in ((-14, 34), (4, 37)):
        ac = ((xx - cx - ax) / 5) ** 2 + ((yy - by - ay + 12) / 7.5) ** 2 < 1
        lay(ac, hexa("e2b548"), 1.05 - 0.05 * (yy - by - ay + 12))
    # crossed-sabers badge on the front
    for sgn in (-1, 1):
        bd = (np.abs((yy - by + 36) - sgn * u * 0.5) < 1.7) & (np.abs(u) < 17) & crown
        col[bd] = hexa("f3d678")
    # a card, and the glass
    card = (np.abs(xx - W / 2) < 62) & (yy > 274) & (yy < 300)
    lay(card, hexa("f3ead2"), np.ones_like(xx))
    for k, ln in ((282, 44), (288, 36), (293, 40)):
        col[(np.abs(yy - k) < 1) & (np.abs(xx - W / 2) < ln)] = hexa("8a7a62")
    glass = ((xx + yy * 0.9) % 420 > 352) & ((xx + yy * 0.9) % 420 < 384)
    col[glass] = col[glass] * 0.90 + 255 * 0.10
    save("hat", col, None, 72)


def bears():
    """The nightly bear show, before 1940: floodlights on a feeding platform
    in the dark woods, and the crowd's hats along the rail."""
    col = np.zeros((H, W, 3))
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float64)
    n = noise(H, W, 5, 31)
    col[:] = hexa("141c33")
    rng = np.random.default_rng(12)
    ground = 168
    for depth, (shade, count, tall) in enumerate((("1c2a40", 30, 120), ("182234", 22, 150), ("101827", 13, 185))):
        for k in range(count):
            cx, h = (k + rng.uniform(0.1, 0.9)) * W / count, tall * rng.uniform(0.75, 1.15)
            top = ground + 8 - h
            t = np.clip((yy - top) / h, 0, 1)
            m = (np.abs(xx - cx) < (3 + 15 * t) * (0.72 + 0.28 * ((yy - top) / 9 % 1))) & (yy > top) & (yy < ground + 8)
            col[m] = hexa(shade)
    floor = yy > ground
    pool = np.clip(1.15 - np.hypot((xx - W / 2) / 190, (yy - 218) / 62), 0, 1)
    lit = np.round(np.clip(pool * 1.3 + 0.10 * (n - 0.5), 0, 1) * 6) / 6
    col[floor] = (hexa("1d2230") + (hexa("c7a468") - hexa("1d2230")) * lit[..., None])[floor]
    # the floodlights on their poles, and their beams
    for sgn in (-1, 1):
        lx, ly = W / 2 + sgn * 168, 46
        v = (yy - ly) / 160
        beam = (yy > ly) & (yy < 236) & (np.abs(xx - (lx - sgn * 112 * v)) < 7 + 56 * v)
        col[beam] = col[beam] * 0.80 + hexa("f7e2a2") * 0.20
        pole = (np.abs(xx - lx) < 3) & (yy > ly) & (yy < 214)
        col[pole] = hexa("3a2a22")
        lamp = np.hypot((xx - lx) / 13, (yy - ly) / 9) < 1
        col[lamp] = hexa("4c4a4e")
        col[np.hypot((xx - lx + sgn * 3) / 9, (yy - ly - 3) / 6) < 1] = hexa("fff3c4")
    # the feeding platform and what was tipped on it
    deck = (np.abs(xx - W / 2) < 104) & (yy > 196) & (yy < 226)
    col[deck] = np.where((((yy - 196) % 10) < 1.2)[..., None], hexa("5c3a22"), hexa("a8764a"))[deck]
    lip = (np.abs(xx - W / 2) < 104) & (yy >= 226) & (yy < 238)
    col[lip] = hexa("6e4528")
    for _ in range(90):
        gx, gy = W / 2 + rng.normal(0, 40), 207 + rng.uniform(-6, 9)
        col[np.hypot((xx - gx) / rng.uniform(2, 5), (yy - gy) / rng.uniform(1.5, 3)) < 1] = hexa(rng.choice(["d9d2bd", "8f3b2c", "d49b3f", "6f8446", "e9e4d4", "7d6a55"]))
    im = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).convert("RGBA")
    for path, spots in BEARS:
        sheet = Image.open(os.path.join(ROOT, path)).convert("RGBA")
        for frame, bx, foot, flip, big in spots:
            b = sheet.crop(frame)
            b = b.crop(b.getbbox())
            b = b.resize((b.width * big, b.height * big), Image.NEAREST)
            if flip:
                b = b.transpose(Image.FLIP_LEFT_RIGHT)
            sh = Image.new("RGBA", (b.width, 8), (0, 0, 0, 0))
            hy, hx = np.mgrid[0:8, 0:b.width]
            e = ((hx - b.width / 2) / (b.width / 2)) ** 2 + ((hy - 4) / 4) ** 2 < 1
            sh = Image.fromarray(np.dstack([np.zeros((8, b.width, 3), np.uint8), np.where(e, 90, 0).astype(np.uint8)]), "RGBA")
            im.alpha_composite(sh, (bx - b.width // 2, foot - 5))
            im.alpha_composite(b, (bx - b.width // 2, foot - b.height))
    col = np.asarray(im.convert("RGB")).astype(np.float64)
    # the crowd at the rail, backs to us
    rail = (np.abs(yy - 284) < 3) | ((np.abs(xx % 70 - 20) < 3) & (yy > 284))
    col[rail] = hexa("2c1f1a")
    for k in range(13):
        cx, cy = 14 + k * 32.5 + rng.uniform(-6, 6), 270 + rng.uniform(-7, 5)
        coat = hexa(rng.choice(["2b2430", "332a24", "26303a", "3a2523"]))
        col[(((xx - cx) / 17) ** 2 + ((yy - cy - 34) / 27) ** 2 < 1)] = coat
        col[np.hypot((xx - cx) / 8, (yy - cy) / 9) < 1] = hexa("3b2a24")
        hatc = hexa(rng.choice(["4a3a2c", "2a2a34", "5a4632", "3b2430"]))
        col[(((xx - cx) / (15 if k % 3 else 11)) ** 2 + ((yy - cy + 4) / 4) ** 2 < 1)] = hatc
        col[(np.abs(xx - cx) < 8) & (yy > cy - 14) & (yy < cy - 3)] = hatc
        edge = (np.abs(np.hypot((xx - cx) / 8, (yy - cy + 6) / 9) - 1) < 0.10) & (yy < cy - 6)
        col[edge] = hexa("c79a5a")
    save("bears", col, None, 72)


def _bear(col, row):
    return col * 52, row * 36, col * 52 + 52, row * 36 + 36


# sheet, then (frame, x, foot row, facing left, times its size), back to front
BEARS = [("assets/sprites/bears.png", [
    (_bear(1, 3), 150, 204, False, 2), (_bear(4, 0), 262, 203, True, 2),
    (_bear(0, 0), 78, 232, False, 2), (_bear(2, 3), 340, 236, True, 2),
    (_bear(3, 1), 208, 246, False, 2)])]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name in ROCKS:
        rock(name)
    rings()
    hat()
    bears()
