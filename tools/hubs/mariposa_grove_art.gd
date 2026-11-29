extends "res://tools/hubs/wawona_art.gd"
## The Mariposa Grove's own art, in the style of the Wawona art it extends:
## the named giants of the upper grove (the Faithful Couple, the Clothespin
## Tree, the Telescope Tree, the fallen Wawona Tunnel Tree), the grove's
## Arrival Area restrooms, the South Entrance station, and a burned snag
## from the Washburn Fire of 2022. Written to assets/sprites/mariposa_grove/
## at 16px scale; tools/hubs/rebuild_mariposa_grove.sh moves them onto the
## 32px grid. The lower grove's giants (the Grizzly Giant, the California
## Tunnel Tree, the Fallen Monarch, the plain giants) are in
## foothill_flora_art.gd and shared with Wawona's old grove.

const Foothill = preload("res://tools/hubs/foothill_flora_art.gd")
const MG_OUT := "res://assets/sprites/mariposa_grove/"
const MG_FILES := ["tree_faithful_couple", "tree_clothespin", "tree_telescope", "tree_fallen_wawona_tunnel",
	"arrival_restrooms", "arrival_restrooms_glow", "entrance_station", "entrance_station_glow", "tree_burned_snag",
	"trail_sign_plaza", "trail_sign_arrival", "trail_sign_point", "grove_cabin", "grove_cabin_glow"]


func save_mariposa_grove() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(MG_OUT))
	_mg_write(faithful_couple(), "tree_faithful_couple")
	_mg_write(clothespin_tree(), "tree_clothespin")
	_mg_write(telescope_tree(), "tree_telescope")
	_mg_write(fallen_wawona_tunnel_tree(), "tree_fallen_wawona_tunnel")
	_mg_write(burned_snag(), "tree_burned_snag")
	_mg_write(trail_sign([["WASHBURN TR", 1], ["GROVE 2 MI", 1]]), "trail_sign_plaza")
	_mg_write(trail_sign([["BIG TREES", -1], ["GRIZZLY GIANT", 1], ["UPPER GROVE", 1]]), "trail_sign_arrival")
	_mg_write(trail_sign([["WAWONA 6 MI", -1], ["WAWONA PT", -1], ["CABIN", 1]]), "trail_sign_point")
	var stone := ["2a2622", "3e3832", "564e44", "6e6456", "887c6a", "a49882"]
	var green := ["1c2a22", "2a4030", "3a5640", "4d6e50", "658a64", "84a67c"]
	var rr := building("", {"size": Vector2i(52, 34), "wall": "stone_timber", "label": "RESTROOMS", "seed": 2018,
		"roof": green, "windows": [10, 42], "low": true, "scale": 1.3})
	_mg_write(rr[0], "arrival_restrooms")
	_mg_write(rr[1], "arrival_restrooms_glow")
	var es := building("", {"size": Vector2i(40, 34), "wall": "board", "tone": 2, "label": "SOUTH ENTRANCE", "seed": 1932,
		"roof": stone, "windows": [8, 32], "low": true, "scale": 1.3})
	_mg_write(es[0], "entrance_station")
	_mg_write(es[1], "entrance_station_glow")
	var shake := ["2a2622", "3e3832", "564e44", "6e6456", "887c6a", "a49882"]
	var cabin := building("", {"size": Vector2i(48, 38), "wall": "timber", "label": "GROVE CABIN", "seed": 1931,
		"roof": shake, "windows": [9, 39], "chimney": 40, "porch": true, "scale": 1.3})
	_mg_write(cabin[0], "grove_cabin")
	_mg_write(cabin[1], "grove_cabin_glow")


func _mg_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(MG_OUT + sprite_name + ".png"))


## Two giant sequoias that grew so close their trunks fused at the foot into
## one great base, then rise apart, side by side, each with its own crown.
func faithful_couple() -> Image:
	var w := 132
	var h := 216
	var im := K.make(w, h)
	var sd := 4100
	var base := h - 4
	var bark := FloraArt.ramp(Foothill.BARK_SEQUOIA)
	K.shadow(im, w / 2.0 + 6.0, base + 0.5, 52.0, 6.0, 0.34)
	# the shared base: one wide buttressed foot, both trunks flaring into it
	FloraArt.trunk(im, w / 2.0 - 16.0, base, 22, 26.0, 9.0, bark, sd, 0.3, -3.0, 9, 14.0, true)
	FloraArt.trunk(im, w / 2.0 + 16.0, base, 30, 24.0, 8.0, bark, sd + 1, 0.3, 3.0, 9, 14.0, true)
	for y in range(base - 30, base + 1):
		var t := float(base - y) / 30.0
		var half := lerpf(30.0, 4.0, sqrt(t))
		for x in range(int(w / 2.0 - half), int(w / 2.0 + half)):
			var u := (x - (w / 2.0 - half)) / (half * 2.0)
			var tone := 0.72 - u * 0.5 + (K.hash2(x / 3, y, sd) - 0.5) * 0.2
			if (x + y / 7) % 5 == 0:
				tone -= 0.18
			K.px(im, x, y, FloraArt.shade(bark, tone, x, y))
	Foothill.fire_scar(im, w / 2.0 - 2.0, base - 1, 16.0, -1.0, 30, sd)
	Foothill.sequoia_crown(im, w / 2.0 - 20.0, 4, 104.0, 32.0, sd + 3, 9.0)
	Foothill.sequoia_crown(im, w / 2.0 + 20.0, 12, 110.0, 30.0, sd + 7, 8.0)
	FloraArt.rim(im, 0.5)
	return im


## The Clothespin Tree: fire after fire burned through its foot until it
## stands on two legs, a tall pointed opening between them big enough to
## drive a car through, and it still lives.
func clothespin_tree() -> Image:
	var w := 104
	var h := 210
	var im := K.make(w, h)
	var sd := 4200
	var cx := w / 2.0
	var base := h - 4
	var bark := FloraArt.ramp(Foothill.BARK_SEQUOIA)
	var char_r := FloraArt.ramp(Foothill.CHAR)
	K.shadow(im, cx + 6.0, base + 0.5, 40.0, 5.0, 0.32)
	FloraArt.trunk(im, cx, base, 20, 34.0, 11.0, bark, sd, 0.4, 1.0, 10, 14.0, true)
	Foothill.sequoia_crown(im, FloraArt.trunk_x(cx, 20, base, 20, sd, 0.4, 1.0), 4, 100.0, 34.0, sd + 5, 11.0)
	# the opening: an inverted V, 70 ft high and 16 wide in life, charred
	# black inside with a seam of daylight at its foot
	var oh := 70.0
	for y in range(int(base - oh), base + 1):
		var up := float(base - y) / oh
		var half := 9.0 * (1.0 - up) + 0.6
		for x in range(int(cx - half - 2.0), int(cx + half + 3.0)):
			var dx := (x + 0.5 - cx) / half
			if absf(dx) <= 1.0:
				var col := char_r[clampi(int(K.hash2(x, y / 2, sd) * 2.0 + up * 1.5), 0, 3)]
				if up < 0.12 and absf(dx) < 0.55:
					col = Color("8a9a5a") if up < 0.05 else Color("b8c8a8")
				K.px(im, x, y, col)
			elif absf(dx) <= 1.0 + 2.2 / half:
				K.px(im, x, y, char_r[3])
	FloraArt.rim(im, 0.5)
	return im


## The Telescope Tree: a living giant hollowed by fire from its foot to its
## top. Step through the burned doorway and look up, and the sky shows
## through the trunk like the end of a telescope.
func telescope_tree() -> Image:
	var w := 92
	var h := 204
	var im := K.make(w, h)
	var sd := 4300
	var cx := w / 2.0
	var base := h - 4
	var bark := FloraArt.ramp(Foothill.BARK_SEQUOIA)
	var char_r := FloraArt.ramp(Foothill.CHAR)
	K.shadow(im, cx + 6.0, base + 0.5, 34.0, 5.0, 0.32)
	FloraArt.trunk(im, cx, base, 26, 28.0, 9.0, bark, sd, 0.4, -1.0, 9, 12.0, true)
	Foothill.fire_scar(im, cx, base - 1, 14.0, 1.0, 60, sd)
	Foothill.sequoia_crown(im, FloraArt.trunk_x(cx, 26, base, 26, sd, 0.4, -1.0), 6, 88.0, 28.0, sd + 5, 9.0, true)
	# the doorway into the hollow: a rounded arch, black, a little light
	# falling down the inside from the open top
	var dw := 7.0
	var dh := 20.0
	for y in range(int(base - dh), base + 1):
		var up := float(base - y) / dh
		for x in range(int(cx - dw - 1.0), int(cx + dw + 2.0)):
			var dx := (x + 0.5 - cx - 2.0) / dw
			var inside := absf(dx) < 1.0 and (up < 0.65 or dx * dx + pow((up - 0.65) / 0.35, 2.0) < 1.0)
			if inside:
				var col := Color("140e0c").lerp(Color("3a2a20"), up * 0.6)
				if dx > 0.3 and up > 0.3 and K.hash2(x, y, sd) < 0.25:
					col = Color("5a4430")
				K.px(im, x, y, col)
			elif absf(dx) < 1.3 and up < 0.95:
				K.px(im, x, y, char_r[2])
	FloraArt.rim(im, 0.5)
	return im


## The Wawona Tunnel Tree, cut through in 1881 for the stages and famous on
## a thousand postcards, fell under the snow in the winter of 1968-69. It
## lies where it fell, its root plate on end, the tunnel showing as a great
## notch in the log, the top shattered into pieces where it struck.
func fallen_wawona_tunnel_tree() -> Image:
	var w := 196
	var h := 60
	var im := K.make(w, h)
	var sd := 1969
	var bark := FloraArt.ramp(Foothill.BARK_SEQUOIA)
	K.shadow(im, w / 2.0 + 4.0, h - 5.0, w / 2.0 - 8.0, 4.5, 0.32)
	for x in range(20, w - 34):
		var u := float(x - 20) / (w - 54)
		var half := lerpf(16.0, 8.0, u)
		var cy := h - 6.0 - half
		for y in range(int(cy - half), int(cy + half) + 1):
			var v := (y - (cy - half)) / (half * 2.0)
			var t := 0.85 - v * 0.75 + (K.hash2(x / 4, y, sd) - 0.5) * 0.18
			if (y + x / 9) % 3 == 0:
				t -= 0.14
			K.px(im, x, y, FloraArt.shade(bark, t, x, y))
	# the tunnel, near the foot: an arch-shaped hole through the log, its
	# cut edges pale, the dark inside opening to the ground beyond
	var tx := 52.0
	for y in range(h - 38, h - 5):
		for x in range(int(tx - 12.0), int(tx + 13.0)):
			var dx := (x + 0.5 - tx) / 11.0
			var up := float(h - 6 - y) / 30.0
			var inside := absf(dx) < 1.0 and (up < 0.55 or dx * dx + pow((up - 0.55) / 0.45, 2.0) < 1.0)
			if inside:
				K.px(im, x, y, Color("1a1210").lerp(Color("3a2c20"), up))
			elif absf(dx) < 1.16 and up < 1.02 and im.get_pixel(x, y).a > 0.5:
				K.px(im, x, y, Color("d8a878") if dx < 0.0 else Color("a87048"))
	# the shattered top: broken chunks lying off the end
	for i in 4:
		var bx := w - 32 + i * 8
		var bh := 6 + int(K.hash2(i, 3, sd) * 6.0)
		for y in range(h - 6 - bh, h - 5):
			for x in range(bx, bx + 6):
				K.px(im, x, y, FloraArt.shade(bark, 0.6 - float(x - bx) * 0.06, x, y))
		K.px(im, bx + 5, h - 6 - bh, Color("c89870"))
	# the root plate on end
	var soil := FloraArt.ramp(["241812", "3a281c", "524030", "6a5642", "84705a"])
	for y in range(2, h - 3):
		for x in range(0, 36):
			var dx := (x + 0.5 - 20.0) / 18.0
			var dy := (y + 0.5 - 30.0) / 27.0
			if dx * dx + dy * dy > 1.0 + (K.hash2(x / 2, y / 2, sd) - 0.5) * 0.4:
				continue
			var t := 0.7 - dx * 0.3 - dy * 0.4 + (K.hash2(x, y, sd + 3) - 0.5) * 0.4
			var col := FloraArt.shade(soil, t, x, y)
			if K.hash2(x, y, sd + 5) < 0.08:
				col = Color("9a8a72")
			K.px(im, x, y, col)
	for i in 9:
		var a := float(i) / 9.0 * TAU + 0.3
		var p := Vector2(20.0, 30.0) + Vector2(cos(a) * 17.0, sin(a) * 25.0)
		FloraArt.limb(im, p.x, p.y, p.x + cos(a) * 7.0, p.y + sin(a) * 6.0, 2.2, 0.8, soil, sd + i, 1.0)
	FloraArt.rim(im, 0.5)
	return im


## A pine killed in the Washburn Fire of July 2022, which burned up the
## slope from the Washburn Trail toward the grove: a black, barkless spar
## with a few broken limbs. The sequoias, fire-proofed by their bark and
## by the prescribed burns, came through.
func burned_snag() -> Image:
	var w := 40
	var h := 120
	var im := K.make(w, h)
	var sd := 2022
	var cx := w / 2.0
	var base := h - 4
	var char_r := FloraArt.ramp(Foothill.CHAR + ["54443a"])
	K.shadow(im, cx + 4.0, base + 0.5, 9.0, 2.5, 0.3)
	FloraArt.trunk(im, cx, base, 6, 7.0, 2.0, char_r, sd, 0.6, 1.0, 4, 3.0)
	for i in 5:
		var y := 30.0 + i * 15.0
		var side := -1.0 if i % 2 == 0 else 1.0
		var x0 := FloraArt.trunk_x(cx, int(y), base, 6, sd, 0.6, 1.0)
		FloraArt.limb(im, x0, y, x0 + side * (7.0 + K.hash2(i, 1, sd) * 6.0), y - 5.0, 2.0, 0.8, char_r, sd + i, 1.0)
	FloraArt.rim(im, 0.5)
	return im


## A wooden trail post with arrow boards: [param boards] are [label, -1 for
## left or 1 for right], top to bottom.
func trail_sign(boards: Array) -> Image:
	var w := 104
	var h := 36
	var im := K.make(w, h)
	var wood := _ramp(["2e2418", "4a3a28", "665238", "84704e", "a08c66"])
	K.shadow(im, w / 2.0, h - 2.5, 6.0, 1.6, 0.3)
	K.rect(im, w / 2 - 1, 3, 3, h - 6, wood[2])
	K.vline(im, w / 2 - 1, 3, h - 6, wood[4])
	K.vline(im, w / 2 + 1, 3, h - 6, wood[0])
	for i in boards.size():
		var label: String = boards[i][0]
		var dir: int = boards[i][1]
		var y := 5 + i * 7
		var bw := K.text_width(label) + 6
		var x := w / 2 - bw + 3 if dir < 0 else w / 2 - 2
		K.rect(im, x, y, bw, 7, wood[2])
		K.hline(im, x, y, bw, wood[4])
		K.hline(im, x, y + 6, bw, wood[0])
		var tip := x - 1 if dir < 0 else x + bw
		K.vline(im, tip, y + 1, 5, wood[2])
		K.vline(im, tip + dir, y + 2, 3, wood[2])
		K.px(im, tip + dir * 2, y + 3, wood[1])
		K.text(im, x + 3, y + 1, label, Color("ecdcb2"), wood[0])
	K.outline(im, Color("231a16"))
	return im
