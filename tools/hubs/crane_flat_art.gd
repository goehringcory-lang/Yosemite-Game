extends "res://tools/hubs/valley_art.gd"
## Crane Flat pixel art in the Ahwahnee's style (the ramps, upper-left light
## and dark rim of valley_art.gd): the Crane Flat store and gas station, the
## fire lookout on its hill (1931) and the helibase's helicopter, the
## NatureBridge campus cabins, a vault toilet for the trailheads, the Merced
## Grove ranger cabin (1935), and the Tuolumne Grove's Dead Giant, a dead
## sequoia stump the old road was tunneled through in 1878. Written to
## assets/sprites/crane_flat/ at 16px scale; tools/hubs/rebuild_crane_flat.sh
## moves them onto the 32px grid. The living giant sequoias are in
## foothill_flora_art.gd.

const FoothillFlora = preload("res://tools/hubs/foothill_flora_art.gd")
const CF_OUT := "res://assets/sprites/crane_flat/"
## The Dead Giant's tunnel: its width and height at 16px scale.
const TUNNEL := Vector2(20, 24)


func save_all() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CF_OUT))
	var green := ["1c2a22", "2a4030", "3a5640", "4d6e50", "658a64", "84a67c"]
	var brown := ["2e2218", "4a3422", "644630", "7e5c3e", "9a7650", "b89468"]
	var slate := ["24262a", "34383e", "484e56", "5e666e", "7a828a", "9aa2a8"]
	_pair("store", {"size": Vector2i(76, 44), "wall": "board", "tone": 3, "label": "CRANE FLAT", "seed": 1961,
		"roof": slate, "windows": [10, 22, 54, 66], "gable": 38, "porch": true, "goods": true, "scale": 1.3})
	_pair("campus_cabin", {"size": Vector2i(44, 36), "wall": "board", "tone": 2, "seed": 1971, "roof": green,
		"windows": [9, 35], "gable": 22, "chimney": 34, "porch": true, "scale": 1.2})
	_pair("campus_hall", {"size": Vector2i(64, 40), "wall": "board", "tone": 2, "label": "NATUREBRIDGE", "seed": 1972, "roof": green,
		"windows": [10, 22, 42, 54], "gable": 32, "porch": true, "scale": 1.2})
	_pair("ranger_cabin", {"size": Vector2i(46, 38), "wall": "timber", "seed": 1935, "roof": brown,
		"windows": [9, 37], "gable": 23, "chimney": 8, "porch": true, "scale": 1.2})
	_pair("vault_toilet", {"size": Vector2i(24, 28), "wall": "board", "tone": 2, "seed": 1993, "roof": brown,
		"windows": [], "low": true})
	var look := lookout()
	_cf_write(look[0], "lookout")
	_cf_write(look[1], "lookout_glow")
	_cf_write(helicopter(), "helicopter")
	_cf_write(windsock(), "windsock")
	_cf_write(dead_giant(), "dead_giant")
	_cf_write(gate(), "gate")
	_cf_write(picnic_table(), "picnic_table")


func _pair(sprite_name: String, o: Dictionary) -> void:
	var built := building("", o)
	_cf_write(built[0], sprite_name)
	_cf_write(built[1], sprite_name + "_glow")


func _cf_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(CF_OUT + sprite_name + ".png"))


## The Crane Flat Fire Lookout: a two-story rustic lookout of 1931 on its
## hilltop, a closed lower story of brown board on a granite footing, and a
## glass cab above it under a low hipped roof, ringed by a catwalk with a
## rail, with a radio mast on the roof. Returns [sprite, glow].
func lookout() -> Array:
	var w := 60
	var h := 96
	var sd := 1931
	var im := K.make(w, h)
	var glow := K.make(w, h)
	var base_roof := roof
	roof = _ramp(["2c2420", "40342a", "584834", "6e5c44", "887458", "a48e70"])
	K.shadow(im, w / 2.0, h - 2.5, w / 2.0 - 3.0, 2.6, 0.3)
	var left := 10
	var bw := w - 20
	# granite footing and the closed lower story
	stone_wall(im, left - 1, h - 10, bw + 2, 8, sd + 3, 0.55, 3, 2, true)
	board_wall(im, left, h - 38, bw, 29, sd, 3)
	beam(im, left, h - 38, bw, sd + 5, 2)
	plank_door(im, w / 2 + 6, h - 10, 15, sd + 9, 7)
	_vb_window(im, left + 4, h - 31, 7, 8, false, sd + 11)
	# the outside stair up the left side to the catwalk
	for i in 7:
		var sx := left - 8 + i
		var sy := h - 10 - i * 4
		K.rect(im, sx, sy, 6, 1, timber[3])
		K.px(im, sx, sy + 1, timber[0])
	K.vline(im, left - 8, h - 38, 28, timber[1])
	K.vline(im, left - 2, h - 38, 28, timber[1])
	# the catwalk: a plank deck wider than the cab, braced under it
	var deck_y := h - 41
	K.rect(im, left - 6, deck_y, bw + 12, 3, timber[3])
	K.hline(im, left - 6, deck_y, bw + 12, timber[4])
	K.hline(im, left - 6, deck_y + 2, bw + 12, timber[0])
	for bx in [left - 5, left + bw + 4]:
		for k in 6:
			K.px(im, bx + (k if bx < w / 2 else -k), deck_y + 3 + k, timber[1])
	# the glass cab: windows all round, three panes to a side
	var cab_top := deck_y - 20
	K.rect(im, left, cab_top, bw, 20, timber[1])
	var pane_w := (bw - 4) / 4
	for i in 4:
		var px := left + 2 + i * pane_w
		for gy in 14:
			for gx in pane_w - 1:
				var v := float(gy) / 13.0
				var col := sky[clampi(roundi((0.9 - v * 0.7) * 4.0 + (K.hash2(gx, gy, sd + i) - 0.5) * 0.8), 0, 4)]
				K.px(im, px + gx, cab_top + 3 + gy, _vb_tone(col, -0.1 - v * 0.2))
				K.px(glow, px + gx, cab_top + 3 + gy, Color(1.0, 0.8 - v * 0.12, 0.38, 0.62 - v * 0.2))
		for k in 3:
			K.px(im, px + 1 + k, cab_top + 4 + k, sky[4].lightened(0.2))
	# the fire finder's silhouette and a lookout inside, faint through the glass
	K.rect(im, w / 2 - 3, cab_top + 12, 6, 5, timber[0].lerp(sky[1], 0.4))
	# the catwalk rail in front of the cab
	K.hline(im, left - 6, deck_y - 6, bw + 12, timber[4])
	K.hline(im, left - 6, deck_y - 5, bw + 12, timber[1])
	for rx in range(left - 6, left + bw + 7, 4):
		K.vline(im, rx, deck_y - 6, 6, timber[2])
	# a low hipped roof with deep eaves
	_vb_roof(im, left - 5, cab_top - 11, bw + 10, 11, sd + 21, 0.9)
	_vb_eave(im, left - 4, cab_top - 1, bw + 8)
	# the radio mast and the lightning rod
	K.vline(im, w / 2 + 8, cab_top - 26, 16, iron[2])
	K.hline(im, w / 2 + 6, cab_top - 22, 5, iron[2])
	K.hline(im, w / 2 + 6, cab_top - 18, 5, iron[2])
	K.vline(im, w / 2 - 4, cab_top - 16, 6, iron[3])
	K.outline(im, Color("231a16"))
	roof = base_roof
	return [im, glow]


## The helibase's helicopter at rest on its pad: a white ship with a red
## stripe, a tinted bubble, a long tail boom with its little rotor, and skids.
## Its cabin stands about head high to a person beside it, the rotor mast
## half again above (a Bell 206 is about 9.5 ft to the rotor head).
func helicopter() -> Image:
	var w := 120
	var h := 50
	var im := K.make(w, h)
	K.shadow(im, 44, h - 3.0, 34.0, 3.0, 0.3)
	var white := _ramp(["7a7e86", "9ea2a8", "c0c4c8", "dadcde", "eeeeec", "ffffff"])
	var red := Color("b8382a")
	var red_dark := Color("8a2a20")
	var metal := Color("4a4e54")
	# the tail boom out to the right, under everything else
	for x in range(62, 112):
		var half := lerpf(4.0, 1.5, float(x - 62) / 50.0)
		for y in range(int(23.0 - half), int(23.0 + half) + 1):
			var col := white[4] if y < 22 else (white[3] if y < 24 else white[2])
			K.px(im, x, y, col)
	K.hline(im, 66, 24, 44, red)
	# the fin and the tail rotor
	for y in range(9, 26):
		var x0 := 106 + int(float(25 - y) * 0.2)
		K.hline(im, x0, y, 5, red if y > 11 else red_dark)
	K.hline(im, 104, 26, 8, red_dark)
	K.vline(im, 115, 8, 16, Color("3a3e44"))
	K.rect(im, 114, 15, 3, 2, metal)
	# the engine cowling and the mast on top of the cabin
	for x in range(36, 62):
		for y in range(12, 18):
			var t := 0.9 - float(y - 12) / 6.0 * 0.3 - float(x - 36) / 26.0 * 0.2
			K.px(im, x, y, white[clampi(roundi(t * 5.0), 0, 5)])
	K.hline(im, 37, 12, 24, white[5])
	K.rect(im, 54, 13, 4, 3, Color("3a3e44"))
	K.rect(im, 44, 8, 4, 5, Color("3a3e44"))
	K.hline(im, 44, 8, 4, Color("5a5e64"))
	# the cabin: a rounded body lit from the upper left
	for y in range(15, 41):
		for x in range(14, 70):
			var dx := (x + 0.5 - 42.0) / 28.0
			var dy := (y + 0.5 - 28.0) / 12.5
			if dx * dx + dy * dy > 1.0:
				continue
			var t := 0.88 - dy * 0.35 - dx * 0.18
			K.px(im, x, y, white[clampi(roundi(t * 5.0), 0, 5)])
	# the red stripe along the belly and the dark bubble at the front
	for x in range(15, 70):
		K.px(im, x, 32, red)
		K.px(im, x, 33, red)
		K.px(im, x, 34, red_dark)
	for y in range(16, 32):
		for x in range(15, 40):
			var dx := (x + 0.5 - 39.0) / 23.0
			var dy := (y + 0.5 - 31.0) / 15.0
			var ex := (x + 0.5 - 42.0) / 27.0
			var ey := (y + 0.5 - 28.0) / 11.5
			if dx * dx + dy * dy < 1.0 and ex * ex + ey * ey < 1.0:
				K.px(im, x, y, Color("2a3a48").lerp(Color("6a8aa0"), clampf(0.7 - (y - 16) / 16.0 - (x - 15) / 40.0, 0.0, 1.0)))
	for k in 4:
		K.px(im, 22 + k, 19 + k, Color("c8dce8"))
	# the cabin door, its window, and the step
	K.rect(im, 44, 19, 12, 9, Color("2a3a48"))
	K.hline(im, 44, 19, 12, Color("5a7a90"))
	K.vline(im, 43, 18, 21, white[1])
	K.vline(im, 57, 18, 21, white[1])
	K.hline(im, 52, 31, 3, white[0])
	# the main rotor, blades drooping fore and aft
	K.hline(im, 0, 6, 94, Color("2a2e34"))
	K.hline(im, 0, 7, 6, Color("2a2e34"))
	K.hline(im, 88, 7, 6, Color("2a2e34"))
	K.rect(im, 42, 4, 8, 3, Color("3a3e44"))
	# the skids and their struts
	K.hline(im, 18, h - 7, 50, metal)
	K.hline(im, 18, h - 6, 50, Color("34383e"))
	K.px(im, 17, h - 8, metal)
	K.px(im, 16, h - 9, metal)
	for sx in [28, 56]:
		K.vline(im, sx, 38, h - 45, metal)
		K.vline(im, sx + 1, 38, h - 45, Color("34383e"))
	K.outline(im, Color("1e1a18"))
	return im


## The helibase's windsock on its pole.
func windsock() -> Image:
	var w := 22
	var h := 36
	var im := K.make(w, h)
	K.shadow(im, 3, h - 2.0, 3.0, 1.2, 0.28)
	K.vline(im, 3, 2, h - 4, iron[3])
	K.vline(im, 4, 2, h - 4, iron[1])
	for i in 5:
		var col := Color("e8782a") if i % 2 == 0 else Color("f0ece0")
		var x0 := 5 + i * 3
		var half := 3.0 - i * 0.4
		for x in range(x0, x0 + 3):
			for y in range(int(5.0 - half + i * 0.6), int(5.0 + half + i * 0.6) + 1):
				K.px(im, x, y, col)
	K.outline(im, Color("1e1a18"))
	return im


## The Dead Giant: a sequoia stump, long dead, its top broken off, silver
## and charred, with the tunnel cut through its foot in 1878 for the
## stages on the Big Oak Flat Road. You can walk through it.
func dead_giant() -> Image:
	var w := 92
	var h := 150
	var im := K.make(w, h)
	var sd := 1878
	var cx := w / 2.0
	var base := h - 4
	var top := 18
	var bark := FoothillFlora.F.ramp(FoothillFlora.BARK_SEQUOIA)
	var silver := FoothillFlora.F.ramp(FoothillFlora.SILVER)
	var char_r := FoothillFlora.F.ramp(FoothillFlora.CHAR)
	K.shadow(im, cx + 6.0, base + 0.5, 38.0, 5.0, 0.32)
	FoothillFlora.F.trunk(im, cx, base, top, 34.0, 20.0, bark, sd, 0.3, 1.0, 9, 12.0, true)
	# weathered silver higher up, where the bark has fallen away
	for y in range(top, base - 40):
		var t := float(y - top) / (base - 40 - top)
		for x in w:
			var c := im.get_pixel(x, y)
			if c.a < 0.5:
				continue
			if K.hash2(x / 2, y / 3, sd + 1) > t * 1.2:
				var lit := 0.7 - float(x - (cx - 20.0)) / 40.0 * 0.6
				K.px(im, x, y, silver[clampi(roundi(lit * 5.0 + (K.hash2(x, y, sd) - 0.5)), 0, 5)])
	# the broken top: a jagged, splintered edge
	for x in w:
		var tear := int(absf(sin(x * 0.7 + sd)) * 10.0 + K.hash2(x, 0, sd) * 6.0)
		for y in range(0, top + tear):
			K.px(im, x, y, Color(0, 0, 0, 0))
		if im.get_pixel(x, top + tear).a > 0.5:
			K.px(im, x, top + tear, silver[5])
	# old fire scars up both sides
	FoothillFlora.fire_scar(im, cx, base - 1, 17.0, -1.0, 60, sd)
	FoothillFlora.fire_scar(im, cx + 4.0, base - 1, 12.0, 1.0, 34, sd + 2)
	for y in range(top + 10, top + 40):
		for x in range(int(cx + 4.0), int(cx + 12.0)):
			if im.get_pixel(x, y).a > 0.5 and K.hash2(x, y / 2, sd + 4) < 0.4:
				K.px(im, x, y, char_r[clampi(int(K.hash2(x, y, sd) * 3.0), 0, 3)])
	# the tunnel: an arch, dark inside, daylight at the far end, pale cut wood
	var tw := TUNNEL.x
	var th := TUNNEL.y
	for y in range(int(base - th), base + 1):
		for x in range(int(cx - tw / 2.0 - 2.0), int(cx + tw / 2.0 + 3.0)):
			var dx := (x + 0.5 - cx) / (tw / 2.0)
			var up := float(base - y) / th
			var inside := (up < 0.6 or dx * dx + pow((up - 0.6) / 0.4, 2.0) < 1.0) and absf(dx) < 1.0
			var edge := absf(dx) < 1.18 and (up < 0.62 or dx * dx + pow((up - 0.6) / 0.46, 2.0) < 1.0)
			if inside:
				var far := absf(dx) < 0.42 and up < 0.5
				var col := Color("1a1210").lerp(Color("2e2018"), 1.0 - up)
				if far:
					col = Color("6a7a4a") if up < 0.18 else Color("a8b8a0")
				K.px(im, x, y, col)
			elif edge:
				K.px(im, x, y, Color("b89070") if dx < 0.0 else Color("8a6040"))
	FoothillFlora.F.rim(im, 0.5)
	return im


## A steel pipe gate across the old Coulterville Road, swung open.
func gate() -> Image:
	var w := 40
	var h := 16
	var im := K.make(w, h)
	K.shadow(im, 4, h - 2.0, 4.0, 1.2, 0.28)
	K.vline(im, 3, 2, h - 4, iron[2])
	K.vline(im, 4, 2, h - 4, iron[0])
	K.hline(im, 5, 4, 32, Color("c8b040"))
	K.hline(im, 5, 5, 32, Color("8a7a2a"))
	K.hline(im, 5, 9, 32, Color("c8b040"))
	K.hline(im, 5, 10, 32, Color("8a7a2a"))
	for x in [14, 24, 34]:
		K.vline(im, x, 4, 7, Color("8a7a2a"))
	K.outline(im, Color("1e1a18"))
	return im


## A plank picnic table with its benches, seen from the front.
func picnic_table() -> Image:
	var w := 34
	var h := 18
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.0, 15.0, 2.0, 0.28)
	K.rect(im, 3, 4, 28, 3, timber[4])
	K.hline(im, 3, 4, 28, timber[5])
	K.hline(im, 3, 6, 28, timber[1])
	K.rect(im, 1, 10, 32, 2, timber[3])
	K.hline(im, 1, 11, 32, timber[0])
	for x in [6, 27]:
		K.vline(im, x, 7, 8, timber[1])
		K.vline(im, x + 1, 7, 8, timber[2])
	for x in [2, 31]:
		K.vline(im, x, 12, 3, timber[1])
	K.outline(im, Color("1e1a18"))
	return im
