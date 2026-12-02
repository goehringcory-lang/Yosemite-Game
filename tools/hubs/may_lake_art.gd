extends "res://tools/hubs/tuolumne_art.gd"
## May Lake High Sierra Camp pixel art, in the Tuolumne buildings' style
## (tuolumne_art.gd: the same canvas, timber and granite ramps, light from
## the upper left, a dark rim). Drawn from photographs and accounts of the
## camp on the lake's east shore, under Mount Hoffmann:
##
## - the guest tent cabins: white canvas, weathered toward grey, stretched
##   over a timber frame on a raised plank platform, a plank door in a wood
##   frame, a black stovepipe through the roof (the cabins have wood stoves),
##   set among granite boulders;
## - the camp's heart: the small rough-granite kitchen of 1938 with the big
##   canvas dining tent joined to it (the canvas comes down each September,
##   leaving the stone), with the little store counter inside;
## - a brown-stained wood shower house set back from the shore, canvas staff
##   tents behind the kitchen, the hitching rail where the mule strings are
##   unloaded, the campfire ring with its log benches;
## - the lot's vault toilet, the routed trail signs, the "No swimming,
##   domestic water supply" sign;
## - mountain hemlocks, the camp's signature tree: dark, dense, blue-green,
##   with a drooping leader and drooping branch tips.
##
## Written to assets/sprites/may_lake/ at the art's 16px scale;
## tools/hubs/rebuild_may_lake.sh moves them onto the 32px grid. (Until
## 2026-12 these were drawn at the final size and never doubled, so the camp
## looked finer-pixelled and smaller than every other one; the buildings and
## props are now drawn at 16px like Vogelsang's and Sunrise's.)

const ML_OUT := "res://assets/sprites/may_lake/"
## Every picture this file writes (rebuild_may_lake.sh upgrades exactly these).
const ML_FILES := ["hsc_tent_0", "hsc_tent_1", "hsc_tent_2", "hsc_tent_3", "dining_kitchen", "dining_kitchen_glow",
	"shower_house", "staff_tent_0", "staff_tent_1", "hitch_rail", "fire_ring", "vault_toilet", "camp_sign",
	"trail_sign", "water_sign", "dinner_triangle", "tree_mountain_hemlock_a", "tree_mountain_hemlock_b",
	"tree_mountain_hemlock_c", "hay_bales"]

var canvas: Array[Color] = []
var canvas_grey: Array[Color] = []


func _init() -> void:
	super._init()
	canvas = _ramp(["5e5a50", "7e7a6c", "a29e8c", "c2bea8", "d8d4c0", "ebe8d8", "f8f6ec"])
	canvas_grey = _ramp(["565450", "74726a", "969288", "b4b0a4", "ccc8bc", "e0ddd2", "efede4"])


func save_may_lake() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ML_OUT))
	for v in 4:
		_ml_write(hsc_tent(v), "hsc_tent_%d" % v)
	var dk := dining_kitchen()
	_ml_write(dk[0], "dining_kitchen")
	_ml_write(dk[1], "dining_kitchen_glow")
	_ml_write(shower_house(), "shower_house")
	_ml_write(staff_tent(0), "staff_tent_0")
	_ml_write(staff_tent(1), "staff_tent_1")
	_ml_write(hitch_rail(), "hitch_rail")
	_ml_write(fire_ring(), "fire_ring")
	_ml_write(vault_toilet(), "vault_toilet")
	_ml_write(camp_sign(), "camp_sign")
	_ml_write(trail_sign(), "trail_sign")
	_ml_write(water_sign(), "water_sign")
	_ml_write(dinner_triangle(), "dinner_triangle")
	_ml_write(hay_bales(), "hay_bales")
	for v in 3:
		_ml_write(mountain_hemlock(v), "tree_mountain_hemlock_" + ["a", "b", "c"][v])


func _ml_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(ML_OUT + sprite_name + ".png"))


# ---------------------------------------------------------------- canvas

## Canvas stretched on a frame: cream (or grey) cloth, a little darker
## toward the shaded right and the ground, faint seams where the panels are
## sewn, a hint of the frame studs behind, and dirt splashed up the hem.
func canvas_wall(im: Image, x: int, y: int, w: int, h: int, sd: int, ramp: Array[Color], studs := 10) -> void:
	for yy in h:
		for xx in w:
			var t := 0.7 - float(xx) / w * 0.22 + (0.5 - float(yy) / h) * 0.1
			t += (K.hash2((x + xx) / 2, (y + yy) / 3, sd) - 0.5) * 0.07
			# the cloth hangs a little slack between the studs
			if studs > 0:
				var u := float(xx % studs) / studs
				t -= sin(u * PI) * 0.05
				if xx % studs == 0:
					t += 0.06
			var col := FloraArt.shade(ramp, clampf(t, 0.0, 1.0), x + xx, y + yy)
			# dust splashed up the bottom
			if yy >= h - 2 and K.hash2(x + xx, y + yy, sd + 3) < 0.55:
				col = col.lerp(Color("8a7458"), 0.4)
			K.px(im, x + xx, y + yy, col)


## A canvas roof seen from the front: the cloth over its rafters from the
## eave up to the ridge, each bay sagging, sewn seams across it, rain stains
## running toward the eave, and the ridge pole along the top.
func canvas_roof(im: Image, x: int, top: int, w: int, eave: int, sd: int, ramp: Array[Color], inset := 5, bay_w := 10) -> void:
	var stain := Color("6e6450")
	for yy in range(top, eave):
		var t := float(yy - top) / maxf(1.0, eave - top)
		var ins := int((1.0 - t) * inset)
		for xx in range(ins, w - ins):
			var u := float(xx % bay_w) / bay_w
			var lv := 0.8 - t * 0.28 - cos(u * PI) * (0.1 + t * 0.12) - float(xx) / w * 0.14
			lv += (K.hash2((x + xx) / 3, yy / 2, sd) - 0.5) * 0.06
			if (yy - top) % 6 == 5:
				lv -= 0.07
			var col := FloraArt.shade(ramp, clampf(lv, 0.0, 1.0), x + xx, yy)
			if xx % bay_w == 0:
				col = ramp[mini(6, roundi(lv * 6.0) + 1)]
			if t > 0.4 and K.hash2(x + xx, sd, 41) < 0.2 and K.hash2(x + xx, yy / 3, sd + 9) < (t - 0.35) * 1.3:
				col = col.lerp(stain, 0.2)
			K.px(im, x + xx, yy, col)
	K.hline(im, x + inset + 1, top, w - inset * 2 - 2, ramp[6])
	K.hline(im, x + inset + 1, top + 1, w - inset * 2 - 2, ramp[2])
	# the eave: a lit lip and the shadow it throws on the wall below
	K.hline(im, x, eave, w, ramp[5])
	K.hline(im, x, eave + 1, w, ramp[1])


## The raised platform the tents stand on: a plank deck, its front face and
## the short posts and stones under it.
func platform(im: Image, x: int, y: int, w: int, sd: int) -> void:
	for xx in w:
		K.px(im, x + xx, y, timber[5] if (xx % 7) else timber[4])
		K.px(im, x + xx, y + 1, timber[3])
		K.px(im, x + xx, y + 2, timber[1])
	for px_ in [x + 2, x + w / 2, x + w - 3]:
		K.vline(im, px_, y + 3, 2, timber[0])
		K.px(im, px_ - 1, y + 4, granite[3])
		K.px(im, px_ + 1, y + 4, granite[2])
	shade(im, x, y + 3, w, 2, Color("1e1834"), 1.0, 0.0, 0.35)


# ---------------------------------------------------------------- tents

## A guest tent cabin: four cots inside, a wood stove. White canvas going
## grey with the seasons, on a plank platform among the boulders.
## [param v] varies the weathering, the door side and the little things
## left on the porch. Drawn at 16px like the other camps' tent cabins
## (Vogelsang's, Sunrise's), so it comes out about the same size.
func hsc_tent(v: int) -> Image:
	var w := 44
	var h := 42
	var sd := 1938 + v * 17
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.4, 0.32)
	var ramp: Array[Color] = canvas if v % 2 == 0 else canvas_grey
	var deck := h - 6
	var wall_top := deck - 14
	# canvas walls on the frame, the corner posts showing at the ends
	canvas_wall(im, 2, wall_top, w - 4, deck - wall_top, sd, ramp, 8)
	post(im, 2, wall_top, deck - wall_top, sd, 2)
	post(im, w - 4, wall_top, deck - wall_top, sd + 1, 2)
	# the roof, its fly reaching a little past the walls
	canvas_roof(im, 1, 6, w - 2, wall_top - 1, sd + 2, ramp, 5, 10)
	# the door in its wood frame, and a screened window on the other side
	var door_x := 13 if v % 2 == 0 else w - 14
	K.rect(im, door_x - 5, deck - 12, 10, 12, timber[1])
	plank_door(im, door_x, deck, 11, sd + 500, 8)
	var win_x := w - 15 if v % 2 == 0 else 7
	K.rect(im, win_x - 1, wall_top + 3, 9, 7, timber[3])
	K.rect(im, win_x, wall_top + 4, 7, 5, Color("3a3e40"))
	for k in 7:
		for j in 5:
			if (k + j) % 3 == 0:
				K.px(im, win_x + k, wall_top + 4 + j, Color("5a6064"))
	# a canvas flap rolled up over the window
	K.hline(im, win_x - 1, wall_top + 1, 9, ramp[5])
	K.hline(im, win_x - 1, wall_top + 2, 9, ramp[2])
	platform(im, 0, deck, w, sd)
	_stovepipe(im, w - 10 if v % 2 == 0 else 10, 0, 9)
	# what the guests leave out: a towel on the rail, boots by the step
	if v == 1 or v == 2:
		var tx := door_x + (7 if v % 2 == 0 else -10)
		K.rect(im, tx, wall_top + 2, 3, 6, Color("3a6a8a") if v == 1 else Color("a84a3a"))
		K.vline(im, tx, wall_top + 2, 6, Color("2a4a62") if v == 1 else Color("7a3428"))
	if v == 3 or v == 0:
		K.rect(im, door_x + 6, deck - 3, 2, 3, Color("4a3424"))
		K.rect(im, door_x + 9, deck - 3, 2, 3, Color("4a3424"))
	# a boulder half behind one corner, as they stand in the rocks
	boulder(im, 4 if v % 2 else w - 5, h - 5, 3.5, 3.0, sd + 9)
	K.outline(im, Color("2a2420"))
	return im


## A staff tent behind the kitchen: the same canvas, smaller and plainer,
## with a clothesline.
func staff_tent(v: int) -> Image:
	var w := 34
	var h := 38
	var sd := 1950 + v * 7
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.0, 0.3)
	var ramp: Array[Color] = canvas_grey if v == 0 else canvas
	var deck := h - 6
	var wall_top := deck - 12
	canvas_wall(im, 2, wall_top, w - 4, deck - wall_top, sd, ramp, 8)
	canvas_roof(im, 1, 5, w - 2, wall_top - 1, sd + 2, ramp, 5, 9)
	# a canvas door flap tied back
	var dx := w / 2
	K.rect(im, dx - 3, deck - 10, 6, 10, Color("2a2622"))
	K.vline(im, dx - 4, deck - 10, 10, ramp[5])
	K.vline(im, dx + 3, deck - 10, 10, ramp[2])
	platform(im, 0, deck, w, sd)
	if v == 1:
		_stovepipe(im, w - 8, 0, 8)
	else:
		# a line of drying dish towels
		K.hline(im, 2, wall_top - 2, w - 4, Color("4a3a2e"))
		for tx in [4, 10, 22]:
			K.rect(im, tx, wall_top - 1, 3, 4, Color("e8e4d8") if tx != 10 else Color("c85a4a"))
	K.outline(im, Color("2a2420"))
	return im


## The kitchen of rough local granite (1938), low and solid under a shake
## roof with its stone chimney, and the big canvas dining tent joined to its
## lake side: canvas walls with screened windows rolled open, a plank deck
## and steps at the door, where the camp eats family style, and where the
## little counter sells lemonade, candy and trail lunches. [sprite, glow].
func dining_kitchen() -> Array:
	windows.clear()
	glass_snap = null
	var w := 150
	var h := 68
	var sd := 1938
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.6, 0.3)
	var tent_w := 100
	var deck := h - 6
	# --- the stone kitchen, behind and to the right
	var kx := tent_w - 4
	var kw := w - kx - 1
	var k_top := 27
	# its shake roof, low pitched
	var shake := ["2a2622", "3e3832", "564e44", "6e6456", "887c6a", "a49882"]
	var base_roof := roof
	roof = _ramp(shake)
	_vb_roof(im, kx - 2, 13, kw + 3, k_top - 13, sd + 200, 0.18)
	roof = base_roof
	stone_wall(im, kx, k_top, kw, deck - k_top + 2, sd + 100, 0.55, 4, 2, true)
	# a heavy timber lintel over the back door, and a small screened window
	var bdx := kx + kw / 2 + 6
	beam(im, bdx - 6, k_top + 8, 12, sd + 3, 2)
	plank_door(im, bdx, deck + 2, 12, sd + 600, 8)
	_vb_window(im, kx + 7, k_top + 6, 7, 6, true, sd + 31)
	# the stone chimney, smoke-stained at the top
	var cx := kx + kw - 11
	stone_wall(im, cx - 4, 2, 8, 20, sd + 120, 0.45, 3, 2, false)
	K.rect(im, cx - 5, 1, 10, 2, granite[5])
	K.hline(im, cx - 3, 3, 6, Color("2a2420"))
	# a lean-to of firewood against the stone
	for row in 3:
		for k in 4:
			var ex := kx + kw - 15 + k * 3
			var ey := deck - 3 - row * 3
			K.px(im, ex, ey, Color("c8a272"))
			K.px(im, ex + 1, ey, Color("8a6440"))
			K.px(im, ex, ey + 1, Color("6a4a2e"))
	# --- the dining tent, in front and to the left
	var t_wall_top := deck - 17
	canvas_roof(im, 0, 10, tent_w, t_wall_top - 1, sd + 2, canvas, 6, 11)
	canvas_wall(im, 2, t_wall_top + 1, tent_w - 4, deck - t_wall_top - 1, sd + 5, canvas, 11)
	# the frame posts at each bay
	for bx in range(2, tent_w - 2, 22):
		post(im, bx, t_wall_top + 1, deck - t_wall_top - 1, sd + bx, 2)
	# screened windows with their canvas flaps rolled up above them
	for wx in [8, 25, 64, 81]:
		K.rect(im, wx, t_wall_top + 4, 11, 7, Color("2e3234"))
		for k in 11:
			for j in 7:
				if (k + j) % 3 == 0:
					K.px(im, wx + k, t_wall_top + 4 + j, Color("4a5054"))
		K.hline(im, wx - 1, t_wall_top + 1, 13, canvas[5])
		K.hline(im, wx - 1, t_wall_top + 2, 13, canvas[3])
		K.hline(im, wx - 1, t_wall_top + 3, 13, canvas[1])
		K.hline(im, wx, t_wall_top + 11, 11, Color("6a5a40"))
		# the warm light of dinner through the screens at dusk
		_register(im, Rect2i(wx, t_wall_top + 4, 11, 7), 0.85)
	# the door at the middle, a screen door on a plank deck with steps
	var ddx := tent_w / 2
	K.rect(im, ddx - 6, deck - 13, 12, 13, timber[1])
	plank_door(im, ddx, deck, 12, sd + 500, 9)
	for yy in range(deck - 11, deck - 2, 2):
		K.hline(im, ddx - 3, yy, 6, Color("3a3430"))
	for xx in range(0, tent_w + 2):
		K.px(im, xx, deck, timber[4] if (xx % 9) else timber[3])
		K.px(im, xx, deck + 1, timber[2])
		K.px(im, xx, deck + 2, timber[0])
	K.rect(im, ddx - 6, deck + 3, 12, 2, timber[3])
	K.hline(im, ddx - 6, deck + 3, 12, timber[5])
	# the lamps by the door, and the camp's board over it
	K.lantern(im, ddx - 10, t_wall_top + 2)
	K.lantern(im, ddx + 9, t_wall_top + 2)
	sign_board(im, ddx, t_wall_top - 8, "MAY LAKE")
	_stovepipe(im, 18, 4, 9)
	K.outline(im, Color("2a2420"))
	var glow := _glow_image(im, w, h)
	return [im, glow]


## The shower house: a small brown-stained board-and-batten building with a
## low shake roof, a vent, and two plank doors.
func shower_house() -> Image:
	var w := 44
	var h := 36
	var sd := 1960
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.0, 0.3)
	var wall_top := 15
	var base_roof := roof
	roof = _ramp(["2a2622", "3e3832", "564e44", "6e6456", "887c6a", "a49882"])
	_vb_roof(im, 0, 4, w, wall_top - 4, sd + 2, 0.2)
	roof = base_roof
	board_wall(im, 1, wall_top, w - 2, h - wall_top - 3, sd, 2)
	stone_wall(im, 1, h - 4, w - 2, 2, sd + 9, 0.5, 2, 1, true)
	plank_door(im, 12, h - 3, 12, sd + 500, 8)
	plank_door(im, w - 12, h - 3, 12, sd + 501, 8)
	# small high vents under the eave
	for vx in [19, 23]:
		K.rect(im, vx, wall_top + 2, 2, 2, Color("2a2420"))
	K.rect(im, w / 2 - 1, 0, 2, 4, iron[2])
	K.hline(im, w / 2 - 2, 0, 4, iron[3])
	K.outline(im, Color("231a16"))
	return im


## The vault toilet at the trailhead lot: a squat brown building of split-face
## block with a vent stack and a wooden screen in front of the door.
func vault_toilet() -> Image:
	var w := 26
	var h := 32
	var sd := 1972
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 1.8, 0.3)
	var wall_top := 12
	var base_roof := roof
	roof = _ramp(["2a2622", "3a3430", "4e4640", "665c52", "807466", "9a8c7c"])
	_vb_roof(im, 0, 3, w, wall_top - 3, sd + 2, 0.24)
	roof = base_roof
	board_wall(im, 1, wall_top, w - 2, h - wall_top - 2, sd, 2, Color(0.35, 0.25, 0.18, 0.25))
	plank_door(im, w / 2, h - 2, 13, sd + 500, 8)
	# the vent stack
	K.rect(im, w - 7, 0, 2, 5, Color("2a2622"))
	K.vline(im, w - 7, 0, 5, Color("4a443e"))
	K.outline(im, Color("231a16"))
	return im


# ---------------------------------------------------------------- props

## A log hitching rail where the packers tie the mules to unload, with a
## salt-worn post at each end and pack boxes stacked by it.
func hitch_rail() -> Image:
	var w := 56
	var h := 18
	var sd := 1990
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 2.0, 1.6, 0.3)
	for px_ in [2, w / 2 - 1, w - 5]:
		post(im, px_, 5, h - 7, sd + px_, 2)
	for xx in range(1, w - 1):
		var idx := 4 if xx % 11 else 3
		K.px(im, xx, 5, timber[idx])
		K.px(im, xx, 6, timber[1])
	# rope tie marks worn into the rail
	for rx in [11, 18, 37, 44]:
		K.px(im, rx, 6, Color("c8b48a"))
	# wooden pack boxes (panniers) stacked by the rail
	for b: Array in [[6, 11], [13, 11], [9, 7]]:
		K.crate(im, b[0], b[1], 7, 5, Color("8a6a46"))
	K.outline(im, Color("231a16"))
	return im


## Bales of hay and a sack of feed for the mules, under a tarp corner.
func hay_bales() -> Image:
	var w := 34
	var h := 18
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 1.6, 0.3)
	var hay := _ramp(["6a5a2a", "8a7638", "a8924a", "c4ac5e", "dcc678"])
	for b: Array in [[1, 7, 14, 8], [15, 7, 14, 8], [8, 1, 14, 7]]:
		for yy in b[3]:
			for xx in b[2]:
				var t: float = 0.7 - float(xx) / float(b[2]) * 0.3 + (K.hash2(int(b[0]) + xx, int(b[1]) + yy, 77) - 0.5) * 0.3
				K.px(im, b[0] + xx, b[1] + yy, hay[clampi(roundi(t * 4.0), 0, 4)])
		# the twine
		K.vline(im, b[0] + 4, b[1], b[3], Color("8a5a3a"))
		K.vline(im, b[0] + b[2] - 5, b[1], b[3], Color("8a5a3a"))
	K.rect(im, 29, 9, 4, 6, Color("c8bca0"))
	K.hline(im, 29, 9, 4, Color("e0d6bc"))
	K.outline(im, Color("2a2420"))
	return im


## The campfire ring by the shore: a ring of granite blocks round the ashes,
## with split-log benches on either side.
func fire_ring() -> Image:
	var w := 30
	var h := 16
	var sd := 1995
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 3.0, w / 2.0 - 1.0, 2.2, 0.22)
	# the benches: half logs on stumps
	for bx in [1, w - 9]:
		for xx in 8:
			K.px(im, bx + xx, 8, timber[5])
			K.px(im, bx + xx, 9, timber[3])
			K.px(im, bx + xx, 10, timber[1])
		K.rect(im, bx + 1, 11, 1, 2, timber[0])
		K.rect(im, bx + 6, 11, 1, 2, timber[0])
	# the ring of stones and the ash and charcoal inside
	var cx := w / 2.0
	var cy := 9.0
	K.ellipse(im, cx, cy, 5.0, 2.6, Color("3a3430"))
	K.ellipse(im, cx, cy, 3.6, 1.7, Color("6a625a"))
	for k in 3:
		K.px(im, int(cx) - 2 + k * 2, int(cy) + (k % 2) - 1, Color("1e1a18"))
	for i in 10:
		var a := TAU * i / 10.0
		var sx := cx + cos(a) * 5.8
		var sy := cy + sin(a) * 3.0
		boulder(im, sx, sy, 1.5, 1.1, sd + i)
	K.outline(im, Color("231a16"))
	return im


## The routed camp sign at the trail's arrival: MAY LAKE HIGH SIERRA CAMP,
## cream letters cut in brown-stained wood on two peeled-log posts.
func camp_sign() -> Image:
	var w := 70
	var h := 32
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 6.0, 1.6, 0.3)
	post(im, 8, 6, h - 8, 1938, 3)
	post(im, w - 11, 6, h - 8, 1939, 3)
	K.rect(im, 2, 4, w - 4, 17, timber[2])
	K.hline(im, 2, 4, w - 4, timber[4])
	K.hline(im, 2, 20, w - 4, timber[0])
	K.text_centered(im, 2, w - 4, 6, "MAY LAKE", Color("ecdcb2"), timber[0])
	K.text_centered(im, 2, w - 4, 13, "H.S.C. 9270", Color("ecdcb2"), timber[0])
	K.outline(im, Color("231a16"))
	return im


## A trail junction post with routed arrow boards, as on the park's trails.
func trail_sign() -> Image:
	var w := 92
	var h := 36
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, 6.0, 1.6, 0.3)
	post(im, w / 2 - 1, 4, h - 6, 1964, 3)
	K.hline(im, w / 2 - 1, 3, 3, timber[4])
	var boards := [["MAY LAKE", 6, -1], ["GLEN AULIN", 13, 1], ["TIOGA RD", 20, 1]]
	for b: Array in boards:
		var label: String = b[0]
		var y: int = b[1]
		var dir: int = b[2]
		var bw := K.text_width(label) + 6
		var x := w / 2 - bw + 3 if dir < 0 else w / 2 - 2
		K.rect(im, x, y, bw, 7, timber[2])
		K.hline(im, x, y, bw, timber[4])
		K.hline(im, x, y + 6, bw, timber[0])
		var tip := x - 1 if dir < 0 else x + bw
		K.vline(im, tip, y + 1, 5, timber[2])
		K.vline(im, tip + dir, y + 2, 3, timber[2])
		K.px(im, tip + dir * 2, y + 3, timber[1])
		K.text(im, x + 3, y + 1, label, Color("ecdcb2"), timber[0])
	K.outline(im, Color("231a16"))
	return im


## The small sign at the shore by the camp's water intake: NO SWIMMING,
## DOMESTIC WATER SUPPLY, white on park brown, on a metal post.
func water_sign() -> Image:
	var w := 40
	var h := 30
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.0, 4.0, 1.2, 0.3)
	K.rect(im, w / 2 - 1, 14, 2, h - 15, iron[2])
	K.vline(im, w / 2 - 1, 14, h - 15, iron[3])
	K.rect(im, 1, 1, w - 2, 14, Color("5a3e2a"))
	K.hline(im, 1, 1, w - 2, Color("7a5a40"))
	K.text_centered(im, 1, w - 2, 2, "NO SWIM", Color("f0ece0"), Color("2a1a12"))
	K.text_centered(im, 1, w - 2, 8, "WATER", Color("f0ece0"), Color("2a1a12"))
	K.outline(im, Color("231a16"))
	return im


## The iron triangle that calls the camp to dinner, hung from a post by the
## dining tent with its striker on a chain.
func dinner_triangle() -> Image:
	var w := 12
	var h := 26
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.0, 2.5, 1.0, 0.3)
	post(im, 2, 2, h - 3, 1938, 2)
	K.hline(im, 2, 3, 8, timber[3])
	K.hline(im, 2, 4, 8, timber[1])
	# the triangle
	for k in 5:
		K.px(im, 7 - k / 2, 6 + k, iron[3])
		K.px(im, 7 + k / 2, 6 + k, iron[1])
	K.hline(im, 5, 10, 5, iron[2])
	K.vline(im, 7, 5, 1, iron[2])
	K.vline(im, 10, 5, 4, iron[3])
	K.outline(im, Color("231a16"))
	return im


# ---------------------------------------------------------------- trees

## A mountain hemlock: dark, dense blue-green foliage in soft drooping tiers
## round a slender trunk, the leader at the very top nodding over, the
## branch tips hanging. [param v] varies its height and shape.
func mountain_hemlock(v: int) -> Image:
	var w := 40
	var h: int = [118, 100, 84][v]
	var sd := 1863 + v * 31
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 3.0, 11.0, 2.6, 0.3)
	var green := FloraArt.ramp(["101e20", "18302e", "22403a", "2e5246", "3e6650", "527a5e", "6a9070"])
	var bark := _ramp(["2a1e1c", "3e2c26", "56403a", "6e5448"])
	var cx := w / 2.0
	var base: int = h - 4
	var top := 6
	# the trunk, showing low down between the skirts
	for yy in range(base - 22, base + 1):
		for i in 3:
			K.px(im, int(cx) - 1 + i, yy, bark[[3, 2, 0][i]])
	# the foliage: drooping pads of needles hung off the trunk in loose,
	# uneven tiers, gaps between them showing the trunk, the crown narrow
	# and soft toward the top
	var tiers := 10 + v
	var crown_top := top + 8
	for ti in tiers:
		var f := float(ti) / (tiers - 1)
		var ty := int(lerpf(base - 10.0, crown_top, f))
		var half := (1.0 - pow(f, 0.8)) * (w / 2.0 - 4.0) + 2.5
		half *= 0.8 + K.hash2(ti, v, sd) * 0.35
		# each tier is a few pads, one each side and one in front, unevenly sized
		for side in [-1, 1, 0]:
			var reach: float = half * (0.45 + K.hash2(ti, side + 3, sd) * 0.7)
			if side == 0:
				reach = half * 0.55
			var pcx: float = cx + side * reach * 0.5 + (K.hash2(ti, side + 7, sd) - 0.5) * 2.0
			var prx: float = maxf(2.0, reach * (0.55 if side != 0 else 0.8))
			var pry := 2.5 + (1.0 - f) * 1.5
			for yy in range(int(ty - pry - 1), int(ty + pry + 3)):
				for xx in range(int(pcx - prx - 1), int(pcx + prx + 2)):
					var u := (xx + 0.5 - pcx) / prx
					# the pad droops toward its outer tip
					var droop := absf(u) * absf(u) * 2.2 if side == 0 else maxf(0.0, u * side) * maxf(0.0, u * side) * 3.0
					var dv := (yy + 0.5 - ty - droop) / pry
					if u * u + dv * dv > 1.0 or yy >= base or yy < 0 or xx < 0 or xx >= w:
						continue
					if K.hash2(xx, yy, sd + ti) < 0.08 and u * u + dv * dv > 0.6:
						continue
					var lit := 0.6 - (xx - cx) / (w / 2.0) * 0.28 - dv * 0.3 + (K.hash2(xx, yy, sd) - 0.5) * 0.2
					if side == 0:
						lit += 0.05
					K.px(im, xx, yy, FloraArt.shade(green, clampf(lit, 0.0, 1.0), xx, yy))
	# the slender upper trunk and the nodding leader above the crown
	var lx := int(cx)
	for yy in range(top + 3, crown_top + 2):
		K.px(im, lx, yy, green[3])
		K.px(im, lx + 1, yy, green[1])
	K.px(im, lx + 1, top + 2, green[4])
	K.px(im, lx + 2, top + 1, green[3])
	K.px(im, lx + 3, top + 1, green[2])
	K.px(im, lx + 4, top + 2, green[2])
	for yy in range(crown_top, crown_top + 6):
		K.hline(im, lx - 1, yy, 4, green[2 if yy % 2 else 3])
	# a few cones near the top
	for c in 4:
		var ccx := int(cx - 6 + K.hash2(c, 1, sd) * 12.0)
		var ccy := int(top + 14 + K.hash2(c, 2, sd) * 18.0)
		K.px(im, ccx, ccy, Color("6a4a3a"))
		K.px(im, ccx, ccy + 1, Color("4a3228"))
	FloraArt.rim(im, 0.5)
	return im
