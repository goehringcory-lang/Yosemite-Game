extends "res://tools/hubs/tuolumne_art.gd"
## Glen Aulin High Sierra Camp's buildings and props, drawn in the
## Tuolumne art's style (valley_art.gd ramps, upper-left light, dark rim) at
## 16px scale into assets/sprites/tuolumne/glen_aulin_*.png;
## tools/hubs/rebuild_glen_aulin_camp.sh moves them onto the 32px grid.
##
## The camp as it stands on the north shore of the White Cascade pool:
## off-white canvas tent cabins pulled tight over wood frames on concrete
## slabs at grade (no decks), each with a stovepipe through a tin roof plate
## and a little woodpile by the door; the big canvas dining tent with its
## sides rolled up, joined at its east end to the small granite-rubble
## kitchen and store under a dark green metal roof; a brown board washhouse
## with two doors; the triangle that rings for supper; a pole hitch rail for
## the mule string; a water tap; a composting toilet on its vault up at the
## backpackers' camp; and the wilderness's rust-brown steel trail signs with
## their letters cut through.

const GA := "glen_aulin_"


func save_camp() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TM_OUT))
	for v in 4:
		_tm_write(tent_cabin(v, false), GA + "tent_cabin_%d" % v)
	for v in 2:
		_tm_write(tent_cabin(v + 4, true), GA + "staff_tent_%d" % v)
	_pair(GA + "dining_hall", dining_hall())
	_tm_write(washhouse(), GA + "washhouse")
	_tm_write(composting_toilet(), GA + "toilet")
	_tm_write(camp_sign(), GA + "camp_sign")
	_tm_write(steel_sign(["TUOLUMNE 5.3", "WATERWHEEL 3.3", "PCT NORTH"], [1, -1, 0]), GA + "junction_sign")
	_tm_write(steel_sign(["MCGEE LAKE", "MAY LAKE 8.6"], [-1, -1]), GA + "mcgee_sign")
	_tm_write(triangle_bell(), GA + "bell")
	_tm_write(hitch_rail(), GA + "hitch_rail")
	_tm_write(water_tap(), GA + "water_tap")
	_tm_write(log_bench(), GA + "log_bench")
	_tm_write(footbridge_ew(), GA + "creek_bridge")
	_tm_write(fire_ring(), GA + "fire_ring")
	_tm_write(bear_box_steel(), GA + "bear_box")
	for v in 3:
		_tm_write(dome_tent(v), GA + "dome_tent_%d" % v)


func _canvas() -> Array[Color]:
	# weathered off-white canvas: lit EDE8DA, shade C9C3B2, shadow A39F90
	return _ramp(["6e6a60", "8c887c", "a39f90", "b8b3a3", "c9c3b2", "ddd8c8", "ede8da", "f6f3ea"])


# ---------------------------------------------------------------- tent cabins

## A guest tent cabin (or, with [param staff], a crew tent, a little
## smaller and greyer): canvas pulled over a wood frame, its ridge seen
## from the front, the roof's two slopes shading left to right; a dark
## doorway in a thin wood frame; a stovepipe through a tin plate; the
## concrete slab it stands on, showing a lip at grade; a few split logs and
## a bucket by the door; streaks of grey down the canvas and needles on the
## roof.
func tent_cabin(variant: int, staff: bool) -> Image:
	var w := 30 if staff else 34
	var h := 34 if staff else 38
	var sd := 1923 + variant * 31
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.4, 0.3)
	var cv := _canvas()
	if staff:
		for i in cv.size():
			cv[i] = cv[i].lerp(Color("9a968c"), 0.12)
	var slab_y := h - 4
	var wall_top := int(h * 0.5)
	# the concrete slab, lit on its top edge
	var concrete := _ramp(["6a6660", "8a857c", "a8a296", "c2bcb0"])
	K.rect(im, 1, slab_y, w - 2, 3, concrete[2])
	K.hline(im, 1, slab_y, w - 2, concrete[3])
	K.hline(im, 1, slab_y + 2, w - 2, concrete[0])
	for xx in range(2, w - 2, 7):
		K.px(im, xx + int(K.hash2(xx, sd, 3) * 3.0), slab_y + 1, concrete[1])
	# the front wall: canvas between corner posts, sewn panels, a hem
	for yy in range(wall_top, slab_y):
		for xx in range(2, w - 2):
			var t := 0.7 - float(xx) / w * 0.32 + (K.hash2(xx, yy / 2, sd) - 0.5) * 0.06
			if (xx - 2) % 8 == 0:
				t -= 0.12
			# grey weather streaks run down from the eave
			if K.hash2(xx, sd, 17) < 0.14 and K.hash2(xx, yy / 3, sd + 2) < 0.7:
				t -= 0.1
			K.px(im, xx, yy, cv[clampi(roundi(t * 7.0), 0, 7)])
	K.hline(im, 2, slab_y - 1, w - 4, cv[2])
	for fx in [1, w - 3]:
		K.vline(im, fx, wall_top - 1, slab_y - wall_top + 1, timber[3])
		K.vline(im, fx + 1, wall_top - 1, slab_y - wall_top + 1, timber[1])
	# the roof: two slopes of canvas over the ridge, the left lit
	var ridge := 2
	for yy in range(ridge, wall_top):
		var t := float(yy - ridge) / (wall_top - ridge)
		var inset := int((1.0 - t) * 5.0)
		for xx in range(inset, w - inset):
			var u := float(xx) / w
			var lv := 0.92 - u * 0.42 - t * 0.12 + (K.hash2(xx / 2, yy, sd + 5) - 0.5) * 0.05
			if (xx - inset) % 7 == 3:
				lv -= 0.07
			var col := cv[clampi(roundi(lv * 7.0), 0, 7)]
			# fallen lodgepole needles on the canvas
			if K.hash2(xx, yy, sd + 11) < 0.05:
				col = Color("8a7250")
			K.px(im, xx, yy, col)
	# the ridge pole and the eave's shadow on the wall
	K.hline(im, 5, ridge, w - 10, cv[7])
	K.hline(im, 5, ridge + 1, w - 10, cv[4])
	K.hline(im, 0, wall_top, w, cv[1])
	shade(im, 2, wall_top + 1, w - 4, 3, Color("1e1834"), 1.0, 0.0, 0.35)
	# the door: a light wood screen door (grey mesh over the dark inside)
	# with the canvas flap rolled and tied above it
	var dw := 9 if staff else 10
	var dx := w / 2 - dw / 2 - 2
	var dh := slab_y - wall_top - 4
	var frame := Color("9c7e5a")
	K.rect(im, dx - 1, slab_y - dh - 1, dw + 2, dh + 1, frame)
	K.vline(im, dx - 1, slab_y - dh - 1, dh + 1, Color("b8986c"))
	for yy in range(slab_y - dh, slab_y):
		for xx in range(dx, dx + dw):
			var mesh := Color("4e524c") if (xx + yy) % 2 == 0 else Color("5c605a")
			K.px(im, xx, yy, mesh)
	K.hline(im, dx, slab_y - dh / 2, dw, frame)
	K.vline(im, dx + dw / 2, slab_y - dh, dh, frame.darkened(0.1))
	K.px(im, dx + dw - 2, slab_y - dh / 2 + 1, iron[3])
	# the rolled flap and its ties
	K.rect(im, dx - 1, slab_y - dh - 3, dw + 2, 2, cv[5])
	K.hline(im, dx - 1, slab_y - dh - 2, dw + 2, cv[3])
	K.px(im, dx + 1, slab_y - dh - 1, Color("6b5440"))
	K.px(im, dx + dw - 2, slab_y - dh - 1, Color("6b5440"))
	# the stovepipe through its tin plate, on the shaded slope
	var sx := int(w * 0.72)
	K.rect(im, sx - 2, wall_top - 7, 5, 2, Color("8a8a8c"))
	for yy in range(0, wall_top - 6):
		K.px(im, sx - 1, yy, Color("5a5a5e"))
		K.px(im, sx, yy, Color("3a3a3c"))
	K.hline(im, sx - 2, 0, 4, Color("3a3a3c"))
	K.hline(im, sx - 1, 1, 2, Color("2a2a2c"))
	if not staff:
		# a few split logs and a bucket by the door
		var lx := dx + dw + 2
		for i in 3:
			K.rect(im, lx + i * 3, slab_y - 2 - (i % 2), 3, 2, timber[3 - i % 2])
			K.px(im, lx + i * 3, slab_y - 2 - (i % 2), warm[3])
		K.rect(im, dx - 5, slab_y - 4, 3, 4, iron[2])
		K.hline(im, dx - 5, slab_y - 4, 3, iron[3])
		# the cabin's number, stencilled on a little plate
		K.rect(im, dx + dw / 2 - 1, wall_top + 1, 3, 3, Color("4a3a2c"))
		K.px(im, dx + dw / 2, wall_top + 2, cv[6])
	K.outline(im, Color("2a2420"))
	return im


# ---------------------------------------------------------------- the dining hall

## The dining tent and the stone kitchen together, as they stand: a long
## canvas roof on a timber frame, its sides rolled up under the eave so the
## plank tables and benches show inside, joined at its east end to the small
## kitchen and store of mortared granite rubble under a dark green metal
## roof, a stovepipe and a vent over the range, a window and a plank door
## with the store's counter shutter propped open beside it.
func dining_hall() -> Array:
	windows.clear()
	glass_snap = null
	var w := 112
	var h := 58
	var sd := 1927
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.6, 0.3)
	var cv := _canvas()
	var kitchen_x := 74
	var ground := h - 4
	# ---- the dining tent (west 74 px)
	var tw := kitchen_x
	var wall_top := int(h * 0.52)
	# inside, under the rolled sides: shade, plank tables, benches, a lamp
	K.rect(im, 2, wall_top, tw - 2, ground - wall_top, Color("2e2620"))
	for yy in range(wall_top, ground):
		K.px(im, 2, yy, Color("3a3028"))
	for tx in range(6, tw - 6, 16):
		K.rect(im, tx, ground - 8, 12, 2, timber[4])
		K.hline(im, tx, ground - 8, 12, timber[5])
		K.vline(im, tx + 1, ground - 6, 4, timber[1])
		K.vline(im, tx + 10, ground - 6, 4, timber[1])
		K.rect(im, tx - 1, ground - 4, 14, 1, timber[2])
		# a coffee mug or two on the boards
		if K.hash2(tx, sd, 3) < 0.6:
			K.px(im, tx + 4, ground - 9, cv[6])
	# screen panels above a canvas knee wall, the tables showing through
	var knee := ground - 5
	for yy in range(wall_top + 3, knee):
		for xx in range(2, tw):
			var p := im.get_pixel(xx, yy)
			var lit := p.get_luminance() > 0.3
			var mesh := Color("464a44") if (xx + yy) % 2 == 0 else Color("525650")
			K.px(im, xx, yy, p.lerp(mesh, 0.35) if lit else mesh)
	for yy in range(knee, ground):
		for xx in range(2, tw):
			var t := 0.62 - float(xx) / tw * 0.25 + (K.hash2(xx, yy, sd + 4) - 0.5) * 0.06
			K.px(im, xx, yy, cv[clampi(roundi(t * 7.0), 0, 7)])
	K.hline(im, 2, knee, tw - 2, cv[6])
	# the posts between the bays and the canvas rolled up under the eave
	for px_ in range(1, tw, 12):
		post(im, px_, wall_top, ground - wall_top, sd + px_, 2)
	for xx in range(1, tw):
		K.px(im, xx, wall_top, cv[5])
		K.px(im, xx, wall_top + 1, cv[3])
		K.px(im, xx, wall_top + 2, cv[1] if xx % 3 else cv[2])
	# the roof: a long gable of canvas over rafters, sagging between them
	var top := 4
	var bay := 12
	for yy in range(top, wall_top):
		var t := float(yy - top) / (wall_top - top)
		var inset := int((1.0 - t) * 5.0)
		for xx in range(inset, tw + 1):
			var u := float(xx % bay) / bay
			var sag := 0.14 + t * 0.14
			var lv := 0.86 - t * 0.28 - cos(u * PI) * sag * 0.5 - float(xx) / w * 0.2
			lv += (K.hash2(xx / 3, yy / 2, sd) - 0.5) * 0.05
			if (yy - top) % 6 == 5:
				lv -= 0.06
			var col := cv[clampi(roundi(lv * 7.0), 0, 7)]
			if xx % bay == 0:
				col = cv[clampi(roundi(lv * 7.0) + 1, 0, 7)]
			if K.hash2(xx, yy, sd + 11) < 0.035:
				col = Color("8a7250")
			K.px(im, xx, yy, col)
	K.hline(im, 5, top, tw - 4, cv[7])
	K.hline(im, 5, top + 1, tw - 4, cv[4])
	# the eave's scalloped valance
	for xx in range(0, tw + 1):
		var drop := 1 + roundi(sin(float(xx % bay) / bay * PI) * 1.4)
		for d in drop:
			K.px(im, xx, wall_top - 1 + d, cv[5 if d == 0 else 3])
	# a short plank floor edge along the front
	for xx in range(1, tw):
		K.px(im, xx, ground, timber[4] if xx % 7 else timber[3])
		K.px(im, xx, ground + 1, timber[1])
	# ---- the stone kitchen and store (east 38 px)
	var kx := kitchen_x
	var kw := w - kitchen_x - 1
	var k_top := int(h * 0.44)
	stone_wall(im, kx, k_top, kw, ground - k_top + 2, sd + 9, 0.52, 4, 3, false)
	beam(im, kx, k_top, kw, sd + 5, 2)
	# the dark green metal roof, a low gable, standing seams
	var green := _ramp(["1c2a22", "26382c", "324a3a", "3f5a45", "527058", "6a886c"])
	var r_top := 9
	for yy in range(r_top, k_top + 1):
		var t := float(yy - r_top) / (k_top - r_top)
		var inset := int((1.0 - t) * 4.0)
		for xx in range(kx - 2 + inset, w - inset):
			var lv := 0.78 - t * 0.3 - float(xx - kx) / kw * 0.3
			var col := green[clampi(roundi(lv * 5.0), 0, 5)]
			if (xx - kx) % 4 == 0:
				col = green[clampi(roundi(lv * 5.0) + 1, 0, 5)]
			K.px(im, xx, yy, col)
	K.hline(im, kx - 2, k_top, kw + 3, green[0])
	K.hline(im, kx + 2, r_top, kw - 5, green[5])
	_stovepipe(im, kx + kw - 9, 0, 11)
	# a vent cap over the range
	K.rect(im, kx + 8, r_top - 3, 4, 3, iron[2])
	K.hline(im, kx + 7, r_top - 4, 6, iron[3])
	# the window, the plank door, and the store's counter shutter propped up
	_vb_window(im, kx + 4, k_top + 6, 7, 7, true, sd + 3)
	plank_door(im, kx + 19, ground, 14, sd + 500, 8)
	var cx := kx + 27
	K.rect(im, cx, k_top + 6, 9, 7, Color("2a2420"))
	K.rect(im, cx + 1, k_top + 7, 7, 5, Color("4a3a2c"))
	# snacks on the shelf behind the counter
	for i in 3:
		K.px(im, cx + 2 + i * 2, k_top + 9, [Color("c84a3a"), Color("e8c04a"), Color("4a7ac8")][i])
	K.rect(im, cx - 1, k_top + 13, 11, 2, timber[4])
	K.hline(im, cx - 1, k_top + 13, 11, timber[5])
	K.rect(im, cx - 1, k_top + 3, 11, 3, timber[3])
	K.hline(im, cx - 1, k_top + 3, 11, timber[5])
	windows.append([Rect2i(cx + 1, k_top + 7, 7, 5), 0.6])
	# a routed STORE board over the counter
	sign_board(im, kx + kw / 2 + 3, k_top - 1, "STORE")
	K.lantern(im, kx - 3, wall_top + 3)
	K.outline(im, Color("2a2420"))
	var glow := _glow_image(im, w, h)
	# lamplight inside the dining tent, between the posts and over the tables
	for yy in range(wall_top + 3, ground):
		for xx in range(3, tw - 1):
			var p := im.get_pixel(xx, yy)
			if p.a < 0.5:
				continue
			var dark := p.get_luminance() < 0.2
			var t := float(yy - wall_top) / (ground - wall_top)
			glow.set_pixel(xx, yy, Color(1.0, 0.76, 0.36, (0.5 if dark else 0.28) * (1.0 - t * 0.3)))
	return [im, glow]


# ---------------------------------------------------------------- washhouse, toilet

## The washhouse: a small building of brown-stained boards under a low
## shake roof, two doors (one each side), a pipe vent, a sink's drain
## stone.
func washhouse() -> Image:
	var w := 38
	var h := 34
	var sd := 1951
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.2, 0.3)
	var wall_top := 15
	board_wall(im, 1, wall_top, w - 2, h - wall_top - 3, sd, 2, Color(0.25, 0.15, 0.1, 0.25))
	K.shingles(im, 0, 3, w, wall_top - 3, Color("6e5a45"), sd, 0.18)
	K.hline(im, 0, wall_top, w, Color("2e2218"))
	shade(im, 1, wall_top + 1, w - 2, 3, Color("1e1834"), 1.0, 0.0, 0.35)
	for dcx in [10, w - 11]:
		plank_door(im, dcx, h - 3, 11, sd + dcx, 7)
	# the vent pipe
	K.rect(im, w / 2, 0, 2, 5, iron[2])
	K.hline(im, w / 2 - 1, 0, 4, iron[3])
	K.outline(im, Color("2a2420"))
	return im


## A composting toilet: a tall board box raised on its concrete vault, a
## few steps up to the door, a black vent stack and a solar panel on top.
func composting_toilet() -> Image:
	var w := 22
	var h := 40
	var sd := 1981
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0, 2.0, 0.3)
	var concrete := _ramp(["6a6660", "8a857c", "a8a296", "c2bcb0"])
	# the vault
	K.rect(im, 1, h - 12, w - 2, 9, concrete[1])
	K.hline(im, 1, h - 12, w - 2, concrete[3])
	K.vline(im, 1, h - 12, 9, concrete[2])
	K.rect(im, 4, h - 9, 4, 3, Color("3a3a3c"))
	# the box
	board_wall(im, 2, 12, w - 4, h - 24, sd, 2, Color(0.25, 0.15, 0.1, 0.25))
	plank_door(im, w / 2, h - 12, 12, sd + 3, 7)
	# steps up to it
	for i in 3:
		K.rect(im, w / 2 - 4 + i, h - 4 - i * 3, 8, 2, timber[3 + i % 2])
	# the roof, the vent stack and the panel
	K.rect(im, 0, 8, w, 4, Color("5a4a3a"))
	K.hline(im, 0, 8, w, Color("8a7a62"))
	K.rect(im, w - 6, 0, 2, 9, Color("2a2a2c"))
	K.rect(im, 3, 5, 9, 3, Color("2a3a5a"))
	K.hline(im, 3, 5, 9, Color("5a7aa8"))
	K.outline(im, Color("2a2420"))
	return im


# ---------------------------------------------------------------- signs

## A routed wood sign at the camp's front, on two peeled-log posts.
func camp_sign() -> Image:
	var w := 70
	var h := 28
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 4.0, 1.8, 0.3)
	for px_ in [8, w - 11]:
		post(im, px_, 4, h - 6, 1965 + px_, 3)
		K.hline(im, px_, 3, 3, timber[4])
	var bx := 2
	var by := 5
	var bw := w - 4
	var bh := 13
	for yy in bh:
		for xx in bw:
			var t := 0.42 + (K.hash2(xx / 4, yy, 1966) - 0.5) * 0.12 - float(xx) / bw * 0.1 + (0.5 - float(yy) / bh) * 0.12
			K.px(im, bx + xx, by + yy, timber[clampi(roundi(t * 5.0), 0, 5)])
	K.hline(im, bx, by, bw, timber[4])
	K.hline(im, bx, by + bh - 1, bw, timber[0])
	var cream := Color("ecdcb2")
	var cut := Color("2c1b12")
	K.text_centered(im, bx, bw, by + 2, "GLEN AULIN", cream, cut)
	K.text_centered(im, bx, bw, by + 8, "HIGH SIERRA CAMP", Color("d0bc8c"), cut)
	K.outline(im, Color("231a16"))
	return im


## The wilderness trail sign: rust-brown steel plates with the letters cut
## right through them (so the light shows through), bolted to a steel post.
## [param dirs] per line: -1 points west, 1 east, 0 straight on (north).
func steel_sign(lines: Array, dirs: Array) -> Image:
	var widest := 0
	for l: String in lines:
		widest = maxi(widest, K.text_width(l))
	var w := widest + 14
	var h := 10 + lines.size() * 8
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 1.5, 4.0, 1.4, 0.3)
	var rust := _ramp(["3a2016", "4a2a1c", "5a3424", "6b3f2a", "8a5536"])
	var px_ := w / 2 - 1
	K.rect(im, px_, 2, 3, h - 3, rust[1])
	K.vline(im, px_, 2, h - 3, rust[3])
	for i in lines.size():
		var label: String = lines[i]
		var y := 1 + i * 8
		var bw := K.text_width(label) + 6
		var x := (w - bw) / 2
		for yy in 7:
			for xx in bw:
				var t := 0.55 - float(xx) / bw * 0.25 + (K.hash2(xx / 2, yy + i * 7, 1977) - 0.5) * 0.12
				K.px(im, x + xx, y + yy, rust[clampi(roundi(t * 4.0), 0, 4)])
		K.hline(im, x, y, bw, rust[4])
		K.hline(im, x, y + 6, bw, rust[0])
		# the arrow end
		var d: int = dirs[i]
		if d != 0:
			var tip := x - 1 if d < 0 else x + bw
			K.vline(im, tip, y + 1, 5, rust[2])
			K.vline(im, tip + d, y + 2, 3, rust[2])
			K.px(im, tip + d * 2, y + 3, rust[1])
		# cut-through letters: the light behind shows pale
		K.text(im, x + 3, y + 1, label, Color("e8e0c8"), Color("120a06"))
	K.outline(im, Color("231a16"))
	return im


# ---------------------------------------------------------------- props

## The supper triangle: a steel triangle and its striker hanging from a
## crossarm on a peeled post.
func triangle_bell() -> Image:
	var w := 16
	var h := 30
	var im := K.make(w, h)
	K.shadow(im, 5, h - 1.5, 4.0, 1.2, 0.3)
	post(im, 3, 2, h - 3, 1990, 3)
	K.rect(im, 3, 3, 11, 2, timber[3])
	K.hline(im, 3, 3, 11, timber[5])
	K.vline(im, 11, 5, 3, iron[1])
	# the triangle
	for i in 7:
		K.px(im, 11 - i / 2, 8 + i, iron[3])
		K.px(im, 11 + i / 2, 8 + i, iron[2])
	K.hline(im, 8, 15, 7, iron[2])
	K.px(im, 11, 8, iron[4] if iron.size() > 4 else iron[3])
	# the striker on its cord
	K.vline(im, 14, 5, 6, Color("c8b890"))
	K.vline(im, 14, 11, 4, iron[3])
	K.outline(im, Color("231a16"))
	return im


## A pole hitch rail on two posts, over a patch of trampled dirt.
func hitch_rail() -> Image:
	var w := 62
	var h := 18
	var im := K.make(w, h)
	K.ellipse(im, w / 2.0, h - 4.0, w / 2.0 - 1.0, 3.2, Color("9c8562"))
	K.ellipse(im, w / 2.0 - 6, h - 4.5, 10.0, 1.6, Color("b09a74"))
	for px_ in [5, w - 8]:
		post(im, px_, 3, h - 6, 1992 + px_, 3)
	for xx in range(2, w - 2):
		K.px(im, xx, 4, timber[4])
		K.px(im, xx, 5, timber[2])
	K.outline(im, Color("231a16"))
	return im


## The camp's water tap: a pipe up a short post with a spigot, a flat
## stone under it darkened by drips.
func water_tap() -> Image:
	var w := 12
	var h := 20
	var im := K.make(w, h)
	K.ellipse(im, 6, h - 3.0, 5.0, 2.0, granite[3])
	K.ellipse(im, 6, h - 3.0, 3.0, 1.2, Color("5a6a6e"))
	post(im, 4, 3, h - 6, 1994, 3)
	K.vline(im, 8, 4, h - 8, iron[2])
	K.hline(im, 7, 5, 3, iron[3])
	K.px(im, 9, 6, iron[1])
	K.rect(im, 6, 2, 3, 2, Color("3a6a9a"))
	K.outline(im, Color("231a16"))
	return im


## A split-log bench for the fire ring on the beach.
func log_bench() -> Image:
	var w := 26
	var h := 10
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 1.5, w / 2.0 - 1.0, 1.4, 0.3)
	for xx in range(1, w - 1):
		K.px(im, xx, 2, warm[3])
		K.px(im, xx, 3, timber[4])
		K.px(im, xx, 4, timber[3])
		K.px(im, xx, 5, timber[2])
		K.px(im, xx, 6, timber[1])
	for lx in [3, w - 6]:
		K.rect(im, lx, 6, 3, 2, timber[1])
	K.outline(im, Color("231a16"))
	return im


## The Conness Creek footbridge seen from above, running east-west: plank
## deck across two log stringers, a pole handrail on the downstream side.
func footbridge_ew() -> Image:
	var w := 80
	var h := 24
	var im := K.make(w, h)
	for xx in w:
		var plank := xx / 3
		for yy in range(5, h - 4):
			var idx := 3 + int(K.hash2(plank, yy / 9, 7) * 2.0)
			if xx % 3 == 2:
				idx = 1
			K.px(im, xx, yy, timber[clampi(idx, 0, 5)])
	for side in [1, h - 5]:
		for xx in w:
			K.px(im, xx, side, timber[4])
			K.px(im, xx, side + 1, timber[3])
			K.px(im, xx, side + 2, timber[1])
			K.px(im, xx, side + 3, Color(0.1, 0.1, 0.15, 0.4))
		for xx in range(2, w, 12):
			K.rect(im, xx, side, 3, 4, timber[2])
			K.vline(im, xx, side, 4, timber[5])
	K.outline(im, Color("231a16"))
	return im


## A ring of granite stones round a charred bed, a few half-burnt sticks
## and an ember or two.
func fire_ring() -> Image:
	var w := 24
	var h := 14
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h / 2.0 + 1.0, w / 2.0 - 1.0, h / 2.0 - 1.0, 0.25)
	K.ellipse(im, w / 2.0, h / 2.0, 8.0, 4.0, Color("2b2622"))
	K.ellipse(im, w / 2.0 - 1.0, h / 2.0 - 0.5, 5.0, 2.4, Color("3a322c"))
	for i in 10:
		var a := TAU * i / 10.0
		var cx := int(w / 2.0 + cos(a) * 9.5)
		var cy := int(h / 2.0 + sin(a) * 4.8)
		var g := granite[2 + int(K.hash2(i, 1, 1999) * 3.0)]
		K.rect(im, cx - 1, cy - 1, 3, 2, g)
		K.hline(im, cx - 1, cy - 1, 2, g.lightened(0.15))
	K.hline(im, 8, 6, 6, timber[1])
	K.hline(im, 10, 8, 5, timber[0])
	K.px(im, 12, 7, Color("e8783a"))
	K.px(im, 14, 8, Color("c84a2a"))
	K.outline(im, Color("231a16"))
	return im


## A bear box: a brown steel locker on a concrete pad, its latch and a
## sticker of a bear.
func bear_box_steel() -> Image:
	var w := 26
	var h := 18
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.0, w / 2.0, 1.8, 0.3)
	var steel := _ramp(["3a2e22", "4a3a2c", "5c4a38", "6e5a44", "84705a"])
	for yy in range(3, h - 3):
		for xx in range(1, w - 1):
			var t := 0.7 - float(xx) / w * 0.35 + (0.5 - float(yy) / h) * 0.15
			K.px(im, xx, yy, steel[clampi(roundi(t * 4.0), 0, 4)])
	K.rect(im, 1, 2, w - 2, 3, steel[4])
	K.hline(im, 1, 2, w - 2, steel[4].lightened(0.1))
	K.hline(im, 1, 5, w - 2, steel[0])
	K.rect(im, w / 2 - 2, 7, 4, 2, iron[3])
	K.rect(im, 4, 8, 4, 3, Color("e8d8a0"))
	K.px(im, 5, 9, Color("3a2a1a"))
	K.hline(im, 0, h - 3, w, Color("9a968c"))
	K.outline(im, Color("231a16"))
	return im


## A backpacker's dome tent, in one of three trail colours, its fly
## pulled tight over the poles.
func dome_tent(variant: int) -> Image:
	var w := 22
	var h := 15
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.0, w / 2.0 - 1.0, 1.6, 0.3)
	var base: Color = [Color("c8742e"), Color("3e7a8c"), Color("a8a030")][variant]
	for yy in range(1, h - 2):
		var t := float(yy - 1) / (h - 3)
		var half := int(sqrt(maxf(0.0, 1.0 - (1.0 - t) * (1.0 - t))) * (w / 2.0 - 1.0))
		for xx in range(w / 2 - half, w / 2 + half):
			var lv := 0.6 - float(xx - w / 2) / w * 0.6 - t * 0.15
			K.px(im, xx, yy, base.lightened(lv * 0.4) if lv > 0.0 else base.darkened(-lv * 0.5))
	# the poles crossing over the top, and the dark door
	for xx in range(4, w - 4):
		K.px(im, xx, 3 + absi(xx - w / 2) / 3, base.darkened(0.35))
	K.rect(im, w / 2 - 2, h - 7, 5, 5, Color("2a2420"))
	K.outline(im, Color("231a16"))
	return im
