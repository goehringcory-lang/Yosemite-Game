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
(tools/hubs/may_lake_shape.json, written by the builder). Painted at full
size from the USGS's lidar heights.

    python3 tools/hubs/may_lake_hoffmann.py
"""
from __future__ import annotations

import json
import math
import os

import sys

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "art32", "walls32"))
import calm  # noqa: E402
import massif  # noqa: E402
from tuolumne_skyline import _conifer  # noqa: E402

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "sprites", "may_lake", "backdrop")
SCENE = os.path.join(ROOT, "scenes", "world", "may_lake_hoffmann.tscn")
SHAPE = os.path.join(ROOT, "tools", "hubs", "may_lake_shape.json")
GROUND = os.path.join(ROOT, "assets", "sprites", "ahwahnee", "ground_may_lake.png")
# the reflection fades out over this many pixels from the shore
EDGE_FADE = 8
# the far shore is smoothed over this many columns each side
SHORE_SMOOTH = 20

TOP_PX = 180  # region pixels the picture reaches above the map
# Tenaya Lake's map lies above this one from column 99 (the seam): the sky
# stops short of it.
SKY_COLS = 99

# the blues assets/shaders/outdoor_sky.gdshader knows as sky, high to low
SKY_BLUES = [(86, 147, 188), (93, 156, 198), (98, 156, 195), (103, 162, 199), (107, 165, 204), (112, 165, 200),
             (120, 173, 209), (124, 173, 205), (131, 182, 211), (135, 182, 208), (140, 188, 210), (159, 200, 214)]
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


def paint() -> tuple[Image.Image, np.ndarray]:
    """The sky and the mountain at full size, the mountain from the USGS's
    lidar heights as May Lake sees it (tools/art32/walls32/massif.py)."""
    shape = json.load(open(SHAPE))
    tile = shape["tile"]
    W = SKY_COLS * tile
    cliff = np.array(shape["cliff_rows"][:SKY_COLS], np.float64)
    foot = TOP_PX + cliff.repeat(tile)[:W] * tile  # where the rock meets the ground, per column
    # cover every cliff tile
    foot = ndimage.maximum_filter1d(foot, 41) + 8 + _noise1(np.arange(W) / 8.0, 5) * 10
    H = int(foot.max()) + 16
    yy, xx = np.mgrid[0:H, 0:W]

    # the sky above the map: clean bands, high blue to the pale horizon
    bands = 12
    wave = (_noise1(np.arange(W) / 90.0, 1) - 0.5) * 9.0
    t = np.clip(((yy + wave[None, :]) / (TOP_PX * 1.05) * (bands - 1)).astype(int), 0, bands - 1)
    t[0] = 0
    sky_cols = np.array(SKY_BLUES[:bands], np.uint8)
    rgb = sky_cols[t]
    sky = yy < TOP_PX
    alpha = np.where(sky, 255, 0).astype(np.uint8)

    # a low forested ridge far behind the mountain
    ridge = TOP_PX - 44 - (_noise1(np.arange(W) / 120.0, 21) - 0.5) * 48 - (_noise1(np.arange(W) / 26.0, 22) - 0.5) * 12
    behind = (yy >= ridge[None, :]) & sky
    rgb[behind] = FAR_RIDGE[0]
    rng = np.random.default_rng(23)
    x = 0
    while x < W:
        for row in range(3):
            _conifer(rgb, x + row * 3, int(ridge[x]) + 8 + row * 14 + int(rng.integers(-3, 4)), int(rng.integers(8, 16)),
                     int(rng.integers(2, 4)), (FAR_RIDGE[0], FAR_RIDGE[1], FAR_RIDGE[2], FAR_RIDGE[2]))
        x += int(rng.integers(4, 9))
    rgb[~sky] = 0

    pk = massif.Peak("may_lake/backdrop/hoffmann", "", "", (37.8468, -119.5095), 275, 2300, 2830,
                     dist=2200, reach=700, apron=700, shift=250, snow=0.35, trees=0.8, flank=0.03, seed=30)
    v, ex, _foot, _dm = massif.view_of(pk, W, H)
    base = float(np.median(foot))
    line = massif.outline_of(pk, v, np.full(W, float(H), np.float32), H - 10.0)
    ys = yy.astype(np.float32)
    keep = (ys >= line[None, :]) & (ys <= foot[None, :])
    lit = calm.relief(v, ex, keep)
    img = calm.rock(lit, keep, pk.rock, pk.seed)
    steep = keep & (v.slope > 50)
    calm.stains(img, steep, 0.7, pk.seed)
    calm.joints(img, lit, steep, 0.8, pk.seed)
    calm.snow(img, lit, v, keep, pk.snow, pk.seed)
    calm.edges(img, lit, v, keep)
    calm.foot(img, keep, foot.astype(np.float32) - 4, pk.rock, pk.seed, height=260.0)
    # the dark band of hemlock and whitebark along the water
    up = foot[None, :] - yy
    woods = keep & (up < 14 + 46 * calm.fold(W, H, 70, 200, 71) ** 2)
    woods |= keep & (v.slope < 34) & (calm.fold(W, H, 30, 18, 72) > 0.62) & (up < 120)
    calm.trees(img, lit, calm.tidy(woods, 90), keep, pk.width / W, ex, 1.0, base, pk.seed)
    out = img.out()
    solid = out[..., 3] > 0
    rgb[solid] = out[..., :3][solid]
    alpha[solid] = 255
    a = np.dstack([rgb, alpha])
    return Image.fromarray(a, "RGBA"), a


def water_mask() -> np.ndarray:
    """The lake as painted on May Lake's ground (the same test as
    tools/perf/water_cells.py), at the art's 16px scale, kept to the water
    the builder's lake tiles cover (not the pond in the meadow)."""
    shape = json.load(open(SHAPE))
    tile = shape["tile"]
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
    H, W = min(wet.shape[0], near.shape[0]), min(wet.shape[1], near.shape[1])
    return wet[:H, :W] & near[:H, :W]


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
            sx = x + int(round(math.sin(y * 0.9) * (1 + dist / 400.0) * 1.5))
            if sy < 0 or sy >= src.shape[0] or sx < 0 or sx >= src.shape[1] or src[sy, sx, 3] == 0:
                continue
            c = src[sy, sx, :3].astype(np.float64)
            c = c * 0.62 + water * 0.38
            fade = max(0.0, 1.0 - dist / 1040.0)
            a = 150 * fade * edge[y, x] / EDGE_FADE
            if (y // 2 + (x // 14)) % 5 == 0:
                a *= 0.45  # a ripple line
            out[y, x, :3] = c.astype(np.uint8)
            out[y, x, 3] = int(a)
    ys, xs = np.nonzero(out[..., 3])
    x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    out = out[y0:y1, x0:x1]
    return Image.fromarray(out, "RGBA"), (int(x0), int(y0))


SCENE_TEXT = """[gd_scene format=3]

[ext_resource type="Texture2D" path="res://assets/sprites/may_lake/backdrop/hoffmann.png" id="1_hoff"]
[ext_resource type="Texture2D" path="res://assets/sprites/may_lake/backdrop/hoffmann_reflection.png" id="2_refl"]
[ext_resource type="Shader" path="res://assets/shaders/backdrop_unlit.gdshader" id="3_unlit"]
[ext_resource type="Script" path="res://scripts/world/landmark_view.gd" id="4_view"]

[sub_resource type="ShaderMaterial" id="ShaderMaterial_unlit"]
shader = ExtResource("3_unlit")

[node name="MayLakeHoffmann" type="Node2D"]

[node name="MountHoffmann" type="Sprite2D" parent="." groups=["hung_painting"]]
z_index = -8
position = Vector2(0, -{top})
texture = ExtResource("1_hoff")
centered = false
material = SubResource("ShaderMaterial_unlit")

[node name="HoffmannReflection" type="Sprite2D" parent="." groups=["hung_painting"]]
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
