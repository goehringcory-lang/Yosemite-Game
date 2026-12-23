class_name WaterFlow
extends RefCounted
## Which way the water runs in a region, for WaterSurface: a tiny map with
## one texel per 32 px ground cell, read by water_surface.gdshader so rivers
## and creeks run downstream and their white water churns, while lakes and
## ponds lie still.
##
## Made when a region loads, from its Ground layer's terrain (Terrain.RIVER,
## CREEK and FALLS run; LAKE is still), so nothing is stored. Each running
## cell runs toward its water's mouth, the end furthest downstream: by
## [constant DOWNSTREAM] for the region or its "water_flow" metadata, else
## away from a waterfall at one end of it, else the park's lie (west along a
## river across the map, and down the map along one that runs up and down it).
##
## Texel: R, G the direction (0.5 + 0.5 * x, y), B how fast (river 0.5,
## creek 0.8, falls 1, see [constant RAPIDS]), A 1 where it runs (0.8 in a bank's cells beside it,
## which run but hold no white water).

const Terrain := preload("res://scripts/world/terrain.gd")
const CELL := 32
## How far around a cell (in cells) its way is smoothed.
const AXIS_REACH := 4
const SPEED := {Terrain.RIVER: 0.5, Terrain.CREEK: 0.8, Terrain.FALLS: 1.0}
## Regions whose FALLS cells are a river's own great rapids. The shader draws
## those as tongues of foam (speed over 0.9); elsewhere they lie under a
## waterfall that is a sprite, whose own foam must not be drawn over.
const RAPIDS := ["glen_aulin", "grand_canyon_tuolumne"]
const UNDER_A_FALL := 0.85
const RUNNING := [Terrain.RIVER, Terrain.CREEK, Terrain.FALLS]

## Stretches of river that tumble (region cells): they riffle like a creek.
const QUICK := {
	# the Lyell Fork coming down over cobbles from the southeast, and where
	# the forks meet under the road bridge
	"tuolumne_meadows": [Rect2i(117, 30, 23, 11), Rect2i(111, 25, 10, 6)],
}

## Regions whose water runs some other way than the rules above give: the
## way downstream, roughly (only its sign along each cell's line is used).
## A region can say it in its scene instead, as "water_flow" metadata.
const DOWNSTREAM := {
	# the Tuolumne leaves the reservoir westward over the dam, and Wapama's
	# creek runs south into it
	"hetch_hetchy": Vector2(-1, 1),
	# Tenaya Creek runs out of the lake's west end, south-west
	"tenaya_lake": Vector2(-1, 1),
	# the Merced runs west out of Merced Lake and down the canyon
	"merced_lake": Vector2(-1, 0.3),
	# Bridalveil Creek runs north from the foot of the fall to the Merced:
	# up the map, the branches of it above the road bridge too
	"bridalveil_fall": Vector2(0, -1),
	# Lyell Fork runs north-west down its canyon toward Tuolumne Meadows
	"lyell_canyon": Vector2(-1, -1),
}


## [method build], kept with the region: the water's surface reads it, and in
## winter the painted ground too (a lake's ice stops where a stream runs).
static func of(region: Region) -> Variant:
	if not region.has_meta("flow_map"):
		var made: Variant = build(region)
		region.set_meta("flow_map", made if made != null else {})
	var kept: Dictionary = region.get_meta("flow_map")
	return null if kept.is_empty() else kept


## The flow map for [param region], or null if nothing in it runs (or it
## has no terrain to tell). Returns {"tex": ImageTexture, "cells": the
## running cells (Vector2i keys), banks beside them included}.
static func build(region: Region) -> Variant:
	var ground := region.find_child("Ground", true, false) as TileMapLayer
	if ground == null or ground.tile_set == null:
		return null
	if ground.tile_set.tile_size != Vector2i(CELL, CELL):
		return null
	var running := {}
	var lakes := {}
	var size := Vector2i.ZERO
	for cell in ground.get_used_cells():
		if ground.get_cell_source_id(cell) != ForageSpawner.SOURCE_TERRAIN:
			continue
		var kind := ground.get_cell_atlas_coords(cell).y
		if kind == Terrain.LAKE:
			lakes[cell] = true
		if kind in RUNNING and cell.x >= 0 and cell.y >= 0:
			running[cell] = kind
			size = Vector2i(maxi(size.x, cell.x + 1), maxi(size.y, cell.y + 1))
	# a lone creek cell out in a lake is the lake's (it left a hole in its ice)
	for cell: Vector2i in running.keys():
		if _stray(cell, running, lakes):
			running.erase(cell)
			lakes[cell] = true
	if running.is_empty():
		return null
	var lean: Vector2 = region.get_meta("water_flow", Vector2.ZERO)
	var dirs := directions(running, DOWNSTREAM.get(region.region_id, lean.normalized()))
	var quick: Array = QUICK.get(region.region_id, [])
	size += Vector2i.ONE
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.5, 0.5, 0.0, 0.0))
	for cell: Vector2i in running:
		var dir: Vector2 = dirs[cell]
		var speed: float = SPEED[running[cell]]
		if region.region_id not in RAPIDS:
			speed = minf(speed, UNDER_A_FALL)
		for stretch: Rect2i in quick:
			if stretch.has_point(cell):
				speed = maxf(speed, SPEED[Terrain.CREEK])
		img.set_pixel(cell.x, cell.y, Color(0.5 + 0.5 * dir.x, 0.5 + 0.5 * dir.y, speed, 1.0))
	# The water painted along a bank often lies in the bank's cells (meadow,
	# sand): they run with the stream beside them, so its edges run too.
	# Not a lake's cells, which stay still up to where a stream comes in.
	var edge := {}
	for cell: Vector2i in running:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var n := cell + Vector2i(dx, dy)
				if n.x < 0 or n.y < 0 or n.x >= size.x or n.y >= size.y:
					continue
				if running.has(n) or lakes.has(n):
					continue
				if not edge.has(n):
					edge[n] = [Vector2.ZERO, 0.0, 0]
				edge[n][0] += dirs[cell]
				edge[n][1] += SPEED[running[cell]]
				edge[n][2] += 1
	for n: Vector2i in edge:
		var e: Array = edge[n]
		var dir: Vector2 = (e[0] as Vector2).normalized() if (e[0] as Vector2).length() > 0.001 else Vector2.DOWN
		# alpha 0.8: running, but no white water (pale granite on a bank)
		img.set_pixel(n.x, n.y, Color(0.5 + 0.5 * dir.x, 0.5 + 0.5 * dir.y, float(e[1]) / int(e[2]), 0.8))
		running[n] = Terrain.RIVER
	return {"tex": ImageTexture.create_from_image(img), "cells": running}


## Whether [param cell] runs with no running water beside it, in a lake.
static func _stray(cell: Vector2i, running: Dictionary, lakes: Dictionary) -> bool:
	var still := 0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var n := cell + Vector2i(dx, dy)
			if n != cell and running.has(n):
				return false
			still += 1 if lakes.has(n) else 0
	return still >= 4


## Which way the water runs in each running cell (unit vectors). Each body
## of running water is walked back from its mouth, its end furthest
## downstream ([param lean], else away from a waterfall at one end of it,
## else the park's lie); the water runs down that walk toward the mouth,
## smoothed over the cells around, so it keeps one way through bends and
## side streams run into the stream they join.
static func directions(running: Dictionary, lean: Vector2) -> Dictionary:
	var out := {}
	var seen := {}
	var nb: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for start: Vector2i in running:
		if seen.has(start):
			continue
		# the whole body of water this cell is in
		var body: Array[Vector2i] = [start]
		seen[start] = true
		var i := 0
		var lo := Vector2(start)
		var hi := Vector2(start)
		while i < body.size():
			var c := body[i]
			i += 1
			lo = lo.min(Vector2(c))
			hi = hi.max(Vector2(c))
			for d in nb:
				if running.has(c + d) and not seen.has(c + d):
					seen[c + d] = true
					body.append(c + d)
		# which way it leaves: the region's way, or away from a waterfall at
		# one end of it, or the park's lie
		var way := lean
		if way == Vector2.ZERO:
			var mid := Vector2.ZERO
			var falls_mid := Vector2.ZERO
			var falls := 0
			for c in body:
				mid += Vector2(c)
				if running[c] == Terrain.FALLS:
					falls_mid += Vector2(c)
					falls += 1
			mid /= body.size()
			if falls > 0 and (mid - falls_mid / falls).length() >= 3.0:
				way = (mid - falls_mid / falls).normalized()
			else:
				var span := hi - lo
				way = Vector2.LEFT if span.x >= span.y else Vector2.DOWN
		# where it leaves (its mouth): the cells furthest that way
		var best := -INF
		for c in body:
			best = maxf(best, Vector2(c).dot(way))
		var mouth: Array[Vector2i] = []
		for c in body:
			if Vector2(c).dot(way) > best - 0.5:
				mouth.append(c)
		# how far each cell is from the mouth, along the water: every branch
		# runs down that, so a side stream runs into the one it joins, and
		# the water above a waterfall runs toward it
		var dist := {}
		var queue: Array[Vector2i] = []
		for s in mouth:
			dist[s] = 0
			queue.append(s)
		i = 0
		while i < queue.size():
			var c := queue[i]
			i += 1
			for d in nb:
				var n: Vector2i = c + d
				if running.has(n) and not dist.has(n):
					dist[n] = dist[c] + 1
					queue.append(n)
		# down that distance toward the mouth, smoothed
		var raw := {}
		for c in body:
			var g := Vector2.ZERO
			for d in nb:
				if dist.has(c + d):
					g += Vector2(d) * float(dist[c] - dist[c + d])
			raw[c] = g
		for c in body:
			var sum := Vector2.ZERO
			for dy in range(-AXIS_REACH, AXIS_REACH + 1):
				for dx in range(-AXIS_REACH, AXIS_REACH + 1):
					var n := c + Vector2i(dx, dy)
					if raw.has(n):
						sum += raw[n]
			out[c] = sum.normalized() if sum.length() > 0.001 else Vector2.DOWN
	return out


## The cells of [param running] (Vector2i keys) as rectangles in ground
## pixels, runs along each row, leaving out those inside [param skip]'s
## rectangles (ground pixels, on the same 32 px grid).
static func rects(running: Dictionary, skip: Array[Rect2] = []) -> Array[Rect2]:
	if not skip.is_empty():
		var covered := {}
		for r in skip:
			for y in range(int(r.position.y) / CELL, int(r.end.y + CELL - 1) / CELL):
				for x in range(int(r.position.x) / CELL, int(r.end.x + CELL - 1) / CELL):
					covered[Vector2i(x, y)] = true
		var left := {}
		for cell: Vector2i in running:
			if not covered.has(cell):
				left[cell] = running[cell]
		running = left
	if running.is_empty():
		return []
	var rows := {}
	for cell: Vector2i in running:
		if not rows.has(cell.y):
			rows[cell.y] = []
		rows[cell.y].append(cell.x)
	var out: Array[Rect2] = []
	for y: int in rows:
		var xs: Array = rows[y]
		xs.sort()
		var start: int = xs[0]
		var last: int = xs[0]
		for i in range(1, xs.size() + 1):
			var x: int = xs[i] if i < xs.size() else -999
			if x == last + 1:
				last = x
				continue
			out.append(Rect2(start * CELL, y * CELL, (last - start + 1) * CELL, CELL))
			start = x
			last = x
	return out
