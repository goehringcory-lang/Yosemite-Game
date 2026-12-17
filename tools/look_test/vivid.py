"""Candidate A's palette: the Valley Days colours made clean, bright and cozy.

One colour rule moves every colour in the game the same way, so the 46
palette colours, the ground's in-between steps and any stray colour all land
where their neighbours do (a picture keeps its ramps, its outlines and its
light, only the colours move):

- meadow greens leave olive and khaki for a fresh spring green; the dry
  golds keep their warmth;
- the Merced turns a clearer blue (still green in the shallows);
- every ramp is hue-shifted: its shadows turn cool (toward blue-violet), its
  lights warm (toward sunny yellow), so a lit edge reads as sun and a shade
  reads as shade instead of as darker mud;
- colour is fuller (chroma up most in the middle tones, little in the
  near-greys of granite), the middle tones a little lighter, the darkest
  darks kept dark so outlines still hold.

    python3 tools/look_test/vivid.py   # prints the old and new palette ramps

The rule works in OKLab/OKLCh, where lightness, colourfulness and hue are
separate and even, so "more green" does not also mean "lighter".
"""
from __future__ import annotations

import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art32"))
sys.path.insert(0, os.path.join(ROOT, "tools", "art32", "ground32"))

# ---------------------------------------------------------------- OKLab ----


def _lin(c: np.ndarray) -> np.ndarray:
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def _gam(c: np.ndarray) -> np.ndarray:
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)


def srgb_to_oklab(rgb: np.ndarray) -> np.ndarray:
    """rgb: (..., 3) floats 0..1."""
    r, g, b = np.moveaxis(_lin(rgb), -1, 0)
    l_ = np.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
    m_ = np.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
    s_ = np.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
    return np.stack([
        0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
        1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
        0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_], axis=-1)


def oklab_to_lin(lab: np.ndarray) -> np.ndarray:
    L, a, b = np.moveaxis(lab, -1, 0)
    l_ = L + 0.3963377774 * a + 0.2158037573 * b
    m_ = L - 0.1055613458 * a - 0.0638541728 * b
    s_ = L - 0.0894841775 * a - 1.2914855480 * b
    l, m, s = l_ ** 3, m_ ** 3, s_ ** 3
    return np.stack([
        4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
        -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s], axis=-1)


def _in_gamut(lab: np.ndarray) -> np.ndarray:
    lin = oklab_to_lin(lab)
    return np.all((lin >= -1e-4) & (lin <= 1.0001), axis=-1)


def oklab_to_srgb(lab: np.ndarray) -> np.ndarray:
    """Back to sRGB, pulling chroma in (hue and lightness kept) until it fits."""
    lab = lab.copy()
    for _ in range(24):
        bad = ~_in_gamut(lab)
        if not bad.any():
            break
        lab[bad, 1:] *= 0.94
    return _gam(oklab_to_lin(lab))


# ------------------------------------------------------------ the rule ----

def _bell(x: np.ndarray, mid: float, width: float) -> np.ndarray:
    return np.exp(-((x - mid) / width) ** 2)


def _toward(h: np.ndarray, target: float, amount: np.ndarray) -> np.ndarray:
    """Turn hue angle h (degrees) toward target by amount (0..1), the short way."""
    d = (target - h + 180.0) % 360.0 - 180.0
    return h + d * amount


def vivid_lab(lab: np.ndarray) -> np.ndarray:
    L, a, b = np.moveaxis(lab, -1, 0)
    C = np.hypot(a, b)
    h = np.degrees(np.arctan2(b, a)) % 360.0
    grey = np.clip((C - 0.012) / 0.03, 0.0, 1.0)      # 0 for near-greys, 1 for real colour

    # 1. families: olive/khaki greens to spring green, teal water to a clearer blue
    olive = _bell(h, 112.0, 26.0) * grey                # khaki 85..140
    h = _toward(h, 134.0, 0.5 * olive)
    teal = _bell(h, 200.0, 22.0) * grey
    h = _toward(h, 208.0, 0.25 * teal)
    # 2. hue-shifted ramps: shadows cool, lights warm (less on greys)
    shade = np.clip((0.52 - L) / 0.3, 0.0, 1.0)
    light = np.clip((L - 0.68) / 0.25, 0.0, 1.0)
    h = _toward(h, 262.0, 0.15 * shade * (0.4 + 0.6 * grey))
    h = _toward(h, 85.0, 0.16 * light * grey)
    # 3. colour up: most in the middle tones, little on the near-greys
    boost = 1.0 + (0.16 + 0.14 * _bell(L, 0.6, 0.22)) * (0.35 + 0.65 * grey)
    boost = boost + 0.10 * olive                        # the meadow gets the most
    river = _bell(h, 228.0, 22.0) * grey   # the Merced's own ramp (the river shader's colours)
    boost = 1.0 + (boost - 1.0) * (1.0 - 0.85 * river)
    C = C * boost
    C = C * (1.0 - 0.22 * teal)   # snowmelt, not a lagoon
    # cozy, not neon: colour eases off as it nears a ceiling
    C = np.where(C > 0.11, 0.11 + (C - 0.11) * 0.45, C)
    # greys pick up a whisper of cool in the shade and warm in the light
    ca = np.where(grey < 1.0, (1.0 - grey) * (0.010 * shade), 0.0)
    cw = np.where(grey < 1.0, (1.0 - grey) * (0.010 * light), 0.0)
    # 4. lightness: middle tones a little brighter, darkest kept for outlines
    L = L + 0.055 * _bell(L, 0.58, 0.2) + 0.03 * _bell(L, 0.42, 0.12) * grey
    L = L + 0.02 * olive * _bell(L, 0.55, 0.2)
    # foliage mids out of the murk (the canopies' middle tones)
    green = _bell(h, 140.0, 30.0) * grey
    L = L + 0.035 * green * _bell(L, 0.4, 0.1)
    hr = np.radians(h)
    a2 = C * np.cos(hr) + ca * np.cos(np.radians(262.0)) + cw * np.cos(np.radians(85.0))
    b2 = C * np.sin(hr) + ca * np.sin(np.radians(262.0)) + cw * np.sin(np.radians(85.0))
    return np.stack([L, a2, b2], axis=-1)


def classes(rgb: np.ndarray) -> np.ndarray:
    """How seasonal_ground.gdshader and the river shader sort a ground colour
    (water, grass, wildflower dot), as bits; rgb (..., 3) floats 0..1."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    water = np.clip((b - g) * 10, 0, 1) * (r <= g)
    water = np.maximum(water, np.clip((b / np.maximum(g, 1e-3) - 0.8) * 8, 0, 1) * (r + 0.06 <= g) * (r + 0.04 <= b))
    grass = np.clip((g - np.maximum(r, b)) * 10, 0, 1)
    mx, mn = rgb.max(-1), rgb.min(-1)
    sat = (mx - mn) / np.maximum(mx, 1e-3)
    d = np.maximum(mx - mn, 1e-4)
    hue = np.where(mx == r, np.mod((g - b) / d, 6.0), np.where(mx == g, (b - r) / d + 2.0, (r - g) / d + 4.0))
    hue = np.mod(hue / 6.0, 1.0)
    flower = (sat >= 0.4) & (np.abs(hue - 0.09) >= 0.035) & (grass < 0.5) & (water < 0.5)
    return (water > 0.5).astype(int) | ((grass > 0.5).astype(int) << 1) | (flower.astype(int) << 2)


def _guarded(src: np.ndarray) -> np.ndarray:
    """The rule, eased back per colour until the ground shader still sorts it
    as before (so seasons, wind, snow and the river treat it the same)."""
    lab0 = srgb_to_oklab(src)
    want = classes(src)
    out = oklab_to_srgb(vivid_lab(lab0))
    for t in (0.8, 0.6, 0.4, 0.2, 0.0):
        bad = classes(np.round(out * 255) / 255.0) != want
        if not bad.any():
            break
        lab1 = vivid_lab(lab0[bad])
        out[bad] = oklab_to_srgb(lab0[bad] + (lab1 - lab0[bad]) * t)
    return out


_LUT: dict[int, int] = {}


def vivid_rgb8(rgb: np.ndarray) -> np.ndarray:
    """(..., 3) uint8 -> (..., 3) uint8 through the rule."""
    flat = rgb.reshape(-1, 3).astype(np.uint32)
    keys = (flat[:, 0] << 16) | (flat[:, 1] << 8) | flat[:, 2]
    uniq, inv = np.unique(keys, return_inverse=True)
    todo = np.array([k for k in uniq if int(k) not in _LUT], dtype=np.uint32)
    if len(todo):
        src = np.stack([(todo >> 16) & 255, (todo >> 8) & 255, todo & 255], axis=-1) / 255.0
        out = np.round(_guarded(src) * 255.0).astype(np.uint32)
        for k, o in zip(todo, out):
            _LUT[int(k)] = int((o[0] << 16) | (o[1] << 8) | o[2])
    mapped = np.array([_LUT[int(k)] for k in uniq], dtype=np.uint32)[inv]
    res = np.stack([(mapped >> 16) & 255, (mapped >> 8) & 255, mapped & 255], axis=-1).astype(np.uint8)
    return res.reshape(rgb.shape)


def vivid_hex(h: str) -> str:
    rgb = np.array([[int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)]], dtype=np.uint8)
    o = vivid_rgb8(rgb)[0]
    return "%02x%02x%02x" % tuple(int(v) for v in o)


def vivid_rgba_image(arr: np.ndarray) -> np.ndarray:
    """An RGBA uint8 array through the rule (alpha kept)."""
    out = arr.copy()
    out[..., :3] = vivid_rgb8(arr[..., :3])
    return out


if __name__ == "__main__":
    import palette as P  # tools/art32/palette.py
    for name, hexes in P.RAMPS.items():
        print(f"{name:8s} " + " ".join(hexes))
        print(f"{'':8s} " + " ".join(vivid_hex(h) for h in hexes))
