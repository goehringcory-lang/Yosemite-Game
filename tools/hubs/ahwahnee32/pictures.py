"""The pictures in the park's rooms, painted from the real views: the
paintings and photographs that hang on the walls, and what shows through the
windows.

Each is cut from one of the views baked from the park's terrain
(assets/vistas/, tools/vistas/bake.py), lit for its own hour and season by
tools/vistas/look.py, and painted down to the size of its frame, one stroke a
pixel. Oils keep a painter's handful of colours under a warm varnish;
photographs are silver prints taken through a red filter, so the sky goes dark
over the granite.

What hangs where is in ROOMS, in the order a room's specs list their frames;
the Ahwahnee's are there too. EASELS has what stands on the studios' easels,
and POSTCARDS, PANEL and MANTEL the small ones. OUTLOOKS says what each room's
windows look out on.

    python3 tools/hubs/ahwahnee32/pictures.py OUT.png   # every framed picture on one sheet, 3 times its size
"""
from __future__ import annotations

import functools
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.append(os.path.join(HERE, "..", "..", "vistas"))
import look  # noqa: E402

SPRING, SUMMER, FALL, WINTER = 0, 1, 2, 3
LUMA = np.array([0.30, 0.55, 0.15])

# A picture: the view, the middle of the picture in that view's pixels, how
# many of its pixels wide, the hour, the season, and how much cloud there is.
Shot = tuple

ROOMS: dict[str, list[Shot]] = {
	"welcome_center": [
		("story_el_cap_meadow", 700, 560, 1080, 16.5, SUMMER, 0.35),
		("story_village", 1240, 350, 600, 9.5, SPRING, 0.4),
	],
	# prints over the park's story
	"yosemite_museum": [
		("north_dome", 1170, 290, 760, 16.0, SUMMER, 0.35),
		("story_village", 1230, 350, 660, 9.0, SPRING, 0.2),
		("vista_tunnel_view", 500, 330, 700, 9.0, WINTER, 0.5),
	],
	# the Adams family's studio: his prints, and an oil by Harry Best
	"bests_studio": [
		("story_ahwahnee", 760, 420, 640, 16.5, WINTER, 0.0),
		("vista_tunnel_view", 500, 330, 760, 15.0, WINTER, 1.0),
		("story_diving_board", 760, 700, 760, 15.5, WINTER, 0.0),
		("glacier_point", 2280, 330, 560, 18.6, SUMMER, 0.5),
		("cathedral_pass", 2060, 390, 660, 16.0, SUMMER, 0.0),
		("story_el_cap_meadow", 700, 560, 980, 8.0, WINTER, 0.5),
	],
	"degnans": [("north_dome", 1150, 250, 900, 16.5, SUMMER, 0.3)],
	"valley_lodge_lobby": [
		("story_village", 1220, 340, 680, 9.2, SPRING, 0.45),
		("topout_royal_arches", 1500, 360, 900, 8.5, SUMMER, 0.3),
	],
	"curry_registration": [
		("story_curry", 760, 560, 1000, 9.0, SUMMER, 0.3),
		("glacier_point", 2280, 330, 700, 17.0, SUMMER, 0.4),
	],
	"glacier_snack_stand": [("glacier_point", 2280, 330, 580, 16.0, SPRING, 0.3)],
	"yosemite_view_lodge": [("story_el_portal", 600, 270, 760, 17.6, SPRING, 0.5)],
	"wawona_store": [("tunnel tree",)],
	"wawona_hotel_lobby": [
		("vista_tunnel_view", 500, 330, 800, 7.2, SPRING, 0.5),
		("story_el_cap_meadow", 700, 560, 1000, 17.0, FALL, 0.3),
		("vista_tunnel_view", 640, 380, 360, 16.0, SPRING, 0.3),
	],
	"wawona_hotel_dining": [
		("story_ahwahnee", 770, 430, 560, 18.4, SUMMER, 0.5),
		("topout_nutcracker", 1500, 260, 560, 10.0, SUMMER, 0.3),
		("topout_royal_arches", 480, 290, 700, 16.0, SUMMER, 0.3),
	],
	# Thomas Hill's studio: the Valley over and over, from Inspiration Point first
	"hill_studio": [
		("vista_tunnel_view", 500, 330, 760, 17.6, SPRING, 0.45),
		("story_village", 1230, 340, 660, 8.8, SPRING, 0.5),
		("union_point", 2740, 330, 900, 18.2, SUMMER, 0.5),
		("story_el_cap_meadow", 700, 560, 1080, 17.8, FALL, 0.5),
	],
	# Mount Clark, named for him
	"clark_cottage": [("vista_clouds_rest", 930, 260, 620, 17.4, SPRING, 0.5)],
	# their stages ran through the Wawona Tunnel Tree
	"washburn_cottage": [("tunnel tree",)],
	"wells_fargo": [("vista_tunnel_view", 500, 330, 760, 15.0, SUMMER, 0.2)],
	"artist_studio": [
		("story_diving_board", 760, 760, 1100, 17.6, SPRING, 0.4),
		("north_dome", 1170, 290, 880, 18.3, SUMMER, 0.5),
	],
	"grove_museum": [("grizzly giant",), ("tunnel tree",)],
	"leconte_lodge": [
		("topout_royal_arches", 480, 290, 760, 16.5, SPRING, 0.4),
		("topout_cathedral_peak", 1500, 300, 820, 9.0, SPRING, 0.5),
	],
	"parsons_lodge": [
		("cathedral_pass", 2060, 350, 780, 9.0, SUMMER, 0.0),
		("vista_pothole_dome", 760, 330, 900, 9.0, SPRING, 0.4),
	],
	"tuolumne_visitor_center": [("vista_pothole_dome", 1330, 256, 1250, 16.6, SUMMER, 0.6)],
	# the hotel's: Half Dome and the Royal Arches from its own meadow
	"ahwahnee_lobby": [("story_ahwahnee", 720, 400, 760, 17.6, SPRING, 0.4)],
	# the ski huts': the country they stand in, under snow
	"snow_creek_cabin": [("north_dome", 1170, 290, 880, 12.0, WINTER, 0.0)],
	"ostrander_hut": [("glacier_point", 1900, 330, 900, 9.0, WINTER, 0.2)],
	"glacier_point_ski_hut": [("glacier_point", 2280, 330, 620, 17.0, WINTER, 0.0)],
	"ahwahnee_guest_room": [("north_dome", 1170, 290, 880, 17.0, FALL, 0.5)],
}

# What stands on the easels, by its look (fittings.py's easel).
EASELS: dict[str, Shot] = {
	"painting": ("vista_tunnel_view", 500, 350, 620, 17.0, SPRING, 0.4),
	"two": ("glacier_point", 2280, 330, 520, 18.7, SUMMER, 0.5),
	"half": ("story_village", 1330, 440, 420, 9.2, SPRING, 0.4),
	"photo": ("story_ahwahnee", 790, 430, 420, 16.5, WINTER, 0.0),
}
POSTCARDS: list[Shot] = [
	("story_village", 1330, 330, 330, 9.2, SPRING, 0.0),
	("glacier_point", 2280, 300, 300, 18.6, SUMMER, 0.0),
	("story_el_cap_meadow", 690, 420, 520, 17.2, SUMMER, 0.0),
	("vista_tunnel_view", 440, 300, 420, 17.0, SPRING, 0.5),
	("tunnel tree",),
]
PANEL: Shot = ("glacier_point", 1900, 330, 1500, 10.0, SPRING, 0.3)
MANTEL: Shot = ("north_dome", 1170, 260, 560, 16.5, SUMMER, 0.0)


# What a room's windows look out on: the view (assets/vistas/window_<name>/,
# tools/vistas/windows.py), the stretch of it the windows share from the first
# to the last, and the row of it at the foot of the glass.
OUTLOOKS: dict[str, tuple[str, int, int, int]] = {
	"ahwahnee_great_lounge": ("ahwahnee", 0, 240, 132),
	"ahwahnee_solarium": ("ahwahnee", 0, 240, 131),
	"ahwahnee_dining_room": ("ahwahnee", 0, 240, 130),
	"ahwahnee_guest_room": ("ahwahnee", 40, 240, 130),
	"leconte_lodge": ("ahwahnee", 70, 240, 118),
	"welcome_center": ("village", 60, 312, 64),
	"bests_studio": ("village", 130, 312, 62),
	"valley_lodge_lobby": ("village", 88, 312, 114),
	"curry_registration": ("curry", 50, 264, 62),
	"curry_store": ("curry", 50, 264, 64),
	"glacier_snack_stand": ("glacier_point", 40, 320, 80),
	"geology_hut": ("glacier_point", 0, 360, 84),
	"yosemite_view_lodge": ("el_portal", 0, 300, 116),
	"wawona_hotel_lobby": ("wawona", 0, 288, 108),
	"wawona_hotel_dining": ("wawona", 0, 288, 108),
	"washburn_cottage": ("wawona", 0, 288, 106),
	"clark_cottage": ("wawona", 60, 288, 106),
	"hodgdon_cabin": ("wawona", 40, 288, 92),
	"blacksmith_shop": ("wawona", 40, 288, 94),
	"artist_studio": ("wawona", 60, 288, 102),
	"grove_museum": ("grove", 0, 256, 79),
	"parsons_lodge": ("tuolumne", 90, 400, 74),
	"mccauley_cabin": ("tuolumne", 200, 415, 66),
	"tuolumne_ranger_cabin": ("tuolumne", 120, 330, 66),
	"snow_creek_cabin": ("ahwahnee", 40, 240, 100),
	"ostrander_hut": ("tuolumne", 60, 300, 72),
	"glacier_point_ski_hut": ("glacier_point", 20, 340, 82),
	"tuolumne_visitor_center": ("tuolumne", 190, 415, 72),
}
# How far the view slides behind the glass as you cross a room (RoomWindows).
SWAY = 12


def outlook(room_id: str, x: int, w: int, h: int, room_w: int) -> tuple[str, int, int]:
	"""The view through a window at x, w x h, in a room room_w across: its
	name, and where in it the pane's top left corner falls."""
	name, first, last, foot = OUTLOOKS[room_id]
	along = (x + w / 2) / room_w
	return name, round(first + SWAY + (last - first - 2 * SWAY - w) * along), foot - h


def look_out(cv, x: int, y: int, w: int, h: int, room_id: str) -> None:
	"""Paints the view through a window, on a summer morning, and marks it as
	glass (kit.Canvas.glass) for the game to light by its own clock."""
	name, sx, sy = outlook(room_id, x, w, h, cv.w)
	b = look.open_view("window_" + name, (sx, sy, sx + w, sy + h))
	b["clouds"] = _clouds()
	a = look.compose(b, 11.0, SUMMER, cover=0.35, dither=0.0)
	assert a.shape[:2] == (h, w), "%s: the window at %d looks past the edge of its view" % (room_id, x)
	cv.a[y:y + h, x:x + w, :3] = np.round(a * 255.0)
	cv.a[y:y + h, x:x + w, 3] = 255
	cv.glass(x, y, w, h)


def hang(cv, x: int, y: int, w: int, h: int, shot: Shot, mono: bool = False) -> None:
	"""Paints a picture onto a room's or a prop's canvas (kit.Canvas)."""
	cv.a[y:y + h, x:x + w, :3] = silver(shot, w, h) if mono else oil(shot, w, h)
	cv.a[y:y + h, x:x + w, 3] = 255
	cv.d[y:y + h, x:x + w] = 0.0


def oil(shot: Shot, w: int, h: int) -> np.ndarray:
	"""An oil painting, w x h, as RGB bytes."""
	a = _seen(shot, w, h)
	# an old varnish: the lights go to honey, the darks to umber
	a = a * np.array([1.04, 0.985, 0.86]) + np.array([0.02, 0.012, 0.0])
	return _strokes(a, 30 if w * h > 4000 else 20)


def silver(shot: Shot, w: int, h: int) -> np.ndarray:
	"""A black-and-white print, w x h, as RGB bytes."""
	a = _seen(shot, w, h) @ np.array([0.72, 0.34, -0.06])
	lo, hi = np.percentile(a, 1.5), np.percentile(a, 99.5)
	a = np.clip((a - lo) / max(hi - lo, 1e-3), 0.0, 1.0) ** 1.35
	a = _clean(np.round(a * 11.0).astype(int))
	dark, light = np.array([28, 26, 29.0]), np.array([242, 238, 226.0])
	return np.round(dark + (light - dark) * (a / 11.0)[..., None]).astype(np.uint8)


@functools.lru_cache(maxsize=None)
def _seen(shot: Shot, w: int, h: int) -> np.ndarray:
	if len(shot) == 1:
		return _big_tree(shot[0], w, h)
	view, cx, cy, across, hour, season, cover = shot
	high = round(across * h / w)
	wide, tall = look.view_size(view)
	assert across <= wide, "%s is only %d across" % (view, wide)
	# slid back on where it would run off the side or the foot of the view
	x0 = min(max(cx - across // 2, 0), wide - across)
	y0 = min(cy - high // 2, tall - high)
	b = look.open_view(view, (x0, y0, x0 + across, y0 + high))
	b["clouds"] = _clouds()
	a = look.compose(b, hour, season, cover=cover, bands=0, tones=0, dither=0.0)
	im = Image.fromarray(np.round(a * 255.0).astype(np.uint8))
	return np.asarray(im.resize((w, h), Image.BOX), np.float64) / 255.0


def _big_tree(which: str, w: int, h: int) -> np.ndarray:
	"""The Mariposa Grove, from the old photographs: the Grizzly Giant with
	people at its foot, or the Wawona Tunnel Tree and a stage on the road
	through it."""
	rng = np.random.default_rng(len(which) * 7 + w)
	yy, xx = (np.mgrid[0:h * 4, 0:w * 4] + 0.5) / 4.0
	ground = h * 0.80 + np.sin(xx / w * 5.0) * h * 0.012
	# sun and dust between the trees, the crowns' shade above
	a = np.array([0.80, 0.80, 0.52]) + (np.array([0.16, 0.26, 0.14]) - np.array([0.80, 0.80, 0.52])) * np.clip(1.15 - yy / h * 1.25, 0.0, 1.0)[..., None]
	for depth in range(4):
		near = depth / 3.0
		dark = np.array([0.52, 0.52, 0.34]) * (1 - near) + np.array([0.17, 0.13, 0.10]) * near
		for k in range(9 - depth):
			x = rng.uniform(-0.02, 1.02) * w
			wide = (0.010 + 0.017 * near) * w * rng.uniform(0.7, 1.4)
			d = (xx - x) / wide
			trunk = (np.abs(d) < 0.5) & (yy < ground - h * 0.05 * (1 - near))
			a[trunk] = (dark * np.where(d < -0.1, 1.28, 0.86)[..., None])[trunk]
			# boughs hung in tiers
			top = rng.uniform(0.02, 0.30 + 0.12 * near) * h
			reach = np.abs(xx - x) < (0.030 + 0.030 * near) * w * (0.35 + ((yy + k * 5.0) % (h * 0.11)) / (h * 0.11))
			a[reach & (yy < top + h * 0.10)] = np.array([0.20, 0.30, 0.15]) * (1.25 - 0.45 * near)
	a = np.where((yy > ground)[..., None], np.array([0.62, 0.50, 0.33]) * (1.10 - 0.55 * np.clip((yy - ground) / (h * 0.2), 0, 1))[..., None], a)
	# the tree: cinnamon bark in long flutes, spreading at the foot
	cx = w * (0.50 if which == "tunnel tree" else 0.46)
	foot = ground + h * 0.05
	half = w * (0.150 if which == "tunnel tree" else 0.135) * (1.0 + 0.62 * np.exp(-np.maximum(foot - yy, 0.0) / (h * 0.13)))
	u = (xx - cx) / half
	flutes = np.sin(u * 13.0 + np.sin(yy / h * 5.0) * 0.6) * 0.5 + np.sin(u * 29.0 + yy / h * 3.0) * 0.28
	round_ = np.clip(0.98 - 0.62 * np.clip(u + 0.25, 0.0, 2.0) - 0.45 * np.clip(-u - 0.72, 0.0, 1.0), 0.16, 1.0)
	bark = np.array([0.84, 0.45, 0.26]) * (round_ * (1.0 + 0.24 * flutes))[..., None]
	tree = (np.abs(u) < 1.0) & (yy < foot + np.sin(xx * 1.3) * h * 0.008)
	a = np.where(tree[..., None], bark, a)
	if which == "tunnel tree":
		# the way cut through it, and the light on the road beyond
		hole = h * 0.37
		v = (foot - yy) / hole
		door = (np.abs(xx - cx) < half * 0.46 * np.where(v > 0.72, np.sqrt(np.clip(1.0 - ((v - 0.72) / 0.28) ** 2, 0.0, 1.0)), 1.0)) & (v < 1.0) & (v > -0.1)
		a[door] = np.array([0.16, 0.10, 0.08])
		beyond = door & (np.abs(xx - cx + half * 0.10) < half * 0.25) & (v < 0.80)
		a[beyond] = np.array([0.90, 0.84, 0.58])
		road = (yy > foot - h * 0.01) & (np.abs(xx - cx - (yy - foot) * 0.6) < half * 0.40 + (yy - foot) * 1.7)
		a[road] = np.array([0.80, 0.70, 0.50])
	else:
		# its great crooked limb, thicker than most trees
		for side, up_, long_ in ((1, 0.20, 0.20), (-1, 0.09, 0.15)):
			t = np.clip((xx - cx) * side / (long_ * w), 0.0, 1.6)
			bend = up_ * h - np.clip(t - 0.55, 0.0, 1.0) * h * 0.24
			limb = (np.abs(yy - bend) < h * (0.060 - 0.026 * t)) & (t > 0.3) & (t < 1.45)
			a[limb] = (np.array([0.62, 0.34, 0.20]) * np.where(yy < bend, 1.1, 0.62)[..., None])[limb]
	im = Image.fromarray(np.round(np.clip(a, 0.0, 1.0) * 255.0).astype(np.uint8))
	a = np.asarray(im.resize((w, h), Image.BOX), np.float64) / 255.0
	base = int(h * 0.80 + h * 0.05)
	if w < 40:
		pass  # a postcard: too small for anyone to show
	elif which == "tunnel tree":
		_stage(a, int(cx), base + int(h * 0.05))
	else:
		for k in range(int(w * 0.30)):
			if k % 4 != 3 and rng.random() > 0.25:
				_person(a, int(cx - w * 0.15) + k, base + 1 + (k // 4) % 2, k // 4)
	return a


def _person(a: np.ndarray, x: int, foot: int, k: int) -> None:
	"""One column of a small standing figure: hat, face, coat."""
	coat = [(0.12, 0.12, 0.18), (0.30, 0.16, 0.12), (0.75, 0.70, 0.62), (0.16, 0.20, 0.14)][k % 4]
	for dy, c in enumerate((coat, coat, coat, (0.78, 0.60, 0.46), (0.14, 0.10, 0.08))):
		a[foot - dy, x] = c


def _stage(a: np.ndarray, cx: int, foot: int) -> None:
	"""A stage and its team coming out of the tree toward us."""
	rows = [
		"....hhh......",
		"...hfhfh.....",
		"..ccccccc....",
		".yyyyyyyyy...",
		".ybbbbbbby...",
		".yyyyyyyyy...",
		"wwdmmdmmdww..",
		"w.wmmdmmw.w..",
		"w.wmm.mmw.w..",
		"wwwmm.mmwww..",
		"...m...m.....",
	]
	look_ = {"h": (0.10, 0.09, 0.10), "f": (0.80, 0.62, 0.48), "c": (0.20, 0.18, 0.26), "y": (0.78, 0.60, 0.22),
		"b": (0.12, 0.10, 0.10), "w": (0.34, 0.12, 0.08), "d": (0.14, 0.10, 0.08), "m": (0.42, 0.25, 0.15)}
	for j, row in enumerate(rows):
		for i, ch in enumerate(row):
			if ch != ".":
				a[foot - len(rows) + 1 + j, cx - 5 + i] = look_[ch]


@functools.lru_cache(maxsize=1)
def _clouds():
	a = np.asarray(Image.open(os.path.join(look.VISTAS, "clouds.webp")).convert("RGB"), np.float32) / 255.0
	return a[..., 0], a[..., 1], a[..., 2]


def _strokes(a: np.ndarray, colours: int) -> np.ndarray:
	"""Flat strokes in a few colours."""
	im = Image.fromarray(np.round(np.clip(a, 0.0, 1.0) * 255.0).astype(np.uint8))
	q = im.quantize(colours, method=Image.Quantize.MAXCOVERAGE, kmeans=4, dither=Image.Dither.NONE)
	pal = np.array(q.getpalette()[: 3 * colours], np.uint8).reshape(-1, 3)
	return pal[_clean(np.asarray(q).astype(int))]


def _clean(idx: np.ndarray) -> np.ndarray:
	"""A pixel unlike all four of its neighbours joins the one above it."""
	p = np.pad(idx, 1, mode="edge")
	up, down, left, right = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
	alone = (idx != up) & (idx != down) & (idx != left) & (idx != right)
	return np.where(alone, np.where(left == right, left, up), idx)


def sheet(path: str) -> None:
	"""Every picture at a size it might hang at, 3 times life, to look over."""
	each = [(name, shot) for name, shots in ROOMS.items() for shot in shots] + list(EASELS.items())
	across, cell_w, cell_h = 8, 100 * 3 + 12, 68 * 3 + 12
	out = Image.new("RGB", (across * cell_w, ((len(each) + across - 1) // across) * cell_h), (60, 50, 44))
	for k, (name, shot) in enumerate(each):
		print(name, shot)
		im = Image.fromarray(oil(shot, 100, 68)).resize((300, 204), Image.NEAREST)
		out.paste(im, (k % across * cell_w + 6, k // across * cell_h + 6))
	out.save(path)


if __name__ == "__main__":
	sheet(sys.argv[1])
