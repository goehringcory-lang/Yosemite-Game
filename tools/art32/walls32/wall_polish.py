#!/usr/bin/env python3
"""Wall polish: the Valley's big granite faces get natural water-stain streaks
and a sense of volume.

After granite_streaks.py the walls still show two things that look machine
made next to the 32 px trees below them:
  1. The black-violet water stains are ruler-straight bars of one width, all
     the way down, each with a blunt end. Real stains are ragged, thin out as
     they run, break up, and fade into the rock below.
  2. A face is one flat tone from top to foot. Real walls are brightest where
     the sun skims the top and darker in the sheltered, bushy base, and the
     rock turns slightly to a warm sunlit side and a cool shaded side.

Per wall, on granite only (not forest, sky, the kept haze/sky ramps, the
vista marker or the lit rim, as granite_streaks.py):
  1. every stain (a narrow, tall dark run) is thinned with ragged edges,
     broken by gaps, and lightened toward both ends, so it tapers away;
  2. the wall gets a slow top-to-foot light fall-off, a dark pool of ambient
     shade where granite meets woods or open ground, and a soft broad sweep
     of light and shade across its width, all put in through an ordered
     (Bayer) dither so the result stays crisp pixel art;
  3. every new colour snaps back to the nearest colour the wall already has
     (OKLab), so wall_skies.py still reads the same sky and nothing turns blue.

Marks the PNG "wall_polish" and skips a marked file on rerun.

  python3 tools/art32/walls32/wall_polish.py            # all walls
  python3 tools/art32/walls32/wall_polish.py --preview /tmp/out [files]
"""
import os
import sys

import numpy as np
from PIL import Image, PngImagePlugin
from scipy import ndimage

sys.path.insert(0, os.path.dirname(__file__))
from granite_streaks import ROOT, box_blur, targets  # noqa: E402
from rich_rock import KEEP, to_lab  # noqa: E402

MARK = "wall_polish"
SEED = 1903  # the year of the Sierra Club's first High Trip

STAIN_L = 0.47       # OKLab lightness below which rock counts as stain
STAIN_MAX_W = 12     # a stain is narrower than this
STAIN_MIN_H = 14     # and at least this tall
TOP_LIGHT = 0.05    # lightness added at the skyline, fades down the face
FOOT_SHADE = 0.07   # lightness taken in the pool above the foot
FOOT_REACH = 60      # px above the foot the pool reaches
SWEEP = 0.03         # broad light/shade across the width

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.5


def find_stains(dark: np.ndarray) -> list[tuple[slice, slice, np.ndarray]]:
    """Narrow tall runs of dark rock: (rows, cols, mask inside that box)."""
    lab, n = ndimage.label(dark)
    out = []
    for i, sl in enumerate(ndimage.find_objects(lab), start=1):
        ys, xs = sl
        h, w = ys.stop - ys.start, xs.stop - xs.start
        if w <= STAIN_MAX_W and h >= STAIN_MIN_H and h >= 2 * w:
            out.append((ys, xs, lab[sl] == i))
    return out


def taper(L: np.ndarray, base: np.ndarray, dark: np.ndarray, rng: np.random.Generator) -> np.ndarray:
    """Return how much lighter (0..1 toward the wall's local tone) each stain
    pixel should get; 0 for pixels that are not stains."""
    amt = np.zeros(L.shape)
    for ys, xs, m in find_stains(dark):
        h, w = m.shape
        y = np.arange(h)[:, None] / max(h - 1, 1)
        # ends fade: strong at the very top and bottom, none through the middle
        ends = np.clip(1.0 - np.minimum(y, 1 - y) * 5.0, 0, 1) ** 1.5
        # the stain runs weaker as it goes down (water thins out)
        down = 0.25 + 0.3 * y
        a = np.broadcast_to(np.clip(ends * 0.8 + down, 0, 1), (h, w)).copy()
        # ragged edges: edge pixels drop out at random along the run
        left = m & ~np.pad(m, ((0, 0), (1, 0)))[:, :-1]
        right = m & ~np.pad(m, ((0, 0), (0, 1)))[:, 1:]
        for edge in (left, right):
            a[edge & (rng.random((h, w)) < 0.5)] = 1.0
        # gaps: short breaks along the run
        pos = 0
        while pos < h:
            pos += int(rng.integers(12, 40))
            gap = int(rng.integers(1, 4))
            a[pos:pos + gap, :] = np.maximum(a[pos:pos + gap, :], 0.85)
            pos += gap
        sub = amt[ys, xs]
        sub[m] = a[m]
    return amt


def process(path: str, out_path: str) -> bool:
    im = Image.open(path)
    if MARK in getattr(im, "text", {}):
        print("skip (already polished):", os.path.relpath(path, ROOT))
        return False
    text = dict(getattr(im, "text", {}))
    px = np.array(im.convert("RGBA"))
    h, w = px.shape[:2]
    rgb = px[..., :3].astype(int)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    solid = px[..., 3] > 200
    keep = np.zeros((h, w), bool)
    for c in KEEP:
        keep |= (r == c[0]) & (g == c[1]) & (b == c[2])
    sky = (b > r + 20) & (b > g)
    lab = to_lab(px[..., :3].reshape(-1, 3).astype(float)).reshape(h, w, 3)
    L, A, B = lab[..., 0], lab[..., 1], lab[..., 2]
    chroma = np.hypot(A, B)
    hue = np.degrees(np.arctan2(B, A)) % 360
    green = (chroma > 0.025) & (hue > 105) & (hue < 200)
    rock = solid & ~keep & ~sky & ~green
    open_above = np.zeros((h, w), bool)
    open_above[1:] = (~solid | sky | keep)[:-1]
    rim = rock & (open_above | np.vstack([np.zeros((1, w), bool), open_above[:-1]]))
    work = rock & ~rim
    if not work.any():
        return False
    # walls with no sky of their own (stand-in cliff bands) get the stain pass
    # only; their flat tops would take a "light fall-off" for nothing
    has_sky = (sky & solid).sum() > 0.02 * h * w
    rng = np.random.default_rng(SEED + sum(map(ord, os.path.basename(path))))

    weight = work.astype(float)
    local = box_blur(L, (work & (L >= STAIN_L)).astype(float), 10, 10)
    dark = work & (L < STAIN_L)
    t = taper(L, local, dark, rng)
    L2 = L + t * np.clip(local - L, 0, None) * 0.9

    if has_sky:
        # distance down from the skyline (rows since the first rock in the column)
        top = np.where(rock.any(axis=0), rock.argmax(axis=0), 0)
        depth = np.arange(h)[:, None] - top[None, :]
        span = np.maximum(1, (rock.sum(axis=0))[None, :])
        fall = np.clip(1.0 - depth / np.maximum(span, 1) * 1.6, 0, 1) ** 1.4
        L2 += TOP_LIGHT * fall
        # ambient shade pooled above the foot: rows above the nearest non-rock below
        foot = np.zeros((h, w))
        below = np.full(w, 10 ** 6)
        for y in range(h - 1, -1, -1):
            below = np.where(~rock[y], 0, below + 1)
            foot[y] = below
        pool = np.clip(1.0 - np.minimum(foot, 10 ** 6) / FOOT_REACH, 0, 1) ** 1.6
        pool = np.where(foot > 0, pool, 0)
        L2 -= FOOT_SHADE * pool
        # a broad sweep of light and shade across the width
        xs = np.arange(w)[None, :]
        sweep = np.sin(xs / w * np.pi * 2 * max(1, w // 700) + rng.uniform(0, 6.28))
        L2 += SWEEP * sweep * 0.6
        L2 += BAYER[np.arange(h)[:, None] % 4, np.arange(w)[None, :] % 4] * 0.02

    # snap to the wall's own granite colours
    pal, counts = np.unique(px[..., :3][rock], axis=0, return_counts=True)
    pal = pal[counts >= 4]
    pal_lab = to_lab(pal.astype(float))
    changed = work & (np.abs(L2 - L) > 0.004)
    new = np.stack([L2, A, B], axis=-1)[changed]
    out = np.empty((new.shape[0], 3), np.uint8)
    wts = np.array([1.0, 2.0, 2.0])
    for i in range(0, new.shape[0], 65536):
        chunk = new[i:i + 65536]
        d = ((chunk[:, None, :] - pal_lab[None, :, :]) * wts) ** 2
        out[i:i + 65536] = pal[np.argmin(d.sum(-1), axis=1)]
    px[..., :3][changed] = out

    info = PngImagePlugin.PngInfo()
    for key, val in text.items():
        info.add_text(key, str(val))
    info.add_text(MARK, "1")
    Image.fromarray(px, "RGBA").save(out_path, pnginfo=info, optimize=True)
    print("polished:", os.path.relpath(path, ROOT), "->", out_path, "stains:", int((t > 0).sum()), "px")
    return True


def main(argv: list[str]) -> None:
    out_dir = None
    if argv[:1] == ["--preview"]:
        out_dir = argv[1]
        argv = argv[2:]
        os.makedirs(out_dir, exist_ok=True)
    files = [os.path.abspath(f) for f in argv] or targets()
    for f in files:
        process(f, os.path.join(out_dir, os.path.basename(f)) if out_dir else f)


if __name__ == "__main__":
    main(sys.argv[1:])
