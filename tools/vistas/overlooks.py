#!/usr/bin/env python3
"""Paints the far views past the overlooks' rims (assets/shaders/vista.gdshader)
from the real Yosemite: the same lidar, land cover and rivers as the viewers'
pictures (bake.py), seen from where the overlook really stands.

Each overlook gets two pictures beside each other:

  vista.png      the land with the sun full on it. Its alpha says how much air
                 lies between (240 none, down to 80 all), so the far ranges fade
                 into the hour's own sky; 250 marks the sky, a plain blue here,
                 which the game repaints by the hour (OutdoorSky)
  vista_sun.png  how much sun reaches each pixel in the morning (green), in the
                 afternoon (blue) and at dusk (alpha), and at dawn together with
                 how readily snow lies there (red: 42 x dawn's step, plus snow's),
                 so the shader can move the light and the shadows through the
                 day and the snow through the year: Half Dome's face stays in the
                 shade until noon and is the last thing the sun leaves. Snow's top
                 step is a named waterfall instead, which the shader draws coming
                 down as hard as it runs that day, over the wall painted here

One painted pixel is one pixel of the game. Nothing is dithered: flat planes of
colour in the park's own colours (tools/look_test/vivid.py), as everything else
is painted (docs/LOOK_TEST.md).

  python3 tools/vistas/overlooks.py              every overlook
  python3 tools/vistas/overlooks.py glacier_point one
  python3 tools/vistas/overlooks.py half_dome --preview 7 11 16 19
                                      also /tmp/overlook_half_dome_<hour>.png

Needs numpy, pillow, numba, scipy and rasterio, and the network the first time
(the terrain is kept in tools/vistas/cache, which git ignores). It prints where
each landmark and waterfall landed: the falls go in the drop's material
(shader_parameter/falls), the landmarks in Photos.VISTAS.
"""
from __future__ import annotations

import hashlib
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
sys.path.insert(1, os.path.join(ROOT, "tools", "look_test"))

import bake  # noqa: E402
import cast  # noqa: E402
import geo  # noqa: E402
import look  # noqa: E402
import scene as S  # noqa: E402
import vivid  # noqa: E402

# where each overlook stands and how its picture is framed: az = the bearings at
# its left and right edges, size in pixels, level = the row of the level line,
# vpx = pixels per degree up and down (across is size / az), near = how far off
# the land starts to be drawn (metres; what's nearer is the rim itself), eye_h =
# how high over the rock the eye is (well up, so the slope below the rim opens
# out instead of filling the corners), seek = how far to look for the spot that
# sees the most
OVERLOOKS = {
	"half_dome": dict(out="assets/sprites/half_dome/vista.png", lonlat=(-119.53360, 37.74603), az=(285, 395), size=(1320, 792),
		level=236, vpx=13.4, near=20.0, eye_h=10.0, falls=[],
		find=["north_dome", "basket_dome", "mt_watkins", "mt_hoffmann", "clouds_rest", "washington_column"]),
	"glacier_point": dict(out="assets/sprites/glacier/vista.png", lonlat=(-119.5735, 37.7309), az=(312, 491), size=(1960, 660),
		level=128, vpx=12.0, near=150.0, eye_h=70.0, seek=130.0, falls=["yosemite_falls", "vernal_fall", "nevada_fall"],
		find=["yosemite_falls", "yosemite_point", "north_dome", "royal_arches", "washington_column", "half_dome", "clouds_rest", "mt_broderick", "liberty_cap",
			"vernal_fall", "nevada_fall", "mt_starr_king"]),
	"tunnel_view": dict(out="assets/sprites/valley/tunnel_vista.png", lonlat=(-119.67730, 37.71555), az=(38, 112), size=(1104, 620),
		level=316, vpx=17.0, near=420.0, eye_h=55.0, seek=60.0, falls=["bridalveil_fall"],
		sheer={"bridalveil_fall": (751, 300, 747, 376, 3, 7)},
		find=["el_capitan", "nose", "half_dome", "clouds_rest", "sentinel_dome", "cathedral_rocks", "bridalveil_fall", "leaning_tower"]),
	"dewey_point": dict(out="assets/sprites/glacier/dewey_vista.png", lonlat=(-119.65017, 37.70400), az=(-52, 90), size=(1640, 660),
		level=150, vpx=13.0, near=150.0, eye_h=70.0, seek=60.0, falls=["ribbon_fall"],
		find=["el_capitan", "nose", "ribbon_fall", "bridalveil_fall", "cathedral_rocks", "half_dome", "eagle_peak", "clouds_rest"]),
	"clouds_rest": dict(out="assets/sprites/clouds_rest/vista.png", lonlat=(-119.4892, 37.7678), az=(182, 319), size=(1640, 1000),
		level=556, vpx=16.0, near=40.0, eye_h=10.0, seek=60.0, falls=[],
		find=["half_dome", "glacier_point", "el_capitan", "north_dome", "mt_watkins", "sentinel_rock"]),
}

# mean brightness of the sunlit land, so the views sit with each other, and of
# its rock: pale, but short of white, so every plane and stain on it shows
LAND_LEVEL = 0.50
ROCK_LEVEL = 0.83
# the light the land is painted in: late morning
HOUR = 11.0
# a plain sky blue (one of outdoor_sky.gdshader's), and the alpha that marks sky
SKY = (92, 156, 220)
SKY_ALPHA = 250
# the land's alpha: this with no air before it, less by up to AIR_SPAN
LAND_ALPHA = 240
AIR_SPAN = 160
# how far off (metres) the air hides about two thirds of what's there
AIR_M = 30000.0
# steps of sunlight a painter would lay (dawn's, which share a channel with the
# snow, and the other hours', finer, so the planes of a cliff turn one by one),
# and of snow; and the step after snow's last, which marks a named fall
SUN_STEPS = 5
FINE_STEPS = 10
SNOW_STEPS = 40
FALL_STEP = SNOW_STEPS + 1


def scene(name: str, log=print) -> dict:
	"""The overlook's land, ray by ray, kept in the cache between runs."""
	v = OVERLOOKS[name]
	w, h = v["size"]
	path = os.path.join(HERE, "cache", "overlook_%s.npz" % name)
	key = repr(sorted((k, x) for k, x in v.items() if k not in ("out", "falls", "sheer", "find")))
	# (kept only as long as nothing that paints it has changed)
	for tool in ("bake.py", "cast.py", "crags.py", "hydro.py", "paint.py", "scene.py"):
		with open(os.path.join(HERE, tool), "rb") as f:
			key += hashlib.md5(f.read()).hexdigest()
	if os.path.exists(path):
		kept = np.load(path, allow_pickle=True)
		if str(kept["key"]) == key:
			return {k: kept[k][()] if kept[k].shape == () else kept[k] for k in kept.files}
	ex, ey = geo.utm(*v["lonlat"])
	terrain = cast.Terrain(ex, ey)
	az0, az1 = v["az"]
	moved = bake.best_eye(terrain, ex, ey, az0, az1, v.get("seek", 0.0), v["eye_h"], log)
	if moved != (ex, ey):
		ex, ey = moved
		terrain = cast.Terrain(ex, ey)
	top = v["level"] / v["vpx"]
	proj = cast.Proj(az0=az0, az1=az1, hpx=w / float(az1 - az0), vpx=v["vpx"], top=top, bottom=top - h / v["vpx"],
		knee=v.get("knee", -90.0), squeeze=1.0)
	log("%s: %d x %d, %.0f to %.0f degrees up, %.2f pixels a degree" % (name, proj.width, proj.height, proj.bottom, top, proj.hpx))
	sc, b = bake.bake(ex, ey, proj, eye_h=v["eye_h"], near=v["near"], terrain=terrain, clear=v["near"], log=log)
	view = {"targets": [{"id": t, "bearing": 0.0, "mi": 0.0, "floor": False, "fall": False} for t in v["find"]]}
	b["anchors"] = bake.anchors(view, b, proj, terrain, sc.eye, log)
	b = {k: x for k, x in b.items() if x is not None}
	np.savez(path, key=key, **b)
	return b


def full_sun(b: dict) -> np.ndarray:
	"""The land with the sun on all of it (0..1): what the light then takes away."""
	weights = np.asarray(look.light(HOUR)["w"], float).sum()
	lit = {k: x for k, x in b.items() if k not in ("clouds", "az0")}
	lit["lit_near"] = True
	lit["sun"] = np.ones_like(b["sun"]) / max(weights, 1e-6)
	lit["fall"] = lit["mist"] = np.zeros_like(b["fall"])  # (laid on after, and by the shader)
	# hollows stay a little darker than ribs in any light
	lit["albedo"] = b["albedo"] * (0.66 + 0.34 * np.clip(b["open"], 0.0, 1.0))[..., None]
	img = look.compose(lit, HOUR, haze_km=1e6, dither=0.0, tones=0)
	land, mat = b["land"], b["material"]
	rock = land & (mat == S.ROCK)
	lum = (img * np.array([0.299, 0.587, 0.114])).sum(-1)
	img = img * (LAND_LEVEL / max(lum[land].mean(), 1e-6))
	if rock.any():
		img[rock] *= ROCK_LEVEL / max(np.median((img[rock] * np.array([0.299, 0.587, 0.114])).sum(-1)), 1e-6)
	img = np.clip(img, 0.0, 1.0)
	lab = vivid.srgb_to_oklab(img)
	white = cascades(b)
	# the Sierra's pale granite, a little warm where it weathers
	# (and a touch rosy: the sky's blue shade over plain buff would turn it green)
	lab[rock, 1:] = lab[rock, 1:] * 0.66 + np.array([0.009, 0.002])
	# the woods a touch lighter and yellower, as Tunnel View's are
	woods = (mat == S.TREE) | (mat == S.FOREST)
	lab[woods, 0] = lab[woods, 0] * 1.02 + 0.018
	lab[woods, 1:] += np.array([0.004, 0.006])
	# clear snowmelt over pale stones, a green blue
	water = mat == S.WATER
	lab[water, 1:] = np.array([-0.055, -0.035])
	# grass and brush in the park's spring green
	grass = (mat == S.MEADOW) | (mat == S.SCRUB)
	chroma = np.hypot(lab[..., 1], lab[..., 2])
	hue = math.radians(126.0)
	lab[grass, 1] = lab[grass, 1] * 0.35 + 0.65 * chroma[grass] * math.cos(hue)
	lab[grass, 2] = lab[grass, 2] * 0.35 + 0.65 * chroma[grass] * math.sin(hue)
	lab[white] = np.array([0.975, 0.0, -0.004])
	for fall in b["sheer"]:
		wet_rock(lab, rock, fall)
	lab = planes(lab, rock & ~white)
	return np.clip(vivid.oklab_to_srgb(lab), 0.0, 1.0)


def named_falls(b: dict) -> np.ndarray:
	"""Where the view's named falls come down (b["named"], where each one is), two
	pixels wide at least, so they read as white threads from across the Valley."""
	rows, cols = np.indices(b["fall"].shape)
	near = np.zeros(b["fall"].shape, bool)
	for x, y in b["named"]:
		near |= (np.abs(cols - x) < 26) & (np.abs(rows - y) < 90)
	water = _widened(b, near & (b["fall"] > 0.3) & ~_sheer(b))
	for fall in b["sheer"]:
		off, wide, on = _beside(b["fall"].shape, fall)
		water |= on & (np.abs(off) <= wide * 0.5)
	return water


def _sheer(b: dict) -> np.ndarray:
	"""Round the falls that are drawn by hand: the elevation model's own fall
	line, a slope down a smoothed cliff, isn't used there."""
	around = np.zeros(b["fall"].shape, bool)
	for fall in b["sheer"]:
		off, _wide, _on = _beside(b["fall"].shape, fall)
		rows = np.indices(off.shape)[0]
		around |= (np.abs(off) < 40) & (rows > fall[1] - 20) & (rows < fall[3] + 30)
	return around


def _beside(shape: tuple, fall: tuple) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
	"""For a sheer fall (top x, y, foot x, y, wide at the top and the foot):
	how far each pixel is to the side of it, how wide it is on that row, and
	the rows it comes down."""
	rows, cols = np.indices(shape)
	x0, y0, x1, y1, w0, w1 = fall
	t = (rows - y0) / float(y1 - y0)
	return cols - np.floor(x0 + (x1 - x0) * np.clip(t, 0.0, 1.0) + 0.5), w0 + (w1 - w0) * np.clip(t, 0.0, 1.0), (t >= 0.0) & (t <= 1.0)


def wet_rock(lab: np.ndarray, rock: np.ndarray, fall: tuple) -> None:
	"""The dark wet hollow a sheer fall has worn for itself, in streaks that
	hang from its lip, so the white water stands out against pale granite in
	the sun."""
	off, wide, _on = _beside(rock.shape, fall)
	rows, cols = np.indices(rock.shape)
	x0, y0, _x1, y1, _w0, _w1 = fall
	t = (rows - y0) / float(y1 - y0)
	streak = np.random.default_rng(int(x0)).random(rock.shape[1])
	reach = wide * 1.5 + 6.0 + 8.0 * np.clip(t, 0.0, 1.0) + 9.0 * streak[cols]
	ends = np.clip((t + 0.05 + 0.10 * streak[cols]) / 0.12, 0.0, 1.0) * np.clip((1.12 - 0.35 * streak[cols] * np.abs(off) / 12.0 - t) / 0.15, 0.0, 1.0)
	dark = np.clip(1.25 * (1.0 - np.abs(off) / reach), 0.0, 1.0) * ends * rock
	lab[..., 0] -= 0.22 * dark
	lab[..., 1:] = lab[..., 1:] * (1.0 - 0.6 * dark[..., None]) + np.array([-0.004, -0.016]) * dark[..., None]


def cascades(b: dict) -> np.ndarray:
	"""The other white water that runs most of the year: the rivers' steps."""
	return _widened(b, (b["fall"] > 0.3) & (b["perm"] > 0.3) & ~_sheer(b)) & ~named_falls(b)


def _widened(b: dict, water: np.ndarray) -> np.ndarray:
	return water | (np.roll(water, 1, axis=1) & b["land"] & (b["depth"] < 6000.0))


def planes(lab: np.ndarray, rock: np.ndarray) -> np.ndarray:
	"""Flat planes: the rock's lightness and colour in a painter's few steps,
	each pixel that differs from most of its neighbours settled among them."""
	step = np.array([0.030, 0.016, 0.016])
	ids = np.round(lab / step).astype(np.int64)
	key = (ids[..., 0] + 200) * 1000000 + (ids[..., 1] + 200) * 1000 + (ids[..., 2] + 200)
	for _ in range(2):
		around = np.stack([np.roll(key, (dy, dx), (0, 1)) for dy in (-1, 0, 1) for dx in (-1, 0, 1)])
		ordered = np.sort(around, axis=0)
		same = np.ones_like(ordered)
		for i in range(1, 9):
			same[i] = np.where(ordered[i] == ordered[i - 1], same[i - 1] + 1, 1)
		best = np.argmax(same, axis=0)
		most = np.take_along_axis(ordered, best[None], 0)[0]
		count = np.take_along_axis(same, best[None], 0)[0]
		whole = np.stack([np.roll(rock, (dy, dx), (0, 1)) for dy in (-1, 0, 1) for dx in (-1, 0, 1)]).all(0)
		key = np.where(whole & (count >= 4), most, key)
	flat = np.stack([key // 1000000 - 200, key // 1000 % 1000 - 200, key % 1000 - 200], -1) * step
	return np.where(rock[..., None], flat, lab)


def sun_map(b: dict) -> np.ndarray:
	"""How much sun each pixel has at dawn, morning, afternoon and dusk (0..1),
	in flat steps."""
	steps = np.array([SUN_STEPS, FINE_STEPS, FINE_STEPS, FINE_STEPS])
	sun = np.floor(np.clip(b["sun"].astype(np.float64), 0.0, 1.0) * steps + 0.5) / steps
	# white water is bright in any light, and a river mirrors the sky
	sun[cascades(b)] = 1.0
	river = b["material"] == S.WATER
	sun[river] = np.maximum(sun[river], 0.6)
	return sun


def snow_map(b: dict, rgb: np.ndarray) -> np.ndarray:
	"""0 where snow never lies (walls, water, the undersides of the trees),
	else 1 to SNOW_STEPS: the higher, the sooner it comes and the later it goes;
	and FALL_STEP down the named falls."""
	mat = b["material"]
	snow = 1 + np.floor(np.clip(b["snow"], 0.0, 1.0) * (SNOW_STEPS - 1) + 0.5).astype(int)
	never = (b["snow"] <= 0.0) | (mat == S.WATER) | cascades(b) | ~b["land"]
	# trees carry it on the side that takes the light
	lum = (rgb * np.array([0.299, 0.587, 0.114])).sum(-1)
	tree = (mat == S.TREE) | (mat == S.FOREST)
	never |= tree & (lum < np.median(lum[tree]) if tree.any() else False)
	return np.where(named_falls(b), FALL_STEP, np.where(never, 0, snow))


def air_map(b: dict) -> np.ndarray:
	"""How much of the land the air hides (0..1), in flat steps."""
	d = np.where(b["land"], b["depth"], 0.0).astype(np.float64)
	return np.round((1.0 - np.exp(-d / AIR_M)) * 20.0) / 20.0


def falls_of(name: str, b: dict) -> list[list[float]]:
	"""Each named waterfall in the picture: top x, y, bottom x, y."""
	out = []
	for tid in OVERLOOKS[name]["falls"]:
		x, y, _m, _bearing, hidden = b["anchors"][tid]
		rr, cc = np.nonzero(named_falls(b))
		near = (np.abs(cc - x) < 26) & (np.abs(rr - y) < 90)
		if hidden or near.sum() < 4:
			print("  %s: not in the picture" % tid)
			continue
		rr, cc = rr[near], cc[near]
		top, foot = rr <= rr.min() + 2, rr >= rr.max() - 2
		out.append([float(np.median(cc[top])), float(rr.min()), float(np.median(cc[foot])), float(rr.max())])
		print("  %s: %s, %.1f wide" % (tid, out[-1], near.sum() / max(rr.max() - rr.min() + 1, 1)))
	return out


def preview(name: str, land_rgb: np.ndarray, sun: np.ndarray, air: np.ndarray, land: np.ndarray, hour: float) -> None:
	"""Roughly how the game lights it, to look at without running it."""
	light = look.light(hour)
	w = np.asarray(light["w"], float)
	direct = (sun * w).sum(-1) / max(w.sum(), 1e-6)
	shade = np.array([0.42, 0.48, 0.66])
	tint = np.asarray(light["sun"], float) / 1.09
	img = land_rgb * (shade + (tint - shade) * direct[..., None])
	img = img + (np.asarray(light["low"], float) * 0.8 - img) * air[..., None]
	img = np.where(land[..., None], img, np.asarray(light["mid"], float))
	Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save("/tmp/overlook_%s_%04.1f.png" % (name, hour))


def paint(name: str, previews: list[float]) -> None:
	b = scene(name)
	b["named"] = [b["anchors"][t][:2] for t in OVERLOOKS[name]["falls"] if not b["anchors"][t][4]]
	b["sheer"] = list(OVERLOOKS[name].get("sheer", {}).values())
	land = b["land"]
	rgb, sun, air = full_sun(b), sun_map(b), air_map(b)
	for tid, a in b["anchors"].items():
		print("  %-20s x %6.1f  y %6.1f  %5.1f km%s" % (tid, a[0], a[1], a[2] / 1000.0, "  hidden" if a[4] else ""))
	falls_of(name, b)
	out = os.path.join(ROOT, OVERLOOKS[name]["out"])
	os.makedirs(os.path.dirname(out), exist_ok=True)
	pic = np.zeros(land.shape + (4,), np.uint8)
	pic[..., :3] = (rgb * 255.0 + 0.5).astype(np.uint8)
	pic[..., 3] = (LAND_ALPHA - air * AIR_SPAN + 0.5).astype(np.uint8)
	pic[~land] = SKY + (SKY_ALPHA,)
	Image.fromarray(pic, "RGBA").save(out)
	light = (np.where(land[..., None], sun, 1.0) * 255.0 + 0.5).astype(np.uint8)
	light[..., 0] = (sun[..., 0] * SUN_STEPS + 0.5).astype(int) * (FALL_STEP + 1) + snow_map(b, rgb)
	light[..., 3] = np.maximum(light[..., 3], 1)  # (never clear, or the importer bleeds the colours)
	Image.fromarray(light, "RGBA").save(out.replace(".png", "_sun.png"))
	print("%s: sky down to row %d" % (OVERLOOKS[name]["out"], int((~land).any(axis=1).nonzero()[0].max()) + 1 if (~land).any() else 0))
	for hour in previews:
		preview(name, rgb, sun, air, land, hour)


def main() -> None:
	args = sys.argv[1:]
	hours = []
	if "--preview" in args:
		i = args.index("--preview")
		hours = [float(a) for a in args[i + 1:]]
		args = args[:i]
	for name in args or list(OVERLOOKS):
		paint(name, hours)


if __name__ == "__main__":
	main()
