class_name ClimbRock
extends RefCounted
## Paints one pitch of rock: the face, its stains and lichen, the cracks, flakes,
## dikes, knobs, chimney walls or glacier ice the pitch's style calls for, then
## the holds, ledges and fixed gear on top. Each route has its own granite
## (colors below), lit by the time of day.
##
## Light comes from the upper left, and the sunlit rim of the wall is its
## right-hand edge against the sky. Everything is painted once per pitch into
## an Image; only sparkle and gear are drawn on top while you climb.

const P := preload("res://scripts/climb/art/climb_paint.gd")
const L := preload("res://scripts/climb/art/climb_layout.gd")

## Daylight ramps, dark to light: deep, shade, base, lit, highlight.
const ROCKS := {
	"apron": ["56525e", "7c7884", "a29ea8", "cac6cc", "ece8ec"],
	"polished": ["4e5864", "727e8c", "9aa4b0", "c4cad0", "e8ecee"],
	"golden": ["5e4034", "8a6040", "b48850", "d4aa6c", "ecca8c"],
	"orange": ["5c3a30", "86543e", "b27a54", "daa270", "f6ca92"],
	"dark": ["2e2c3a", "4e4c5a", "767480", "a09ca4", "cac6c8"],
	"pale": ["6a5442", "98785a", "c4a27a", "e2c69a", "f6e8c4"],
	"roof": ["2e2c3a", "4c4a5a", "6c6a7c", "908e9e", "b6b4c4"],
	"elcap": ["40425a", "707284", "a4a4ae", "d0cec8", "f4f0e4"],
	"arches": ["443e4a", "6e6874", "9c948e", "c8bca4", "eadcbc"],
	"dome": ["68646a", "928e96", "bcb8bc", "e0dcd8", "f6f2ea"],
	"knobby": ["5e4c3c", "8a725a", "b49c7a", "d8c09a", "f2e4c4"],
	"columbia": ["363844", "5a5c68", "84868e", "aeaeb0", "dad8d0"],
	"ice": ["4a6ca8", "7a9ccc", "b0cce6", "dcecf8", "f8fcff"],
}

const STREAK := Color("2b2a30")
const LICHEN_ORANGE := Color("f7a64a")
const LICHEN_YELLOW := Color("f1cf6a")
const LICHEN_GREEN := Color("84b04a")
const MOSS := Color("437f45")


## The rock colors for [param rock_key] lit by [param pal] (ClimbSky.palette):
## deep, shade, base, lit, hi, plus seam (dark joints) and stain colors.
static func colors(rock_key: String, pal: Dictionary) -> Dictionary:
	var hexes: Array = ROCKS.get(rock_key, ROCKS.apron)
	var tint: Color = pal.get("tint", Color.WHITE)
	var lum: float = pal.get("lum", 1.0)
	var out := {}
	var names := ["deep", "shade", "base", "lit", "hi"]
	for i in names.size():
		out[names[i]] = _light(Color(hexes[i]), tint, lum)
	# Alpenglow lights the sunlit tones (base, lit, highlight) more than the shade.
	var glow: float = pal.get("glow", 0.0)
	if glow > 0.0:
		var glow_col: Color = pal.get("glow_col", Color.WHITE)
		for i in range(2, 5):
			var col: Color = out[names[i]]
			var v := col.r * 0.3 + col.g * 0.55 + col.b * 0.15
			out[names[i]] = col.lerp(Color(glow_col.r * v * 1.3, glow_col.g * v * 1.3, glow_col.b * v * 1.3).clamp(), glow * [0.18, 0.32, 0.45][i - 2])
	# Hue shift: the shadows drift toward blue-violet and the lights toward
	# warm cream, so the granite reads as lit stone rather than grey paint.
	# The violet is kept to the deepest tone; mid-tones stay neutral granite.
	out["deep"] = (out["deep"] as Color).lerp(Color("2d3050"), 0.3)
	out["shade"] = (out["shade"] as Color).lerp(Color("2d3050"), 0.08)
	out["lit"] = (out["lit"] as Color).lerp(Color("d6bd88"), 0.1)
	out["hi"] = (out["hi"] as Color).lerp(Color("f5eee0"), 0.18)
	out["seam"] = _light(Color(hexes[0]).darkened(0.35), tint, lum)
	out["streak"] = _light(STREAK, tint, lum)
	out["lichen_o"] = _light(LICHEN_ORANGE, tint, lum)
	out["lichen_y"] = _light(LICHEN_YELLOW, tint, lum)
	out["lichen_g"] = _light(LICHEN_GREEN, tint, lum)
	out["moss"] = _light(MOSS, tint, lum)
	out["chalk"] = _light(Color("f5eee0"), tint, minf(lum + 0.1, 1.1))
	out["tint"] = tint
	out["lum"] = lum
	out["hour"] = float(pal.get("hour", 12.0))
	out["ramp"] = _ramp(out)
	return out


## How many tones the fine granite ramp has (see [method _ramp]).
const RAMP_STEPS := 20


## The rock's fine ramp, dark to light: RAMP_STEPS tones running from the
## seam color through deep, shade, base and lit to the highlight, each an
## exact 8-bit color. The finished wall is quantized to these tones (see
## ClimbHiRes.quantize) and the palette snap lets them through untouched, so
## the stone shades in twenty even steps instead of jumping between the
## house palette's few greys and tans.
static func _ramp(c: Dictionary) -> PackedColorArray:
	var out := PackedColorArray()
	var dark: Color = c.seam
	# A warm cream above the highlight, for sunlit lips and polish.
	var top: Color = (c.hi as Color).lerp(Color("fbf4e2"), 0.45)
	for i in RAMP_STEPS:
		# -1 is the seam, 0..4 the five tones, 5 the cream.
		var t := -1.0 + 6.0 * i / float(RAMP_STEPS - 1)
		var col: Color = dark.lerp(c.deep, t + 1.0) if t < 0.0 else (tone(c, t) if t <= 4.0 else (c.hi as Color).lerp(top, t - 4.0))
		out.append(Color8(col.r8, col.g8, col.b8))
	return out


static func _light(c: Color, tint: Color, lum: float) -> Color:
	var t := c.lerp(Color(c.r * tint.r, c.g * tint.g, c.b * tint.b), 0.75)
	# By moonlight the eye loses colour: warm rock (the Nutcracker's gold,
	# Astroman's orange) goes the same cool grey as the Apron instead of
	# staying brown under a navy sky. Fades in after dusk, full by night.
	var night := clampf((0.9 - lum) / 0.3, 0.0, 1.0)
	if night > 0.0:
		var v := t.r * 0.3 + t.g * 0.55 + t.b * 0.15
		t = t.lerp(Color(v * 0.86, v * 0.93, v * 1.14), night * 0.6)
	return Color(clampf(t.r * lum, 0, 1), clampf(t.g * lum, 0, 1), clampf(t.b * lum, 0, 1), 1.0)


## A ramp color by index 0..4 with an optional nudge: the painters pick
## tones by number so a whole wall stays within a few colors.
static func tone(c: Dictionary, index: float) -> Color:
	var names := ["deep", "shade", "base", "lit", "hi"]
	var i := clampi(floori(index), 0, 4)
	var j := clampi(i + 1, 0, 4)
	var f := index - floorf(index)
	return (c[names[i]] as Color).lerp(c[names[j]], f)


## Paints the wall picture for the pitch in [param state]. Returns
## {"image": Image, "edge": PackedInt32Array, "gap": Rect2i}.
static func paint(state: ClimbState, rock_key: String, pal: Dictionary, seed_value: int) -> Dictionary:
	var spec := state.spec
	var style: String = spec.get("style", "crack")
	var deco: Array = spec.get("deco", [])
	var w := L.WALL_W
	var h := L.wall_height(state.top_row)
	var c := colors(rock_key, pal)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var im := P.make(w, h)
	var result := {"gap": Rect2i()}
	match style:
		"snow", "ice":
			_glacier(im, c, rng, style, deco, state)
			result["edge"] = _ragged_edge(im, c, rng, true)
		"chimney":
			result = _chimney(im, c, rng, deco, state)
		"roof":
			# Roofs have their own picture (see paint_roof); this is the wall
			# above the lip, drawn plain.
			_face(im, c, rng, "crack", deco, state, rock_key)
			result["edge"] = _ragged_edge(im, c, rng, false)
		_:
			_face(im, c, rng, style, deco, state, rock_key)
			result["edge"] = _ragged_edge(im, c, rng, false)
	result["image"] = im
	result["ramp"] = c.ramp
	var edge: PackedInt32Array = result.edge
	if style not in ["snow", "ice", "chimney"]:
		_big_forms(im, c, rng, state, style, deco, edge, rock_key)
	_features(im, c, rng, state, style, deco, edge)
	var before := im.get_data().to_int32_array()
	_paint_holds(im, c, rng, state, style, edge)
	_mark_crisp(im, before)
	if style not in ["chimney", "snow", "ice"] and edge.size() == h:
		_finish(im, edge, c.get("hour", 12.0))
	result["outline"] = edge
	if style != "chimney" and edge.size() == h:
		result["outline"] = _side_face(im, c, rng, edge)
	return result


## How far in from the picture's right side the front arete keeps (x: at
## most, y: at least): the room past it is the turned face (_side_face).
const EDGE_IN := Vector2i(40, 16)


## The far side of the arete. Past the front edge the rock turns away from
## you into a narrow side face, lit by the morning sun from the east (the
## right, as ClimbLight has it) and in shade after noon, fluted and jointed,
## with a ragged outline of its own. So the wall meets the far view in two
## steps of depth instead of one straight cut. Returns that outer outline:
## the last opaque column + 1 of each row.
static func _side_face(im: Image, c: Dictionary, rng: RandomNumberGenerator, edge: PackedInt32Array) -> PackedInt32Array:
	var w := im.get_width()
	var h := im.get_height()
	var out := PackedInt32Array()
	out.resize(h)
	var hour: float = c.get("hour", 12.0)
	var lit: bool = Sun.direction(hour).x > 0.2 and Sun.daylight(hour) > 0.3
	var y := 0
	var width := rng.randi_range(5, 11)
	while y < h:
		var run := rng.randi_range(10, 44)
		width = clampi(width + rng.randi_range(-4, 4), 3, 15)
		var drift := rng.randi_range(-1, 1)
		var every := rng.randi_range(5, 9)
		var flute := rng.randi_range(0, 5)
		var period := rng.randi_range(3, 6)
		var joint := rng.randf() < 0.4
		for k in run:
			var yy := y + k
			if yy >= h:
				break
			var e := edge[yy]
			var o := mini(e + clampi(width + drift * (k / every), 2, 17), w)
			out[yy] = o
			var span := maxf(o - e, 1.0)
			for x in range(e, o):
				var f := (x - e) / span
				# Lit: bright where it faces the sun, a touch less toward the
				# far corner. Shade: dark at the arete, paler (hazier) as it
				# goes away from you.
				var t := lerpf(3.4, 2.9, f) if lit else lerpf(0.65, 1.35, f)
				if (x - e + flute) % period == 0:
					t -= 0.5
				elif (x - e + flute) % period == 1:
					t += 0.2
				if joint and k == 0:
					t = 0.4 if not lit else 2.0 # a joint where the run starts
				elif joint and k == 1:
					t += 0.4
				im.set_pixel(x, yy, tone(c, t))
			# Its own outer edge: a dark line in shade, a pale one in sun.
			if o - 1 > e:
				im.set_pixel(o - 1, yy, tone(c, 2.6 if lit else 0.5))
		y += run
	return out


const BANDS := 8

## Alpha a stone pixel carries to keep the fine grain off it (see
## lit_luma.gdshader): the holds, cracks and ledges of the line, so they read
## cleanly, and polished patches, which are smooth.
const CRISP_ALPHA := 253
const POLISH_ALPHA := 254


## Marks every pixel _paint_holds changed (compared with [param before]) as
## crisp: the fine grain leaves the climbing line alone.
static func _mark_crisp(im: Image, before: PackedInt32Array) -> void:
	var after := im.get_data().to_int32_array()
	var mark := CRISP_ALPHA << 24
	for i in after.size():
		var p := after[i]
		if p != before[i] and ((p >> 24) & 0xff) == 0xff:
			after[i] = (p & 0xffffff) | mark
	im.set_data(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8, after.to_byte_array())


## The wall's big forms (ClimbGranite): exfoliation sheets, then water
## streaks from the belay ledges and the tops of the cracks.
static func _big_forms(im: Image, c: Dictionary, rng: RandomNumberGenerator, state: ClimbState, style: String, deco: Array, edge: PackedInt32Array, rock_key: String) -> void:
	var h := im.get_height()
	var smooth := style == "slab" or style == "dike" or rock_key in ["polished", "dome"]
	var sheets := 2 if smooth else 4
	if rock_key in ["elcap", "golden", "orange", "dark", "columbia"]:
		sheets += 2
	if style == "knobs":
		sheets = 1
	if not smooth and style != "knobs":
		ClimbGranite.planes(im, rng, edge, 2 + h / 300)
	ClimbGranite.sheets(im, c, rng, edge, sheets * maxi(h / 270, 1), 0.6 if rock_key == "arches" else 0.0)
	if rock_key == "arches":
		ClimbGranite.arches(im, rng, edge, 3 + h / 250)
	if smooth or rock_key in ["apron", "pale"]:
		ClimbGranite.polish(im, rng, edge, 0.5 if smooth else 0.25, POLISH_ALPHA)
	var sources: Array = []
	var top := state.top_row
	for r in [0, top]:
		var p := L.wall_px(top, r, 0)
		for i in 4:
			sources.append(Vector2i(rng.randi_range(8, im.get_width() - 60), int(p.y) + 14))
	for r in range(1, top):
		for col: int in state.holds.get(r, {}):
			if state.holds[r][col].get("crack", false) and not state.holds.get(r + 1, {}).get(col, {}).get("crack", false):
				var q := L.wall_px(top, r, col)
				sources.append(Vector2i(int(q.x) + 4, int(q.y) + 10))
	var amount := 0.85 if "streaks" in deco else (0.25 if smooth else 0.45)
	ClimbGranite.streaks(im, c, rng, sources, amount, edge)


## Last pass over the finished wall: a gentle contrast curve with warm lights
## and cool shadows, the face turning away into shade toward the corner on the
## right, and a soft fall-off at the left screen edge.
static func _finish(im: Image, edge: PackedInt32Array, hour := 12.0) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var pixels := im.get_data().to_int32_array()
	var band_rows := ceili(h / float(BANDS))
	var sun_right: bool = Sun.direction(hour).x > 0.2 and Sun.daylight(hour) > 0.3
	var parts := []
	parts.resize(BANDS)
	var task := WorkerThreadPool.add_group_task(func(b: int) -> void:
		var y0 := mini(b * band_rows, h)
		var y1 := mini((b + 1) * band_rows, h)
		var rows := pixels.slice(y0 * w, y1 * w)
		# Most of the face gets the plain 0.93 shade, and the wall is painted
		# in a few hundred colors, so each color's result is worked out once.
		var plain := {}
		for y in range(y0, y1):
			var e := edge[y]
			var lim := mini(e + 1, w)
			var row := (y - y0) * w
			var turn_start := e - 22
			for x in lim:
				var idx := row + x
				var px := rows[idx]
				if ((px >> 24) & 0xff) < 128:
					continue
				if x >= 16 and x <= turn_start:
					var key := px & 0xffffff
					var rgb: int = plain.get(key, -1)
					if rgb < 0:
						rgb = _finish_rgb(px, 0.93)
						plain[key] = rgb
					rows[idx] = rgb | (px & 0xff000000)
					continue
				var shade := 0.93
				if x > turn_start:
					# Toward the corner the face turns: into the morning sun
					# (a little brighter), or away from the afternoon one.
					shade += minf(float(x - turn_start) / 18.0, 1.0) * (0.07 if sun_right else -0.14)
				if x < 16:
					shade -= (16.0 - x) / 16.0 * 0.1
				rows[idx] = _finish_rgb(px, shade) | (px & 0xff000000)
		parts[b] = rows, BANDS)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var out := PackedInt32Array()
	for part: PackedInt32Array in parts:
		out.append_array(part)
	im.set_data(w, h, false, Image.FORMAT_RGBA8, out.to_byte_array())


## _finish()'s curve for one pixel (RGBA8 packed little-endian, as
## decode_u32 reads it): returns the new red, green and blue, packed the same.
static func _finish_rgb(px: int, shade: float) -> int:
	var r := (px & 0xff) / 255.0
	var g := ((px >> 8) & 0xff) / 255.0
	var b := ((px >> 16) & 0xff) / 255.0
	var lum := r * 0.3 + g * 0.55 + b * 0.15
	var k := 1.1
	# warm the lights, cool the shadows
	var warm := (lum - 0.5) * 0.05
	r = ((r - 0.5) * k + 0.5 + warm) * shade
	g = ((g - 0.5) * k + 0.5 + warm * 0.4) * shade
	b = ((b - 0.5) * k + 0.5 - warm) * shade
	return int(clampf(r, 0.0, 1.0) * 255.0) | int(clampf(g, 0.0, 1.0) * 255.0) << 8 | int(clampf(b, 0.0, 1.0) * 255.0) << 16


# ---------------------------------------------------------------- the face

## The face: a relief map (stretched noise plus jointed plates) lit from the
## upper left, quantized to a few tones with ordered dither, then joints,
## stains, lichen and speckle on top.
static func _face(im: Image, c: Dictionary, rng: RandomNumberGenerator, style: String, deco: Array, state: ClimbState, rock_key: String) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var smooth := style == "slab" or style == "dike" or rock_key == "polished" or rock_key == "dome"
	var relief := _relief(w, h, rng.randi(), smooth)
	var lut := _packed_tones(c)
	var k_light := 1.45 if not smooth else 1.0
	# The terms of the shading that depend on one input each, worked out once
	# (the same arithmetic as per pixel, so the picture doesn't change).
	var light_x := _scaled_diffs(0.8 / 255.0 * 4.0 * k_light)
	var light_y := _scaled_diffs(0.55 / 255.0 * 4.0 * k_light)
	# The broad light: the upper left of the face is lit and the lower right
	# falls off, so every plate reads as lit from the same side.
	var sun_x := PackedFloat64Array()
	sun_x.resize(w)
	for x in w:
		sun_x[x] = (0.5 - float(x) / w) * 0.26
	var sun_y := PackedFloat64Array()
	sun_y.resize(h)
	for y in h:
		sun_y[y] = 2.0 + (0.5 - float(y) / h) * 0.16
	var height := PackedFloat64Array()
	height.resize(256)
	for v in 256:
		height[v] = (v / 255.0 - 0.5) * 1.2
	var bayer := _bayer_terms(0.03)
	var band_rows := ceili(h / float(BANDS))
	var parts := []
	parts.resize(BANDS)
	var stride3 := 3 * w
	var wm3 := w - 3
	var hm3 := h - 3
	var task := WorkerThreadPool.add_group_task(func(b: int) -> void:
		var y0 := mini(b * band_rows, h)
		var y1 := mini((b + 1) * band_rows, h)
		var rows := PackedInt32Array()
		rows.resize(maxi(y1 - y0, 0) * w)
		for y in range(y0, y1):
			var row := y * w
			var out_row := (y - y0) * w
			var brow := (y & 3) << 2
			var up := y > 2
			var down := y < hm3
			var sy := sun_y[y]
			for x in w:
				var i := row + x
				var here := relief[i]
				var xl := relief[i - 3] if x > 2 else here
				var xr := relief[i + 3] if x < wm3 else here
				var yu := relief[i - stride3] if up else here
				var yd := relief[i + stride3] if down else here
				# Light from the upper left: surfaces facing left and up are lit.
				var t := sy + light_x[xl - xr + 255] + light_y[yu - yd + 255] + sun_x[x] + height[here]
				rows[out_row + x] = lut[clampi(roundi((t + bayer[brow | (x & 3)]) * 3.0) * 4 / 3, 0, 19)]
		parts[b] = rows, BANDS)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var out := PackedInt32Array()
	for part: PackedInt32Array in parts:
		out.append_array(part)
	im.set_data(w, h, false, Image.FORMAT_RGBA8, out.to_byte_array())
	_joints(im, c, rng, smooth)
	_lichen(im, c, rng, deco, h)
	# Feldspar glints and dark crystals, in small clusters of two or three
	# pixels, so the grain reads as stone and not as static.
	for i in w * h / 420:
		var p := Vector2i(rng.randi_range(0, w - 1), rng.randi_range(0, h - 1))
		var bright := rng.randf() < 0.55
		var offs: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]
		for k in rng.randi_range(2, 3):
			var q: Vector2i = p + offs[k]
			if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
				continue
			var col := im.get_pixelv(q)
			im.set_pixelv(q, col.lightened(0.12) if bright else col.darkened(0.16))


## The 20 quarter-steps of the rock ramp as opaque RGBA8 pixels, packed for
## PackedByteArray.encode_u32 / PackedInt32Array.
static func _packed_tones(c: Dictionary) -> PackedInt64Array:
	var lut := PackedInt64Array()
	for i in 20:
		var col := tone(c, i * 0.25)
		lut.append(col.r8 | col.g8 << 8 | col.b8 << 16 | 255 << 24)
	return lut


## [param k] times every difference of two relief values (-255..255), indexed
## by the difference + 255.
static func _scaled_diffs(k: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(511)
	for d in range(-255, 256):
		out[d + 255] = d * k
	return out


## The ordered-dither offset times [param k] for each (x & 3, y & 3), indexed
## by (y & 3) * 4 + (x & 3).
static func _bayer_terms(k: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(16)
	for yy in 4:
		for xx in 4:
			var bay: float = P.BAYER[yy][xx] / 16.0 - 0.5
			out[yy * 4 + xx] = bay * k
	return out


## A height map, 0..255 per pixel: fluted noise plus plates cut by joints.
static func _relief(w: int, h: int, seed_value: int, smooth: bool) -> PackedByteArray:
	var cells := FastNoiseLite.new()
	cells.seed = seed_value + 7
	cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	cells.cellular_jitter = 0.9
	cells.frequency = 0.014 if not smooth else 0.008
	cells.domain_warp_enabled = true
	cells.domain_warp_amplitude = 18.0
	cells.domain_warp_frequency = 0.02
	var b_holder: Array = [null]
	var cells_task := WorkerThreadPool.add_task(func() -> void:
		b_holder[0] = cells.get_image(w, h, false, false, true))
	var fbm := FastNoiseLite.new()
	fbm.seed = seed_value
	fbm.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fbm.frequency = 0.015 if not smooth else 0.011
	fbm.fractal_octaves = 2
	fbm.fractal_gain = 0.4
	var squash := 3 if not smooth else 2
	var a := fbm.get_image(w, maxi(h / squash, 8), false, false, true)
	a.resize(w, h, Image.INTERPOLATE_BILINEAR)
	WorkerThreadPool.wait_for_task_completion(cells_task)
	var b: Image = b_holder[0]
	var da := a.get_data()
	var db := b.get_data()
	var total := w * h
	var wa := 0.5 if not smooth else 0.42
	# Each source is a byte, so weigh the 256 values once.
	var weigh_a := PackedFloat64Array()
	var weigh_b := PackedFloat64Array()
	weigh_a.resize(256)
	weigh_b.resize(256)
	for v in 256:
		weigh_a[v] = v * wa
		weigh_b[v] = v * (1.0 - wa) * 0.9
	var chunk := ceili(total / float(BANDS))
	var parts := []
	parts.resize(BANDS)
	var blend_task := WorkerThreadPool.add_group_task(func(band: int) -> void:
		var i0 := mini(band * chunk, total)
		var i1 := mini((band + 1) * chunk, total)
		var slice := PackedByteArray()
		slice.resize(maxi(i1 - i0, 0))
		for i in range(i0, i1):
			slice[i - i0] = int(weigh_a[da[i]] + weigh_b[db[i]])
		parts[band] = slice, BANDS)
	WorkerThreadPool.wait_for_group_task_completion(blend_task)
	var out := PackedByteArray()
	for part: PackedByteArray in parts:
		out.append_array(part)
	return out


## Long hairline joints, wandering a little, with a lit lip on one side.
static func _joints(im: Image, c: Dictionary, rng: RandomNumberGenerator, smooth: bool) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var count := w / (60 if smooth else 48)
	for i in count:
		var x := float(rng.randi_range(4, w - 36))
		var y := rng.randi_range(-40, h - 80)
		var length := rng.randi_range(120, 420)
		var slant := rng.randf_range(-0.12, 0.12)
		var phase := rng.randf() * TAU
		for k in length:
			var yy := y + k
			if yy < 0 or yy >= h:
				continue
			var xx := int(x + slant * k + sin(k * 0.045 + phase) * 2.0)
			if xx < 1 or xx >= w - 30:
				continue
			# Break the line into runs so it reads as a joint, not a wire.
			if int((k + i * 13) / 37) % 5 == 4:
				continue
			im.set_pixel(xx, yy, c.seam)
			im.set_pixel(xx - 1, yy, im.get_pixel(xx - 1, yy).lightened(0.16))
			im.set_pixel(xx + 1, yy, im.get_pixel(xx + 1, yy).darkened(0.1))


## Dark water stains running down the rock, thin and dithered at the edges.
static func _stains(im: Image, c: Dictionary, rng: RandomNumberGenerator, deco: Array) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var heavy := "streaks" in deco
	var count := (w / 30 if heavy else w / 110)
	for i in count:
		var x := rng.randi_range(6, w - 40)
		var y := rng.randi_range(0, h - 120)
		var length := rng.randi_range(70, 240)
		var sw := rng.randi_range(1, 2)
		for k in length:
			var yy := y + k
			if yy >= h:
				break
			var drift := int(sin(k * 0.05 + i) * 1.4)
			var fade := 1.0 - float(k) / length
			for dx in range(-sw, sw + 1):
				var p := Vector2i(x + dx + drift, yy)
				if p.x >= 0 and p.x < w and not (absi(dx) == sw and not P.dither(x + dx, yy, fade * 0.6)):
					im.set_pixelv(p, im.get_pixelv(p).lerp(c.streak, 0.36 * fade + 0.1))


static func _lichen(im: Image, c: Dictionary, rng: RandomNumberGenerator, deco: Array, h: int) -> void:
	var w := im.get_width()
	var patches := h / 70
	if "lichen" in deco:
		patches = h / 28
	for i in patches:
		var cx := rng.randi_range(8, w - 40)
		var cy := rng.randi_range(8, h - 8)
		var col: Color = [c.lichen_o, c.lichen_y, c.lichen_g, c.lichen_o][rng.randi() % 4]
		for k in rng.randi_range(8, 22):
			var p := Vector2i(cx + rng.randi_range(-5, 5), cy + rng.randi_range(-3, 3))
			if p.x >= 0 and p.x < w and p.y >= 0 and p.y < h:
				im.set_pixelv(p, col if rng.randf() < 0.75 else col.darkened(0.2))
		if rng.randf() < 0.4:
			im.set_pixel(clampi(cx, 0, w - 1), clampi(cy - 2, 0, h - 1), col.lightened(0.3))


## The ragged right-hand edge of the wall against the sky, with a lit rim and a
## dark outline.
static func _ragged_edge(im: Image, c: Dictionary, rng: RandomNumberGenerator, soft: bool) -> PackedInt32Array:
	var w := im.get_width()
	var h := im.get_height()
	var edge := PackedInt32Array()
	edge.resize(h)
	var y := 0
	var ex := w - EDGE_IN.y - 6
	# An arete, not torn paper: runs of straight edge stepped in or out from
	# the last, now and then a big jut or notch, and some runs leaning a
	# little, so the silhouette reads as rock rather than a ruled line. It
	# keeps EDGE_IN clear of the right side for the turned face beyond
	# (_side_face).
	while y < h:
		var run := rng.randi_range(16, 70)
		var big := rng.randf() < 0.18
		var step := (rng.randi_range(6, 10) if big else rng.randi_range(1, 4)) * (1 if rng.randf() < 0.5 else -1)
		ex = clampi(ex + step, w - EDGE_IN.x, w - EDGE_IN.y)
		var drift := 0
		if rng.randf() < 0.35:
			drift = 1 if rng.randf() < 0.5 else -1
		var every := rng.randi_range(4, 8)
		for k in run:
			if y + k < h:
				edge[y + k] = clampi(ex + drift * (k / every), w - EDGE_IN.x - 2, w - EDGE_IN.y + 2)
		ex = edge[mini(y + run, h) - 1]
		y += run
	# The morning sun comes from the east, the right (as ClimbLight lights
	# the wall), and catches the arete in a bright rim; after noon it's the
	# far side of the corner, so the edge turns into shade instead of being
	# outlined.
	var hour: float = c.get("hour", 12.0)
	var lit_rim: bool = Sun.direction(hour).x > 0.2 and Sun.daylight(hour) > 0.3
	for yy in h:
		var e := edge[yy]
		im.fill_rect(Rect2i(e, yy, w - e, 1), Color(0.082, 0.078, 0.11, 0))
		# A step's underside is a shadow; its top a lit sill.
		var stepped_out := yy > 0 and edge[yy - 1] < e
		var stepped_in := yy > 0 and edge[yy - 1] > e
		# Always a 2 px turn just inside the edge, a step darker than the
		# face, so the wall stands off a pale far cliff at noon.
		im.fill_rect(Rect2i(maxi(e - 4, 0), yy, 2, 1), tone(c, 1.6))
		if lit_rim:
			im.fill_rect(Rect2i(maxi(e - 2, 0), yy, 1, 1), tone(c, 3.4))
			im.set_pixel(maxi(e - 1, 0), yy, tone(c, 4.4))
		else:
			im.fill_rect(Rect2i(maxi(e - 2, 0), yy, 1, 1), tone(c, 1.2))
			im.set_pixel(maxi(e - 1, 0), yy, tone(c, 0.9))
		if stepped_out:
			im.fill_rect(Rect2i(edge[yy - 1] - 2, yy, e - edge[yy - 1] + 2, 1), tone(c, 3.0 if lit_rim else 1.4))
		elif stepped_in:
			im.fill_rect(Rect2i(maxi(e - 3, 0), yy, 3, 1), tone(c, 0.6))
	return edge


# ---------------------------------------------------------------- features

static func _features(im: Image, c: Dictionary, rng: RandomNumberGenerator, state: ClimbState, style: String, deco: Array, edge: PackedInt32Array) -> void:
	var top := state.top_row
	if "corner" in deco:
		_corner(im, c, rng, state)
	if "flake" in deco or style == "flake":
		_flakes(im, c, rng, state)
	if style == "dike":
		_dike(im, c, rng, state)
	if style == "knobs":
		_knobs(im, c, rng)
	if "roof" in deco and style != "roof":
		pass
	if "lightning_bolt" in deco:
		_lightning_bolt(im, c, state)
	# Trees and shrubs growing from the rock at the ledges and cracks.
	var ledge_y := int(L.wall_px(top, 0, 0).y) + 6
	var top_y := int(L.wall_px(top, top, 0).y) + 6
	if "tree" in deco or "krummholz" in deco or "manzanita" in deco or "flowers" in deco:
		for i in 6:
			var x := rng.randi_range(6, int(edge[ledge_y]) - 34 if ledge_y < edge.size() else 200)
			var y := ledge_y if i < 3 else top_y
			ClimbProps.ledge_plant(im, x, y, deco, rng, c)


## Midnight Lightning's chalk bolt, drawn on the face beside the bolt hold:
## a fat white zigzag, smudged at the edges where it's been redrawn for
## decades.
static func _lightning_bolt(im: Image, c: Dictionary, state: ClimbState) -> void:
	var top := state.top_row
	# Up and right of the swing, clear of the holds (rows 5 and 6 have none there).
	var o := L.wall_px(top, 6, 4) + Vector2(-2, -2)
	var pts: Array[Vector2] = []
	for v: Vector2 in [Vector2(0, 0), Vector2(-12, 22), Vector2(-2, 20), Vector2(-14, 46), Vector2(6, 16), Vector2(-4, 18), Vector2(8, 0)]:
		pts.append(o + v * 0.8)
	var chalk: Color = c.chalk
	var smudge := chalk.lerp(tone(c, 3.0), 0.5)
	for i in pts.size() - 1:
		P.line(im, pts[i] + Vector2(1, 1), pts[i + 1] + Vector2(1, 1), smudge, 3)
	for i in pts.size() - 1:
		P.line(im, pts[i], pts[i + 1], chalk, 2)
	P.line(im, pts[pts.size() - 1], pts[0], chalk, 2)


## Two planes meeting in an inside corner: lit on the left, shaded on the right,
## a dark crack down the seam.
static func _corner(im: Image, c: Dictionary, rng: RandomNumberGenerator, state: ClimbState) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var seam_x := int(L.GRID_X + 2.5 * L.COL_W)
	for yy in h:
		for xx in range(0, w - 28):
			if xx > seam_x and P.dither(xx, yy, 0.55):
				var col := im.get_pixel(xx, yy)
				im.set_pixel(xx, yy, col.darkened(0.2))
			elif xx <= seam_x and xx > seam_x - 40 and P.dither(xx, yy, 0.3):
				var col2 := im.get_pixel(xx, yy)
				im.set_pixel(xx, yy, col2.lightened(0.12))
	P.rect(im, seam_x - 1, 0, 4, h, c.seam)
	P.rect(im, seam_x - 2, 0, 1, h, tone(c, 3.8))
	P.rect(im, seam_x + 3, 0, 1, h, c.deep)


## Big flakes standing off the face: a tapered lit plate with a dark gap
## behind it, leaning a little.
static func _flakes(im: Image, c: Dictionary, rng: RandomNumberGenerator, state: ClimbState) -> void:
	var top := state.top_row
	for r in range(1, top, 3):
		var cols: Array = state.holds.get(r, {}).keys()
		if cols.is_empty():
			continue
		var cc: int = cols[0]
		var p := L.wall_px(top, r, cc)
		_flake_shape(im, c, int(p.x) - 6, int(p.y) + 26, rng.randi_range(56, 92), rng.randi_range(8, 13), rng.randf_range(-0.12, 0.12))


## A flake: a plate of granite peeling off the face. Only its free edge is
## drawn hard (a lit rim, the dark gap behind, and a shadow thrown onto the
## face beyond); the attached side fades into the face, the plate itself a
## shade lighter where it stands proud.
static func _flake_shape(im: Image, c: Dictionary, x: int, bottom_y: int, height: int, max_w: int, lean: float) -> void:
	var w_main := maxi(int(max_w * 0.8), 5)
	for k in height:
		var t := float(k) / height
		# Rounded body, pointed ends.
		var taper := sqrt(maxf(sin(t * PI), 0.0))
		var half := maxi(int(w_main * taper), 1)
		var cx := x + int(lean * (height - k))
		var y := bottom_y - k
		if y < 0 or y >= im.get_height():
			continue
		# the plate, lightening toward its free edge
		for s in half:
			var f := float(s) / half
			if f > 0.25 or P.dither(cx + s, y, f * 4.0):
				ClimbGranite.lighten(im, cx + s, y, 0.05 + 0.12 * f)
		var e := cx + half
		P.px(im, e, y, tone(c, 4.3))
		P.px(im, e + 1, y, (c.seam as Color).lerp(c.deep, 0.2))
		P.px(im, e + 2, y, c.deep)
		# its shadow, widest at the middle of the flake
		var sh := int(1 + 3.0 * taper)
		for s in sh:
			ClimbGranite.darken(im, e + 3 + s, y, 0.3 * (1.0 - float(s) / (sh + 1)))
	var tx := x + int(lean * height)
	P.px(im, tx, bottom_y - height, tone(c, 3.9))


## The dike: a ribbon of different rock snaking up the face, following the
## line the holds make, drawn as a smooth curve with ragged, lit edges.
static func _dike(im: Image, c: Dictionary, rng: RandomNumberGenerator, state: ClimbState) -> void:
	var top := state.top_row
	var xs := PackedFloat32Array()
	var ys := PackedFloat32Array()
	var p0 := L.wall_px(top, 0, 2)
	xs.append(p0.x)
	ys.append(p0.y + 70)
	for r in range(1, top):
		for cc: int in state.holds[r].keys():
			if state.holds[r][cc].get("dike", false):
				var p := L.wall_px(top, r, cc)
				xs.append(p.x)
				ys.append(p.y)
				break
	var pt := L.wall_px(top, top, 2)
	xs.append(pt.x)
	ys.append(pt.y - 100)
	var dark: Color = c.deep.lerp(c.shade, 0.45)
	var mid := tone(c, 1.2)
	var lit := tone(c, 2.6)
	var y_start := int(ys[ys.size() - 1])
	var y_end := int(ys[0])
	for y in range(y_start, y_end):
		# Find the segment this y falls in and ease between its points.
		var seg := 0
		for i in range(ys.size() - 1):
			if y <= ys[i] and y >= ys[i + 1]:
				seg = i
				break
		var t := inverse_lerp(ys[seg], ys[seg + 1], float(y))
		t = t * t * (3.0 - 2.0 * t)
		var x := lerpf(xs[seg], xs[seg + 1], t) + sin(y * 0.05) * 2.0
		var wobble := int(P.noise(y / 3, 0, 4) * 3.0)
		var half := 5 + wobble
		# A raised ribbon: its sunlit left flank, a rough top, the right
		# flank in shade and a shadow thrown onto the slab beside it.
		P.rect(im, int(x) - half - 1, y, half * 2 + 3, 1, mid)
		P.rect(im, int(x) - half + 2, y, half * 2 - 3, 1, dark.lerp(mid, 0.5 + P.noise(int(x), y, 5) * 0.4))
		P.rect(im, int(x) - half - 1, y, 3, 1, tone(c, 4.4))
		P.px(im, int(x) - half - 2, y, tone(c, 3.6))
		P.rect(im, int(x) + half - 1, y, 2, 1, c.deep)
		P.px(im, int(x) + half + 1, y, c.seam)
		for k in 4:
			ClimbGranite.darken(im, int(x) + half + 2 + k, y, 0.26 - k * 0.06)
		if P.noise(int(x), y, 8) < 0.12:
			P.px(im, int(x) + int(P.noise(y, 3, 8) * 6.0) - 3, y, mid)


## Round granite knobs of feldspar standing out of the face, in loose
## clusters (decoration; the holds are drawn as bigger knobs on top).
static func _knobs(im: Image, c: Dictionary, rng: RandomNumberGenerator) -> void:
	var w := im.get_width()
	var h := im.get_height()
	for k in w * h / 5200:
		var cx := rng.randi_range(8, w - 40)
		var cy := rng.randi_range(8, h - 8)
		for i in rng.randi_range(2, 5):
			var x := cx + rng.randi_range(-12, 12)
			var y := cy + rng.randi_range(-9, 9)
			var r := rng.randi_range(3, 6)
			# its shadow falls down and to the right of it
			for s in range(1, r + 2):
				P.ellipse(im, x + 1 + s * 0.6, y + 1 + s * 0.8, r, r * 0.7, (c.shade as Color).lerp(c.deep, 0.5 - s * 0.06))
			P.ellipse(im, x + 1, y + 1, r + 1, r * 0.7 + 1, c.seam)
			P.shaded_ellipse(im, x, y, r, r * 0.75, tone(c, 2.9), tone(c, 4.3), tone(c, 1.5))
			P.px(im, x - r / 2, y - r / 3, tone(c, 4.8))
	# Salt-and-pepper crystals of the coarse porphyritic granite.
	for i in w * h / 55:
		var p := Vector2i(rng.randi_range(0, w - 1), rng.randi_range(0, h - 1))
		var col := im.get_pixelv(p)
		im.set_pixelv(p, col.lightened(0.22) if rng.randf() < 0.5 else col.darkened(0.28))


# ---------------------------------------------------------------- chimney

## Two walls close together, a dark slot between them, daylight at the top.
static func _chimney(im: Image, c: Dictionary, rng: RandomNumberGenerator, deco: Array, state: ClimbState) -> Dictionary:
	var w := im.get_width()
	var h := im.get_height()
	var left := int(L.CHIMNEY_X) - L.CHIMNEY_HALF
	var right := int(L.CHIMNEY_X) + L.CHIMNEY_HALF
	# Both walls are ordinary granite; the right-hand one is in shadow.
	_face(im, c, rng, "crack", deco, state, "dark")
	for yy in h:
		for xx in range(right, w):
			# in shade, deepest against the slot and easing off across it
			im.set_pixel(xx, yy, im.get_pixel(xx, yy).darkened(0.12 + 0.14 * clampf(1.0 - (xx - right) / 60.0, 0.0, 1.0)))
	# The slot: dark rock receding, with a pale seam of light far above.
	for yy in h:
		for xx in range(left, right):
			var depth := 1.0 - absf((xx - (left + right) * 0.5) / ((right - left) * 0.5))
			# Darkest against the walls, where neither sees the sky; the
			# back of the slot catches a little light from far above.
			var t := depth * 0.8 + P.smooth_noise(xx * 0.2, yy * 0.05, 2) * 0.5 - 0.15
			im.set_pixel(xx, yy, (c.seam as Color).lerp(c.deep, clampf(t + 0.6, 0.0, 1.0)) if t < 0.4 else tone(c, clampf(t - 0.4, 0.0, 1.6)))
	# The lips of each wall, lit on the left wall's edge, and a shadow cast
	# into the slot.
	P.rect(im, left - 3, 0, 3, h, tone(c, 3.9))
	P.rect(im, left, 0, 2, h, c.seam)
	P.rect(im, left + 2, 0, 3, h, Color(0.082, 0.078, 0.11, 0.25))
	P.rect(im, right - 2, 0, 2, h, c.seam)
	P.rect(im, right, 0, 1, h, c.seam)
	P.rect(im, right + 1, 0, 1, h, tone(c, 2.4))
	_stains(im, c, rng, deco)
	var edge := _ragged_edge(im, c, rng, false)
	return {"edge": edge, "gap": Rect2i(left, 0, right - left, h)}


## Snow and ice, lit like the rock: broad sastrugi and sun cups for snow,
## bubbled blue ice with white fractures, crevasses with snow bridges.
static func _glacier(im: Image, c: Dictionary, rng: RandomNumberGenerator, style: String, deco: Array, state: ClimbState) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var snow := style == "snow"
	var relief := _relief(w, h, rng.randi(), true)
	var lut := _packed_tones(c)
	var out := PackedByteArray()
	out.resize(w * h * 4)
	# Per-input terms worked out once, as in _face().
	var light := _scaled_diffs(0.7)
	var height := PackedFloat64Array()
	height.resize(256)
	for v in 256:
		height[v] = (v / 255.0 - 0.5) * 0.7
	var across := PackedFloat64Array()
	across.resize(w)
	for x in w:
		across[x] = (float(x) / w - 0.5) * 0.5
	var bayer := _bayer_terms(0.14)
	var base := 2.1 if snow else 1.7
	var band_k := 0.8 if snow else 0.35
	var light_k := 1.0 if snow else 1.2
	for y in h:
		var brow := (y & 3) << 2
		for x in w:
			var i := y * w + x
			var here := relief[i]
			var xl := relief[i - 3] if x > 2 else here
			var xr := relief[i + 3] if x < w - 3 else here
			var yu := relief[i - 3 * w] if y > 2 else here
			var yd := relief[i + 3 * w] if y < h - 3 else here
			var s_light := (light[xl - xr + 255] + light[yu - yd + 255]) / 255.0 * 4.0
			# Broad blue-white bands across the face, so it reads as layered snow
			# and ice rather than a white sheet.
			var band := sin(y * 0.05 + sin(x * 0.018 + y * 0.004) * 1.6) * band_k
			var t := base + band + s_light * light_k + height[here] + across[x]
			out.encode_u32(i * 4, lut[clampi(roundi((t + bayer[brow | (x & 3)]) * 3.0) * 4 / 3, 0, 19)])
	im.set_data(w, h, false, Image.FORMAT_RGBA8, out)
	if not snow:
		# White fractures through the ice, and trapped air bubbles.
		for i in h / 24:
			var x := float(rng.randi_range(8, w - 50))
			var y := rng.randi_range(0, h)
			for k in rng.randi_range(14, 44):
				x += rng.randf_range(-1.4, 1.8)
				y += rng.randi_range(0, 1) - (1 if rng.randf() < 0.2 else 0)
				P.px(im, int(x), y, tone(c, 4.6))
				if k % 4 == 0:
					P.px(im, int(x) + 1, y + 1, tone(c, 1.0))
		for i in w * h / 4200:
			var p := Vector2i(rng.randi_range(2, w - 32), rng.randi_range(2, h - 2))
			P.ellipse(im, p.x, p.y, 1.5, 1.0, tone(c, 4.4))
	else:
		# Sun cups and wind ridges.
		for i in w * h / 900:
			var x := rng.randi_range(4, w - 30)
			var y := rng.randi_range(4, h - 4)
			var r := rng.randi_range(3, 6)
			P.ellipse(im, x, y, r, r * 0.5, tone(c, 2.8))
			P.hline(im, x - r + 1, y - 1, r * 2 - 2, tone(c, 2.3))
			P.hline(im, x - r + 1, y + 1, r * 2 - 2, tone(c, 4.4))
		for i in h / 36:
			var y := rng.randi_range(0, h - 4)
			var x0 := rng.randi_range(0, w - 90)
			for k in rng.randi_range(30, 90):
				P.px(im, x0 + k, y + int(sin(k * 0.12 + i) * 2.0), tone(c, 4.4))
	# A few crevasse lines: thin blue cracks wandering across the face.
	for i in maxi(h / 240, 2):
		var x := rng.randi_range(0, w - 120)
		var y := rng.randi_range(8, h - 8)
		var phase := rng.randf_range(0.0, 6.0)
		for k in rng.randi_range(60, 150):
			var yy := y + int(sin(k * 0.05 + phase) * 3.0 + k * 0.04)
			P.px(im, x + k, yy, tone(c, 0.9))
			P.px(im, x + k, yy + 1, tone(c, 4.2))
			if k % 7 == 0:
				P.px(im, x + k, yy - 1, tone(c, 1.6))
	if "moraine" in deco:
		# Rubble from the rock above, in drifts at the foot of the snow, with a
		# lit top to each stone.
		var rock := Color("6a6a70").lerp(c.tint, 0.2)
		for i in w * 150 / 1100:
			var x := rng.randi_range(4, w - 30)
			var y := rng.randi_range(h - 150, h - 4)
			var sw := rng.randi_range(2, 5)
			var sh := rng.randi_range(2, 3)
			P.rect(im, x, y, sw, sh, rock)
			P.rect(im, x, y, sw, 1, rock.lightened(0.3))
			P.rect(im, x, y + sh, sw, 1, rock.darkened(0.3))
	if "crevasse" in deco:
		var top := state.top_row
		for r in range(1, top):
			if r % 3 == 0:
				var p := L.wall_px(top, r, 2)
				var gx := int(p.x) - 86
				var gy := int(p.y) - 5
				# A curved slot, blue in the depths, with a lit upper lip.
				for k in 172:
					var arc := int(sin(k * 0.027 + r) * 3.0)
					var depth_t := sin(float(k) / 172.0 * PI)
					var hh := 3 + int(depth_t * 6.0)
					P.rect(im, gx + k, gy + arc - 1, 1, hh + 2, c.seam)
					P.rect(im, gx + k, gy + arc, 1, hh, tone(c, 0.3 + depth_t * 0.6))
					P.px(im, gx + k, gy + arc - 2, tone(c, 4.6))
					if k % 5 == 0:
						P.px(im, gx + k, gy + arc + hh, tone(c, 3.6))
				# The snow bridge carrying the line across.
				var bx := int(L.wall_px(top, r, state.holds[r].keys()[0]).x) - 12
				P.rect(im, bx, gy - 3, 24, 13, tone(c, 3.8))
				P.rect(im, bx, gy - 3, 24, 2, tone(c, 4.8))
				P.rect(im, bx, gy + 8, 24, 2, tone(c, 2.8))
				P.rect(im, bx - 1, gy - 3, 1, 13, c.seam)
				P.rect(im, bx + 24, gy - 3, 1, 13, c.seam)


# ---------------------------------------------------------------- roof

## A roof pitch, side-on: the cliff on the left, a ceiling jutting out to the
## right with its crack, the lip, a ledge above it, and the belay ledge under
## the start. Returns {"image", "lip_x", ...}.
static func paint_roof(state: ClimbState, rock_key: String, pal: Dictionary, seed_value: int) -> Dictionary:
	var top := state.top_row
	var w := L.roof_width(top)
	var h := int(L.SCREEN.y)
	var c := colors(rock_key, pal)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var im := P.make(w, h)
	var relief := _relief(w, h, rng.randi(), false)
	var wall_x := int(L.roof_px(top, 0, 2).x) - 26
	var lip_x := int(L.roof_px(top, top - 1, 2).x) + 14
	var shelf_top := int(L.ROOF_Y - L.ROOF_TOP_LIFT) - 2
	var lut := _packed_tones(c)
	var bayer := _bayer_terms(0.16)
	var light_x := _scaled_diffs(0.6 / 255.0 * 4.0 * 1.2)
	var light_y := _scaled_diffs(0.7 / 255.0 * 4.0 * 1.2)
	var height := PackedFloat64Array()
	height.resize(256)
	for v in 256:
		height[v] = 1.9 + (v / 255.0 - 0.5) * 1.0
	var under_x := PackedInt32Array()
	under_x.resize(w)
	for x in w:
		under_x[x] = int(L.ROOF_Y + 14 + sin(x * 0.07) * 2.0 + P.noise(x / 3, 0, 2) * 3.0)
	var band_rows := ceili(h / float(BANDS))
	var px_parts := []
	var mask_parts := []
	px_parts.resize(BANDS)
	mask_parts.resize(BANDS)
	var stride3 := 3 * w
	var wm3 := w - 3
	var hm3 := h - 3
	var lip_end := mini(lip_x + 120, w)
	var task := WorkerThreadPool.add_group_task(func(b: int) -> void:
		var y0 := mini(b * band_rows, h)
		var y1 := mini((b + 1) * band_rows, h)
		var count := maxi(y1 - y0, 0) * w
		var rows := PackedInt32Array()
		rows.resize(count)
		var mrows := PackedByteArray()
		mrows.resize(count)
		for y in range(y0, y1):
			var row := y * w
			var out_row := (y - y0) * w
			var brow := (y & 3) << 2
			var up := y > 2
			var down := y < hm3
			for x in lip_end:
				var under := under_x[x]
				var inside := false
				var depth_under := 0
				if x < wall_x:
					inside = true
				elif x < lip_x:
					inside = y < under
					depth_under = under - y
				else:
					# Beyond the lip: a shelf, thinner, stepped up.
					inside = y >= shelf_top and y < under - 22 + (x - lip_x) / 4
				if not inside:
					continue
				var i := row + x
				var oi := out_row + x
				mrows[oi] = 1
				var here := relief[i]
				var xl := relief[i - 3] if x > 2 else here
				var xr := relief[i + 3] if x < wm3 else here
				var yu := relief[i - stride3] if up else here
				var yd := relief[i + stride3] if down else here
				var t := height[here] + light_x[xl - xr + 255] + light_y[yu - yd + 255]
				# The underside of a roof sits in shade.
				if x >= wall_x and x < lip_x and depth_under < 22:
					t -= (22 - depth_under) * 0.045
				rows[oi] = lut[clampi(roundi((t + bayer[brow | (x & 3)]) * 3.0) * 4 / 3, 0, 19)]
		px_parts[b] = rows
		mask_parts[b] = mrows, BANDS)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var out := PackedInt32Array()
	var mask := PackedByteArray()
	for b in BANDS:
		out.append_array(px_parts[b])
		mask.append_array(mask_parts[b])
	im.set_data(w, h, false, Image.FORMAT_RGBA8, out.to_byte_array())
	# The edge of the rock: a dark outline, and a lit rim on the lip and shelf.
	for x in range(wall_x, w):
		var under := under_x[x]
		if x < lip_x:
			P.rect(im, x, under, 1, 1, c.seam)
			P.px(im, x, under - 1, c.deep)
		elif x < lip_x + 120:
			var sh_under := under - 22 + (x - lip_x) / 4
			P.px(im, x, sh_under, c.seam)
			P.px(im, x, shelf_top, tone(c, 4.0))
			P.px(im, x, shelf_top + 1, tone(c, 3.4))
			P.px(im, x, shelf_top - 1, c.seam)
	# The cliff face on the left: lit edge, and the ledge you belay from.
	P.rect(im, wall_x - 2, 0, 2, h, c.seam)
	P.rect(im, wall_x - 4, 0, 2, h, tone(c, 3.8))
	_stains(im, c, rng, ["streaks"])
	_lichen(im, c, rng, ["lichen"], h)
	# Stains and lichen only belong on rock.
	var pixels := im.get_data().to_int32_array()
	for i in w * h:
		if mask[i] == 0:
			pixels[i] = 0
	im.set_data(w, h, false, Image.FORMAT_RGBA8, pixels.to_byte_array())
	var ledge_y := int(L.ROOF_Y) + 62
	_ledge(im, c, rng, ledge_y, wall_x + 74, false, "crack")
	# The crack along the ceiling: a dark slit with a lit lip below.
	var x0 := int(L.roof_px(top, 0, 2).x)
	var x1 := int(L.roof_px(top, top - 1, 2).x)
	for x in range(x0, x1 + 8):
		var yy := int(L.ROOF_Y) + int(sin(x * 0.11) * 1.0)
		P.px(im, x, yy - 2, c.seam)
		P.px(im, x, yy - 1, c.deep)
		P.px(im, x, yy, c.deep)
		P.px(im, x, yy + 1, tone(c, 3.7))
		P.px(im, x, yy + 2, c.seam if x % 3 == 0 else tone(c, 1.5))
	# Holds along it, and chalk where the crux is.
	for r in range(1, top):
		for col: int in state.holds.get(r, {}):
			var p := Vector2i(L.roof_px(top, r, col))
			var hold: Dictionary = state.holds[r][col]
			P.rect(im, p.x - 3, p.y + 4, 7, 2, tone(c, 3.4))
			P.rect(im, p.x - 3, p.y + 6, 7, 1, c.deep)
			if hold.get("crux", false):
				for i in 5:
					P.px(im, p.x + rng.randi_range(-4, 4), p.y + rng.randi_range(2, 8), c.chalk)
	return {"image": im, "lip_x": lip_x, "ledge_y": ledge_y + 1, "wall_x": wall_x, "shelf_top": shelf_top, "ramp": c.ramp}


# ---------------------------------------------------------------- holds

static func _paint_holds(im: Image, c: Dictionary, rng: RandomNumberGenerator, state: ClimbState, style: String, edge: PackedInt32Array) -> void:
	var top := state.top_row
	var w := im.get_width()
	# Belay ledges at the bottom and the top of the pitch.
	for r in [0, top]:
		var p := L.wall_px(top, r, 0)
		var y := int(p.y) + 7
		var e := w
		if y >= 0 and y < edge.size():
			e = edge[y] + 4
		_ledge(im, c, rng, y, e, r == top and not state.route.boulder, style)
	if style == "chimney":
		# Footholds on alternating walls, one per row, and the odd chockstone.
		var lx := int(L.CHIMNEY_X) - L.CHIMNEY_HALF
		var rx := int(L.CHIMNEY_X) + L.CHIMNEY_HALF
		for r in range(1, top):
			var y := int(L.wall_px(top, r, 0).y)
			if r % 2 == 0:
				P.rect(im, lx, y, 6, 2, tone(c, 3.6))
				P.rect(im, lx, y + 2, 6, 1, c.deep)
			else:
				P.rect(im, rx - 5, y, 6, 2, tone(c, 3.0))
				P.rect(im, rx - 5, y + 2, 6, 1, c.deep)
			if state.holds[r].values().any(func(hd): return hd.get("crux", false)):
				for i in 6:
					P.px(im, int(L.CHIMNEY_X) + rng.randi_range(-10, 10), y + rng.randi_range(-4, 4), c.chalk)
		return
	var base := 2 + int(state.spec.diff) + 1
	for r in range(1, top):
		for col: int in state.holds.get(r, {}):
			var hold: Dictionary = state.holds[r][col]
			var p := Vector2i(L.wall_px(top, r, col))
			_hold(im, c, rng, p, hold, base, style)
	# Cracks join up where two crack holds are within reach.
	if style != "snow" and style != "ice":
		for r in range(1, top - 1):
			for col: int in state.holds.get(r, {}):
				if not state.holds[r][col].crack:
					continue
				for dx in [-1, 0, 1]:
					if state.holds.get(r + 1, {}).get(col + dx, {}).get("crack", false):
						var a := L.wall_px(top, r, col)
						var b := L.wall_px(top, r + 1, col + dx)
						_crack_line(im, c, a + Vector2(3, -9), b + Vector2(3, 9))
						break


## A crack running from [param a] to [param b]: meandering, swelling into
## pods and pinching at constrictions. Sun-side lip lit, a deep (not black)
## inside with a darker core, the far wall in shade, light bouncing off its
## rim, and the face around it a touch darker where it turns in.
static func _crack_line(im: Image, c: Dictionary, a: Vector2, b: Vector2) -> void:
	var steps := int(a.distance_to(b)) + 1
	var w := im.get_width()
	var core: Color = (c.seam as Color).darkened(0.15)
	for k in steps:
		var t := float(k) / steps
		var p := a.lerp(b, t)
		var x := int(p.x + sin(p.y * 0.21) * 1.0 + sin(p.y * 0.047) * 1.5)
		var y := int(p.y)
		if y < 0 or y >= im.get_height() or x < 2 or x > w - 6:
			continue
		var pod := 0.5 + 0.5 * sin(p.y * 0.13 + a.x)
		var wide := 1 + int(sin(t * PI) * (0.8 + pod * 1.4))
		ClimbGranite.darken(im, x - 3, y, 0.05)
		P.px(im, x - 2, y, im.get_pixel(x - 2, y).lightened(0.1))
		P.px(im, x - 1, y, tone(c, 4.4))
		P.rect(im, x, y, wide, 1, (c.deep as Color).lerp(c.seam, 0.4))
		P.px(im, x + wide / 2, y, core)
		P.px(im, x + wide, y, tone(c, 1.0))
		P.px(im, x + wide + 1, y, tone(c, 2.2))
		ClimbGranite.darken(im, x + wide + 2, y, 0.08)


## A belay ledge: a rough shelf with a lit, uneven top, a chipped front, a dark
## underside, rubble and a tuft or two, and its shadow on the wall below. It
## is a real ledge, not a rule across the wall: a main shelf under the belay
## and the line, broken off short of the wall's edge, and a stub or two of
## the same break further along. At the top it carries the anchor.
static func _ledge(im: Image, c: Dictionary, rng: RandomNumberGenerator, y: int, e: int, is_top: bool, style: String) -> void:
	# A shelf of the same stone: its top a step lighter than the face, its
	# front a step darker (not a pale beam standing off the wall).
	var top_col := tone(c, 3.0)
	var face := tone(c, 1.55)
	var low := tone(c, 1.0)
	if style == "snow" or style == "ice":
		top_col = tone(c, 4.5)
		face = tone(c, 3.2)
		low = tone(c, 2.2)
	# The main shelf runs under the belayer, the anchor and the whole line;
	# the stubs keep the break going toward the edges.
	var right := mini(e - 12, int(L.GRID_X + 5 * L.COL_W) + 8 + rng.randi_range(0, 40))
	var spans: Array[Vector2i] = [Vector2i(int(L.GRID_X) - 30 - rng.randi_range(0, 70), right)]
	var stub_r := spans[0].x - rng.randi_range(6, 20)
	var stub_l := maxi(stub_r - rng.randi_range(12, 50), 2)
	if stub_r - stub_l >= 12 and rng.randf() < 0.75:
		spans.append(Vector2i(stub_l, stub_r))
	var far_l := right + rng.randi_range(10, 18)
	var far_r := mini(far_l + rng.randi_range(14, 34), e - 10)
	if far_r - far_l >= 12:
		spans.append(Vector2i(far_l, far_r))
	for span: Vector2i in spans:
		_ledge_span(im, c, span.x, span.y, y, top_col, face, low)
	for i in 5:
		var x := rng.randi_range(spans[0].x + 4, maxi(spans[0].y - 10, spans[0].x + 6))
		P.rect(im, x, y - 2, rng.randi_range(2, 3), 2, tone(c, 2.6))
		P.px(im, x, y - 2, tone(c, 3.6))
	if is_top:
		# Anchor bolts with a shiny chain.
		for i in 2:
			var bx := int(L.GRID_X + 1.6 * L.COL_W) + i * 26
			P.rect(im, bx, y - 3, 3, 3, Color("bdb8ae"))
			P.px(im, bx, y - 3, Color("f5eee0"))
			P.px(im, bx + 1, y - 1, Color("47464d"))


## One piece of ledge from [param x0] to [param x1]: it thins and its lip
## rolls down toward both ends, where it breaks off into the face.
static func _ledge_span(im: Image, c: Dictionary, x0: int, x1: int, y: int, top_col: Color, face: Color, low: Color) -> void:
	var w := float(maxi(x1 - x0, 1))
	for x in range(maxi(x0, 0), mini(x1, im.get_width())):
		var end_t := minf(float(x - x0), float(x1 - x)) / minf(14.0, w * 0.5)
		var taper := clampf(end_t, 0.0, 1.0)
		taper = taper * taper * (3.0 - 2.0 * taper)
		# The shelf wanders up and down along its length, and is deeper in
		# some places than others, as a real break in the rock is.
		# ...and steps a few pixels up or down every so often.
		# (Not where the belayer stands or you top out.)
		var stepped := int(P.noise(x / 90, 5, y) * 7.0) - 3
		if x > int(L.GRID_X) - 40 and x < int(L.GRID_X + 5 * L.COL_W):
			stepped = 0
		var jy := int(P.smooth_noise(x * 0.09, 1.0, 6) * 3.0 + P.smooth_noise(x * 0.022, float(y % 17), 3) * 4.0 - 2.0) + stepped + int((1.0 - taper) * 3.0)
		var thick := maxi(int((4 + int(P.smooth_noise(x * 0.05, 4.0, 7) * 6.0)) * (0.35 + 0.65 * taper)), 2)
		P.px(im, x, y + jy - 1, c.seam)
		P.px(im, x, y + jy, top_col)
		P.px(im, x, y + jy + 1, top_col.darkened(0.08))
		P.rect(im, x, y + jy + 2, 1, maxi(thick - 2, 0), face)
		P.px(im, x, y + jy + 2, tone(c, 2.4))
		# grit and dirt lying on the shelf
		if P.noise(x, 8, 4) < 0.18:
			P.px(im, x, y + jy - 1, tone(c, 1.9))
		P.px(im, x, y + jy + thick, low)
		P.px(im, x, y + jy + thick + 1, c.deep)
		if P.noise(x, 3, 9) < 0.06:
			P.px(im, x, y + jy + 3, c.seam)
	# The break's ends: a dark notch where the shelf meets the face.
	for x in [x0, x1 - 1]:
		if x >= 0 and x < im.get_width():
			P.rect(im, x, y + 1, 1, 4, c.seam)
	# Its shadow on the wall below, deeper where the ledge is.
	ClimbGranite.shadow_below(im, x0 + 2, x1 - 2, y + 7, 15.0, y + x0)


static func _hold(im: Image, c: Dictionary, rng: RandomNumberGenerator, p: Vector2i, hold: Dictionary, base: int, style: String) -> void:
	var cost: int = hold.cost
	var hard: bool = hold.get("hard", false)
	# Jugs are drawn big and crimps small, so you can read the line from below.
	var easy: bool = hold.get("grip", "") == "jug" if hold.has("grip") else cost <= base
	if style == "snow" or style == "ice":
		# A kicked step in the snow, or a chipped hold in the ice.
		var col := tone(c, 1.6)
		P.rect(im, p.x - 4, p.y - 1, 9, 3, col)
		P.rect(im, p.x - 4, p.y - 1, 9, 1, c.deep)
		P.rect(im, p.x - 3, p.y + 2, 7, 1, tone(c, 4.4))
		if style == "ice":
			P.px(im, p.x - 2, p.y, tone(c, 4.8))
			P.px(im, p.x + 2, p.y + 1, tone(c, 4.8))
		return
	if hold.crack:
		_crack_line(im, c, Vector2(p.x + 3, p.y - 12), Vector2(p.x + 3, p.y + 12))
	var chalk: Color = c.chalk
	match style:
		"knobs":
			var r := 3 if easy else 2
			P.ellipse(im, p.x, p.y + 1, r + 1, r * 0.8 + 1, c.seam)
			P.shaded_ellipse(im, p.x, p.y, r + 0.5, r * 0.8 + 0.5, tone(c, 3.0), tone(c, 4.2), tone(c, 1.8))
			P.px(im, p.x - 1, p.y - 1, chalk)
		"slab", "dike":
			# Smear marks: a lit edge with its shadow under it, and a chalky
			# smudge over it where hands have been, big enough to read at a
			# glance.
			P.rect(im, p.x - 3, p.y, 7, 1, tone(c, 4.7))
			P.rect(im, p.x - 3, p.y + 1, 7, 1, c.seam)
			P.rect(im, p.x - 2, p.y + 2, 5, 1, c.seam.lerp(tone(c, 2.0), 0.5))
			if not hard:
				P.rect(im, p.x - 2, p.y - 1, 4, 1, chalk)
				P.px(im, p.x + 2, p.y - 1, chalk.darkened(0.1))
				P.px(im, p.x - 1, p.y - 2, chalk.darkened(0.15))
			if easy:
				P.rect(im, p.x - 4, p.y, 9, 1, tone(c, 4.2))
				P.px(im, p.x - 4, p.y + 1, c.seam)
				P.px(im, p.x + 4, p.y + 1, c.seam)
		_:
			if easy:
				P.rect(im, p.x - 3, p.y - 1, 6, 3, tone(c, 3.8))
				P.rect(im, p.x - 2, p.y - 2, 4, 1, chalk)
				P.rect(im, p.x - 3, p.y - 1, 6, 1, tone(c, 4.6))
				P.rect(im, p.x - 3, p.y + 2, 6, 1, c.seam)
			elif hard:
				P.rect(im, p.x - 1, p.y - 1, 3, 2, tone(c, 3.3))
				P.rect(im, p.x - 1, p.y - 1, 3, 1, tone(c, 4.3))
				P.rect(im, p.x - 1, p.y + 1, 3, 1, c.seam)
				P.px(im, p.x, p.y - 2, chalk)
			else:
				P.rect(im, p.x - 2, p.y - 1, 5, 2, tone(c, 3.8))
				P.rect(im, p.x - 1, p.y - 2, 3, 1, chalk)
				P.rect(im, p.x - 2, p.y - 1, 5, 1, tone(c, 4.6))
				P.rect(im, p.x - 2, p.y + 1, 5, 1, c.seam)
	if hold.get("rest", false):
		# A good stance: a flat shelf you can stand on.
		P.rect(im, p.x - 10, p.y + 4, 21, 2, tone(c, 3.8))
		P.rect(im, p.x - 10, p.y + 6, 21, 2, c.seam)
	if hold.get("fixed", false):
		P.rect(im, p.x - 9, p.y - 3, 2, 8, Color("d8a63b"))
		P.rect(im, p.x - 9, p.y - 3, 1, 8, Color("f1cf6a"))
	if hold.get("crux", false):
		# A chalky scar where everybody pulls.
		for i in 6:
			P.px(im, p.x + rng.randi_range(-4, 4), p.y + rng.randi_range(-3, 3), chalk)
