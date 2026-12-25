"""The views through the rooms' windows: the baked panoramas cut down to the
size of a window pane.

    python3 tools/vistas/windows.py [name ...]     # writes assets/vistas/window_<name>/
    python3 tools/vistas/windows.py --preview OUT.png

A pane is 50 to 270 pixels across, so each view is the piece of a bigger one
(tools/vistas/bake.py) that a window would frame, averaged down about 5 to 1.
The game lights it like any other view (VistaPicture, in RoomWindows), so the
sun, snow, cloud and stars outside a window are the day's own. Which rooms
look out on which is in tools/hubs/ahwahnee32/pictures.py (OUTLOOKS).
"""
from __future__ import annotations

import json
import os
import sys

import numpy as np
from PIL import Image

import look
from look import VISTAS

CACHE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "cache")

# Places the game has no other view from: baked just for this, into the cache.
SOURCES = {
	"from_wawona": dict(title="From Wawona Meadow", lonlat=(-119.6570, 37.5345), az=(-10, 130), top=30.0, seek=60, find=[]),
}

# name -> the view it's cut from, the piece of it (x0, y0, x1, y1; a negative
# y0 is more sky), and how many of its pixels go into one, across and down
WINDOWS = {
	"ahwahnee": ("story_ahwahnee", (0, 0, 1200, 810), (5, 6)),
	"village": ("story_village", (276, 0, 1836, 690), (5, 6)),
	"curry": ("story_curry", (0, 90, 1320, 990), (5, 6)),
	"glacier_point": ("glacier_point", (1500, -22, 3300, 536), (5, 6)),
	"el_portal": ("story_el_portal", (0, -190, 1200, 430), (4, 5)),
	"tuolumne": ("vista_pothole_dome", (0, -12, 2075, 438), (5, 6)),
	"wawona": ("from_wawona", (0, 0, 1440, 660), (5, 6)),
}
# The clouds (assets/vistas/clouds.webp) are painted for the full views; out of
# a window they're drawn this many times nearer, so they keep their shape.
CLOUD_SCALE = 0.4


def grove(w: int = 256, h: int = 80) -> tuple[dict, dict]:
	"""The Mariposa Grove's museum stands among the big trees, too close for
	any map of the land: their trunks, painted here a layer at a time, the far
	ones pale in the dusty light."""
	from scene import FOREST, MEADOW, TREE
	rng = np.random.default_rng(11)
	yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
	albedo = np.zeros((h, w, 3), np.float32) + np.array([0.15, 0.22, 0.10])
	sun = np.zeros((h, w, 4), np.float32) + 0.35
	depth = np.full((h, w), 9000.0, np.float32)
	kind = np.full((h, w), FOREST)
	# the woods behind, in tiers, with light between the crowns
	for k in range(90):
		x, y, r = rng.uniform(0, w), rng.uniform(0, h * 0.72), rng.uniform(4, 11)
		crown = ((xx - x) / r) ** 2 + ((yy - y) / (r * 1.7)) ** 2 < 1
		albedo[crown] = np.array([0.14, 0.215, 0.09]) * rng.uniform(0.7, 1.25)
		sun[crown] = np.array([0.5, 1.0, 1.0, 0.5]) * rng.uniform(0.15, 0.9)
	ground = h * 0.80 + np.sin(xx / 23.0) * 1.6
	floor = yy > ground
	albedo[floor] = np.array([0.38, 0.27, 0.16])
	sun[floor] = np.where(np.sin(xx * 0.21 + yy * 0.9) + np.sin(xx * 0.057) > 0.5, 0.9, 0.2)[floor][:, None]
	depth[floor] = 2500.0
	kind[floor] = MEADOW
	for near, count in ((0.0, 13), (0.45, 8), (1.0, 4)):
		for k in range(count):
			x = (k + rng.uniform(0.15, 0.85)) * w / count
			half = (1.3 + 7.5 * near) * rng.uniform(0.8, 1.25)
			foot = h * (0.79 + 0.12 * near)
			wide = half * (1.0 + 0.55 * np.exp(-np.maximum(foot - yy, 0.0) / (3.0 + 7.0 * near)))
			u = (xx - x) / wide
			trunk = (np.abs(u) < 1.0) & (yy < foot)
			flute = 1.0 + 0.16 * np.sin(u * 9.0 + x) * near
			# (dark enough that the shader's boughs of snow pass them by)
			albedo[trunk] = (np.array([0.27, 0.13, 0.075]) * flute[..., None])[trunk]
			# morning from the right (east), afternoon from the left
			shade = np.clip(0.5 + 0.75 * u, 0.0, 1.0)
			sun[trunk] = np.stack([shade * 0.4, shade, 1.0 - shade, (1.0 - shade) * 0.4], axis=-1)[trunk]
			depth[trunk] = 7000.0 * (1.0 - near) + 300.0
			kind[trunk] = TREE
	b = {"albedo": albedo, "land": np.ones((h, w), bool), "sun": np.clip(sun, 0.0, 1.0), "open": np.full((h, w), 0.6, np.float32),
		"depth": np.sqrt(depth / look.DEPTH_FAR), "snow": np.where(floor, 0.75, 0.30).astype(np.float32), "material": kind,
		"fall": np.zeros((h, w), np.float32), "perm": np.zeros((h, w), np.float32), "mist": np.zeros((h, w), np.float32)}
	meta = {"title": "Among the big trees", "az0": 0.0, "az1": round(w / 2.4, 4), "hpx": 2.4, "vpx": 3.0, "top": 20.0, "bottom": round(20.0 - h / 3.0, 4),
		"knee": -14.0, "squeeze": 0.5, "size": [w, h], "horizon_row": 60.0, "eye": {"lon": -119.6014, "lat": 37.5145, "elevation_m": 1700},
		"top_land": True, "anchors": {}, "lit_near": True, "cloud_scale": CLOUD_SCALE, "from": ""}
	return b, meta


def cut(name: str) -> tuple[dict, dict]:
	"""The layers and the facts (view.json) of one window's view."""
	if name == "grove":
		return grove()
	vid, (x0, y0, x1, y1), (across, down) = WINDOWS[name]
	folder = _source(vid)
	b = look.open_view(folder, (x0, y0, x1, y1))
	h, w = (y1 - y0) // down, (x1 - x0) // across
	land = b["land"].astype(np.float32)

	def mean(a: np.ndarray, weight: np.ndarray) -> np.ndarray:
		"""Each block's average, by weight."""
		k = weight[:h * down, :w * across]
		k = k if a.ndim == 2 else k[..., None]
		blocks = (h, down, w, across)
		total = (a[:h * down, :w * across] * k).reshape(blocks + a.shape[2:]).sum(axis=(1, 3))
		return total / np.maximum(k.reshape(blocks + k.shape[2:]).sum(axis=(1, 3)), 1e-6)

	cover = mean(land, np.ones_like(land))
	kinds = [mean((b["material"] == m).astype(np.float32), land) for m in range(7)]
	out = {
		"albedo": mean(b["albedo"], land), "land": cover > 0.5, "sun": mean(b["sun"], land), "open": mean(b["open"], land),
		"depth": mean(np.sqrt(b["depth"] / look.DEPTH_FAR), land), "snow": mean(b["snow"], land),
		"material": np.argmax(np.stack(kinds), axis=0),
		# (a fall's mist is only a smudge at this size)
		"fall": mean(b["fall"], np.ones_like(land)), "mist": np.zeros((h, w), np.float32),
		"perm": mean(b["perm"], b["fall"] + 1e-3),
	}
	# a fall is a pixel or two across here: enough of it to see
	out["fall"] = np.clip(out["fall"] * 2.6, 0.0, 1.0)
	with open(os.path.join(VISTAS, folder, "view.json")) as f:
		src = json.load(f)
	top = src["top"] - y0 / src["vpx"]
	meta = {"title": src["title"], "az0": round(src["az0"] + x0 / src["hpx"], 4), "az1": round(src["az0"] + x1 / src["hpx"], 4),
		"hpx": src["hpx"] / across, "vpx": src["vpx"] / down, "top": round(top, 4), "bottom": round(src["top"] - y1 / src["vpx"], 4),
		"knee": src["knee"], "squeeze": src["squeeze"], "size": [w, h], "horizon_row": round(top * src["vpx"] / down, 2),
		"eye": src["eye"], "top_land": False, "anchors": {}, "lit_near": True, "cloud_scale": CLOUD_SCALE, "from": vid}
	assert meta["bottom"] >= src["knee"], "%s reaches below the knee, where the view is squeezed" % name
	return out, meta


def _source(vid: str) -> str:
	"""The folder a view is in, baked first when it's one of SOURCES."""
	if vid not in SOURCES:
		return os.path.join(VISTAS, vid)
	folder = os.path.join(CACHE, vid)
	if not os.path.exists(os.path.join(folder, "view.json")):
		import bake
		spot = SOURCES[vid]
		bake.export(vid, dict(spot, **{"from": spot["az"][0], "to": spot["az"][1], "targets": []}), out=folder)
	return folder


def write(name: str) -> None:
	b, meta = cut(name)
	folder = os.path.join(VISTAS, "window_" + name)
	os.makedirs(folder, exist_ok=True)
	sun = _steps(b["sun"], 16)
	sun[..., 3] = (1.0 + 254.0 * sun[..., 3]) / 255.0
	depth = np.where(b["land"], b["depth"], 1.0)
	_save(folder, "albedo", np.dstack([_steps(b["albedo"], 32), b["land"].astype(np.float32)]))
	_save(folder, "light", sun)
	_save(folder, "terrain", np.dstack([_steps(b["open"], 32), depth, _steps(b["snow"], 32), (b["material"].astype(np.float32) + 1.0) * 32.0 / 255.0]))
	_save(folder, "water", np.dstack([_steps(b["fall"], 8), _steps(b["perm"], 16), _steps(b["mist"], 8)]))
	with open(os.path.join(folder, "view.json"), "w") as f:
		json.dump(meta, f, indent="\t")
		f.write("\n")
	print("window_%s: %d x %d" % (name, *meta["size"]))


def _steps(a: np.ndarray, n: int) -> np.ndarray:
	return np.round(np.clip(a, 0.0, 1.0) * (n - 1)) / (n - 1)


def _save(folder: str, part: str, a: np.ndarray) -> None:
	im = Image.fromarray(np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8))
	im.save(os.path.join(folder, part + ".webp"), "WEBP", lossless=True, method=6, exact=True)


def preview(path: str) -> None:
	"""Every window's view at noon, sunset and in winter, twice life size."""
	rows = []
	for name in [*WINDOWS, "grove"]:
		each = [look.compose(look.open_view("window_" + name), hour, season, bands=5, tones=18, dither=0.0) for hour, season in ((11.0, 1), (18.6, 1), (11.0, 3))]
		rows.append(np.concatenate([np.pad(a, ((0, 4), (0, 4), (0, 0))) for a in each], axis=1))
	wide = max(r.shape[1] for r in rows)
	a = np.concatenate([np.pad(r, ((0, 0), (0, wide - r.shape[1]), (0, 0))) for r in rows])
	im = Image.fromarray((a * 255).astype(np.uint8))
	im.resize((im.width * 2, im.height * 2), Image.NEAREST).save(path)


if __name__ == "__main__":
	if sys.argv[1:2] == ["--preview"]:
		preview(sys.argv[2])
	else:
		for window in sys.argv[1:] or [*WINDOWS, "grove"]:
			write(window)
