"""The granite you stand on, at an overlook or on top of a climb, modelled and
lit in Blender.

The lidar knows that ground to a metre, which is smooth from a few steps off.
So it is broken here the way granite on a summit breaks: sheets a hand or two
thick, peeled back to ragged edges that step down one below another, long
joints across them, faces that each lean a little, blocks and stones left
lying, and grass in the cracks. Blender stands in the eye's place, renders the
panorama of it (its camera draws the same even degrees as cast.Proj), and says
where the sun of each hour falls and how much sky every crack sees. lay()
paints that as flat planes, like the cliffs beyond (crags.py).
"""
from __future__ import annotations

import math
import os
import tempfile

import numpy as np
from scipy import ndimage as ndi
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

from scene import MEADOW, ROCK, WATER, fbm, vnoise

REACH = 200.0  # metres: how far the rock of this file runs, and its walls (crags.NEAR, past which crags.py has them)
ROWS, ACROSS = 760, 2  # the mesh: corners down each line of sight, and texels between those lines
GROOVE, STONE, GRASS, EDGE = 1, 2, 3, 4  # the kinds of face that aren't a slab's top


def smooth(a, b, x):
	t = np.clip((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


def _cubic(lidar):
	g, x0, y1 = lidar
	coef = ndi.spline_filter(np.asarray(g, np.float64), order=3)
	return lambda a, x, y, order=3: ndi.map_coordinates(coef if a is None else a, [(y1 - y) - 0.5, (x - x0) - 0.5], order=order, prefilter=False, mode="nearest")


def _sightlines(P, eye, at, near):
	"""Where the mesh's corners stand: down every line of sight, spread as
	evenly as they look from the eye. X, Y, Z from the eye, metres, and how far
	up the picture each stands, as a share of the most that a line shows."""
	ex, ey, ez = eye
	turn = min(P.az1 - P.az0 + 2.0, 360.0) if P.az1 - P.az0 < 358.0 else 360.0
	n = int(turn * P.hpx / ACROSS)
	az = np.radians((P.az0 + P.az1) / 2.0 + np.linspace(-turn / 2.0, turn / 2.0, n + 1))
	r = near * (REACH / near) ** (np.arange(1500) / 1499.0)
	x, y = np.sin(az)[:, None] * r, np.cos(az)[:, None] * r
	z = at(None, x + ex, y + ey) - ez
	el = np.arctan2(z, r)
	top = np.maximum.accumulate(el, axis=1)
	d = np.diff(top, axis=1) + 0.1 * np.abs(np.diff(el, axis=1)) + 0.03 * np.diff(np.log(r))
	s = np.concatenate([np.zeros((len(az), 1)), np.cumsum(ndi.uniform_filter1d(d, 9, axis=1), axis=1)], axis=1)
	want = np.linspace(0.0, 1.0, ROWS)
	R = np.stack([np.interp(want * s[j, -1], s[j], r) for j in range(len(az))], 1)
	# (even from line to line too: where a rock ends against the country behind it, the next line down would tear the mesh)
	R = np.exp(ndi.gaussian_filter1d(np.log(R), 7.0, axis=1, mode="nearest"))
	up = np.stack([np.interp(R[:, j], r, s[j]) for j in range(len(az))], 1) / np.median(s[:, -1])
	az = np.broadcast_to(az, R.shape)
	X, Y = np.sin(az) * R, np.cos(az) * R
	return az, R, X, Y, at(None, X + ex, Y + ey) - ez, up


def _cells(u, v, size, turn, seed, warp):
	"""Broken pieces about [size] (along, across) metres: which one each point
	lies in, how far it is from its edge, and where the piece's middle is."""
	rng = np.random.default_rng(seed)
	c, s = math.cos(turn), math.sin(turn)
	a, b = u * c + v * s, v * c - u * s
	for scale, much in warp:
		a, b = (a + (vnoise(u / scale, v / scale, seed + 1) - 0.5) * 2 * much,
			b + (vnoise(u / scale + 7.7, v / scale + 3.1, seed + 2) - 0.5) * 2 * much)
	a, b = a / size[0], b / size[1]
	i0, i1, j0, j1 = math.floor(a.min()) - 2, math.ceil(a.max()) + 3, math.floor(b.min()) - 2, math.ceil(b.max()) + 3
	gi, gj = np.meshgrid(np.arange(i0, i1), np.arange(j0, j1))
	pts = np.stack([gi.ravel() + 0.5 * (gj.ravel() % 2) + rng.uniform(-0.38, 0.38, gi.size), gj.ravel() + rng.uniform(-0.38, 0.38, gi.size)], 1)
	d, k = cKDTree(pts).query(np.stack([a.ravel(), b.ravel()], 1), k=2, workers=-1)
	edge = (d[:, 1] ** 2 - d[:, 0] ** 2) / (2 * np.maximum(np.linalg.norm(pts[k[:, 1]] - pts[k[:, 0]], axis=1), 1e-6)) * min(size)
	mid = pts * size
	mid = np.stack([mid[:, 0] * c - mid[:, 1] * s, mid[:, 0] * s + mid[:, 1] * c], 1)
	return k[:, 0].reshape(u.shape), k[:, 1].reshape(u.shape), edge.reshape(u.shape), mid


def _joints(u, v, wide, seed, turn, sets):
	"""How deep in a joint each point lies, 0 to 1: long lines that bend a
	little, come and go. [sets]: (turn, metres apart, how rare)."""
	deep = np.zeros(u.shape)
	for k, (more, gap, rare) in enumerate(sets):
		c, s = math.cos(turn + more), math.sin(turn + more)
		along, over = u * c + v * s, v * c - u * s
		bend = (fbm(along / (gap * 5.0), over / (gap * 5.0), seed + 10 + k, 3) - 0.5) * gap * 2.2 + (vnoise(along / 0.6, over / 2.0, seed + 20 + k) - 0.5) * 0.12
		t = (over + bend) / gap
		cell = np.floor(t)
		rand = vnoise(cell * 5.13 + 0.5, cell * 1.71 + 0.5, seed + 30 + k)
		off = np.abs(t - cell - 0.25 - 0.5 * rand) * gap
		here = smooth(rare, rare + 0.08, vnoise(along / (gap * 1.9), cell * 7.31, seed + 40 + k))
		deep = np.maximum(deep, smooth(wide * 1.3, wide * 0.4, off) * here)
	return deep


def _hash(*ids):
	h = np.zeros(np.broadcast(*ids).shape, np.uint64)
	for k in ids:
		h = (h ^ np.asarray(k).astype(np.uint64)) * np.uint64(0x9E3779B97F4A7C15)
		h ^= h >> np.uint64(29)
	return h


def _rand(h, k=0):
	h = (h + np.uint64(k * 2654435761 + 1)) * np.uint64(0xBF58476D1CE4E5B9)
	h ^= h >> np.uint64(31)
	return (h & np.uint64(0xFFFFFF)).astype(np.float64) / 0x1000000


def _edges(a, wide):
	"""The corners of the mesh next to where [a] changes."""
	on = np.zeros(a.shape, bool)
	for ax in (0, 1):
		on |= (np.roll(a, 1, ax) != a) | (np.roll(a, -1, ax) != a)
	return ndi.binary_dilation(on, iterations=wide)


def _slabs(P, az, R, X, Y, Z, up, steep, seed):
	"""The broken rock: how far out each corner of the mesh stands, which plane
	it belongs to, whether that is a joint's, and how high its sheet lies."""
	turn = np.random.default_rng(seed).uniform(0.0, math.pi)
	texel = R * math.radians(1.0 / P.hpx)
	round_ = az * (np.median(R[steep > 0.5]) if (steep > 0.5).any() else 20.0)
	walls = (round_ + (fbm(Z / 5.0, round_ / 11.0, seed + 60, 3) - 0.5) * 3.2, Z)  # (or its cracks would run plumb down the picture)
	hand, shell = ((1.7, 0.38), (0.33, 0.07)), ((7.0, 1.6), (1.4, 0.35))
	made = []
	# underfoot thin sheets; farther up a dome the thick shells it sheds; and the blocks of a wall
	for (u, v), size, way, thick, lean, warp, sets in (
			((X, Y), (5.2, 2.9), turn, 0.21, 0.035, hand, ((0.0, 6.5, 0.30), (1.45, 8.5, 0.42), (0.6, 13.0, 0.5))),
			((X, Y), (21.0, 9.5), turn + 0.5, 0.75, 0.02, shell, ((0.0, 19.0, 0.35), (1.45, 27.0, 0.45))),
			(walls, (5.5, 1.7), math.pi / 2.0, 0.26, 0.05, ((1.9, 0.30), (0.35, 0.06)), ((0.0, 3.4, 0.30), (1.5, 6.0, 0.5)))):
		k = len(made)
		one, two, edge, mid = _cells(u, v, size, way, seed + 3 + 200 * k, warp)
		# the sheets lie in storeys: whole neighbourhoods at one height
		wide = size[0] * 2.1
		deep = vnoise(mid[:, 0] / wide, mid[:, 1] / wide, seed + 5 + k) * 0.62 + vnoise(mid[:, 0] / wide * 2.75, mid[:, 1] / wide * 2.75, seed + 6 + k) * 0.38
		storey = np.floor((deep - 0.2) / 0.17).clip(0, 3).astype(np.int64)
		h = _hash(np.arange(len(mid)), np.full(len(mid), seed + k))
		tilt = np.stack([_rand(h, 1) - 0.5, _rand(h, 2) - 0.5], 1) * 2 * lean
		z = (storey * thick + (_rand(h) - 0.5) * thick * 0.24)[one] + np.clip(tilt[one, 0] * (u - mid[one, 0]) + tilt[one, 1] * (v - mid[one, 1]), -0.1, 0.1)
		# where two sheets of one storey meet there is a joint, or nothing at all
		open_ = (storey[one] == storey[two]) & (_rand(_hash(np.minimum(one, two), np.maximum(one, two))) < 0.45)
		wide = np.maximum(0.022, texel * 0.8)
		groove = np.maximum(smooth(wide, wide * 0.3, edge) * open_, _joints(u, v, wide, seed + 50 + k, way, sets))
		z = z - groove * np.maximum(0.07, texel * 2.0) + (fbm(u / 3.5, v / 3.5, seed + 8, 2) - 0.5) * 0.14 - 1.5 * thick
		# (a joint that runs into a sheet's broken edge is lost in it)
		made.append((z, one + k * 10 ** 7, (groove > 0.5) & ~_edges(storey[one], 1), storey[one] + 100 * k))
	thin, shells = smooth(85.0, 45.0, R), smooth(30.0, 70.0, R)
	z = (made[0][0] * thin + made[1][0] * shells) * (1.0 - steep) + made[2][0] * steep
	kind = np.where(steep > 0.5, 2, np.where(R > 62.0, 1, 0))
	sheet, groove, storey = (np.choose(kind, [m[i] for m in made]) for i in (1, 2, 3))
	# and every sheet's face is chipped into planes that lean, about as big to
	# the eye near by as far off
	c, q = (az - az[0, 0]) * 180.0 / math.pi * P.hpx, up * ROWS * 1.15
	chip, _, _, _ = _cells(c, q, (74.0, 25.0), 0.12, seed + 9, ((40.0, 9.0), (9.0, 2.2)))
	ids, chip = np.unique(_hash(sheet, chip), return_inverse=True)
	chip = chip.reshape(az.shape)
	many = np.bincount(chip.ravel())
	mean = lambda a: (np.bincount(chip.ravel(), a.ravel()) / many)[chip]
	u, v = np.where(kind == 2, walls[0], X), np.where(kind == 2, walls[1], Y)
	du, dv, size = u - mean(u), v - mean(v), mean(texel) * 34.0
	# (some sheets are polished smooth, and some are rough)
	rough = 0.25 + 0.75 * smooth(0.35, 0.65, _rand(_hash(sheet, np.full(1, seed)), 5))
	lx, ly = ((_rand(ids, k) - 0.5) * 2 * 0.13 for k in (3, 4))
	z = z + np.clip(lx[chip] * du + ly[chip] * dv, -0.06 * size, 0.06 * size) * rough * (0.15 + 0.85 * smooth(55.0, 16.0, R))
	return z, chip, groove, storey


def _stone(rng):
	"""A block lying loose: an egg with flat faces cut off it, about 1 across."""
	t = (1.0 + math.sqrt(5.0)) / 2.0
	v = np.array([(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)], float)
	f = np.array([(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2),
		(3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)])
	for _ in range(3):
		a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
		m = len(v)
		v = np.concatenate([v, (a + b) / 2, (b + c) / 2, (c + a) / 2])
		k = np.arange(len(f))
		ab, bc, ca = m + k, m + len(f) + k, m + 2 * len(f) + k
		f = np.concatenate([np.stack([f[:, 0], ab, ca], 1), np.stack([f[:, 1], bc, ab], 1), np.stack([f[:, 2], ca, bc], 1), np.stack([ab, bc, ca], 1)])
		v = v / np.linalg.norm(v, axis=1, keepdims=True)
	n = int(rng.integers(9, 14))
	k = np.arange(n)
	up = 1.0 - (k + 0.5) / n * 1.7
	a = k * 2.39996 + rng.normal(0, 0.4, n)
	face = np.stack([np.sqrt(1 - up * up) * np.cos(a), np.sqrt(1 - up * up) * np.sin(a), up], 1)
	axes = np.array((0.5, 0.40, 0.34)) * rng.uniform(0.85, 1.15, 3)
	far = np.linalg.norm(axes * face, axis=1) * rng.uniform(0.74, 0.95, n)
	reach = far / np.maximum(v @ face.T, 0.05)
	plain = 1.0 / np.linalg.norm(v / axes, axis=1)
	return (v * np.minimum(reach.min(1), plain)[:, None]).astype(np.float32), f.astype(np.int32), np.argmin(reach[f].sum(1), axis=1)


def _tuft(rng):
	"""A tuft of sedge, about 1 tall."""
	n = int(rng.integers(9, 16))
	a, lean, tall = rng.uniform(0, 6.28, n), rng.uniform(0.1, 0.75, n), rng.uniform(0.55, 1.0, n)
	foot = np.stack([np.cos(a), np.sin(a), np.zeros(n)], 1) * rng.uniform(0.02, 0.16, (n, 1))
	side = np.stack([-np.sin(a), np.cos(a), np.zeros(n)], 1) * 0.045
	tip = foot + np.stack([np.cos(a) * lean, np.sin(a) * lean, np.ones(n)], 1) * tall[:, None] * 0.9
	k = np.arange(n)
	return np.concatenate([foot - side, foot + side, tip]).astype(np.float32), np.stack([k, k + n, k + 2 * n], 1).astype(np.int32), k


class _Pieces:
	"""The planes of the scene, in order: the number each is tagged with, and
	what lay() must know of it."""

	def __init__(self):
		self.normal, self.kind, self.tone, self.n = [], [], [], 1  # (0 is open air)

	def add(self, verts, faces, which, kind, tone):
		"""Faces of planes [which] (0..): returns their tags."""
		a, b, c = verts[faces[:, 0]], verts[faces[:, 1]], verts[faces[:, 2]]
		n = np.cross(b - a, (verts[faces[:, 3]] if faces.shape[1] > 3 else c) - a) if faces.shape[1] == 3 else np.cross(c - a, verts[faces[:, 3]] - b)
		m = int(which.max()) + 1
		n = np.stack([np.bincount(which, n[:, k], m) for k in range(3)], 1)
		self.normal.append(n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9))
		self.kind.append(np.broadcast_to(kind, (m,)))
		self.tone.append(np.broadcast_to(tone, (m,)))
		first, self.n = self.n, self.n + m
		return (which + first) / 65535.0

	def tables(self):
		join = lambda a, bare: np.concatenate([[bare]] + a)
		return join(self.normal, (0.0, 0.0, 1.0)), join(self.kind, 0), join(self.tone, 0.0)


def _strew(M, pieces, az, R, V, steep, groove, storey, seed):
	"""Blocks and stones lying about, more under the sheets' broken edges, and
	tufts of grass in the joints."""
	rng = np.random.default_rng(seed)
	x, y, z = V[..., 0], V[..., 1], V[..., 2]
	el = np.arctan2(z, R)
	top = np.maximum.accumulate(el, axis=0)
	seen = (el >= top - 1e-4) & (steep < 0.2)
	area = np.abs(np.gradient(R, axis=0)) * R * np.abs(np.gradient(az, axis=1))
	broken = _edges(storey, 3)
	clump = smooth(0.42, 0.7, vnoise(x / 6.0, y / 6.0, seed + 1))
	most = np.tan(top.max(axis=0) + math.radians(0.4))[None, :] * R - z  # (no higher than the ground's own edge, or it hides the view)

	def pick(weight, n):
		w = (weight * area).ravel()
		k = np.unique(rng.choice(w.size, min(n, int((w > 0).sum())), replace=False, p=w / w.sum())) if w.sum() > 0 else np.zeros(0, int)
		return np.unravel_index(k, R.shape)

	def lay_down(name, shapes, at, size, sink, tone, kind):
		vs, fs, ts, n = [], [], [], 0
		for i, (r, c) in enumerate(zip(*at)):
			v, f, plane = shapes[rng.integers(len(shapes))]
			a = rng.uniform(0, 6.28)
			q = np.stack([v[:, 0] * math.cos(a) - v[:, 1] * math.sin(a), v[:, 0] * math.sin(a) + v[:, 1] * math.cos(a), v[:, 2] + sink], 1) * size[i] + V[r, c]
			ts.append(pieces.add(q, f, plane, kind, tone[i]))
			vs.append(q)
			fs.append(f + n)
			n += len(v)
		if vs:
			M.mesh(name, np.concatenate(vs) * 100.0, np.concatenate(fs), np.concatenate(ts))

	stones = [_stone(rng) for _ in range(12)]
	ground = lambda a, b: seen * (R > a) * (R < b) * (~groove)
	at = pick(ground(6.0, 75.0) * (0.15 + clump + 2.0 * broken), 34)
	big = np.minimum(np.exp(rng.normal(-0.55, 0.45, len(at[0]))), np.maximum(most[at], 0.0) / 0.75)
	ok = big > np.maximum(0.16, R[at] * 0.012)
	at, big = tuple(a[ok] for a in at), big[ok]
	lay_down("blocks", stones, at, big, 0.24, rng.uniform(-1, 1, len(big)), STONE)
	# (ground that lies almost flat to the eye has no room for small things: they would be a line of dots)
	room = smooth(0.05, 0.18, np.abs(np.gradient(el, axis=0)) * R / np.maximum(np.abs(np.gradient(R, axis=0)), 1e-6))

	def scatter(weight, n):
		return pick(weight * room, int(math.ceil(n * (weight * room * area).sum() / max((weight * area).sum(), 1e-9))))

	at = scatter(ground(2.5, 30.0) * (0.02 + clump * 0.6 + 2.5 * broken * clump), 420)
	size = np.maximum(np.exp(rng.normal(-2.45, 0.5, len(at[0]))), R[at] * 0.0075)
	lay_down("stones", stones, at, np.minimum(size, 0.4), 0.2, rng.uniform(-1, 1, len(size)), STONE)
	at = scatter(seen * (R > 2.5) * (R < 26.0) * (groove + 0.25 * broken) * (0.05 + clump), 130)
	lay_down("grass", [_tuft(rng) for _ in range(10)], at, rng.uniform(0.09, 0.24, len(at[0])), 0.0, rng.uniform(-1, 1, len(at[0])), GRASS)


def _scene(M, P, top, bottom, w, h):
	import bpy
	M.start(w, h)
	sc = bpy.context.scene
	sc.render.use_persistent_data = True
	cam = sc.camera
	cam.location = (0.0, 0.0, 0.0)
	cam.rotation_euler = (math.pi / 2.0, 0.0, -math.radians((P.az0 + P.az1) / 2.0))
	cam.data.type = "PANO"
	cam.data.panorama_type = "EQUIRECTANGULAR"
	cam.data.clip_start = 0.01
	half = math.radians((P.az1 - P.az0) / 2.0)
	cam.data.longitude_min, cam.data.longitude_max = -half, half
	cam.data.latitude_min, cam.data.latitude_max = math.radians(bottom), math.radians(top)
	# (what lies below the level line gives back about a third of the sky's light)
	nt = sc.world.node_tree
	back = nt.nodes["Background"]
	white = back.inputs["Color"].links[0].from_socket
	way, split, up, dim = (nt.nodes.new(k) for k in ("ShaderNodeTexCoord", "ShaderNodeSeparateXYZ", "ShaderNodeMapRange", "ShaderNodeVectorMath"))
	dim.operation = "SCALE"
	for i, v in ((1, -0.03), (2, 0.03), (3, 0.35), (4, 1.0)):
		up.inputs[i].default_value = v
	nt.links.new(way.outputs["Generated"], split.inputs[0])
	nt.links.new(split.outputs["Z"], up.inputs[0])
	nt.links.new(white, dim.inputs[0])
	nt.links.new(up.outputs[0], dim.inputs["Scale"])
	nt.links.new(dim.outputs[0], back.inputs["Color"])


def _far_off(M, path):
	"""How far off each texel is: tags(), with every point's distance for its tag."""
	import bpy
	nt = bpy.data.materials["stone"].node_tree
	glow = next(n for n in nt.nodes if n.type == "EMISSION")
	was = glow.inputs["Color"].links[0].from_socket
	cam, part = nt.nodes.new("ShaderNodeCameraData"), nt.nodes.new("ShaderNodeMath")
	part.operation = "DIVIDE"
	part.inputs[1].default_value = 2.0 * REACH
	nt.links.new(cam.outputs["View Distance"], part.inputs[0])
	nt.links.new(part.outputs[0], glow.inputs["Color"])
	d = M.tags(path) * 2.0 * REACH
	nt.links.new(was, glow.inputs["Color"])
	return d


def lay(b, terrain, eye, eye_h, P, seed=1, log=print):
	"""Lays the rock underfoot over the baked view [b]."""
	import crags  # (which knows where the Blender tools are)
	import formation_model as M
	import paint
	grid, x0, y1, _ = terrain.levels[0]
	r, c, far = int(y1 - eye[1]), int(eye[0] - x0), int(REACH) + 30
	r0, c0 = max(r - far, 0), max(c - far, 0)
	lidar = (grid[r0:r + far, c0:c + far], x0 + c0, y1 - r0)
	at = _cubic(lidar)
	az, R, X, Y, Z, up = _sightlines(P, eye, at, max(eye_h / math.tan(math.radians(max(-P.bottom, 8.0))) * 0.5, 0.25))
	# which way the ground lies, over a step or two
	soft = ndi.gaussian_filter(np.asarray(lidar[0], np.float64), 1.3)
	gy, gx = np.gradient(soft)
	gx, gy = at(gx, X + eye[0], Y + eye[1], 1), at(-gy, X + eye[0], Y + eye[1], 1)
	tan = np.hypot(gx, gy)
	n = np.dstack([-gx, -gy, np.ones_like(gx)]) / np.sqrt(1.0 + tan * tan)[..., None]
	# (the lip a few steps off is still the slab you stand on: a wall's courses would lie across it like planks)
	steep = smooth(1.0, 1.7, tan) * smooth(6.0, 12.0, R)
	z, chip, groove, storey = _slabs(P, az, R, X, Y, Z, up, steep, seed)
	# (level underfoot, and joined to the country beyond)
	z = z * smooth(0.5, 3.0, R) * smooth(REACH, REACH * 0.8, R)
	V = (np.dstack([X, Y, Z]) + n * z[..., None]).astype(np.float32)
	H, W = V.shape[:2]
	i = np.arange(H * W, dtype=np.int32).reshape(H, W)
	faces = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
	# (where the ground dips out of sight behind an edge, no face bridges the gap)
	four = lambda a: np.stack([a[:-1, :-1], a[:-1, 1:], a[1:, 1:], a[1:, :-1]]).reshape(4, -1)
	x, y, over = (four(a).mean(0) for a in (X, Y, Z))
	lies = over + eye[2] - at(None, x + eye[0], y + eye[1]) < 0.006 * np.hypot(x, y)
	faces = faces[lies]
	of = lambda a: four(a)[:, lies]
	pieces = _Pieces()
	m = int(chip.max()) + 1
	c = of(chip)[0] + m * of(groove)[0]
	# (the broken edge of a sheet is one face for a good way along, and where it turns from you another)
	high = four(storey)
	edge = (high.min(0) != high.max(0)) & (high.min(0) // 100 == high.max(0) // 100)
	run = ndi.label(edge.reshape(H - 1, W - 1), np.ones((3, 3)))[0].ravel()
	along = (np.arange(W) + 9.0 * vnoise(np.arange(W) / 13.0, np.full(W, 0.5), seed + 2)) // 19.0
	side = ((run * 1024 + four(np.broadcast_to(along, (H, W)))[0]) * 3 + 1 + np.sign(high[2] + high[3] - high[0] - high[1]))[lies]
	c = np.where(edge[lies], 2 * m + side, c).astype(np.int64)
	which = np.unique(c, return_inverse=True)
	rand = np.random.default_rng(seed + 1).uniform(-1, 1, m)
	bottom, top = P.bottom, math.degrees(np.arctan2(V[..., 2], np.hypot(V[..., 0], V[..., 1])).max()) + 1.0
	# (even rows from the top down to the last; below the knee the view keeps every other one)
	rows = int(math.ceil((min(top, P.top) - bottom) * P.vpx))
	top = bottom + rows / P.vpx
	_scene(M, P, top, bottom, P.width, rows)
	upright = np.bincount(which[1], of(steep)[0]) / np.bincount(which[1]) > 0.5
	M.mesh("rock", V.reshape(-1, 3) * 100.0, faces, pieces.add(V.reshape(-1, 3), faces, which[1], np.where(which[0] >= 2 * m, EDGE, np.where(which[0] >= m, GROOVE, 0)), rand[which[0] % m]))
	_strew(M, pieces, az, R, V, steep, groove, storey, seed + 70)
	normal, kind, tone = pieces.tables()
	log("  %d planes underfoot" % len(kind))
	with tempfile.TemporaryDirectory() as tmp:
		path = os.path.join(tmp, "pass.png")
		tag = np.round(M.tags(path) * 65535.0).astype(np.int32)
		far = _far_off(M, path)
		suns = []
		for bearing, height in paint.SUNS:
			# (a sun on the skyline would comb the whole slab with shadow: these stand a little higher)
			a, e = math.radians(bearing), math.radians(max(height, 13.0))
			s = np.array([math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e)])
			suns.append((s, M.render(path, sun=tuple(s), samples=4, clean=False) / (0.6 * 3.6 / math.pi)))
		sky = M.render(path, sky=1.0, samples=16) / 0.6
	# the view's own rows (the last may lie a hair below the pass: it takes the pass's last)
	deg = P.angle(np.arange(P.height) + 0.5)
	take = np.minimum(np.floor((top - deg) * P.vpx).astype(int), rows - 1)
	pull = lambda a: np.where((take >= 0)[:, None], a[np.maximum(take, 0)], 0)
	tag, far, sky, suns = pull(tag), pull(far), pull(sky), [(s, pull(e)) for s, e in suns]
	# (a wall some way off, and a lake, stay as they are)
	upright = np.concatenate([[False], upright, np.zeros(len(kind), bool)])[:len(kind)]
	theirs = ~b["land"] | (b["depth"] > crags.NEAR * 1.02)
	tag = np.where((far > crags.NEAR) & upright[tag] & theirs | (b["material"] == WATER) & (b["depth"] < far * 1.1), 0, tag)
	import bpy
	bpy.ops.wm.read_factory_settings(use_empty=True)  # (which lets go of all that)
	return _paint(b, terrain, P, eye, deg, tag, far, sky, suns, normal, kind, tone, seed)


def _shade(terrain, X, Y, Z, eye, on, bearing, height):
	"""Where the country beyond this rock keeps the sun off it."""
	import cast
	a, by = math.radians(bearing), 6
	x, y, z, there = X[::by, ::by], Y[::by, ::by], Z[::by, ::by], on[::by, ::by]
	if not there.any():
		return on
	# from where each line to the sun leaves it
	dx, dy = x - eye[0], y - eye[1]
	ahead = dx * math.sin(a) + dy * math.cos(a)
	out = np.sqrt(np.maximum(ahead ** 2 + REACH ** 2 - dx ** 2 - dy ** 2, 0.0)) - ahead
	lit = np.zeros(x.shape)
	lit[there] = cast.shadow(terrain, (x + math.sin(a) * out)[there], (y + math.cos(a) * out)[there],
		(z + 1.0 + out * math.tan(math.radians(height)))[there], np.full(int(there.sum()), 1.0), bearing, height)
	k = ndi.distance_transform_edt(~there, return_distances=False, return_indices=True)
	lit = ndi.zoom(lit[k[0], k[1]], by, order=1)
	return np.pad(lit, ((0, max(0, on.shape[0] - lit.shape[0])), (0, max(0, on.shape[1] - lit.shape[1]))), mode="edge")[:on.shape[0], :on.shape[1]] > 0.5


def _paint(b, terrain, P, eye, deg, tag, far, sky, suns, normal, kind, tone, seed):
	import paint
	from crags import NEAR, granite, tidy
	on = tag > 0
	# a joint, or a sheet's edge, is one whole line: no dots and dashes where it
	# gets too thin to see, and no teeth where the mesh crosses it aslant
	loose = (kind[tag] == STONE) | (kind[tag] == GRASS)
	of = lambda k: on & (kind[tag] == k)
	line, lip = of(GROOVE), of(EDGE)
	whole = tidy(ndi.binary_closing(line, np.ones((3, 5))) & on & ~loose, on, 18)
	# (nor a dark patch, where the mesh is stretched over a brow: no crack looks wider than this from where you stand)
	wide = 5.0 + 0.055 * math.degrees(1.0) * P.hpx / np.maximum(far, 1.0)
	for size in (6, 8, 10, 13, 17):
		whole &= ~tidy(ndi.binary_opening(whole, np.ones((size, size))) & (wide < size), on, 110)
	whole = tidy(whole & ~_toothed(whole), on, 18)
	brink = tidy(ndi.median_filter(ndi.binary_closing(lip, np.ones((3, 3))), 3) & on & ~loose & ~whole, on, 12)
	first = tag
	for new, was in ((whole, line), (brink, lip), (on & ~brink & ~whole & ~loose, on & ~lip & ~line & ~loose)):
		if was.any():
			to = ndi.distance_transform_edt(~was, return_distances=False, return_indices=True)
			tag = np.where(new & ~was, first[to[0], to[1]], tag)
	is_ = np.where(whole, GROOVE, kind[tag])
	rock = on & (is_ != GRASS)
	m = len(kind)
	mean = lambda a, use: np.where(np.bincount(tag[use], minlength=m) > 0, np.bincount(tag[use], a[use], m) / np.maximum(np.bincount(tag[use], minlength=m), 1), 0.0)
	az = np.radians(P.az0 + (np.arange(P.width) + 0.5) / P.hpx)[None, :]
	flat = far * np.cos(np.radians(deg))[:, None]
	X, Y, Z = eye[0] + np.sin(az) * flat, eye[1] + np.cos(az) * flat, eye[2] + far * np.sin(np.radians(deg))[:, None]
	old = b["land"] & (b["material"] == ROCK) & (b["depth"] <= NEAR * 1.05)
	# (what falls on a crack, or on a sheet's broken edge, counts for a good way along it: the teeth of the mesh would stripe them)
	crack, broken = rock & (is_ == GROOVE), rock & (is_ == EDGE)

	def even(a, where, wide):
		there = np.maximum(ndi.gaussian_filter(where.astype(np.float32), wide), 1e-4)
		return np.where(where, ndi.gaussian_filter(np.where(where, a, 0.0).astype(np.float32), wide) / there, a)

	sky = even(sky, broken, 12.0)
	out = dict(b)
	sun = b["sun"].copy()
	for k, (s, e) in enumerate(suns):
		lam = np.clip(normal @ s, 0.0, 1.0)
		full = even(lam[tag], broken, 12.0)
		lit = even(e, broken, 12.0) > 0.45 * np.maximum(full, 0.05)
		lit = tidy(np.where(loose, lit, ndi.median_filter(lit, 5)), on, 14)
		# (level rock at your feet takes the sun a little fuller than it should, to look as warm as the cliffs)
		full = full ** (0.8 + 0.2 * smooth(40.0, 160.0, mean(far, on)))[tag]
		sun[..., k] = np.where(on, full * lit * _shade(terrain, X, Y, Z, eye, on, *paint.SUNS[k]), sun[..., k])
	# the sky: one tone to a plane, and the shapes where a crack or a lip keeps it out
	see = np.where(broken, sky, mean(sky, on)[tag])
	shut = sky < 0.68 * see
	shut = tidy(np.where(loose, shut, ndi.median_filter(shut, 3)), on, 12)
	open_ = np.round(np.clip(see, 0, 1) * np.where(shut, 0.55, 1.0) * 0.92 / 0.06) * 0.06
	# (a crack is as dark all along as it is on the whole)
	along = lambda a, share, by: np.where(crack, np.round(even(a, crack, 5.0) * share / by) * by, a)
	open_ = along(open_, 1.0, 0.09)
	for k in range(sun.shape[-1]):
		sun[..., k] = along(sun[..., k], 0.7, 0.15)
	# its colour: what the granite round about has, a little greyer where it is old
	like = b["land"] & (b["material"] == ROCK) & (b["depth"] > NEAR * 1.05) & (b["depth"] < 1.5 * REACH)
	base = np.median(b["albedo"][like], axis=0) if like.sum() > 500 else np.array([0.72, 0.67, 0.58])
	base = base * (0.66 / max(base.mean(), 1e-3))
	alb = base * (1.0 + 0.07 * np.where(broken, 0.3, 1.0) * tone[tag])[..., None]
	u, v = X + 0.7 * Z, Y - 0.6 * Z
	crust = fbm(u / 1.9, v / 1.9, seed + 3, 4) * 0.8 + 0.2 * fbm(u / 0.3, v / 0.3, seed + 4, 2)
	old_ = tidy(rock & (crust > 0.585) & (far < 60.0), rock, 14)
	alb = np.where(old_[..., None], alb * np.array([0.80, 0.82, 0.85]), alb)
	# (a few specks of the map lichen that is yellow green)
	gold = tidy(old_ & (vnoise(u / 0.11 + 9.0, v / 0.11, seed + 5) > 0.88) & (far > 3.5) & (far < 14.0), rock, 5)
	alb = np.where(gold[..., None], base * np.array([0.90, 0.93, 0.68]), alb)
	alb = np.where((is_ == GROOVE)[..., None], alb * np.array([0.52, 0.50, 0.52]), alb)
	# the lit rim of a slab that stands in front of another
	behind = np.vstack([np.zeros((1, P.width)), far[:-1]])
	rim = rock & (is_ != GROOVE) & (behind > far * 1.05 + 0.05)
	alb = np.where(rim[..., None], alb * 1.09, alb)
	green = np.array([0.36, 0.40, 0.19]) * (1.0 + 0.22 * tone[tag])[..., None]
	alb = np.where((is_ == GRASS)[..., None], green, granite(np.clip(alb, 0, 1)))
	out["sun"] = sun
	out["open"] = np.where(on, open_, b["open"]).astype(np.float32)
	out["albedo"] = np.where(on[..., None], alb, b["albedo"]).astype(np.float32)
	out["depth"] = np.where(on, far, b["depth"]).astype(np.float32)
	out["material"] = np.where(on, np.where(is_ == GRASS, MEADOW, ROCK), b["material"]).astype(b["material"].dtype)
	slope = np.degrees(np.arccos(np.clip(normal[:, 2], -1, 1)))[tag]
	lies = np.clip((eye[2] - 1150.0) / 2700.0 + np.clip(normal[:, 1][tag] * 0.9 + 0.1, -1, 1) * 0.1 - np.clip((slope - 36.0) / 24.0, 0, 1) * 0.7, 0, 1)
	out["snow"] = np.where(on, lies, b["snow"]).astype(np.float32)
	out["land"] = b["land"] | on
	for k in ("fall", "perm", "mist"):
		out[k] = np.where(on, 0.0, b[k]).astype(b[k].dtype)
	for k, a in (("X", X), ("Y", Y)):
		out[k] = np.where(on, a, b[k]).astype(b[k].dtype)
	# the hairline the old ground still shows along the edge takes the rock beside it (a wider strip is a wall of its own)
	left = old & ~on
	if left.any() and on.any():
		away, by = ndi.distance_transform_edt(~on, return_indices=True)
		piece = ndi.label(left)[0]
		left &= ndi.maximum(away, piece, np.arange(piece.max() + 1))[piece] <= 8.0
		for k in ("sun", "open", "albedo", "depth", "material", "snow", "X", "Y"):
			out[k][left] = out[k][by[0][left], by[1][left]]
	return _clean(out, on | left, rock | left, loose & rock)


def _toothed(mark):
	"""What of [mark] is no crack: a piece cut into a comb, with three gaps or
	more, long and alike, side by side; three upright bars or more that hang
	side by side from a crack, which keeps its own line; and a small ring."""
	r = np.mgrid[-5:6, -5:6]
	shut = ndi.binary_closing(np.pad(mark, 6), (r ** 2).sum(0) <= 27)[6:-6, 6:-6]
	lab, n = ndi.label(shut, np.ones((3, 3)))
	gap = ndi.label(shut & ~mark)[0]
	gaps, bars = [[] for _ in range(n + 1)], [[] for _ in range(n + 1)]
	for k, at in enumerate(ndi.find_objects(gap)):
		y, x = np.nonzero(gap[at] == k + 1)
		if len(y) < 8:
			continue
		size, way = np.linalg.eigh(np.cov(x, y))
		if size[1] > 1.8 * size[0]:
			y, x = y + at[0].start, x + at[1].start
			gaps[lab[y[0], x[0]]].append((x.mean(), y.mean(), *way[:, 1]))
	out = np.zeros_like(mark)
	for k, found in enumerate(gaps):
		if len(found) >= 3:
			x, y, dx, dy = np.array(found).T
			way = ((dx + 1j * dy) ** 2).mean()
			if abs(way) > 0.8:
				a = np.sqrt(way / abs(way))
				if np.ptp(y * a.real - x * a.imag) > np.ptp(x * a.real + y * a.imag):
					out |= lab == k
	broad = ndi.label(ndi.binary_dilation(mark, np.ones((3, 3))), np.ones((3, 3)))[0]
	for k, at in enumerate(ndi.find_objects(broad)):
		if max(side.stop - side.start for side in at) <= 32:
			ring = broad[at] == k + 1
			if (ndi.binary_fill_holes(ring) & ~ring).sum() >= 6:
				out[at] |= ring
	thin = ndi.label(mark & ~out & ~ndi.binary_opening(mark, np.ones((1, 9))))[0]
	for k, at in enumerate(ndi.find_objects(thin)):
		y, x = np.nonzero(thin[at] == k + 1)
		tall = at[0].stop - at[0].start
		if tall >= 7 and tall ** 2 >= 1.2 * len(y):
			y, x = y + at[0].start, x + at[1].start
			bars[lab[y[0], x[0]]].append((x.mean(), y.min(), y.max() + 1, k + 1))
	for found in bars:
		row = []
		for bar in sorted(found) + [(np.inf, 0, 0, 0)]:
			if row:
				x, top, foot, _ = row[-1]
				beside = min(foot, bar[2]) - max(top, bar[1])
				if bar[0] - x > 17 or beside < 0.5 * min(foot - top, bar[2] - bar[1]):
					if len(row) >= 3:
						out |= np.isin(thin, [b[3] for b in row])
					row = []
			row.append(bar)
	return out & mark


def _clean(b, on, rock, loose):
	"""Takes off the rough edges a mesh leaves, which a painter wouldn't: teeth
	along the skyline, columns light and dark by turns, and specks. [on] is all
	that was laid here, [rock] the stone of it, [loose] the blocks lying about."""
	H, W = on.shape
	layers = [a for a in b.values() if isinstance(a, np.ndarray) and a.shape[:2] == (H, W)]
	shades = ("albedo", "sun", "open", "snow")
	# where the far country shows for a pixel between two teeth, or along the seam with the cliffs beyond, the rock closes over it
	wall = b["land"] & (b["material"] == ROCK) & (b["depth"] < 1.5 * REACH)
	far = ~on & (~b["land"] | (b["material"] == WATER) | (b["depth"] > 3.0 * REACH))
	for x in range(1, W - 1):
		gap = far[:, x] & wall[:, x - 1] & wall[:, x + 1]
		if gap.any():
			rock[gap, x] = wall[gap, x] = True
			for a in layers:
				a[gap, x] = a[gap, x - 1]
	# and a light column between two dark ones that are alike goes dark, if there is another like it close by
	tone = b["albedo"].mean(-1)[..., None] * (0.6 * b["sun"] + 0.4 * b["open"][..., None])
	apart = lambda p, q: np.abs(p - q).max(-1)
	i = np.arange(W)[None, :] * np.ones((H, 1), int)
	to = i.copy()
	for wide in (1, 2):
		l, r = (tone[:, a:W - wide - 1 + a] for a in (0, wide + 1))
		mine = [tone[:, a:W - wide - 1 + a] for a in range(1, wide + 1)]
		step = np.minimum.reduce([np.minimum(apart(m, l), apart(m, r)) for m in mine])
		comb = (step > 0.02) & (apart(l, r) < 0.5 * step) & np.logical_and.reduce([m.mean(-1) > l.mean(-1) for m in mine])
		comb &= np.logical_and.reduce([rock[:, a:W - wide - 1 + a] for a in range(wide + 2)])
		for a in range(1, wide + 1):
			at = to[:, a:W - wide - 1 + a]
			at[comb & (at == i[:, a:W - wide - 1 + a])] -= a
	comb = to != i
	first = comb & ~np.pad(comb, ((0, 0), (1, 0)))[:, :-1]
	comb &= ndi.uniform_filter1d(first.astype(np.float32), 11, axis=1, mode="constant") * 11 > 1.5
	y, x = np.nonzero(comb)
	for k in shades:
		b[k][y, x] = b[k][y, to[y, x]]
	# a plane of a pixel or four takes the plane beside it (in the steps the picture is saved in)
	h = _hash(*(np.round(a * n) for n, a in [(31, b["open"])] + [(31, b["albedo"][..., k]) for k in range(3)] + [(15, b["sun"][..., k]) for k in range(b["sun"].shape[-1])]))
	i, pairs = np.arange(H * W).reshape(H, W), []
	for down, over in ((0, 1), (1, 0), (1, 1), (1, -1)):
		p = (slice(0, H - down), slice(max(0, -over), W - max(0, over)))
		q = (slice(down, H), slice(max(0, over), W + min(0, over)))
		same = (h[p] == h[q]) & rock[p] & rock[q]
		pairs.append((i[p][same], i[q][same]))
	p, q = (np.concatenate(a) for a in zip(*pairs))
	_, lab = connected_components(coo_matrix((np.ones(len(p), np.uint8), (p, q)), shape=(H * W, H * W)), directed=False)
	speck = (np.bincount(lab)[lab] < 5).reshape(H, W) & rock & ~loose
	# (and so does a stone too small to be one)
	lab = ndi.label(loose, np.ones((3, 3)))[0]
	speck |= loose & (np.bincount(lab.ravel())[lab] < 7)
	if speck.any() and (rock & ~speck).any():
		to = ndi.distance_transform_edt(~(rock & ~speck), return_distances=False, return_indices=True)
		for k in shades:
			b[k][speck] = b[k][to[0][speck], to[1][speck]]
	return b
