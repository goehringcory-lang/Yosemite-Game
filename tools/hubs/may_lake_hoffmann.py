#!/usr/bin/env python3
"""Paints Mount Hoffmann as it rises over May Lake from the High Sierra Camp
on the east shore, and its reflection in the lake.

What the photographs show: a great pale massif, very light grey-white granite
with darker water streaks, rising straight out of the far shore. Its summit
is a blunt horn a little left of centre with a smaller knob beside it; west
(left) of it the face falls steeply to a shoulder, east (right) of it a long
ridge steps down toward the forest. The face is slabby and ledgy, broken by
chutes where snow lies into July, with talus aprons at its foot and a dark
band of mountain hemlock and whitebark along the water. At sunrise it glows
pink and lies upside down in the still lake.

Two pictures, both read by scenes/world/may_lake_hoffmann.tscn:

  assets/sprites/may_lake/backdrop/hoffmann.png           the mountain and the sky
                                                    above May Lake's map
  assets/sprites/may_lake/backdrop/hoffmann_reflection.png  the mirror image, cut to
                                                    the lake's water

The sprite hangs from y = -TOP_PX (region pixels) and reaches down over the
cliff rows tools/hubs/build_may_lake.gd laid along the top of the map
(tools/hubs/may_lake_shape.json, written by the builder). Painted at the
art's 16px scale and doubled. The shape is from photographs, not measured:
the cloud sessions can't reach the USGS.

    python3 tools/hubs/may_lake_hoffmann.py
"""
from __future__ import annotations

import json
import math
import os

import numpy as np
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "sprites", "may_lake", "backdrop")
SCENE = os.path.join(ROOT, "scenes", "world", "may_lake_hoffmann.tscn")
SHAPE = os.path.join(ROOT, "tools", "hubs", "may_lake_shape.json")
GROUND = os.path.join(ROOT, "assets", "sprites", "ahwahnee", "ground_may_lake.png")
# the reflection fades out over this many (16px-scale) pixels from the shore
EDGE_FADE = 4
# the far shore is smoothed over this many columns each side
SHORE_SMOOTH = 10

TOP_PX = 180  # region pixels the picture reaches above the map
# Tenaya Lake's map lies above this one from column 99 (the seam): the sky
# stops short of it.
SKY_COLS = 99

SKY_TOP = (0x4A, 0x80, 0xA5)  # the seam backdrop's sky (scripts/world/seam_backdrop.gd)
SKY_LOW = (0x9C, 0xBF, 0xD6)
# very pale granite, warm in the sun, cool in the shade
ROCK = [(0x5E, 0x62, 0x70), (0x78, 0x7C, 0x88), (0x92, 0x96, 0xA0), (0xAC, 0xAE, 0xB2), (0xC4, 0xC2, 0xBE),
        (0xD8, 0xD4, 0xCA), (0xE8, 0xE4, 0xD8), (0xF4, 0xF1, 0xE6)]
STAIN = (0x4A, 0x4C, 0x58)
OXIDE = (0xC0, 0x9A, 0x6E)
SNOW = [(0xF6, 0xF8, 0xFA), (0xC8, 0xD4, 0xE2), (0xA8, 0xB8, 0xCC)]
TREES = [(0x12, 0x22, 0x22), (0x1A, 0x30, 0x2E), (0x24, 0x40, 0x3A), (0x30, 0x52, 0x46), (0x42, 0x66, 0x52)]
FAR_RIDGE = [(0x3A, 0x55, 0x58), (0x45, 0x62, 0x62), (0x52, 0x70, 0x6A)]


def _hash(*v: int) -> float:
    h = 2166136261
    for x in v:
        h = ((h ^ (int(x) & 0xFFFFFFFF)) * 16777619) & 0xFFFFFFFF
    h ^= h >> 13
    h = (h * 1274126177) & 0xFFFFFFFF
    return (h & 0xFFFFFF) / float(0x1000000)


def _noise1(x: np.ndarray, sd: int) -> np.ndarray:
    """Smooth 1-D value noise, 0..1, over an array."""
    i = np.floor(x).astype(np.int64)
    f = x - i
    f = f * f * (3 - 2 * f)
    table = np.array([_hash(k, sd) for k in range(int(i.min()) - 1, int(i.max()) + 3)])
    a = table[i - int(i.min()) + 1]
    b = table[i - int(i.min()) + 2]
    return a * (1 - f) + b * f


def _noise2(x: np.ndarray, y: np.ndarray, sd: int) -> np.ndarray:
    """Smooth 2-D value noise, 0..1, from a hashed lattice."""
    xi = np.floor(x).astype(np.int64)
    yi = np.floor(y).astype(np.int64)
    fx = x - xi
    fy = y - yi
    fx = fx * fx * (3 - 2 * fx)
    fy = fy * fy * (3 - 2 * fy)

    def h(ax, ay):
        v = (ax * 374761393 + ay * 668265263 + sd * 1442695041) & 0xFFFFFFFF
        v = ((v ^ (v >> 13)) * 1274126177) & 0xFFFFFFFF
        return ((v ^ (v >> 16)) & 0xFFFF) / 65535.0

    a, b = h(xi, yi), h(xi + 1, yi)
    c, d = h(xi, yi + 1), h(xi + 1, yi + 1)
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def _fbm(x, y, sd, octaves=4):
    v = np.zeros_like(x, dtype=np.float64)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        v += _noise2(x * (2 ** o), y * (2 ** o), sd + o * 17) * amp
        tot += amp
        amp *= 0.5
    return v / tot


def skyline(W: int, base: float) -> np.ndarray:
    """The mountain's top edge per column, in art rows from the picture's
    top (0 is the summit's height)."""
    x = np.arange(W, dtype=np.float64) / W
    # control points: (fraction across, rows down from the top)
    pts = [(0.0, 118), (0.06, 106), (0.14, 88), (0.22, 70), (0.27, 54), (0.31, 34), (0.345, 14), (0.37, 5),
           (0.395, 3), (0.41, 8), (0.425, 6), (0.45, 13), (0.5, 23), (0.56, 33), (0.62, 43), (0.68, 57),
           (0.73, 72), (0.78, 88), (0.83, 104), (0.88, 120), (0.94, 134), (1.0, 146)]
    px, py = zip(*pts)
    top = np.interp(x, px, py)
    # broken granite along the crest: blocks and notches, most near the top
    teeth = (_noise1(np.arange(W) / 5.0, 11) - 0.5) * 7.0 + (_noise1(np.arange(W) / 19.0, 12) - 0.5) * 9.0
    top = top + teeth * 0.6 * (0.4 + 0.6 * (1.0 - top / 150.0))
    return np.clip(top, 2, base)


def paint() -> tuple[Image.Image, np.ndarray]:
    shape = json.load(open(SHAPE))
    tile = shape["tile"] // 2  # art pixels per map tile
    W = SKY_COLS * tile
    top_art = TOP_PX // 2
    cliff = np.array(shape["cliff_rows"][:SKY_COLS], np.float64)
    foot = top_art + cliff.repeat(tile)[:W] * tile  # where the rock meets the ground, per art column
    # cover every cliff tile, and end in a ragged line of fallen blocks
    pad = np.pad(foot, 10, mode="edge")
    foot = np.array([pad[i:i + 21].max() for i in range(W)], np.float64)
    foot += 2 + _noise1(np.arange(W) / 4.0, 5) * 7 + _noise1(np.arange(W) / 1.3, 6) * 3
    H = int(foot.max()) + 8
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float64)
    rgb = np.zeros((H, W, 3), np.uint8)
    alpha = np.zeros((H, W), np.uint8)

    # the sky above the map: dithered bands, high blue to the pale horizon
    t = np.clip(yy / (top_art * 1.05), 0, 1)
    bands = 7
    b = t * (bands - 1)
    lo = np.floor(b)
    f = b - lo
    d = (((xx.astype(int) & 1) * 2 + (yy.astype(int) & 1)) / 4.0)
    step = np.where(f > 0.5 + d * 0.5, lo + 1, lo) / (bands - 1)
    for k in range(3):
        rgb[..., k] = (SKY_TOP[k] + (SKY_LOW[k] - SKY_TOP[k]) * step).astype(np.uint8)
    sky = yy < top_art
    alpha[sky] = 255

    # a low forested ridge far behind, to the right of the mountain
    ridge = top_art - 22 - (_noise1(np.arange(W) / 60.0, 21) - 0.5) * 24 - (_noise1(np.arange(W) / 13.0, 22) - 0.5) * 6
    behind = (yy >= ridge[None, :]) & sky
    shade_i = (_noise2(xx / 3.0, yy / 3.0, 23) > 0.55).astype(int) + (yy - ridge[None, :] < 2).astype(int)
    for k in range(3):
        rgb[..., k] = np.where(behind, np.take(np.array(FAR_RIDGE)[:, k], np.clip(shade_i, 0, 2)), rgb[..., k])

    # the mountain
    top = skyline(W, H)
    rock = (yy >= top[None, :]) & (yy < foot[None, :])
    depth = (yy - top[None, :]) / np.maximum(1.0, foot[None, :] - top[None, :])  # 0 at the crest, 1 at the foot
    summit_x = W * 0.395
    # the fall line runs away from the summit: gullies and ribs lean outward
    lean = np.clip((xx - summit_x) / (W * 0.35), -1.2, 1.2)
    u = xx - lean * (yy - top_art * 0.0) * 0.55
    ribs = _fbm(u / 34.0, yy / 70.0, 31, 3)
    fine = _fbm(u / 7.0, yy / 40.0, 32, 2)
    # faces: lit on the west (left) of each rib's crest, shaded on its east
    grad = _noise2((u + 1.5) / 34.0, yy / 70.0, 31) - _noise2((u - 1.5) / 34.0, yy / 70.0, 31)
    lam = 0.66 - grad * 3.4 + (fine - 0.5) * 0.26
    # sheets of granite peeling off parallel to the slope: thin joints
    sheet = np.abs(((depth * 7.0 + _noise2(xx / 40.0, yy / 40.0, 33) * 0.8) % 1.0) - 0.5) < 0.035
    lam -= np.where(sheet & (_noise2(xx / 18.0, yy / 9.0, 34) > 0.45), 0.14, 0)
    # the big faces: the steep west face catches the morning, the long east
    # ridge's flank is a shade darker
    lam += np.where(xx < summit_x, 0.04, -0.06 * np.clip((xx - summit_x) / (W * 0.3), 0, 1))
    # ledges: short shelves lit on top, shaded under
    lrow = (yy + (_hash(1, 2) * 9) + _noise2(xx / 30.0, yy / 30.0, 41) * 10).astype(int)
    ledge_on = _noise2(xx / 14.0, (lrow // 11).astype(np.float64), 42) > 0.62
    lam += np.where(ledge_on & (lrow % 11 == 0), 0.16, 0) - np.where(ledge_on & (lrow % 11 == 1), 0.2, 0)
    # lower down the face breaks into blocks and talus
    lam -= depth * 0.12
    lam += (_noise2(xx / 2.0, yy / 2.0, 43) - 0.5) * 0.08
    # the talus apron at the foot: blocks lit on their upper left
    apron = depth > 0.86 - _noise1(np.arange(W) / 9.0, 7)[None, :] * 0.08
    blk = _noise2(xx / 3.5, yy / 2.5, 44)
    lam = np.where(apron, 0.35 + (blk > 0.5) * 0.3 + (_noise2((xx - 1) / 3.5, (yy - 1) / 2.5, 44) - blk) * 1.5, lam)
    idx = np.clip(np.rint(lam * (len(ROCK) - 1)), 0, len(ROCK) - 1).astype(int)
    rock_rgb = np.array(ROCK, np.uint8)[idx]
    # black water streaks down the steeper, shaded faces; a little oxide
    streak = (_noise2(xx / 2.2, yy / 26.0, 51) > 0.8) & (lam < 0.55) & (depth > 0.08)
    oxide = (_noise2(xx / 5.0, yy / 9.0, 52) > 0.8) & (lam > 0.6) & (depth > 0.2)
    rock_rgb = np.where(streak[..., None], (rock_rgb * 0.55 + np.array(STAIN) * 0.45).astype(np.uint8), rock_rgb)
    rock_rgb = np.where(oxide[..., None], (rock_rgb * 0.8 + np.array(OXIDE) * 0.2).astype(np.uint8), rock_rgb)
    # snow lying in the chutes high on the face, into July
    gully = ribs < 0.36
    snow = gully & (depth > 0.05) & (depth < 0.42) & (_noise2(xx / 9.0, yy / 6.0, 61) > 0.42)
    snow_i = np.where(lam > 0.55, 0, 1)
    edge = snow & ~np.roll(snow, -1, axis=0)
    rock_rgb = np.where(snow[..., None], np.array(SNOW, np.uint8)[snow_i], rock_rgb)
    rock_rgb = np.where(edge[..., None], np.array(SNOW[2], np.uint8), rock_rgb)
    for k in range(3):
        rgb[..., k] = np.where(rock, rock_rgb[..., k], rgb[..., k])
    alpha[rock] = 255
    _trees(rgb, rock, top, foot, W)
    # a dark rim along the skyline, as every sprite has
    crest = rock & ~np.roll(rock, 1, axis=0)
    rgb[crest] = (0x7E, 0x82, 0x8E)
    # nothing below the rock where the map itself is: transparent
    alpha[(yy >= top_art) & ~rock] = 0
    a = np.dstack([rgb, alpha])
    return Image.fromarray(a.repeat(2, 0).repeat(2, 1), "RGBA"), np.dstack([rgb, alpha])


def _trees(rgb: np.ndarray, rock: np.ndarray, top: np.ndarray, foot: np.ndarray, W: int) -> None:
    """Whitebark pines and hemlocks on the lower ledges, thickening into the
    dark band of forest along the far shore. They stand in groves (a noise
    field decides where), not evenly: tall hemlock cones low down, ragged
    whitebark spires on the ledges, and krummholz, low wind-shaped mats,
    creeping up the lower ledges. Each is lit on its left, drawn
    back to front."""
    rng = np.random.default_rng(1938)
    pal = np.array(TREES, np.uint8)
    grove = _noise1(np.arange(W) / 26.0, 71) * 0.7 + _noise1(np.arange(W) / 7.0, 72) * 0.3
    spots = []
    for _ in range(int(W * 1.1)):
        x = int(rng.integers(0, W))
        span = foot[x] - top[x]
        if span < 12:
            continue
        # most trees low down; the lowest ledges
        d = 0.84 - rng.random() ** 2.2 * 0.84
        if d < 0.6:
            continue
        # groves: thin out between them, packed inside
        if rng.random() > max(0.0, (grove[x] - 0.36) * 3.4):
            continue
        y = int(top[x] + d * span)
        spots.append((y, x, d, rng.random()))
    spots.sort()
    for y, x, d, r in spots:
        # high up and out on the ledges: krummholz mats; low: real trees
        if d < 0.76 and r < 0.8:
            kind = "mat"
        elif r < 0.3:
            kind = "spire"
        else:
            kind = "cone"
        if kind == "mat":
            w2 = int(4 + r * 6)
            h = int(2 + r * 3)
            rows = [(k, int(w2 * (1.0 - ((k + 0.5) / h - 1.0) ** 2 * 0.0) * (0.55 + 0.45 * (k + 1) / h))) for k in range(h)]
        else:
            h = int(5 + d * 9 + r * 6) + (4 if kind == "spire" else 0)
            slope = 0.26 if kind == "spire" else 0.4
            rows = [(k, int(k * slope + 0.5)) for k in range(h)]
        for k, half in rows:
            yy = y - h + k + (1 if kind == "mat" else 0)
            if yy < 0 or yy >= rgb.shape[0]:
                continue
            for dx in range(-half, half + 1):
                xx = x + dx
                if 0 <= xx < W and rock[yy, xx]:
                    c = 3 if dx < 0 and k % 3 != 2 else (2 if dx <= 0 else 1)
                    if k % 3 == 2 and abs(dx) == half:
                        c = 0
                    if kind == "mat":
                        c = 2 if (dx + k) % 3 == 0 else (3 if dx < 0 else 1)
                    if d > 0.85:
                        c = max(0, c - 1)
                    rgb[yy, xx] = pal[c]
        if kind != "mat" and 0 <= y < rgb.shape[0]:
            rgb[y, x] = (0x3A, 0x2A, 0x24)


def water_mask() -> np.ndarray:
    """The lake as painted on May Lake's ground (the same test as
    tools/perf/water_cells.py), at the art's 16px scale, kept to the water
    the builder's lake tiles cover (not the pond in the meadow)."""
    shape = json.load(open(SHAPE))
    tile = shape["tile"] // 2
    w, h = shape["w"], shape["h"]
    lake = np.array([[c == "1" for c in row] for row in shape["lake"]], bool)
    tiles = lake.repeat(tile, 0).repeat(tile, 1)[:h * tile, :w * tile]
    # a tile's worth of slack round the tiles: the painted shore wanders
    near = tiles.copy()
    for _ in range(tile):
        grown = near.copy()
        grown[1:] |= near[:-1]
        grown[:-1] |= near[1:]
        grown[:, 1:] |= near[:, :-1]
        grown[:, :-1] |= near[:, 1:]
        near = grown
    im = np.asarray(Image.open(GROUND).convert("RGBA"), dtype=np.float32) / 255.0
    r, g, b, a = im[..., 0], im[..., 1], im[..., 2], im[..., 3]
    w1 = np.clip((b - g) * 10.0, 0.0, 1.0) * (g >= r)
    ratio = b / np.maximum(g, 0.001)
    w2 = np.clip((ratio - 0.8) * 8.0, 0.0, 1.0) * (g >= r + 0.06) * (b >= r + 0.04)
    wet = (a > 0.5) & (np.maximum(w1, w2) > 0.5)
    H2, W2 = wet.shape[0] // 2, wet.shape[1] // 2
    half = wet[:H2 * 2, :W2 * 2].reshape(H2, 2, W2, 2).all(axis=(1, 3))
    H, W = min(H2, near.shape[0]), min(W2, near.shape[1])
    return half[:H, :W] & near[:H, :W]


def _inland(mask: np.ndarray, steps: int) -> np.ndarray:
    """How many pixels (up to [param steps]) each water pixel lies from the shore."""
    depth = np.zeros(mask.shape, np.int32)
    cur = mask.copy()
    for i in range(steps):
        depth += cur
        shrunk = cur.copy()
        shrunk[1:] &= cur[:-1]
        shrunk[:-1] &= cur[1:]
        shrunk[:, 1:] &= cur[:, :-1]
        shrunk[:, :-1] &= cur[:, 1:]
        cur = shrunk
    return depth


def reflection(art: np.ndarray) -> Image.Image:
    """Hoffmann upside down in the lake: the picture flipped about the far
    shore, squashed (the lake is seen from above, not level), darker and
    bluer, broken by ripple lines, and cut to the water as painted, its edge
    fading out a few pixels from the shore (cut to the lake's tiles, it had
    stepped, hard-edged blocks)."""
    mask = water_mask()
    H, W = mask.shape
    edge = _inland(mask, EDGE_FADE)
    out = np.zeros((H, W, 4), np.uint8)
    src = art
    # each water column's far shore: the first water row from the top,
    # smoothed along the shore so the mirror doesn't jump column to column
    raw = np.full(W, -1)
    for x in range(W):
        rows = np.nonzero(mask[:, x])[0]
        if rows.size:
            raw[x] = rows[0]
    shore = raw.copy()
    for x in range(W):
        if raw[x] < 0:
            continue
        near = raw[max(0, x - SHORE_SMOOTH):x + SHORE_SMOOTH + 1]
        shore[x] = int(np.median(near[near >= 0]))
    # mirrored about the mountain's foot in each column
    base = np.zeros(W, int)
    for x in range(min(W, src.shape[1])):
        rows = np.nonzero(src[:, x, 3])[0]
        base[x] = rows.max() if rows.size else 0
    squash = 0.42
    water = np.array((0x2A, 0x5A, 0x78), np.float64)
    for x in range(min(W, src.shape[1])):
        if shore[x] < 0:
            continue
        for y in range(raw[x], H):
            if not mask[y, x]:
                continue
            # mirrored about the shore line: distance below the shore maps to
            # height above the mountain's foot
            dist = max(0, y - shore[x]) / squash
            sy = int(base[x] - dist)
            # ripples: every few rows the image slips sideways
            sx = x + int(round(math.sin(y * 0.9) * (1 + dist / 200.0)))
            if sy < 0 or sy >= src.shape[0] or sx < 0 or sx >= src.shape[1] or src[sy, sx, 3] == 0:
                continue
            c = src[sy, sx, :3].astype(np.float64)
            c = c * 0.62 + water * 0.38
            fade = max(0.0, 1.0 - dist / 520.0)
            a = 150 * fade * edge[y, x] / EDGE_FADE
            if (y + (x // 7)) % 5 == 0:
                a *= 0.45  # a ripple line
            out[y, x, :3] = c.astype(np.uint8)
            out[y, x, 3] = int(a)
    ys, xs = np.nonzero(out[..., 3])
    x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    out = out[y0:y1, x0:x1]
    return Image.fromarray(out.repeat(2, 0).repeat(2, 1), "RGBA"), (int(x0) * 2, int(y0) * 2)


SCENE_TEXT = """[gd_scene format=3]

[ext_resource type="Texture2D" path="res://assets/sprites/may_lake/backdrop/hoffmann.png" id="1_hoff"]
[ext_resource type="Texture2D" path="res://assets/sprites/may_lake/backdrop/hoffmann_reflection.png" id="2_refl"]
[ext_resource type="Shader" path="res://assets/shaders/backdrop_unlit.gdshader" id="3_unlit"]
[ext_resource type="Script" path="res://scripts/world/landmark_view.gd" id="4_view"]

[sub_resource type="ShaderMaterial" id="ShaderMaterial_unlit"]
shader = ExtResource("3_unlit")

[node name="MayLakeHoffmann" type="Node2D"]

[node name="MountHoffmann" type="Sprite2D" parent="."]
z_index = -8
position = Vector2(0, -{top})
texture = ExtResource("1_hoff")
centered = false
material = SubResource("ShaderMaterial_unlit")

[node name="HoffmannReflection" type="Sprite2D" parent="."]
z_index = -8
position = Vector2({rx}, {ry})
texture = ExtResource("2_refl")
centered = false
material = SubResource("ShaderMaterial_unlit")

[node name="HoffmannView" type="Node2D" parent="."]
script = ExtResource("4_view")
area = Rect2(0, 120, 3000, 1100)
top = -{view_top}.0
feather = 280.0
landmark = "mount_hoffmann"
"""


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    im, art = paint()
    path = os.path.join(OUT, "hoffmann.png")
    im.save(path, optimize=True)
    print("painted", os.path.relpath(path, ROOT), im.size)
    ref, at = reflection(art)
    path = os.path.join(OUT, "hoffmann_reflection.png")
    ref.save(path, optimize=True)
    print("painted", os.path.relpath(path, ROOT), ref.size, "at", at)
    open(SCENE, "w").write(SCENE_TEXT.format(top=TOP_PX, rx=at[0], ry=at[1], view_top=TOP_PX + 10))
    print("wrote", os.path.relpath(SCENE, ROOT))


if __name__ == "__main__":
    main()
