"""Where the water runs: creeks and rivers found by letting rain run downhill
over the heights (pits filled first, then every cell hands its water to its
lowest neighbour), so the Merced, the Tuolumne and every creek that goes over
a cliff as a waterfall turn up where they really are.
"""
from __future__ import annotations

import heapq
import os

import numpy as np
from numba import njit

import geo


@njit(cache=True)
def _route(z, seed):
	"""Returns (receiver index of every cell, drained area in cells)."""
	h, w = z.shape
	n = h * w
	filled = z.copy().ravel()
	recv = np.full(n, -1, np.int64)
	done = np.zeros(n, np.bool_)
	order = np.empty(n, np.int64)
	count = 0
	heap = [(np.float32(0.0), np.int64(0))]
	heap.pop()
	for x in range(w):
		for y in (0, h - 1):
			i = y * w + x
			if not done[i]:
				done[i] = True
				heapq.heappush(heap, (filled[i], np.int64(i)))
	for y in range(h):
		for x in (0, w - 1):
			i = y * w + x
			if not done[i]:
				done[i] = True
				heapq.heappush(heap, (filled[i], np.int64(i)))
	dx = (-1, 0, 1, -1, 1, -1, 0, 1)
	dy = (-1, -1, -1, 0, 0, 1, 1, 1)
	while len(heap) > 0:
		zi, i = heapq.heappop(heap)
		order[count] = i
		count += 1
		y = i // w
		x = i - y * w
		for k in range(8):
			xx = x + dx[k]
			yy = y + dy[k]
			if xx < 0 or yy < 0 or xx >= w or yy >= h:
				continue
			j = yy * w + xx
			if done[j]:
				continue
			done[j] = True
			# water in a pit rises to its rim and leaves the way the flood came in
			recv[j] = i
			if filled[j] < zi:
				filled[j] = zi
			heapq.heappush(heap, (filled[j], np.int64(j)))
	# on real slopes, go down the steepest way instead of back along the flood
	for i in range(n):
		y = i // w
		x = i - y * w
		best = 0.0
		for k in range(8):
			xx = x + dx[k]
			yy = y + dy[k]
			if xx < 0 or yy < 0 or xx >= w or yy >= h:
				continue
			j = yy * w + xx
			drop = (filled[i] - filled[j]) / (1.41421356 if dx[k] != 0 and dy[k] != 0 else 1.0)
			if drop > best:
				best = drop
				recv[i] = j
	area = seed.copy().ravel()
	# far cells first: the flood's order is rim to summit, so go backwards
	for c in range(count - 1, -1, -1):
		i = order[c]
		j = recv[i]
		if j >= 0:
			area[j] += area[i]
	return recv.reshape(h, w), area.reshape(h, w), filled.reshape(h, w)


def flow(z: np.ndarray, res: float, seed: np.ndarray | None = None):
	"""Drained area (square km) of every cell of a height map, and the
	heights with their pits filled."""
	if seed is None:
		seed = np.ones(z.shape, np.float64)
	recv, area, filled = _route(np.ascontiguousarray(z, np.float32), np.ascontiguousarray(seed, np.float64))
	return area * (res * res / 1e6), filled, recv


def far_flow():
	"""Drained area over the whole range at 32 m (cached)."""
	path = os.path.join(geo.CACHE, "far_flow.npy")
	if os.path.exists(path):
		return np.load(path)
	area, _filled, _recv = flow(geo.far(), geo.FAR_RES)
	area = area.astype(np.float32)
	np.save(path, area)
	return area
