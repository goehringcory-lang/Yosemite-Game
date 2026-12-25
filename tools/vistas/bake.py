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
  terrain.webp sky light, distance, how readily snow lies, what the ground is
  water.webp   white water, how late in the year it runs, mist
  view.json   the projection, and where each landmark sits in the picture
  reach.webp   beside a climb only: how far away everything stands, finely

  python3 tools/vistas/bake.py all            every view
  python3 tools/vistas/bake.py story          the story's pictures
  python3 tools/vistas/bake.py topout         the views from the top of each climb
  python3 tools/vistas/bake.py game           what stands behind the mini-games
  python3 tools/vistas/bake.py raft           what you look up at from the raft
  python3 tools/vistas/bake.py wall           the country beside the wall on each climb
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

HPX, VPX = 12.0, 18.0  # texels per degree: the walls stand 1.5 times tall (a view can set its own)
SCREEN_H = 540  # texels down the screen
DEPTH_FAR = look.DEPTH_FAR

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
	"story_village": dict(title="From Cook's Meadow", lonlat=(-119.5935, 37.7445), az=(212, 365), top=40.0, seek=0, find=["lower_brother", "eagle_peak", "el_capitan", "yosemite_falls"]),
	"story_el_portal": dict(title="From El Portal", lonlat=(-119.7830, 37.6747), az=(20, 120), seek=40, find=[]),
	"story_ahwahnee": dict(title="From Ahwahnee Meadow", lonlat=(-119.5802, 37.7466), az=(25, 125), top=40.0, seek=0, find=["column_face", "washington_column", "half_dome", "north_dome"]),
	"story_el_cap_meadow": dict(title="From El Capitan Meadow", lonlat=(-119.6354, 37.7238), az=(290, 395), top=56.0, seek=0, find=["nose", "el_capitan"]),
	"story_lyell": dict(title="From Lyell Canyon", lonlat=(-119.2640, 37.7570), az=(150, 250), seek=250, find=["lyell_glacier", "mt_lyell", "mt_maclure"]),
	"story_diving_board": dict(title="From the Diving Board", lonlat=(-119.54104, 37.74244), az=(0, 110), top=50.0, seek=0, near=4.0, eye_h=1.7, rock=True, find=["half_dome", "clouds_rest", "mt_watkins"]),
	# (the Valley under cloud up to `sea` metres, at sunrise; Half Dome's shadow lies out on it)
	"story_cloud_sea": dict(title="Above the clouds", lonlat=(-119.5332, 37.7459), az=(195, 320), seek=0, summit=80, near=5.0, eye_h=1.7, rock=True, sea=1950.0, clear=900.0, top=14.0, bottom=-30.0, find=["el_capitan", "glacier_point", "north_dome"]),
}

# The view from the top of each climb (ClimbMinigame's top-out): where the
# route really ends, looking out from the wall. Small seeks keep the eye on
# the top it climbed to.
TOPOUT = {
	"topout_the_nose": dict(title="The top of the Nose", lonlat=(-119.6372, 37.7330), az=(45, 245), seek=40, find=["half_dome", "cathedral_rocks", "sentinel_rock", "bridalveil_fall"]),
	"topout_astroman": dict(title="The top of Washington Column", lonlat=(-119.5590, 37.7485), az=(55, 215), seek=0, find=["half_dome", "clouds_rest", "glacier_point"]),
	"topout_royal_arches": dict(title="The top of the Royal Arches", lonlat=(-119.5670, 37.7495), az=(70, 290), seek=60, find=["half_dome", "glacier_point", "sentinel_rock"]),
	"topout_snake_dike": dict(title="The top of Half Dome", lonlat=(-119.5332, 37.7459), az=(170, 330), seek=0, summit=80, find=["el_capitan", "glacier_point", "north_dome"]),
	"topout_nutcracker": dict(title="The top of the Manure Pile", lonlat=(-119.6175, 37.7315), az=(95, 240), seek=80, find=["cathedral_rocks", "sentinel_rock", "half_dome"]),
	"topout_steck_salathe": dict(title="The top of Sentinel Rock", lonlat=(-119.5943, 37.7288), az=(-75, 110), seek=0, summit=80, find=["yosemite_falls", "half_dome", "el_capitan", "north_dome"]),
	"topout_cathedral_peak": dict(title="The top of Cathedral Peak", lonlat=(-119.4056, 37.8478), az=(30, 230), seek=0, summit=80, find=["unicorn_peak", "echo_peaks", "mt_lyell"]),
	"topout_higher_cathedral_spire": dict(title="The top of Higher Cathedral Spire", lonlat=(-119.63264, 37.71382), az=(-80, 80), seek=0, summit=12, find=["el_capitan", "half_dome", "yosemite_falls"]),
	"topout_glacier_point_apron": dict(title="The top of the Apron", lonlat=(-119.5705, 37.7330), az=(-65, 75), seek=60, find=["royal_arches", "half_dome", "north_dome", "yosemite_falls"]),
	"topout_firefall_slab": dict(title="Up the Firefall Slab", lonlat=(-119.5706, 37.7357), az=(-65, 75), seek=30, find=["royal_arches", "half_dome", "north_dome"]),
	"topout_lyell_glacier": dict(title="The top of Mount Lyell", lonlat=(-119.2719, 37.7394), az=(-100, 100), seek=0, summit=80, find=["mt_dana", "mt_maclure", "cathedral_peak"]),
	"topout_separate_reality": dict(title="Above Separate Reality", lonlat=(-119.6730, 37.7219), az=(65, 200), seek=60, find=["el_capitan", "half_dome", "bridalveil_fall"]),
	"topout_swan_slab": dict(title="The top of Swan Slab", lonlat=(-119.6030, 37.7425), az=(95, 260), seek=30, find=["sentinel_rock", "cathedral_rocks", "half_dome"]),
}

# What stands behind the mini-games (MiniArt.far_view): one screen of the view
# from where the game is played, 960 texels across. Whatever is closer than
# `near` metres is left out, because the screens paint their own woods.
GAMES = {
	"game_badger": dict(title="From the Eagle chair at Badger Pass", lonlat=(-119.6591, 37.6536), az=(28, 88), hpx=16.0, vpx=28.0, top=17.0, bottom=-12.0, seek=0, near=700.0, find=["mt_clark", "half_dome"]),
	"game_merced_lake": dict(title="From the flat at Merced Lake", lonlat=(-119.4066, 37.7402), az=(150, 257), hpx=9.0, vpx=11.0, top=36.0, bottom=-9.0, seek=0, near=260.0, find=[]),
	"game_glen_aulin": dict(title="From the corral at Glen Aulin", lonlat=(-119.4207, 37.9103), az=(283, 363), hpx=12.0, vpx=12.0, top=36.0, bottom=-9.0, seek=0, near=160.0, find=[]),
}

# What you look up at from a raft (RaftSight): from the middle of the Merced
# itself, whose level the survey has, at each bridge or beach.
RAFT = {
	"raft_half_dome": dict(title="From the river at Sentinel Bridge", lonlat=(-119.58925, 37.74342), az=(38, 138), top=34.0, seek=0, eye_h=2.0, find=["half_dome", "north_dome"]),
	"raft_yosemite_falls": dict(title="From the river at Swinging Bridge", lonlat=(-119.60027, 37.73771), az=(-40, 60), top=40.0, seek=0, eye_h=2.0, find=["yosemite_falls"]),
	"raft_sentinel_rock": dict(title="From the river at Sentinel Beach", lonlat=(-119.60704, 37.73581), az=(76, 176), top=52.0, seek=0, eye_h=2.0, find=["sentinel_rock", "half_dome"]),
}

# The country beside the wall on each climb (ClimbMinigame), one screen across.
# It is painted from the air over the foot of the route (`lonlat`, a little out
# from the rock, so your own wall isn't in the way; `foot`, how high the foot
# stands, where the ground out there is lower) at the height of its top (`up`,
# metres). The game looks out from anywhere below that
# (VistaPicture.set_lower), which is what reach.webp is for: the land falls away
# as you climb. `to` is the bearing that stands in the middle of the strip of
# view beside the wall, and `level` is where the level line stands on the menu
# screen, at the foot of the route and at its top. (`wide`: a roof on the way,
# with open air right across under it.)
WALLS = {
	"wall_the_nose": dict(title="Beside the Nose", lonlat=(-119.6375, 37.7289), up=914.0, to=201, level=(200, 65), wide=True),
	"wall_astroman": dict(title="Beside Washington Column", lonlat=(-119.5562, 37.7478), up=305.0, to=96, level=(302, 236)),
	"wall_royal_arches": dict(title="Beside the Royal Arches", lonlat=(-119.5688, 37.7455), foot=1254.0, up=427.0, to=97, level=(236, 184)),
	"wall_snake_dike": dict(title="Beside Snake Dike", lonlat=(-119.5412, 37.7396), foot=2320.0, up=370.0, to=147, level=(135, 72)),
	"wall_nutcracker": dict(title="Beside the Manure Pile", lonlat=(-119.6170, 37.7300), up=152.0, to=96, level=(248, 216)),
	"wall_steck_salathe": dict(title="Beside Sentinel Rock", lonlat=(-119.5941, 37.7302), up=488.0, to=350, level=(152, 98)),
	"wall_cathedral_peak": dict(title="Beside Cathedral Peak", lonlat=(-119.4042, 37.8468), up=244.0, to=118, level=(140, 100)),
	"wall_higher_cathedral_spire": dict(title="Beside Higher Cathedral Spire", lonlat=(-119.6312, 37.7152), foot=1700.0, up=152.0, to=346, level=(200, 150)),
	"wall_glacier_point_apron": dict(title="Beside the Apron", lonlat=(-119.5692, 37.7352), up=274.0, to=66, level=(230, 190)),
	"wall_firefall_slab": dict(title="Beside the Firefall Slab", lonlat=(-119.5706, 37.7363), up=61.0, to=18, level=(232, 216)),
	"wall_lyell_glacier": dict(title="Beside the Lyell Glacier", lonlat=(-119.2690, 37.7475), up=305.0, to=8, level=(120, 80)),
	"wall_separate_reality": dict(title="Beside Separate Reality", lonlat=(-119.6708, 37.7196), foot=1387.0, up=37.0, to=74, level=(165, 160), wide=True),
	"wall_swan_slab": dict(title="Beside Swan Slab", lonlat=(-119.6030, 37.7419), up=30.0, to=146, level=(262, 254)),
	"wall_midnight_lightning": dict(title="Beside the Columbia Boulder", lonlat=(-119.6040, 37.7418), up=8.0, to=145, level=(260, 256)),
}
WALL_HPX, WALL_VPX = 10.0, 15.0
WALL_X = 710.0  # the column `to` stands in: the strip runs from the wall's edge to the gauges
WALL_EDGE = 500  # nothing left of this column shows below the top of the wall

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


def bake(ex, ey, proj, eye_h=3.0, near=30.0, terrain=None, clear=220.0, sea=None, rock=False, log=print):
	t0 = time.time()
	deck = paint.cloud_deck(sea) if sea else None
	sc = S.build((ex, ey), proj, eye_h=eye_h, near=near, terrain=terrain.flooded(deck) if sea else terrain, log=log)
	if sea:
		sc.dry = terrain
		top = deck(sc.X, sc.Y)
		# (the last few metres before the map's edge: level cloud)
		edge = np.isnan(sc.Z)
		sc.Z[edge] = top[edge]
		sc.n_fine[edge] = sc.n_broad[edge] = (0.0, 0.0, 1.0)
		sc.material[sc.land & ~(terrain.height(sc.X, sc.Y) >= top)] = S.CLOUD
	if rock:
		# a top-out stands on granite: the near ground is rock, not the land
		# cover map's 10 m guess of woods, meadow or brush
		sc.material[sc.land & (sc.depth < 200.0) & np.isin(sc.material, (S.FOREST, S.MEADOW, S.SCRUB))] = S.ROCK
	alb = paint.ground_albedo(sc, clear)
	tree_id, tree_part, info = paint.trees(sc, clear=clear, log=log)
	alb, n_fine, n_broad, X, Y, Z, depth, mat = paint.apply_trees(sc, alb, tree_id, tree_part, info)
	tree_d = np.where(tree_id >= 0, depth, np.inf).astype(np.float32)
	fall, perm, mist = paint.falls(sc, tree_d, log=log)
	sun = paint.sunlight(sc, n_fine, n_broad, X, Y, Z, mat, log=log)
	land = sc.land | (mat == S.TREE)
	if sea:
		cloud = mat == S.CLOUD
		alb[cloud] = (0.95, 0.94, 0.97)
		sun[cloud] = paint.cloud_light(sc, X[cloud], Y[cloud], Z[cloud], n_broad[cloud] * 0.5 + n_fine[cloud] * 0.5)
		fall[cloud] = perm[cloud] = 0.0
		# it laps at the slopes that stand out of it
		wisp = np.clip(1.0 - (Z - top) / (30.0 + 70.0 * S.fbm(X / 240.0, Y / 240.0, 97, 3)), 0.0, 1.0)
		mist = np.where(cloud, 0.0, np.maximum(mist, wisp * land * (depth > 400.0))).astype(np.float32)
	# the ground at your feet, below the nearest thing the eye's line meets
	below = ~np.flip(np.maximum.accumulate(np.flip(land, 0), axis=0), 0)
	feet = np.maximum.accumulate(land, axis=0) & below
	last = np.clip(np.argmax(feet, axis=0) - 1, 0, None)[None, :]  # the row where each column's ground ends
	feet |= below & ~land.any(axis=0)[None, :] & (proj.angle(np.arange(proj.height) + 0.5) < -3.0)[:, None]
	land = land | feet
	depth = np.where(feet, near, depth).astype(np.float32)
	alb = np.where(feet[..., None], np.array([0.20, 0.19, 0.16], np.float32), alb).astype(np.float32)
	sun = np.where(feet[..., None], np.take_along_axis(sun, last[..., None], 0) if rock else 0.0, sun).astype(np.float32)
	if rock:
		# the slab you stand on runs on toward you as it lay out there
		down = np.tan(np.radians(np.maximum(-proj.angle(np.arange(proj.height) + 0.5), 0.5)))[:, None]
		depth = np.where(feet, near * down[last[0], 0][None, :] / down, depth).astype(np.float32)
		round_you = np.radians(proj.az0 + (np.arange(proj.width) + 0.5) / proj.hpx)[None, :]
		X = np.where(feet, ex + np.sin(round_you) * depth, X)
		Y = np.where(feet, ey + np.cos(round_you) * depth, Y)
		n_broad = np.where(feet[..., None], np.array([0.0, 0.0, 1.0]), n_broad)
	# sky light: how open a spot is, with a little more on what faces up and
	# toward you, so shaded rock keeps its relief
	az = np.radians(proj.az0 + (np.arange(proj.width) + 0.5) / proj.hpx)[None, :]
	toward = -(n_fine[..., 0] * np.sin(az) + n_fine[..., 1] * np.cos(az))
	skyl = np.clip(np.nan_to_num(sc.open, nan=0.5), 0, 1) ** 1.25 * (0.62 + 0.26 * n_fine[..., 2] + 0.18 * np.clip(toward, -1, 1))
	tree = mat == S.TREE
	skyl = np.where(tree, 0.5 + 0.2 * n_fine[..., 2], skyl)
	if rock:
		skyl = np.where(feet, np.take_along_axis(skyl, last, 0), skyl)
	if sea:
		# the heaps stand in the light of the dawn sky, their creases in shade
		skyl = np.where(cloud, 0.45 + 0.75 * paint.cloud_heaps(X, Y) / 100.0 + 0.5 * n_fine[..., 0], skyl)
	# (still water is marked where a fall keeps its staying power: see the shader)
	perm = np.where(sc.lake & (fall <= 0.0), 1.0, perm).astype(np.float32)
	b = {"albedo": alb, "sun": sun, "open": np.clip(skyl, 0, 1).astype(np.float32), "depth": depth, "land": land, "material": mat,
		"fall": fall, "perm": perm, "mist": mist, "snow": snow_value(sc, Z, n_broad, sc.slope, mat),
		"row_deg": proj.angle(np.arange(proj.height) + 0.5), "X": X, "Y": Y, "Z": Z, "lie": n_broad, "az0": float(proj.az0), "hpx": float(proj.hpx)}
	log("  baked in %.0f s" % (time.time() - t0))
	return sc, b


def _coarse(T, ex, ey, ez, az0, az1, near):
	P = cast.Proj(az0=az0, az1=az1, hpx=1.0, vpx=1.5, top=40.0, bottom=-60.0, knee=-90.0)
	return P, cast.cast(T, (ex, ey, ez), P, near=near)


def summit_of(T, ex, ey, radius, log=print):
	"""The highest ground within `radius` metres: the true top of a peak or spire."""
	g = np.arange(-radius, radius + 0.1, 2.0)
	gx, gy = np.meshgrid(ex + g, ey + g)
	hz = np.where(np.hypot(gx - ex, gy - ey) <= radius, T.height(gx, gy), -np.inf)
	k = int(np.argmax(hz))
	x, y = float(gx.ravel()[k]), float(gy.ravel()[k])
	log("  the top is %.0f m away, at %.0f m" % (math.hypot(x - ex, y - ey), float(hz.ravel()[k])))
	return x, y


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


REACH_NEAR, REACH_OCTAVES, BLOCK, STACK = 8.0, 14.0, 8, 64  # (as in vista_picture.gdshader)
CREST_LOW, CREST_STEP = -30.0, 0.3


def reach(b, climb):
	"""How far away each texel is, finely enough to move the eye down the wall:
	octaves past 8 m in two bytes (all ones is sky), and in the third how high
	(degrees) the row's block of 8 stands from the foot of the route, `climb`
	metres down, or in each block's second row its stack of 64, for the
	shader's search (row_seen)."""
	H, W = b["land"].shape
	o = np.where(b["land"], np.log2(np.maximum(b["depth"], REACH_NEAR) / REACH_NEAR) / REACH_OCTAVES, 1.0)
	fine = np.round(np.clip(o, 0.0, 1.0) * 65535.0).astype(np.uint32)
	fine[b["land"]] = np.minimum(fine[b["land"]], 65534)
	far = REACH_NEAR * np.exp2(fine / 65535.0 * REACH_OCTAVES)
	stands = np.degrees(np.arctan(np.tan(np.radians(b["row_deg"]))[:, None] + climb / far))
	stands = np.clip(np.ceil((stands - CREST_LOW) / CREST_STEP), 0, 255).astype(np.uint8)
	crest = np.zeros((H, W), np.uint8)
	for top in range(0, H, BLOCK):
		crest[top:top + BLOCK] = stands[top:top + BLOCK].max(axis=0)
	for top in range(0, H, STACK):
		crest[min(top + 1, H - 1)] = stands[top:top + STACK].max(axis=0)
	return np.dstack([(fine >> 8).astype(np.uint8), (fine & 255).astype(np.uint8), crest])

def summit_rock(b):
	"""The granite under your feet on a summit, close enough to see the grain:
	speckled grey stone, joints, lichen, and knobs and dishes that catch the
	sun (the survey's 1 m heights are smooth this close)."""
	from paint import close_granite, lerp, smooth
	X, Y, Z, d = (b[k].astype(np.float64) for k in ("X", "Y", "Z", "depth"))
	at = np.nonzero(b["land"] & (b["material"] == S.ROCK) & (d < 320.0))
	X, Y, Z, d = X[at], Y[at], Z[at], d[at]
	w = smooth(320.0, 70.0, d)
	px = d * math.radians(1.0 / b["hpx"])  # a texel's width on the ground, metres
	lie = b["lie"][at].astype(np.float64)
	flat = close_granite(X, Y, px, 60, False)
	# (on a steep face, laid out along it and up it)
	out = np.maximum(np.hypot(lie[:, 0], lie[:, 1]), 1e-6)
	ax, ay = -lie[:, 1] / out, lie[:, 0] / out
	turn = np.round(np.arctan2(ay, ax) / 0.35) * 0.35  # (in facets, so the lines stay put)
	ax, ay = np.cos(turn), np.sin(turn)
	wall = close_granite(X * ax + Y * ay, Z, px, 160, True)
	up = smooth(0.45, 0.62, lie[:, 2])
	g = lerp(wall[0], flat[0], up)
	crack = wall[1] * (1.0 - up) + flat[1] * up
	b["albedo"][at] = lerp(b["albedo"][at], g, w).astype(np.float32)
	# knobs and dishes: a little relief that faces each baked sun, or away
	knobs = 2.2 * smooth(110.0, 25.0, d) * (0.45 + 0.55 * up)
	gx = flat[2] * up + wall[2] * ax * (1.0 - up)
	gy = flat[3] * up + wall[2] * ay * (1.0 - up)
	gx, gy = gx * knobs, gy * knobs
	sun = b["sun"][at].astype(np.float64)
	for i, (bearing, height) in enumerate(paint.SUNS):
		a = math.radians(bearing)
		k = 1.0 / max(math.tan(math.radians(height)), 0.35)
		tilt = 1.0 - np.clip((gx * math.sin(a) + gy * math.cos(a)) * k, -0.6, 0.7)
		lit = sun[:, i] * tilt * (1.0 - 0.6 * crack)
		sun[:, i] = sun[:, i] * (1 - w) + np.clip(lit, 0.0, 1.0) * w
	b["sun"][at] = sun.astype(np.float32)


def export(vid, view, previews=(), log=print, out=None):
	"""Bakes a view and writes it to assets/vistas/<vid>/, or to the folder out."""
	tune = TUNE.get(vid, {})
	if vid.startswith("topout_"):
		# standing on the top: eye at head height, the rock from a few steps out
		tune = dict(dict(near=5.0, eye_h=1.7), **tune)
	wall = vid.startswith("wall_")
	if wall:
		# from the air, down to all but the ground under you
		tune = dict(hpx=WALL_HPX, vpx=WALL_VPX, seek=0, near=60.0, knee=-40.0,
			bottom=-75.0 if view["up"] > 200.0 else -45.0)
	tune = dict(tune, **{k: v for k, v in view.items() if k in ("top", "bottom", "seek", "near", "eye_h", "summit", "hpx", "vpx")})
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
	if tune.get("summit"):
		ex, ey = summit_of(T, ex, ey, tune["summit"], log)
		T = cast.Terrain(ex, ey)
	ex2, ey2 = best_eye(T, ex, ey, az0, az1, tune.get("seek", 60.0), eye_h, log)
	if (ex2, ey2) != (ex, ey):
		ex, ey = ex2, ey2
		T = cast.Terrain(ex, ey)
	ground = float(T.height(np.array([ex]), np.array([ey]))[0])
	if wall:
		eye_h = view.get("foot", ground) + view["up"] + 3.0 - ground
	ez = ground + eye_h
	top, bottom = frame(T, ex, ey, ez, az0, az1, near)
	top, bottom = tune.get("top", top), tune.get("bottom", bottom)
	if vid.startswith("topout_"):
		# not straight down the wall: out over the country
		bottom = max(bottom, -36.0)
	if wall and "top" not in tune:
		# up to the skyline and the trees on it (the sky above needs no picture)
		Q, D = _coarse(T, ex, ey, ez, az0, az1, near)
		top = round(float(Q.angle(np.argmax(np.isfinite(D).any(axis=1)))) + 3.0, 1)
	P = cast.Proj(az0=az0, az1=az1, hpx=tune.get("hpx", HPX), vpx=tune.get("vpx", VPX), top=top, bottom=bottom, knee=tune.get("knee", -14.0))
	if vid.startswith("topout_") and P.height < SCREEN_H:
		# sky enough to fill the screen without stretching the picture
		P.top = top = top + (SCREEN_H - P.height + 1) / P.vpx
	log("%s: %d x %d, %.0f to %.0f degrees up" % (vid, P.width, P.height, bottom, top))
	rock = vid.startswith("topout_") or view.get("rock", False)
	sc, b = bake(ex, ey, P, eye_h=eye_h, near=near, terrain=T, clear=view.get("clear", 220.0), sea=view.get("sea"), rock=rock, log=log)
	anc = anchors(view, b, P, T, sc.eye, log)
	if rock:
		summit_rock(b)
	out = out or os.path.join(ROOT, "assets", "vistas", vid)
	os.makedirs(out, exist_ok=True)
	if wall and not view.get("wide"):
		# your own wall hides the left of the screen, up to its top: nothing to keep there
		low = P.angle(np.arange(P.height) + 0.5) < (2.0 * view["level"][1] - 330.0) / P.vpx
		hide = np.zeros(b["land"].shape, bool)
		hide[low, :WALL_EDGE] = True
		b["land"] = b["land"] & ~hide
		for k in ("albedo", "sun", "open", "snow", "fall", "perm", "mist", "material"):
			b[k] = np.where(hide[..., None] if b[k].ndim == 3 else hide, 0, b[k]).astype(b[k].dtype)
	land = b["land"]
	_save(os.path.join(out, "albedo.webp"), np.dstack([_steps(b["albedo"], 32), land.astype(np.float32)]))
	# (finer on the smooth slab you stand on, where a step would show as an edge)
	slab = land & (b["material"] == S.ROCK) & (b["depth"] < 320.0) & rock
	sun = np.where(slab[..., None], _steps(b["sun"], 52), _steps(b["sun"], 16))
	sun[..., 3] = (1.0 + 254.0 * sun[..., 3]) / 255.0
	_save(os.path.join(out, "light.webp"), sun)
	depth = np.sqrt(np.clip(np.where(land, b["depth"], DEPTH_FAR) / DEPTH_FAR, 0.0, 1.0))
	opening = np.where(slab, _steps(b["open"], 86), _steps(b["open"], 32))
	_save(os.path.join(out, "terrain.webp"), np.dstack([opening, depth, _steps(b["snow"], 32),
		(b["material"].astype(np.float32) + 1.0) * 32.0 / 255.0]))
	_save(os.path.join(out, "water.webp"), np.dstack([_steps(b["fall"], 8), _steps(b["perm"], 16), _steps(b["mist"], 8)]))
	lon2, lat2 = geo.lonlat(ex, ey)
	meta = {"title": view["title"], "az0": az0, "az1": az1, "hpx": P.hpx, "vpx": P.vpx, "top": top, "bottom": bottom, "knee": P.knee,
		"squeeze": P.squeeze, "size": [P.width, P.height], "horizon_row": round(float(P.row(0.0)), 2),
		"eye": {"lon": round(lon2, 5), "lat": round(lat2, 5), "elevation_m": round(ez)},
		# land running off the top edge: the game won't tip the view past it
		"top_land": bool(land[0].mean() > 0.01), "anchors": anc}
	if wall:
		meta["climb_m"] = view["up"]
		meta["level"] = list(view["level"])
		Image.fromarray(reach(b, view["up"])).save(os.path.join(out, "reach.webp"), "WEBP", lossless=True, method=6, exact=True)
	if rock or vid.startswith(("game_", "wall_")):
		# you stand out in the sun, not back from a railing in shade
		meta["lit_near"] = True
		b["lit_near"] = True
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
	vpath = os.path.join(HERE, "cache", "views.json")
	views = json.load(open(vpath)) if os.path.exists(vpath) else {}
	for st in WALLS.values():
		left = st["to"] - WALL_X / WALL_HPX
		st.update(az=(left, left + 960.0 / WALL_HPX), find=[])
	for sid, st in list(STORY.items()) + list(TOPOUT.items()) + list(GAMES.items()) + list(RAFT.items()) + list(WALLS.items()):
		views[sid] = dict(st, **{"from": st["az"][0], "to": st["az"][1],
			"targets": [{"id": t, "bearing": 0.0, "mi": 0.0, "floor": False, "fall": False} for t in st["find"]]})
	if args in (["story"], ["topout"], ["game"], ["raft"], ["wall"]):
		ids = [i for i in views if i.startswith(args[0] + "_")]
	else:
		ids = list(views) if args == ["all"] else args
	if "clouds" in ids or args == ["all"]:
		export_clouds()
		ids = [i for i in ids if i != "clouds"]
	for vid in ids:
		export(vid, views[vid], previews)
