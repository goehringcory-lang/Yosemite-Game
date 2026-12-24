#!/usr/bin/env python3
"""What stands close by in the story's pictures (StoryVista): Lamon's apple
trees, Camp Curry's tent cabins, the pines round the witness, the old Model A
in the grass at El Portal, and the bow of a rental raft out on the Merced
(RaftSights). Each is a strip as wide as the screen, put together
from the game's own trees, tents and car, standing in grass or on the forest
floor painted here, one art pixel to a game pixel. It is written in full
daylight to assets/vistas/near/<name>.webp; StoryVista tints it for the hour
and lets it sink out of the frame as the view rises.

    python3 tools/vistas/near.py            # all of them
    python3 tools/vistas/near.py orchard
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from scene import vnoise  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SPRITES = os.path.join(ROOT, "assets", "sprites")
OUT = os.path.join(ROOT, "assets", "vistas", "near")
W = 960

# a floor's colours, far to near: (lit tips, body, the dark between, bare ground)
GREEN = (((190, 206, 116), (138, 172, 88), (104, 144, 74), (124, 158, 82)), ((140, 184, 78), (76, 128, 56), (38, 78, 44), (58, 104, 50)))
GOLD = (((236, 212, 140), (216, 182, 106), (178, 144, 82), (206, 172, 100)), ((214, 176, 94), (182, 140, 70), (116, 84, 48), (160, 118, 60)))
WOODS = (((142, 156, 88), (112, 120, 70), (96, 84, 60), (148, 118, 84)), ((110, 146, 66), (68, 92, 48), (50, 44, 36), (106, 76, 54)))


def sprite(path: str, flip: bool = False) -> np.ndarray:
	im = Image.open(os.path.join(SPRITES, path)).convert("RGBA")
	a = np.asarray(im)
	a = a[:, ::-1] if flip else a
	# cut to what is drawn, so its foot is its last row
	rows = np.nonzero(a[..., 3].max(axis=1) > 40)[0]
	return a[rows[0]:rows[-1] + 1]


class Strip:
	def __init__(self, height: int, floor: int, colours, seed: int, tall: float = 1.0, thick: float = 1.0):
		"""`floor`: how high the ground reaches up the strip; `tall`: how long
		the grass is; `thick`: how much of the ground it covers."""
		self.h = height
		self.floor = floor
		self.colours = colours
		self.rng = np.random.default_rng(seed)
		self.tall = tall
		self.thick = thick
		self.im = np.zeros((height, W, 4), np.uint8)

	def near(self, y: float) -> float:
		return float(np.clip((y - (self.h - self.floor)) / self.floor, 0.0, 1.0))

	def tones(self, t: float):
		return [np.array(f, float) * (1 - t) + np.array(n, float) * t for f, n in zip(*self.colours)]

	def ground(self):
		"""The floor itself: flat patches, long across and thin down, as the
		eye sees level ground, a little darker and larger as it comes near."""
		x = np.arange(W)
		edge = self.h - self.floor + np.round(2.0 * vnoise(x / 90.0, 0.0, 3) - 1.0 + 1.5 * vnoise(x / 23.0, 0.0, 4)).astype(int)
		for r in range(self.h - self.floor, self.h):
			t = self.near(r)
			lit, body, dark, bare = self.tones(t)
			n = 0.65 * vnoise(x / (40.0 + 60.0 * t), r / (4.0 + 7.0 * t), 5) + 0.35 * vnoise(x / (11.0 + 16.0 * t), r / (1.6 + 3.0 * t), 6)
			n = n + (((x + 2 * r) % 4) / 4.0 - 0.4) * 0.05
			row = np.where((n < 0.4)[:, None], bare * 0.88 + dark * 0.12, np.where((n > 0.62)[:, None], bare * 0.8 + lit * 0.2, bare))
			on = r >= edge
			self.im[r, on, :3] = row[on]
			self.im[r, on, 3] = 255

	def put(self, a: np.ndarray, x: int, foot: int, shade: bool = True):
		"""Stands a picture with the middle of its foot at x, its last row at foot."""
		h, w = a.shape[:2]
		x0, y0 = int(x - w // 2), int(foot - h + 1)
		if shade:
			# the shade it stands in, longer to the right, away from the light
			half = max(8.0, (a[-6:, :, 3].max(axis=0) > 40).sum() * 0.62)
			yy, xx = np.mgrid[0:self.h, 0:W]
			r = ((xx - x - half * 0.35) / (half * 1.5)) ** 2 + ((yy - foot + 1) / (half * 0.24 + 2.0)) ** 2
			dark = np.where(r < 0.5, 0.62, 0.8)[..., None]
			on = (r < 1.0) & (self.im[..., 3] > 0)
			self.im[..., :3] = np.where(on[..., None], self.im[..., :3] * dark, self.im[..., :3]).astype(np.uint8)
		ys, xs = np.nonzero(a[..., 3] > 40)
		yy, xx = ys + y0, xs + x0
		ok = (yy >= 0) & (yy < self.h) & (xx >= 0) & (xx < W)
		self.im[yy[ok], xx[ok], :3] = a[ys[ok], xs[ok], :3]
		self.im[yy[ok], xx[ok], 3] = 255

	def dot(self, x: int, y: int, col):
		if 0 <= x < W and 0 <= y < self.h:
			self.im[y, x, :3] = col
			self.im[y, x, 3] = 255

	def tuft(self, x: float, y: float, flower=None):
		"""A clump of grass, its foot at (x, y): blades a pixel wide that fan
		out, dark at the foot, lit on the side toward the light."""
		t = self.near(y)
		# (broad patches of the field stand lighter or darker)
		patch = 0.86 + 0.26 * float(vnoise(x / 150.0, y / 34.0, 9))
		lit, body, dark, _bare = (np.minimum(c * patch, 255.0) for c in self.tones(t))
		size = (2.6 + 12.0 * t ** 1.15) * self.tall * self.rng.uniform(0.6, 1.15)
		blades = int(3 + 7 * t + self.rng.integers(0, 3))
		for b in range(blades):
			u = (b + 0.5) / blades * 2.0 - 1.0
			up = max(1, int(round(size * (1.0 - 0.45 * abs(u)) * self.rng.uniform(0.7, 1.1))))
			for k in range(up):
				f = k / up
				col = dark if f < 0.22 else (lit if f > 0.55 and u < 0.35 else body)
				self.dot(int(round(x + u * (blades * 0.5 + size * 0.45 * f * f))), int(round(y)) - k, col)
		if flower is not None:
			top = int(round(y - size * 1.05))
			for dx, dy in ((0, 0),) if t < 0.3 else ((0, 0), (1, 0), (0, 1), (1, 1)):
				self.dot(int(x) + dx, top + dy, np.minimum(np.array(flower) + (24 if dy == 0 and dx == 0 else 0), 255))

	def settle(self, a: np.ndarray, x: int, foot: int):
		"""Grass along the foot of a picture that stands at x, so it stands in
		the ground and not on it."""
		at = np.nonzero(a[-5:, :, 3].max(axis=0) > 40)[0] + x - a.shape[1] // 2
		at = at[(at >= 0) & (at < W)]
		thick = max(3, int(len(at) * 0.22 * min(self.thick + 0.3, 1.0)))
		for u in self.rng.choice(at, thick) if len(at) else ():
			self.tuft(float(u + self.rng.uniform(-3, 3)), foot + self.rng.uniform(0.5, 3.5))

	def paint(self, things, flowers=(), bloom: float = 0.0):
		"""Lays the ground, then the tufts from the back to the front, standing
		each of `things` (picture, x, how far up from the bottom its foot is)
		among them; `bloom` is the share of the tufts that flower."""
		self.ground()
		count = int(self.floor * W * 0.034 * self.thick)
		# as many to each strip of level ground: they crowd toward the far edge
		u = np.sort(self.rng.uniform(0.0, 1.0, count))
		ys = self.h - self.floor + 1 + (self.floor + 12) * u ** 1.25
		xs = self.rng.uniform(-6, W + 6, count)
		waiting = sorted(things, key=lambda t: -t[2])
		for x, y in zip(xs, ys):
			while waiting and self.h - waiting[0][2] <= y:
				a, at, up, *shade = waiting.pop(0)
				self.put(a, at, self.h - up, *shade)
				if not shade:
					self.settle(a, at, self.h - up)
			flower = flowers[int(self.rng.integers(len(flowers)))] if flowers and self.rng.uniform() < bloom else None
			if vnoise(x / 60.0, y / 22.0, 8) + self.rng.uniform(-0.25, 0.25) < 0.3 + 0.55 * self.thick:
				self.tuft(x, y, flower)
		return self


def fence(length: int, seed: int) -> np.ndarray:
	"""A split-rail fence: grey cedar posts, two rails, each a little crooked."""
	rng = np.random.default_rng(seed)
	a = np.zeros((26, length, 4), np.uint8)
	lit, body, dark = (178, 158, 128), (132, 112, 88), (70, 56, 48)
	def bar(x0, y0, x1, y1, thick):
		for x in range(x0, x1 + 1):
			y = int(round(y0 + (y1 - y0) * (x - x0) / max(x1 - x0, 1)))
			for k in range(thick):
				if 0 <= x < length and 0 <= y + k < 26:
					a[y + k, x] = (*(lit if k == 0 else dark if k == thick - 1 else body), 255)
	posts = list(range(4, length, 46))
	for p, q in zip(posts, posts[1:]):
		for base in (6, 14):
			bar(p - 3, base + int(rng.integers(-1, 2)), q + 3, base + int(rng.integers(-1, 2)), 4)
	for p in posts:
		top = int(rng.integers(0, 3))
		a[top:26, p - 2:p + 3] = (*body, 255)
		a[top:26, p - 2] = (*lit, 255)
		a[top:26, p + 2] = (*dark, 255)
		a[top, p - 2:p + 3] = (*lit, 255)
	return a


def wire_fence(length: int, seed: int) -> np.ndarray:
	"""Old posts leaning along a field, with two strands of wire."""
	rng = np.random.default_rng(seed)
	a = np.zeros((30, length, 4), np.uint8)
	posts = list(range(5, length, 64))
	for p, q in zip(posts, posts[1:]):
		for y in (9, 17):
			for x in range(p, min(q, length)):
				sag = int(round(2.0 * np.sin(np.pi * (x - p) / (q - p))))
				a[y + sag, x] = (96, 84, 76, 255)
	for p in posts:
		lean = rng.uniform(-0.12, 0.12)
		for y in range(int(rng.integers(0, 4)), 30):
			x = int(round(p + (29 - y) * lean))
			for k, col in enumerate(((168, 146, 118), (124, 102, 80), (72, 56, 48))):
				if 0 <= x + k < length:
					a[y, x + k] = (*col, 255)
	return a


def wreck() -> np.ndarray:
	"""El Portal's old Model A with the back axle gone: no wheel under the rear
	fender, that end down in the grass, and the front tire flat."""
	line, tread, shine, rust, hub = (43, 27, 37), (44, 43, 51), (91, 91, 103), (173, 92, 56), (92, 57, 26)
	car = np.zeros((62, 80, 4), np.uint8)
	car[:45] = sprite("el_portal/model_a.png")[:45]
	yy, xx = np.mgrid[0:62, 0:80]
	# what stood under the fenders (wheels, grass) goes; the wells are dark
	car[39:, :27] = car[39:, 54:] = 0
	grass = (yy > 38) & (car[..., 1].astype(int) > car[..., 0].astype(int) + 4)
	car[grass] = np.where((yy < 43)[grass, None], (*line, 255), 0)
	well = (yy >= 33) & (yy < 43) & ((xx - 62) ** 2 + (yy - 43) ** 2 < 100)
	car[well] = (*line, 255)
	r = np.hypot(xx - 17.0, (yy - 44.0) * 1.04)
	for size, col in ((10.2, line), (9.2, tread), (6.2, hub), (5.2, rust), (2.2, hub)):
		car[r < size] = (*col, 255)
	car[(r > 7.2) & (r < 8.2) & (xx - 17 + yy - 44 < -7)] = (*shine, 255)
	car[42, 15] = (200, 118, 96, 255)
	car[53:] = 0
	car[52, 8:27] = (*line, 255)
	# the back end sits down where the axle was
	out = np.zeros_like(car)
	for x in range(80):
		drop = int(round(max(0, x - 17) * 0.1))
		out[drop:, x] = car[:62 - drop, x]
	rows = np.nonzero(out[..., 3].max(axis=1))[0]
	return out[:rows[-1] + 1]


def orchard() -> Strip:
	s = Strip(210, 62, GREEN, 4, tall=0.7)
	apple = lambda f=False: sprite("ahwahnee/seasons/tree_apple_old_spring.png", f)
	return s.paint([(fence(1010, 2), 480, 58, False), (apple(), 96, 46), (apple(True), 292, 34), (apple(), 700, 44), (apple(True), 872, 24)],
		[(238, 228, 236), (240, 206, 92), (168, 132, 208)], 0.12)


def tents() -> Strip:
	s = Strip(330, 58, WOODS, 7, tall=0.6, thick=0.3)
	t = lambda n: sprite("curry/tent_cabin_%d.png" % n)
	pine = lambda k, f=False: sprite("ahwahnee/tree_%s.png" % k, f)
	return s.paint([(pine("ponderosa_c"), 40, 54), (t(12), 128, 40), (t(3), 236, 46), (pine("incense_cedar_a"), 316, 52), (t(9), 640, 46),
		(pine("ponderosa_b", True), 716, 52), (t(17), 790, 38), (t(24), 900, 44), (pine("incense_cedar_b", True), 948, 24)])


def pines() -> Strip:
	s = Strip(330, 56, WOODS, 11, tall=0.8, thick=0.55)
	p = lambda k, f=False: sprite("ahwahnee/tree_%s.png" % k, f)
	return s.paint([(p("ponderosa_a"), 44, 34), (p("incense_cedar_b"), 128, 46), (p("incense_cedar_c", True), 214, 28),
		(p("lodgepole_sapling_1"), 300, 40), (p("lodgepole_sapling_2"), 668, 42), (p("incense_cedar_c"), 742, 44),
		(p("ponderosa_c", True), 826, 30), (p("ponderosa_b"), 926, 44)])


def field() -> Strip:
	s = Strip(330, 148, GOLD, 23, tall=0.95, thick=1.3)
	p = lambda k, f=False: sprite("ahwahnee/tree_%s.png" % k, f)
	return s.paint([(wire_fence(1040, 3), 480, 140, False), (p("black_oak_a"), 66, 120), (p("black_oak_b", True), 912, 104), (wreck(), 560, 92)],
		[(244, 236, 206), (226, 150, 60)], 0.03)


def river() -> Strip:
	"""From the raft: the far bank, the river between, and the bow of the raft
	with a paddle laid across it."""
	sys.path.insert(0, os.path.join(ROOT, "tools", "art32", "vehicles32"))
	from draw import CREAM, INK, SHADOW, WOOD, ramp  # noqa: E402
	h, shore = 262, 46
	s = Strip(h, h - shore + 12, GREEN, 31, tall=0.5)
	x = np.arange(W)
	# the bank: sedge and willow over a line of sand
	bank = shore - 12 + np.round(5.0 * vnoise(x / 120.0, 0.0, 3) - 2.5 + 2.0 * vnoise(x / 30.0, 0.0, 4)).astype(int)
	for i in range(W):
		s.im[bank[i]:shore + 2, i, :3] = (104, 146, 70)
		s.im[bank[i]:shore + 2, i, 3] = 255
		s.im[shore - 5 + int(2 * vnoise(i / 40.0, 2.0, 8)):shore + 2, i, :3] = (214, 186, 124)
	for _ in range(420):
		i = int(s.rng.integers(0, W))
		up = int(s.rng.integers(5, 17) * (0.6 + vnoise(i / 70.0, 1.0, 12)))
		lit = s.rng.random()
		col = (146, 182, 84) if lit > 0.6 else ((78, 122, 60) if lit > 0.25 else (52, 92, 54))
		for k in range(up):
			s.dot(i + int(round(k * k * 0.02 * (1 if lit > 0.5 else -1))), int(bank[i]) + 6 - k, col)
	# the water: the bank and its trees dark in it far off, green and clear near by
	tones = np.array(((34, 92, 104), (44, 116, 126), (66, 146, 150), (128, 190, 186), (222, 240, 228)), float)
	for r in range(shore, h):
		t = (r - shore) / (h - shore)
		# (the ripples open out toward you from straight ahead)
		away = x - 520.0
		n = 0.6 * vnoise(away / (15.0 + 62.0 * t) + 60.0, r / (1.3 + 5.0 * t), 15) + 0.4 * vnoise(away / (6.0 + 26.0 * t) + 90.0, r / (0.9 + 2.6 * t), 16)
		n = n + (((x + 2 * r) % 4) / 4.0 - 0.4) * 0.04
		step = np.select([n < 0.36, n < 0.6, n < 0.79, n < 0.86], [0, 1, 2, 3], 4)
		row = tones[step]
		mirror = np.clip(1.0 - t * 4.2 + 0.25 * (vnoise(x / 26.0, 0.0, 19) - 0.5), 0.0, 1.0)[:, None] * 0.62
		row = row * (1 - mirror) + np.array((36, 78, 62), float) * mirror
		s.im[r, :, :3] = np.clip(row, 0, 255).astype(np.uint8)
		s.im[r, :, 3] = 255
	s.im[shore, :, :3] = (232, 240, 222)
	# the raft: the front of its tube bends across the bottom
	rubber = np.array([c[:3] for c in ramp("e0782c")], float)
	cx, cy, rx, ry, inside = 500.0, h + 96.0, 372.0, 232.0, 0.76
	yy, xx = np.mgrid[0:h, 0:W].astype(float)
	d = np.hypot((xx - cx) / rx, (yy - cy) / ry)
	turn = np.arctan2((yy - cy) / ry, (xx - cx) / rx)
	u = (d - inside) / (1.0 - inside)
	round_it = np.sqrt(np.clip(1.0 - (2.0 * u - 1.0) ** 2, 0.0, 1.0))
	# lit from the upper left: the outer side of the tube's left half, its top all along
	facing = (2.0 * u - 1.0) * (np.cos(turn) * -0.55 + np.sin(turn) * -0.45) + round_it * 0.72
	shade = facing + (((xx + 2 * yy) % 4) / 4.0 - 0.4) * 0.05
	step = np.select([shade < 0.16, shade < 0.44, shade < 0.76, shade < 0.97], [0, 1, 2, 3], 4)
	tube = (u >= 0.0) & (u <= 1.0)
	wet = (d > 1.0) & (d < 1.035)
	s.im[wet, :3] = (214, 236, 228)
	s.im[(d > 1.035) & (d < 1.07), :3] = (30, 80, 92)
	floor = d < inside
	s.im[floor, :3] = np.array(((58, 60, 82)), np.uint8)
	s.im[floor & (((yy * 0.7 + xx * 0.06) % 22) < 2), :3] = (44, 44, 64)
	s.im[floor & (d > inside - 0.05), :3] = (32, 30, 46)
	s.im[tube, :3] = rubber[step][tube].astype(np.uint8)
	edge = tube & ((u < 0.03) | (u > 0.975))
	s.im[edge, :3] = INK[:3]
	# seams across it, and the line laced along it through its rings
	for a in np.arange(-168.0, -12.0, 26.0):
		seam = tube & (np.abs(np.degrees(turn) - a) < 0.28)
		s.im[seam, :3] = rubber[1].astype(np.uint8)
	last = None
	for k, a in enumerate(np.arange(-172.0, -8.0, 6.5)):
		at = inside + (1.0 - inside) * (0.56 if k % 2 else 0.86)
		p = (cx + rx * at * np.cos(np.radians(a)), cy + ry * at * np.sin(np.radians(a)))
		if last is not None:
			n = int(max(abs(p[0] - last[0]), abs(p[1] - last[1]))) + 1
			for i in range(n + 1):
				q = (last[0] + (p[0] - last[0]) * i / n, last[1] + (p[1] - last[1]) * i / n)
				for dy, col in ((3, rubber[0]), (0, np.array(CREAM[4][:3])), (1, np.array(CREAM[3][:3])), (2, np.array(CREAM[1][:3]))):
					s.dot(int(q[0]), int(q[1]) + dy, col)
		last = p
		if k % 2 == 0:
			for dy in range(-3, 5):
				for dx in range(-4, 5):
					if dx * dx + dy * dy <= 14:
						s.dot(int(p[0]) + dx, int(p[1]) + dy, (60, 66, 84) if dx * dx + dy * dy > 6 else (150, 160, 172))
	# a paddle across the bow
	a, b = np.array((250.0, h + 6.0)), np.array((742.0, 148.0))
	along = (b - a) / np.hypot(*(b - a))
	side = np.array((-along[1], along[0]))
	length = float(np.hypot(*(b - a)))
	ys, xs = np.nonzero((yy > 90) & (np.abs((xx - a[0]) * side[0] + (yy - a[1]) * side[1]) < 30))
	for y0, x0 in zip(ys, xs):
		rel = np.array((x0, y0), float) - a
		run, off = float(rel @ along), float(rel @ side)
		left = length - run
		blade = 118.0
		if run < 0 or left < 0:
			continue
		half = 4.0
		if left < blade:
			half = 4.0 + 13.0 * min(1.0, (blade - left) / 26.0) * min(1.0, (left / 16.0) ** 0.5)
		if abs(off) > half + 1.5:
			if 0 < off - half < 9 and s.im[y0, x0, 3]:
				s.im[y0, x0, :3] = (s.im[y0, x0, :3] * 0.72).astype(np.uint8)
			continue
		if abs(off) > half:
			col = INK[:3]
		elif left < blade:
			col = (246, 216, 118) if off < -half + 5 else ((168, 120, 36) if off > half - 4 else (226, 178, 66))
			if abs(off) < 1.2:
				col = (198, 148, 46)
		else:
			col = WOOD[4][:3] if off < -1 else (WOOD[3][:3] if off < 2 else WOOD[1][:3])
		s.im[y0, x0, :3] = col
	return s


STRIPS = {"orchard": orchard, "tents": tents, "pines": pines, "field": field, "river": river}


if __name__ == "__main__":
	os.makedirs(OUT, exist_ok=True)
	for name in sys.argv[1:] or list(STRIPS):
		s = STRIPS[name]()
		Image.fromarray(s.im).save(os.path.join(OUT, name + ".webp"), "WEBP", lossless=True, method=6)
		print(name, s.im.shape[1], "x", s.im.shape[0])
