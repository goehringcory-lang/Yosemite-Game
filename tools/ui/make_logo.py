#!/usr/bin/env python3
"""Draws the Valley Days logo, assets/ui/logo.png, in whole pixels.

"Valley" over "Days" in round chunky letters drawn from strokes (not a font):
a cream fill with a bright upper edge, a warm gold shade along each letter's
lower edge, a two-pixel plum outline and a four-pixel shadow straight down.
It is painted at the screen's own grain (twice its menu size; the title shows
it through FineArt.tex). Beside
"Days" sits the emblem, a sun going down behind Half Dome with two pines in
front, and under it all "YOSEMITE" in small spaced capitals.

The V's bottom is a wide rounded trough, like the glaciated valley itself.

Run: python3 tools/ui/make_logo.py [--preview /tmp/logo_x4.png]
Needs numpy and Pillow. The title screen draws the PNG at one art pixel per
pixel and runs its glint over the cream fill
(assets/shaders/logo_glint.gdshader).
"""
import math
import sys

import numpy as np
from PIL import Image

OUT = "assets/ui/logo.png"

# Letter sizes in pixels.
CAP = 28        # capital and ascender height
XH = 19         # x-height
DESC = 8        # descender depth
STEM = 5.0      # stroke width
GAP = 3         # space between letters
SS = 6          # supersampling for the stroke coverage
FINE = 2        # art pixels per stroke unit

CREAM = (250, 240, 214, 255)
GOLD = (233, 182, 92, 255)
INK = (43, 27, 42, 255)
SHADOW = (24, 16, 30, 200)
GLINT_KEY = CREAM  # the shader brightens exactly this colour

# Emblem colours: sky bands of the sunset, the sun, the dome, the pines.
SUN = (255, 236, 170, 255)
SKY_HI = (252, 208, 142, 255)
SKY_LO = (244, 168, 122, 255)
DOME = (98, 72, 118, 255)
DOME_FACE = (70, 50, 90, 255)
DOME_LIT = (138, 106, 154, 255)
FLOOR = (52, 36, 62, 255)
TAG = (250, 240, 214, 218)


# ---------------------------------------------------------------- strokes

def seg(a, b):
    return ("seg", a, b)


def arc(cx, cy, rx, ry, a0, a1):
    """An elliptical arc, angles in degrees, counter-clockwise, y up."""
    return ("arc", (cx, cy), rx, ry, a0, a1)


def _points(prim, step=0.05):
    if prim[0] == "seg":
        (x0, y0), (x1, y1) = prim[1], prim[2]
        n = max(2, int(math.hypot(x1 - x0, y1 - y0) / step))
        t = np.linspace(0.0, 1.0, n)
        return np.stack([x0 + (x1 - x0) * t, y0 + (y1 - y0) * t], axis=1)
    _, (cx, cy), rx, ry, a0, a1 = prim
    n = max(8, int(abs(a1 - a0) / 180.0 * math.pi * max(rx, ry) / step))
    t = np.radians(np.linspace(a0, a1, n))
    return np.stack([cx + rx * np.cos(t), cy + ry * np.sin(t)], axis=1)


def glyph(ch):
    """Strokes for [ch], in a box with x from 0 and y up from the baseline,
    and the advance width. Stroke centrelines sit STEM/2 inside the box."""
    h = STEM / 2.0
    top = CAP - h
    xt = XH - h
    if ch == "V":
        w = 23
        return [seg((h, top), (7.0, 7.5)), arc(11.5, 7.5, 4.5, 5.0, 180, 360),
                seg((16.0, 7.5), (w - h, top))], w
    if ch == "a":
        w = 16
        return [arc(7.6, XH / 2.0, 5.1, XH / 2.0 - h, 0, 360),
                seg((w - h, xt), (w - h, h + 0.5)), arc(w + 0.5, h + 0.5, 3.0, 2.5, 180, 250)], w + 1
    if ch == "l":
        w = 8
        return [seg((h, CAP - h), (h, 5.0)), arc(h + 3.5, 5.0, 3.5, 5.0 - h, 180, 300)], w
    if ch == "e":
        w = 16
        cy = XH / 2.0
        return [arc(w / 2.0, cy, w / 2.0 - h, cy - h, 8, 318),
                seg((h, cy + 1.0), (w - h, cy + 1.0))], w
    if ch == "y":
        w = 16
        return [seg((h, xt), (h, 7.0)), arc(h + 5.5, 7.0, 5.5, 5.0, 180, 360),
                seg((w - h, xt), (w - h, -DESC + 5.5)),
                arc(w / 2.0, -DESC + 5.5, w / 2.0 - h, 5.5 - h, 0, -165)], w
    if ch == "D":
        w = 22
        r = CAP / 2.0 - h
        return [seg((h, top), (h, h)), seg((h, top), (w - h - r, top)), seg((h, h), (w - h - r, h)),
                arc(w - h - r, CAP / 2.0, r, r, -90, 90)], w
    if ch == "s":
        w = 15
        r = XH / 4.0 - h / 2.0 + 0.3
        cy_hi = XH - h - r
        cy_lo = h + r
        cx = w / 2.0
        rx = w / 2.0 - h
        return [arc(cx, cy_hi, rx, r, 25, 270), arc(cx, cy_lo, rx, r, 90, -155)], w
    raise ValueError(ch)


def render_word(word):
    """Coverage mask (rows top down) of [word], baseline row, and width."""
    parts = []
    x = 0.0
    for ch in word:
        prims, w = glyph(ch)
        parts.append((x, prims))
        x += w + GAP
    width = int(math.ceil(x - GAP)) + 2
    top = CAP + 1
    height = top + DESC + 1
    pts = []
    for ox, prims in parts:
        for p in prims:
            q = _points(p)
            q[:, 0] += ox
            pts.append(q)
    pts = np.concatenate(pts)
    # supersampled pixel centres, y up from the baseline
    xs = (np.arange(width * FINE * SS) + 0.5) / (FINE * SS)
    ys = top - (np.arange(height * FINE * SS) + 0.5) / (FINE * SS)
    gx, gy = np.meshgrid(xs, ys)
    flat = np.stack([gx.ravel(), gy.ravel()], axis=1)
    best = np.full(len(flat), 1e9)
    for chunk in np.array_split(pts, max(1, len(pts) // 400)):
        d = np.min(np.hypot(flat[:, None, 0] - chunk[None, :, 0], flat[:, None, 1] - chunk[None, :, 1]), axis=1)
        best = np.minimum(best, d)
    inside = (best <= STEM / 2.0).reshape(height * FINE * SS, width * FINE * SS)
    cover = inside.reshape(height * FINE, SS, width * FINE, SS).mean(axis=(1, 3))
    return cover >= 0.5, top * FINE, width * FINE


# ---------------------------------------------------------------- tiny caps

# the small capitals' strokes, in a box 8 wide (I: 4) and 10 tall, y down
SMALL = {
    "Y": [(0, 0, 4, 4.5), (8, 0, 4, 4.5), (4, 4.5, 4, 10)],
    "O": "ring",
    "S": [(8, 1.5, 6, 0), (6, 0, 2, 0), (2, 0, 0, 1.5), (0, 1.5, 0, 3.5), (0, 3.5, 2, 5), (2, 5, 6, 5),
          (6, 5, 8, 6.5), (8, 6.5, 8, 8.5), (8, 8.5, 6, 10), (6, 10, 2, 10), (2, 10, 0, 8.5)],
    "E": [(0, 0, 0, 10), (0, 0, 8, 0), (0, 5, 6, 5), (0, 10, 8, 10)],
    "M": [(0, 10, 0, 0), (0, 0, 4, 5), (4, 5, 8, 0), (8, 0, 8, 10)],
    "I": [(2, 0, 2, 10), (0, 0, 4, 0), (0, 10, 4, 10)],
    "T": [(0, 0, 8, 0), (4, 0, 4, 10)],
}
O_RING = [(2, 0, 6, 0), (6, 0, 8, 2), (8, 2, 8, 8), (8, 8, 6, 10), (6, 10, 2, 10), (2, 10, 0, 8), (0, 8, 0, 2), (0, 2, 2, 0)]


def small_caps(text, spacing=5):
    cols = []
    for i, ch in enumerate(text):
        strokes = O_RING if SMALL[ch] == "ring" else SMALL[ch]
        wide = 6 if ch == "I" else 10
        yy, xx = np.mgrid[0:12, 0:wide]
        px = xx.astype(float)
        py = yy.astype(float)
        best = np.full(px.shape, 1e9)
        for x0, y0, x1, y1 in strokes:
            ax, ay, bx, by = x0 + 0.5, y0 + 0.5, x1 + 0.5, y1 + 0.5
            dx, dy = bx - ax, by - ay
            t = np.clip(((px - ax) * dx + (py - ay) * dy) / max(dx * dx + dy * dy, 1e-6), 0, 1)
            best = np.minimum(best, np.hypot(px - ax - t * dx, py - ay - t * dy))
        if i:
            cols.append(np.zeros((12, spacing), dtype=bool))
        cols.append(best <= 0.95)
    return np.concatenate(cols, axis=1)


# ---------------------------------------------------------------- emblem

def emblem(d=62):
    """The sunset roundel: a low sun half behind Half Dome, seen from the
    valley, its sheer face on the left and the long round shoulder falling
    away to the right, streaked granite over a band of pines."""
    img = np.zeros((d, d, 4), dtype=np.uint8)
    c = (d - 1) / 2.0
    yy, xx = np.mgrid[0:d, 0:d]
    dist = np.hypot(xx - c, yy - c)
    inside = dist <= c - 2.0
    ring = (dist <= c + 0.05) & ~inside
    # the sky in four warm bands
    for top, colour in ((0.0, (255, 224, 156, 255)), (0.22, SKY_HI), (0.40, (250, 188, 132, 255)), (0.54, SKY_LO)):
        img[inside & (yy >= d * top)] = colour
    # the sun, with a soft ring, upper right and half behind the shoulder
    sd = np.hypot(xx - (d * 0.76), yy - (d * 0.40))
    img[inside & (sd <= 15.0)] = (255, 222, 150, 255)
    img[inside & (sd <= 12.8)] = SUN
    img[inside & (sd <= 9.0)] = (255, 248, 208, 255)
    # thin clouds across the sky
    for y, x0, x1 in ((13, 7, 22), (14, 11, 27), (20, 38, 55), (27, 3, 12)):
        line = inside & (yy == y) & (xx >= x0) & (xx <= x1)
        img[line] = (255, 236, 196, 255)
    # the dome: a vertical face at face_x, a crown, and a convex shoulder
    face_x = 14
    crown = 16.0
    foot = d * 0.80
    shoulder_end = d * 0.80

    def top(x):
        if x < face_x:
            return foot
        u = min((x - face_x) / (shoulder_end - face_x), 1.0)
        return foot - (foot - crown) * math.sqrt(max(0.0, 1.0 - u * u)) ** 0.45

    tops = np.array([top(x + 0.5) for x in range(d)])
    land = inside & (yy >= tops[None, :].repeat(d, axis=0))
    img[land] = DOME
    rng = np.random.default_rng(4)
    # water streaks down the granite, lighter and darker
    for x in range(face_x + 6, int(shoulder_end) - 2, 3):
        y0 = int(tops[x]) + int(rng.integers(3, 9))
        length = int(rng.integers(7, 20))
        colour = DOME_FACE if rng.random() < 0.6 else (112, 84, 134, 255)
        for y in range(y0, min(y0 + length, d)):
            if land[y, x]:
                img[y, x] = colour
    # the face in shade, its edge ragged
    for x in range(face_x, face_x + 6):
        deep = tops[x] + (x - face_x) * 6
        col = land[:, x] & ((np.arange(d) >= deep) | (x < face_x + 3))
        img[col, x] = DOME_FACE
        if x == face_x:
            img[col, x] = (54, 38, 74, 255)
    # the sunlit rim along the crown and shoulder, two steps
    for x in range(face_x + 2, d):
        y = int(math.ceil(tops[x]))
        for dy, colour in ((0, (232, 160, 150, 255)), (1, DOME_LIT), (2, DOME_LIT)):
            if 0 <= y + dy < d and inside[y + dy, x]:
                img[y + dy, x] = colour
    # the valley floor, and a line of pines standing on it
    floor = d - 11
    img[inside & (yy >= floor)] = FLOOR
    x = 4
    while x < d - 4:
        h = int(rng.integers(6, 14))
        for k in range(h):
            half = (k * 3 // h) + (k % 3 == 2)
            y = floor - h + k + 1
            for dx in range(-half, half + 1):
                if 0 <= x + dx < d and inside[y, x + dx]:
                    img[y, x + dx] = (44, 34, 58, 255) if dx < 0 else FLOOR
        x += int(rng.integers(3, 7))
    img[ring] = INK
    return img


# ---------------------------------------------------------------- lockup

def letters_layer(mask):
    """Cream fill with a bright top edge and two steps of gold below."""
    out = np.zeros(mask.shape + (4,), dtype=np.uint8)
    out[mask] = CREAM

    def shifted(n):
        moved = np.zeros_like(mask)
        if n > 0:
            moved[:-n] = mask[n:]
        else:
            moved[-n:] = mask[:n]
        return moved

    out[mask & ~shifted(-2)] = (255, 252, 238, 255)
    out[mask & ~shifted(4)] = (245, 218, 150, 255)
    out[mask & ~shifted(2)] = GOLD
    return out


def outline(mask, r=2):
    grown = np.pad(mask, r)
    base = grown.copy()
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if dx * dx + dy * dy <= r * r + 1:
                grown |= np.roll(np.roll(base, dy, 0), dx, 1)
    return grown[r:-r, r:-r] & ~mask


def compose():
    valley, _v_top, v_w = render_word("Valley")
    days, _d_top, d_w = render_word("Days")
    em = emblem()
    tag = small_caps("YOSEMITE")
    pad = 4
    line_gap = -4  # "Days" tucks up under "Valley"'s descender
    em_gap = 10
    days_x = em.shape[1] + em_gap
    width = max(v_w, days_x + d_w) + pad * 2
    v_h = valley.shape[0]
    d_y = v_h + line_gap
    tag_y = d_y + days.shape[0] + 6
    height = tag_y + tag.shape[0] + 8 + pad * 2
    letters = np.zeros((height, width), dtype=bool)
    # where the letters go
    vx = pad
    letters[pad:pad + v_h, vx:vx + v_w] |= valley
    dx = pad + days_x
    letters[pad + d_y:pad + d_y + days.shape[0], dx:dx + d_w] |= days
    rgba = np.zeros((height, width, 4), dtype=np.uint8)
    # shadow: the whole outlined shape, four pixels straight down
    ring = outline(letters)
    shape = letters | ring
    shadow = np.zeros_like(shape)
    for n in (1, 2, 3, 4):
        shadow[n:] |= shape[:-n]
    rgba[shadow & ~shape] = SHADOW
    rgba[ring] = INK
    rgba[letters] = letters_layer(letters)[letters]
    # the emblem, left of "Days", its middle on the x-height
    ey = pad + d_y + (CAP + 1) * FINE - XH * FINE // 2 - em.shape[0] // 2 - 4
    ex = pad
    sub = rgba[ey:ey + em.shape[0], ex:ex + em.shape[1]]
    eshadow = em[..., 3] > 0
    sh = np.zeros_like(eshadow)
    sh[4:] = eshadow[:-4]
    sub[sh & ~eshadow & (sub[..., 3] == 0)] = SHADOW
    sub[eshadow] = em[eshadow]
    # YOSEMITE, centred under the whole lockup between two gold rules
    lock_w = max(vx + v_w, dx + d_w)
    tx = (lock_w - tag.shape[1]) // 2 + 2
    ty = pad + tag_y
    padded = np.pad(tag, 2)
    near = outline(padded) | padded
    spot = rgba[ty - 2:ty - 2 + near.shape[0], tx - 2:tx - 2 + near.shape[1]]
    spot[near] = INK
    spot[padded] = TAG
    rule_y = ty + tag.shape[0] // 2 - 1
    for x0, x1 in ((pad + 8, tx - 8), (tx + tag.shape[1] + 7, lock_w - 6)):
        if x1 > x0:
            rgba[rule_y - 2:rule_y + 4, x0 - 2:x1 + 2] = INK
            rgba[rule_y:rule_y + 1, x0:x1] = (255, 214, 130, 255)
            rgba[rule_y + 1:rule_y + 2, x0:x1] = GOLD
    # trim to the drawn pixels, to an even size with a clear rim
    alpha = rgba[..., 3] > 0
    ys, xs = np.where(alpha)
    rgba = rgba[max(ys.min() - 2, 0):ys.max() + 3, max(xs.min() - 2, 0):xs.max() + 3]
    return np.pad(rgba, ((0, rgba.shape[0] % 2), (0, rgba.shape[1] % 2), (0, 0)))


def main():
    rgba = compose()
    Image.fromarray(rgba, "RGBA").save(OUT)
    print("wrote %s (%dx%d)" % (OUT, rgba.shape[1], rgba.shape[0]))
    if "--preview" in sys.argv:
        path = sys.argv[sys.argv.index("--preview") + 1]
        img = Image.fromarray(rgba, "RGBA")
        bg = Image.new("RGBA", img.size, (96, 84, 150, 255))
        bg.alpha_composite(img)
        bg.resize((img.width * 4, img.height * 4), Image.NEAREST).save(path)


if __name__ == "__main__":
    main()
