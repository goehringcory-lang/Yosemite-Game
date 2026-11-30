extends "res://tools/hubs/camp4_art.gd"
## Wahhoga, the Indian Cultural Center just west of Camp 4, in Camp 4's look
## (same ramps, light from the upper left, dark rim). Only what a visitor sees
## from Northside Drive, drawn from public NPS and Yosemite Conservancy
## descriptions: the ceremonial roundhouse an all-Native crew built from
## granite blocks and tree trunks, the Wilson Cabin (the one village cabin
## not burned at the 1969 eviction, brought back to its footprint in 2023),
## and the routed sign at the gate. Nothing inside the roundhouse is drawn.
## The umachas and the acorn granary use the Indian Village's sprites.
## Written to assets/sprites/buildings/ as wahhoga_*, at the 16px scale like
## the rest of Camp 4, then upgraded with
## `python3 tools/art32/upgrade.py --fresh` on just these files.
##
## Every sprite is anchored at its bottom center.
##
## Preview: godot --headless --path . -s res://tools/hubs/preview_wahhoga_art.gd

const WAHHOGA_FILES := ["wahhoga_roundhouse", "wahhoga_wilson_cabin", "wahhoga_sign"]


func save_wahhoga() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_write(roundhouse(), "wahhoga_roundhouse")
	_write(wilson_cabin(), "wahhoga_wilson_cabin")
	_write(wahhoga_sign(), "wahhoga_sign")


# ---------------------------------------------------------------- roundhouse

## The roundhouse from outside: a low round wall of fitted granite blocks, and
## over it a broad, low cone of tree trunks laid side by side from the wall up
## to the top. Its door is round the far side, out of view: nothing of the
## inside or the way in is drawn.
const RH_W := 76
const RH_H := 44

func roundhouse() -> Image:
	var w := RH_W
	var h := RH_H
	var im := K.make(w, h)
	var cx := w / 2.0
	var ground := h - 4
	K.shadow(im, cx, ground + 0.5, 36.0, 3.6, 0.32)
	# packed earth swept round the base
	K.ellipse(im, cx, ground + 0.5, 34.0, 2.6, Color("7a6044"))
	K.ellipse(im, cx - 2, ground, 28.0, 1.6, Color("94784f"))
	# the granite wall: a band of courses, curving to the sides
	var wall_top := ground - 10
	for x in range(3, w - 3):
		var u := (x - cx) / (cx - 3.0)
		var drop := int(round((1.0 - sqrt(maxf(0.0, 1.0 - u * u))) * 4.0))
		var top := wall_top + drop
		var bottom := ground - int(drop * 0.4)
		for y in range(top, bottom):
			var course := (y - top) / 3
			var block := (x + course * 4) / 7
			var n := K.hash2(block, course, 51)
			var t := 0.55 + (n - 0.5) * 0.3 - u * 0.28
			if (y - top) % 3 == 0:
				t += 0.16
			elif (y - top) % 3 == 2:
				t -= 0.14
			if (x + course * 4) % 7 == 0:
				t -= 0.3
			t += (K.hash2(x, y, 52) - 0.5) * 0.1
			K.px(im, x, y, granite[1 + clampi(roundi(t * 5.0), 0, 5)])
		# moss at the foot
		if K.hash2(x, 0, 53) < 0.4:
			K.px(im, x, bottom - 1, moss[1].darkened(0.1))
	# the roof: tree trunks laid from the wall to the top, each lit on the
	# side toward the light; a low cone
	var apex := Vector2(cx, 4)
	var eave_y := float(wall_top + 1)
	for y in range(5, wall_top + 3):
		var f := (y - apex.y) / (eave_y - apex.y)
		var half := 4.0 + f * (cx - 1.0 - 4.0)
		for x in range(floori(cx - half), ceili(cx + half)):
			var u := (x - cx) / half
			# trunks fan out from the apex: angle around the cone
			var ang := u * 5.0
			var trunk := floori(ang * 2.2 + 50.0)
			var k := fposmod(ang * 2.2, 1.0)
			var t := 0.6 - u * 0.5 + (0.45 - f) * 0.2
			if k < 0.2:
				t -= 0.55
			elif k < 0.42:
				t += 0.22
			t += (K.hash2(trunk, y / 3, 54) - 0.5) * 0.24
			# bark texture, short furrows along each trunk
			if K.hash2(x, y, 55) > 0.9:
				t -= 0.12
			var col := timber[clampi(roundi(t * 4.0) + 1, 0, 5)]
			# weathered grey on the upper roof
			col = col.lerp(granite[3], clampf(0.35 - f * 0.3, 0.0, 0.35))
			K.px(im, x, y, col)
	# the seams between trunks, dark lines fanning down from the top
	var sx := 4.0
	while sx < w - 4:
		var u2 := (sx - cx) / (cx - 4.0)
		var foot := Vector2(sx, eave_y + (1.0 - sqrt(maxf(0.0, 1.0 - u2 * u2))) * 3.0)
		var top := Vector2(cx + (sx - cx) * 0.12, 6)
		line(im, top, foot, timber[0] if u2 > -0.4 else timber[1])
		sx += 5.0
	# the eave: trunk ends over the wall, and their shadow on the stone
	for x in range(2, w - 2):
		var u := (x - cx) / (cx - 2.0)
		var y := int(eave_y) + int(round((1.0 - sqrt(maxf(0.0, 1.0 - u * u))) * 4.0))
		if x % 3 == 0:
			K.px(im, x, y + 1, timber[4] if u < 0.2 else timber[2])
			K.px(im, x, y + 2, timber[1])
		else:
			K.px(im, x, y + 1, timber[1])
		for k in 2:
			tint_px(im, x, y + 3 + k, granite[0], 0.45 - k * 0.15)
	K.outline(im, RIM)
	return im


# ---------------------------------------------------------------- Wilson Cabin

## The Wilson Cabin: a small three-room wood-frame cabin, long side to the
## road, under a shingle roof, on stone footings, with a plain door, two
## windows and a wooden step.
const CABIN_W2 := 56
const CABIN_H2 := 42

func wilson_cabin() -> Image:
	var w := CABIN_W2
	var h := CABIN_H2
	var im := K.make(w, h)
	var ground := h - 3
	K.shadow(im, w / 2.0, ground + 0.5, 26.0, 2.8, 0.3)
	# footings and the dark crawl space
	K.rect(im, 5, ground - 3, w - 10, 3, Color("1c140e"))
	for sx in [7, 18, 28, 38, 48]:
		boulder(im, sx, ground - 1.2, 2.6, 1.6, 900 + sx)
	# board-and-batten walls, weathered brown
	var wall_top := 19
	var wall_bottom := ground - 3
	for y in range(wall_top, wall_bottom):
		for x in range(5, w - 5):
			var t := 0.52 + (K.hash2(x / 3, 0, 61) - 0.5) * 0.2 + (K.hash2(x, y, 62) - 0.5) * 0.1
			t -= float(x - 5) / (w - 10) * 0.18
			if (x - 5) % 4 == 0:
				t += 0.2  # battens catch the light
			elif (x - 5) % 4 == 1:
				t -= 0.12
			K.px(im, x, y, timber[clampi(roundi(t * 4.0) + 1, 0, 5)])
	shade(im, 5, wall_top, w - 10, 4, timber[0], 0.9, 0.0, 0.45)
	K.vline(im, 5, wall_top, wall_bottom - wall_top, timber[4])
	K.vline(im, w - 6, wall_top, wall_bottom - wall_top, timber[1])
	# windows: wood frames, four panes
	for wx in [10, 37]:
		K.rect(im, wx - 1, 24, 10, 8, timber[1])
		K.rect(im, wx, 25, 8, 6, Color("2a3440"))
		K.hline(im, wx, 25, 8, Color("5a6c7a"))
		K.vline(im, wx + 4, 25, 6, timber[2])
		K.hline(im, wx, 28, 8, timber[2])
		K.hline(im, wx - 1, 32, 10, timber[4])
	# the door, plain planks, and a wooden step
	var door_x := 24
	K.rect(im, door_x - 1, 22, 9, wall_bottom - 22, timber[1])
	for y in range(23, wall_bottom):
		for x in range(door_x, door_x + 7):
			K.px(im, x, y, timber[3 if (x - door_x) % 3 else 2])
	K.px(im, door_x + 5, 30, Color("c8b070"))
	_planks(im, door_x - 3, wall_bottom, 13, 2, 3)
	# the roof: shingles, ridge along the top, a short gable end in shade
	var ridge_y := 5
	var eave := wall_top - 1
	K.shingles(im, 2, ridge_y, w - 4, eave - ridge_y, roof[3], 63, 0.18, 2)
	K.hline(im, 4, ridge_y - 1, w - 8, roof[5])
	K.hline(im, 2, eave, w - 4, roof[0])
	shade(im, 2, eave - 3, w - 4, 3, roof[0], 0.0, 0.7, 0.3)
	# a stovepipe through the roof
	K.rect(im, 42, 1, 3, 7, iron[2])
	K.vline(im, 42, 1, 7, iron[3])
	K.rect(im, 41, 0, 5, 1, iron[1])
	K.outline(im, RIM)
	return im


# ---------------------------------------------------------------- sign

## A brown routed sign like the Park's others, with the village's name.
func wahhoga_sign() -> Image:
	var w := 38
	var h := 24
	var im := K.make(w, h)
	K.shadow(im, 19, h - 3.0, 16.0, 2.0, 0.3)
	for px_ in [7, 28]:
		post(im, px_, 12, 9, 600 + px_, 3)
	var brown := _ramp(["2e1c12", "42291a", "573522", "6a4330", "7e543e"])
	K.rect(im, 2, 2, 34, 12, brown[0])
	for yy in 10:
		for xx in 32:
			var n := K.hash2(xx, yy / 2, 93)
			K.px(im, 3 + xx, 3 + yy, brown[2] if n > 0.15 else brown[1])
	K.hline(im, 3, 3, 32, brown[4])
	K.vline(im, 3, 3, 10, brown[3])
	K.hline(im, 3, 12, 32, brown[1])
	K.text_centered(im, 3, 32, 5, "WAHHOGA", Color("eadcb2"), brown[0])
	for sx in [5, 11, 27, 33]:
		boulder(im, sx, h - 3, 2.6, 1.8, 710 + sx)
	K.outline(im, RIM)
	return im
