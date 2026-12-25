#!/usr/bin/env python3
"""Paints the twelve little pictures on the River Card (scripts/raft/river_card.gd):
the three views from the river, made small from their own paintings, and nine
scenes put together from the raft trip's own sprites on its own water.

  python3 tools/raft/card_art.py           # assets/sprites/raft/card.png
  python3 tools/raft/card_art.py look.png  # and a big copy to check

One picture is W x H, six to a row, in RiverCard.SPOTS' order. Run it again
after any of those sprites change.
"""
from __future__ import annotations

import os
import random
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SPRITES = os.path.join(ROOT, "assets", "sprites")
OUT = os.path.join(SPRITES, "raft", "card.png")
sys.path.insert(0, os.path.join(ROOT, "tools", "vistas"))
import look  # noqa: E402

W, H = 72, 46
INK = (42, 28, 38, 255)
WATER = [(34, 92, 108), (44, 112, 124), (58, 134, 142), (86, 162, 164), (150, 206, 200)]
SAND = [(168, 134, 88), (198, 164, 112), (222, 192, 140), (240, 216, 168)]
GRASS = [(58, 92, 50), (82, 120, 58), (112, 150, 70), (150, 180, 88)]
FOAM = (236, 248, 244, 255)


def sprite(*path) -> Image.Image:
    return Image.open(os.path.join(SPRITES, *path)).convert("RGBA")


def cell(sheet: Image.Image, col: int, row: int, w: int, h: int) -> Image.Image:
    return sheet.crop((col * w, row * h, (col + 1) * w, (row + 1) * h))


def view(vid: str, box, hour: float) -> Image.Image:
    """A view's painting under the light at [hour], cut to [box] (shares of it) and made small."""
    w, h = look.view_size(vid)
    px = (int(box[0] * w), int(box[1] * h), int(box[2] * w), int(box[3] * h))
    lit = look.compose(look.open_view(vid, px), hour, 1, haze_km=60.0, cover=0.2, dither=0.0)
    if lit.dtype != np.uint8:
        lit = (np.clip(lit, 0, 1) * 255).astype(np.uint8)
    im = Image.fromarray(lit[..., :3]).resize((W, H), Image.BOX)
    a = np.asarray(im).astype(np.float32)
    a = np.clip((a - a.mean()) * 1.16 + a.mean() + 4, 0, 255).astype(np.uint8)
    out = Image.fromarray(a).quantize(26, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGBA")
    # the falls' white water (view/water.webp, red)
    falls = Image.open(os.path.join(look.VISTAS, vid, "water.webp")).convert("RGB").getchannel("R").crop(px)
    white = np.asarray(falls.resize((W, H), Image.BOX)).astype(np.float32) / 255
    for y, x in zip(*np.nonzero(white > 0.07)):
        out.putpixel((int(x), int(y)), FOAM if white[y, x] > 0.13 else (206, 222, 228, 255))
    return out


def water(seed: int, light=1) -> Image.Image:
    rng = random.Random(seed)
    im = Image.new("RGBA", (W, H), WATER[light] + (255,))
    for _ in range(70):
        x, y, n = rng.randrange(-6, W), rng.randrange(H), rng.randrange(3, 13)
        tone = WATER[max(light - 1, 0)] if rng.random() < 0.45 else WATER[light + 1]
        for i in range(n):
            if 0 <= x + i < W:
                im.putpixel((x + i, y), tone + (255,))
    for _ in range(9):
        x, y = rng.randrange(W - 4), rng.randrange(H)
        for i in range(rng.randrange(2, 5)):
            im.putpixel((min(x + i, W - 1), y), WATER[light + 2] + (255,))
    return im


def bank(im: Image.Image, edge, ramp, seed: int, up=True) -> None:
    """Fills above (or below) the line edge(x) with ground, foam along it."""
    rng = random.Random(seed)
    for x in range(W):
        e = int(round(edge(x)))
        ys = range(0, e) if up else range(e, H)
        for y in ys:
            if 0 <= y < H:
                t = rng.random()
                im.putpixel((x, y), ramp[1 if t < 0.16 else (3 if t > 0.93 else 2)] + (255,))
        for k, tone in ((0, ramp[0] + (255,)), (1, FOAM if x % 5 < 3 else WATER[3] + (255,))):
            y = e - 1 + k if up else e - k
            if 0 <= y < H:
                im.putpixel((x, y), tone)


def put(im: Image.Image, art: Image.Image, x: int, y: int, flip=False, size=1.0) -> None:
    box = art.getbbox()
    art = art.crop(box)
    if flip:
        art = art.transpose(Image.FLIP_LEFT_RIGHT)
    if size != 1.0:
        art = art.resize((int(art.width * size), int(art.height * size)), Image.NEAREST)
    layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
    layer.paste(art, (x, y))
    im.alpha_composite(layer)


def shrink(art: Image.Image, size: float) -> Image.Image:
    """Smaller, and still pixel art: averaged down, its edge clean and inked again."""
    art = art.crop(art.getbbox())
    a = np.asarray(art).astype(np.float32)
    a[..., :3] *= a[..., 3:] / 255
    w, h = max(int(art.width * size), 1), max(int(art.height * size), 1)
    small = np.stack([np.asarray(Image.fromarray(a[..., k]).resize((w, h), Image.BOX)) for k in range(4)], -1)
    solid = small[..., 3] > 120
    rgb = np.clip(small[..., :3] / np.maximum(small[..., 3:] / 255, 1e-3), 0, 255).astype(np.uint8)
    flat = np.asarray(Image.fromarray(rgb).quantize(20, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB"))
    out = np.zeros((h + 2, w + 2, 4), np.uint8)
    out[1:-1, 1:-1][solid] = np.concatenate([flat, np.full((h, w, 1), 255, np.uint8)], -1)[solid]
    full = out[..., 3] > 0
    near = np.zeros_like(full)
    near[1:] |= full[:-1]; near[:-1] |= full[1:]; near[:, 1:] |= full[:, :-1]; near[:, :-1] |= full[:, 1:]
    out[near & ~full] = INK
    return Image.fromarray(out)


def raft(step: int) -> Image.Image:
    back, front = sprite("raft", "raft_back.png"), sprite("raft", "raft_front.png")
    out = cell(back, step % 8, step // 8, 112, 96)
    out.alpha_composite(cell(front, step % 8, step // 8, 112, 96))
    return out


def rings(im: Image.Image, cx: int, cy: int, sizes) -> None:
    for a, b in sizes:
        for i in range(120):
            t = i / 120 * 2 * np.pi
            x, y = int(round(cx + np.cos(t) * a)), int(round(cy + np.sin(t) * b))
            if 0 <= x < W and 0 <= y < H and i % 9 < 6:
                im.putpixel((x, y), WATER[4] + (255,))


def main():
    life = sprite("raft", "river_life.png")
    wild = sprite("wildlife.png")
    fish = sprite("critters.png")
    def bird(row, col): return cell(wild, col, row, 48, 32)
    pictures = [
        view("raft_half_dome", (0.31, 0.38, 0.77, 0.87), 17.4),
        view("raft_yosemite_falls", (0.27, 0.34, 0.73, 0.77), 10.5),
        view("raft_sentinel_rock", (0.30, 0.24, 0.70, 0.535), 14.5),
    ]
    # a beach: the raft nosed up on it
    im = water(1)
    bank(im, lambda x: 27 + np.sin(x * 0.09) * 2.5, SAND, 2, up=False)
    put(im, shrink(raft(5), 0.62), 16, 2)
    pictures.append(im)
    # a swim: someone's head and arms, rings going out
    im = water(3, 2)
    rings(im, 37, 26, ((14, 6), (23, 10), (33, 14)))
    greg = sprite("raft", "crew", "raft_opal.png")
    head = cell(greg, 7, 0, 68, 76)
    box = head.getbbox()
    head = head.crop((box[0], box[1], box[2], box[1] + 25))
    put(im, head, 37 - head.width // 2, 3)
    for x in range(20, 54):
        if x % 6 < 4:
            im.putpixel((x, 27 + (x // 6) % 2), FOAM)
    pictures.append(im)
    # the mergansers
    im = water(5)
    put(im, cell(life, 0, 0, 48, 32), 5, 11, flip=True)
    for i, (x, y) in enumerate(((36, 24), (47, 28), (58, 25))):
        put(im, cell(life, i % 2, 1, 48, 32), x, y - 4, flip=True)
    pictures.append(im)
    # the heron
    im = water(7)
    bank(im, lambda x: 12 + np.sin(x * 0.11 + 1) * 2.5, GRASS, 8)
    put(im, bird(47, 0), 20, 8)
    rings(im, 34, 39, ((9, 2), (15, 4)))
    pictures.append(im)
    # the kingfisher
    im = water(9)
    bank(im, lambda x: 7 + np.sin(x * 0.1) * 2, GRASS, 10)
    put(im, cell(life, 0, 3, 48, 32), 34, 16)
    put(im, bird(39, 0), 22, 1, flip=True)
    pictures.append(im)
    # trout
    im = water(11, 0)
    for x, y in ((6, 4), (34, 9), (14, 20), (44, 26), (22, 32)):
        put(im, cell(fish, (x // 7) % 4, 21, 24, 24), x, y)
    pictures.append(im)
    # the hat
    im = water(13)
    rings(im, 36, 28, ((18, 6), (27, 10)))
    put(im, cell(life, 0, 2, 48, 32), 23, 20)
    pictures.append(im)
    # nothing hit: the raft going between two rocks
    im = water(15, 2)
    put(im, shrink(sprite("ahwahnee", "rock_granite_a.png"), 0.6), 44, -4)
    put(im, shrink(raft(17), 0.6), 9, 11)
    put(im, shrink(sprite("ahwahnee", "rock_granite_c.png"), 0.6), 4, 33)
    pictures.append(im)
    # Sentinel Beach: the board
    im = water(17)
    bank(im, lambda x: 30 + np.sin(x * 0.08 + 2) * 2, SAND, 18, up=False)
    put(im, shrink(sprite("raft", "landing.png"), 0.7), 13, 1)
    pictures.append(im)
    out = Image.new("RGBA", (W * 6, H * 2), (0, 0, 0, 0))
    for i, picture in enumerate(pictures):
        out.paste(picture.crop((0, 0, W, H)), (i % 6 * W, i // 6 * H))
    out.save(OUT)
    if len(sys.argv) > 1:
        out.resize((out.width * 4, out.height * 4), Image.NEAREST).save(sys.argv[1])


if __name__ == "__main__":
    main()
