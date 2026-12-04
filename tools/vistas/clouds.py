"""The sky's clouds, painted once as a strip all the way round the horizon:
cumulus small and close-packed low down, bigger higher up, cirrus above.
Each pixel holds a tone (0 the shaded base .. 1 the sunlit top), an id (so
the game can show fewer or more of them with the weather) and how solid it
is. The game's shader lights them with the hour's colours.
"""
from __future__ import annotations

import math

import numpy as np

from scene import fbm, vnoise

W, H = 4096, 640  # 11.4 px per degree across; the horizon is the bottom row
TONES = 5


def paint(seed: int = 7):
	rng = np.random.default_rng(seed)
	tone = np.zeros((H, W), np.float32)
	ident = np.zeros((H, W), np.float32)
	alpha = np.zeros((H, W), np.float32)
	yy, xx = np.mgrid[0:H, 0:W]
	# rows of cumulus, far (low, small) to near (high, big)
	rows = [(H - 14, 0.3, 150), (H - 42, 0.45, 110), (H - 86, 0.65, 70), (H - 160, 0.9, 40), (H - 280, 1.2, 20), (H - 430, 1.5, 9)]
	todo = []
	for base_y, size, count in rows:
		for _k in range(count):
			todo.append((rng.uniform(0.02, 1.0), rng.uniform(0, W), base_y + rng.uniform(-10, 10) * size, rng.uniform(60, 190) * size, size))
	# the clouds a clear day keeps are painted last, so one that isn't showing
	# never takes a bite out of one that is
	todo.sort(key=lambda c: -c[0])
	if True:
		for cid, cx, by, wid, size in todo:
			hgt = wid * rng.uniform(0.26, 0.42)
			x0, x1 = int(cx - wid), int(cx + wid)
			y0, y1 = int(by - hgt * 1.5), int(by + 3)
			if y1 <= 0:
				continue
			ys = np.arange(max(y0, 0), min(y1, H))
			xs = np.arange(x0, x1)
			if ys.size < 2:
				continue
			gx, gy = np.meshgrid(xs, ys)
			# a heap of round billows on a flat base, tallest in the middle
			hf = np.zeros(gx.shape, np.float64)
			n = int(rng.integers(8, 16))
			lean = rng.uniform(-0.3, 0.3)
			for p in range(n):
				u = rng.uniform(-1, 1)
				px = cx + u * wid * 0.7
				r = hgt * rng.uniform(0.35, 0.8) * (1.0 - 0.6 * abs(u - lean) / 1.3)
				py = by - r * rng.uniform(0.35, 0.8)
				hf = np.maximum(hf, np.sqrt(np.maximum(r * r - (gx - px) ** 2 - (gy - py) ** 2, 0.0)))
				if rng.uniform() < 0.5 and abs(u) < 0.5:
					# a tower on its shoulders
					r2 = r * rng.uniform(0.5, 0.75)
					hf = np.maximum(hf, np.sqrt(np.maximum(r2 * r2 - (gx - px - r * rng.uniform(-0.4, 0.4)) ** 2 - (gy - (py - r * 0.8)) ** 2, 0.0)))
			solid = (hf > 0.0) & (gy <= by)
			# lit from above and a little to one side
			gyy, gxx = np.gradient(hf)
			nz = 1.0 / np.sqrt(gxx * gxx + gyy * gyy + 1.0)
			lam = (gxx * 0.42 + gyy * 0.72) * nz + 0.5 * nz
			t = np.clip(0.2 + 0.8 * lam, 0.0, 1.0)
			# the belly darkens toward the flat base
			t = t * np.clip(0.45 + (by - gy) / max(hgt * 0.5, 1.0), 0.0, 1.0)
			t = np.maximum(t, 0.06).astype(np.float32)
			sx = gx % W
			put = solid
			tone[gy[put], sx[put]] = t[put]
			ident[gy[put], sx[put]] = cid
			alpha[gy[put], sx[put]] = 1.0
	# cirrus: long thin combed streaks, high up
	for _k in range(46):
		cx = rng.uniform(0, W)
		cy = rng.uniform(30, H - 230)
		ln = rng.uniform(180, 520)
		cid = rng.uniform(0.05, 1.0)
		slant = rng.uniform(-0.12, 0.05)
		for s in range(int(rng.integers(3, 8))):
			oy = rng.uniform(-14, 14)
			ox = rng.uniform(-60, 60)
			l2 = ln * rng.uniform(0.4, 1.0)
			xs = np.arange(int(cx + ox - l2 / 2), int(cx + ox + l2 / 2))
			th = rng.uniform(1.0, 2.6)
			for x in xs:
				f = (x - xs[0]) / max(len(xs), 1)
				y = cy + oy + (x - cx) * slant + math.sin(f * 5.0 + s) * 2.0
				t = th * math.sin(f * math.pi) ** 0.7
				for dy in range(int(-t), int(t) + 1):
					yi = int(y + dy)
					if 0 <= yi < H and alpha[yi, x % W] < 0.5:
						alpha[yi, x % W] = 0.45
						tone[yi, x % W] = 0.95
						ident[yi, x % W] = cid
	tone = np.round(tone * (TONES - 1)) / (TONES - 1)
	return tone, ident, alpha


if __name__ == "__main__":
	from PIL import Image
	t, i, a = paint()
	img = np.stack([t, i, np.zeros_like(t), a], -1)
	Image.fromarray((img * 255).astype(np.uint8)).save("/tmp/clouds.png")
	vis = (0.35 + 0.65 * t) * a + 0.3 * (1 - a)
	Image.fromarray((vis * 255).astype(np.uint8)).save("/tmp/clouds_vis.png")
