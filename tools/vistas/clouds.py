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

# a 4x4 ordered dither, centred on nothing
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16.0 - 0.5

W, H = 4096, 640  # 11.4 px per degree across; the horizon is the bottom row
TONES = 7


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
			# billows upon billows: a few big heaps on a level base, each with
			# smaller heads crowding its crown, the outline torn by the wind
			xs = np.arange(x0 - 12, x1 + 12)
			ys = np.arange(max(y0 - 12, 0), min(y1 + 8, H))
			gx, gy = np.meshgrid(xs.astype(np.float64), ys.astype(np.float64))
			fine = 3.0 + 5.0 * min(size, 1.2)
			wx = gx + (fbm(gx / (fine * 2.2), gy / (fine * 2.2), 11, 4) - 0.5) * fine * 2.6
			wy = gy + (fbm(gx / (fine * 2.2), gy / (fine * 2.2), 23, 4) - 0.5) * fine * 2.0
			hf = np.zeros(gx.shape, np.float64)

			def heap(px, py, r):
				d = r * r - (wx - px) ** 2 - ((wy - py) * 1.12) ** 2
				# a smaller head in front stands proud of the one behind it
				np.maximum(hf, np.where(d > 0.0, np.sqrt(np.maximum(d, 0.0)) + r * 0.25, 0.0), out=hf)

			n = int(rng.integers(7, 12))
			lean = rng.uniform(-0.3, 0.3)
			for p in range(n):
				u = rng.uniform(-1, 1) if p else lean
				px = cx + u * wid * 0.72
				r = hgt * rng.uniform(0.42, 0.82) * (1.0 - 0.55 * min(abs(u - lean), 1.3) / 1.3)
				py = by - r * rng.uniform(0.35, 0.8)
				heap(px, py, r)
				for _h in range(int(rng.integers(3, 7))):
					ang = rng.uniform(0.15, math.pi - 0.15)
					r2 = r * rng.uniform(0.22, 0.46)
					heap(px + math.cos(ang) * r * 0.86, py - math.sin(ang) * r * 0.78, r2)
			# the base: level, a little ragged
			base = by + (vnoise(gx / 37.0, np.full(gx.shape, cid * 90.0), 5) - 0.6) * 9.0 * size
			solid = (hf > 0.0) & (wy <= base)
			gyy, gxx = np.gradient(hf)
			slope = np.hypot(gxx, gyy)
			damp = 1.0 / np.maximum(1.0, slope / 1.6)
			gxx, gyy = gxx * damp, gyy * damp
			nz = 1.0 / np.sqrt(gxx * gxx + gyy * gyy + 1.0)
			lam = (gxx * 0.45 + gyy * 0.75) * nz + 0.55 * nz
			t = np.clip(0.24 + 0.74 * lam, 0.0, 1.0)
			t += (fbm(wx / (fine * 1.4), wy / (fine * 1.4), 31, 3) - 0.5) * 0.34
			# the belly darkens toward the base
			t = np.clip(t, 0.0, 1.0) * np.clip(0.34 + (base - gy) / max(hgt * 0.62, 1.0), 0.0, 1.0)
			t = np.maximum(t, 0.06)
			# one art pixel of dither where two tones meet
			t = np.clip(t + BAYER[gy.astype(int) % 4, gx.astype(int) % 4] * 0.09, 0.06, 1.0)
			# torn edges thin out into the sky
			al = np.ones(gx.shape)
			al[(hf < fine * 0.9) | (base - wy < 2.0)] = 0.72
			sx = xs % W
			col = np.broadcast_to(sx, gx.shape)
			row = np.broadcast_to(ys[:, None], gx.shape)
			tone[row[solid], col[solid]] = t[solid]
			ident[row[solid], col[solid]] = cid
			alpha[row[solid], col[solid]] = np.maximum(al[solid], np.where(alpha[row[solid], col[solid]] > 0.9, 1.0, 0.0))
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
				y = cy + oy + (x - cx) * slant + math.sin(f * 5.0 + s) * 5.0 + (vnoise(x / 11.0, s * 3.0, 43) - 0.5) * 3.0
				t = th * math.sin(f * math.pi) ** 0.7
				if vnoise(x / 23.0, s * 7.0, 41) < 0.32:
					continue
				for dy in range(int(-t), int(t) + 1):
					yi = int(y + dy)
					if 0 <= yi < H and alpha[yi, x % W] < 0.5:
						dens = vnoise(x / 5.0, yi / 2.0, 47)
						alpha[yi, x % W] = 0.18 + 0.34 * dens * (1.0 - 0.6 * abs(dy) / (t + 1.0))
						tone[yi, x % W] = 0.95
						ident[yi, x % W] = cid
	tone = np.round(tone * (TONES - 1)) / (TONES - 1)
	return tone, ident, alpha

