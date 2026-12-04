class_name LookWallPaint
extends RefCounted
## Paints one v2 pitch (a V2Wall) into the pictures the wall shader lights
## (look_wall.gdshader). Painted once per pitch, never per frame; the light,
## the weather and the headlamp are all the shader's.
##
## Three pictures, all over the same patch of rock (the climbable face plus
## LookTuning's margins, so the rock carries on past the line and ends at an
## arete on the right with the valley beyond):
##   height  L8, full density (PX_PER_M): the rock's relief. Big granite
##           forms from stretched noise, joints, cracks as deep as they are
##           wide, and each hold as a real feature: an edge is a lip with a
##           sharp drop on the side you pull from, a jug a deep scoop behind a
##           lip, a sloper a soft bulge, a pocket a hole, a pinch a rib, a horn
##           a knob. The shader lights the slopes, so holds read by their
##           shadows the way real ones do, never by colour.
##   sheets  L8, full width, half the rows: exfoliation plates the shader
##           adds to the height (cell noise; kept apart so it stays crisp).
##   tone    RG8, quarter density: R = how pale the stone is (stains, dikes),
##           G = rock (255) or sky past the arete (0).
##   marks   RGBA8, half density: R = black water streaks, G = lichen,
##           B = chalk on the holds people use, A = wet rock.
## Nothing here draws from the session's random streams: each pitch seeds
## its own generator, so the same wall always paints the same.

const T := preload("res://scripts/climb/v2/look/look_tuning.gd")
const PPM := ClimbV2.PX_PER_M


## Paints [param wall]. Returns {"height", "sheets", "tone", "marks": Image, "rect":
## Rect2 (the wall metres covered, y up: position = lower left), "arete": x of
## the arete in metres}.
static func paint(wall: V2Wall, seed_value := 0) -> Dictionary:
	var rect := area(wall)
	var w := int(ceil(rect.size.x * PPM))
	var h := int(ceil(rect.size.y * PPM))
	var mw := maxi(1, w / 2)
	var mh := maxi(1, h / 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, wall.route_id, wall.pitch, "look"])
	var h_data := _relief_data(w, h, wall, rng)
	var m_data := PackedByteArray()
	m_data.resize(mw * mh * 4)
	var arete := wall.size.x + T.MARGIN_RIGHT
	_joints(h_data, w, h, rect, rng)
	for c in wall.cracks:
		_crack(h_data, w, h, m_data, mw, mh, rect, c)
	for z in wall.zones:
		_zone(h_data, w, h, m_data, mw, mh, rect, z, rng)
	# A belay ledge to stand on at the foot of every pitch after the first.
	if wall.pitch > 0 and str(wall.info.get("belay", "ledge")) != "hanging":
		_ledge(h_data, w, h, rect, wall.start.x - 1.6, wall.start.x + 1.6, wall.start.y - 0.05, 0.3)
	_streaks(m_data, mw, mh, rect, rng)
	_lichen(m_data, mw, mh, rect, wall, rng)
	for hold in wall.holds:
		_hold(h_data, w, h, m_data, mw, mh, rect, hold)
	var height := Image.create_from_data(w, h, false, Image.FORMAT_L8, h_data)
	var marks := Image.create_from_data(mw, mh, false, Image.FORMAT_RGBA8, m_data)
	var tone := _tone(w, h, rect, wall, arete, rng)
	var sheets := _sheets(w, h, wall, rng)
	return {"height": height, "sheets": sheets, "tone": tone, "marks": marks, "rect": rect, "arete": arete}


## The patch of wall metres a pitch's pictures cover (lower left + size).
static func area(wall: V2Wall) -> Rect2:
	var x0 := -T.MARGIN_LEFT
	var y0 := wall.start.y - T.MARGIN_BELOW
	var x1 := wall.size.x + T.MARGIN_RIGHT + 0.8
	var y1 := maxf(wall.size.y, wall.top.y) + T.MARGIN_ABOVE
	return Rect2(x0, y0, x1 - x0, y1 - y0)


## A wall spot as a pixel in a picture of [param rect] at [param density]
## pixels a metre (y down in the picture).
static func to_px(p: Vector2, rect: Rect2, density := PPM) -> Vector2:
	return Vector2(p.x - rect.position.x, rect.end.y - p.y) * density


# ------------------------------------------------------------------ relief

## Granite: broad forms stretched up and down the face (it weathers in
## vertical flutes and sheets), on a smoother base for slabs.
static func _relief_data(w: int, h: int, wall: V2Wall, rng: RandomNumberGenerator) -> PackedByteArray:
	var smooth := wall.style in [&"slab", &"dike", &"snow", &"ice"]
	var forms := FastNoiseLite.new()
	forms.seed = rng.randi()
	forms.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	forms.fractal_type = FastNoiseLite.FRACTAL_FBM
	forms.fractal_octaves = 4
	forms.fractal_gain = 0.5
	forms.frequency = 0.02
	# Half as many columns and a quarter as many rows, scaled before resize
	# (linear scaling commutes with bilinear upsampling and runs 8x faster).
	var sw := maxi(2, w / 2)
	var sh := maxi(2, h / 4)
	var im := forms.get_image(sw, sh, false, false, true)
	if im.get_format() != Image.FORMAT_L8:
		im.convert(Image.FORMAT_L8)
	var data := im.get_data()
	var k := 0.4 if smooth else 0.55
	var lut := PackedByteArray()
	lut.resize(256)
	for i in 256:
		lut[i] = 80 + int(i * k)
	for i in data.size():
		data[i] = lut[data[i]]
	var scaled := Image.create_from_data(sw, sh, false, Image.FORMAT_L8, data)
	scaled.resize(w, h, Image.INTERPOLATE_BILINEAR)
	return scaled.get_data()


## Sheets and facets: flat plates with steps between them, the way granite
## exfoliates (the steps catch the light or throw a shadow). Half width,
## quarter rows (stretched up the face, matching the same plate scale via
## doubled frequency); the shader samples it linearly and adds it to height.
static func _sheets(w: int, h: int, wall: V2Wall, rng: RandomNumberGenerator) -> Image:
	var smooth := wall.style in [&"slab", &"dike", &"snow", &"ice"]
	var cells := FastNoiseLite.new()
	cells.seed = rng.randi()
	cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	cells.frequency = (0.011 if smooth else 0.015) * 2.0
	cells.fractal_type = FastNoiseLite.FRACTAL_NONE
	cells.domain_warp_enabled = true
	cells.domain_warp_amplitude = 11.0
	cells.domain_warp_frequency = 0.024
	var im := cells.get_image(maxi(2, w / 2), maxi(2, h / 4), false, false, true)
	if im.get_format() != Image.FORMAT_L8:
		im.convert(Image.FORMAT_L8)
	return im


## Joints: long thin grooves wandering up the margins and across the face,
## the seams granite breaks along.
static func _joints(h_data: PackedByteArray, w: int, h: int, rect: Rect2, rng: RandomNumberGenerator) -> void:
	var count := 2 + int(rect.size.y / 14.0)
	var d14 := roundi(-0.14 * 255.0)
	var d05 := roundi(-0.05 * 255.0)
	var rx := rect.position.x
	var ry_end := rect.end.y
	var inv_ppm := 1.0 / PPM
	for j in count:
		var x := rng.randf_range(rx + 0.5, rect.end.x - 1.5)
		var y := rng.randf_range(rect.position.y, ry_end - 4.0)
		var length := rng.randf_range(3.0, 12.0)
		var lean := rng.randf_range(-0.25, 0.25)
		# A third of them run across, the way sheets peel.
		var across := rng.randf() < 0.3
		var px_m := x
		var py_m := y
		var walked := 0.0
		while walked < length:
			var dir := Vector2(1.0, lean).normalized() if across else Vector2(lean, 1.0).normalized()
			lean = clampf(lean + rng.randf_range(-0.08, 0.08), -0.4, 0.4)
			var qx := int((px_m - rx) * PPM)
			var qy := int((ry_end - py_m) * PPM)
			if qy >= 0 and qy < h:
				var row := qy * w
				if qx >= 0 and qx < w:
					h_data[row + qx] = clampi(h_data[row + qx] + d14, 0, 255)
				var qx1 := qx + 1
				if qx1 >= 0 and qx1 < w:
					h_data[row + qx1] = clampi(h_data[row + qx1] + d05, 0, 255)
			px_m += dir.x * inv_ppm
			py_m += dir.y * inv_ppm
			walked += inv_ppm


## A crack: a dark core as wide as the crack is (Camalot scale -> pixels),
## lips either side, narrower just under each constriction, soft and wide
## where it flares. Damp below, so a faint dark streak runs down from it.
static func _crack(h_data: PackedByteArray, w: int, h: int, m_data: PackedByteArray, mw: int, mh: int, rect: Rect2, c: V2Crack) -> void:
	if c.points.size() < 2:
		return
	var pinch := {}
	for i in c.constrictions:
		pinch[i] = true
	var half_ppm := PPM * 0.5
	var rx := rect.position.x
	var ry_end := rect.end.y
	var lip_pos := roundi(0.07 * 255.0)
	var lip_neg := roundi(0.03 * 255.0)
	var damp_add := roundi(0.18 * 255.0)
	for i in c.points.size() - 1:
		var a := c.points[i]
		var b := c.points[i + 1]
		var qa := to_px(a, rect)
		var qb := to_px(b, rect)
		var seg_px := qb - qa
		var seg_len := seg_px.length()
		var tang := seg_px / seg_len if seg_len > 0.01 else Vector2(0, -1)
		var perp := Vector2(-tang.y, tang.x)
		if perp.x < -0.01 or (absf(perp.x) <= 0.01 and perp.y < 0.0):
			perp = -perp
		var steps := maxi(1, int(ceil(seg_len * 1.25)))
		var inv_steps := 1.0 / float(steps)
		var w0: float = c.widths[i]
		var w1: float = c.widths[mini(i + 1, c.widths.size() - 1)]
		var has_pinch: bool = pinch.has(i + 1)
		var flare_px := c.flare * 3.0
		var inv_flare := 1.0 / maxf(flare_px, 0.01)
		var step_px := 1.0 if (absf(perp.x) > 0.98 or absf(perp.y) > 0.98) else 0.7
		for s in steps + 1:
			var f := float(s) * inv_steps
			var width := lerpf(w0, w1, f)
			# The crack narrows just under a constriction (where a nut seats).
			if has_pinch and f > 0.7:
				width *= lerpf(1.0, 0.55, (f - 0.7) / 0.3)
			var half := (T.CRACK_PX_MIN + maxf(width, 0.0) * T.CRACK_PX_PER) * 0.5
			var q := qa.lerp(qb, f)
			# Real cracks wander a pixel or so either way perpendicular to the seam.
			var phase := q.y * 0.11 + q.x * 0.07
			var wander := sin(phase + i) * 0.8 + sin(phase * 3.36) * 0.5
			var center := q + perp * wander
			var reach := half + flare_px + 2.0
			var n_off := int(ceil(reach / step_px))
			var core_val := clampi(roundi((0.08 + 0.1 * (1.0 - clampf(width / 7.0, 0.0, 1.0))) * 255.0), 0, 255)
			for k in range(-n_off, n_off + 1):
				var signed_d := float(k) * step_px
				var d := absf(signed_d)
				if d > reach + 0.5:
					continue
				var x := roundi(center.x + perp.x * signed_d)
				var y := roundi(center.y + perp.y * signed_d)
				if x < 0 or y < 0 or x >= w or y >= h:
					continue
				var idx := y * w + x
				if d <= half:
					# The deep inside: darker the wider it is.
					if core_val < h_data[idx]:
						h_data[idx] = core_val
				elif d <= half + flare_px:
					var dv := roundi(-0.18 * (1.0 - (d - half) * inv_flare) * 255.0)
					h_data[idx] = clampi(h_data[idx] + dv, 0, 255)
				elif d <= reach:
					# Lips: proud on the sunny side, dipping off on the other.
					h_data[idx] = clampi(h_data[idx] + (lip_pos if signed_d < 0.0 else lip_neg), 0, 255)
			var mx := int((lerpf(a.x, b.x, f) - rx) * half_ppm)
			var my := int((ry_end - lerpf(a.y, b.y, f)) * half_ppm) + 1
			if mx >= 0 and my >= 0 and mx < mw and my < mh:
				var mi := (my * mw + mx) * 4
				m_data[mi] = mini(m_data[mi] + damp_add, 255)


## Zones the rock shows: ledges stand out with a flat top, wet streaks seep
## down from their top edge.
static func _zone(h_data: PackedByteArray, w: int, h: int, m_data: PackedByteArray, mw: int, mh: int, rect: Rect2, z: V2Zone, rng: RandomNumberGenerator) -> void:
	match z.kind:
		&"ledge", &"bivy":
			var y := z.rect.end.y if z.rect.size.y <= 0.4 else z.rect.position.y + (0.3 if z.id == "belay_ledge" else 0.2)
			_ledge(h_data, w, h, rect, z.rect.position.x, z.rect.end.x, y, 0.26)
		&"wet":
			var half_ppm := PPM * 0.5
			var dy_step := 1.0 / half_ppm
			var rx := rect.position.x
			var ry_end := rect.end.y
			var x := z.rect.position.x
			while x < z.rect.end.x:
				var reach := z.rect.size.y * rng.randf_range(0.6, 1.4)
				var wide := rng.randf_range(0.08, 0.3)
				var half_dx := int(wide * half_ppm)
				var qx := int((x - rx) * half_ppm)
				var y := z.rect.end.y
				var y_min := z.rect.end.y - reach
				var inv_reach := 1.0 / reach
				while y > y_min:
					var f := (z.rect.end.y - y) * inv_reach
					var one_m_f := 1.0 - f
					var add_a := roundi(0.5 * one_m_f * 255.0)
					var add_r := roundi(0.12 * one_m_f * 255.0)
					var qy := int((ry_end - y) * half_ppm)
					if qy >= 0 and qy < mh:
						var row := qy * mw
						var x_lo := maxi(0, qx - half_dx)
						var x_hi := mini(mw - 1, qx + half_dx)
						for mx in range(x_lo, x_hi + 1):
							var mi := (row + mx) * 4
							m_data[mi] = mini(m_data[mi] + add_r, 255)
							m_data[mi + 3] = mini(m_data[mi + 3] + add_a, 255)
					y -= dy_step
				x += rng.randf_range(0.15, 0.5)


## A ledge: a shelf with a flat top and a dark drop under its lip.
static func _ledge(h_data: PackedByteArray, w: int, h: int, rect: Rect2, x0: float, x1: float, y: float, amount: float) -> void:
	var a := to_px(Vector2(x0, y), rect)
	var b := to_px(Vector2(x1, y), rect)
	var ay := int(a.y)
	var x_lo := maxi(0, int(a.x))
	var x_hi := mini(w - 1, int(b.x))
	for x in range(x_lo, x_hi + 1):
		var edge := minf(x - a.x, b.x - x)
		var fade := clampf(edge / 6.0, 0.0, 1.0)
		var af := amount * fade
		for dy in range(-6, 3):
			var py := ay + dy
			if py < 0 or py >= h:
				continue
			# The top runs back flat; under the lip it drops away.
			var v := af * (1.0 if dy <= 0 else (1.0 - dy / 3.0))
			if dy == 2:
				v -= 0.12 * fade
			var idx := py * w + x
			h_data[idx] = clampi(h_data[idx] + roundi(v * 255.0), 0, 255)


## Yosemite's black water streaks: dark stripes down from the top where
## winter melt runs, some long, some short.
static func _streaks(m_data: PackedByteArray, mw: int, mh: int, rect: Rect2, rng: RandomNumberGenerator) -> void:
	var count := rng.randi_range(2, 4)
	var half_ppm := PPM * 0.5
	var dy_step := 1.0 / half_ppm
	var rx := rect.position.x
	var ry_end := rect.end.y
	for s in count:
		var x := rng.randf_range(rx + 0.5, rect.end.x - 1.5)
		var wide := rng.randf_range(0.4, 1.2)
		var reach := rect.size.y * rng.randf_range(0.3, 0.8)
		var y := ry_end
		var y_min := ry_end - reach
		var inv_reach := 1.0 / reach
		var drift := 0.0
		while y > y_min:
			var f := (ry_end - y) * inv_reach
			drift += rng.randf_range(-0.01, 0.01)
			var qx := int((x + drift - rx) * half_ppm)
			var qy := int((ry_end - y) * half_ppm)
			var half := int(wide * PPM * 0.25 * (1.0 - f * 0.5))
			var inv_half := 1.0 / float(maxi(half, 1))
			var base_strength := 0.5 * (1.0 - f) * 255.0
			var valid_y := qy >= 0 and qy < mh
			var row := qy * mw
			for dx in range(-half, half + 1):
				var jitter := rng.randf_range(0.7, 1.0)
				if not valid_y:
					continue
				var mx := qx + dx
				if mx < 0 or mx >= mw:
					continue
				var edge := 1.0 - absf(float(dx)) * inv_half
				var mi := (row + mx) * 4
				m_data[mi] = mini(m_data[mi] + roundi(base_strength * edge * jitter), 255)
			y -= dy_step


## Lichen: a few patches, thickest off the line where nobody's hands go.
static func _lichen(m_data: PackedByteArray, mw: int, mh: int, rect: Rect2, wall: V2Wall, rng: RandomNumberGenerator) -> void:
	var count := int(rect.size.y * 1.2)
	var half_ppm := PPM * 0.5
	var add_g := roundi(0.7 * 255.0)
	for i in count:
		var x := rng.randf_range(rect.position.x, rect.end.x - 1.0)
		# Off the climbable face mostly.
		if x > 0.3 and x < wall.size.x - 0.3 and rng.randf() < 0.75:
			continue
		var y := rng.randf_range(rect.position.y, rect.end.y)
		var r := rng.randf_range(0.08, 0.3) * half_ppm
		var inv_r := 1.0 / r
		var c := to_px(Vector2(x, y), rect, half_ppm)
		var cx := int(c.x)
		var cy := int(c.y)
		var ri := int(r)
		for dy in range(-ri, ri + 1):
			var my := cy + dy
			var dy14 := float(dy) * 1.4
			var dy_sq := dy14 * dy14
			var valid_y := my >= 0 and my < mh
			var row := my * mw
			for dx in range(-ri, ri + 1):
				var d := sqrt(float(dx * dx) + dy_sq) * inv_r
				if d < 1.0 and rng.randf() < 1.0 - d * 0.6:
					if valid_y:
						var mx := cx + dx
						if mx >= 0 and mx < mw:
							var mi := (row + mx) * 4 + 1
							m_data[mi] = mini(m_data[mi] + add_g, 255)


# ------------------------------------------------------------------ holds

## A hold, as rock. Its lip runs across its pull, its sharp drop and shadow
## are on the side you pull from, its size sets how big and deep it is.
## Hand holds people use carry chalk.
static func _hold(h_data: PackedByteArray, w: int, h: int, m_data: PackedByteArray, mw: int, mh: int, rect: Rect2, hold: V2Hold) -> void:
	var half_ppm := PPM * 0.5
	if hold.kind == &"jam":
		if hold.hand and not hold.has_tag("hidden") and not hold.has_tag("anchor"):
			var chalk := (0.55 if hold.has_tag("chalked") else 0.32) * 255.0
			var mc := to_px(hold.pos, rect, half_ppm)
			var mcx := int(mc.x)
			var mcy := int(mc.y)
			for side: int in [-1, 1]:
				var x2 := mcx + side * 2
				var x3 := mcx + side * 3
				var ok2 := x2 >= 0 and x2 < mw
				var ok3 := x3 >= 0 and x3 < mw
				for dy in range(-3, 4):
					var my := mcy + dy
					if my < 0 or my >= mh:
						continue
					var f := 1.0 - absf(float(dy)) * 0.25
					var row := my * mw
					if ok2:
						var mi2 := (row + x2) * 4 + 2
						m_data[mi2] = mini(m_data[mi2] + roundi(chalk * f), 255)
					if ok3:
						var mi3 := (row + x3) * 4 + 2
						m_data[mi3] = mini(m_data[mi3] + roundi(chalk * 0.55 * f), 255)
		return
	var c := to_px(hold.pos, rect)
	var cx := int(c.x)
	var cy := int(c.y)
	# "Up" for the hold: away from the pull, in picture pixels (y down).
	var pull := hold.pull.normalized() if hold.pull.length_squared() > 0.0001 else Vector2(0, -1)
	var up_x := -pull.x
	var up_y := pull.y
	var along_x := up_y
	var along_y := -up_x
	var s := clampf(hold.size, 0.0, 1.0)
	var kind := hold.kind if hold.hand else &"chip"
	# Shape parameters inline (avoids per-hold Dictionary allocation & per-pixel dict lookup).
	# mode: 0 = lip, 1 = round, 2 = hole, 3 = rib
	var half_len := 5.5 + s * 5.0
	var height_val := 0.24 + s * 0.08
	var depth := 2.8
	var scoop := 0.0
	var mode := 0
	match kind:
		&"jug":
			half_len = 7.0 + s * 6.0; height_val = 0.34 + s * 0.1; depth = 4.0; scoop = 0.22
		&"edge":
			half_len = 6.0 + s * 6.0; height_val = 0.22 + s * 0.08; depth = 2.5
		&"crimp":
			half_len = 4.5 + s * 3.5; height_val = 0.24 + s * 0.08; depth = 2.0
		&"sloper":
			half_len = 7.0 + s * 5.0; height_val = 0.18 + s * 0.06; depth = 7.0; mode = 1
		&"pinch":
			half_len = 3.2 + s * 1.0; height_val = 0.34 + s * 0.08; depth = 6.5 + s * 4.0; mode = 3
		&"sidepull", &"gaston":
			half_len = 5.5 + s * 5.0; height_val = 0.30 + s * 0.1; depth = 3.2
		&"pocket":
			half_len = 3.0 + s * 3.0; height_val = -0.4; depth = 3.0 + s * 2.0; mode = 2
		&"horn":
			half_len = 4.0 + s * 3.0; height_val = 0.42; depth = 5.0 + s * 3.0; mode = 1
		&"stance":
			half_len = 16.0 + s * 18.0; height_val = 0.3; depth = 5.0
		&"chip":
			half_len = 2.5 + s * 3.0; height_val = 0.12; depth = 1.5
	var r := int(ceil(maxf(half_len, depth) + 3.0))
	var inv_half := 1.0 / half_len
	var inv_depth := 1.0 / depth
	var dy_lo := maxi(-r, -cy)
	var dy_hi := mini(r, h - 1 - cy)
	var dx_lo := maxi(-r, -cx)
	var dx_hi := mini(r, w - 1 - cx)
	var scoop_k := PI / (depth + 1.0)
	for dy in range(dy_lo, dy_hi + 1):
		var row := (cy + dy) * w
		var dy_f := float(dy)
		var u_base := dy_f * along_y
		var v_base := dy_f * up_y
		for dx in range(dx_lo, dx_hi + 1):
			var dx_f := float(dx)
			var u := dx_f * along_x + u_base
			var v := dx_f * up_x + v_base
			var amount := 0.0
			if mode == 0:
				var end := clampf((half_len - absf(u)) * 0.5, 0.0, 1.0)
				if end > 0.0:
					if v < 0.0:
						if v > -1.5:
							amount = height_val * (1.0 + v / 1.5)
					elif v <= depth:
						amount = height_val * (1.0 - v * inv_depth * 0.6)
					elif v <= depth + 2.0:
						amount = height_val * 0.4 * (1.0 - (v - depth) * 0.5)
					if scoop > 0.0 and v > 1.0 and v < depth + 2.0:
						amount -= scoop * sin(scoop_k * (v - 1.0))
					amount *= end
			elif mode == 1:
				var ux := u * inv_half
				var vy := v * inv_depth
				var d2 := ux * ux + vy * vy
				if d2 < 1.0:
					var dome := height_val * (1.0 - d2)
					amount = dome if v >= 0.0 else dome * (1.0 - absf(v) * inv_depth * 0.4)
			elif mode == 2:
				var d := sqrt(u * u + v * v) * inv_half
				if d < 1.0:
					amount = height_val * (1.0 - d * d)
				elif d < 1.4 and v > 0.0:
					amount = 0.08 * (1.0 - (d - 1.0) * 2.5)
			else:
				var across := absf(u) * inv_half
				if across < 1.0 and absf(v) <= depth:
					var vd := absf(v) * inv_depth
					amount = height_val * (1.0 - across * across) * (1.0 - vd * vd)
			if amount != 0.0:
				var idx := row + cx + dx
				h_data[idx] = clampi(h_data[idx] + roundi(amount * 255.0), 0, 255)
	# Chalk on the top of hand holds: heavy on chalked ones, a little on the rest.
	if hold.hand and not hold.has_tag("hidden") and not hold.has_tag("anchor"):
		var chalk := (0.75 if hold.has_tag("chalked") else 0.35) * 255.0
		var mc := to_px(hold.pos, rect, half_ppm) + Vector2(up_x, up_y) * 1.5
		var mcx := int(mc.x)
		var mcy := int(mc.y)
		var cr := maxf(2.0, half_len * 0.4)
		var inv_cr := 1.0 / cr
		var inv_cry := 1.0 / maxf(cr * 0.5, 1.0)
		var cri := int(cr) + 1
		var cdy_lo := maxi(-cri, -mcy)
		var cdy_hi := mini(cri, mh - 1 - mcy)
		var cdx_lo := maxi(-cri, -mcx)
		var cdx_hi := mini(cri, mw - 1 - mcx)
		for dy in range(cdy_lo, cdy_hi + 1):
			var row := (mcy + dy) * mw
			var dy_f := float(dy)
			var u_base := dy_f * along_y
			var v_base := dy_f * up_y
			for dx in range(cdx_lo, cdx_hi + 1):
				var dx_f := float(dx)
				var ux := (dx_f * along_x + u_base) * inv_cr
				var vy := (dx_f * up_x + v_base) * inv_cry
				var d2 := ux * ux + vy * vy
				if d2 < 1.0:
					var mi := (row + mcx + dx) * 4 + 2
					m_data[mi] = mini(m_data[mi] + roundi(chalk * (1.0 - d2)), 255)


# ------------------------------------------------------------------ tone

## How pale the stone is (R) and where it is rock at all (G): a slow
## mottling, pale dikes on dike pitches, and a ragged arete on the right.
static func _tone(w: int, h: int, rect: Rect2, wall: V2Wall, arete: float, rng: RandomNumberGenerator) -> Image:
	var tw := maxi(2, w / 4)
	var th := maxi(2, h / 4)
	var n := FastNoiseLite.new()
	n.seed = rng.randi()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.03
	n.fractal_octaves = 3
	var mottle := n.get_image(tw, th, false, false, true).get_data()
	var edge := FastNoiseLite.new()
	edge.seed = rng.randi()
	edge.frequency = 0.08
	edge.fractal_octaves = 3
	var dikes: Array = []
	if wall.style == &"dike":
		for i in 3:
			dikes.append([rng.randf_range(-0.6, 0.6), rng.randf_range(0.0, rect.size.y), rng.randf_range(0.15, 0.4)])
	var has_dikes := not dikes.is_empty()
	var data := PackedByteArray()
	data.resize(tw * th * 2)
	var mpp := 4.0 / PPM
	var rx := rect.position.x
	var ry_end := rect.end.y
	# Precompute byte lookup for base pale tone when there are no dikes.
	var pale_lut := PackedByteArray()
	pale_lut.resize(256)
	for i in 256:
		pale_lut[i] = clampi(int((0.45 + (float(i) / 255.0 - 0.5) * 0.16) * 255.0), 0, 255)
	for y in th:
		var wy := ry_end - y * mpp
		var jag := edge.get_noise_1d(wy * 6.0) * 0.35 + edge.get_noise_1d(wy * 1.3 + 50.0) * 0.5
		var edge_x := arete + jag
		var row_m := y * tw
		var row_d := row_m * 2
		if not has_dikes:
			var cut_x := clampi(ceili((edge_x - rx) / mpp), 0, tw)
			for x in tw:
				var di := row_d + x * 2
				data[di] = pale_lut[mottle[row_m + x]]
				data[di + 1] = 255 if x < cut_x else 0
		else:
			for x in tw:
				var wx := rx + x * mpp
				var di := row_d + x * 2
				var pale := 0.45 + (mottle[row_m + x] / 255.0 - 0.5) * 0.16
				for d: Array in dikes:
					var line: float = wy - d[1] - wx * d[0]
					if absf(line) < d[2]:
						pale += 0.16 * (1.0 - absf(line) / d[2])
				data[di] = clampi(int(pale * 255.0), 0, 255)
				data[di + 1] = 255 if wx < edge_x else 0
	return Image.create_from_data(tw, th, false, Image.FORMAT_RG8, data)
