"""Lines of sight across the real terrain: for every pixel of a panorama, how
far the eye sees before it meets the ground.

The panorama is a cylinder round the eye. Across, pixels are even in
bearing. Up and down they are even in angle near the level line (stretched
by Proj.vpx, as panorama painters stretch the vertical so walls stand tall)
and squeezed below Proj.knee, so a view straight down off a rim still fits.
"""
from __future__ import annotations

import copy
import math
from dataclasses import dataclass

import numpy as np
from numba import njit, prange

import geo

EARTH_R = 6371000.0
REFRACTION = 0.13
CURVE = (1.0 - REFRACTION) / (2.0 * EARTH_R)


@dataclass
class Proj:
	az0: float  # bearing of the left edge, degrees
	az1: float
	hpx: float  # pixels per degree across
	vpx: float  # pixels per degree up and down, above the knee
	top: float  # degrees above level at the top row
	bottom: float  # degrees (negative) at the bottom row
	knee: float = -14.0  # below this the vertical is squeezed
	squeeze: float = 0.5

	@property
	def width(self) -> int:
		return int(round((self.az1 - self.az0) * self.hpx))

	@property
	def height(self) -> int:
		return int(math.ceil(self.row(self.bottom)))

	def row(self, deg):
		"""Row (float, 0 the top edge) of an angle above level."""
		deg = np.asarray(deg, np.float64)
		lin = (self.top - deg) * self.vpx
		low = (self.top - self.knee) * self.vpx + (self.knee - deg) * self.vpx * self.squeeze
		return np.where(deg >= self.knee, lin, low)

	def angle(self, row):
		row = np.asarray(row, np.float64)
		knee_row = (self.top - self.knee) * self.vpx
		lin = self.top - row / self.vpx
		low = self.knee - (row - knee_row) / (self.vpx * self.squeeze)
		return np.where(row <= knee_row, lin, low)

	def col(self, bearing):
		return ((np.asarray(bearing, np.float64) - self.az0) % 360.0) * self.hpx


class Terrain:
	"""Heights round an eye: 1 m close by, 4 m across the middle distance,
	16 m beyond, and the 32 m map of the whole range past that."""

	def __init__(self, ex: float, ey: float, r1: float = 1600.0, r4: float = 7000.0, r16: float = 30000.0):
		self.far = geo.far()
		self.levels = []
		for res, r in ((1, r1), (4, r4), (16, r16)):
			x0, y0 = math.floor((ex - r) / 16) * 16, math.floor((ey - r) / 16) * 16
			x1, y1 = x0 + math.ceil(2 * r / 16) * 16, y0 + math.ceil(2 * r / 16) * 16
			a = geo.lidar(x0, y0, x1, y1, res)
			self.levels.append([a, float(x0), float(y1), float(res)])
		# holes (and the country past the survey) from the next coarser map
		fa = (self.far, geo.FAR[0], geo.FAR[3], geo.FAR_RES)
		for i in (2, 1, 0):
			a, x0, yt, res = self.levels[i]
			bad = np.isnan(a)
			if bad.any():
				rr, cc = np.nonzero(bad)
				xs = x0 + (cc + 0.5) * res
				ys = yt - (rr + 0.5) * res
				coarse = fa if i == 2 else tuple(self.levels[i + 1])
				a[rr, cc] = sample_grid(coarse[0], coarse[1], coarse[2], coarse[3], xs, ys)
				bad2 = np.isnan(a)
				if bad2.any():
					rr, cc = np.nonzero(bad2)
					a[rr, cc] = sample_grid(fa[0], fa[1], fa[2], fa[3], x0 + (cc + 0.5) * res, yt - (rr + 0.5) * res)
		self._pack()

	def _pack(self):
		self.args = (self.levels[0][0], self.levels[0][1], self.levels[0][2],
			self.levels[1][0], self.levels[1][1], self.levels[1][2],
			self.levels[2][0], self.levels[2][1], self.levels[2][2],
			self.far, float(geo.FAR[0]), float(geo.FAR[3]))

	def flooded(self, deck) -> "Terrain":
		"""The same country with a sea of cloud lying in it: deck(x, y) is how
		high its top is."""
		def fill(a, x0, yt, res):
			out = np.empty_like(a)
			xs = x0 + (np.arange(a.shape[1]) + 0.5) * res
			for r in range(0, a.shape[0], 256):
				ys = yt - (np.arange(r, min(r + 256, a.shape[0])) + 0.5) * res
				out[r:r + 256] = np.maximum(a[r:r + 256], deck(*np.meshgrid(xs, ys)))
			return out
		sea = copy.copy(self)
		sea.levels = [[fill(*level)] + level[1:] for level in self.levels]
		sea.far = fill(self.far, geo.FAR[0], geo.FAR[3], geo.FAR_RES)
		sea._pack()
		return sea

	def height(self, x, y):
		x = np.ascontiguousarray(x, np.float64)
		y = np.ascontiguousarray(y, np.float64)
		return heights(x.ravel(), y.ravel(), *self.args).reshape(x.shape)


@njit(cache=True, inline="always")
def _bil(g, x0, yt, res, x, y):
	fx = (x - x0) / res - 0.5
	fy = (yt - y) / res - 0.5
	h, w = g.shape
	if fx < 0.0 or fy < 0.0 or fx > w - 1.001 or fy > h - 1.001:
		return np.nan
	ix = int(fx)
	iy = int(fy)
	tx = fx - ix
	ty = fy - iy
	a = g[iy, ix] * (1.0 - tx) + g[iy, ix + 1] * tx
	b = g[iy + 1, ix] * (1.0 - tx) + g[iy + 1, ix + 1] * tx
	return a * (1.0 - ty) + b * ty


@njit(cache=True, inline="always")
def _h(g1, x1, y1, g4, x4, y4, g16, x16, y16, gf, xf, yf, x, y):
	v = _bil(g1, x1, y1, 1.0, x, y)
	if v == v:
		return v
	v = _bil(g4, x4, y4, 4.0, x, y)
	if v == v:
		return v
	v = _bil(g16, x16, y16, 16.0, x, y)
	if v == v:
		return v
	return _bil(gf, xf, yf, 32.0, x, y)


@njit(cache=True, inline="always")
def _h_min(g1, x1, y1, g4, x4, y4, g16, x16, y16, gf, xf, yf, x, y, res):
	"""Height from the map no finer than res (so a far sample isn't noisy)."""
	v = np.nan
	if res < 2.5:
		v = _bil(g1, x1, y1, 1.0, x, y)
		if v == v:
			return v
	if res < 10.0:
		v = _bil(g4, x4, y4, 4.0, x, y)
		if v == v:
			return v
	if res < 24.0:
		v = _bil(g16, x16, y16, 16.0, x, y)
		if v == v:
			return v
	return _bil(gf, xf, yf, 32.0, x, y)


@njit(cache=True, parallel=True)
def heights(xs, ys, g1, x1, y1, g4, x4, y4, g16, x16, y16, gf, xf, yf):
	out = np.empty(xs.size, np.float32)
	for i in prange(xs.size):
		out[i] = _h(g1, x1, y1, g4, x4, y4, g16, x16, y16, gf, xf, yf, xs[i], ys[i])
	return out


@njit(cache=True, parallel=True)
def heights_at(xs, ys, res, g1, x1, y1, g4, x4, y4, g16, x16, y16, gf, xf, yf):
	out = np.empty(xs.size, np.float32)
	for i in prange(xs.size):
		out[i] = _h_min(g1, x1, y1, g4, x4, y4, g16, x16, y16, gf, xf, yf, xs[i], ys[i], res[i])
	return out


@njit(cache=True, parallel=True)
def sample_grid(g, x0, yt, res, xs, ys):
	out = np.empty(xs.size, np.float32)
	for i in prange(xs.size):
		out[i] = _bil(g, x0, yt, res, xs[i], ys[i])
	return out


@njit(cache=True, parallel=True)
def _cast(ex, ey, ez, az0, hpx, W, row_deg, near, reach, g1, x1, y1, g4, x4, y4, g16, x16, y16, gf, xf, yf):
	"""row_deg: the angle above level of each row's middle, top to bottom."""
	H = row_deg.size
	depth = np.full((H, W), np.inf, np.float32)
	tan_px = math.tan(math.radians(1.0 / hpx))
	for c in prange(W):
		az = math.radians(az0 + (c + 0.5) / hpx)
		sx = math.sin(az)
		sy = math.cos(az)
		d = near
		row = H - 1  # the lowest row not yet filled
		prev_d = near
		prev_t = -1e9
		best = -1e9
		while d < reach and row >= 0:
			step = max(0.6, d * tan_px * 0.5)
			x = ex + sx * d
			y = ey + sy * d
			h = _h_min(g1, x1, y1, g4, x4, y4, g16, x16, y16, gf, xf, yf, x, y, step * 1.4)
			if h != h:
				break
			t = math.degrees(math.atan2(h - d * d * CURVE - ez, d))
			if t > best:
				# the ground rose into view between the last sample and this one
				if prev_t < -1e8:
					# the first sample: what lies below it is under your feet
					while row >= 0 and row_deg[row] <= t:
						row -= 1
				while row >= 0 and row_deg[row] <= t:
					a = row_deg[row]
					if prev_t > -1e8 and t > prev_t:
						f = (a - prev_t) / (t - prev_t)
						if f < 0.0:
							f = 0.0
						depth[row, c] = prev_d + (d - prev_d) * f
					else:
						depth[row, c] = d
					row -= 1
				best = t
			prev_d = d
			prev_t = t
			d += step
	return depth


def cast(terrain: Terrain, eye, proj: Proj, near: float = 30.0, reach: float = 110000.0) -> np.ndarray:
	"""Distance along the ground (metres) to what each pixel sees; inf is sky."""
	rows = proj.angle(np.arange(proj.height) + 0.5).astype(np.float64)
	return _cast(float(eye[0]), float(eye[1]), float(eye[2]), float(proj.az0), float(proj.hpx), proj.width, rows,
		float(near), float(reach), *terrain.args)


@njit(cache=True, parallel=True)
def _shadow(xs, ys, zs, foot, sx, sy, tan_el, reach, g1, x1, y1, g4, x4, y4, g16, x16, y16, gf, xf, yf):
	"""1 where the sun reaches a point, 0 in cast shadow (soft at the edge)."""
	out = np.ones(xs.size, np.float32)
	for i in prange(xs.size):
		if zs[i] != zs[i]:
			continue
		d = max(2.0, foot[i] * 1.5)
		step = max(1.5, foot[i])
		lit = 1.0
		while d < reach:
			x = xs[i] + sx * d
			y = ys[i] + sy * d
			h = _h_min(g1, x1, y1, g4, x4, y4, g16, x16, y16, gf, xf, yf, x, y, step)
			if h != h:
				break
			ray = zs[i] + d * tan_el + d * d * CURVE
			over = (h - ray) / (d * 0.012 + 1.5)
			if over > 0.0:
				lit = min(lit, 1.0 - over)
				if lit <= 0.0:
					lit = 0.0
					break
			if ray > 4500.0:
				break
			d += step
			step *= 1.06
		out[i] = lit
	return out


def shadow(terrain: Terrain, xs, ys, zs, foot, sun_az: float, sun_el: float, reach: float = 40000.0) -> np.ndarray:
	a = math.radians(sun_az)
	shape = xs.shape
	f = lambda v: np.ascontiguousarray(v, np.float64).ravel()
	return _shadow(f(xs), f(ys), f(zs), f(foot), math.sin(a), math.cos(a), math.tan(math.radians(sun_el)), reach,
		*terrain.args).reshape(shape)


@njit(cache=True, parallel=True)
def _openness(xs, ys, zs, foot, g1, x1, y1, g4, x4, y4, g16, x16, y16, gf, xf, yf):
	"""How much sky a point sees (1 an open top, toward 0 in a cleft)."""
	out = np.ones(xs.size, np.float32)
	for i in prange(xs.size):
		if zs[i] != zs[i]:
			continue
		total = 0.0
		for k in range(8):
			a = k * math.pi / 4.0 + 0.3
			sx = math.sin(a)
			sy = math.cos(a)
			d = max(3.0, foot[i] * 2.0)
			top = 0.0
			for s in range(14):
				h = _h_min(g1, x1, y1, g4, x4, y4, g16, x16, y16, gf, xf, yf, xs[i] + sx * d, ys[i] + sy * d, d * 0.3)
				if h != h:
					break
				t = (h - zs[i]) / d
				if t > top:
					top = t
				d *= 1.55
			total += math.atan(top)
		out[i] = 1.0 - total / (8.0 * math.pi / 2.0)
	return out


def openness(terrain: Terrain, xs, ys, zs, foot) -> np.ndarray:
	shape = xs.shape
	f = lambda v: np.ascontiguousarray(v, np.float64).ravel()
	return _openness(f(xs), f(ys), f(zs), f(foot), *terrain.args).reshape(shape)
