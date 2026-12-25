"""What a panorama's every pixel is looking at: where on the ground, how far,
which way the ground faces, how open it is to the sky, what grows there, and
where the water is.
"""
from __future__ import annotations

import math
import os
from dataclasses import dataclass

import numpy as np
from scipy import ndimage

import cast
import geo
import hydro

# materials
ROCK, FOREST, MEADOW, WATER, FALL, SCRUB, TREE, CLOUD = 0, 1, 2, 3, 4, 5, 6, 7
RIVER_KM2 = 45.0  # drained area where a creek is wide enough to see as water
CREEK_KM2 = 1.2  # ... and where one makes a waterfall worth painting


def hash2(ix, iy, seed=0):
	"""Even noise in [0, 1) for integer lattice points."""
	h = (np.asarray(ix, np.int64) * 374761393 + np.asarray(iy, np.int64) * 668265263 + (seed * 1013904223) % 2147483647) & 0xFFFFFFFF
	h = (h ^ (h >> 13)) * 1274126177 & 0xFFFFFFFF
	h = h ^ (h >> 16)
	return (h & 0xFFFFFF) / float(0x1000000)


def vnoise(x, y, seed=0):
	"""Smooth value noise in [0, 1)."""
	x = np.asarray(x, np.float64)
	y = np.asarray(y, np.float64)
	ix = np.floor(x).astype(np.int64)
	iy = np.floor(y).astype(np.int64)
	fx = x - ix
	fy = y - iy
	fx = fx * fx * (3 - 2 * fx)
	fy = fy * fy * (3 - 2 * fy)
	a = hash2(ix, iy, seed)
	b = hash2(ix + 1, iy, seed)
	c = hash2(ix, iy + 1, seed)
	d = hash2(ix + 1, iy + 1, seed)
	return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(x, y, seed=0, octaves=4):
	out = 0.0
	amp = 0.5
	total = 0.0
	for o in range(octaves):
		out = out + vnoise(x * (2 ** o), y * (2 ** o), seed + o * 17) * amp
		total += amp
		amp *= 0.5
	return out / total


@dataclass
class Scene:
	proj: cast.Proj
	eye: tuple
	terrain: cast.Terrain
	depth: np.ndarray  # metres along the ground; inf is sky
	land: np.ndarray  # bool
	X: np.ndarray
	Y: np.ndarray
	Z: np.ndarray
	foot: np.ndarray  # metres a pixel covers there
	n_fine: np.ndarray  # unit normals (east, north, up)
	n_broad: np.ndarray
	slope: np.ndarray  # degrees, of the broad shape
	open: np.ndarray  # 0..1
	cover: np.ndarray  # WorldCover class
	material: np.ndarray
	river: np.ndarray  # metres inside a river's bank (negative is dry land)
	local: dict  # the local flow maps, for the waterfalls
	dry: cast.Terrain | None = None  # the ground itself, where a sea of cloud lies on it
	lake: np.ndarray | None = None  # bool: still water, which freezes up high (a river runs on)

	def project(self, x, y, z):
		"""World points -> (col, row, distance) in the panorama."""
		dx = np.asarray(x, np.float64) - self.eye[0]
		dy = np.asarray(y, np.float64) - self.eye[1]
		d = np.hypot(dx, dy)
		az = np.degrees(np.arctan2(dx, dy))
		col = self.proj.col(az)
		t = np.degrees(np.arctan2(np.asarray(z, np.float64) - d * d * cast.CURVE - self.eye[2], np.maximum(d, 0.1)))
		return col, self.proj.row(t), d


def _normals(terrain, X, Y, s):
	f = lambda a, b: cast.heights_at(np.ascontiguousarray(a, np.float64).ravel(), np.ascontiguousarray(b, np.float64).ravel(),
		np.ascontiguousarray(s, np.float64).ravel(), *terrain.args).reshape(X.shape)
	zx = (f(X + s, Y) - f(X - s, Y)) / (2 * s)
	zy = (f(X, Y + s) - f(X, Y - s)) / (2 * s)
	# (level where the map runs out beside it)
	n = np.stack([-np.nan_to_num(zx), -np.nan_to_num(zy), np.ones_like(zx)], -1).astype(np.float32)
	n /= np.linalg.norm(n, axis=-1, keepdims=True)
	return n


def local_flow(terrain: cast.Terrain, level: int):
	"""Drained area (sq km) on one of the terrain's own height maps, with the
	rivers that enter its box carrying what they drained upstream."""
	a, x0, yt, res = terrain.levels[level]
	far_area = hydro.far_flow()
	h, w = a.shape
	cell = res * res / 1e6
	seed = np.ones((h, w), np.float64)
	big = ndimage.maximum_filter(far_area, size=5)
	xs = x0 + (np.arange(w) + 0.5) * res
	ys = yt - (np.arange(h) + 0.5) * res
	gx, gy = np.meshgrid(xs, ys)
	cap = cast.sample_grid(big, geo.FAR[0], geo.FAR[3], geo.FAR_RES, gx.ravel(), gy.ravel()).reshape(h, w)
	cap = np.nan_to_num(cap, nan=0.0)
	edge = np.zeros((h, w), bool)
	edge[0, :] = edge[-1, :] = edge[:, 0] = edge[:, -1] = True
	raw = cast.sample_grid(far_area, geo.FAR[0], geo.FAR[3], geo.FAR_RES, gx.ravel(), gy.ravel()).reshape(h, w)
	raw = np.nan_to_num(raw, nan=0.0)
	# one seed per far cell's worth of edge, so a river isn't counted many times
	share = (res / geo.FAR_RES)
	seed[edge & (raw > 2.0)] += raw[edge & (raw > 2.0)] / cell * share
	area, filled, recv = hydro.flow(a, res, seed)
	area = np.minimum(area, np.maximum(cap * 1.15, 0.05))
	return {"area": area.astype(np.float32), "recv": recv, "x0": x0, "yt": yt, "res": res, "z": a, "filled": filled}


def ragged(x, y):
	"""Where to look a spot up in the land cover map: a few metres off, more
	here and less there, so the edges of its 10 m squares wander as the edges
	of real woods and meadows do."""
	return (x + (fbm(x / 21.0, y / 21.0, 71, 4) - 0.5) * 38.0, y + (fbm(x / 21.0, y / 21.0, 72, 4) - 0.5) * 38.0)


def _river_field(fl):
	"""Metres inside the nearest river's bank (positive in the water)."""
	if "river" in fl:
		return fl["river"]
	fl["river"] = _river_field_make(fl)
	return fl["river"]


def _river_field_make(fl):
	area = fl["area"]
	res = fl["res"]
	chan = area >= RIVER_KM2
	# a river on a real slope is white water, handled with the falls
	if not chan.any():
		return np.full(area.shape, -1e4, np.float32)
	dist, (ir, ic) = ndimage.distance_transform_edt(~chan, sampling=res, return_indices=True)
	half = np.clip(5.0 * (area[ir, ic] / 50.0) ** 0.42, 5.0, 26.0) * 1.5
	return (half - dist).astype(np.float32)


def build(eye_xy, proj: cast.Proj, eye_h: float = 3.0, near: float = 30.0, terrain: cast.Terrain | None = None,
		log=print) -> Scene:
	ex, ey = eye_xy
	T = terrain or cast.Terrain(ex, ey)
	ground = float(T.height(np.array([ex]), np.array([ey]))[0])
	ez = ground + eye_h
	log("  eye at %.0f m (ground %.0f)" % (ez, ground))
	D = cast.cast(T, (ex, ey, ez), proj, near=near)
	H, W = D.shape
	land = np.isfinite(D)
	# below the skyline it's all ground: what the line of sight skipped (a rise
	# at your feet hides what's under it) is the ground you stand on
	# (the cast starts `near` out, to look past the lip of an overlook). A
	# second cast from two steps away finds that ground as it really lies.
	feet = cast.cast(T, (ex, ey, ez), proj, near=2.0)
	feet_land = np.isfinite(feet)
	none = ~land.any(axis=0)[None, :]
	hole = ~land & (np.maximum.accumulate(land, axis=0) | (none & np.maximum.accumulate(feet_land, axis=0)))
	down = np.maximum(-proj.angle(np.arange(H) + 0.5), 1.0)[:, None]
	fall_away = np.tan(np.radians(down))
	plane = np.clip(eye_h / fall_away, 0.4, 2.0) * np.ones((1, W))
	# (closer than those two steps it runs on toward you as it lay there)
	known = land | feet_land
	last = H - 1 - np.argmax(known[::-1], axis=0)
	plane = np.where(known.any(axis=0)[None, :], np.maximum(2.0 * fall_away[last, 0][None, :] / fall_away, 0.4), plane)
	D = np.where(hole, np.where(feet_land, np.minimum(feet, near), plane), D).astype(np.float32)
	land = land | hole
	az = np.radians(proj.az0 + (np.arange(W) + 0.5) / proj.hpx)[None, :]
	d = np.where(land, D, 1.0).astype(np.float64)
	X = ex + np.sin(az) * d
	Y = ey + np.cos(az) * d
	foot = (d * math.tan(math.radians(1.0 / proj.hpx))).astype(np.float64)
	Z = T.height(X, Y).astype(np.float32)
	n_fine = _normals(T, X, Y, np.maximum(foot * 0.8, 1.2))
	n_broad = _normals(T, X, Y, np.maximum(foot * 5.0, 14.0))
	slope = np.degrees(np.arccos(np.clip(n_broad[..., 2], -1, 1))).astype(np.float32)
	op = cast.openness(T, X, Y, np.where(land, Z, np.nan), foot)
	log("  cast %dx%d, %.0f%% land" % (W, H, land.mean() * 100))

	# land cover: 10 m out to 30 km, guessed from height and steepness beyond
	r = 30000
	cx0, cy0 = math.floor((ex - r) / 10) * 10, math.floor((ey - r) / 10) * 10
	cov_grid = geo.cover(cx0, cy0, cx0 + 2 * r, cy0 + 2 * r, 10)
	rx, ry = ragged(X, Y)
	ci = np.clip(((rx - cx0) / 10).astype(np.int64), 0, cov_grid.shape[1] - 1)
	cj = np.clip(((cy0 + 2 * r - ry) / 10).astype(np.int64), 0, cov_grid.shape[0] - 1)
	inside = (X > cx0) & (X < cx0 + 2 * r) & (Y > cy0) & (Y < cy0 + 2 * r)
	cov = np.where(inside, cov_grid[cj, ci], 0).astype(np.uint8)
	guess = np.where((Z < 2950) & (slope < 33), 10, 60).astype(np.uint8)
	cov = np.where(cov == 0, guess, cov)

	# water: lakes from the land cover, rivers from the flow
	local = {4: local_flow(T, 1), 16: local_flow(T, 2)}
	river = np.full((H, W), -1e4, np.float32)
	for key in (16, 4):
		fl = local[key]
		f = _river_field(fl)
		v = cast.sample_grid(f, fl["x0"], fl["yt"], fl["res"], X.ravel(), Y.ravel()).reshape(H, W)
		river = np.where(np.isnan(v), river, v)
	mat = np.full((H, W), ROCK, np.uint8)
	flat = slope < 34
	mat[(cov == 10) & (slope < 44)] = FOREST
	# (meadow and brush give out a little higher here and lower there, not at one level line)
	up = Z + (fbm(X / 190.0, Y / 190.0, 73, 4) - 0.5) * 520.0
	lean = slope + (fbm(X / 45.0, Y / 45.0, 74, 3) - 0.5) * 10.0
	mat[((cov == 20) | (cov == 30) | (cov == 90) | (cov == 100)) & (lean < 9.0) & (up < 3100)] = MEADOW
	mat[((cov == 20) | (cov == 30)) & (lean >= 9.0) & (slope < 30) & (up < 3000)] = SCRUB
	mat[(cov == 80) & (slope < 12)] = WATER
	mat[(river > 0) & (slope < 16)] = WATER
	mat[~land] = ROCK
	# a lake is open water 50 m across and more; up among the tarns the creeks
	# are under the snow as well
	wide = ndimage.binary_dilation(ndimage.binary_erosion(cov_grid == 80, iterations=2), iterations=4)
	lake = (mat == WATER) & (wide[cj, ci] | (Z > 2850.0))
	# (it lies level: where a reservoir is drawn down, the shore the map still
	# calls water stands bare above it)
	which = ndimage.label(wide)[0][cj, ci] * lake
	for k in np.unique(which[which > 0]):
		still = (which == k) & (slope < 1.5)
		if still.any():
			mat[(which == k) & (Z > np.median(Z[still]) + 1.5)] = ROCK
	lake &= mat == WATER
	return Scene(proj, (ex, ey, ez), T, D, land, X, Y, Z, foot.astype(np.float32), n_fine, n_broad, slope, op, cov, mat, river, local, lake=lake)
