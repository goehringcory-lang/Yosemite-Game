class_name LookWallPaint
extends RefCounted
## Paints one v2 pitch (a V2Wall) into the pictures the wall shader lights
## (look_wall.gdshader). Painted once per pitch, never per frame; the light,
## the weather and the headlamp are all the shader's.
##
## The rock is built the way Yosemite's granite is: big smooth plates where
## sheets have peeled away, belts of broken rock between them, joints that run
## in two directions, black and gold water stains down the face, and crystals
## in the stone. The pictures, all over the same patch of rock (the climbable
## face plus LookTuning's margins; the rock carries on past the line and ends
## at an arete on the right with the valley beyond):
##   height  L8 at DENSITY (the climber's own pixel size): what is cut into
##           the rock or stands out from it, on a flat FLAT. Joints, cracks as
##           deep as they are wide, ledges, and each hold as a real feature:
##           an edge is a block with a flat top and a face, a jug has a scoop
##           behind its lip, a sloper is a soft bulge, a pocket a hole, a pinch
##           a rib, a horn a chiselled knob. The shader lights the slopes and
##           throws their shadows, so holds read the way real ones do.
##   forms   L8, coarse: the face's broad swells and hollows.
##   plates  L8 at PX_PER_M: which exfoliation sheet each spot is on.
##   chips   L8 at PX_PER_M: the small facets of broken rock.
##   stains  L8, coarse and long: water streaks. mottle L8, coarse: how pale
##           the stone is, and where it is broken.
##   marks   RGBA8 at PX_PER_M: R = damp under cracks, G = lichen,
##           B = chalk on the holds people use, A = wet rock.
##   swell   RGH, forms' size: the slope of forms, so the shader needn't
##           read forms four times a pixel to find it.
##   relief  L8, one texel to RELIEF_CELL height pixels: white where anything
##           within RELIEF_REACH isn't flat rock. Elsewhere the shader skips
##           the height's neighbours and the shadow, which are always nothing.
##   edge    RGBAF, one texel a row of height: where the face turns the
##           corner, where the sky starts, and the dike's middle and half
##           width on a dike pitch (all in height pixels).
## On snow and ice (is_ice) there are no joints, chalk or lichen: crevasses
## open beside the line and the holds are steps kicked and cut into it.
## Nothing here draws from the session's random streams: each pitch seeds
## its own generator, so the same wall always paints the same.

const T := preload("res://scripts/climb/v2/look/look_tuning.gd")
const PPM := ClimbV2.PX_PER_M
## Height pixels a metre: two to a wall pixel, as the climber is drawn.
const DENSITY := PPM * 2.0
## The height of untouched rock (0..255).
const FLAT := 128
## Height pixels a side to one texel of the relief picture (as in the shader).
const RELIEF_CELL := 8
## The furthest the shader looks from a pixel, in height pixels (its longest
## shadow tap).
const RELIEF_REACH := 15
## Eight pixels of flat rock read as one number.
const FLAT_8 := -9187201950435737472


## Snow and ice pitches are painted and lit as a glacier, not as granite.
static func is_ice(wall: V2Wall) -> bool:
	return wall.style in [&"snow", &"ice"]


## Paints [param wall]. Returns the pictures named above plus "rect": Rect2
## (the wall metres covered, y up: position = lower left), "arete": x of
## the arete in metres and "sky_from": the first height pixel across that any
## row leaves to the sky.
static func paint(wall: V2Wall, seed_value := 0) -> Dictionary:
	var rect := area(wall)
	var w := int(ceil(rect.size.x * DENSITY))
	var h := int(ceil(rect.size.y * DENSITY))
	var mw := maxi(1, w / 2)
	var mh := maxi(1, h / 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, wall.route_id, wall.pitch, "look"])
	var arete := wall.size.x + T.MARGIN_RIGHT
	# The noise pictures are engine work with their own seeds: they paint on
	# the worker threads while this one carves the features.
	var noises := _noise_specs(mw, mh, wall, rng)
	var pictures: Array = []
	pictures.resize(noises.size())
	var group := WorkerThreadPool.add_group_task(func(i: int) -> void:
		pictures[i] = _noise_picture(noises[i]), noises.size(), -1, true, "climbing wall")
	var h_data := PackedByteArray()
	h_data.resize(w * h)
	h_data.fill(FLAT)
	var m_data := PackedByteArray()
	m_data.resize(mw * mh * 4)
	var ice := is_ice(wall)
	if ice:
		_crevasses(h_data, w, h, rect, wall, rng)
	else:
		_joints(h_data, w, h, rect, wall, rng)
	for c in wall.cracks:
		_crack(h_data, w, h, m_data, mw, mh, rect, wall, c)
	for z in wall.zones:
		_zone(h_data, w, h, m_data, mw, mh, rect, z, rng)
	# A belay ledge to stand on at the foot of every pitch after the first.
	if wall.pitch > 0 and str(wall.info.get("belay", "ledge")) != "hanging":
		_ledge(h_data, w, h, rect, wall.start.x - 1.6, wall.start.x + 1.6, wall.start.y - 0.05, rng.randi())
	if not ice:
		_lichen(m_data, mw, mh, rect, wall, rng)
	for hold in wall.holds:
		_hold(h_data, w, h, rect, hold, ice)
		if not ice:
			_chalk(m_data, mw, mh, rect, hold)
	var edge := _edge(h, rect, wall, arete, rng)
	var relief := _relief(h_data, w, h)
	WorkerThreadPool.wait_for_group_task_completion(group)
	return {
		"height": Image.create_from_data(w, h, false, Image.FORMAT_L8, h_data),
		"marks": Image.create_from_data(mw, mh, false, Image.FORMAT_RGBA8, m_data),
		"edge": edge, "forms": pictures[0], "plates": pictures[1], "chips": pictures[2],
		"stains": pictures[3], "mottle": pictures[4], "swell": _slope(pictures[0]), "relief": relief, "rect": rect, "arete": arete,
		"sky_from": _sky_from(edge),
	}


static func _sky_from(edge: Image) -> float:
	var rows := edge.get_data().to_float32_array()
	var out := INF
	for i in range(1, rows.size(), 4):
		out = minf(out, rows[i])
	return out


## The patch of wall metres a pitch's pictures cover (lower left + size).
static func area(wall: V2Wall) -> Rect2:
	var x0 := -T.MARGIN_LEFT
	var y0 := wall.start.y - T.MARGIN_BELOW
	var x1 := wall.size.x + T.MARGIN_RIGHT + 0.8
	var y1 := maxf(wall.size.y, wall.top.y) + T.MARGIN_ABOVE
	return Rect2(x0, y0, x1 - x0, y1 - y0)


## A wall spot as a pixel in a picture of [param rect] at [param density]
## pixels a metre (y down in the picture).
static func to_px(p: Vector2, rect: Rect2, density := DENSITY) -> Vector2:
	return Vector2(p.x - rect.position.x, rect.end.y - p.y) * density


# ------------------------------------------------------------------- noise

## The five noise pictures: size and settings for each (see the class notes).
static func _noise_specs(mw: int, mh: int, wall: V2Wall, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var smooth := wall.style in [&"slab", &"dike", &"snow", &"ice"]
	return [
		# Swells: an eighth of the wall's pixels, squashed so they run up it.
		{"w": mw / 8, "h": mh / 22, "seed": rng.randi(), "kind": "tile", "freq": 0.045, "octaves": 3},
		# Sheets: metres across and taller than they are wide.
		{"w": mw, "h": mh, "sy": 2, "seed": rng.randi(), "kind": "cells", "freq": 0.0052 if smooth else 0.0075, "warp": 38.0, "warp_freq": 0.012},
		{"w": mw, "h": mh, "sy": 2, "seed": rng.randi(), "kind": "cells", "freq": 0.05, "warp": 16.0, "warp_freq": 0.045},
		# Streaks: narrow across, nearly endless down.
		{"w": mw / 2, "h": mh / 64, "seed": rng.randi(), "kind": "tile", "freq": 0.022, "octaves": 3},
		{"w": mw / 8, "h": mh / 8, "seed": rng.randi(), "kind": "smooth", "freq": 0.028, "octaves": 3},
	]


static func _noise_picture(spec: Dictionary) -> Image:
	var n := FastNoiseLite.new()
	n.seed = int(spec.seed)
	n.frequency = float(spec.freq)
	if spec.kind == "cells":
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
		n.domain_warp_enabled = true
		n.domain_warp_fractal_type = FastNoiseLite.DOMAIN_WARP_FRACTAL_NONE
		n.domain_warp_amplitude = float(spec.warp)
		n.domain_warp_frequency = float(spec.warp_freq)
	else:
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.fractal_octaves = int(spec.octaves)
	var w := maxi(4, int(spec.w))
	var h := maxi(4, int(spec.h) / int(spec.get("sy", 1)))
	var im := n.get_seamless_image(w, h, false, false, 0.15, true) if spec.kind == "tile" else n.get_image(w, h, false, false, true)
	if im.get_format() != Image.FORMAT_L8:
		im.convert(Image.FORMAT_L8)
	return im


## The slope of [param forms] at each texel, across and up, wrapping at its
## edges as the shader's sampler does: what its neighbours differ by.
static func _slope(forms: Image) -> Image:
	var w := forms.get_width()
	var h := forms.get_height()
	var f := forms.get_data()
	var out := PackedFloat32Array()
	out.resize(w * h * 2)
	for y in h:
		var row := y * w
		var up := posmod(y - 1, h) * w
		var down := (y + 1) % h * w
		for x in w:
			var i := (row + x) * 2
			out[i] = (f[row + posmod(x - 1, w)] - f[row + (x + 1) % w]) / 255.0
			out[i + 1] = (f[down + x] - f[up + x]) / 255.0
	var im := Image.create_from_data(w, h, false, Image.FORMAT_RGF, out.to_byte_array())
	im.convert(Image.FORMAT_RGH)
	return im


# ------------------------------------------------------------------ relief

## Where the finished height isn't flat rock (see the class notes). Read from
## the picture itself, so nothing that carves it has to report where it went.
static func _relief(h_data: PackedByteArray, w: int, h: int) -> Image:
	var cw := ceili(float(w) / RELIEF_CELL)
	var ch := ceili(float(h) / RELIEF_CELL)
	var map := BitMap.new()
	map.create(Vector2i(cw, ch))
	# Eight pixels at a time, and most of the rock 256 at a time.
	var padded := h_data.duplicate()
	while padded.size() % 8 != 0:
		padded.append(FLAT)
	var eights := padded.to_int64_array()
	const RUN := 32
	var flat_run := PackedInt64Array()
	flat_run.resize(RUN)
	flat_run.fill(FLAT_8)
	for from in range(0, eights.size(), RUN):
		var run := eights.slice(from, from + RUN)
		if run == flat_run:
			continue
		for k in run.size():
			if run[k] != FLAT_8:
				# The eight may run over the end of a row, or two cells.
				var a := (from + k) * 8
				var b := mini(a + 7, w * h - 1)
				map.set_bit((a % w) / RELIEF_CELL, a / w / RELIEF_CELL, true)
				map.set_bit((b % w) / RELIEF_CELL, b / w / RELIEF_CELL, true)
	# Grown in a round shape, so far enough to cover the corners too.
	map.grow_mask(ceili(ceilf(float(RELIEF_REACH) / RELIEF_CELL) * sqrt(2.0)), Rect2i(0, 0, cw, ch))
	return map.convert_to_image()


## Adds [param v] to the height at ([param x], [param y]) if it's in the picture.
static func _add(h_data: PackedByteArray, w: int, h: int, x: int, y: int, v: int) -> void:
	if x >= 0 and y >= 0 and x < w and y < h:
		var i := y * w + x
		h_data[i] = clampi(h_data[i] + v, 0, 255)


## Joints: the seams granite breaks along. Every wall has two sets, one
## steep and one lying across it, so its joints run parallel in straight
## lengths and turn corners onto each other. Some are a step where a sheet
## has gone: proud on one side, fading back into the face.
static func _joints(h_data: PackedByteArray, w: int, h: int, rect: Rect2, wall: V2Wall, rng: RandomNumberGenerator) -> void:
	var steep := rng.randf_range(-0.22, 0.22)
	var flat := rng.randf_range(-0.45, 0.45)
	var sets: Array[Vector2] = [Vector2(steep, -1.0).normalized(), Vector2(1.0, flat).normalized()]
	var smooth := wall.style in [&"slab", &"dike"]
	var count := int(rect.size.y / (5.5 if smooth else 3.2))
	for j in count:
		var p := Vector2(rng.randf_range(0.0, w), rng.randf_range(0.0, h))
		var which := 0 if rng.randf() < 0.65 else 1
		var steps := rng.randi_range(2, 5)
		var step := rng.randf() < 0.45
		var depth := rng.randi_range(34, 74)
		for s in steps:
			var dir := (sets[which] + Vector2(rng.randf_range(-0.07, 0.07), rng.randf_range(-0.07, 0.07))).normalized()
			var length := rng.randf_range(90.0, 330.0) if which == 0 else rng.randf_range(40.0, 170.0)
			var side := Vector2(-dir.y, dir.x)
			if side.y > 0.0:
				side = -side
			var n := int(length)
			for k in n:
				# Thin at the first and last ends, deep between.
				var f := 1.0
				if s == 0:
					f = minf(1.0, k / 60.0)
				if s == steps - 1:
					f = minf(f, (n - k) / 60.0)
				var d := int(depth * f)
				var x := int(p.x)
				var y := int(p.y)
				_add(h_data, w, h, x, y, -d)
				if f > 0.6:
					_add(h_data, w, h, int(p.x + side.x * 1.5), int(p.y + side.y * 1.5), -d / 3)
				if step:
					for q in range(2, 12):
						_add(h_data, w, h, int(p.x + side.x * q), int(p.y + side.y * q), int((12 - q) * 2.6 * f))
				p += dir
			if rng.randf() < 0.6:
				which = 1 - which


## Crevasses: long blue slots lying across the glacier either side of the
## line, never under the holds, each with a soft snow lip along its top.
static func _crevasses(h_data: PackedByteArray, w: int, h: int, rect: Rect2, wall: V2Wall, rng: RandomNumberGenerator) -> void:
	var y := rng.randf_range(1.0, 2.5)
	while y < rect.size.y - 1.0:
		var at := rect.position.y + y
		# How far the line spreads at this height.
		var lo := wall.start.x
		var hi := wall.start.x
		for hold in wall.holds:
			if absf(hold.pos.y - at) < 1.2:
				lo = minf(lo, hold.pos.x)
				hi = maxf(hi, hold.pos.x)
		var length := rng.randf_range(2.2, 5.5)
		var gap := rng.randf_range(0.5, 1.4)
		var x0 := lo - gap - length if rng.randf() < 0.6 else hi + gap
		var open := rng.randf_range(0.05, 0.17) * DENSITY
		var sag := rng.randf_range(-0.5, 0.5)
		var a := to_px(Vector2(x0, at), rect)
		var n := int(length * DENSITY)
		var bend := rng.randf_range(0.0, TAU)
		for i in n:
			var f := float(i) / n
			var half := open * pow(sin(PI * f), 0.7) * (0.8 + 0.2 * sin(f * 23.0 + bend))
			var mid := a.y + sin(f * 3.0 + bend) * 14.0 + sag * i * 0.12 + sin(f * 31.0 + bend) * 1.6
			var x := int(a.x) + i
			if x < 0 or x >= w:
				continue
			var top := int(mid - half)
			var bottom := int(mid + half)
			for q in range(top - 9, bottom + 1):
				if q < 0 or q >= h:
					continue
				var idx := q * w + x
				if q < top:
					h_data[idx] = clampi(h_data[idx] + (q - top + 9) * 5, 0, 255)
				else:
					# Deepest under the upper lip, up a pale wall to the lower one.
					var g := float(q - top) / maxf(bottom - top, 1.0)
					h_data[idx] = int(lerpf(6.0, 92.0, g * g))
		y += rng.randf_range(1.6, 4.0)


## A crack: a dark core as wide as the crack is (Camalot scale -> pixels)
## between walls that catch the light, narrower just under each constriction,
## soft and wide where it flares, thinning to nothing at its ends. Its sides
## run in short straight lengths with chipped lips, as broken rock does. Damp
## below, so a faint dark streak runs down from it.
static func _crack(h_data: PackedByteArray, w: int, h: int, m_data: PackedByteArray, mw: int, mh: int, rect: Rect2, wall: V2Wall, c: V2Crack) -> void:
	if c.points.size() < 2:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([wall.route_id, wall.pitch, c.id, "crack"])
	var pinch := {}
	for i in c.constrictions:
		pinch[i] = true
	var total := c.length() * DENSITY
	var run := 0.0
	var off := 0.0
	var off_from := 0.0
	var off_to := rng.randf_range(-2.5, 2.5)
	var off_len := 24.0
	var off_at := 0.0
	var chip_l := 0.0
	var chip_r := 0.0
	for i in c.points.size() - 1:
		var qa := to_px(c.points[i], rect)
		var qb := to_px(c.points[i + 1], rect)
		var seg := qb - qa
		var seg_len := seg.length()
		if seg_len < 0.01:
			continue
		var tang := seg / seg_len
		var perp := Vector2(-tang.y, tang.x)
		if perp.x < -0.01 or (absf(perp.x) <= 0.01 and perp.y < 0.0):
			perp = -perp
		var straight := absf(perp.x) > 0.98 or absf(perp.y) > 0.98
		var steps := maxi(1, int(ceil(seg_len * (1.0 if straight else 1.3))))
		var stride := seg_len / steps
		var w0: float = c.widths[i]
		var w1: float = c.widths[mini(i + 1, c.widths.size() - 1)]
		var has_pinch: bool = pinch.has(i + 1)
		var flare_px := c.flare * 6.0
		var inv_flare := 1.0 / maxf(flare_px, 0.01)
		var step_px := 1.0 if straight else 0.7
		for s in steps + 1:
			var f := float(s) / steps
			var width := lerpf(w0, w1, f)
			# The crack narrows just under a constriction (where a nut seats).
			if has_pinch and f > 0.7:
				width *= lerpf(1.0, 0.55, (f - 0.7) / 0.3)
			# Short straight lengths, a little out of line with each other.
			off_at += stride
			if off_at >= off_len:
				off_at = 0.0
				off_from = off_to
				off_to = rng.randf_range(-2.5, 2.5)
				off_len = rng.randf_range(10.0, 46.0)
				chip_l = 3.0 if rng.randf() < 0.22 else 0.0
				chip_r = 3.0 if rng.randf() < 0.22 else 0.0
			off = lerpf(off_from, off_to, off_at / off_len)
			var here := run + seg_len * f
			var ends := clampf(minf(here, total - here) / 44.0, 0.0, 1.0)
			var half := maxf((T.CRACK_PX_MIN + maxf(width, 0.0) * T.CRACK_PX_PER) * ends, 0.6)
			var centre := qa.lerp(qb, f) + perp * off
			var reach := half + flare_px + 4.0
			var n_off := int(ceil(reach / step_px))
			var core := 18.0 + 40.0 * (1.0 - clampf(width / 5.0, 0.0, 1.0))
			core = lerpf(100.0, core, ends)
			for k in range(-n_off, n_off + 1):
				var side := k * step_px
				var d := absf(side)
				var lip := half + (chip_l if side < 0.0 else chip_r) * ends
				var x := roundi(centre.x + perp.x * side)
				var y := roundi(centre.y + perp.y * side)
				if x < 0 or y < 0 or x >= w or y >= h:
					continue
				var idx := y * w + x
				if d <= half:
					var g := d / half
					var v := int(lerpf(core, 104.0, g * g * g))
					if v < h_data[idx]:
						h_data[idx] = v
				elif d <= lip:
					h_data[idx] = mini(h_data[idx], 92)
				elif d <= lip + flare_px:
					h_data[idx] = mini(h_data[idx], int(lerpf(82.0, 128.0, (d - lip) * inv_flare)))
				elif d <= lip + flare_px + 3.0 and h_data[idx] < 150:
					h_data[idx] = mini(h_data[idx] + 6, 255)
			var mx := int(centre.x * 0.5)
			var my := int(centre.y * 0.5) + 1
			if mx > 0 and my >= 0 and mx < mw - 1 and my < mh:
				for q: int in [-1, 0, 1]:
					var mi := (my * mw + mx + q) * 4
					m_data[mi] = mini(m_data[mi] + 50, 160)
		run += seg_len


## Zones the rock shows: ledges stand out with a flat top, wet streaks seep
## down from their top edge.
static func _zone(h_data: PackedByteArray, w: int, h: int, m_data: PackedByteArray, mw: int, mh: int, rect: Rect2, z: V2Zone, rng: RandomNumberGenerator) -> void:
	match z.kind:
		&"ledge", &"bivy":
			_ledge(h_data, w, h, rect, z.rect.position.x, z.rect.end.x, ledge_y(z), rng.randi())
		&"wet":
			var dy_step := 1.0 / PPM
			var x := z.rect.position.x
			while x < z.rect.end.x:
				var reach := z.rect.size.y * rng.randf_range(0.6, 1.4)
				var half_dx := int(rng.randf_range(0.04, 0.16) * PPM)
				var y := z.rect.end.y
				while y > z.rect.end.y - reach:
					var left := 1.0 - (z.rect.end.y - y) / reach
					var q := to_px(Vector2(x, y), rect, PPM)
					var qy := int(q.y)
					if qy >= 0 and qy < mh:
						for mx in range(maxi(0, int(q.x) - half_dx), mini(mw - 1, int(q.x) + half_dx) + 1):
							var mi := (qy * mw + mx) * 4
							m_data[mi] = mini(m_data[mi] + int(30 * left), 255)
							m_data[mi + 3] = mini(m_data[mi + 3] + int(140 * left), 255)
					y -= dy_step
				x += rng.randf_range(0.15, 0.5)


## The height (wall metres) of the top of a ledge zone.
static func ledge_y(z: V2Zone) -> float:
	return z.rect.end.y if z.rect.size.y <= 0.4 else z.rect.position.y + (0.3 if z.id == "belay_ledge" else 0.2)


## A ledge: a shelf whose top runs back flat into the light, over a broken
## front face, with a dark drop under it.
static func _ledge(h_data: PackedByteArray, w: int, h: int, rect: Rect2, x0: float, x1: float, y: float, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var a := to_px(Vector2(x0, y), rect)
	var b := to_px(Vector2(x1, y), rect)
	var face := rng.randi_range(11, 17)
	var lip := 0
	var next := 0
	for x in range(int(a.x), int(b.x) + 1):
		if x >= next:
			next = x + rng.randi_range(9, 44)
			face = clampi(face + rng.randi_range(-4, 4), 7, 20)
			lip = rng.randi_range(-1, 2)
		if x < 0 or x >= w:
			continue
		var out := clampf(minf(x - a.x, b.x - x) / 16.0, 0.0, 1.0)
		var back := int(12.0 * out)
		var drop := int(face * out)
		var ay := int(a.y) + lip
		for dy in range(-back, drop + 3):
			var py := ay + dy
			if py < 0 or py >= h:
				continue
			var v: float
			if dy <= 0:
				v = 96.0 * (1.0 + float(dy) / maxf(back, 1.0))
			elif dy <= drop:
				v = 96.0 - 1.6 * dy
			else:
				v = -46.0
			var idx := py * w + x
			h_data[idx] = clampi(maxi(h_data[idx], 110) + int(v * out), 0, 255)


## Lichen: crusts of it, thickest off the line where nobody's hands go.
static func _lichen(m_data: PackedByteArray, mw: int, mh: int, rect: Rect2, wall: V2Wall, rng: RandomNumberGenerator) -> void:
	for i in int(rect.size.y * 0.9):
		var x := rng.randf_range(rect.position.x, rect.end.x - 1.0)
		# Off the climbable face mostly.
		if x > 0.3 and x < wall.size.x - 0.3 and rng.randf() < 0.8:
			continue
		var c := to_px(Vector2(x, rng.randf_range(rect.position.y, rect.end.y)), rect, PPM)
		# A colony: a few round crusts of different sizes, close together.
		for k in rng.randi_range(2, 7):
			var r := rng.randf_range(1.5, 7.0)
			var at := c + Vector2(rng.randf_range(-14, 14), rng.randf_range(-16, 16))
			var ri := int(r) + 1
			for dy in range(-ri, ri + 1):
				var my := int(at.y) + dy
				if my < 0 or my >= mh:
					continue
				for dx in range(-ri, ri + 1):
					var mx := int(at.x) + dx
					var d := sqrt(float(dx * dx + dy * dy)) / r
					if d < 1.0 and mx >= 0 and mx < mw:
						var mi := (my * mw + mx) * 4 + 1
						m_data[mi] = maxi(m_data[mi], int(lerpf(230.0, 90.0, d)))


# ------------------------------------------------------------------ holds

## Shapes a hold can take: a block with a flat top and a face, a chiselled
## knob, a hole, or a step cut into snow.
enum Shape { BLOCK, KNOB, HOLE, STEP }


## A hold, as rock. Its lip runs across its pull, its sharp drop and shadow
## are on the side you pull from, its size sets how big and deep it is. On
## [param ice] it's a step kicked in the snow or a bulge of clear ice.
static func _hold(h_data: PackedByteArray, w: int, h: int, rect: Rect2, hold: V2Hold, ice := false) -> void:
	if hold.kind == &"jam":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([hold.id, hold.pos])
	# "Up" for the hold: away from the pull, in picture pixels (y down).
	var pull := hold.pull.normalized() if hold.pull.length_squared() > 0.0001 else Vector2(0, -1)
	var up := Vector2(-pull.x, pull.y)
	var along := Vector2(up.y, -up.x)
	var s := clampf(hold.size, 0.0, 1.0)
	var kind: StringName = hold.kind if hold.hand else &"chip"
	var shape := Shape.BLOCK
	# Half its length; how far its top runs back; how tall its face is; how far
	# it stands out; and how deep the scoop behind its lip is.
	var half_len := 12.0 + s * 11.0
	var top := 6.0
	var face := 6.0
	var out := 78.0
	var scoop := 0.0
	match kind:
		&"jug":
			half_len = 15.0 + s * 12.0; top = 11.0; face = 9.0 + s * 3.0; out = 100.0; scoop = 105.0
		&"edge", &"undercling":
			half_len = 13.0 + s * 12.0; top = 5.0 + s * 3.0; face = 5.0 + s * 3.0; out = 80.0
		&"crimp":
			half_len = 10.0 + s * 7.0; top = 4.0; face = 3.5; out = 66.0
		&"sidepull", &"gaston":
			half_len = 13.0 + s * 10.0; top = 6.0; face = 6.0 + s * 2.0; out = 84.0
		&"stance":
			half_len = 32.0 + s * 34.0; top = 10.0; face = 10.0; out = 88.0
		&"chip":
			half_len = 5.0 + s * 5.0; top = 3.0; face = 2.5; out = 46.0
		&"sloper":
			shape = Shape.KNOB; half_len = 16.0 + s * 10.0; top = 13.0 + s * 4.0; out = 84.0
		&"horn":
			shape = Shape.KNOB; half_len = 9.0 + s * 6.0; top = 11.0 + s * 6.0; out = 112.0
		&"pinch":
			shape = Shape.KNOB; half_len = 7.0 + s * 2.0; top = 15.0 + s * 8.0; out = 92.0
		&"pocket":
			shape = Shape.HOLE; half_len = 7.0 + s * 6.0; top = 6.0 + s * 4.0
	if ice and shape != Shape.KNOB:
		shape = Shape.STEP
	var c := to_px(hold.pos, rect)
	if shape == Shape.KNOB or shape == Shape.HOLE:
		_knob(h_data, w, h, c, along, up, half_len, top, out if shape == Shape.KNOB else -104.0, kind == &"sloper" or ice, rng)
		return
	if shape == Shape.STEP:
		_step(h_data, w, h, c, along, up, half_len * (1.0 if kind != &"chip" else 1.5), 9.0 + s * 5.0 if kind != &"chip" else 5.0, rng)
		return
	# Its front edge is broken into a few straight lengths, and its ends
	# taper off into the seam it grew from.
	var n := 7
	var jag := PackedFloat32Array()
	var thick := PackedFloat32Array()
	var lean := rng.randf_range(-0.09, 0.09)
	for i in n + 1:
		jag.append(rng.randf_range(-1.5, 1.5) * (0.5 if kind == &"crimp" or kind == &"chip" else 1.0))
		thick.append(rng.randf_range(0.65, 1.25))
	var seam := half_len * rng.randf_range(1.15, 1.7) if kind != &"chip" else half_len
	var end_l := rng.randf_range(0.12, 0.45)
	var end_r := rng.randf_range(0.12, 0.45)
	# A slanting hold is walked in finer steps, so rounding leaves no gaps.
	var fine := 1.0 if minf(absf(up.x), absf(up.y)) < 0.02 else 0.62
	for ui in range(-int(seam / fine), int(seam / fine) + 1):
		var u := ui * fine
		var t := clampf((u / half_len + 1.0) * 0.5, 0.0, 1.0)
		var at := t * n
		var j := mini(int(at), n - 1)
		var front := lerpf(jag[j], jag[j + 1], at - j) + u * lean
		if absf(u) > half_len:
			# The seam it grew from.
			var fade := 1.0 - (absf(u) - half_len) / maxf(seam - half_len, 1.0)
			var q := c + along * u + up * front
			_add(h_data, w, h, roundi(q.x), roundi(q.y), -int(50.0 * fade * fine))
			continue
		var taper := clampf(t / end_l, 0.0, 1.0) * clampf((1.0 - t) / end_r, 0.0, 1.0)
		taper = sqrt(taper)
		var th := thick[j]
		var f_len := maxf(face * th * taper, 1.0)
		var t_len := maxf(top * (0.55 + 0.45 * taper), 2.0)
		var lift := out * (0.45 + 0.55 * taper)
		for vi in range(-int((f_len + 3.0) / fine), int((t_len + 3.0) / fine) + 1):
			var v := vi * fine
			var amount := 0.0
			if v < -f_len:
				# Undercut: the dark line beneath it.
				amount = -34.0 * taper
			elif v < 0.0:
				# The face, a touch proud at the lip.
				amount = lift * (0.86 + 0.14 * (1.0 + v / f_len))
			elif scoop > 0.0 and v >= 3.0:
				# A jug: dark behind the lip, back up to the wall.
				var g := (v - 3.0) / (t_len + 1.0)
				amount = lift * 0.25 * (1.0 - g) - scoop * sin(PI * clampf(g, 0.0, 1.0)) * taper
			elif v <= t_len:
				amount = lift * (1.0 - v / (t_len + 1.0))
			if amount == 0.0:
				continue
			var q := c + along * u + up * (v + front)
			var x := roundi(q.x)
			var y := roundi(q.y)
			if x < 0 or y < 0 or x >= w or y >= h:
				continue
			# Set, don't add, so a slanting hold's rounding can't pile up.
			h_data[y * w + x] = clampi(FLAT + int(amount), 0, 255)


## A chiselled knob (or, with a negative [param out], a hole): a many-sided
## block with flat bevels round a flat middle. [param soft] ones are domes.
static func _knob(h_data: PackedByteArray, w: int, h: int, c: Vector2, along: Vector2, up: Vector2, rx: float, ry: float, out: float, soft: bool, rng: RandomNumberGenerator) -> void:
	var sides := rng.randi_range(6, 8)
	var normals: Array[Vector2] = []
	var turn := rng.randf_range(0.0, TAU)
	for i in sides:
		var ang := turn + TAU * (i + rng.randf_range(-0.3, 0.3)) / sides
		normals.append(Vector2(cos(ang), sin(ang)) / rng.randf_range(0.8, 1.02))
	var r := int(ceil(maxf(rx, ry))) + 2
	for dy in range(-r, r + 1):
		var y := int(c.y) + dy
		if y < 0 or y >= h:
			continue
		for dx in range(-r, r + 1):
			var x := int(c.x) + dx
			if x < 0 or x >= w:
				continue
			var p := Vector2((dx * along.x + dy * along.y) / rx, (dx * up.x + dy * up.y) / ry)
			var len2 := p.length_squared()
			if len2 > 1.7:
				continue
			var d := 0.0
			for nrm in normals:
				d = maxf(d, p.dot(nrm))
			if d >= 1.0:
				continue
			var k := 1.0 - lerpf(d * d, len2, 0.5) if soft else minf((1.0 - d) * 1.9, 1.0)
			var idx := y * w + x
			h_data[idx] = clampi(FLAT + int(out * maxf(k, 0.0)), 0, 255)


## A step kicked or cut into snow and ice: a hollow with a flat floor to
## stand or pull on, a dark back wall, and the snow it pushed out in a lip.
static func _step(h_data: PackedByteArray, w: int, h: int, c: Vector2, along: Vector2, up: Vector2, half_len: float, tall: float, rng: RandomNumberGenerator) -> void:
	var lump := rng.randf_range(0.0, TAU)
	var fine := 1.0 if minf(absf(up.x), absf(up.y)) < 0.02 else 0.62
	for ui in range(-int((half_len + 3.0) / fine), int((half_len + 3.0) / fine) + 1):
		var u := ui * fine
		var e := u / (half_len + 3.0)
		var round_off := sqrt(maxf(1.0 - e * e, 0.0))
		var roof := tall * round_off
		var lip := (4.5 + sin(u * 0.32 + lump) * 1.3) * round_off
		for vi in range(-int((lip + 1.0) / fine), int(roof / fine) + 1):
			var v := vi * fine
			var amount: float
			if v < 0.0:
				amount = 74.0 * (1.0 + v / (lip + 1.0))
			elif v < 3.0:
				amount = 74.0 - 48.0 * v
			else:
				amount = -70.0 - 40.0 * (v / maxf(roof, 1.0))
			var q := c + along * u + up * v
			var x := roundi(q.x)
			var y := roundi(q.y)
			if x >= 0 and y >= 0 and x < w and y < h:
				h_data[y * w + x] = clampi(FLAT + int(amount * minf(round_off * 1.6, 1.0)), 0, 255)


## Chalk where hands go: smears of fingers along a hold's top, a dab either
## side of a jam. Heavy on holds everyone uses, a little on the rest.
static func _chalk(m_data: PackedByteArray, mw: int, mh: int, rect: Rect2, hold: V2Hold) -> void:
	if not hold.hand or hold.has_tag("hidden") or hold.has_tag("anchor"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([hold.id, "chalk"])
	var strong := hold.has_tag("chalked")
	var c := to_px(hold.pos, rect, PPM)
	var pull := hold.pull.normalized() if hold.pull.length_squared() > 0.0001 else Vector2(0, -1)
	var up := Vector2(-pull.x, pull.y)
	var along := Vector2(up.y, -up.x)
	var spots: Array[Vector2] = []
	if hold.kind == &"jam":
		for side: float in [-1.0, 1.0]:
			for k in 3:
				spots.append(Vector2(side * rng.randf_range(3.5, 6.0), rng.randf_range(-5.0, 5.0)))
		up = Vector2(0, -1)
		along = Vector2(1, 0)
	else:
		var span := 3.0 + hold.size * 5.0
		for k in 4:
			spots.append(Vector2(lerpf(-span, span, k / 3.0) + rng.randf_range(-0.8, 0.8), rng.randf_range(1.0, 3.5)))
	for spot in spots:
		var power := (240 if strong else 150) * rng.randf_range(0.6, 1.0)
		var long := rng.randf_range(2.0, 4.0)
		for dv in range(-1, int(long) + 1):
			for du in 2:
				var q := c + along * (spot.x + du) + up * (spot.y + dv)
				var mx := int(q.x)
				var my := int(q.y)
				if mx < 0 or my < 0 or mx >= mw or my >= mh:
					continue
				var mi := (my * mw + mx) * 4 + 2
				m_data[mi] = maxi(m_data[mi], int(power * (1.0 - clampf(dv / long, 0.0, 0.8))))


# ------------------------------------------------------------------- edges

## Where the face ends, a row at a time: the corner it turns, the sky past
## the side face, and the dike's line on a dike pitch (height pixels).
static func _edge(h: int, rect: Rect2, wall: V2Wall, arete: float, rng: RandomNumberGenerator) -> Image:
	var n := FastNoiseLite.new()
	n.seed = rng.randi()
	n.frequency = 0.08
	n.fractal_octaves = 3
	var out := PackedFloat32Array()
	out.resize(h * 4)
	var dike := wall.style == &"dike"
	var line := _line_of(wall) if dike else PackedVector2Array()
	var ice := is_ice(wall)
	var corner := 0.0
	var sky := 0.0
	var until := 0
	for y in h:
		var wy := rect.end.y - y / DENSITY
		if y >= until or ice:
			# Granite breaks in blocks: the edge holds its line, then steps.
			until = y + rng.randi_range(5, 46)
			var next := arete + n.get_noise_1d(wy * 6.0) * 0.35 + n.get_noise_1d(wy * 1.3 + 50.0) * 0.5
			sky = next if y == 0 else lerpf(sky, next, 0.4)
			corner = sky - (0.34 + 0.5 * absf(n.get_noise_1d(wy * 2.2 + 200.0)))
			if ice:
				sky = arete + sin(wy * 0.8) * 0.25 + n.get_noise_1d(wy * 1.5) * 0.4
				corner = sky - 0.3 - 0.12 * sin(wy * 1.7)
		out[y * 4] = (corner - rect.position.x) * DENSITY
		out[y * 4 + 1] = (sky - rect.position.x) * DENSITY
		if dike:
			var x := _along_line(line, wy) + n.get_noise_1d(wy * 4.0 + 400.0) * 0.3
			out[y * 4 + 2] = (x - rect.position.x) * DENSITY
			out[y * 4 + 3] = (0.5 + n.get_noise_1d(wy * 5.0 + 300.0) * 0.25) * DENSITY
	return Image.create_from_data(1, h, false, Image.FORMAT_RGBAF, out.to_byte_array())


## The way the holds go up a pitch: their middle every metre or so.
static func _line_of(wall: V2Wall) -> PackedVector2Array:
	var line := PackedVector2Array()
	var y := wall.start.y
	while y <= wall.top.y + 1.0:
		var sum := 0.0
		var count := 0
		for hold in wall.holds:
			if hold.hand and absf(hold.pos.y - y) < 1.4:
				sum += hold.pos.x
				count += 1
		if count > 0:
			line.append(Vector2(sum / count, y))
		y += 1.2
	if line.is_empty():
		line.append(wall.start)
	return line


static func _along_line(line: PackedVector2Array, y: float) -> float:
	if y <= line[0].y:
		return line[0].x
	for i in line.size() - 1:
		if y <= line[i + 1].y:
			return lerpf(line[i].x, line[i + 1].x, smoothstep(line[i].y, line[i + 1].y, y))
	return line[line.size() - 1].x
