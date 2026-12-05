#!/usr/bin/env python3
"""Draws the Valley Days logo, assets/ui/logo.png, in whole pixels.

"Valley" over "Days" in round chunky letters drawn from strokes (not a font):
a flat cream fill, a one-pixel warm gold shade along each letter's lower
edge, a one-pixel plum outline and a two-pixel shadow straight down. Beside
"Days" sits the emblem, a sun going down behind Half Dome with two pines in
front, and under it all "YOSEMITE" in small spaced capitals.

The V's bottom is a wide rounded trough, like the glaciated valley itself.

Run: python3 tools/ui/make_logo.py [--preview /tmp/logo_x4.png]
Needs numpy and Pillow. The title screen draws the PNG at one art pixel per
pixel (never scaled) and runs its glint over the cream fill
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
    xs = (np.arange(width * SS) + 0.5) / SS
    ys = top - (np.arange(height * SS) + 0.5) / SS
    gx, gy = np.meshgrid(xs, ys)
    flat = np.stack([gx.ravel(), gy.ravel()], axis=1)
    best = np.full(len(flat), 1e9)
    for chunk in np.array_split(pts, max(1, len(pts) // 400)):
        d = np.min(np.hypot(flat[:, None, 0] - chunk[None, :, 0], flat[:, None, 1] - chunk[None, :, 1]), axis=1)
        best = np.minimum(best, d)
    inside = (best <= STEM / 2.0).reshape(height * SS, width * SS)
    cover = inside.reshape(height, SS, width, SS).mean(axis=(1, 3))
    return cover >= 0.5, top, width


# ---------------------------------------------------------------- tiny caps

SMALL = {
    "Y": ["X...X", ".X.X.", "..X..", "..X..", "..X.."],
    "O": [".XXX.", "X...X", "X...X", "X...X", ".XXX."],
    "S": [".XXXX", "X....", ".XXX.", "....X", "XXXX."],
    "E": ["XXXXX", "X....", "XXXX.", "X....", "XXXXX"],
    "M": ["X...X", "XX.XX", "X.X.X", "X...X", "X...X"],
    "I": ["XXX", ".X.", ".X.", ".X.", "XXX"],
    "T": ["XXXXX", "..X..", "..X..", "..X..", "..X.."],
}


def small_caps(text, spacing=2):
    cols = []
    for i, ch in enumerate(text):
        rows = SMALL[ch]
        if i:
            cols.extend([[False] * 5] * spacing)
        for x in range(len(rows[0])):
            cols.append([rows[y][x] == "X" for y in range(5)])
    return np.array(cols, dtype=bool).T


# ---------------------------------------------------------------- emblem

def emblem(d=31):
    """The sunset roundel: a low sun half behind Half Dome, seen from the
    valley, its sheer face on the left and the long round shoulder falling
    away to the right."""
    img = np.zeros((d, d, 4), dtype=np.uint8)
    c = (d - 1) / 2.0
    yy, xx = np.mgrid[0:d, 0:d]
    dist = np.hypot(xx - c, yy - c)
    inside = dist <= c - 1.0
    ring = (dist <= c + 0.05) & ~inside
    # the sky in two warm bands
    img[inside & (yy < d * 0.45)] = SKY_HI
    img[inside & (yy >= d * 0.45)] = SKY_LO
    # the sun, a solid disc upper right, half behind the shoulder
    sd = np.hypot(xx - (d * 0.76), yy - (d * 0.40))
    img[inside & (sd <= 6.4)] = SUN
    # the dome: a vertical face at face_x, a crown, and a quarter-ellipse
    # shoulder (convex) down to the right edge
    face_x = 7
    crown = 8.0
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
    # the face in shade: the two columns at the cut, darker
    for x in (face_x, face_x + 1):
        col = land[:, x]
        img[col, x] = DOME_FACE
    # the sunlit rim along the crown and shoulder
    for x in range(face_x + 1, d):
        y = int(math.ceil(tops[x]))
        if 0 <= y < d and inside[y, x]:
            img[y, x] = DOME_LIT
    # the valley floor across the bottom
    img[inside & (yy >= d - 5)] = FLOOR
    img[ring] = INK
    return img


# ---------------------------------------------------------------- lockup

def letters_layer(mask):
    """Cream fill with the gold lower edge, for a letter mask."""
    h, w = mask.shape
    out = np.zeros((h, w, 4), dtype=np.uint8)
    out[mask] = CREAM
    below = np.zeros_like(mask)
    below[:-1] = mask[1:]
    out[mask & ~below] = GOLD
    return out


def outline(mask):
    m = np.pad(mask, 1)
    grown = m.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            grown |= np.roll(np.roll(m, dy, 0), dx, 1)
    return grown[1:-1, 1:-1] & ~mask


def compose():
    valley, v_top, v_w = render_word("Valley")
    days, d_top, d_w = render_word("Days")
    em = emblem()
    tag = small_caps("YOSEMITE")
    pad = 2
    line_gap = -2  # "Days" tucks up under "Valley"'s descender
    em_gap = 5
    days_x = em.shape[1] + em_gap
    width = max(v_w, days_x + d_w) + pad * 2
    v_h = valley.shape[0]
    d_y = v_h + line_gap
    tag_y = d_y + days.shape[0] + 3
    height = tag_y + tag.shape[0] + 4 + pad * 2
    canvas = np.zeros((height, width), dtype=bool)
    # where the letters go
    vx = pad
    canvas[pad:pad + v_h, vx:vx + v_w] |= valley
    dx = pad + days_x
    canvas[pad + d_y:pad + d_y + days.shape[0], dx:dx + d_w] |= days
    letters = canvas
    rgba = np.zeros((height, width, 4), dtype=np.uint8)
    # shadow: the whole outlined shape, two pixels straight down
    ring = outline(letters)
    shape = letters | ring
    shadow = np.zeros_like(shape)
    shadow[2:] = shape[:-2]
    shadow[1:] |= shape[:-1]
    rgba[shadow & ~shape] = SHADOW
    rgba[ring] = INK
    lay = letters_layer(letters)
    rgba[letters] = lay[letters]
    # the emblem, left of "Days", its middle on the x-height
    ey = pad + d_y + (CAP + 1) - XH // 2 - em.shape[0] // 2 - 2
    ex = pad
    sub = rgba[ey:ey + em.shape[0], ex:ex + em.shape[1]]
    eshadow = em[..., 3] > 0
    sh = np.zeros_like(eshadow)
    sh[2:] = eshadow[:-2]
    region = rgba[ey + 0:ey + em.shape[0], ex:ex + em.shape[1]]
    region[sh & ~eshadow & (region[..., 3] == 0)] = SHADOW
    sub[eshadow] = em[eshadow]
    # YOSEMITE, centred under the whole lockup between two gold rules
    lock_w = max(vx + v_w, dx + d_w)
    tx = (lock_w - tag.shape[1]) // 2 + 1
    ty = pad + tag_y
    tag_ring = outline(np.pad(tag, 1))
    for yy in range(tag.shape[0] + 2):
        for xx in range(tag.shape[1] + 2):
            if tag_ring[yy, xx]:
                rgba[ty - 1 + yy, tx - 1 + xx] = INK
    rgba[ty:ty + tag.shape[0], tx:tx + tag.shape[1]][tag] = TAG
    rule_y = ty + 2
    for x0, x1 in ((pad + 4, tx - 4), (tx + tag.shape[1] + 3, lock_w - 3)):
        if x1 > x0:
            rgba[rule_y - 1:rule_y + 2, x0 - 1:x1 + 1] = INK
            rgba[rule_y, x0:x1] = GOLD
    # trim to the drawn pixels, one clear pixel round
    alpha = rgba[..., 3] > 0
    ys, xs = np.where(alpha)
    rgba = rgba[max(ys.min() - 1, 0):ys.max() + 2, max(xs.min() - 1, 0):xs.max() + 2]
    return rgba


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
