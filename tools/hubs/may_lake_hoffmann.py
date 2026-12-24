#!/usr/bin/env python3
"""What hangs round Mount Hoffmann as it rises over May Lake from the High
Sierra Camp on the east shore: the sky and the low forested ridge behind it,
where its foot meets the ground, and the scene it hangs in.

The mountain itself is modelled and lit in Blender, from the USGS's lidar
heights (tools/blender/bake_backdrops.py, which takes the rest from here): a
great pale massif rising straight out of the far shore, a blunt horn a little
left of centre with a smaller knob beside it, chutes where snow lies into
July, and a dark band of mountain hemlock and whitebark along the water.

  assets/sprites/may_lake/backdrop/hoffmann.png  the mountain and the sky above
      May Lake's map (scenes/world/may_lake_hoffmann.tscn), and its winter one
  assets/sprites/valley/may_lake_wall.png  just the mountain, which the lake
      mirrors (the ground shader's reflected_wall: SeasonalDressing.BASINS)

The sprite hangs from y = -TOP_PX (region pixels) and reaches down over the
cliff rows tools/hubs/build_may_lake.gd laid along the top of the map
(tools/hubs/may_lake_shape.json, written by the builder).

    python3 tools/hubs/may_lake_hoffmann.py            # the scene
    python tools/blender/bake_backdrops.py hoffmann    # the pictures
"""
from __future__ import annotations

import json
import os

import numpy as np
from scipy import ndimage

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
WALL = os.path.join(ROOT, "assets", "sprites", "valley", "may_lake_wall.png")
SCENE = os.path.join(ROOT, "scenes", "world", "may_lake_hoffmann.tscn")
SHAPE = os.path.join(ROOT, "tools", "hubs", "may_lake_shape.json")
# the part of the picture May Lake mirrors: the massif, its sky and its foot
MIRRORED = (100, 0, 2100, 430)

TOP_PX = 180  # region pixels the picture reaches above the map
# Tenaya Lake's map lies above this one from column 99 (the seam): the sky
# stops short of it.
SKY_COLS = 99

# the sky's bands, top down: blues OutdoorSky knows and repaints by the hour
SKY_BANDS = [(86, 147, 188), (93, 156, 198), (107, 165, 204), (120, 173, 209), (131, 182, 211)]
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


def _conifer(rgb: np.ndarray, x: int, base: int, tall: int, half: int, cols) -> None:
    """One fir or lodgepole: tiers of boughs, lit on the left, to a sharp tip."""
    dark, body, lit, tip = cols
    H, W = rgb.shape[:2]
    top = base - tall
    tier = max(3, tall // 6)
    for y in range(max(0, top), H):
        k = y - top
        t = min(1.0, k / max(tall, 1))
        r = int(round(half * t * (0.55 + 0.45 * ((k % tier) + 1) / tier)))
        x0, x1 = max(0, x - r), min(W, x + r + 1)
        if x0 >= x1:
            continue
        rgb[y, x0:x1] = body
        rgb[y, x0:max(x0, min(x1, x - r // 3))] = lit
        rgb[y, max(x0, min(x1, x + (r + 1) // 2)):x1] = dark
        if k % tier == 0 and r > 1:
            rgb[y, x0:x1] = dark
        elif k % tier == tier - 1 and r > 1:
            rgb[y, x0] = tip
    if 0 <= top < H and 0 <= x < W:
        rgb[top, x] = tip


def behind() -> tuple[np.ndarray, np.ndarray]:
    """The sky and the far ridge at full size, and the row the mountain meets
    the ground in every column."""
    shape = json.load(open(SHAPE))
    tile = shape["tile"]
    W = SKY_COLS * tile
    cliff = np.array(shape["cliff_rows"][:SKY_COLS], np.float64)
    foot = TOP_PX + cliff.repeat(tile)[:W] * tile  # where the rock meets the ground, per column
    # cover every cliff tile
    foot = ndimage.maximum_filter1d(foot, 41) + 8 + _noise1(np.arange(W) / 8.0, 5) * 10
    H = int(foot.max()) + 16
    yy = np.mgrid[0:H, 0:W][0]

    # the sky above the map: clean bands, high blue to the pale horizon
    bands = len(SKY_BANDS)
    wave = (_noise1(np.arange(W) / 90.0, 1) - 0.5) * 9.0
    t = np.clip(((yy + wave[None, :]) / (TOP_PX * 1.05) * (bands - 1)).astype(int), 0, bands - 1)
    t[0] = 0
    sky_cols = np.array(SKY_BANDS, np.uint8)
    rgb = sky_cols[t]
    sky = yy < TOP_PX
    alpha = np.where(sky, 255, 0).astype(np.uint8)

    # a low forested ridge far behind the mountain
    ridge = TOP_PX - 44 - (_noise1(np.arange(W) / 120.0, 21) - 0.5) * 48 - (_noise1(np.arange(W) / 26.0, 22) - 0.5) * 12
    rgb[(yy >= ridge[None, :]) & sky] = FAR_RIDGE[0]
    rng = np.random.default_rng(23)
    x = 0
    while x < W:
        for row in range(3):
            _conifer(rgb, x + row * 3, int(ridge[x]) + 8 + row * 14 + int(rng.integers(-3, 4)), int(rng.integers(8, 16)),
                     int(rng.integers(2, 4)), (FAR_RIDGE[0], FAR_RIDGE[1], FAR_RIDGE[2], FAR_RIDGE[2]))
        x += int(rng.integers(4, 9))
    rgb[~sky] = 0
    return np.dstack([rgb, alpha]), foot


SCENE_TEXT = """[gd_scene format=3]

[ext_resource type="Texture2D" path="res://assets/sprites/may_lake/backdrop/hoffmann.png" id="1_hoff"]
[ext_resource type="Shader" path="res://assets/shaders/backdrop_unlit.gdshader" id="3_unlit"]
[ext_resource type="Script" path="res://scripts/world/landmark_view.gd" id="4_view"]
[ext_resource type="Script" path="res://scripts/world/seasonal_backdrop.gd" id="5_season"]

[sub_resource type="ShaderMaterial" id="ShaderMaterial_unlit"]
shader = ExtResource("3_unlit")

[node name="MayLakeHoffmann" type="Node2D"]

[node name="MountHoffmann" type="Sprite2D" parent="." groups=["hung_painting"]]
z_index = -8
position = Vector2(0, -{top})
texture = ExtResource("1_hoff")
centered = false
material = SubResource("ShaderMaterial_unlit")
script = ExtResource("5_season")
summer = "res://assets/sprites/may_lake/backdrop/hoffmann.png"
thaw = "res://assets/sprites/may_lake/backdrop/hoffmann_thaw.png"
winter = "res://assets/sprites/may_lake/backdrop/hoffmann_winter.png"
snow_of = "may_lake"

[node name="HoffmannView" type="Node2D" parent="."]
script = ExtResource("4_view")
area = Rect2(0, 120, 3000, 1100)
top = -{view_top}.0
feather = 280.0
landmark = "mount_hoffmann"
"""


def main() -> None:
    open(SCENE, "w").write(SCENE_TEXT.format(top=TOP_PX, view_top=TOP_PX + 10))
    print("wrote", os.path.relpath(SCENE, ROOT))


if __name__ == "__main__":
    main()
