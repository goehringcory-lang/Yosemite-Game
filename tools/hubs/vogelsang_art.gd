extends "res://tools/hubs/tuolumne_art.gd"
## Vogelsang High Sierra Camp pixel art, in the Tuolumne look (the ramps,
## upper-left light and dark rim of valley_art.gd), drawn from photographs of
## the camp at 10,130 feet:
##  - Fletcher Peak (11,410 ft) seen from the camp to its south-east: a broad,
##    blocky wall of pale grey granodiorite stepped in tiers, dark water
##    streaks down the north face, snow lying in its gullies into August, and
##    a grey talus apron running down to Fletcher Lake;
##  - Vogelsang Peak (11,498 ft) to the south: a cleaner grey horn with a
##    late snowfield on its north-east side above Vogelsang Lake;
##  - the camp's white canvas tent cabins on low plank platforms, each with
##    its tin stovepipe, scattered among the boulders and krummholz;
##  - the dining tent, white canvas, joined to the low stone kitchen;
##  - the packers' hitch rail and their stacked pack boxes, the steel bear
##    boxes of the hikers' camp, the small restroom, and the steel trail
##    junction sign at the camp.
## Written to assets/sprites/vogelsang/ at 16px scale;
## tools/hubs/rebuild_vogelsang.sh moves them onto the 32px grid.

const VG_OUT := "res://assets/sprites/vogelsang/"
## Each peak: [width, height, how far the solid base reaches back from the
## sprite's foot, in px] (the builder lays CLIFF under them).
const PEAKS := {
	"fletcher_peak": Vector3i(560, 250, 110),
	"vogelsang_peak": Vector3i(330, 270, 100),
}
## The tent cabin sprites: three cuts of the same tent (door side, stove).
const TENTS := 3
const SNOW := Color("e4e8ea")
const SNOW_SHADE := Color("b8bec6")


func save_vogelsang() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(VG_OUT))
	_vg_write(fletcher_peak(), "fletcher_peak")
	_vg_write(vogelsang_peak(), "vogelsang_peak")
	for i in TENTS:
		_vg_pair("hsc_tent_%d" % i, hsc_tent(i))
	_vg_pair("dining_tent", dining_tent())
	_vg_write(hitch_rail(), "hitch_rail")
	_vg_write(pack_boxes(), "pack_boxes")
	_vg_write(bear_box(), "bear_box")
	_vg_write(restroom(), "restroom")
	_vg_write(steel_sign(), "junction_steel")
	_vg_write(camp_sign(), "camp_sign")
	for i in 3:
		_vg_write(snow_patch(i), "snow_patch_%d" % i)
		_vg_write(krummholz(i), "krummholz_%d" % i)


func _vg_pair(sprite_name: String, built: Array) -> void:
	_vg_write(built[0], sprite_name)
	_vg_write(built[1], sprite_name + "_glow")


func _vg_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(VG_OUT + sprite_name + ".png"))


# ---------------------------------------------------------------- peaks

## Fletcher Peak from the camp: not a spire but a wide, square-shouldered
## block, its north face in tiers of steep rock with ledges between, the
## summit a little east of center, a lower shoulder stepping down west
## toward Vogelsang Pass.
func fletcher_peak() -> Image:
	var size: Vector3i = PEAKS.fletcher_peak
	# [apex x, apex y, half-width at the foot, west ridge, east ridge, width
	# at the top, flare], back to front (see cathedral_peak()).
	var towers := [
		[470.0, 60.0, 120.0, 0.3, 0.5, 0.4, 1.4, 0.06],   # the ridge running on east
		[310.0, 14.0, 150.0, 0.3, 0.5, 0.42, 1.5, 0.06],  # the summit, a little east
		[100.0, 80.0, 110.0, 0.3, 0.45, 0.4, 1.4, 0.06],  # the west shoulder
		[232.0, 28.0, 215.0, 0.3, 0.42, 0.52, 1.6, 0.05], # the main block
		[200.0, 122.0, 190.0, 0.35, 0.4, 0.5, 1.4, 0.05], # the lower tier
	]
	return _massif(size.x, size.y, 1940, towers, 0.5, 6, 40)


## Vogelsang Peak from the north: a grey horn over Vogelsang Lake, its
## north-east side a long sweep of snow under the summit ridge.
func vogelsang_peak() -> Image:
	var size: Vector3i = PEAKS.vogelsang_peak
	var towers := [
		[250.0, 70.0, 90.0, 0.3, 0.45, 0.12, 1.0],    # the east ridge
		[90.0, 90.0, 80.0, 0.35, 0.4, 0.15, 1.0],     # the west ridge
		[196.0, 6.0, 150.0, 0.45, 0.3, 0.05, 0.9],    # the summit horn, tilted east
		[150.0, 140.0, 120.0, 0.35, 0.4, 0.2, 1.0],   # the lower buttress
	]
	return _massif(size.x, size.y, 1924, towers, 0.55, 0, 36, true)


## A granite massif from a list of towers, lit from the upper left like
## Cathedral Peak, in pale grey granodiorite, with snow lying in the shaded
## gullies ([param snow] how much: higher holds more), a few krummholz on
## the lower ledges, and a talus apron [param talus] px deep. With
## [param snowfield], a broad snowfield lies across the east face.
func _massif(w: int, h: int, sd: int, towers: Array, snow: float, trees: int, talus: int, snowfield := false) -> Image:
	var im := K.make(w, h)
	K.shadow(im, w / 2.0 + 6.0, h - 3.0, w / 2.0 - 10.0, 4.0, 0.3)
	# granodiorite: a touch paler and cooler than the Valley's granite
	var tone := FloraArt.ramp(["2c2c36", "42424e", "5e5e6a", "7c7c86", "9c9ca2", "bab8b4", "d6d2c8", "efebe0"])
	var foot := float(h - 6)
	var lit := PackedFloat32Array()
	lit.resize(w * h)
	lit.fill(-1.0)
	var owner := PackedInt32Array()
	owner.resize(w * h)
	owner.fill(-1)
	var fy := PackedFloat32Array()
	fy.resize(w * h)
	for ti in towers.size():
		var tw: Array = towers[ti]
		var ax: float = tw[0]
		var ay: float = tw[1]
		var hw: float = tw[2]
		for y in range(int(ay), h):
			var f := (y - ay) / (foot - ay)
			if f > 1.0:
				break
			var half := hw * (float(tw[5]) + (1.0 - float(tw[5])) * pow(f, float(tw[6])))
			var cap: float = tw[7] if tw.size() > 7 else 0.07 * (1.0 + float(tw[5]) * 3.0)
			half *= sqrt(clampf(f / cap, 0.04, 1.0))
			var jag := (vnoise(float(y) * 0.18, float(ti) * 7.0, sd) - 0.5) * 6.0 * f
			var west := ax - half + jag
			var east := ax + half + (vnoise(float(y) * 0.18, float(ti) * 7.0 + 3.0, sd) - 0.5) * 6.0 * f
			if y > int(foot) - 4:
				continue
			var rl := ax - half * float(tw[3]) + (vnoise(float(y) * 0.05, float(ti), sd + 3) - 0.5) * 4.0
			var rr := ax + half * float(tw[4]) + (vnoise(float(y) * 0.05, float(ti) + 9.0, sd + 4) - 0.5) * 4.0
			for x in range(maxi(0, int(west)), mini(w, int(east) + 1)):
				var v := 0.0
				if x < rl:
					v = 0.7 + (rl - x) / maxf(1.0, rl - west) * 0.1
				elif x <= rr:
					v = 0.6 - (x - rl) / maxf(1.0, rr - rl) * 0.16
				else:
					v = 0.4 - (x - rr) / maxf(1.0, east - rr) * 0.1
				v -= f * 0.06
				lit[y * w + x] = v
				owner[y * w + x] = ti
				fy[y * w + x] = f
	for x in w:
		var ragged := int(foot) - 4 - int(vnoise(x * 0.09, 5.0, sd) * 22.0 + K.hash2(x / 3, 1, sd) * 4.0)
		for y in range(ragged, h):
			lit[y * w + x] = -1.0
	for y in h:
		for x in w:
			var i := y * w + x
			var v := lit[i]
			if v < 0.0:
				continue
			var f := fy[i]
			var cx_ := float(x) + (vnoise(float(y) * 0.06, float(o_seed(x)), sd + 1) - 0.5) * 3.0
			var joint := vnoise(cx_ * 0.45, float(y) * 0.012, sd + 12)
			if absf(joint - 0.5) < 0.035 and vnoise(cx_ * 0.2, float(y) * 0.05, sd + 13) > 0.38:
				v -= 0.2
			# the tiers: long ledges across the face, lit on top
			var lrow := y + int(K.hash2(x / 14, 0, sd + 2) * 6.0)
			var ledge := K.hash2(x / 14, lrow / 18, sd + 2)
			if lrow % 18 == 0 and ledge > 0.55:
				v += 0.12
			elif lrow % 18 in [1, 2] and ledge > 0.55:
				v -= 0.14
			v += (vnoise(x * 0.3, y * 0.3, sd + 6) - 0.5) * 0.12
			var o := owner[i]
			if x > 0 and owner[i - 1] != o and owner[i - 1] >= 0:
				v -= 0.25
			var col := FloraArt.shade(tone, clampf(v, 0.0, 1.0), x, y)
			# black water streaks down the face
			if vnoise(x * 0.4, y * 0.02, sd + 5) > 0.7 and v < 0.55:
				col = col.lerp(STAIN, 0.42)
			# snow on the ledges and in the gullies
			# snow in narrow gullies down the face, thinning lower down
			var lies := vnoise(x * 0.5, y * 0.035, sd + 9)
			if f < snow and v < 0.55 and lies > 0.8 + f * 0.1:
				col = SNOW_SHADE if (v < 0.4 or K.hash2(x, y / 2, sd + 4) < 0.3) else SNOW
			if lrow % 18 == 0 and ledge > 0.55 and f < snow and K.hash2(x / 3, y, sd + 11) < 0.3:
				col = SNOW
			if snowfield:
				# the NE snowfield: a long tongue under the summit ridge
				var sx := 220.0 + (y - 60.0) * 0.35
				var half_w := 34.0 * (1.0 - absf(f - 0.45) * 1.6)
				var edge := (vnoise(y * 0.08, 2.0, sd) - 0.5) * 18.0 + (vnoise(x * 0.2, y * 0.2, sd + 30) - 0.5) * 10.0
				if absf(x - sx + edge) < half_w * (0.7 + vnoise(y * 0.05, 4.0, sd) * 0.4) and f > 0.12 and f < 0.72:
					col = SNOW_SHADE if x > sx + half_w * 0.4 else SNOW
					if K.hash2(x / 4, y / 2, sd + 21) < 0.04:
						col = col.darkened(0.12)
			if K.hash2(x, y, sd + 7) < 0.0015:
				col = LICHEN
			K.px(im, x, y, col)
	# krummholz whitebarks low on the ledges
	var green := FloraArt.ramp(["152a20", "1e3a28", "2a4c30", "3a6038", "4e7642"])
	for i in trees:
		var x := int(20 + K.hash2(i, 1, sd) * (w - 40))
		var y := int(h * 0.8 + K.hash2(i, 2, sd) * h * 0.14)
		if y >= h or lit[y * w + x] < 0.0:
			continue
		for k in 3:
			K.hline(im, x - 2 - k, y - 3 + k, 5 + k * 2, green[clampi(1 + k, 0, 4)])
	_talus(im, owner, w, h, talus, sd + 1)
	FloraArt.rim(im, 0.5)
	return im


# ---------------------------------------------------------------- camp

## A Vogelsang tent cabin: white canvas walls and a ridged canvas roof over
## a low plank platform, the door flap tied back on one side (cut
## [param variant]), a tin stovepipe through the roof at the back, and two
## plank steps up to the platform. About 14 by 12 feet.
func hsc_tent(variant: int) -> Array:
	windows.clear()
	glass_snap = null
	var w := 44
	var h := 42
	var sd := 1940 + variant * 17
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.4, 0.3)
	var canvas := _ramp(["66645a", "848276", "a2a094", "bcbaae", "d2d0c4", "e2e0d6", "f0eee6"])
	var deck_y := h - 7
	# the platform: planks seen end-on, a dark gap under it, stone piers
	for xx in range(1, w - 1):
		K.px(im, xx, deck_y, timber[4] if xx % 7 else timber[3])
		K.px(im, xx, deck_y + 1, timber[3])
		K.px(im, xx, deck_y + 2, timber[1])
	K.rect(im, 2, deck_y + 3, w - 4, 2, Color("1e1a18"))
	for px_ in [3, w / 2 - 1, w - 6]:
		K.rect(im, px_, deck_y + 3, 3, 2, granite[3])
		K.hline(im, px_, deck_y + 3, 3, granite[5])
	# the steps
	var door_left := variant % 2 == 0
	var dx := w / 2 - 6 if door_left else w / 2 + 6
	K.rect(im, dx - 4, deck_y + 3, 8, 1, timber[4])
	K.rect(im, dx - 5, deck_y + 4, 10, 1, timber[2])
	var wall_top := 18
	# the walls: canvas, lit on the left, the fabric slightly slack between
	# the frame poles
	for yy in range(wall_top, deck_y):
		for xx in range(3, w - 3):
			var u := float((xx - 3) % 13) / 13.0
			var lv := 0.78 - float(xx) / w * 0.22 - sin(u * PI) * 0.05 + (K.hash2(xx / 2, yy / 3, sd) - 0.5) * 0.05
			if (xx - 3) % 13 == 0:
				lv -= 0.16
			elif (xx - 3) % 13 == 1:
				lv += 0.06
			K.px(im, xx, yy, FloraArt.shade(canvas, clampf(lv, 0.0, 1.0), xx, yy))
	# dust and splash along the bottom of the walls
	for xx in range(3, w - 3):
		K.px(im, xx, deck_y - 1, canvas[3])
		if K.hash2(xx, 3, sd) < 0.5:
			K.px(im, xx, deck_y - 2, canvas[4])
	# the door: a dark opening with the flap tied back beside it
	var door_w := 8
	K.rect(im, dx - door_w / 2, wall_top + 4, door_w, deck_y - wall_top - 4, Color("2a2420"))
	K.rect(im, dx - door_w / 2 + 1, wall_top + 5, door_w - 2, deck_y - wall_top - 6, Color("3e3428"))
	var flap_x := dx + door_w / 2 if door_left else dx - door_w / 2 - 3
	for yy in range(wall_top + 3, deck_y):
		var widen := 1 if yy > wall_top + 9 else 0
		K.hline(im, flap_x, yy, 3 + widen, canvas[2] if yy % 4 else canvas[1])
	K.hline(im, flap_x - 1, wall_top + 10, 5, Color("6a4e30"))
	# lantern light through the open door at night
	windows.append([Rect2i(dx - door_w / 2 + 1, wall_top + 6, door_w - 2, 6), 0.4])
	# the roof: canvas over the ridge pole, seen from above and in front,
	# seams across it and the eaves overhanging the walls
	var top := 4
	for yy in range(top, wall_top + 1):
		var t := float(yy - top) / (wall_top - top)
		var inset := int((1.0 - t) * 4.0)
		for xx in range(inset, w - inset):
			var lv := 0.86 - t * 0.32 - float(xx) / w * 0.12 + (K.hash2(xx / 3, yy / 2, sd + 3) - 0.5) * 0.05
			if (yy - top) % 5 == 4:
				lv -= 0.07
			if (xx - inset) % 11 == 0:
				lv -= 0.06
			K.px(im, xx, yy, FloraArt.shade(canvas, clampf(lv, 0.0, 1.0), xx, yy))
	K.hline(im, 4, top, w - 8, canvas[6])
	K.hline(im, 4, top + 1, w - 8, canvas[4])
	# the eave's hem, and its shade on the wall below
	for xx in w:
		K.px(im, xx, wall_top + 1, canvas[2])
	shade(im, 3, wall_top + 2, w - 6, 4, Color("1e1834"), 1.0, 0.0, 0.35)
	# guy ropes to stakes at the corners
	K.vline(im, 1, wall_top, deck_y - wall_top, Color("8a7a5a"))
	K.vline(im, w - 2, wall_top, deck_y - wall_top, Color("8a7a5a"))
	# the stovepipe, out the back of the roof
	_stovepipe(im, w - 11 if door_left else 11, 0, 7)
	K.outline(im, Color("2a2420"))
	glass_snap = im.duplicate()
	var glow := _glow_image(im, w, h)
	return [im, glow]


## The dining tent joined to the stone kitchen: a long white canvas hall on
## a plank deck (the guests' tables inside) and, on its west end, the low
## kitchen of mortared local granite with a shake roof and its own stack.
func dining_tent() -> Array:
	windows.clear()
	glass_snap = null
	var w := 150
	var h := 66
	var sd := 1941
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.6, 0.3)
	var kitchen_w := 50
	# --- the stone kitchen, on the left
	var k_top := 26
	stone_wall(im, 1, k_top, kitchen_w, h - k_top - 3, sd, 0.5, 4, 3, true)
	# its shake roof
	var shakes := _ramp(["2a2622", "3e3832", "564e44", "6e6456", "887c6a", "a49882"])
	for yy in range(8, k_top + 1):
		var t := float(yy - 8) / (k_top - 8)
		var inset := int((1.0 - t) * 5.0)
		for xx in range(inset, kitchen_w + 2 - inset):
			var lv := 0.7 - t * 0.35 - float(xx) / kitchen_w * 0.15
			if (yy - 8) % 3 == 2:
				lv -= 0.12
			if K.hash2(xx / 3, (yy - 8) / 3, sd + 5) < 0.12:
				lv -= 0.08
			K.px(im, xx, yy, FloraArt.shade(shakes, clampf(lv, 0.0, 1.0), xx, yy))
	K.hline(im, 2, k_top + 1, kitchen_w, shakes[0])
	shade(im, 1, k_top + 2, kitchen_w, 4, Color("1e1834"), 1.0, 0.0, 0.4)
	# a chimney of the same stone
	stone_wall(im, 10, 0, 8, 12, sd + 3, 0.5, 3, 2, false)
	K.hline(im, 9, 0, 10, granite[5])
	# the kitchen's window, warm at night, and its back door
	K.window(im, 30, k_top + 9, 10, 8, timber[1], Color("2a3440"), Color(0, 0, 0, 0), Color(0, 0, 0, 0), false)
	windows.append([Rect2i(31, k_top + 10, 8, 6), 1.0])
	plank_door(im, 14, h - 4, 15, sd + 9, 8)
	# --- the dining tent, on the right
	var x0 := kitchen_w - 2
	var tw := w - x0 - 1
	var canvas := _ramp(["6a6656", "8a8572", "aaa48e", "c6c0a8", "dcd7c2", "ece8d8", "fbf9f0"])
	var wall_top := 30
	var deck_y := h - 6
	for yy in range(wall_top, deck_y):
		for xx in range(x0, x0 + tw):
			var u := float((xx - x0) % 14) / 14.0
			var lv := 0.8 - float(xx - x0) / tw * 0.2 - sin(u * PI) * 0.05 + (K.hash2(xx / 2, yy / 3, sd) - 0.5) * 0.05
			if (xx - x0) % 14 == 0:
				lv -= 0.14
			K.px(im, xx, yy, FloraArt.shade(canvas, clampf(lv, 0.0, 1.0), xx, yy))
	# roll-up windows along the front, lit at suppertime
	for wx in range(x0 + 8, x0 + tw - 10, 16):
		if absi(wx - (x0 + tw / 2)) < 9:
			continue
		K.rect(im, wx, wall_top + 7, 9, 7, Color("3a342a"))
		K.rect(im, wx + 1, wall_top + 8, 7, 5, Color("4c4436"))
		K.hline(im, wx - 1, wall_top + 5, 11, canvas[3])
		K.hline(im, wx - 1, wall_top + 6, 11, canvas[2])
		windows.append([Rect2i(wx + 1, wall_top + 8, 7, 5), 1.0])
	# the double door in the middle, under a little sign
	var dcx := x0 + tw / 2
	K.rect(im, dcx - 6, wall_top + 6, 12, deck_y - wall_top - 6, Color("2a2420"))
	K.rect(im, dcx - 5, wall_top + 7, 10, deck_y - wall_top - 8, Color("43382a"))
	windows.append([Rect2i(dcx - 5, wall_top + 8, 10, 8), 0.8])
	K.hline(im, dcx - 7, deck_y - 1, 14, canvas[2])
	# the roof, ridged canvas over the hall
	var top := 6
	for yy in range(top, wall_top + 1):
		var t := float(yy - top) / (wall_top - top)
		var inset := int((1.0 - t) * 5.0)
		for xx in range(x0 + inset, x0 + tw - inset):
			var u := float((xx - x0) % 14) / 14.0
			var lv := 0.84 - t * 0.32 - cos(u * PI) * (0.1 + t * 0.1) - float(xx - x0) / tw * 0.08
			lv += (K.hash2(xx / 3, yy / 2, sd + 4) - 0.5) * 0.05
			if (yy - top) % 6 == 5:
				lv -= 0.07
			var col := FloraArt.shade(canvas, clampf(lv, 0.0, 1.0), xx, yy)
			if (xx - x0) % 14 == 0:
				col = canvas[mini(6, roundi(lv * 6.0) + 1)]
			K.px(im, xx, yy, col)
	K.hline(im, x0 + 6, top, tw - 12, canvas[6])
	K.hline(im, x0 + 6, top + 1, tw - 12, canvas[3])
	for xx in range(x0, x0 + tw):
		K.px(im, xx, wall_top + 1, canvas[2])
	shade(im, x0, wall_top + 2, tw, 4, Color("1e1834"), 1.0, 0.0, 0.35)
	# the deck along the front with a step up to the door
	for xx in range(x0, w - 1):
		K.px(im, xx, deck_y, timber[4] if (xx % 9) else timber[3])
		K.px(im, xx, deck_y + 1, timber[2])
		K.px(im, xx, deck_y + 2, timber[0])
	K.rect(im, dcx - 7, deck_y + 3, 14, 2, timber[3])
	K.hline(im, dcx - 7, deck_y + 3, 14, timber[5])
	_stovepipe(im, x0 + tw - 18, 0, 10)
	sign_board(im, dcx, wall_top - 10, "DINING")
	K.outline(im, Color("2a2420"))
	glass_snap = im.duplicate()
	var glow := _glow_image(im, w, h)
	return [im, glow]


## The packers' hitch rail: a peeled lodgepole rail on three posts, worn
## bare ground under it, where the mule string ties up to unload.
func hitch_rail() -> Image:
	var w := 104
	var h := 24
	var sd := 1942
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 3.0, w / 2.0 - 2.0, 2.2, 0.28)
	for px_ in [4, w / 2 - 1, w - 7]:
		post(im, px_, 6, h - 8, sd + px_, 3)
		K.hline(im, px_, 5, 3, timber[4])
	for xx in range(2, w - 2):
		var t := 0.6 + (K.hash2(xx / 5, 1, sd) - 0.5) * 0.2
		K.px(im, xx, 8, Color("c8b48c").darkened(0.1 * (1.0 - t)))
		K.px(im, xx, 9, Color("a08a64"))
		K.px(im, xx, 10, Color("6e5a40"))
	# a lead rope or two left knotted on the rail
	for rx in [22, 70]:
		K.vline(im, rx, 11, 5, Color("8a6a3a"))
		K.px(im, rx + 1, 15, Color("8a6a3a"))
	K.outline(im, Color("231a16"))
	return im


## Pack boxes, unloaded and stacked: two wooden panniers with rope handles
## and a canvas-wrapped load on top, the week's food come up from Tuolumne.
func pack_boxes() -> Image:
	var w := 34
	var h := 28
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.0, 0.3)
	K.crate(im, 2, 12, 14, 13, Color("7a5a38"))
	K.crate(im, 17, 12, 14, 13, Color("6e5032"))
	for cx in [9, 24]:
		K.hline(im, cx - 2, 15, 4, Color("c8b48c"))
	# the manty: a load wrapped in canvas and roped
	K.ellipse(im, 16, 9, 11, 6, Color("c6c0a8"))
	K.ellipse(im, 14, 7, 7, 3, Color("e2dcc6"))
	K.vline(im, 12, 4, 10, Color("8a6a3a"))
	K.vline(im, 20, 4, 10, Color("8a6a3a"))
	K.outline(im, Color("231a16"))
	return im


## A steel bear box: brown-painted steel, a latch bar across the lid's lip.
func bear_box() -> Image:
	var w := 34
	var h := 22
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.0, 0.3)
	var steel := _ramp(["2a2018", "3e3024", "56432f", "6e573c", "88704e"])
	K.rect(im, 2, 8, w - 4, h - 11, steel[2])
	K.rect(im, 2, 8, w - 4, 2, steel[3])
	K.rect(im, 1, 4, w - 2, 5, steel[3])
	K.hline(im, 1, 4, w - 2, steel[4])
	K.hline(im, 1, 8, w - 2, steel[0])
	K.rect(im, w / 2 - 4, 9, 8, 2, Color("9a9a9a"))
	K.hline(im, 4, h - 4, w - 8, steel[1])
	K.outline(im, Color("1e1814"))
	return im


## The camp's small restroom: a plank hut with a shed roof and a vent stack.
func restroom() -> Image:
	var w := 34
	var h := 44
	var sd := 1943
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.2, 0.3)
	board_wall(im, 2, 18, w - 4, h - 21, sd, 3)
	var shakes := _ramp(["2a2622", "3e3832", "564e44", "6e6456", "887c6a", "a49882"])
	for yy in range(8, 19):
		for xx in range(0, w):
			var lv := 0.7 - float(yy - 8) / 10.0 * 0.3 - float(xx) / w * 0.15
			if (yy - 8) % 3 == 2:
				lv -= 0.12
			K.px(im, xx, yy, FloraArt.shade(shakes, clampf(lv, 0.0, 1.0), xx, yy))
	shade(im, 2, 19, w - 4, 3, Color("1e1834"), 1.0, 0.0, 0.4)
	plank_door(im, w / 2, h - 4, 16, sd + 2, 8)
	K.vline(im, w - 8, 0, 9, iron[2])
	K.vline(im, w - 7, 0, 9, iron[1])
	K.outline(im, Color("2a2420"))
	return im


## The steel trail sign at the camp's junction: stamped steel plates on a
## steel post, as the park uses in the wilderness, with the miles.
func steel_sign() -> Image:
	var w := 150
	var h := 44
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, 6.0, 1.6, 0.3)
	var steel := _ramp(["2a2a2c", "45464a", "64666a", "8a8c8e", "aeb0b0", "cfd0cc"])
	K.rect(im, w / 2 - 1, 4, 3, h - 6, steel[2])
	K.vline(im, w / 2 - 1, 4, h - 6, steel[4])
	var plates := [["TUOLUMNE MDWS 7.2", 3, -1], ["MERCED LAKE 7.6", 11, 1], ["VOGELSANG PASS", 19, 1], ["EVELYN LAKE", 27, -1]]
	for p: Array in plates:
		var label: String = p[0]
		var y: int = p[1]
		var dir: int = p[2]
		var bw := K.text_width(label) + 4
		var x := w / 2 - bw + 1 if dir < 0 else w / 2 + 1
		K.rect(im, x, y, bw, 7, steel[3])
		K.hline(im, x, y, bw, steel[5])
		K.hline(im, x, y + 6, bw, steel[1])
		K.text(im, x + 2, y + 1, label, Color("26282a"), Color(0, 0, 0, 0))
	K.outline(im, Color("1e1e20"))
	return im


## The camp's own routed sign by the trail in: brown board, cream letters.
func camp_sign() -> Image:
	var w := 80
	var h := 30
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 2.0, 2.0, 0.3)
	for px_ in [8, w - 11]:
		post(im, px_, 4, h - 7, 1944 + px_, 3)
	var bx := 3
	var by := 5
	var bw := w - 6
	var bh := 14
	for yy in bh:
		for xx in bw:
			var t := 0.42 + (K.hash2(xx / 4, yy, 1945) - 0.5) * 0.12 - float(xx) / bw * 0.1
			K.px(im, bx + xx, by + yy, timber[clampi(roundi(t * 5.0), 0, 5)])
	K.hline(im, bx, by, bw, timber[4])
	K.hline(im, bx, by + bh - 1, bw, timber[0])
	var cream := Color("ecdcb2")
	var cut := Color("2c1b12")
	K.text_centered(im, bx, bw, by + 2, "VOGELSANG", cream, cut)
	K.text_centered(im, bx, bw, by + 8, "HIGH SIERRA CAMP", Color("d0bc8c"), cut)
	K.outline(im, Color("231a16"))
	return im


## A late snow patch lying in a hollow: sun-cupped white, blue in the cups
## and along its shaded lower edge, dirty at the rim where it melts back.
func snow_patch(variant: int) -> Image:
	var w := 56 + variant * 14
	var h := 18 + variant * 4
	var sd := 1950 + variant
	var im := K.make(w, h)
	var cx := w / 2.0
	var cy := h / 2.0
	for y in h:
		for x in w:
			var dx := (x + 0.5 - cx) / (w / 2.0 - 1.0)
			var dy := (y + 0.5 - cy) / (h / 2.0 - 1.0)
			var r := dx * dx + dy * dy + (vnoise(x * 0.15, y * 0.3, sd) - 0.5) * 0.7
			if r > 1.0:
				continue
			var col := SNOW
			if dy > 0.35 or K.hash2(x / 3, y / 2, sd) < 0.12:
				col = SNOW_SHADE
			if r > 0.82:
				col = Color("9aa4a8")
			K.px(im, x, y, col)
	return im


## Whitebark pine krummholz: at 10,000 feet the wind and snow keep the pines
## to low, dense mats, dark green, with silver dead limbs poking out of the
## windward side.
func krummholz(variant: int) -> Image:
	var w := 40 + variant * 8
	var h := 22 + variant * 2
	var sd := 1960 + variant
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 3.0, w / 2.0 - 2.0, 2.4, 0.3)
	var green := FloraArt.ramp(["10201a", "182e22", "22402c", "2e5236", "3e6440", "52784c"])
	for y in h - 3:
		for x in w:
			var dx := (x + 0.5 - w / 2.0) / (w / 2.0 - 1.0)
			var top := 0.25 + vnoise(x * 0.25, 1.0, sd) * 0.5
			var dy := float(h - 4 - y) / (h - 5.0)
			if dy > (1.0 - dx * dx) * (0.6 + top * 0.6) or dy < 0.0:
				continue
			var lv := 0.75 - dy * 0.1 - dx * 0.3 - (1.0 - dy) * 0.3 + (K.hash2(x / 2, y / 2, sd) - 0.5) * 0.35
			K.px(im, x, y, FloraArt.shade(green, clampf(lv, 0.0, 1.0), x, y))
	# silver snags out of the west side
	for i in 2 + variant:
		var x := int(3 + K.hash2(i, 1, sd) * w * 0.4)
		var y := int(h * 0.3 + K.hash2(i, 2, sd) * h * 0.3)
		K.hline(im, x - 2, y, 4, Color("c8c0b0"))
		K.px(im, x - 3, y - 1, Color("a8a090"))
	K.outline(im, Color("0e1612"))
	return im
