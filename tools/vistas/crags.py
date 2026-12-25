"""The rock of the far views, cut into flat planes like the cliffs and peaks
on the maps (tools/blender/formation_shape.py, which this uses).

Two kinds of rock. Where the lidar sees the ground well (domes, slabs, ribs
and gullies, the Royal Arches) its real shape is all there is: small planes
follow it, each one flat tone, with a dark line down every crease and a light
one along every brow. But the lidar looks down, so on a sheer wall its
samples lie ten metres and more apart and the wall comes out smooth, or
combed into streaks. There the rock is broken the way granite breaks: great
planes that keep to the real corners, a few of which lean a little, with
long corners, roofs and joints between, and the marks water leaves.

The formations on the maps are lit in Blender. A view can't be: it goes round
the compass, so the sun stands on another side of every column. So the light
is worked out here, the same way: one sun, its shadows, and the open sky that
the cracks and the undersides see less of.
"""
from __future__ import annotations

import importlib.util
import math
import os
import sys
from types import SimpleNamespace

import numpy as np
from numba import njit, prange
from scipy import ndimage as ndi

TOOLS = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(TOOLS, "blender"))
import formation_shape as shape  # noqa: E402

import geo  # noqa: E402
from scene import ROCK  # noqa: E402

NEAR = 60.0  # metres: what lies closer is the rock you stand on (underfoot.py), and is no cliff
SAME = 0.05  # rock no farther apart than this (as a share of its distance) is one wall


def smooth(a, b, x):
	t = np.clip((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


def turn(sc):
	"""The way every column looks: its bearing, in radians."""
	P = sc.proj
	return np.radians(P.az0 + (np.arange(P.width) + 0.5) / P.hpx)[None, :]


def facing(n, az):
	"""Normals (east, north, up) as the picture sees them: right, up, toward us."""
	s, c = np.sin(az), np.cos(az)
	return n[..., 0] * c - n[..., 1] * s, n[..., 2], -(n[..., 0] * s + n[..., 1] * c)


def lie(sc):
	"""Which way the land faces, its broad shape with some of its detail."""
	n = sc.n_fine * 0.65 + sc.n_broad * 0.35
	return n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)


def blind(sc, rock):
	"""How little the lidar shows of a face, 0 (all of it) to 1: by how many
	texels lie between two of its samples there."""
	res = np.full(sc.depth.shape, 32.0, np.float32)
	for (a, x0, y1, m), most in reversed(list(zip(sc.terrain.levels, (2.5, 10.0, 24.0)))):
		inside = (sc.X > x0) & (sc.X < x0 + a.shape[1] * m) & (sc.Y < y1) & (sc.Y > y1 - a.shape[0] * m)
		res[inside & (sc.foot < most)] = m
	up = np.minimum(sc.n_fine[..., 2], sc.n_broad[..., 2])
	apart = res * np.sqrt(1.0 - np.clip(up, 0.03, 1.0) ** 2) / np.clip(up, 0.03, 1.0) / np.maximum(sc.foot, 0.1)
	b = np.where(rock, smooth(4.0, 10.0, apart) * smooth(52.0, 64.0, np.degrees(np.arccos(np.clip(up, -1, 1)))), 0.0)
	w = ndi.gaussian_filter(rock.astype(np.float32), 4.0)
	return np.where(rock, ndi.gaussian_filter(b.astype(np.float32), 4.0) / np.maximum(w, 1e-3), 0.0)


def ground(sc, keep, tall, step, sheer, smooth=0.8):
	"""formation_shape's Ground of the rock in [keep], upright where [sheer]."""
	nx, ny, nz = (a.astype(np.float32) for a in facing(lie(sc), turn(sc)))
	d = np.log(np.maximum(np.where(sc.land, sc.depth, 1.0), 1.0)) / step  # (one texel across is one of these, however far off)
	view = SimpleNamespace(hit=sc.land, nx=nx, ny=ny, nz=np.maximum(nz, 0.02), dist=d.astype(np.float32), slope=np.nan_to_num(sc.slope), z=np.nan_to_num(sc.Z))
	g = shape.Ground(view, keep, 1.0, tall, smooth, drop=14.0)
	g.steep = sheer.astype(np.float32)
	return g


@njit(parallel=True, fastmath=True, cache=True)
def _shadow(z, on, dist, sx, sy, sz, far, out):
	"""Which texels lie in the shade of the relief [z] of their own wall (the
	land's own shadows are the lidar's): sx, sy (down) and sz (toward us) are
	one texel's step to the sun in each column."""
	H, W = z.shape
	for y in prange(H):
		for x in range(W):
			out[y, x] = 0.0
			if not on[y, x]:
				continue
			dx, dy, dz = sx[x], sy[x], sz[x]
			px, py, pz = x + 0.0, y + 0.0, z[y, x] + 0.35
			for k in range(far):
				px += dx
				py += dy
				pz += dz
				i, j = int(round(px)), int(round(py))
				if i < 0 or j < 0 or i >= W or j >= H:
					break
				if on[j, i] and z[j, i] > pz + 0.15 and abs(dist[j, i] - dist[y, x]) < SAME:
					out[y, x] = 1.0
					break


@njit(parallel=True, fastmath=True, cache=True)
def _open(z, on, dist, reach, out):
	"""How much of the sky each texel sees over the relief round it, 0 to 1."""
	H, W = z.shape
	ways = [(1.0, 0.0), (0.7, -0.7), (0.0, -1.0), (-0.7, -0.7), (-1.0, 0.0), (-0.7, 0.7), (0.0, 1.0), (0.7, 0.7)]
	for y in prange(H):
		for x in range(W):
			out[y, x] = 1.0
			if not on[y, x]:
				continue
			seen = 0.0
			for dx, dy in ways:
				top = 0.0
				for k in range(1, reach, 1 if reach < 10 else 2):
					i, j = int(x + dx * k + 0.5), int(y + dy * k + 0.5)
					if i < 0 or j < 0 or i >= W or j >= H:
						break
					t = (z[j, i] - z[y, x]) / k
					if t > top and on[j, i] and abs(dist[j, i] - dist[y, x]) < SAME:
						top = t
				seen += 1.0 / math.sqrt(1.0 + top * top)
			out[y, x] = seen / 8.0


def tidy(on, rock, small=5):
	"""Drops the specks and fills the pinholes of a shape drawn on the rock."""
	for want in (True, False):
		lab, n = ndi.label((on == want) & rock, np.ones((3, 3)) if want else None)
		few = np.bincount(lab.ravel(), minlength=n + 1) < small
		few[0] = False
		on = np.where(few[lab], not want, on)
	return on & rock


def upright(on):
	"""The shapes of [on] that are taller than wide."""
	lab, n = ndi.label(on, np.ones((3, 3)))
	keep = np.zeros(n + 1, bool)
	for i, (y, x) in enumerate(ndi.find_objects(lab)):
		keep[i + 1] = y.stop - y.start > 1.5 * (x.stop - x.start)
	return keep[lab]


def steps(a, by):
	return np.round(a / by) * by


class Crags:
	"""The rock of a scene: its planes, and the relief of its sheer walls."""

	def __init__(self, sc, mat, seed=1):
		P = sc.proj
		self.sc, self.tall, self.az = sc, P.vpx / P.hpx, turn(sc)
		self.face = facing(lie(sc), self.az)
		step = math.radians(1.0 / P.hpx)
		# (under the trees that stand on it too)
		self.rock = rock = sc.land & (sc.material == ROCK) & (sc.depth > NEAR)
		self.seen = rock & (mat == ROCK)
		self.dist = np.log(np.maximum(np.where(sc.land, sc.depth, 1.0), 1.0)).astype(np.float32)
		H, W = rock.shape
		self.sheer = blind(sc, rock)
		self.z, self.z0 = np.zeros((H, W), np.float32), np.zeros((H, W), np.float32)
		self.lab, self.big = np.full((H, W), -1, np.int32), np.full((H, W), -1, np.int32)
		near = 0.0
		for i, B in enumerate(BANDS):
			keep = rock & (sc.foot >= near) & (sc.foot < B.far)
			near = B.far
			if keep.sum() < 300:
				continue
			# only as much of the picture as the band lies in
			ys, xs = np.nonzero(keep)
			at = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
			part = SimpleNamespace(proj=SimpleNamespace(az0=P.az0 + at[1].start / P.hpx, hpx=P.hpx, width=at[1].stop - at[1].start),
				**{k: getattr(sc, k)[at] for k in ("n_fine", "n_broad", "land", "depth", "slope", "Z")})
			on, s = keep[at], seed + 20 * i
			g = ground(part, on, self.tall, step, self.sheer[at])
			g.patches(B.broken, s)
			one = shape.split(g, B.big, 2.4 * self.tall, s + 1, alike=18.0)
			wall = mean_of(self.sheer[at], one, on)[np.maximum(one, 0)] > 0.5
			# the lidar's own shape, in small planes; and the walls', in great ones
			everywhere = SimpleNamespace(**{**vars(g), "broken": np.ones_like(g.broken)})
			real = shape.split(everywhere, B.fine, 1.25 * self.tall, s + 2, alike=36.0, inside=one, rounds=4)
			walls = shape.split(g, B.small, 1.9 * self.tall, s + 3, alike=14.0, inside=one, plain=0.2)
			z = shape.tilt(g.z, one, g, B.lean, 0.10, B.proud, 14.0, s + 4)
			z = shape.tilt(z, walls, g, B.lean * 0.6, 0.10, B.proud * 0.4, 6.0, s + 5, patchy=True)
			if B.long:
				shape.corners(z, g, 0.9 * B.many, s + 6, long=B.long, deep=B.deep)
				if B.span:
					shape.roofs(z, g, 0.4, s + 7, span=B.span, deep=(B.deep[0] * 0.7, B.deep[1] * 0.6))
				shape.joints(z, g, 0.8 * B.many, s + 8)
			lab = np.where(wall, walls, real + walls.max() + 1)
			lab = np.unique(lab[on], return_inverse=True)[1]
			self.z[at][on], self.z0[at][on] = z[on], g.z[on]
			self.lab[at][on] = lab + self.lab.max() + 1
			self.big[at][on] = one[on] + self.big.max() + 1
		self.wall = self.flat(self.sheer, by=self.big) > 0.5
		self.wall &= rock
		# where one wall ends and another, or no rock, begins
		self.ends = ~rock
		for ax in (0, 1):
			gap = np.abs(np.diff(np.where(rock, self.dist, 99.0), axis=ax)) > 0.02
			self.ends |= np.pad(gap, [(1, 0) if k == ax else (0, 0) for k in (0, 1)]) | np.pad(gap, [(0, 1) if k == ax else (0, 0) for k in (0, 1)])

		self.rel = self.clean(self.relief(), 0.2)

	def flat(self, a, use=None, bare=0.0, by=None):
		"""[a] with every plane at its mean: over the pixels of [use] alone, if
		given, and [bare] where a plane has none."""
		lab = self.lab if by is None else by
		on = lab >= 0
		m = on if use is None else on & use
		out = a.astype(np.float32).copy()
		for k in range(a.shape[-1] if a.ndim == 3 else 1):
			v, to = (a[..., k], out[..., k]) if a.ndim == 3 else (a, out)
			to[on] = mean_of(v, lab, m, bare)[lab[on]]
		return out

	def normals(self, z):
		"""Which way each plane of the relief [z] faces: right, up, toward us."""
		gy, gx = np.gradient(z)
		gx, gy = (self.flat(np.clip(g, -4, 4), ~self.ends) for g in (gx, gy))
		n = np.dstack([-gx, gy * self.tall, np.ones_like(gx)])
		return n / np.linalg.norm(n, axis=-1, keepdims=True)

	def lines(self):
		"""The lines of the real ground: its creases (-2 the deep ones, -1 the
		joints of quiet rock) and its brows (2, 1)."""
		nx, ny, _ = facing(self.sc.n_fine, self.az)
		w = np.maximum(ndi.gaussian_filter(self.rock.astype(np.float32), 0.9), 0.05)
		nx, ny = (ndi.gaussian_filter(np.where(self.rock, a, 0.0).astype(np.float32), 0.9) / w for a in (nx, ny))
		bend = np.gradient(nx, axis=1) - np.gradient(ny, axis=0) / self.tall
		ok = self.rock & ~ndi.binary_dilation(self.ends, iterations=1)
		bend = np.where(ok, bend, 0.0)
		loud = np.sqrt(ndi.gaussian_filter(bend * bend, 14.0) / np.maximum(ndi.gaussian_filter(ok.astype(np.float32), 14.0), 0.05))
		fine, quiet = bend / np.maximum(loud, 0.012), loud < 0.06
		out = np.zeros(bend.shape, np.int8)
		for lit, want, small in ((1, quiet & (fine > 1.35), 7), (-1, quiet & (fine < -1.25), 7),
				(2, bend > np.maximum(BROW, 1.7 * loud), 9), (-2, bend < -np.maximum(CREASE, 1.6 * loud), 9)):
			out[tidy(ok & want, self.rock, small)] = lit
		return out

	def sun(self, n, n0, az, el, shade, far=70):
		"""How much of a sun at that bearing and height each texel of rock
		gets, 0 to 1. [n], [n0]: how the relief faces, broken and whole;
		[shade]: the land's own shadows (1 in the sun)."""
		a, e = np.radians(az) - self.az, math.radians(el)
		s = (np.cos(e) * np.sin(a), math.sin(e), -np.cos(e) * np.cos(a))
		lam = np.clip(sum(f * k for f, k in zip(self.face, s)), 0, 1)
		# a wall is one sweep of rock, and some of its planes stand a step off it
		off = sum((n[..., i] - n0[..., i]) * k for i, k in enumerate(s))
		whole, own = self.flat(lam, by=self.big), self.flat(lam)
		sweep = np.where(np.abs(own - whole) < 0.14, whole, own)
		stand = sweep + np.where(off < -0.11, -0.16, np.where(off > 0.13, 0.12, 0.0)) * smooth(0.0, 0.12, sweep)
		much = np.where(self.wall & (self.sc.foot > 1.5), 0.16, 0.10) * smooth(0.0, 0.12, np.where(self.wall, sweep, lam))
		out = np.where(self.wall, stand, self.clean(lam, 0.09)) + much * self.rel
		sx, sy, sz = s[0][0], np.full(self.az.shape[1], -s[1] * self.tall), s[2][0]
		ln = np.maximum(np.maximum(np.abs(sx), np.abs(sy)), 1e-3)
		dark = np.empty(self.z.shape, np.float32)
		_shadow(self.z, self.rock, self.dist, (sx / ln).astype(np.float32), (sy / ln).astype(np.float32), (sz / ln).astype(np.float32), far, dark)
		# (the lidar's shadows come in combs too, on a wall)
		w = np.maximum(ndi.gaussian_filter(self.rock.astype(np.float32), 2.0), 0.05)
		shade = np.where(self.wall, ndi.gaussian_filter(np.where(self.rock, shade, 0.0).astype(np.float32), 2.0) / w, shade)
		half = ndi.median_filter(dark > 0.5, 3) & self.wall
		half = np.where(self.sc.foot < 2.0, tidy(half, self.rock, 12), upright(tidy(half, self.rock, 24)))
		out = np.where(half, out * 0.4, out)
		return np.clip(steps(out, 0.09), 0, 1).astype(np.float32), tidy(shade < 0.5, self.rock, 8)

	def clean(self, a, by):
		"""[a] laid in flat tones [by] apart, with no specks."""
		a = steps(ndi.median_filter(a.astype(np.float32), 3), by)
		return ndi.median_filter(a, 3)

	def relief(self):
		"""How the real ground stands out from its broad shape as light from
		the upper left would show it, about -1 to 1: what is quiet is brought
		up, so a smooth dome shows its joints as a broken ridge does its ribs."""
		w = np.maximum(ndi.gaussian_filter(self.rock.astype(np.float32), 0.7), 0.05)
		(nx, ny, _), (bx, by, _) = facing(self.sc.n_fine, self.az), facing(self.sc.n_broad, self.az)
		d = np.where(self.rock & ~self.ends, (ny - by) * 0.75 - (nx - bx) * 0.6, 0.0).astype(np.float32)
		d = ndi.gaussian_filter(d, 0.7) / w
		much = np.maximum(ndi.gaussian_filter(self.rock.astype(np.float32), 16.0), 0.05)
		loud = np.sqrt(ndi.gaussian_filter(d * d, 16.0) / much)
		return np.clip(d / np.maximum(loud * 2.2, 0.05), -1, 1)

	def sky(self, reach=18):
		out = np.empty(self.z.shape, np.float32)
		_open(self.z, self.rock, self.dist, reach, out)
		return np.where(self.wall, out, 1.0)


def mean_of(v, lab, on, bare=0.0):
	"""The mean of [v] over each plane of [lab], where [on]."""
	n = int(lab.max()) + 1
	on = on & (lab >= 0)
	c = np.bincount(lab[on], minlength=n)
	return np.where(c > 0, np.bincount(lab[on], v[on], n) / np.maximum(c, 1), bare)


CREASE, BROW = 0.075, 0.085  # how sharply the ground bends there, a texel

# How the rock breaks, by how many metres a texel covers ([far]: up to how
# many). [big]: a great plane's area in texels; [small]: of the planes let
# into a wall's; [fine]: of the planes that follow the lidar; [lean], [proud]:
# how the walls' planes lean, and stand out; [many]: how many corners and
# joints they have; [long], [deep]: a corner's height and how far it steps
# back; [span]: a roof's width, near enough to see one
BANDS = [SimpleNamespace(far=f, big=b, small=s, fine=n, lean=l, proud=p, broken=k, many=m, long=lo, span=sp, deep=d) for f, b, s, n, l, p, k, m, lo, sp, d in (
	(1.5, 6500, 950, 90, 0.24, 4.0, 0.45, 1.0, (120, 380), (30, 130), (3.0, 9.0)),
	(3.0, 4200, 620, 74, 0.26, 3.5, 0.5, 1.3, (90, 300), (24, 100), (2.5, 8.0)),
	(8.0, 1700, 280, 56, 0.32, 2.6, 0.6, 2.6, (40, 150), None, (2.0, 5.5)),
	(22.0, 620, 120, 44, 0.36, 2.0, 0.7, 4.0, (24, 60), None, (1.5, 3.0)),
	(1e9, 260, 70, 36, 0.36, 1.6, 0.7, 0.0, None, None, None))]
RELIEF = 0.45  # how much more the light plays over the real ground than it would


def marks(c, sc, seed):
	"""What runs down and stains the walls, with crisp edges: the black
	streaks and pale washes of water, from the rim and the lips of roofs, and
	the gold of the faces that stay dry."""
	rock, H, W = c.rock, *c.rock.shape
	steep = c.wall
	if not steep.any():
		return steep, steep, steep
	above = np.vstack([np.zeros((1, W), bool), rock[:-1]])
	brow = np.vstack([np.zeros((1, W)), np.diff(c.dist, axis=0)]) < -0.03  # (a nearer wall's top against a farther one)
	tops = ndi.binary_dilation(rock & (~above | brow), iterations=2) | (np.vstack([np.zeros((1, W)), np.diff(c.z, axis=0)]) < -3.0)
	acc = np.zeros((H, W), np.int8)
	for lo, hi, much, long, size in ((0.0, 3.0, 2.0, (60, 260), 0.8), (3.0, 1e9, 4.0, (26, 130), 0.45)):
		on = rock & (sc.foot >= lo) & (sc.foot < hi)
		acc = np.where(on, shape.runs(tops & on & steep, much, seed + 81 + int(lo), long, size), acc)
	v = c.flat(shape.fold(W, H, 34, 90, seed + 85) + 0.5 * shape.fold(W, H, 12, 44, seed + 86))
	dry = steep & (acc == 0)
	gold = dry & (v > np.quantile(v[steep], 0.88))
	return tidy(steep & (acc > 1), rock, 7), tidy(steep & (acc == 1), rock, 12), tidy(gold, rock, 14)


def dark_rock(sc, rock):
	"""The dark diorite of El Capitan's North America Wall, where it stands:
	the shape the maps' El Capitan has (tools/art32/walls32/paint.py)."""
	path, name = list(sys.path), "map_walls"  # (that folder has a paint.py too)
	if name not in sys.modules:
		spec = importlib.util.spec_from_file_location(name, os.path.join(TOOLS, "art32", "walls32", "paint.py"))
		sys.modules[name] = importlib.util.module_from_spec(spec)
		spec.loader.exec_module(sys.modules[name])
		sys.path[:] = path
	walls = sys.modules[name]
	wall = walls.WALLS["el_capitan_meadow"]
	(ax, ay), (bx, by) = (geo.utm(p[1], p[0]) for p in (walls.NOSE, wall.looks[0].toward))
	ln = math.hypot(bx - ax, by - ay)
	rx, ry = (bx - ax) / ln, (by - ay) / ln
	u, off = (sc.X - ax) * rx + (sc.Y - ay) * ry, np.abs((sc.Y - ay) * rx - (sc.X - ax) * ry)
	on = rock & (off < 450.0) & (u > 0.0) & (u < 800.0) & (ndi.gaussian_filter(sc.n_broad[..., 0], 3.0) > 0.05)  # (not round the Nose)
	return tidy(on & walls.inside(u, np.nan_to_num(sc.Z), next(d for k, d in wall.features if k == "diorite")), rock, 12) if on.any() else on


def over_rock(a, rock, wide):
	"""[a] evened out over the rock about each texel."""
	w = np.maximum(ndi.gaussian_filter(rock.astype(np.float32), wide), 1e-3)
	return np.dstack([ndi.gaussian_filter(np.where(rock, a[..., k], 0.0).astype(np.float32), wide) / w for k in range(a.shape[-1])])


def granite(rgb):
	"""A colour of rock, to the nearest of a painter's few: in how light, how
	warm and how green it is."""
	l = rgb.mean(-1, keepdims=True)
	warm = np.maximum(steps((rgb[..., :1] - rgb[..., 2:]) / np.maximum(l, 1e-3), 0.06), 0.0)  # (the sky makes the shade blue enough)
	# (and granite is never pink; the crest's old lavas are red)
	green = np.maximum(steps((rgb[..., 1:2] - l) / np.maximum(l, 1e-3), 0.015), -0.35 * np.clip(warm - 0.28, 0, 1))
	l = steps(l, 0.05)
	return np.concatenate([l * (1 + warm / 2 - green / 2), l * (1 + green), l * (1 - warm / 2 - green / 2)], -1)


def dress(sc, b, ground, shade, mat, seed=1):
	"""The baked view [b] with its rock cut into planes: new colours, light,
	sky light and snow for it, the rest as it was. [ground]: ground_albedo()'s
	colours; [shade]: the land's own cast shadows under each of paint.SUNS."""
	import paint
	c = Crags(sc, mat, seed)
	rock, out = c.seen, dict(b)
	if not rock.any():
		return out
	n, n0, line, rel = c.normals(c.z), c.normals(c.z0), c.lines(), c.rel
	sun = b["sun"].copy()
	for k, (az, el) in enumerate(paint.SUNS):
		lam, dark = c.sun(n, n0, az, el, shade[..., k])
		lam = np.clip(lam + 0.06 * line.clip(0) * (lam > 0.12) - 0.08 * (-line).clip(0), 0, 1)
		sun[..., k] = np.where(rock, lam * ~dark, sun[..., k])
	seen = c.sky()
	# (and in the shade a wall's planes part by which way they lean)
	lean = (n[..., 1] - n0[..., 1]) * 0.8 - (n[..., 0] - n0[..., 0]) * 0.6
	lean = np.where(lean < -0.12, 0.84, np.where(lean > 0.12, 1.14, 1.0))
	walls = c.flat(sc.open, by=c.big) * (0.45 + 0.65 * c.flat(seen)) * lean * np.where(tidy(seen < 0.60, c.rock), 0.72, 1.0)
	open_ = np.where(c.wall, walls, sc.open)
	# (level rock sees more of it than upright rock)
	up = np.clip(sc.n_fine[..., 2] * 0.6 + sc.n_broad[..., 2] * 0.4, 0, 1)
	open_ = np.where(c.wall, steps(open_ * (0.82 + 0.3 * c.flat(up)) * (1.0 + 0.25 * rel), 0.06), c.clean(open_ * (0.82 + 0.3 * up) * (1.0 + 0.5 * rel), 0.06) * np.where(line < 0, 1.0 + 0.1 * line, 1.0))
	open_ = np.where(rock, np.clip(open_, 0, 1), b["open"])
	alb = granite(np.where(c.wall[..., None], c.flat(over_rock(ground, c.rock, 24.0), by=c.big), over_rock(ground, c.rock, 14.0)))
	alb = alb * np.where(line < 0, 1.0 + 0.07 * line, 1.0 + 0.03 * line)[..., None]
	alb = np.where(dark_rock(sc, c.rock)[..., None], alb * 0.35 + np.array((0.36, 0.37, 0.41)) * 0.65, alb)
	black, pale, gold = marks(c, sc, seed)
	for on, tone, much in ((gold, (0.80, 0.63, 0.45), 0.45), (pale, (0.56, 0.55, 0.55), 0.35), (black, (0.31, 0.32, 0.38), 0.50)):
		alb = np.where(on[..., None], alb * (1 - much) + np.array(tone) * much, alb)
	alb = np.where(rock[..., None], alb, b["albedo"])
	# snow, plane by plane: more on a wall's planes that lean back, less on
	# those that hang over (bake.py's snow_value() takes 0.7 off from 42 to 64
	# degrees)
	up, slope = n[..., 1] - n0[..., 1], c.flat(np.nan_to_num(sc.slope))
	lies = slope - 40.0 * np.clip(up - 0.05, 0, 0.5) + 30.0 * np.clip(-up - 0.05, 0, 0.5)
	snow = c.flat(b["snow"]) + np.where(c.wall, np.clip((slope - 42.0) / 22.0, 0, 1) - np.clip((lies - 42.0) / 22.0, 0, 1), 0.0) * 0.7
	out.update(sun=sun, open=open_.astype(np.float32), albedo=alb.astype(np.float32), snow=np.where(rock, np.clip(snow, 0, 1), b["snow"]).astype(np.float32))
	return out
