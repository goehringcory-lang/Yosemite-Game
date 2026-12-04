#!/usr/bin/env python3
"""Paints the game's views from the real Yosemite.

Every viewer and vista (tools/vistas/cache/views.json, written by
dump_views.tscn) is drawn from where it really stands: the park's lidar gives
the shape of the land, the land cover map says what grows on it, and the
rivers and waterfalls come from where the water would run. What's written to
assets/vistas/<id>/ is the picture in flat light plus what the game's shader
(assets/shaders/vista_picture.gdshader) needs to light it for any hour and season:

  albedo.webp  the colours of the land (alpha: land or sky)
  light.webp   how much sun reaches each pixel at dawn, morning, afternoon, dusk
  aux.webp     sky light, distance, how readily snow lies, what the ground is
  water.webp   white water, how late in the year it runs, mist
  view.json   the projection, and where each landmark sits in the picture

  python3 tools/vistas/bake.py all            every view
  python3 tools/vistas/bake.py story          the story's pictures
  python3 tools/vistas/bake.py glacier_point  one
  python3 tools/vistas/bake.py glacier_point --preview 9 18.5   also /tmp previews
"""
from __future__ import annotations

import json
import math
import os
import sys
import time

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)

import cast  # noqa: E402
import geo  # noqa: E402
import look  # noqa: E402
import paint  # noqa: E402
import scene as S  # noqa: E402

HPX, VPX = 12.0, 18.0  # texels per degree: the walls stand 1.5 times tall
DEPTH_FAR = 120000.0

# where the viewers stand, from the USGS place names (GNIS), where the game's data
# gives no place or one a little off (lat, lon)
EYES = {
	"cathedral_pass": (37.8346, -119.4149),
	"columbia_rock": (37.7466, -119.6029),
	"eagle_peak": (37.7461, -119.6148),
	"el_capitan_summit": (37.7340, -119.6377),
	"north_dome": (37.7569, -119.5600),
	"union_point": (37.7345, -119.5875),
	"yosemite_point": (37.7563, -119.5929),
	# (the game's map pins for these stand a little off the real tops)
	"vista_lembert_dome": (37.8819, -119.3470),
	"vista_pothole_dome": (37.8804, -119.3935),
	"vista_wawona_point": (37.5186, -119.6006),
	"vista_half_dome": (37.7444, -119.5341),
}

# per-view settings: seek = how far (m) to look for the best standing place
TUNE = {
	"vista_tunnel_view": dict(seek=0, top=27.0, bottom=-6.5, az=(40, 150)),
	"glacier_point": dict(seek=0, near=160),
	# the pass looks north to Cathedral Peak and round by the east to Clouds Rest and Tenaya Peak
	"cathedral_pass": dict(seek=450),
	"vista_snow_creek_rim": dict(seek=450),
}

# The story's pictures (StoryVista "painted"): where the witness stood, which
# way they looked, and what the picture needs to find (PLACES).
STORY = {
	"story_orchard": dict(title="From Lamon's orchard", lonlat=(-119.5625, 37.7392), az=(170, 270), top=46.0, seek=0, find=["apron", "glacier_point", "half_dome"]),
	"story_curry": dict(title="From Stoneman Meadow", lonlat=(-119.5707, 37.7405), az=(130, 240), top=54.0, seek=0, find=["apron", "glacier_point"]),
	"story_village": dict(title="From Cook's Meadow", lonlat=(-119.5935, 37.7445), az=(235, 365), top=40.0, seek=0, find=["lower_brother", "eagle_peak", "el_capitan", "yosemite_falls"]),
	"story_el_portal": dict(title="From El Portal", lonlat=(-119.7830, 37.6747), az=(20, 120), seek=40, find=[]),
	"story_ahwahnee": dict(title="From Ahwahnee Meadow", lonlat=(-119.5802, 37.7466), az=(25, 125), top=40.0, seek=0, find=["column_face", "washington_column", "half_dome", "north_dome"]),
	"story_el_cap_meadow": dict(title="From El Capitan Meadow", lonlat=(-119.6354, 37.7238), az=(290, 395), top=56.0, seek=0, find=["nose", "el_capitan"]),
	"story_lyell": dict(title="From Lyell Canyon", lonlat=(-119.2640, 37.7570), az=(150, 250), seek=250, find=["lyell_glacier", "mt_lyell", "mt_maclure"]),
	"story_diving_board": dict(title="From the Diving Board", lonlat=(-119.5410, 37.7424), az=(0, 110), top=50.0, seek=60, find=["half_dome", "clouds_rest", "mt_watkins"]),
	"story_summit": dict(title="From the top of Half Dome", lonlat=(-119.5341, 37.7444), az=(195, 320), seek=60, find=["el_capitan", "glacier_point", "north_dome", "yosemite_falls"]),
}

# the real places the views name, from the USGS place names (GNIS): (lat, lon, kind)
PLACES = {
	"basket_dome": (37.7633, -119.5511, "peak"),
	"bridalveil_fall": (37.7166, -119.6468, "fall"),
	"bridalveil_fall_rim": (37.7166, -119.6468, "fall"),
	"cathedral_peak": (37.8478, -119.4056, "peak"),
	"cathedral_rocks": (37.7146, -119.6368, "peak"),
	"cathedral_rocks_rim": (37.7146, -119.6368, "peak"),
	"clouds_rest": (37.7678, -119.4892, "peak"),
	"curry_village": (37.7377, -119.5720, "floor"),
	"eagle_peak": (37.7461, -119.6148, "peak"),
	"echo_peaks": (37.8326, -119.4034, "peak"),
	"el_capitan": (37.7318, -119.6372, "wall"),
	"nose": (37.7300, -119.6375, "wall"),
	"apron": (37.7345, -119.5712, "wall"),
	"lower_brother": (37.7363, -119.6143, "wall"),
	"column_face": (37.7478, -119.5560, "wall"),
	"lyell_glacier": (37.7430, -119.2690, "wall"),
	"fairview_dome": (37.8713, -119.4039, "peak"),
	"glacier_point": (37.7308, -119.5738, "wall"),
	"half_dome": (37.7444, -119.5341, "peak"),
	"hetch_hetchy_dome": (37.9654, -119.7527, "peak"),
	"illilouette_fall": (37.7146, -119.5597, "fall"),
	"kolana_rock": (37.9523, -119.7596, "peak"),
	"lembert_dome": (37.8819, -119.3470, "peak"),
	"liberty_cap": (37.7286, -119.5325, "peak"),
	"merced_river": (37.7412, -119.5735, "floor"),
	"mount_starr_king": (37.7028, -119.5176, "peak"),
	"mt_starr_king": (37.7028, -119.5176, "peak"),
	"mt_broderick": (37.7335, -119.5351, "peak"),
	"mt_clark": (37.6964, -119.4286, "peak"),
	"mt_dana": (37.8997, -119.2212, "peak"),
	"mt_florence": (37.7398, -119.3160, "peak"),
	"mt_gibbs": (37.8771, -119.2118, "peak"),
	"mt_hoffmann": (37.8467, -119.5106, "peak"),
	"mt_lyell": (37.7394, -119.2719, "peak"),
	"mt_maclure": (37.7436, -119.2804, "peak"),
	"mt_watkins": (37.7828, -119.5176, "peak"),
	"nevada_fall": (37.7252, -119.5338, "fall"),
	"north_dome": (37.7569, -119.5600, "peak"),
	"pothole_dome": (37.8804, -119.3935, "peak"),
	"rancheria_mountain": (37.9696, -119.6007, "peak"),
	"ribbon_fall": (37.7358, -119.6482, "fall"),
	"royal_arches": (37.7466, -119.5663, "wall"),
	"sentinel_rock": (37.7288, -119.5943, "peak"),
	"tenaya_peak": (37.8285, -119.4432, "peak"),
	"tueeulala_fall": (37.9642, -119.7728, "fall"),
	"unicorn_peak": (37.8447, -119.3820, "peak"),
	"vernal_fall": (37.7288, -119.5462, "fall"),
	"wapama_falls": (37.9663, -119.7655, "fall"),
	"washington_column": (37.7485, -119.5599, "peak"),
	"wawona_dome": (37.5560, -119.6129, "peak"),
	"yosemite_falls": (37.7583, -119.5952, "fall"),
	"yosemite_point": (37.7563, -119.5929, "peak"),
}


def snow_value(sc, Z, n_broad, slope, mat):
	"""0..1: how readily snow lies and lasts here (high, shaded, not steep)."""
	north = np.clip(n_broad[..., 1] * 0.9 + 0.1, -1, 1)
	v = (Z - 1150.0) / 2700.0 + north * 0.1
	v = v - np.clip((slope - 42.0) / 22.0, 0.0, 1.0) * 0.7
	return np.clip(v, 0.0, 1.0).astype(np.float32)


def bake(ex, ey, proj, eye_h=3.0, near=30.0, terrain=None, log=print):
	t0 = time.time()
	sc = S.build((ex, ey), proj, eye_h=eye_h, near=near, terrain=terrain, log=log)
	alb = paint.ground_albedo(sc)
	tree_id, tree_part, info = paint.trees(sc, log=log)
	alb, n_fine, n_broad, X, Y, Z, depth, mat = paint.apply_trees(sc, alb, tree_id, tree_part, info)
	tree_d = np.where(tree_id >= 0, depth, np.inf).astype(np.float32)
	fall, perm, mist = paint.falls(sc, tree_d, log=log)
	sun = paint.sunlight(sc, n_fine, n_broad, X, Y, Z, mat, log=log)
	land = sc.land | (mat == S.TREE)
	# the ground at your feet, below the nearest thing the eye's line meets
	below = ~np.flip(np.maximum.accumulate(np.flip(land, 0), axis=0), 0)
	feet = np.maximum.accumulate(land, axis=0) & below
	feet |= below & ~land.any(axis=0)[None, :] & (proj.angle(np.arange(proj.height) + 0.5) < -3.0)[:, None]
	land = land | feet
	depth = np.where(feet, near, depth).astype(np.float32)
	alb = np.where(feet[..., None], np.array([0.20, 0.19, 0.16], np.float32), alb).astype(np.float32)
	sun = np.where(feet[..., None], 0.0, sun).astype(np.float32)
	# sky light: how open a spot is, with a little more on what faces up and
	# toward you, so shaded rock keeps its relief
	az = np.radians(proj.az0 + (np.arange(proj.width) + 0.5) / proj.hpx)[None, :]
	toward = -(n_fine[..., 0] * np.sin(az) + n_fine[..., 1] * np.cos(az))
	skyl = np.clip(np.nan_to_num(sc.open, nan=0.5), 0, 1) ** 1.25 * (0.62 + 0.26 * n_fine[..., 2] + 0.18 * np.clip(toward, -1, 1))
	tree = mat == S.TREE
	skyl = np.where(tree, 0.5 + 0.2 * n_fine[..., 2], skyl)
	b = {"albedo": alb, "sun": sun, "open": np.clip(skyl, 0, 1).astype(np.float32), "depth": depth, "land": land, "material": mat,
		"fall": fall, "perm": perm, "mist": mist, "snow": snow_value(sc, Z, n_broad, sc.slope, mat),
		"row_deg": proj.angle(np.arange(proj.height) + 0.5), "X": X, "Y": Y, "az0": float(proj.az0), "hpx": float(proj.hpx)}
	log("  baked in %.0f s" % (time.time() - t0))
	return sc, b


def _coarse(T, ex, ey, ez, az0, az1, near):
	P = cast.Proj(az0=az0, az1=az1, hpx=1.0, vpx=1.5, top=40.0, bottom=-60.0, knee=-90.0)
	return P, cast.cast(T, (ex, ey, ez), P, near=near)


def best_eye(T, ex, ey, az0, az1, seek, eye_h, log=print):
	"""The spot within `seek` metres that sees the most country."""
	if seek <= 0:
		return ex, ey
	best = (-1.0, ex, ey)
	step = max(8.0, seek / 6.0)
	n = int(seek // step)
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			x, y = ex + i * step, ey + j * step
			if math.hypot(i, j) * step > seek:
				continue
			z = float(T.height(np.array([x]), np.array([y]))[0]) + eye_h
			_P, D = _coarse(T, x, y, z, az0, az1, 20.0)
			score = float((np.isfinite(D) & (D > 500.0)).mean()) - 0.00004 * math.hypot(i, j) * step
			if score > best[0]:
				best = (score, x, y)
	log("  moved %.0f m to see more" % math.hypot(best[1] - ex, best[2] - ey))
	return best[1], best[2]


def frame(T, ex, ey, ez, az0, az1, near):
	"""How high and how low the picture needs to reach (degrees)."""
	P, D = _coarse(T, ex, ey, ez, az0, az1, near)
	deg = P.angle(np.arange(P.height) + 0.5)
	land = np.isfinite(D)
	tops = [deg[np.argmax(land[:, c])] for c in range(P.width) if land[:, c].any()]
	sky_top = float(np.percentile(tops, 90)) if tops else 0.0
	far = land & (D > 180.0)
	lows = [deg[len(deg) - 1 - np.argmax(far[::-1, c])] for c in range(P.width) if far[:, c].any()]
	bottom = float(np.percentile(lows, 25)) - 1.5 if lows else -8.0
	return min(max(sky_top + 9.0, 11.0), 24.0), float(np.clip(bottom, -56.0, -6.0))


def anchors(view, b, P, T, eye, log=print):
	"""Where each of the view's landmarks sits in the picture:
	id -> [col, row, metres away, bearing, 1 if it's out of sight]."""
	out = {}
	land = b["land"]
	X, Y = b["X"], b["Y"]
	H, W = land.shape
	ex, ey, _ez = eye
	for t in view["targets"]:
		tid = t["id"]
		if tid in PLACES:
			lat, lon, kind = PLACES[tid]
			tx, ty = geo.utm(lon, lat)
			if kind == "peak":
				# the top itself, not a guess beside it
				g = np.arange(-160.0, 161.0, 16.0)
				gx, gy = np.meshgrid(tx + g, ty + g)
				hz = T.height(gx, gy)
				k = int(np.argmax(hz))
				tx, ty = float(gx.ravel()[k]), float(gy.ravel()[k])
		else:
			a = math.radians(t["bearing"])
			tx, ty = ex + math.sin(a) * t["mi"] * 1609.0, ey + math.cos(a) * t["mi"] * 1609.0
			kind = "fall" if t["fall"] else ("floor" if t["floor"] else "peak")
		rng = math.hypot(tx - ex, ty - ey)
		bearing = math.degrees(math.atan2(tx - ex, ty - ey)) % 360.0
		col0 = float(P.col(bearing))
		d2 = np.where(land & (b["depth"] > 60.0), (X - tx) ** 2 + (Y - ty) ** 2, np.inf)
		mind = math.sqrt(float(d2.min()))
		hidden = mind > max(700.0, 0.15 * rng) or col0 >= W
		if hidden:
			c = int(np.clip(col0, 0, W - 1))
			r = int(np.argmax(land[:, c])) if land[:, c].any() else H // 2
			col, row = float(c), float(r)
		else:
			near = d2 <= max(mind * 1.5, 120.0 + 0.012 * rng) ** 2
			if kind == "fall":
				f = (b["fall"] > 0.3) & (d2 < 600.0 ** 2)
				if f.sum() >= 3:
					near = f
			rr, cc = np.nonzero(near)
			if kind in ("peak", "wall"):
				top = rr <= rr.min() + 2
				col, row = float(np.median(cc[top])), float(rr.min())
			else:
				col, row = float(cc.mean()), float(rr.mean())
		out[tid] = [round(col, 1), round(row, 1), round(rng), round(bearing, 1), int(hidden)]
		log("    %-22s %s at %5.1f deg, %4.1f mi (the game had %5.1f, %4.1f)%s" % (tid, kind, bearing, rng / 1609.0,
			t["bearing"] % 360.0, t["mi"], "  OUT OF SIGHT" if hidden else ""))
	return spread(out, P.az0, P.hpx, W)


def spread(out, az0, hpx, W):
	"""Two landmarks that landed on one spot (a far peak behind a nearer one)
	each move to their own true bearing, so both can be picked out."""
	ids = list(out)
	for i, a in enumerate(ids):
		for b in ids[i + 1:]:
			if abs(out[a][0] - out[b][0]) < 6.0 and abs(out[a][1] - out[b][1]) < 6.0:
				for k in (a, b):
					out[k][0] = round(float(np.clip(((out[k][3] - az0) % 360.0) * hpx, 0, W - 1)), 1)
	return out


def _steps(a, n):
	"""A channel in n even steps: flat planes, as pixel art is, and far smaller files."""
	return np.round(np.clip(a, 0.0, 1.0) * (n - 1)) / (n - 1)


def _save(path, arr):
	Image.fromarray(np.clip(arr * 255.0 + 0.5, 0, 255).astype(np.uint8)).save(path, "WEBP", lossless=True, method=6, exact=True)


def export(vid, view, previews=(), log=print):
	tune = TUNE.get(vid, {})
	tune = dict(tune, **{k: v for k, v in view.items() if k in ("top", "bottom", "seek", "near", "eye_h")})
	if vid in EYES:
		lat, lon = EYES[vid]
	else:
		lon, lat = view["lonlat"]
	ex, ey = geo.utm(lon, lat)
	az0, az1 = tune.get("az", (view["from"], view["to"]))
	eye_h = tune.get("eye_h", 3.0)
	near = tune.get("near", 30.0)
	if "find" not in view and "az" not in TUNE.get(vid, {}):
		# room either side of every landmark, so each can be brought to the middle
		bs = []
		for t in view["targets"]:
			b = t["bearing"]
			if t["id"] in PLACES:
				tx, ty = geo.utm(PLACES[t["id"]][1], PLACES[t["id"]][0])
				b = math.degrees(math.atan2(tx - ex, ty - ey))
			un = az0 + ((b - az0) % 360.0)
			if un > az1 and (az0 - (un - 360.0)) < (un - az1):
				un -= 360.0
			bs.append(un)
		if bs:
			az0, az1 = math.floor(min(az0, min(bs) - 29.0)), math.ceil(max(az1, max(bs) + 29.0))
			if az1 - az0 > 360.0:
				mid = (az0 + az1) / 2.0
				az0, az1 = math.floor(mid - 180.0), math.floor(mid - 180.0) + 360
	T = cast.Terrain(ex, ey)
	ex2, ey2 = best_eye(T, ex, ey, az0, az1, tune.get("seek", 60.0), eye_h, log)
	if (ex2, ey2) != (ex, ey):
		ex, ey = ex2, ey2
		T = cast.Terrain(ex, ey)
	ez = float(T.height(np.array([ex]), np.array([ey]))[0]) + eye_h
	top, bottom = frame(T, ex, ey, ez, az0, az1, near)
	top, bottom = tune.get("top", top), tune.get("bottom", bottom)
	P = cast.Proj(az0=az0, az1=az1, hpx=HPX, vpx=VPX, top=top, bottom=bottom)
	log("%s: %d x %d, %.0f to %.0f degrees up" % (vid, P.width, P.height, bottom, top))
	sc, b = bake(ex, ey, P, eye_h=eye_h, near=near, terrain=T, log=log)
	anc = anchors(view, b, P, T, sc.eye, log)
	out = os.path.join(ROOT, "assets", "vistas", vid)
	os.makedirs(out, exist_ok=True)
	land = b["land"]
	_save(os.path.join(out, "albedo.webp"), np.dstack([_steps(b["albedo"], 32), land.astype(np.float32)]))
	sun = _steps(b["sun"], 16)
	sun[..., 3] = (1.0 + 254.0 * sun[..., 3]) / 255.0
	_save(os.path.join(out, "light.webp"), sun)
	depth = np.sqrt(np.clip(np.where(land, b["depth"], DEPTH_FAR) / DEPTH_FAR, 0.0, 1.0))
	_save(os.path.join(out, "aux.webp"), np.dstack([_steps(b["open"], 32), depth, _steps(b["snow"], 32),
		(b["material"].astype(np.float32) + 1.0) * 32.0 / 255.0]))
	_save(os.path.join(out, "water.webp"), np.dstack([_steps(b["fall"], 8), _steps(b["perm"], 16), _steps(b["mist"], 8)]))
	lon2, lat2 = geo.lonlat(ex, ey)
	meta = {"title": view["title"], "az0": az0, "az1": az1, "hpx": HPX, "vpx": VPX, "top": top, "bottom": bottom, "knee": P.knee,
		"squeeze": P.squeeze, "size": [P.width, P.height], "horizon_row": round(float(P.row(0.0)), 2),
		"eye": {"lon": round(lon2, 5), "lat": round(lat2, 5), "elevation_m": round(ez)},
		# land running off the top edge: the game won't tip the view past it
		"top_land": bool(land[0].mean() > 0.01), "anchors": anc}
	with open(os.path.join(out, "view.json"), "w") as f:
		json.dump(meta, f, indent="\t")
		f.write("\n")
	if previews:
		import clouds
		b["clouds"] = clouds.paint()
		for hour in previews:
			img = look.compose(b, hour)
			Image.fromarray((img * 255).astype(np.uint8)).save("/tmp/%s_%04.1f.png" % (vid, hour))
	return sc, b


def export_clouds():
	import clouds
	tone, ident, alpha = clouds.paint()
	_save(os.path.join(ROOT, "assets", "vistas", "clouds.webp"), np.dstack([tone, ident, alpha]))


if __name__ == "__main__":
	args = [a for a in sys.argv[1:] if not a.startswith("--")]
	previews = []
	if "--preview" in sys.argv:
		k = sys.argv.index("--preview")
		previews = [float(h) for h in sys.argv[k + 1:]]
		args = [a for a in sys.argv[1:k] if not a.startswith("--")]
	views = json.load(open(os.path.join(HERE, "cache", "views.json")))
	for sid, st in STORY.items():
		views[sid] = dict(st, **{"from": st["az"][0], "to": st["az"][1],
			"targets": [{"id": t, "bearing": 0.0, "mi": 0.0, "floor": False, "fall": False} for t in st["find"]]})
	ids = list(views) if args == ["all"] else ([i for i in views if i.startswith("story_")] if args == ["story"] else args)
	if "clouds" in ids or args == ["all"]:
		export_clouds()
		ids = [i for i in ids if i != "clouds"]
	for vid in ids:
		export(vid, views[vid], previews)
