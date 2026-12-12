#!/usr/bin/env python3
"""Wall tone: calm the heavy purple on the high-country stand-in cliff bands.

Little Yosemite, Glen Aulin, Merced Lake/Canyon, Ostrander, Pate Valley, the
Grand Canyon of the Tuolumne, Hetch Hetchy, Cathedral Lakes and Taft Point
use a generic granite wall whose shade (after rich_rock.py) is a deep violet
gradient, far bluer-purple than Sierra granite, which is cool grey with a
little blue. On a sunlit cream face it reads as a bruise.

For walls whose shade is mostly violet, every violet colour is moved once
(per unique colour, so dithers, cracks and the lit rim keep their shape):
its chroma is more than halved and the hue pulled from violet toward steel
blue-grey, and the deepest shade is lifted a little so the foot of the cliff
no longer goes near black. Warm iron stain, green, sky, the kept haze and
sky ramps are untouched, so wall_skies.json still matches.

Marks the PNG "wall_tone" and skips a marked file on rerun.

  python3 tools/art32/walls32/wall_tone.py            # every wall that needs it
  python3 tools/art32/walls32/wall_tone.py --preview /tmp/out [files]
  python3 tools/art32/walls32/wall_tone.py --landmarks   # the peaks and domes too
  python3 tools/art32/walls32/wall_tone.py --need 0.1 FILE  # one with a smaller violet side

The peaks and domes standing in the high-country areas (rich_rock.py's
LANDMARKS: Mount Lyell, the Echo Peaks, Mount Hoffmann...) had the same
violet and read as pasted on next to the toned walls; --landmarks tones
them the same way (2026-12-11).
"""
import os
import sys

import numpy as np
from PIL import Image, PngImagePlugin

sys.path.insert(0, os.path.dirname(__file__))
from granite_streaks import ROOT, targets  # noqa: E402
from rich_rock import KEEP, to_lab, to_rgb  # noqa: E402

MARK = "wall_tone"
NEED = 0.30        # share of rock pixels that are violet before a wall is toned
CHROMA = 0.42      # violet chroma kept
HUE_TO = 262.0     # steel blue-grey, in OKLab hue degrees
HUE_PULL = 0.55    # how far violet hue moves toward it
LIFT = 0.07        # deepest shade lifted by this (fades out by L 0.55)


def violet_mask(lab):
    L, A, B = lab[..., 0], lab[..., 1], lab[..., 2]
    chroma = np.hypot(A, B)
    hue = np.degrees(np.arctan2(B, A)) % 360
    return (chroma > 0.02) & (hue > 240) & (hue < 345) & (L < 0.8)


def process(path, out_path):
    im = Image.open(path)
    if MARK in getattr(im, "text", {}):
        print("skip (already toned):", os.path.relpath(path, ROOT))
        return False
    text = dict(getattr(im, "text", {}))
    px = np.array(im.convert("RGBA"))
    h, w = px.shape[:2]
    solid = px[..., 3] > 200
    keep = np.zeros((h, w), bool)
    for c in KEEP:
        keep |= (px[..., 0] == c[0]) & (px[..., 1] == c[1]) & (px[..., 2] == c[2])
    r, g, b = (px[..., i].astype(int) for i in range(3))
    sky = (b > r + 20) & (b > g)
    pal, inv = np.unique(px[..., :3].reshape(-1, 3), axis=0, return_inverse=True)
    lab = to_lab(pal.astype(float))
    vio = violet_mask(lab)
    cnt = np.bincount(inv.reshape(-1), weights=(solid & ~keep & ~sky).reshape(-1).astype(float), minlength=len(pal))
    rock_px = cnt.sum()
    if rock_px == 0 or (cnt * vio).sum() / rock_px < NEED:
        print("skip (not purple):", os.path.relpath(path, ROOT))
        return False
    L, A, B = lab[:, 0].copy(), lab[:, 1], lab[:, 2]
    chroma = np.hypot(A, B)
    hue = np.degrees(np.arctan2(B, A)) % 360
    nh = np.where(vio, hue + (HUE_TO - hue) * HUE_PULL, hue)
    nc = np.where(vio, chroma * CHROMA, chroma)
    L = np.where(vio, L + LIFT * np.clip((0.55 - L) / 0.25, 0, 1), L)
    new = np.stack([L, nc * np.cos(np.radians(nh)), nc * np.sin(np.radians(nh))], -1)
    rgb = np.clip(np.rint(to_rgb(new)), 0, 255).astype(np.uint8)
    # never let a rock colour read as sky (wall_skies.py), or lose its place
    rr, gg, bb = (rgb[:, i].astype(int) for i in range(3))
    bad = vio & (bb > rr + 20)
    rgb[bad, 2] = np.minimum(rgb[bad, 2], rgb[bad, 0] + 20)
    change = vio
    out = px.copy()
    pix = out[..., :3].reshape(-1, 3)
    m = change[inv.reshape(-1)] & (solid & ~keep & ~sky).reshape(-1)
    pix[m] = rgb[inv.reshape(-1)][m]
    out[..., :3] = pix.reshape(h, w, 3)
    info = PngImagePlugin.PngInfo()
    for key, val in text.items():
        info.add_text(key, str(val))
    info.add_text(MARK, "1")
    Image.fromarray(out, "RGBA").save(out_path, pnginfo=info, optimize=True)
    print("toned:", os.path.relpath(path, ROOT), "->", out_path, int(m.sum()), "px")
    return True


def main(argv):
    out_dir = None
    if argv[:1] == ["--preview"]:
        out_dir = argv[1]
        argv = argv[2:]
        os.makedirs(out_dir, exist_ok=True)
    global NEED
    if argv[:1] == ["--need"]:
        NEED = float(argv[1])
        argv = argv[2:]
    if argv[:1] == ["--landmarks"]:
        from rich_rock import LANDMARKS
        argv = [os.path.join(ROOT, "assets/sprites", p + ".png") for p in LANDMARKS]
    files = [os.path.abspath(f) for f in argv] or targets()
    for f in files:
        process(f, os.path.join(out_dir, os.path.basename(f)) if out_dir else f)


if __name__ == "__main__":
    main(sys.argv[1:])
