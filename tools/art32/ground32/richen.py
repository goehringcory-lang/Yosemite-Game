#!/usr/bin/env python3
"""How the ground ramps were made richer (2026-12, the "ground finish" pass):
every ramp of tools/art32/ground32/ramps.py was run through `richen` once, and
the results written back into ramps.py, so this file is a record of the rule
and the tool that turned the old ramps (OLD_RAMPS, kept for finish.py's
migration of grounds painted before) into the new.

The rule, per ramp from dark to light, in OKLCH:
- more colour (chroma), most for living turf and the warm dirt of trails,
  camps and sand, least for grey rock;
- hue shifting along the ramp as hand-painted pixel art does: shadows cooler
  (greens toward blue-green, browns toward red-brown, granite toward slate),
  lights warmer (toward yellow);
- a little more spread from shadow to light, with the top lifted, so tufts,
  pebbles and edges read at a glance.

    python3 tools/art32/ground32/richen.py --print     # the new ramps, as Python
    python3 tools/art32/ground32/richen.py --swatch OUT.png
"""
from __future__ import annotations

import math
import sys

import numpy as np

# Ramps left as they were: water and lakes (their own colours, and
# water_cells/waterness read them), asphalt and concrete (roads), and the
# footbridge decking (seasonal_ground.gdshader matches it exactly).
KEEP = {"water", "lake", "asphalt", "concrete", "wood"}

# material: (chroma gain, hue swing in degrees from darkest to lightest step
#            (negative: shadows turn the other way), lightness spread)
RULES: dict[str, tuple[float, float, float]] = {
    "grass": (1.16, 18.0, 1.08),
    "alpine": (1.16, 16.0, 1.06),
    "dryturf": (1.14, 14.0, 1.05),
    "dryslope": (1.14, 14.0, 1.05),
    "sedge": (1.14, 16.0, 1.06),
    "duff": (1.16, 18.0, 1.08),
    "needles": (1.14, 16.0, 1.06),
    "litter": (1.14, 16.0, 1.06),
    "straw": (1.10, 16.0, 1.05),
    "soil": (1.10, 16.0, 1.06),
    "firduff": (1.14, 16.0, 1.06),
    "granite": (1.0, 0.0, 1.05),
    "hornfels": (1.10, 14.0, 1.05),
    "trail": (1.18, 18.0, 1.08),
    "sand": (1.14, 16.0, 1.05),
    "camp": (1.16, 18.0, 1.08),
    "bed": (1.10, 14.0, 1.05),
}


def _srgb_to_lin(c):
    c = c / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def _lin_to_srgb(c):
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055) * 255.0


def to_oklch(rgb):
    r, g, b = _srgb_to_lin(np.asarray(rgb, np.float64))
    l_ = np.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
    m_ = np.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
    s_ = np.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
    L = 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_
    a = 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_
    bb = 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_
    return float(L), float(math.hypot(a, bb)), math.degrees(math.atan2(bb, a)) % 360.0


def from_oklch(L, C, h):
    a = C * math.cos(math.radians(h))
    b = C * math.sin(math.radians(h))
    l_ = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m_ = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s_ = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    r = 4.0767416621 * l_ - 3.3077115913 * m_ + 0.2309699292 * s_
    g = -1.2684380046 * l_ + 2.6097574011 * m_ - 0.3413193965 * s_
    bl = -0.0041960863 * l_ - 0.7034186147 * m_ + 1.7076147010 * s_
    return np.round(_lin_to_srgb(np.array([r, g, bl]))).astype(int)


def _hex(c):
    return "%02x%02x%02x" % tuple(int(v) for v in c)


def _rgb(h):
    return [int(h[i:i + 2], 16) for i in (0, 2, 4)]


def _toward(h: float, target: float, amount: float) -> float:
    """Turns hue h by up to |amount| degrees toward target (the short way)."""
    d = (target - h + 540.0) % 360.0 - 180.0
    return h + max(-abs(amount), min(abs(amount), d))


def richen(name: str, ramp: list[str]) -> list[str]:
    if name in KEEP or name not in RULES:
        return list(ramp)
    gain, swing, spread = RULES[name]
    lch = [to_oklch(_rgb(h)) for h in ramp]
    Ls = [c[0] for c in lch]
    mid = (min(Ls) + max(Ls)) * 0.5
    n = len(ramp)
    out = []
    for i, (L, C, h) in enumerate(lch):
        t = i / max(n - 1, 1)  # 0 darkest .. 1 lightest
        L2 = mid + (L - mid) * spread + 0.015 * t
        # chroma: most in the middle tones, less in the deep shadow and the
        # top light, as paint does
        C2 = C * gain * (0.94 + 0.12 * math.sin(math.pi * t))
        # shadows toward a cool hue, lights toward a warm one
        cool = 165.0 if h > 100.0 else 30.0
        warm = 110.0 if h > 100.0 else 78.0
        if t < 0.5:
            h2 = _toward(h, cool, swing * (0.5 - t) * 2.0)
        else:
            h2 = _toward(h, warm, swing * (t - 0.5) * 2.0)
        if name == "granite":
            # grey rock has no hue of its own to turn: slate-blue in the
            # shadow, warm white in the light, a whisper of colour either way
            h2 = 255.0 if t < 0.45 else 80.0
            C2 = 0.016 * abs(t - 0.45) / 0.55 + 0.004 + C * 0.3
        # The game sorts ground pixels by colour (seasonal_ground.gdshader:
        # grass takes the season's tint and the gusts, water and flower dots
        # are told apart by hue; RoadClear finds the asphalt): ease the
        # colour back toward the old one until it sorts as before.
        want = shader_kinds(_rgb(ramp[i]))
        # (colour first; lightness too only if the colour alone won't do)
        for a in np.concatenate([np.linspace(0.0, 1.0, 21), np.ones(80)]):
            La = L2
            Ca = C2 * (1.0 - a) + C * a
            ha = _toward(h2, h, abs((h - h2 + 540.0) % 360.0 - 180.0) * a)
            rgb = from_oklch(La, Ca, ha)
            # keep inside sRGB: pull the chroma back until it fits
            k = 1.0
            while (rgb.min() < 0 or rgb.max() > 255) and k > 0.3:
                k -= 0.05
                rgb = from_oklch(La, Ca * k, ha)
            rgb = np.clip(rgb, 0, 255)
            if shader_kinds(rgb) == want:
                break
            L2 = L2 * 0.95 + L * 0.05 if a >= 1.0 else L2
        out.append(_hex(rgb))
    return out


def shader_kinds(rgb) -> tuple[bool, ...]:
    """How the game's code sorts a ground colour: (grass, water, flower dot)
    as seasonal_ground.gdshader reads it, road paint as RoadClear
    (tests/road_clear.gd) reads it, and foam white as the fishing tools
    (tools/fishing/river_pools.py) read it."""
    import colorsys
    r, g, b = (float(v) / 255.0 for v in rgb)
    mx, mn = max(r, g, b), min(r, g, b)
    sat = (mx - mn) / max(mx, 0.001)
    hue = colorsys.rgb_to_hsv(r, g, b)[0]
    grass = min(max((g - max(r, b)) * 10.0, 0.0), 1.0)
    water = min(max((b - g) * 10.0, 0.0), 1.0) * (r <= g)
    water = max(water, min(max((b / max(g, 0.001) - 0.8) * 8.0, 0.0), 1.0) * (r + 0.06 <= g) * (r + 0.04 <= b))
    flower = sat >= 0.4 and abs(hue - 0.09) >= 0.035 and grass < 0.5 and water < 0.5
    R, G, B = (int(round(v)) for v in rgb)
    hi, lo, mean = max(R, G, B), min(R, G, B), (R + G + B) / 3.0
    road = ((hi - lo <= 22 and B >= R - 2 and 30.0 <= mean <= 95.0)
            or (R >= 170 and 120 <= G <= 195 and B <= 95 and R - B >= 100)
            or (mean >= 185.0 and hi - lo <= 30 and B <= R))
    foam = R > 215 and G > 215 and B > 215
    return grass > 0.5, water > 0.5, flower, road, foam


def new_ramps(old: dict[str, list[str]]) -> dict[str, list[str]]:
    return {k: richen(k, v) for k, v in old.items()}


if __name__ == "__main__":
    sys.path.insert(0, __import__("os").path.dirname(__file__))
    from finish import OLD_RAMPS  # noqa: E402
    new = new_ramps(OLD_RAMPS)
    if "--print" in sys.argv:
        for k, v in new.items():
            print(f'    "{k}": [{", ".join(repr(c).replace(chr(39), chr(34)) for c in v)}],')
    if "--swatch" in sys.argv:
        from PIL import Image
        out = sys.argv[sys.argv.index("--swatch") + 1]
        rows = list(OLD_RAMPS)
        im = np.zeros((len(rows) * 40, 11 * 32 * 2 + 16, 3), np.uint8)
        im[:] = 30
        for r, k in enumerate(rows):
            for j, c in enumerate(OLD_RAMPS[k]):
                im[r * 40 + 4:r * 40 + 36, j * 32:(j + 1) * 32] = _rgb(c)
            for j, c in enumerate(new[k]):
                im[r * 40 + 4:r * 40 + 36, 11 * 32 + 16 + j * 32:11 * 32 + 16 + (j + 1) * 32] = _rgb(c)
        Image.fromarray(im).save(out)
