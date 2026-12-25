"""Puts the light on a painted view, the way the game's shader does
(assets/shaders/vista_picture.gdshader): the hour's sun and sky, the season's snow,
the haze of distance. Used to preview a view without the game.
"""
from __future__ import annotations

import json
import math
import os

import numpy as np
from PIL import Image

VISTAS = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "vistas"))
DEPTH_FAR = 120000.0  # metres: how bake.py packs the distance

# hour -> sun weights (dawn, morning, afternoon, dusk), sun colour, sky light, haze, sky top / middle / horizon
KEYS = [
	(0.0, (0, 0, 0.5, 0), (0.27, 0.32, 0.47), (0.055, 0.07, 0.125), (0.10, 0.13, 0.24), (0.02, 0.03, 0.09), (0.05, 0.07, 0.17), (0.10, 0.13, 0.26)),
	(4.8, (0, 0, 0.5, 0), (0.27, 0.32, 0.47), (0.055, 0.07, 0.125), (0.10, 0.13, 0.24), (0.02, 0.03, 0.09), (0.05, 0.07, 0.17), (0.10, 0.13, 0.26)),
	(5.6, (0.15, 0, 0, 0), (1.00, 0.50, 0.42), (0.26, 0.26, 0.42), (0.52, 0.40, 0.52), (0.16, 0.18, 0.40), (0.46, 0.36, 0.56), (0.96, 0.62, 0.52)),
	(6.3, (1.0, 0, 0, 0), (1.10, 0.62, 0.40), (0.36, 0.36, 0.52), (0.80, 0.62, 0.62), (0.22, 0.32, 0.62), (0.62, 0.56, 0.74), (1.00, 0.78, 0.60)),
	(7.4, (0.45, 0.6, 0, 0), (1.09, 0.88, 0.66), (0.42, 0.48, 0.68), (0.78, 0.80, 0.86), (0.20, 0.42, 0.78), (0.50, 0.68, 0.90), (0.90, 0.88, 0.84)),
	(9.0, (0, 1.0, 0, 0), (1.09, 0.98, 0.82), (0.43, 0.51, 0.72), (0.72, 0.82, 0.94), (0.16, 0.40, 0.80), (0.40, 0.64, 0.92), (0.78, 0.88, 0.96)),
	(12.5, (0, 0.3, 0.85, 0), (1.09, 0.99, 0.84), (0.45, 0.53, 0.74), (0.72, 0.83, 0.95), (0.14, 0.38, 0.80), (0.38, 0.62, 0.92), (0.76, 0.87, 0.96)),
	(15.5, (0, 0, 1.0, 0), (1.10, 0.97, 0.78), (0.43, 0.50, 0.72), (0.76, 0.82, 0.90), (0.15, 0.38, 0.78), (0.42, 0.63, 0.90), (0.84, 0.88, 0.90)),
	(17.6, (0, 0, 1.0, 0.1), (1.12, 0.88, 0.60), (0.38, 0.43, 0.70), (0.90, 0.78, 0.70), (0.16, 0.32, 0.70), (0.50, 0.58, 0.82), (1.00, 0.84, 0.66)),
	(18.7, (0, 0, 0.35, 0.8), (1.18, 0.66, 0.38), (0.36, 0.38, 0.62), (0.94, 0.62, 0.52), (0.14, 0.22, 0.56), (0.52, 0.42, 0.68), (1.02, 0.66, 0.44)),
	(19.4, (0, 0, 0, 0.75), (1.10, 0.46, 0.38), (0.28, 0.30, 0.54), (0.72, 0.46, 0.54), (0.09, 0.14, 0.42), (0.38, 0.30, 0.58), (0.92, 0.50, 0.46)),
	(20.2, (0, 0, 0, 0.1), (0.80, 0.40, 0.44), (0.16, 0.19, 0.38), (0.30, 0.26, 0.42), (0.05, 0.08, 0.26), (0.16, 0.16, 0.38), (0.44, 0.30, 0.44)),
	(21.0, (0, 0, 0.5, 0), (0.27, 0.32, 0.47), (0.055, 0.07, 0.125), (0.10, 0.13, 0.24), (0.02, 0.03, 0.09), (0.05, 0.07, 0.17), (0.10, 0.13, 0.26)),
	(24.0, (0, 0, 0.5, 0), (0.27, 0.32, 0.47), (0.055, 0.07, 0.125), (0.10, 0.13, 0.24), (0.02, 0.03, 0.09), (0.05, 0.07, 0.17), (0.10, 0.13, 0.26)),
]


def light(hour: float) -> dict:
	hour = hour % 24.0
	for a, b in zip(KEYS, KEYS[1:]):
		if a[0] <= hour <= b[0]:
			t = (hour - a[0]) / max(b[0] - a[0], 1e-6)
			mix = lambda i: tuple(np.asarray(a[i], float) * (1 - t) + np.asarray(b[i], float) * t)
			return {"w": mix(1), "sun": mix(2), "amb": mix(3), "haze": mix(4), "top": mix(5), "mid": mix(6), "low": mix(7),
				"night": hour < 5.2 or hour > 20.6}
	return light(12.0)


def sun_position(hour: float):
	"""Bearing and height (degrees) of the sun at an hour of a Sierra summer day."""
	t = (hour - 5.6) / (20.0 - 5.6)
	return 62.0 + t * 236.0, math.sin(max(0.0, min(1.0, t)) * math.pi) * 68.0 - 1.0


# snow line by season (spring, summer, fall, winter): snow shows where a pixel's
# snow value is above this
SNOW_LINE = [0.56, 0.86, 0.93, -0.1]
# a fall still runs where its permanence is above this
FALL_NEED = [0.0, 0.3, 0.74, 0.35]
ICE_LINE = [0.62, 2.0, 2.0, 0.28]  # lakes higher than this are frozen


def _smooth(a, b, x):
	t = np.clip((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


def _hash(x, y):
	x, y = np.mod(x * 123.34, 1.0), np.mod(y * 456.21, 1.0)
	k = x * (x + 45.32) + y * (y + 45.32)
	return np.mod((x + k) * (y + k), 1.0)


def _vnoise(x, y):
	"""The shader's vnoise."""
	ix, iy = np.floor(x), np.floor(y)
	fx, fy = x - ix, y - iy
	fx, fy = fx * fx * (3.0 - 2.0 * fx), fy * fy * (3.0 - 2.0 * fy)
	top = _hash(ix, iy) * (1 - fx) + _hash(ix + 1, iy) * fx
	foot = _hash(ix, iy + 1) * (1 - fx) + _hash(ix + 1, iy + 1) * fx
	return top * (1 - fy) + foot * fy


def _bayer(shape):
	m = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float64) / 16.0 - 0.47
	y, x = np.indices(shape)
	return m[y % 4, x % 4]


def view_size(vid: str) -> tuple[int, int]:
	"""How wide and tall a baked view is."""
	with open(os.path.join(VISTAS, vid, "view.json")) as f:
		return tuple(json.load(f)["size"])


def open_view(vid: str, box: tuple[int, int, int, int] | None = None) -> dict:
	"""A baked view (assets/vistas/<vid>/), unpacked for compose(): the whole
	of it, or the part inside box (x0, y0, x1, y1). A box may stand above the
	picture's top edge, where there is only more sky."""
	folder = os.path.join(VISTAS, vid)
	with open(os.path.join(folder, "view.json")) as f:
		meta = json.load(f)
	W, H = meta["size"]
	x0, y0, x1, y1 = box or (0, 0, W, H)
	x0, x1, y1 = max(0, x0), min(W, x1), min(H, y1)
	up = max(0, -y0)

	def layer(name: str) -> np.ndarray:
		im = Image.open(os.path.join(folder, name + ".webp")).convert("RGBA")
		a = np.asarray(im.crop((x0, y0 + up, x1, y1)), np.float32) / 255.0
		return np.pad(a, ((up, 0), (0, 0), (0, 0)))

	albedo, light_, terrain, water = (layer(n) for n in ("albedo", "light", "terrain", "water"))
	sun = light_.copy()
	sun[..., 3] = np.clip((sun[..., 3] * 255.0 - 1.0) / 254.0, 0.0, 1.0)
	rows = np.arange(y0, y1) + 0.5
	knee = (meta["top"] - meta["knee"]) * meta["vpx"]
	deg = np.where(rows <= knee, meta["top"] - rows / meta["vpx"], meta["knee"] - (rows - knee) / (meta["vpx"] * meta["squeeze"]))
	return {"albedo": albedo[..., :3], "land": albedo[..., 3] > 0.5, "sun": sun, "open": terrain[..., 0],
		"depth": terrain[..., 1] ** 2 * DEPTH_FAR, "snow": terrain[..., 2],
		"material": np.round(terrain[..., 3] * 255.0 / 32.0 - 1.0).astype(int),
		"fall": water[..., 0], "perm": water[..., 1], "mist": water[..., 2], "row_deg": deg,
		"az0": meta["az0"] + x0 / meta["hpx"], "hpx": meta["hpx"], "lit_near": meta.get("lit_near", False), "cloud_scale": meta.get("cloud_scale", 1.0)}


def compose(b: dict, hour: float, season: int = 1, haze_km: float = 30.0, cover: float = 0.45, bands: int = 5, tones: int = 18, dither: float = 1.0) -> np.ndarray:
	"""b: albedo (H,W,3), sun (H,W,4), open, depth (m), snow, material, fall,
	perm, mist, land, row_deg. Returns the lit picture, 0..1. `dither` softens
	the steps between tones (0 leaves flat planes)."""
	from scene import CLOUD, FOREST, MEADOW, ROCK, TREE, WATER
	L = light(hour)
	alb = b["albedo"].astype(np.float64).copy()
	mat = b["material"]
	land = b["land"]
	# (the cliffs and domes are flat planes, and so is the rock at your feet where it lies in the sun)
	cliff = land & (mat == ROCK) & ((b["depth"] > 56.0) | bool(b.get("lit_near")))
	dith = _bayer(land.shape) * dither * ~cliff
	d = np.where(land, b["depth"], 0.0).astype(np.float64)
	# the season: snow, and the meadows' colour
	snow = np.clip((b["snow"] - SNOW_LINE[season]) / 0.06, 0.0, 1.0)
	# (on the woods it lies along the boughs that catch the light)
	bough = (0.55 if season == 3 else 0.15) * (0.2 + 1.2 * _smooth(0.165, 0.235, b["albedo"] @ np.array([0.3, 0.55, 0.15])))
	snow = snow * np.where((mat == TREE) | (mat == FOREST), bough, 1.0) * (mat != WATER)
	# rock too steep to hold it stays bare, and on the slabs it hangs on in
	# ragged tongues (in broad patches on the rock at your feet); the granite
	# between is winter's, wet and grey
	rock = mat == ROCK
	row, column = np.indices(land.shape).astype(np.float64)
	cling = np.where(b["depth"] < 200.0,
		_vnoise(column / 41.0, row / 17.0) * 0.65 + _vnoise(column / 14.0, row / 6.0) * 0.35,
		_vnoise(column / 5.0, row / 16.0) * 0.6 + _vnoise(column / 2.0, row / 5.0) * 0.4)
	snow = snow * np.where(rock, b["snow"] > 0.02 + cling * 0.15, 1.0)
	if season == 3:
		grey = (alb @ np.array([0.3, 0.55, 0.15]))[..., None] * np.array([0.98, 1.0, 1.06])
		alb = np.where(rock[..., None], (alb * 0.6 + grey * 0.4) * 0.93, alb)
	if season == 2:
		alb[mat == MEADOW] = alb[mat == MEADOW] * np.array([1.18, 0.98, 0.72])
	elif season == 0:
		alb[mat == MEADOW] = alb[mat == MEADOW] * np.array([0.82, 1.06, 0.86])
	# a high lake lies under ice: snow blown into streaks, blue ice between them
	ice = (mat == WATER) & (b["fall"] < 0.01) & (b["perm"] > 0.9) & (b["snow"] > ICE_LINE[season])
	swept = _smooth(0.50, 0.60, _vnoise(column / 31.0, row / 3.4) * 0.65 + _vnoise(column / 11.0, row / 1.9) * 0.35)[..., None]
	alb = np.where(ice[..., None], np.array([0.90, 0.93, 0.98]) * (1 - swept) + np.array([0.60, 0.73, 0.83]) * swept, alb)
	direct = (b["sun"] * np.asarray(L["w"])[None, None, :]).sum(-1)
	# (the snow keeps its shape in full sun: a little greyer where it turns away)
	turned = 1.0 - np.clip(direct / max(np.sum(L["w"]), 0.01), 0.0, 1.0)
	alb = alb * (1 - snow[..., None]) + np.array([0.93, 0.95, 1.0]) * (1.0 - 0.2 * turned[..., None]) * snow[..., None]
	leafy = (mat == TREE) | (mat == FOREST)
	# the overlook itself stands in shade, a dark frame round the bright distance
	frame = np.clip((d - 140.0) / 420.0, 0.0, 1.0)
	if b.get("lit_near"):
		# a summit: the rock at your feet takes the sun too
		frame = np.ones_like(frame)
	direct = direct * (0.3 + 0.7 * frame)
	if bands:
		# flat planes of light, as a pixel painter lays them
		by = np.where(cliff, 2.0 * bands, bands)  # (finer on the cliffs, whose planes are laid already)
		direct = np.clip(np.floor(direct * by + 0.5 + dith * 0.3) / by, 0, 1)
	sun = np.asarray(L["sun"])
	amb = np.asarray(L["amb"])
	skyl = b["open"]
	if bands:
		by = np.where(cliff, 12.0, 6.0)
		skyl = np.floor(skyl * by + 0.5 + dith * 0.3) / by
	sky_light = (0.12 + 0.88 * skyl)[..., None] * amb
	# sunlit rock throws warm light back into the shade beside it
	bounce = sun * (0.07 * (1.0 - direct) * np.asarray(L["w"]).sum())[..., None]
	# (a sea of cloud is cool in the shade)
	cloud = (mat == CLOUD)[..., None]
	sky_light = np.where(cloud, sky_light * np.array([0.8, 1.0, 1.15]), sky_light)
	bounce = np.where(cloud, 0.0, bounce)
	col = alb * (sun * (direct * np.where(leafy | (mat == MEADOW), 1.15, 1.45))[..., None] + sky_light * (1.05 - 0.5 * direct)[..., None] + bounce)
	# water mirrors the sky
	w = (mat == WATER) & ~ice
	sky_ref = np.asarray(L["mid"]) * 0.55 + np.asarray(L["low"]) * 0.45
	col[w] = col[w] * 0.35 + sky_ref * 0.62 + sun * direct[w][..., None] * 0.08
	# white water and mist
	need = FALL_NEED[season]
	fa = b["fall"] * np.clip((b["perm"] - need) / 0.12 + 0.5, 0.0, 1.0)
	white = np.clip(amb * 1.25 + sun * (0.35 + 0.65 * direct[..., None]) * 0.8, 0, 1.2)
	col = col * (1 - fa[..., None]) + white * fa[..., None]
	ma = b["mist"] * 0.5
	col = col * (1 - ma[..., None]) + white * ma[..., None]
	grey = (col * np.array([0.3, 0.55, 0.15])).sum(-1, keepdims=True) * np.array([0.5, 0.48, 0.5])
	f3 = frame[..., None]
	col = (grey * (0.55 - 0.55 * f3) + col * (0.45 + 0.55 * f3)) * (0.62 + 0.38 * f3)
	# the air: far things fade toward the sky's blue, red light lost first
	beta = np.array([1.5, 1.0, 0.62]) / (haze_km * 1000.0)
	T = np.exp(-d[..., None] * beta)
	haze = np.asarray(L["haze"])
	col = col * T + haze * (1 - T)
	# a soft shoulder on the brightness alone, so sunlit granite glows warm
	# instead of burning to white; then richer colour
	lum = (col * np.array([0.3, 0.55, 0.15])).sum(-1, keepdims=True)
	col = col * ((1.0 - np.exp(-1.75 * lum)) / np.maximum(lum, 1e-4))
	lum = (col * np.array([0.3, 0.55, 0.15])).sum(-1, keepdims=True)
	col = np.clip(lum + (col - lum) * 1.22, 0.0, 1.0)
	col = col * col * (3.0 - 2.0 * col) * 0.45 + col * 0.55
	# the sky
	deg = b["row_deg"][:, None]
	t = np.clip(deg / 38.0, 0.0, 1.0)[..., None]
	sky = np.where(t < 0.35, np.asarray(L["low"]) * (1 - t / 0.35) + np.asarray(L["mid"]) * (t / 0.35),
		np.asarray(L["mid"]) * (1 - (t - 0.35) / 0.65) + np.asarray(L["top"]) * ((t - 0.35) / 0.65))
	sky = np.broadcast_to(sky, col.shape).copy()
	if "az0" in b and not L["night"]:
		# the sun's glow, where it stands at this hour
		saz, sel = sun_position(hour)
		W = land.shape[1]
		az = b["az0"] + (np.arange(W) + 0.5) / b["hpx"]
		dx = ((az - saz + 180.0) % 360.0 - 180.0)[None, :]
		dy = (b["row_deg"] - sel)[:, None] * 1.5
		r = np.hypot(dx, dy)
		glow = np.exp(-r / 14.0) * 0.55 + np.exp(-r / 3.0) * 0.5
		sky = sky + (np.asarray(L["sun"]) * 0.9 + 0.1) * glow[..., None]
		sky = np.where((r < 1.1)[..., None], np.array([1.0, 0.98, 0.9]), sky)
	if "clouds" in b:
		tone, ident, alpha = b["clouds"]
		H, W = land.shape
		near = b.get("cloud_scale", 1.0)
		cx = ((b["az0"] + (np.arange(W) + 0.5) / b["hpx"]) * near % 360.0 / 360.0 * tone.shape[1]).astype(int) % tone.shape[1]
		cy = np.clip(tone.shape[0] - 1 - (b["row_deg"] * near + 1.5) * 18.0, -1, tone.shape[0] - 1).astype(int)
		ok = cy >= 0
		t = tone[cy][:, cx]
		a = alpha[cy][:, cx] * ok[:, None] * (ident[cy][:, cx] < cover)
		lit = np.clip(np.asarray(L["sun"]) * 0.8 + np.asarray(L["amb"]) * 0.5, 0, 1.3)
		dark = np.asarray(L["amb"]) * 1.0 + np.asarray(L["low"]) * 0.32
		ccol = dark + (lit - dark) * t[..., None]
		fade = np.clip(b["row_deg"] / 6.0, 0.25, 1.0)[:, None]
		a = a * fade
		sky = sky * (1 - a[..., None]) + ccol * a[..., None]
	col = np.where(land[..., None], col, sky)
	col = np.clip(col, 0.0, 1.0)
	if tones:
		# a painter's handful of values: each colour keeps its hue, its
		# brightness snaps to steps
		lum = (col * np.array([0.3, 0.55, 0.15])).sum(-1, keepdims=True)
		q = np.floor(lum * tones + 0.5 + dith[..., None] * 0.22) / tones
		col = np.clip(col * (q / np.maximum(lum, 1e-4)), 0.0, 1.0)
	return col
