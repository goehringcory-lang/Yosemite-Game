#!/usr/bin/env python3
"""Regrades the painted cliffs, domes, peaks and far ranges into the richer,
hue-shifted colours of the rest of the 32px art: granite goes violet-blue in
shade and warm cream to gold in the sun (not grey to grey), the forest on the
benches goes from deep teal in shadow to a sunlit yellow-green, the black
water streaks keep their weight but take a cool cast, snow gets blue shade
and a warm lit side, and far ridges keep their haze but gain colour. Every
rock edge that meets the sky gets a one-pixel lit rim and a softer second
row, so a skyline reads against the blue as a clean shape.

Works on each picture's colours, not its pixels: the paintings use a few
dozen colours each (tools/art32/walls32/ramps.py and the 32px house ramps),
and every one is moved once, so shapes, dithers and the art's own light are
kept exactly. Sky colours, and the haze ramp that tools/seams/wall_skies.py
counts as sky, are left alone, so data/park/wall_skies.json still matches.

A regraded picture is marked (PNG text "rich_rock") and skipped next time, so
running it twice is safe.

    python3 tools/art32/walls32/rich_rock.py            # every listed picture
    python3 tools/art32/walls32/rich_rock.py --preview /tmp/out  # write there instead
    python3 tools/art32/walls32/rich_rock.py FILE.png ...        # only these

Then `godot --headless --path . --import`.
"""
import glob
import os
import sys

import numpy as np
from PIL import Image, PngImagePlugin

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
sys.path.insert(0, os.path.dirname(__file__))
from ramps import RAMPS  # noqa: E402

MARK = "rich_rock"

# The haze ramp, which wall_skies.py reads as sky: keep it exactly.
# The vista shader's marker blue is kept too, in case a picture carries it.
KEEP = {tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) for c in RAMPS["haze"] + RAMPS["sky"]} | {(35, 86, 121)}


# Domes, peaks, crests and far ranges standing in the areas (not the vista
# drops or the *_view pictures, which other painters own). The Tuolumne and
# Sunrise skylines are not here: tools/hubs/tuolumne_skyline.py paints them
# in these colours itself.
LANDMARKS = (
    "buildings/upper_falls_backdrop",
    "el_portal/arch_rock",
    "north_rim/falls_trail_walls", "north_rim/lost_arrow", "north_rim/indian_rock_arch",
    "tuolumne/cathedral_peak", "tuolumne/fairview_dome", "tuolumne/lembert_dome", "tuolumne/pothole_dome",
    "tuolumne/unicorn_peak", "tuolumne/sunrise_dome_south", "tuolumne/sunrise_dome_west",
    "lyell/mount_lyell", "lyell/mount_maclure", "lyell/mammoth_peak", "lyell/amelia_earhart_peak",
    "lyell/kuna_crest", "lyell/donohue_peak",
    "long_meadow/echo_peaks", "long_meadow/matthes_crest", "long_meadow/tresidder_peak",
    "echo_creek/clark_range", "echo_creek/sugarloaf_dome",
    "vogelsang/vogelsang_peak", "vogelsang/fletcher_peak",
    "tioga/mount_gibbs", "tioga/mount_dana", "tioga/mammoth_peak", "tioga/mount_lewis", "tioga/gaylor_peak",
    "mcgee_lake/polly_dome", "mcgee_lake/mcgee_dome", "mcgee_lake/mount_hoffmann", "mcgee_lake/tuolumne_peak",
    "fletcher_creek/fletcher_dome", "merced_river/moraine_dome",
    "may_lake/backdrop/hoffmann", "may_lake/backdrop/hoffmann_reflection",
)


def targets() -> list[str]:
    files = sorted(glob.glob(os.path.join(ROOT, "assets/sprites/valley/*_wall.png")))
    files += [os.path.join(ROOT, "assets/sprites", p + ".png") for p in LANDMARKS]
    return files


# --- colour maths: sRGB <-> OKLab ---------------------------------------------

def _lin(c):
    c = c / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def _srgb(c):
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055) * 255.0


def to_lab(rgb):
    r, g, b = (_lin(rgb[..., i]) for i in range(3))
    l_ = np.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
    m_ = np.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
    s_ = np.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
    return np.stack([0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
                     1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
                     0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_], -1)


def to_rgb(lab):
    L, a, b = lab[..., 0], lab[..., 1], lab[..., 2]
    l_ = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m_ = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s_ = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    r = 4.0767416621 * l_ - 3.3077115913 * m_ + 0.2309699292 * s_
    g = -1.2684380046 * l_ + 2.6097574011 * m_ - 0.3413193965 * s_
    bb = -0.0041960863 * l_ - 0.7034186147 * m_ + 1.7076147010 * s_
    return np.stack([_srgb(r), _srgb(g), _srgb(bb)], -1)


def _smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# --- the grade ---------------------------------------------------------------

# Tints added in OKLab (a = green..red, b = blue..yellow).
SHADE = np.array([0.018, -0.060])   # granite in shadow: violet-blue
SUN = np.array([0.002, -0.004])   # granite in sun: neutral (the game's sun warms it)
L_IN = [0.0, 0.30, 0.50, 0.65, 0.78, 0.88, 1.0]
L_OUT = [0.0, 0.24, 0.41, 0.57, 0.72, 0.84, 0.95]
FOREST_DARK = np.array([-0.045, -0.012])  # teal-green
FOREST_LIGHT = np.array([-0.045, 0.075])  # sunlit yellow-green


def grade(rgb: np.ndarray) -> np.ndarray:
    """rgb: (n, 3) uint8 colours -> (n, 3) uint8."""
    lab = to_lab(rgb.astype(float))
    L, a, b = lab[:, 0], lab[:, 1], lab[:, 2]
    chroma = np.hypot(a, b)
    hue = np.degrees(np.arctan2(b, a)) % 360
    green = (chroma > 0.025) & (hue > 105) & (hue < 200)
    sky = (chroma > 0.04) & (hue > 205) & (hue < 285)
    out = lab.copy()

    # granite, dirt, streaks, snow: everything not green or sky
    rock = ~green & ~sky
    t = _smooth(0.30, 0.85, L)
    # Deeper shade and wider steps through the middle, and lights held back
    # under white: the sun in the game warms and brightens the walls, and
    # the old lights all burnt out to one flat cream.
    Lr = np.interp(L, L_IN, L_OUT)
    tint = SHADE[None, :] * (1 - t)[:, None] + SUN[None, :] * t[:, None]
    # how much tint: full in the middle, less in deepest black and pure white
    amount = (0.55 + 0.45 * _smooth(0.15, 0.4, L)) * (1 - 0.45 * _smooth(0.9, 0.99, L))
    # rock that has a colour of its own (Dana's rust, Gibbs's red, iron
    # stain) keeps it: the violet shade only goes on the pale granite
    amount *= 1 - 0.85 * _smooth(0.025, 0.06, chroma)
    keep = 1.0  # the art's own warm/cool rock (iron stain, diorite) stays
    out[rock, 0] = Lr[rock]
    out[rock, 1] = a[rock] * keep + tint[rock, 0] * amount[rock]
    out[rock, 2] = b[rock] * keep + tint[rock, 1] * amount[rock]

    # forest: deeper teal shade, livelier sunlit tops
    tf = _smooth(0.22, 0.62, L)
    ftint = FOREST_DARK[None, :] * (1 - tf)[:, None] + FOREST_LIGHT[None, :] * tf[:, None]
    out[green, 0] = (L * 1.04 + 0.01)[green]
    out[green, 1] = a[green] * 1.15 + ftint[green, 0] * 0.6
    out[green, 2] = b[green] * 1.15 + ftint[green, 1] * 0.6

    # skies (outside the kept ramps): a little cleaner, no other change
    out[sky, 1] = a[sky] * 1.08
    out[sky, 2] = b[sky] * 1.08
    return np.clip(np.round(to_rgb(out)), 0, 255).astype(np.uint8)


def rim(px: np.ndarray, before: np.ndarray) -> None:
    """Lights the top pixel of every rock edge under sky or open air (in place)."""
    alpha = px[..., 3] > 200
    rgb = before[..., :3].astype(int)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    is_sky = alpha & (b > r + 20) & (b > g)
    keep = np.zeros_like(alpha)
    for c in KEEP:
        keep |= (r == c[0]) & (g == c[1]) & (b == c[2])
    is_sky |= keep & alpha
    is_sky |= px[..., 3] < 20  # a free-standing peak's outline
    solid = alpha & ~is_sky
    above_sky = np.zeros_like(alpha)
    above_sky[1:] = is_sky[:-1]
    edge = solid & above_sky
    edge2 = np.zeros_like(alpha)
    edge2[1:] = edge[:-1]
    edge2 &= solid
    lab = to_lab(px[..., :3].astype(float))
    for mask, lift, warm in ((edge, 0.10, 0.018), (edge2, 0.045, 0.008)):
        sel = lab[mask]
        sel[:, 0] = np.minimum(sel[:, 0] + lift, 0.97)
        sel[:, 2] += warm
        px[mask, :3] = np.clip(np.round(to_rgb(sel)), 0, 255).astype(np.uint8)


def _skyish(c) -> bool:
    r, g, b = (int(v) for v in c[:3])
    return b > r + 20 and b > g


def process(path: str, out_path: str) -> bool:
    im = Image.open(path)
    if MARK in getattr(im, "text", {}):
        print("skip (already graded):", os.path.relpath(path, ROOT))
        return False
    px = np.array(im.convert("RGBA"))
    before = px.copy()
    flat = px[..., :3].reshape(-1, 3)
    cols, inv = np.unique(flat, axis=0, return_inverse=True)
    new = grade(cols)
    for i, c in enumerate(cols):
        if tuple(int(v) for v in c) in KEEP:
            new[i] = c
        elif not _skyish(c) and _skyish(new[i]):
            # Rock in shade may go violet but must not read as sky to
            # wall_skies.py (blue over red by more than 20): lift its red.
            new[i][0] = min(255, int(new[i][2]) - 18)
    px[..., :3] = new[inv.reshape(-1)].reshape(px.shape[:2] + (3,))
    rim(px, before)
    px[..., :3][px[..., 3] == 0] = before[..., :3][px[..., 3] == 0]
    info = PngImagePlugin.PngInfo()
    info.add_text(MARK, "1")
    Image.fromarray(px, "RGBA").save(out_path, pnginfo=info, optimize=True)
    print("graded:", os.path.relpath(path, ROOT), "->", out_path)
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
