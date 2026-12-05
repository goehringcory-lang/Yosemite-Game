#!/usr/bin/env python3
"""Granite streaks: break the soft round blotches on the Valley's cliff walls
into the vertical streaks real granite shows, and calm the violet shade.

The walls (assets/sprites/valley/*_wall.png and buildings/village_wall.png) were painted from elevation
shading, so the rock shows as soft round blotches. After rich_rock.py gave
the shade a violet-blue lean, the blotches read as purple bruises, right
above the crisp 32 px trees (Leidig Meadow, Camp 4). The title screen and
Tunnel View paint the same walls as tall streaks of pale and grey granite.

Per wall, on the granite only (not forest, sky, the kept haze/sky ramps or
the vista marker, and not the lit rim along the skyline):
  1. the round blotches are flattened: lightness moves toward a much wider
     average, so large shapes stay and the 20-40 px bruises fade;
  2. the violet in the shade is halved;
  3. vertical streaks are laid in: narrow (2-6 px) bands that run 40-120 px
     down the wall, a few darker water stains among them;
  4. every new colour snaps back to the nearest colour the wall already has
     (in OKLab), so the wall keeps its own palette and no rock pixel can turn
     into a colour wall_skies.py would read as sky.

Marks the PNG "granite_streaks" and skips a marked file on rerun.

  python3 tools/art32/walls32/granite_streaks.py            # all walls
  python3 tools/art32/walls32/granite_streaks.py --preview /tmp/out [files]
"""
import glob
import os
import sys

import numpy as np
from PIL import Image, PngImagePlugin

sys.path.insert(0, os.path.dirname(__file__))
from rich_rock import KEEP, ROOT, to_lab, to_rgb  # noqa: E402

MARK = "granite_streaks"
SEED = 1868  # Muir's first summer in the Valley

# how much of the blotches' lightness goes (0 none, 1 flat)
FLATTEN = 0.7
# how much of the shade's colour (the violet lean) stays
CHROMA_KEEP = 0.55
# streak strength in OKLab lightness
STREAK = 0.05
STAIN = 0.07


# Walls drawn outside valley/ (Yosemite Village and Camp 4's north wall).
EXTRA = ("buildings/village_wall",)


def targets() -> list[str]:
    files = sorted(glob.glob(os.path.join(ROOT, "assets/sprites/valley/*_wall.png")))
    return files + [os.path.join(ROOT, "assets/sprites", p + ".png") for p in EXTRA]


def box_blur(a: np.ndarray, w: np.ndarray, rx: int, ry: int) -> np.ndarray:
    """Weighted box blur of a by weights w (both h x w), radius rx, ry."""
    def run(v: np.ndarray, r: int, axis: int) -> np.ndarray:
        if r <= 0:
            return v
        pad = [(0, 0), (0, 0)]
        pad[axis] = (r + 1, r)
        c = np.cumsum(np.pad(v, pad, mode="edge"), axis=axis)
        n = v.shape[axis]
        hi = np.take(c, np.arange(2 * r + 1, 2 * r + 1 + n), axis=axis)
        lo = np.take(c, np.arange(0, n), axis=axis)
        return hi - lo
    num = run(run(a * w, rx, 1), ry, 0)
    den = run(run(w, rx, 1), ry, 0)
    return num / np.maximum(den, 1e-6)


def streaks(h: int, w: int, rng: np.random.Generator) -> np.ndarray:
    """A field of vertical streaks: -1..1, mostly near 0."""
    field = np.zeros((h, w))
    # columns: a value every few px, so bands are 2-6 px wide
    x = 0
    while x < w:
        width = int(rng.integers(2, 7))
        # each band fades in and out down the wall, 40-120 px long pieces
        y = int(rng.integers(-60, 0))
        while y < h:
            length = int(rng.integers(40, 121))
            v = rng.normal(0.0, 0.55)
            t = np.linspace(0, np.pi, max(length, 2))
            shape = np.sin(t) ** 0.6 * v
            y0, y1 = max(y, 0), min(y + length, h)
            if y1 > y0:
                field[y0:y1, x:x + width] += shape[y0 - y:y1 - y, None]
            y += length + int(rng.integers(0, 30))
        x += width
    return np.clip(field, -1.0, 1.0)


def stains(h: int, w: int, rng: np.random.Generator) -> np.ndarray:
    """Dark water stains: a few thin streaks hanging down, 0..1."""
    field = np.zeros((h, w))
    for _ in range(max(1, w // 90)):
        x = int(rng.integers(0, w))
        width = int(rng.integers(2, 5))
        y = int(rng.integers(0, max(1, h // 3)))
        length = int(rng.integers(h // 4, max(h // 4 + 1, int(h * 0.8))))
        t = np.linspace(0, 1, max(length, 2))
        shape = (1 - t) ** 0.7 * np.minimum(1, t * 8)
        y1 = min(y + length, h)
        field[y:y1, x:x + width] = np.maximum(field[y:y1, x:x + width], shape[:y1 - y, None])
    return field


def ragged_edges(px: np.ndarray, green: np.ndarray, rock: np.ndarray, rng: np.random.Generator) -> int:
    """Where forest meets rock along a ruled vertical line (Camp 4's wall:
    a block of woods cut straight against the cliff), the woods spill over
    it by a ragged 1-14 px, copied from the woods beside. Returns rows moved."""
    h, w = green.shape
    moved = 0
    for side in (1, -1):  # woods on the left (spill right), or on the right
        tr = np.zeros((h, w), bool)
        if side == 1:
            tr[:, :-1] = green[:, :-1] & rock[:, 1:]
        else:
            tr[:, 1:] = green[:, 1:] & rock[:, :-1]
        # columns where 24+ rows in a row have a transition within 2 px
        near = tr.copy()
        for d in (1, 2):
            near[:, d:] |= tr[:, :-d]
            near[:, :-d] |= tr[:, d:]
        done = np.zeros(h, bool)
        for c in range(w):
            col = near[:, c]
            y = 0
            while y < h:
                if not col[y] or done[y]:
                    y += 1
                    continue
                y0 = y
                while y < h and col[y] and not done[y]:
                    y += 1
                n = y - y0
                if n < 24:
                    continue
                pts = rng.uniform(2, 14, n // 6 + 2)
                off = np.interp(np.arange(n), np.linspace(0, n - 1, len(pts)), pts)
                off = np.round(off + rng.integers(-1, 2, n)).clip(0, 14).astype(int)
                for i, o in enumerate(off):
                    yy = y0 + i
                    xs = np.nonzero(tr[yy, max(0, c - 2):c + 3])[0]
                    if len(xs) == 0:
                        continue
                    x = max(0, c - 2) + int(xs[0])
                    for k in range(1, o + 1):
                        tx, sx = x + side * k, x - side * ((k - 1) % 6)
                        if 0 <= tx < w and 0 <= sx < w and rock[yy, tx]:
                            px[yy, tx] = px[yy, sx]
                    moved += 1
                done[y0:y] = True
    return moved


def process(path: str, out_path: str) -> bool:
    im = Image.open(path)
    if MARK in getattr(im, "text", {}):
        print("skip (already streaked):", os.path.relpath(path, ROOT))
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
    # the lit rim along the skyline (rich_rock.rim) stays as it is
    open_above = np.zeros((h, w), bool)
    open_above[1:] = (~solid | sky | keep)[:-1]
    rim = rock & (open_above | np.vstack([np.zeros((1, w), bool), open_above[:-1]]))
    work = rock & ~rim
    if not work.any():
        return False

    weight = work.astype(float)
    near = box_blur(L, weight, 14, 10)   # the blotches
    wide = box_blur(L, weight, 90, 60)   # the wall's big shape
    rng = np.random.default_rng(SEED + sum(map(ord, os.path.basename(path))))
    st = streaks(h, w, rng)
    dark = stains(h, w, rng)
    L2 = L - FLATTEN * (near - wide)
    # streaks show most in the mid tones, least in deep shade and white
    mid = np.clip(1.0 - np.abs(L - 0.62) / 0.35, 0.25, 1.0)
    L2 = L2 + STREAK * st * mid - STAIN * dark * mid
    # violet in the shade halved; warm rock (iron stain) keeps its colour
    violet = (hue > 240) & (hue < 340)
    k = np.where(violet, CHROMA_KEEP, 1.0)
    new = np.stack([L2, A * k, B * k], axis=-1)

    # snap to the wall's own granite colours
    pal_mask = rock
    pal, counts = np.unique(px[..., :3][pal_mask], axis=0, return_counts=True)
    pal = pal[counts >= 4]
    pal_lab = to_lab(pal.astype(float))
    sel = new[work]
    out = np.empty((sel.shape[0], 3), np.uint8)
    for i in range(0, sel.shape[0], 65536):
        chunk = sel[i:i + 65536]
        d = ((chunk[:, None, :] - pal_lab[None, :, :]) * np.array([1.0, 2.0, 2.0])) ** 2
        out[i:i + 65536] = pal[np.argmin(d.sum(-1), axis=1)]
    px[..., :3][work] = out
    ragged_edges(px, green & solid, rock, rng)

    info = PngImagePlugin.PngInfo()
    for key, val in text.items():
        info.add_text(key, str(val))
    info.add_text(MARK, "1")
    Image.fromarray(px, "RGBA").save(out_path, pnginfo=info, optimize=True)
    print("streaked:", os.path.relpath(path, ROOT), "->", out_path)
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
