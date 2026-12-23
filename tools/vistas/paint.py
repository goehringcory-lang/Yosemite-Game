"""Paints a Scene: the colour of every pixel's ground in flat light, the trees
standing on it, the falls running down it, and how much sun reaches each
pixel at four times of day. The game's shader (and look.py here) puts the
light, the haze, the season and the sky on top.
"""
from __future__ import annotations

import math

import numpy as np
from numba import njit

import cast
import scene as S
from scene import CLOUD, FALL, FOREST, MEADOW, ROCK, SCRUB, TREE, WATER, fbm, hash2, vnoise

# the four suns baked into a view: bearing, height (degrees)
SUNS = [(78.0, 5.0), (108.0, 34.0), (252.0, 34.0), (283.0, 5.0)]


def smooth(a, b, x):
	t = np.clip((np.asarray(x, np.float64) - a) / (b - a), 0.0, 1.0)
	return t * t * (3 - 2 * t)


def lerp(a, b, t):
	t = np.asarray(t, np.float64)[..., None]
	return np.asarray(a, np.float64) * (1 - t) + np.asarray(b, np.float64) * t


def ground_albedo(sc: S.Scene, clear: float = 220.0) -> np.ndarray:
	X, Y, Z = sc.X, sc.Y, sc.Z.astype(np.float64)
	foot = sc.foot.astype(np.float64)
	steep_f = np.degrees(np.arccos(np.clip(sc.n_fine[..., 2], -1, 1)))
	# granite: cream where it weathers warm, grey where it's fresh or wet
	big = fbm(X / 1100.0, Y / 1100.0, 3, 3)
	warm = np.array([0.80, 0.73, 0.62])
	cool = np.array([0.66, 0.67, 0.70])
	rock = lerp(cool, warm, smooth(0.38, 0.62, big))
	# the red and brown metamorphic rock of the crest (Dana, Gibbs, the Ritter Range)
	red = smooth(292000.0, 300000.0, X + (Y - 4190000.0) * 0.25) * smooth(0.35, 0.6, fbm(X / 2300.0, Y / 2300.0, 9, 3))
	rock = lerp(rock, np.array([0.66, 0.50, 0.42]), red * 0.85)
	# water streaks down the steep faces: the same across a column of cliff
	face = smooth(50.0, 68.0, steep_f)
	st = fbm(X / 13.0, Y / 13.0, 5, 3)
	st2 = fbm(X / 44.0, Y / 44.0, 6, 2)
	streak = smooth(0.6, 0.74, st * 0.65 + st2 * 0.35) * face * smooth(0.3, 0.62, vnoise(X / 170.0 + Z / 110.0, Y / 170.0, 8) + 0.2)
	rock = lerp(rock, np.array([0.30, 0.31, 0.37]), streak * 0.62)
	pale = smooth(0.7, 0.82, fbm(X / 16.0 + 40.0, Y / 16.0, 7, 2)) * face
	rock = lerp(rock, np.array([0.92, 0.88, 0.78]), pale * 0.4)
	# rust and gold where water and lichen stain the walls
	stain = smooth(0.58, 0.76, fbm(X / 260.0, Y / 260.0 + Z / 300.0, 41, 3)) * smooth(35.0, 60.0, steep_f)
	rock = lerp(rock, np.array([0.80, 0.60, 0.42]), stain * 0.45)
	# sheet joints: granite peels in shells, and the edges show as bands
	shell = vnoise(X / 420.0, Y / 420.0, 43) * 60.0 + Z
	joint = smooth(0.80, 0.94, vnoise(shell / 16.0, (X + Y) / 900.0, 44)) * smooth(28.0, 50.0, steep_f)
	rock = rock * (1.0 - 0.2 * joint)[..., None]
	# ledges and benches hold soil: a little darker and browner
	bench = smooth(38.0, 20.0, steep_f) * smooth(30.0, 44.0, sc.slope)
	rock = lerp(rock, np.array([0.62, 0.58, 0.50]), bench * 0.4)
	# gullies and cracks sit darker, edges and brows catch the light
	s = np.maximum(foot * 0.9, 1.5)
	hh = lambda dx, dy: cast.heights_at(np.ascontiguousarray(X + dx, np.float64).ravel(), np.ascontiguousarray(Y + dy, np.float64).ravel(),
		np.ascontiguousarray(s, np.float64).ravel(), *sc.terrain.args).reshape(X.shape).astype(np.float64)
	lap = (hh(s, 0) + hh(-s, 0) + hh(0, s) + hh(0, -s) - 4.0 * hh(0, 0)) / s
	lap = np.nan_to_num(lap)  # (level where the map runs out beside it)
	rock = rock * (1.0 - np.clip(lap * 0.075, -0.09, 0.22))[..., None]
	# lichen, duff and weather: nothing is one flat colour
	rock = rock * (0.9 + 0.2 * fbm(X / 70.0, Y / 70.0, 14, 3))[..., None]
	out = rock
	out = np.where((sc.material == SCRUB)[..., None], brush(sc, rock, X, Y, foot), out)
	# what lies between the plants close by: needles and sand over the rock
	litter = lerp(rock, np.array([0.47, 0.39, 0.29]), 0.3 + 0.45 * smooth(0.4, 0.6, fbm(X / 5.0, Y / 5.0, 37, 3)))
	litter = litter * (0.8 + 0.4 * fbm(X / 0.9, Y / 0.9, 38, 4))[..., None]
	# meadow: green by the water, gold where it's dry
	m = fbm(X / 160.0, Y / 160.0, 12, 3)
	meadow = lerp(np.array([0.50, 0.62, 0.27]), np.array([0.74, 0.70, 0.36]), smooth(0.35, 0.7, m))
	wet = smooth(-60.0, 0.0, sc.river)
	meadow = lerp(meadow, np.array([0.40, 0.56, 0.24]), wet * 0.6)
	meadow *= (0.9 + 0.2 * fbm(X / 7.0, Y / 7.0, 2, 3))[..., None]
	# (at your feet it is tufts with bare ground between, not one green sheet)
	blade = fbm(X / 0.7, Y / 0.7, 39, 4)
	tufts = smooth(0.0, 0.05, blade - 0.62 + 0.24 * smooth(0.35, 0.65, fbm(X / 9.0, Y / 9.0, 40, 3)))
	meadow = lerp(meadow, lerp(litter, meadow * (0.55 + 0.75 * blade)[..., None], tufts), smooth(270.0, 100.0, sc.depth))
	out = np.where((sc.material == MEADOW)[..., None], meadow, out)
	# the forest's canopy, seen from too far to tell the trees apart
	low = np.array([0.12, 0.22, 0.13])
	mid = np.array([0.10, 0.19, 0.13])
	high = np.array([0.12, 0.19, 0.15])
	canopy = lerp(lerp(low, mid, smooth(1300.0, 1900.0, Z)), high, smooth(2300.0, 2900.0, Z))
	c2 = np.clip((fbm(X / 11.0, Y / 11.0, 31, 3) - 0.5) * 2.2 + 0.5, 0.0, 1.0)
	c3 = fbm(X / 220.0, Y / 220.0, 33, 2)
	amp = smooth(60.0, 5.0, foot)
	canopy = canopy * (1.0 + ((c2 - 0.5) * 0.55 * amp + (c3 - 0.5) * 0.3))[..., None]
	# high up and on steep ground the trees stand apart: rock and brush between
	thin = np.maximum(smooth(2550.0, 2900.0, Z), smooth(32.0, 42.0, sc.slope)) * smooth(9.0, 2.5, foot)
	open_ground = lerp(rock, np.array([0.34, 0.37, 0.23]), smooth(0.42, 0.6, fbm(X / 8.0, Y / 8.0, 35, 3)) * 0.7)
	canopy = lerp(canopy, open_ground, thin * smooth(0.38, 0.52, fbm(X / 19.0, Y / 19.0, 36, 3)))
	# near enough to tell the trees apart, what shows between them is brush in
	# their shade, not the smooth green of a far wood
	under = brush(sc, rock, X, Y, foot, FOREST) * np.array([0.40, 0.52, 0.43])
	canopy = lerp(canopy, lerp(under, canopy, 0.62 - 0.4 * thin), smooth(5.0, 2.5, foot))
	# within `clear` metres no trees stand up (see trees()): bare needles, sand and rock
	canopy = lerp(canopy, litter, smooth(clear * 1.3, clear * 0.9, sc.depth))
	out = np.where((sc.material == FOREST)[..., None], canopy, out)
	# water
	lake = np.array([0.10, 0.30, 0.44])
	out = np.where((sc.material == WATER)[..., None], lake, out)
	return np.clip(out, 0.0, 1.0).astype(np.float32)


@njit(cache=True)
def _stand_brush(bush, tall, land):
	"""Stands the brush up off the ground it covers: [1 its shaded foot, 2 its
	leaves, 3 its sunny top, 0 none] for every pixel."""
	H, W = bush.shape
	part = np.zeros((H, W), np.uint8)
	for c in range(W):
		left = 0
		for r in range(H - 1, -1, -1):
			if not land[r, c]:
				left = 0
				continue
			if bush[r, c]:
				part[r, c] = 2 if left > 0 or (r < H - 1 and part[r + 1, c] > 0) else 1
				left = tall[r, c]
			elif left > 0:
				left -= 1
				part[r, c] = 2
			if part[r, c] == 0 and r < H - 1 and part[r + 1, c] == 2:
				part[r + 1, c] = 3
	return part


def brush(sc: S.Scene, rock, X, Y, foot, where=SCRUB):
	"""Manzanita, huckleberry oak and low pine on broken ground: clumps that
	gather here and thin out there, with gravel and slabs between them."""
	thick = smooth(0.34, 0.66, fbm(X / 52.0, Y / 52.0, 21, 3))
	lump = fbm(X / 6.5, Y / 6.5, 22, 3)
	deep = lump - (0.64 - 0.2 * thick)
	bush = (sc.material == where) & (deep > 0.0) & (sc.depth > 45.0)
	# (up to two metres tall, and low at the edge of a clump)
	high = 2.0 * np.clip(0.25 + deep / 0.09, 0.0, 1.0) * (0.6 + 0.6 * vnoise(X / 2.0, Y / 2.0, 25))
	tall = np.clip(np.round(high * sc.proj.vpx * 57.3 / np.maximum(sc.depth, 1.0)), 0, 40).astype(np.int32)
	part = _stand_brush(bush, tall, sc.land)
	ground = lerp(rock, np.array([0.66, 0.61, 0.52]), 0.45) * (0.9 + 0.2 * vnoise(X / 2.6, Y / 2.6, 23))[..., None]
	leaf = lerp(np.array([0.33, 0.40, 0.22]), np.array([0.44, 0.47, 0.27]), smooth(0.35, 0.65, vnoise(X / 24.0, Y / 24.0, 24)))
	shade = np.array([0.0, 0.66, 1.0, 1.22])[part] * (0.82 + 0.36 * vnoise(X / 1.7, Y / 1.7, 26))
	shade = shade * (1.0 + (vnoise(X / 0.45, Y / 0.45, 27) - 0.5) * 0.5 * smooth(0.5, 0.15, foot))
	near = np.where((part > 0)[..., None], leaf * shade[..., None], ground)
	# far off, where a clump is smaller than a pixel, they run together
	far = lerp(ground, leaf, 0.25 + 0.4 * thick)
	return lerp(far, near, smooth(9.0, 4.0, foot))


@njit(cache=True)
def _splat_trees(col, row, hpx, wpx, dist, tone, kind, D, tree_d, tree_id, tree_part):
	"""Draws tree shapes far to near. tree_part: 1 left side, 2 right, 3 core,
	4 the shaded foot. Returns nothing: fills the buffers."""
	H, W = D.shape
	for i in range(col.size):
		h = hpx[i]
		w = wpx[i]
		base = int(row[i])
		top = int(math.floor(row[i] - h))
		cx = col[i]
		d = dist[i]
		tall = base - top
		if tall < 1:
			tall = 1
		for r in range(top, base + 1):
			if r < 0 or r >= H:
				continue
			f = (r - top + 0.5) / (tall + 1.0)  # 0 at the tip, 1 at the foot
			saw = -1.0
			if kind[i] == 0:
				# a conifer: a spire, in tiers when it's big enough to show them
				half = w * (0.22 + 0.78 * f ** 0.75)
				if tall >= 9:
					tiers = max(3.0, tall / 3.5) if tall < 26 else tall / 6.5 + 3.5
					saw = (f * tiers) % 1.0
					half *= 0.72 + 0.4 * saw
				if tall >= 18:
					# ragged boughs: every row reaches its own way out
					n = math.sin((i * 7.31 + (r - top) * 3.17) * 12.9898) * 43758.5453
					half *= 0.8 + 0.34 * (n - math.floor(n))
				if f > 0.93 and tall >= 7:
					half = max(0.5, w * 0.12)  # the trunk
			else:
				# a round crown (oak, cottonwood) on a short trunk
				g = (f - 0.45) / 0.5
				half = w * math.sqrt(max(0.0, 1.0 - g * g)) if f < 0.92 else max(0.5, w * 0.12)
				if tall >= 14 and f < 0.92:
					half *= 0.86 + 0.14 * math.sin((r - top) * 0.9 + i)
			x0 = int(math.floor(cx - half + 0.5))
			x1 = int(math.floor(cx + half + 0.5))
			if x1 <= x0:
				x1 = x0 + 1
			for x in range(x0, x1):
				if x < 0 or x >= W:
					continue
				# only where the ground behind is no nearer than the tree
				if D[r, x] < d * 0.985 - 3.0:
					continue
				if tree_d[r, x] < d:
					continue
				tree_d[r, x] = d
				tree_id[r, x] = i
				u = (x + 0.5 - cx) / max(half, 0.5)
				# 1 the lit crown, 2 the far side, 3 the middle, 4 the foot in
				# its own shade; small trees are just tip, middle and foot
				part = 3
				if tall >= 11:
					if u < -0.2:
						part = 1
					elif u > 0.35:
						part = 2
				if f < 0.34:
					part = 1
				if f > 0.72:
					part = 4
				if tall >= 11 and u > 0.35 and f > 0.3:
					part = 2 if f <= 0.72 else 4
				if tall >= 18 and saw >= 0.0 and f <= 0.93:
					# a big tree shows each tier of boughs: lit along its top,
					# its underside in shadow, and needles catching the light
					m = math.sin(((x - int(cx)) * 5.7 + (r // 2) * 9.1 + i) * 12.9898) * 43758.5453
					m -= math.floor(m)
					droop = saw + 0.22 * u * u
					if droop < 0.34:
						part = 1 if u < 0.45 else 3
					elif droop > 0.8:
						part = 4
					else:
						part = 3 if u < 0.3 else 2
					if m > 0.86 and part != 4:
						part = 1 if u < 0.2 else 3
					elif m < 0.1:
						part = 4 if part == 2 else 2
				elif tall >= 14 and kind[i] != 0:
					# clumps of leaves on a broad crown
					m = math.sin(((x - int(cx)) // 3 * 5.7 + (r - top) // 3 * 9.1 + i) * 12.9898) * 43758.5453
					m -= math.floor(m)
					if m > 0.7 and u < 0.4:
						part = 1
					elif m < 0.2:
						part = 4
				tree_part[r, x] = part


def close_granite(U, V, px, seed, wall):
	"""The look of granite close to, over a surface laid out in metres
	(U along, V across or up): its colour, its joints (0..1) and its relief."""
	# grey, a little warm where it weathers, mottled
	warm = smooth(0.4, 0.7, fbm(U / 9.0, V / 9.0, seed, 3))
	g = lerp(np.array([0.60, 0.60, 0.59]), np.array([0.74, 0.69, 0.60]), warm * 0.8)
	g = g * (0.88 + 0.24 * fbm(U / 0.7, V / 0.7, seed + 1, 4))[..., None]
	# biotite and feldspar flecks, a texel or two across however close
	size = 0.012 * 2.0 ** np.ceil(np.log2(np.maximum(px * 1.4, 0.012) / 0.012))
	fine = smooth(0.06, 0.012, px)
	swarm = smooth(0.36, 0.66, fbm(U / 0.9, V / 0.9, seed + 6, 3))  # (they gather in patches)
	for turn in (0.5, 1.2):
		u, v = U * math.cos(turn) + V * math.sin(turn), V * math.cos(turn) - U * math.sin(turn)
		h = hash2(np.floor(u / size), np.floor(v / size), seed + 2)
		g = g * (1.0 - 0.24 * ((h < 0.09 * swarm) * fine))[..., None]
		g = lerp(g, np.array([0.90, 0.88, 0.84]), (h > 1.0 - 0.05 * swarm) * fine * 0.45)
	# lichen: black crusts and a few chartreuse rosettes
	g = lerp(g, np.array([0.22, 0.23, 0.21]), smooth(0.66, 0.76, fbm(U / 1.6, V / 1.6, seed + 3, 4)) * 0.4)
	g = lerp(g, np.array([0.70, 0.70, 0.40]), smooth(0.74, 0.80, fbm(U / 0.5 + 9.0, V / 0.5, seed + 4, 3)) * 0.3)
	# joints: long, gently bending lines a few metres apart, that come and go,
	# and a second set across them
	crack = np.zeros(U.shape)
	lip = np.zeros(U.shape)
	sets = [(1.2, 3.6, 0.42, 1.0), (1.2 + 1.35, 5.5, 0.52, 0.8), (0.75, 1.3, 0.66, 0.5)]
	if wall:
		sets = [(math.pi / 2.0, 2.6, 0.36, 1.0), (0.06, 4.5, 0.55, 0.8), (math.pi / 2.0 - 0.2, 0.9, 0.62, 0.5)]
	for k, (turn, gap, rare, deep) in enumerate(sets):
		along = U * math.cos(turn) + V * math.sin(turn)
		over = -U * math.sin(turn) + V * math.cos(turn)
		bend = (fbm(along / (gap * 5.0), over / (gap * 5.0), seed + 10 + k, 3) - 0.5) * gap * 2.6
		bend = bend + (vnoise(along / 0.5, over / 2.0, seed + 20 + k) - 0.5) * 0.07
		t = (over + bend) / gap
		cell = np.floor(t)
		off = (t - cell - 0.25 - 0.5 * hash2(cell, cell * 3.0 + k, seed + 30 + k)) * gap
		here = smooth(rare, rare + 0.1, vnoise(along / (gap * 1.7), cell * 7.31, seed + 40 + k)) * deep
		wide = np.maximum(0.022, px * 0.6)
		crack = np.maximum(crack, smooth(wide * 1.6, wide * 0.5, np.abs(off)) * here * np.minimum(1.0, 0.05 / px + 0.25))
		# the sheet stands a little proud on one side of its joint
		lip = np.maximum(lip, smooth(wide * 4.5, wide * 1.5, np.abs(off - wide * 2.6)) * here)
	g = g * (1.0 - 0.5 * crack)[..., None] * (1.0 + 0.10 * lip * (1.0 - crack))[..., None]
	# knobs and dishes
	n0 = fbm(U / 1.8, V / 1.8, seed + 5, 3)
	gu = (fbm((U + 0.25) / 1.8, V / 1.8, seed + 5, 3) - n0) / 0.25
	gv = (fbm(U / 1.8, (V + 0.25) / 1.8, seed + 5, 3) - n0) / 0.25
	return g, crack, gu, gv


def trees(sc: S.Scene, seed: int = 1, clear: float = 220.0, block: float = 1500.0, clear_deg: float = -2.5, log=print):
	"""Stands trees on the forested ground, each drawn at its real size."""
	ex, ey, ez = sc.eye
	P = sc.proj
	rng = np.random.default_rng(seed)
	pts = []
	# spacing grows with distance, so far woods are fewer, bigger clumps
	bands = [(20.0, 350.0, 7.0), (350.0, 1200.0, 11.0), (1200.0, 3200.0, 16.0), (3200.0, 7500.0, 24.0), (7500.0, 14000.0, 38.0)]
	az0, az1 = math.radians(P.az0 - 1.0), math.radians(P.az1 + 1.0)
	for d0, d1, sp in bands:
		n = int((az1 - az0) / 2.0 * (d1 * d1 - d0 * d0) / (sp * sp))
		if n <= 0:
			continue
		rr = np.sqrt(rng.uniform(d0 * d0, d1 * d1, n))
		aa = rng.uniform(az0, az1, n)
		pts.append(np.stack([ex + np.sin(aa) * rr, ey + np.cos(aa) * rr, rr, np.full(n, sp)], 1))
	pts = np.concatenate(pts, 0)
	x, y, d, sp = pts[:, 0], pts[:, 1], pts[:, 2], pts[:, 3]
	ground = sc.dry or sc.terrain
	z = ground.height(x, y).astype(np.float64)
	s = np.maximum(sp * 0.7, 6.0)
	zx = (ground.height(x + s, y) - ground.height(x - s, y)) / (2 * s)
	zy = (ground.height(x, y + s) - ground.height(x, y - s)) / (2 * s)
	slope = np.degrees(np.arctan(np.hypot(zx, zy)))
	# what grows there
	r = 30000
	import geo
	cx0, cy0 = math.floor((ex - r) / 10) * 10, math.floor((ey - r) / 10) * 10
	cov_grid = geo.cover(cx0, cy0, cx0 + 2 * r, cy0 + 2 * r, 10)
	rx, ry = S.ragged(x, y)
	ci = np.clip(((rx - cx0) / 10).astype(np.int64), 0, cov_grid.shape[1] - 1)
	cj = np.clip(((cy0 + 2 * r - ry) / 10).astype(np.int64), 0, cov_grid.shape[0] - 1)
	cov = cov_grid[cj, ci]
	p = np.zeros(x.size)
	p[cov == 10] = 0.95
	p[(cov == 10) & (slope > 38)] = 0.5
	p[(cov == 10) & (slope > 50)] = 0.12
	p[(cov == 20)] = 0.05
	p[(cov == 30) & (slope > 9)] = 0.05
	p[(cov == 60)] = 0.003
	p[slope > 62] = 0.0
	p[z > 3250] = 0.0
	p *= np.where(z > 2900, 0.5, 1.0)
	# rivers and lakes stay clear
	for key in (16, 4):
		fl = sc.local[key]
		f = S._river_field(fl)
		v = cast.sample_grid(f, fl["x0"], fl["yt"], fl["res"], np.ascontiguousarray(x), np.ascontiguousarray(y))
		p[np.nan_to_num(v, nan=-1e4) > -7.0] = 0.0
	p[cov == 80] = 0.0
	keep = rng.uniform(0, 1, x.size) < p
	x, y, z, d, slope, cov, sp = x[keep], y[keep], z[keep], d[keep], slope[keep], cov[keep], sp[keep]
	# how tall: the Valley's giants, the red fir belt, lodgepole, whitebark
	hmax = np.interp(z, [1100, 1500, 2100, 2700, 3000, 3250], [40, 44, 36, 24, 15, 7])
	height = hmax * rng.uniform(0.5, 0.86, x.size) * np.where(cov == 10, 1.0, 0.6)
	# far off, one shape stands for a clump of trees
	width = np.maximum(height * rng.uniform(0.3, 0.4, x.size), sp * 0.7)
	# black oaks and cottonwoods on the Valley floor's flats
	oak = (z < 1400) & (slope < 6) & (rng.uniform(0, 1, x.size) < 0.22)
	height = np.where(oak, height * 0.5, height)
	width = np.where(oak, height * 0.55, width)
	col, row, dd = sc.project(x, y, z)
	# the overlook is kept clear: a tree close by that is rooted below the view
	# grows only up to about its foot (left out, they would leave a bare stripe
	# there), some less than others, so their tops make no straight edge
	room = math.tan(math.radians(clear_deg)) * dd + ez - z
	less = 1.6 * smooth(0.3, 0.7, fbm(x / 45.0, y / 45.0, 92, 2)) + rng.uniform(0.0, 1.0, x.size)
	least = rng.uniform(0.8, 2.2, x.size)
	room = np.where(room > 0.0, np.maximum(room - dd * np.radians(less), dd * np.radians(least)), 1e6)
	low = (dd < block) & (height > room)
	width = np.where(low, width * np.maximum(room / height, 0.35), width)
	height = np.where(low, room, height)
	_c2, row_top, _d2 = sc.project(x, y, z + height)
	hpx = row - row_top
	wpx = np.degrees(np.arctan(width * 0.5 / np.maximum(dd, 1.0))) * P.hpx * 1.25
	ok = (hpx >= 1.7) & (col > -4) & (col < P.width + 4) & (row > -2) & (row_top < P.height + 2)
	# (and nothing at all stands within `clear` metres)
	ok &= dd > clear
	idx = np.nonzero(ok)[0]
	order = idx[np.argsort(-dd[idx])]
	H, W = sc.depth.shape
	tree_d = np.full((H, W), np.inf, np.float32)
	tree_id = np.full((H, W), -1, np.int32)
	tree_part = np.zeros((H, W), np.uint8)
	tone = rng.uniform(0, 1, x.size)
	_splat_trees(col[order], row[order], hpx[order], np.maximum(wpx[order], 0.55), dd[order].astype(np.float64), tone[order],
		oak[order].astype(np.int64), sc.depth, tree_d, tree_id, tree_part)
	log("  %d trees stood up, %d of them big enough to draw" % (x.size, order.size))
	info = {"x": x[order], "y": y[order], "z": z[order], "h": height[order], "tone": tone[order], "oak": oak[order],
		"row": row[order], "hpx": hpx[order], "d": dd[order]}
	return tree_id, tree_part, info


def apply_trees(sc: S.Scene, alb: np.ndarray, tree_id, tree_part, info):
	"""Puts the trees into the picture: colour, which way each pixel faces,
	and where it is (so the sun's shadows fall on them rightly)."""
	m = tree_id >= 0
	ids = tree_id[m]
	part = tree_part[m]
	tone = info["tone"][ids]
	z = info["z"][ids]
	base = lerp(np.array([0.13, 0.25, 0.13]), np.array([0.12, 0.22, 0.15]), smooth(1500.0, 2700.0, z))
	base = base * (0.78 + 0.4 * tone)[..., None]
	# a few incense cedars and firs in brighter green
	base = np.where((tone > 0.88)[..., None], np.array([0.17, 0.28, 0.13]), base)
	oak = info["oak"][ids]
	base = np.where(oak[..., None], np.array([0.34, 0.46, 0.18]) * (0.85 + 0.3 * tone)[..., None], base)
	# the foot of a tree sits in its own shade
	base = base * np.where(part == 4, 0.55, np.where(part == 2, 0.76, np.where(part == 1, 1.22, 0.96)))[..., None]
	alb = alb.copy()
	alb[m] = np.clip(base, 0, 1)
	# normals: left and right sides of a crown face left and right of the line of sight
	H, W = m.shape
	cols = np.nonzero(m)[1]
	rows = np.nonzero(m)[0]
	# (each turned a little its own way, or a whole forest would step from one
	# shade to the next along a straight line down the picture)
	az = np.radians(sc.proj.az0 + (cols + 0.5) / sc.proj.hpx) + ((tone * 97.0) % 1.0 - 0.5) * 1.2
	right = np.stack([np.cos(az), -np.sin(az), np.zeros_like(az)], 1)
	back = np.stack([-np.sin(az), -np.cos(az), np.zeros_like(az)], 1)
	up = np.array([0.0, 0.0, 1.0])
	big_tree = info["hpx"][ids] >= 11
	side = np.where(big_tree, np.where(part == 1, -1.0, np.where(part == 2, 1.0, 0.0)), 0.0)
	n = right * (side * 0.7)[:, None] + back * 0.45 + up * 0.6
	n /= np.linalg.norm(n, axis=1, keepdims=True)
	n_fine = sc.n_fine.copy()
	n_broad = sc.n_broad.copy()
	n_fine[m] = n
	n_broad[m] = n
	# where the pixel is in the world: on the tree, partway up
	frac = np.clip((info["row"][ids] - rows) / np.maximum(info["hpx"][ids], 1.0), 0, 1)
	X, Y, Z = sc.X.copy(), sc.Y.copy(), sc.Z.copy()
	X[m] = info["x"][ids]
	Y[m] = info["y"][ids]
	Z[m] = info["z"][ids] + info["h"][ids] * frac
	depth = sc.depth.copy()
	depth[m] = info["d"][ids]
	mat = sc.material.copy()
	mat[m] = TREE
	return alb, n_fine, n_broad, X, Y, Z, depth, mat


@njit(cache=True)
def _fall_runs(area, recv, z, res, min_area, steep):
	"""White water: (cell index, receiver, drained area, drop so far in its
	run) for each cell of a creek that goes down faster than `steep`."""
	h, w = area.shape
	out_i = []
	out_j = []
	out_a = []
	out_run = []
	run_drop = np.zeros(h * w, np.float32)
	zf = z.ravel()
	af = area.ravel()
	rf = recv.ravel()
	# top down, so a run's drop builds as it goes
	order = np.argsort(-zf)
	for k in range(order.size):
		i = order[k]
		if af[i] < min_area:
			continue
		j = rf[i]
		if j < 0:
			continue
		yi = i // w
		xi = i - yi * w
		yj = j // w
		xj = j - yj * w
		dist = res * math.sqrt((xi - xj) ** 2 + (yi - yj) ** 2)
		if dist <= 0.0:
			continue
		drop = zf[i] - zf[j]
		if drop / dist >= steep:
			run = run_drop[i] + drop
			if run > run_drop[j]:
				run_drop[j] = run
			out_i.append(i)
			out_j.append(j)
			out_a.append(af[i])
			out_run.append(run)
	return np.array(out_i), np.array(out_j), np.array(out_a), np.array(out_run), run_drop


@njit(cache=True)
def _draw_falls(c0, r0, c1, r1, wpx, d, perm, D, tree_d, fall, fall_perm, fall_d):
	H, W = D.shape
	for i in range(c0.size):
		n = int(max(abs(c1[i] - c0[i]), abs(r1[i] - r0[i])) * 2.0) + 1
		for s in range(n + 1):
			t = s / n
			cx = c0[i] + (c1[i] - c0[i]) * t
			cy = r0[i] + (r1[i] - r0[i]) * t
			half = wpx[i] * 0.5
			for x in range(int(math.floor(cx - half)), int(math.floor(cx + half)) + 1):
				y = int(cy)
				if x < 0 or y < 0 or x >= W or y >= H:
					continue
				if D[y, x] < d[i] * 0.97 - 12.0 or tree_d[y, x] < d[i] * 0.97 - 12.0:
					continue
				a = 1.0 - min(1.0, abs(x + 0.5 - cx) / (half + 0.5)) * 0.5
				if a > fall[y, x]:
					fall[y, x] = a
					fall_perm[y, x] = perm[i]
					fall_d[y, x] = d[i]


def falls(sc: S.Scene, tree_d: np.ndarray, log=print):
	"""Every creek's white water, and the mist where a long drop lands.
	Returns (fall coverage 0..1, how late in the year it still runs 0..1,
	mist 0..1)."""
	H, W = sc.depth.shape
	fall = np.zeros((H, W), np.float32)
	perm = np.zeros((H, W), np.float32)
	fall_d = np.full((H, W), np.inf, np.float32)
	mist = np.zeros((H, W), np.float32)
	ex, ey, _ez = sc.eye
	names = 0
	box4 = sc.local[4]
	for key in (16, 4):
		fl = sc.local[key]
		res = fl["res"]
		ii, jj, aa, run, run_drop = _fall_runs(fl["area"], fl["recv"], fl["filled"].astype(np.float32), res, S.CREEK_KM2,
			math.tan(math.radians(38.0)))
		if ii.size == 0:
			continue
		h, w = fl["area"].shape
		def pos(idx):
			yy = idx // w
			xx = idx - yy * w
			return fl["x0"] + (xx + 0.5) * res, fl["yt"] - (yy + 0.5) * res
		xi, yi = pos(ii)
		xj, yj = pos(jj)
		if key == 16:
			# leave the middle to the finer map
			m = 200.0
			inside = (xi > box4["x0"] + m) & (xi < box4["x0"] + box4["area"].shape[1] * 4 - m) & (yi < box4["yt"] - m) & (yi > box4["yt"] - box4["area"].shape[0] * 4 + m)
			keep = ~inside
			ii, jj, aa, run, xi, yi, xj, yj = ii[keep], jj[keep], aa[keep], run[keep], xi[keep], yi[keep], xj[keep], yj[keep]
		zi = sc.terrain.height(xi, yi)
		zj = sc.terrain.height(xj, yj)
		c0, r0, d0 = sc.project(xi, yi, zi)
		c1, r1, d1 = sc.project(xj, yj, zj)
		ok = (np.abs(c1 - c0) < 60) & (d0 > 20)
		wm = np.clip(3.0 * (aa / 6.0) ** 0.4, 3.0, 16.0) * 1.6
		wpx = np.maximum(np.degrees(np.arctan(wm / np.maximum(d0, 1.0))) * sc.proj.hpx, 1.6)
		# short steps in a creek bed are cascades, thinner than a real fall
		wpx = np.where(run < 25.0, np.maximum(wpx * 0.6, 1.0), wpx)
		pm = np.clip(np.log(aa / S.CREEK_KM2) / math.log(400.0 / S.CREEK_KM2), 0.0, 1.0)
		_draw_falls(c0[ok], r0[ok], c1[ok], r1[ok], wpx[ok], d0[ok].astype(np.float64), pm[ok].astype(np.float32), sc.depth, tree_d,
			fall, perm, fall_d)
		names += int(ok.sum())
		# mist at the foot of the long drops
		foot_cells = np.nonzero(run > 60.0)[0]
		if foot_cells.size:
			# the last cell of each run: its receiver isn't itself a fall cell
			is_fall = np.zeros(h * w, bool)
			is_fall[ii] = True
			last = foot_cells[~is_fall[jj[foot_cells]]]
			for k in last:
				cx, cy, dk = c1[k], r1[k], d1[k]
				rad_m = float(np.clip(run[k] * 0.16, 14.0, 90.0))
				rx = max(2.0, math.degrees(math.atan(rad_m / max(dk, 1.0))) * sc.proj.hpx)
				ry = rx * 0.8
				x0, x1 = int(cx - rx * 1.6), int(cx + rx * 1.6) + 1
				y0, y1 = int(cy - ry * 2.2), int(cy + ry * 0.8) + 1
				for y in range(max(y0, 0), min(y1, H)):
					for x in range(max(x0, 0), min(x1, W)):
						# (behind the ground and the trees that stand before it)
						if min(sc.depth[y, x], tree_d[y, x]) < dk * 0.9 - 20:
							continue
						u = (x - cx) / (rx * 1.6)
						v = (y - (cy - ry * 0.6)) / (ry * 1.5)
						q = 1.0 - (u * u + v * v)
						if q > 0:
							mist[y, x] = max(mist[y, x], min(1.0, q * 1.2) * float(pm[k] * 0.5 + 0.5))
	log("  %d stretches of white water" % names)
	return fall, perm, mist


def sunlight(sc: S.Scene, n_fine, n_broad, X, Y, Z, mat, log=print) -> np.ndarray:
	"""How much direct sun reaches each pixel under each of the four suns
	(H, W, 4), 0..1: which way the ground faces, times the cast shadows."""
	land = sc.land | (mat == TREE)
	n = n_broad * 0.4 + n_fine * 0.6
	n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
	out = np.zeros(sc.depth.shape + (4,), np.float32)
	soft = (mat == FOREST) | (mat == TREE) | (mat == SCRUB)
	for k, (az, el) in enumerate(SUNS):
		a, e = math.radians(az), math.radians(el)
		L = np.array([math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)])
		lam = (n * L).sum(-1)
		# leaves scatter light: a softer edge between the lit and the dark side
		lam = np.where(soft, (lam + 0.35) / 1.35, lam)
		lam = np.clip(lam, 0.0, 1.0)
		sh = cast.shadow(sc.terrain, X, Y, np.where(land, Z + 1.5, np.nan), sc.foot, az, el)
		out[..., k] = lam * sh
	out[~land] = 0.0
	return out


def cloud_heaps(x, y):
	"""How the top of a sea of cloud stands above its creases (metres): heaps
	of billows, drawn out along the Valley."""
	x = np.asarray(x, np.float64)
	y = np.asarray(y, np.float64)
	x = x + 260.0 * (fbm(x / 900.0, y / 900.0, 90, 2) - 0.5)
	y = y + 260.0 * (fbm(x / 900.0 + 7.0, y / 900.0, 91, 2) - 0.5)
	heap = lambda m, seed: np.abs(2.0 * vnoise(x / (m * 1.25), y / m, seed) - 1.0)
	return 62.0 * heap(760.0, 93) + 34.0 * heap(330.0, 94) + 15.0 * heap(140.0, 95) + 6.0 * heap(58.0, 96)


def cloud_deck(level: float):
	"""The top of a sea of cloud lying `level` metres up: cloud_heaps on long swells."""
	return lambda x, y: level + 90.0 * (fbm(np.asarray(x) / 3600.0, np.asarray(y) / 2600.0, 92, 2) - 0.5) + cloud_heaps(x, y)


def cloud_light(sc: S.Scene, X, Y, Z, n) -> np.ndarray:
	"""The four suns on the top of a sea of cloud (N, 4): soft on the billows,
	which let light through, and firm where a mountain's shadow falls."""
	out = np.zeros(X.shape + (4,), np.float32)
	foot = np.full(X.shape, 12.0)
	for k, (az, el) in enumerate(SUNS):
		a, e = math.radians(az), math.radians(el)
		lam = n[..., 0] * math.sin(a) * math.cos(e) + n[..., 1] * math.cos(a) * math.cos(e) + n[..., 2] * math.sin(e)
		mountain = cast.shadow(sc.dry, X, Y, Z + 2.0, foot, az, el)
		heaps = cast.shadow(sc.terrain, X, Y, Z + 14.0, foot, az, el)
		out[..., k] = np.clip((lam + 0.4) / 1.4, 0.0, 1.0) * mountain * (0.45 + 0.55 * heaps)
	return out
