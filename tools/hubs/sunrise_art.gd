extends "res://tools/hubs/tuolumne_art.gd"
## Sunrise High Sierra Camp pixel art (9,400 ft, opened July 15, 1961, on a
## granite bench above the south end of Long Meadow), in the Tuolumne art's
## style: the canvas tent cabins on their concrete slabs, the 1961 stone
## cookhouse of local granite with the long canvas dining tent built onto it,
## the two-story 1997 bath house of granite and weathered boards, the routed
## camp sign, the bench's granite retaining wall and cobble stair down to the
## meadow, the spring box, the hitch rail and pole corral where the mule
## strings unload, the stump-ringed campfire and the dinner triangle.
##
## Drawn at the art's 16px scale into assets/sprites/tuolumne/sunrise_*.png;
## tools/hubs/rebuild_sunrise.sh upgrades them onto the 32px grid.
##
## Colours follow photographs of the camp: warm off-white canvas, not khaki
## (#ECE7D6 lit, #C8C2AE shaded), grey rubble granite with dark mortar
## (#8E9096, #B5B7BB), dark-brown timber.

## The two granite domes behind camp, with the tarn in the saddle between
## them: [width, height, how far the solid base reaches back, in px].
const SUNRISE_MASSES := {
	"sunrise_dome_west": Vector3i(170, 96, 56),
	"sunrise_dome_south": Vector3i(200, 110, 60),
}
const CANVAS_HSC := ["7c7868", "9e998a", "b8b2a0", "c8c2ae", "dad5c2", "ece7d6", "f8f5ea"]
const SLAB := ["5e5c58", "7e7b75", "9c9890", "b8b4aa", "cfccc2"]
const RUBBLE := ["3c3c40", "56575c", "6e7076", "8e9096", "a2a4a9", "b5b7bb", "cacbce"]
const DARK_TIMBER := ["1e1510", "2e2018", "402c1f", "553b28", "6c4b33", "86603f"]
const STEEL := ["2a2c30", "3e4148", "5a5e66", "7c8088"]
const SCREEN := ["14161a", "1e2228", "2a3038", "38404a"]
const WEATHERED := ["3e3a36", "5a544c", "746c62", "8e867a", "a89f92", "c0b8aa"]

var hsc: Array[Color] = []
var slab: Array[Color] = []
var rubble: Array[Color] = []
var dark_timber: Array[Color] = []
var steel: Array[Color] = []
var screen: Array[Color] = []
var weathered: Array[Color] = []


func _init() -> void:
	super._init()
	hsc = _ramp(CANVAS_HSC)
	slab = _ramp(SLAB)
	rubble = _ramp(RUBBLE)
	dark_timber = _ramp(DARK_TIMBER)
	steel = _ramp(STEEL)
	screen = _ramp(SCREEN)
	weathered = _ramp(WEATHERED)


## Every Sunrise sprite.
func save_sunrise() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TM_OUT))
	for v in 3:
		_tm_write(tent_cabin_hsc(v), "sunrise_tent_cabin_%d" % v)
	_pair("sunrise_cookhouse", cookhouse())
	_pair("sunrise_bath_house", bath_house())
	_tm_write(camp_sign(), "sunrise_camp_sign")
	_tm_write(spring_box(), "sunrise_spring_box")
	_tm_write(stone_stair(), "sunrise_stone_stair")
	_tm_write(retaining_wall(), "sunrise_retaining_wall")
	_tm_write(hitch_rail(), "sunrise_hitch_rail")
	_tm_write(corral(), "sunrise_corral")
	_tm_write(fire_ring(), "sunrise_fire_ring")
	_tm_write(dinner_triangle(), "sunrise_triangle")
	_tm_write(meadow_sign(), "sunrise_meadow_sign")
	_tm_write(dome(170, 96, 1961, 0.95, 1.1, 0.2, 0.42), "sunrise_dome_west")
	_tm_write(dome(200, 110, 1962, 1.1, 0.9, 0.15, 0.55), "sunrise_dome_south")


# ---------------------------------------------------------------- shared bits

## A poured concrete slab seen from the front: a pale top lip and a grey face,
## the dirt and granite showing under one end where the bench falls away.
func _slab(im: Image, x: int, y: int, w: int, top_h: int, face_h: int, sd: int) -> void:
	for yy in top_h:
		for xx in w:
			var t := 0.75 - float(yy) / maxi(1, top_h) * 0.2 + (K.hash2(xx, yy, sd) - 0.5) * 0.12
			K.px(im, x + xx, y + yy, at(slab, t))
	K.hline(im, x, y, w, slab[4])
	for yy in face_h:
		for xx in w:
			var t := 0.42 - float(yy) / maxi(1, face_h) * 0.25 - float(xx) / w * 0.08
			t += (K.hash2(xx / 2, yy, sd + 1) - 0.5) * 0.1
			K.px(im, x + xx, y + top_h + yy, at(slab, t))
	K.hline(im, x, y + top_h, w, slab[1])
	# formwork lines and a water stain
	for fx in range(6, w - 2, 11):
		K.vline(im, x + fx, y + top_h + 1, face_h - 1, slab[1])


## Canvas pulled over a steel-pole frame: the faint ridges where the poles
## press through, sewn seams, a soft fold shadow, and rain stains low down.
func _canvas_wall(im: Image, x: int, y: int, w: int, h: int, sd: int, light := 0.62, poles := 9) -> void:
	for yy in h:
		for xx in w:
			var t := light - float(xx) / w * 0.16 + (0.5 - float(yy) / h) * 0.08
			t += (K.hash2(xx / 2, yy / 3, sd) - 0.5) * 0.05
			if (xx % poles) == 0:
				t -= 0.16
			elif (xx % poles) == 1:
				t += 0.08
			if yy > h - 4 and K.hash2(xx, sd, 3) < 0.35:
				t -= 0.12
			K.px(im, x + xx, y + yy, FloraArt.shade(hsc, clampf(t, 0.0, 1.0), x + xx, y + yy))
	K.hline(im, x, y, w, hsc[6])


## A canvas roof sloping back from the eave over a steel ridge: lit on the
## left, its seams running down the slope, a hem along the eave.
func _canvas_roof(im: Image, x: int, top: int, w: int, eave: int, inset: int, sd: int, seam := 8) -> void:
	for yy in range(top, eave):
		var t := float(yy - top) / maxi(1, eave - top)
		var ins := int((1.0 - t) * inset)
		for xx in range(x + ins, x + w - ins):
			var lv := 0.86 - t * 0.22 - float(xx - x) / w * 0.2
			lv += (K.hash2(xx / 3, yy / 2, sd) - 0.5) * 0.05
			if (xx - x) % seam == 0:
				lv -= 0.1
			K.px(im, xx, yy, FloraArt.shade(hsc, clampf(lv, 0.0, 1.0), xx, yy))
	# steel ridge pole
	K.hline(im, x + inset, top, w - inset * 2, steel[3])
	K.hline(im, x + inset, top + 1, w - inset * 2, steel[1])
	# the hem
	K.hline(im, x - 1, eave, w + 2, hsc[2])
	K.hline(im, x - 1, eave + 1, w + 2, hsc[1])


## A wood-framed screen door: a brown frame, dark mesh with a mid rail, a
## spring and a pull.
func _screen_door(im: Image, cx: int, bottom: int, h: int, w := 8) -> void:
	var x := cx - w / 2
	var top := bottom - h
	K.rect(im, x - 1, top - 1, w + 2, h + 1, dark_timber[1])
	for yy in h:
		for xx in w:
			var col := screen[1 + ((xx + yy) % 2)]
			K.px(im, x + xx, top + yy, col)
	# frame
	K.vline(im, x, top, h, dark_timber[4])
	K.vline(im, x + w - 1, top, h, dark_timber[3])
	K.hline(im, x, top, w, dark_timber[5])
	K.hline(im, x, top + h / 2, w, dark_timber[4])
	K.hline(im, x, bottom - 1, w, dark_timber[3])
	K.px(im, x + w - 2, top + h / 2 + 1, Color("c8a060"))


## A screened opening where the canvas is rolled up: a rolled canvas sausage
## along the top and dark mesh below.
func _rolled_window(im: Image, x: int, y: int, w: int, h: int) -> void:
	K.rect(im, x, y + 2, w, h - 2, screen[2])
	for yy in range(y + 2, y + h):
		for xx in range(x, x + w):
			if (xx + yy) % 2 == 0:
				K.px(im, xx, yy, screen[3])
	K.hline(im, x - 1, y, w + 2, hsc[5])
	K.hline(im, x - 1, y + 1, w + 2, hsc[2])
	_register(im, Rect2i(x, y + 2, w, h - 2), 0.75)


# ---------------------------------------------------------------- buildings

## One of the nine guest tent cabins: canvas sides and roof over a steel-pole
## frame on a 12 x 14 ft concrete slab, a wood-framed screen door, a wood
## stove's black pipe through the roof. Variants roll up a side flap, weather
## the canvas, or set the slab higher where the granite drops away.
func tent_cabin_hsc(variant: int) -> Image:
	var w := 42
	var h := 42
	var sd := 1961 + variant * 17
	windows.clear()
	glass_snap = null
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 2.0, 2.4, 0.3)
	var slab_y := h - 7 - (1 if variant == 2 else 0)
	var wall_top := 19
	var x0 := 4
	var bw := w - 8
	# granite showing under the slab
	if variant == 2:
		for xx in range(x0, x0 + bw):
			K.px(im, xx, h - 3, granite[3] if K.hash2(xx, 1, sd) > 0.4 else granite[2])
	_slab(im, x0 - 2, slab_y, bw + 4, 2, 3, sd)
	_canvas_wall(im, x0, wall_top, bw, slab_y - wall_top, sd, 0.66 - variant * 0.03)
	# corner and mid poles where the canvas meets the slab
	for px_x in [x0, x0 + bw - 1]:
		K.vline(im, px_x, wall_top, slab_y - wall_top, steel[2])
	_canvas_roof(im, x0, 2, bw, wall_top - 1, 9, sd + 2)
	_stovepipe(im, x0 + bw - 7, 0, 9)
	_screen_door(im, w / 2 - 1, slab_y, 12, 8)
	# a side flap rolled up over its screen on one variant
	if variant == 1:
		_rolled_window(im, x0 + 3, wall_top + 3, 7, 7)
	else:
		# a stitched canvas window cover
		K.rect(im, x0 + 3, wall_top + 3, 7, 6, hsc[3])
		K.hline(im, x0 + 3, wall_top + 3, 7, hsc[5])
		K.vline(im, x0 + 3, wall_top + 3, 6, hsc[4])
	# guy line to a stake on the right
	for t in 8:
		K.px(im, x0 + bw + int(t * 0.4), wall_top + 1 + t * 2, hsc[2])
	shade(im, x0 + bw - 7, wall_top, 7, slab_y - wall_top, steel[0], 0.0, 0.8, 0.22, false)
	K.outline(im, Color("2a2622"))
	return im


## The 1961 cookhouse of local granite, a low rubble block with a dark-brown
## timber gable and a stone chimney, with the dining tent (about 18 x 36 ft)
## built onto its east end: a steel-framed canvas roof and canvas sides on a
## concrete platform, the screened side wrapped round the corner toward the
## meadow, and the dinner triangle hanging by its door.
func cookhouse() -> Array:
	var w := 132
	var h := 64
	var sd := 1961
	windows.clear()
	glass_snap = null
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.6, 0.3)
	# --- the stone cookhouse on the west (left)
	var cw := 46
	var c_wall := 30
	var c_base := h - 3
	for yy in range(c_wall, c_base):
		for xx in range(1, cw):
			K.px(im, xx, yy, rubble[0])
	_rubble(im, 1, c_wall, cw - 1, c_base - c_wall, sd)
	# the gable roof in dark-brown timber shakes
	for yy in range(6, c_wall):
		var t := float(yy - 6) / (c_wall - 6)
		var ins := int((1.0 - t) * 10.0)
		for xx in range(ins - 1, cw + 1 - ins):
			var lv := 0.7 - t * 0.25 - float(xx) / cw * 0.15
			lv += (K.hash2(xx / 2, yy / 2, sd + 5) - 0.5) * 0.12
			if (yy - 6) % 3 == 2:
				lv -= 0.14
			K.px(im, maxi(0, xx), yy, at(dark_timber, lv))
	K.hline(im, 9, 6, cw - 18, dark_timber[5])
	K.hline(im, 0, c_wall - 1, cw + 1, dark_timber[0])
	chimney(im, 12, 0, 12, sd + 7)
	# kitchen windows and the kitchen door, under timber lintels
	_vb_window(im, 7, c_wall + 6, 6, 6, true, sd + 1)
	_vb_window(im, 33, c_wall + 6, 6, 6, false, sd + 2)
	plank_door(im, 23, c_base, 14, sd + 3, 8)
	# --- the dining tent on the east (right)
	var tx := cw
	var tw := w - cw - 2
	var t_wall := 30
	var t_base := h - 7
	_slab(im, tx - 1, t_base, tw + 2, 2, 3, sd + 9)
	_canvas_wall(im, tx, t_wall, tw, t_base - t_wall, sd + 10, 0.64, 12)
	# the screened bays, rolled up toward the meadow, lit at dinner time
	for bx in range(tx + 6, tx + tw - 6, 13):
		if absi(bx - (tx + 30)) < 6:
			continue
		_rolled_window(im, bx, t_wall + 3, 10, 13)
		# a family table seen through the screen
		K.hline(im, bx + 1, t_wall + 12, 8, Color("6a4a30"))
	# the screen wraps round the south-east corner
	_rolled_window(im, tx + tw - 5, t_wall + 3, 4, 13)
	# the door with its step
	_screen_door(im, tx + 30, t_base, 15, 10)
	K.rect(im, tx + 25, t_base + 2, 11, 2, slab[3])
	K.hline(im, tx + 25, t_base + 2, 11, slab[4])
	# the low steel-framed canvas roof, longer than the cookhouse
	_canvas_roof(im, tx - 1, 12, tw + 2, t_wall - 1, 6, sd + 11, 12)
	# steel posts at the corners and the bay lines
	for bx in [tx, tx + tw - 1]:
		K.vline(im, bx, t_wall, t_base - t_wall, steel[2])
	# the dinner triangle on its bracket beside the door
	var tri_x := tx + 40
	K.hline(im, tri_x - 2, t_wall + 2, 5, iron[2])
	for k in 6:
		K.px(im, tri_x - k / 2, t_wall + 4 + k, iron[3])
		K.px(im, tri_x + k / 2, t_wall + 4 + k, iron[2])
	K.hline(im, tri_x - 3, t_wall + 10, 7, iron[2])
	# soft shade on the far (east) end, and where tent meets stone
	shade(im, w - 10, t_wall, 8, t_base - t_wall, steel[0], 0.0, 0.8, 0.25, false)
	shade(im, tx, t_wall, 5, t_base - t_wall, rubble[0], 0.8, 0.0, 0.3, false)
	K.outline(im, Color("2a2420"))
	var glow := _glow_image(im, w, h)
	return [im, glow]


## Rough rubble granite: rounded field stones of mixed size in dark mortar,
## lit from the upper left, a little lichen.
func _rubble(im: Image, x: int, y: int, w: int, h: int, sd: int) -> void:
	K.rect(im, x, y, w, h, rubble[1])
	var row := 0
	var yy := 0
	while yy < h:
		var rh := 3 + int(K.hash2(row, sd, 1) * 3.0)
		var xx := -int(K.hash2(row, sd, 2) * 5.0)
		while xx < w:
			var sw := 4 + int(K.hash2(xx + 31, row, sd) * 6.0)
			var tone := 0.55 + (K.hash2(xx, row, sd + 4) - 0.5) * 0.4
			for by in maxi(1, rh - 1):
				for bx in maxi(1, sw - 1):
					var px_x := x + xx + bx
					var px_y := y + yy + by
					if px_x < x or px_x >= x + w or px_y >= y + h:
						continue
					# round the corners off
					if (bx == 0 or bx == sw - 2) and (by == 0 or by == rh - 2):
						continue
					var lv := tone + (0.5 - float(by) / rh) * 0.3 + (0.5 - float(bx) / sw) * 0.15
					var col := at(rubble, lv)
					if K.hash2(px_x, px_y, sd + 8) < 0.04:
						col = col.lerp(LICHEN, 0.4)
					K.px(im, px_x, px_y, col)
			xx += sw
		yy += rh
		row += 1


## The 1997 bath house, two stories built into a granite slope: a granite
## ground floor (the composting vault), silver-grey weathered boards above
## with an open breezeway, a low shed roof, and massive stone steps up the
## west side to the upper level.
func bath_house() -> Array:
	var w := 64
	var h := 72
	var sd := 1997
	windows.clear()
	glass_snap = null
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 1.0, 2.6, 0.3)
	var bx := 16
	var bw := w - bx - 2
	var roof_top := 8
	var upper := 22
	var lower := 44
	var base := h - 3
	# lower story: granite
	_rubble(im, bx, lower, bw, base - lower, sd)
	# upper story: weathered boards
	for yy in range(upper, lower):
		for xx in range(bx, bx + bw):
			var board := (xx - bx) / 4
			var t := 0.55 + (K.hash2(board, sd, 3) - 0.5) * 0.25 + (K.hash2(xx, yy / 3, sd) - 0.5) * 0.1
			if (xx - bx) % 4 == 3:
				t -= 0.25
			K.px(im, xx, yy, at(weathered, t))
	# the breezeway: an open dark gap with posts
	K.rect(im, bx + 4, upper + 5, 16, lower - upper - 6, Color("1e1c1a"))
	K.rect(im, bx + 4, lower - 3, 16, 2, weathered[2])
	for p in [bx + 4, bx + 12, bx + 19]:
		K.vline(im, p, upper + 5, lower - upper - 6, weathered[4])
	_register(im, Rect2i(bx + 5, upper + 6, 14, 6), 0.6)
	# small high windows
	_vb_window(im, bx + 27, upper + 6, 5, 4, false, sd + 2)
	_vb_window(im, bx + 37, upper + 6, 5, 4, true, sd + 3)
	K.hline(im, bx, lower - 1, bw, dark_timber[2])
	# the shed roof, sloping down to the front
	for yy in range(roof_top, upper):
		for xx in range(bx - 2, bx + bw + 2):
			var lv := 0.5 + float(yy - roof_top) / (upper - roof_top) * 0.15 - float(xx - bx) / bw * 0.15
			if (xx - bx) % 3 == 0:
				lv -= 0.12
			K.px(im, xx, yy, at(weathered, lv))
	K.hline(im, bx - 2, roof_top, bw + 4, weathered[5])
	K.hline(im, bx - 2, upper - 1, bw + 4, weathered[0])
	# solar panel on the roof
	K.rect(im, bx + bw - 16, roof_top + 2, 12, 6, Color("1c2a44"))
	for k in 3:
		K.vline(im, bx + bw - 16 + 4 * k, roof_top + 2, 6, Color("4a6a9a"))
	# massive stone steps up the slope on the west
	for s in 7:
		var sy := base - 4 - s * 5
		var sx := 1 + s
		var sw := bx - sx + 2
		K.rect(im, sx, sy, sw, 4, granite[3])
		K.hline(im, sx, sy, sw, granite[6])
		K.hline(im, sx, sy + 3, sw, granite[1])
	# the granite slope it leans on
	for yy in range(upper, base):
		for xx in range(0, 3):
			K.px(im, xx, yy, granite[2 + int(K.hash2(xx, yy, sd) * 2.0)])
	shade(im, bx + bw - 8, upper, 8, base - upper, steel[0], 0.0, 0.8, 0.25, false)
	K.outline(im, Color("2a2420"))
	var glow := _glow_image(im, w, h)
	return [im, glow]


# ---------------------------------------------------------------- props

## The routed camp sign: SUNRISE over HIGH SIERRA CAMP and the elevation,
## cream letters cut in brown-stained wood, on two peeled log posts in a
## granite footing.
func camp_sign() -> Image:
	var w := 76
	var h := 40
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 2.0, 2.0, 0.3)
	for px_x in [6, w - 9]:
		post(im, px_x, 8, h - 12, 1961, 3)
	var ink := Color("ecdcb2")
	K.rect(im, 1, 2, w - 2, 26, timber[1])
	K.rect(im, 2, 3, w - 4, 24, timber[2])
	K.hline(im, 2, 3, w - 4, timber[4])
	K.hline(im, 1, 27, w - 2, timber[0])
	K.text_centered(im, 1, w - 2, 5, "SUNRISE", ink, timber[0])
	K.text_centered(im, 1, w - 2, 12, "HIGH SIERRA CAMP", ink, timber[0])
	K.text_centered(im, 1, w - 2, 19, "ELEV 9400", Color("c8b48a"), timber[0])
	stone_wall(im, 2, h - 6, w - 4, 4, 1962, 0.5, 2, 1, true)
	K.outline(im, Color("231a16"))
	return im


## A small brown sign on a post at the meadow trail, where the cobble stair
## turns up to camp.
func meadow_sign() -> Image:
	var w := 30
	var h := 26
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.0, 7.0, 1.4, 0.3)
	post(im, w / 2 - 1, 8, h - 10, 1963, 3)
	K.rect(im, 1, 2, w - 2, 9, timber[1])
	K.hline(im, 1, 2, w - 2, timber[3])
	K.text_centered(im, 1, w - 2, 4, "CAMP", Color("ecdcb2"), timber[0])
	K.outline(im, Color("231a16"))
	return im


## The spring box above camp: a little concrete box over the spring with an
## iron lid, a pipe and spigot, and the rock darkened where it drips.
func spring_box() -> Image:
	var w := 24
	var h := 20
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.0, w / 2.0 - 2.0, 1.6, 0.3)
	_slab(im, 3, 4, 16, 3, 9, 1970)
	K.rect(im, 6, 4, 10, 2, iron[2])
	K.hline(im, 6, 4, 10, iron[3])
	# pipe and spigot
	K.hline(im, 19, 10, 3, iron[3])
	K.vline(im, 21, 10, 3, iron[2])
	K.px(im, 21, 13, Color("8ab0d8"))
	K.px(im, 21, 15, Color("6a90b8"))
	for xx in range(17, 24):
		K.px(im, xx, 17, Color("4a4e54"))
	K.outline(im, Color("2a2a30"))
	return im


## The cobble stair from the meadow up to the bench: six granite treads
## climbing away (the top of the picture is the top of the stair).
func stone_stair() -> Image:
	var w := 28
	var h := 44
	var im := K.make(w, h)
	for s in 8:
		var sy := h - 6 - s * 5
		var inset := s / 3
		for yy in 5:
			for xx in range(1 + inset, w - 1 - inset):
				var lv := 0.62 if yy < 2 else 0.35
				lv += (K.hash2(xx / 4 + s * 7, yy, 1964) - 0.5) * 0.25
				if (xx + s * 3) % 6 == 0:
					lv -= 0.2
				K.px(im, xx, sy + yy, at(rubble, lv))
		K.hline(im, 1 + inset, sy, w - 2 - inset * 2, rubble[6])
	K.outline(im, Color("2c2c30"))
	return im


## A run of the bench's dry-laid granite retaining wall, capped with flat
## stones, mossy at its foot.
func retaining_wall() -> Image:
	var w := 64
	var h := 20
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.0, w / 2.0 - 1.0, 2.0, 0.3)
	_rubble(im, 0, 4, w, h - 6, 1965)
	for xx in w:
		var lv := 0.8 - float(xx) / w * 0.2 + (K.hash2(xx / 5, 0, 1966) - 0.5) * 0.2
		K.px(im, xx, 3, at(rubble, lv))
		K.px(im, xx, 4, at(rubble, lv - 0.25))
	for xx in w:
		if K.hash2(xx, 3, 1967) < 0.5:
			K.px(im, xx, h - 3, moss[1])
	K.outline(im, Color("2c2c30"))
	return im


## The hitch rail by the corral: a peeled lodgepole rail on two posts, worn
## where the lead ropes go round.
func hitch_rail() -> Image:
	var w := 48
	var h := 20
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.0, w / 2.0 - 2.0, 1.4, 0.3)
	post(im, 3, 4, h - 6, 1975, 3)
	post(im, w - 6, 4, h - 6, 1976, 3)
	_log(im, 1, 5, w - 2, 1977)
	K.px(im, 16, 6, Color("d8c890"))
	K.px(im, 30, 6, Color("d8c890"))
	K.outline(im, Color("231a16"))
	return im


## The pole corral: three sides of peeled lodgepole rails, open toward the
## camera so the mules inside can be seen, and a water trough.
func corral() -> Image:
	var w := 112
	var h := 52
	var im := K.make(w, h)
	var back := 10
	var front := h - 6
	# the back rail
	for k in 7:
		var x := 2 + k * (w - 6) / 6
		post(im, x, back - 6, 12, 1980 + k, 3)
	for ry in [back - 4, back + 1]:
		_log(im, 2, ry, w - 4, 1990 + ry)
	# the sides, coming forward
	for side in [0, 1]:
		var x: int = 2 if side == 0 else w - 5
		for k in 4:
			var y := back + 4 + k * (front - back - 4) / 3
			post(im, x, y - 8, 10, 2000 + k + side * 10, 3)
		for yy in range(back, front - 2):
			K.px(im, x + 1, yy, timber[4])
			K.px(im, x + 1, yy + 1, timber[2])
	# the trough
	K.rect(im, w / 2 - 12, back + 6, 24, 5, timber[1])
	K.rect(im, w / 2 - 11, back + 7, 22, 2, Color("4a7a9a"))
	K.hline(im, w / 2 - 11, back + 7, 22, Color("8ab0d8"))
	K.outline(im, Color("231a16"))
	return im


## The campfire at the far end of camp: a stone ring with ash and charred
## ends, cut lodgepole stumps round it for seats.
func fire_ring() -> Image:
	var w := 64
	var h := 30
	var im := K.make(w, h)
	var cx := w / 2.0
	var cy := h / 2.0 + 2.0
	K.ellipse(im, cx, cy, 9.0, 4.5, Color("3a3430"))
	K.ellipse(im, cx, cy, 7.0, 3.2, Color("6a645c"))
	for i in 10:
		var a := TAU * i / 10.0
		var sx := cx + cos(a) * 9.0
		var sy := cy + sin(a) * 4.5
		K.rect(im, int(sx) - 1, int(sy) - 1, 3, 2, granite[4])
		K.px(im, int(sx) - 1, int(sy) - 1, granite[6])
	K.hline(im, int(cx) - 3, int(cy), 6, Color("2a1a12"))
	K.hline(im, int(cx) - 2, int(cy) - 1, 4, Color("4a2a18"))
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var sx := int(cx + cos(a) * 24.0)
		var sy := int(cy + sin(a) * 10.0)
		K.ellipse(im, sx, sy + 1, 3.5, 1.5, Color(0, 0, 0, 0.25))
		K.rect(im, sx - 3, sy - 3, 6, 4, timber[2])
		K.hline(im, sx - 3, sy - 3, 6, Color("c8a272"))
		K.px(im, sx, sy - 3, Color("a8845a"))
	K.outline(im, Color("231a16"))
	return im


## The dinner triangle on its own post, for the mess call at six.
func dinner_triangle() -> Image:
	var w := 16
	var h := 30
	var im := K.make(w, h)
	K.shadow(im, 6.0, h - 2.0, 4.0, 1.2, 0.3)
	post(im, 4, 2, h - 4, 1968, 3)
	K.hline(im, 4, 3, 10, timber[3])
	K.vline(im, 12, 4, 2, iron[1])
	for k in 8:
		K.px(im, 12 - k / 2, 6 + k, iron[3])
		K.px(im, 12 + k / 2, 6 + k, iron[2])
	K.hline(im, 8, 14, 9, iron[2])
	K.outline(im, Color("231a16"))
	return im
