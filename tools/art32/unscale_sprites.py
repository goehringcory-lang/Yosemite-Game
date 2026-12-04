#!/usr/bin/env python3
"""Gives every stretched or squashed sprite in the region scenes art of its own
size, so it can be drawn at scale 1.

A Sprite2D or AnimatedSprite2D drawn at a scale like (1, 0.55) shows its art
pixels at uneven sizes: some rows one screen pixel tall, some two ("mixels"),
next to art drawn at its true size. The hub builders (tools/hubs/build_*.gd)
fit a shared bridge or waterfall to a crossing that way. This bakes the art at
the size it is drawn at and sets the scale back to 1, so every art pixel in the
park is the same size:

- plank bridges keep their two ends and repeat or drop whole planks
  in between, so every plank stays as wide as it was drawn;
- everything else (waterfalls, a paved bridge) is resized nearest-neighbour, frame by frame,
  which keeps every pixel one art pixel and every colour one of the art's own.

The new pictures sit beside the old ones, named with their size
(footbridge_72x88.png, hetch_hetchy_fall_48x288_0.png). Safe to run again: a
sprite already at scale 1 is left alone. Run it after rebuilding a region
whose builder scales a sprite, then import (godot --headless --import).

    python3 tools/art32/unscale_sprites.py          # bake and rewrite scenes
    python3 tools/art32/unscale_sprites.py --check  # list scaled sprites, exit 1 if any
"""
from __future__ import annotations

import glob
import os
import random
import re
import string
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SCENES = "scenes/regions/*.tscn"
# Art whose length is made of repeating planks: rebuilt plank by plank. (A
# paved road bridge has a shadow across it, so it is resized instead: the
# asphalt's speckle hides the doubled rows.)
PLANKED = ("footbridge", "creek_bridge")


def res_to_path(res: str) -> str:
    return os.path.join(ROOT, res.replace("res://", ""))


def sized_name(res: str, w: int, h: int) -> str:
    head, ext = os.path.splitext(res)
    m = re.search(r"_\d+$", head)
    if m:
        return f"{head[:m.start()]}_{w}x{h}{m.group(0)}{ext}"
    return f"{head}_{w}x{h}{ext}"


def period(strip: np.ndarray) -> int:
    """The length of the repeating plank pattern along axis 0 of [param strip]."""
    n = strip.shape[0]
    a = strip.reshape(n, -1).astype(np.int32)
    best, best_p = None, max(4, n // 8)
    for p in range(4, max(5, n // 3)):
        d = np.abs(a[p:] - a[:-p]).mean()
        if best is None or d < best * 0.9:
            best, best_p = d, p
    return best_p


def rebuild_length(imgs: list[np.ndarray], length: int) -> list[np.ndarray]:
    """[param imgs] (a picture and its normal map) made [param length] long
    along axis 0: both ends kept, whole planks repeated or dropped between."""
    n = imgs[0].shape[0]
    p = period(imgs[0])
    if length <= 2 * p:
        p = max(1, length // 3)
    out = []
    for img in imgs:
        head, tail = img[:p], img[n - p:]
        middle = img[p:n - p]
        whole = max(p, (middle.shape[0] // p) * p)
        middle = middle[:whole]
        want = length - 2 * p
        reps = -(-want // middle.shape[0]) if want > 0 else 0
        filled = np.concatenate([middle] * max(reps, 1), axis=0)[:max(want, 0)]
        out.append(np.concatenate([head, filled, tail], axis=0))
    return out


def normal_of(res: str) -> str:
    """Where LitSprites looks for [param res]'s normal map."""
    return res.replace("res://assets/sprites/", "res://assets/normals/", 1)


def bake(res: str, sx: float, sy: float) -> str:
    """Writes [param res] at its size times ([param sx], [param sy]), and its
    normal map if it has one (so it is lit as before); returns the new path."""
    src = Image.open(res_to_path(res)).convert("RGBA")
    w = max(1, round(src.width * abs(sx)))
    h = max(1, round(src.height * abs(sy)))
    if (w, h) == src.size:
        return res
    out_res = sized_name(res, w, h)
    pictures = [src]
    if res.startswith("res://assets/sprites/") and os.path.exists(res_to_path(normal_of(res))):
        pictures.append(Image.open(res_to_path(normal_of(res))).convert("RGBA"))
    planked = any(k in os.path.basename(res) for k in PLANKED)
    if planked:
        arrays = [np.asarray(pic) for pic in pictures]
        if h != src.height:
            arrays = rebuild_length(arrays, h)
        if w != src.width:
            arrays = [a.transpose(1, 0, 2) for a in rebuild_length([a.transpose(1, 0, 2) for a in arrays], w)]
        baked = [Image.fromarray(np.ascontiguousarray(a), "RGBA") for a in arrays]
    else:
        baked = [pic.resize((w, h), Image.NEAREST) for pic in pictures]
    baked[0].save(res_to_path(out_res))
    if len(baked) > 1:
        baked[1].save(res_to_path(normal_of(out_res)))
    return out_res


def new_id(text: str, prefix: str) -> str:
    rnd = random.Random(prefix + str(len(text)))
    while True:
        i = prefix + "_" + "".join(rnd.choice(string.ascii_lowercase + string.digits) for _ in range(5))
        if f'id="{i}"' not in text:
            return i


def ext_id(text: str, res: str) -> tuple[str, str]:
    """The id of [param res]'s ext_resource in [param text], adding one if needed."""
    m = re.search(r'\[ext_resource type="Texture2D"[^\]]*path="%s"[^\]]*id="([^"]+)"\]' % re.escape(res), text)
    if m:
        return text, m.group(1)
    count = len(re.findall(r"^\[ext_resource ", text, re.M))
    i = new_id(text, str(count + 1))
    line = f'[ext_resource type="Texture2D" path="{res}" id="{i}"]\n'
    last = [m for m in re.finditer(r"^\[ext_resource [^\n]*\n", text, re.M)][-1]
    return text[:last.end()] + line + text[last.end():], i


def fix_scene(path: str, check: bool) -> list[str]:
    text = open(path).read()
    found = []
    names = [(m.group(1), m.group(2)) for m in re.finditer(r'^\[node name="([^"]+)" type="(Sprite2D|AnimatedSprite2D)"', text, re.M)]
    for name, kind in names:
        # found afresh each time: each fix adds resources above every node
        m = re.search(r'^\[node name="%s" type="%s"[^\n]*\n((?:(?!\n\[)[\s\S])*)' % (re.escape(name), kind), text, re.M)
        body = m.group(1)
        sc = re.search(r"^scale = Vector2\(([^,]+), ([^)]+)\)\n", body, re.M)
        if not sc:
            continue
        sx, sy = float(sc.group(1)), float(sc.group(2))
        if abs(sx) == 1.0 and abs(sy) == 1.0:
            continue
        found.append(f"{os.path.relpath(path, ROOT)} {name} scale ({sc.group(1)}, {sc.group(2)})")
        if check:
            continue
        flip = f"scale = Vector2({-1 if sx < 0 else 1}, {-1 if sy < 0 else 1})\n"
        new_body = body.replace(sc.group(0), "" if flip == "scale = Vector2(1, 1)\n" else flip)
        if kind == "Sprite2D":
            t = re.search(r'texture = ExtResource\("([^"]+)"\)', body)
            res = re.search(r'\[ext_resource[^\]]*path="([^"]+)"[^\]]*id="%s"\]' % re.escape(t.group(1)), text).group(1)
            out = bake(res, sx, sy)
            text2, i = ext_id(text, out)
            shift = len(text2) - len(text)
            new_body = new_body.replace(t.group(0), f'texture = ExtResource("{i}")')
            text = text2[:m.start(1) + shift] + new_body + text2[m.end(1) + shift:]
        else:
            f = re.search(r'sprite_frames = SubResource\("([^"]+)"\)', body)
            sub_id = f.group(1)
            sub = re.search(r'^\[sub_resource type="SpriteFrames" id="%s"\]\n((?:(?!\n\[)[\s\S])*)' % re.escape(sub_id), text, re.M)
            sub_body = sub.group(1)
            for t in sorted(set(re.findall(r'ExtResource\("([^"]+)"\)', sub_body))):
                res = re.search(r'\[ext_resource[^\]]*path="([^"]+)"[^\]]*id="%s"\]' % re.escape(t), text).group(1)
                out = bake(res, sx, sy)
                text, i = ext_id(text, out)
                sub_body = sub_body.replace(f'ExtResource("{t}")', f'ExtResource("{i}")')
            # a SpriteFrames of its own, so another fall sharing the old one is untouched
            nid = new_id(text, "SpriteFrames")
            sub = re.search(r'^\[sub_resource type="SpriteFrames" id="%s"\]\n' % re.escape(sub_id), text, re.M)
            block = f'[sub_resource type="SpriteFrames" id="{nid}"]\n{sub_body}\n'
            node = re.search(r'^\[node name="%s" type="AnimatedSprite2D"[^\n]*\n((?:(?!\n\[)[\s\S])*)' % re.escape(name), text, re.M)
            body2 = node.group(1)
            body2 = body2.replace(sc.group(0), "" if flip == "scale = Vector2(1, 1)\n" else flip)
            body2 = body2.replace(f'SubResource("{sub_id}")', f'SubResource("{nid}")')
            text = text[:node.start(1)] + body2 + text[node.end(1):]
            text = text[:sub.start()] + block + text[sub.start():]
            if f'SubResource("{sub_id}")' not in text:
                old = re.search(r'^\[sub_resource type="SpriteFrames" id="%s"\]\n((?:(?!\n\[)[\s\S])*)\n' % re.escape(sub_id), text, re.M)
                text = text[:old.start()] + text[old.end():].lstrip("\n")
    if found and not check:
        open(path, "w").write(text)
    return found


def main() -> int:
    check = "--check" in sys.argv
    found = []
    for path in sorted(glob.glob(os.path.join(ROOT, SCENES))):
        found += fix_scene(path, check)
    for f in found:
        print(f)
    if check:
        return 1 if found else 0
    print(f"{len(found)} sprite(s) baked at their drawn size")
    return 0


if __name__ == "__main__":
    sys.exit(main())
