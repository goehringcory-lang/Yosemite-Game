"""Valley Days OKLCh colour rule (promoted from tools/look_test/vivid.py,
Look Test C Stage 1).

Moves olive/khaki greens toward fresh spring green, cools shadows and warms
highlights along every ramp, boosts mid-tone chroma gently, and keeps every
ground/road/foam shader classifier intact so seasons, wind, snow, rivers and
RoadClear treat every colour the same as before.
"""
from __future__ import annotations

import numpy as np


def _lin(c: np.ndarray) -> np.ndarray:
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def _gam(c: np.ndarray) -> np.ndarray:
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)


def srgb_to_oklab(rgb: np.ndarray) -> np.ndarray:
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
    lab = lab.copy()
    for _ in range(24):
        bad = ~_in_gamut(lab)
        if not bad.any():
            break
        lab[bad, 1:] *= 0.94
    return _gam(oklab_to_lin(lab))


def _bell(x: np.ndarray, mid: float, width: float) -> np.ndarray:
    return np.exp(-((x - mid) / width) ** 2)


def _toward(h: np.ndarray, target: float, amount: np.ndarray) -> np.ndarray:
    d = (target - h + 180.0) % 360.0 - 180.0
    return h + d * amount


def vivid_lab(lab: np.ndarray) -> np.ndarray:
    L, a, b = np.moveaxis(lab, -1, 0)
    C = np.hypot(a, b)
    h = np.degrees(np.arctan2(b, a)) % 360.0
    grey = np.clip((C - 0.012) / 0.03, 0.0, 1.0)
    olive = _bell(h, 112.0, 26.0) * grey
    h = _toward(h, 134.0, 0.5 * olive)
    teal = _bell(h, 200.0, 22.0) * grey
    h = _toward(h, 208.0, 0.25 * teal)
    shade = np.clip((0.52 - L) / 0.3, 0.0, 1.0)
    light = np.clip((L - 0.68) / 0.25, 0.0, 1.0)
    h = _toward(h, 262.0, 0.15 * shade * (0.4 + 0.6 * grey))
    h = _toward(h, 85.0, 0.16 * light * grey)
    boost = 1.0 + (0.16 + 0.14 * _bell(L, 0.6, 0.22)) * (0.35 + 0.65 * grey)
    boost = boost + 0.10 * olive
    river = _bell(h, 228.0, 22.0) * grey
    boost = 1.0 + (boost - 1.0) * (1.0 - 0.85 * river)
    C = C * boost
    C = C * (1.0 - 0.22 * teal)
    C = np.where(C > 0.11, 0.11 + (C - 0.11) * 0.45, C)
    ca = np.where(grey < 1.0, (1.0 - grey) * (0.010 * shade), 0.0)
    cw = np.where(grey < 1.0, (1.0 - grey) * (0.010 * light), 0.0)
    L = L + 0.055 * _bell(L, 0.58, 0.2) + 0.03 * _bell(L, 0.42, 0.12) * grey
    L = L + 0.02 * olive * _bell(L, 0.55, 0.2)
    green = _bell(h, 140.0, 30.0) * grey
    L = L + 0.035 * green * _bell(L, 0.4, 0.1)
    hr = np.radians(h)
    a2 = C * np.cos(hr) + ca * np.cos(np.radians(262.0)) + cw * np.cos(np.radians(85.0))
    b2 = C * np.sin(hr) + ca * np.sin(np.radians(262.0)) + cw * np.sin(np.radians(85.0))
    return np.stack([L, a2, b2], axis=-1)


def classes(rgb: np.ndarray, include_road_foam: bool = True) -> np.ndarray:
    """Shader classification bits: water, grass, flower, and optionally road/foam."""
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
    bits = (water > 0.5).astype(int) | ((grass > 0.5).astype(int) << 1) | (flower.astype(int) << 2)
    if include_road_foam:
        r8, g8, b8 = r * 255.0, g * 255.0, b * 255.0
        mx8, mn8 = mx * 255.0, mn * 255.0
        mean8 = (r8 + g8 + b8) / 3.0
        road = (
            ((mx8 - mn8 <= 22.0) & (b8 >= r8 - 2.0) & (mean8 >= 30.0) & (mean8 <= 95.0))
            | ((r8 >= 170.0) & (g8 >= 120.0) & (g8 <= 195.0) & (b8 <= 95.0) & (r8 - b8 >= 100.0))
            | ((mean8 >= 185.0) & (mx8 - mn8 <= 30.0) & (b8 <= r8))
        )
        foam = (r8 >= 190.0) & (g8 >= 200.0) & (b8 >= 200.0)
        bits = bits | (road.astype(int) << 3) | (foam.astype(int) << 4)
    return bits


def _guarded(src: np.ndarray, include_road_foam: bool = True) -> np.ndarray:
    lab0 = srgb_to_oklab(src)
    want = classes(src, include_road_foam)
    out = oklab_to_srgb(vivid_lab(lab0))
    for t in (0.8, 0.6, 0.4, 0.2, 0.0):
        bad = classes(np.round(out * 255) / 255.0, include_road_foam) != want
        if not bad.any():
            break
        lab1 = vivid_lab(lab0[bad])
        out[bad] = oklab_to_srgb(lab0[bad] + (lab1 - lab0[bad]) * t)
    return out


_LUT: dict[tuple[int, bool], int] = {}


def vivid_rgb8(rgb: np.ndarray, include_road_foam: bool = True) -> np.ndarray:
    flat = rgb.reshape(-1, 3).astype(np.uint32)
    keys = (flat[:, 0] << 16) | (flat[:, 1] << 8) | flat[:, 2]
    uniq, inv = np.unique(keys, return_inverse=True)
    todo = np.array([k for k in uniq if (int(k), include_road_foam) not in _LUT], dtype=np.uint32)
    if len(todo):
        src = np.stack([(todo >> 16) & 255, (todo >> 8) & 255, todo & 255], axis=-1) / 255.0
        out = np.round(_guarded(src, include_road_foam) * 255.0).astype(np.uint32)
        for k, o in zip(todo, out):
            _LUT[(int(k), include_road_foam)] = int((o[0] << 16) | (o[1] << 8) | o[2])
    mapped = np.array([_LUT[(int(k), include_road_foam)] for k in uniq], dtype=np.uint32)[inv]
    res = np.stack([(mapped >> 16) & 255, (mapped >> 8) & 255, mapped & 255], axis=-1).astype(np.uint8)
    return res.reshape(rgb.shape)


def vivid_hex(h: str, include_road_foam: bool = True) -> str:
    rgb = np.array([[int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)]], dtype=np.uint8)
    o = vivid_rgb8(rgb, include_road_foam)[0]
    return "%02x%02x%02x" % tuple(int(v) for v in o)


## The far-view marker colour (assets/shaders/vista.gdshader `marker`,
## Photos.VISTA_MARKER): overlook sprites paint it wherever the distant view
## shows through, and both match it within 0.03, so it must never move.
VISTA_MARKER = np.array([0.137, 0.337, 0.475])


def is_vista_marker(rgb: np.ndarray) -> np.ndarray:
    return np.sqrt(((rgb[..., :3] / 255.0 - VISTA_MARKER) ** 2).sum(-1)) < 0.03


def vivid_rgba_image(arr: np.ndarray, include_road_foam: bool = True) -> np.ndarray:
    out = arr.copy()
    out[..., :3] = vivid_rgb8(arr[..., :3], include_road_foam)
    keep = is_vista_marker(arr)
    out[keep] = arr[keep]
    return out
