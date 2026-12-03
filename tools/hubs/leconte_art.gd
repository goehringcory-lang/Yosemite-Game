extends "res://tools/hubs/camp4_art.gd"
## The LeConte Memorial Lodge (since 2016 the Yosemite Conservation Heritage
## Center), the Sierra Club's granite lodge across Southside Drive from
## Housekeeping Camp, in the Valley's look (the Ahwahnee ramps, light from the
## upper left, dark rim).
##
## Drawn from the 1985 National Historic Landmark nomination (L. S. Harrison),
## the Sierra Club's history page and photographs: John White's 1903 design,
## a Y in plan. The main block's very steep wood-shingle roof ends at the
## front in a three-sided hip over the entrance, so from the front it rises
## like a tall shingled cone. Two small wings (8 by 12 feet) reach out at 45
## degrees from the front corners, with low gable roofs and tall stone
## parapets at their gable ends, each with a small shuttered window that has a
## half-moon sawn in it. The walls are rough-cut granite laid in rough-coursed
## ashlar. Every roof flares out a little at the eaves (a broken pitch). The
## wood entrance door fits a Tudor arch in the stonework, between nine-light
## casements, on a small hexagonal concrete porch held between the wings by
## two low stone walls with concrete caps, up a flight of stone steps. The
## big fireplace is on the back wall, so the chimney rises behind the roof.
##
## In the game every building shows its front to the camera, so the lodge's
## door faces the viewer (the real one faces north, toward the road).
##
## Written to assets/sprites/buildings/ as leconte_lodge(.png, _glow.png) at
## the 16px scale, then upgraded with
## `python3 tools/art32/upgrade.py --fresh` on just those files.
## Anchored at its bottom center.
##
## Preview: godot --headless --path . -s res://tools/hubs/preview_leconte_art.gd

const LECONTE_FILES := ["leconte_lodge", "leconte_lodge_glow"]
const LODGE_W := 96
const LODGE_H := 90
## Where the steps meet the ground and the door stands, in 16px from the
## sprite's top-left (the scene places the door and the path from these).
const LODGE_GROUND := 87
const LODGE_DOOR_X := 48

## Weathered cedar shingles: silver grey with a little warmth, as in the
## photographs.
var shake: Array[Color] = []
var lodge_glass: Array = []


func _init() -> void:
	super()
	shake = _ramp(["2d2924", "443d35", "5c5348", "756b5d", "8e8373", "a89c8a", "c1b5a1"])


func save_leconte() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var lodge := lodge()
	_write(lodge, "leconte_lodge")
	_write(lodge_glow(lodge), "leconte_lodge_glow")


# ---------------------------------------------------------------- materials

## Shingles inside a polygon: courses 3 px tall, staggered butts, lit by
## [param lit] (-0.5 shade .. 0.5 sun). [param flare] rows at the bottom of
## the polygon get a darker butt line, for the kick at the eave.
func shingle_poly(im: Image, pts: PackedVector2Array, lit: float, sd: int, course := 3) -> void:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	for y in range(floori(r.position.y), ceili(r.end.y) + 1):
		for x in range(floori(r.position.x), ceili(r.end.x) + 1):
			if not Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
				continue
			var ci := y / course
			var inrow := y % course
			var off := (ci % 2) * 2
			var shi := (x + off) / 4
			var n := K.hash2(shi, ci, sd)
			var t := 0.5 + lit + (n - 0.5) * 0.3
			if inrow == course - 1:
				t -= 0.34
			elif inrow == 0:
				t += 0.06
			if (x + off) % 4 == 3 and inrow < course - 1:
				t -= 0.2
			if K.hash2(x, y, sd + 9) > 0.95:
				t += 0.12
			var col := shake[clampi(roundi(t * (shake.size() - 1)), 0, shake.size() - 1)]
			# a little lichen and moss low on the shaded side
			if lit < 0.0 and vnoise(x * 0.2, y * 0.25, sd + 4) > 0.72 and n > 0.4:
				col = col.lerp(moss[1], 0.45)
			K.px(im, x, y, col)


## Rough-coursed granite ashlar inside a polygon: the Ahwahnee's stone wall,
## lightened or darkened by [param bias], masked to the shape.
func stone_poly(im: Image, pts: PackedVector2Array, sd: int, bias := 0.5, course_min := 4, course_var := 3) -> void:
	var r := Rect2i(Rect2(pts[0], Vector2.ZERO).expand(pts[1]))
	for p in pts:
		r = r.expand(Vector2i(p))
	r = r.grow(1)
	var tmp := K.make(r.size.x, r.size.y)
	stone_wall(tmp, 0, 0, r.size.x, r.size.y, sd, bias, course_min, course_var, false)
	for y in r.size.y:
		for x in r.size.x:
			if Geometry2D.is_point_in_polygon(Vector2(r.position.x + x + 0.5, r.position.y + y + 0.5), pts):
				K.px(im, r.position.x + x, r.position.y + y, tmp.get_pixel(x, y))


## A concrete cap along a wall top or a parapet edge: a light line over a
## shaded one.
func cap_line(im: Image, a: Vector2, b: Vector2) -> void:
	line(im, a, b, Color("d8d2c4"))
	line(im, a + Vector2(0, 1), b + Vector2(0, 1), Color("9c968a"))


## A wood casement with [param panes_x] by [param panes_y] lights (nine-light
## casements are 3 by 3), dark glass with a sky glint; recorded for the glow.
func casement(im: Image, x: int, y: int, w: int, h: int, sd: int) -> void:
	K.rect(im, x - 1, y - 1, w + 2, h + 2, timber[0])
	for gy in h:
		for gx in w:
			var v := float(gy) / maxi(1, h - 1)
			var col: Color = sky[clampi(roundi((0.7 - v * 0.7) * 4.0 + (K.hash2(gx, gy, sd) - 0.5)), 0, 4)].darkened(0.35 + v * 0.2)
			if (gx + gy) % 5 == 1 and gy < h - 2:
				col = col.lightened(0.18)
			K.px(im, x + gx, y + gy, col)
	# muntins: thirds each way, in dark-stained wood
	for i in range(1, 3):
		K.vline(im, x + (w * i) / 3, y, h, timber[1])
		K.hline(im, x, y + (h * i) / 3, w, timber[1])
	K.hline(im, x - 1, y - 1, w + 2, timber[2])
	# a granite sill
	K.hline(im, x - 1, y + h + 1, w + 2, granite[5])
	K.hline(im, x - 1, y + h + 2, w + 2, granite[1])
	lodge_glass.append(Rect2i(x, y, w, h))


## A small parapet window shuttered with plain boards, a half-moon sawn in.
func moon_shutter(im: Image, x: int, y: int) -> void:
	K.rect(im, x - 1, y - 1, 6, 9, granite[0])
	for yy in 7:
		for xx in 4:
			K.px(im, x + xx, y + yy, timber[3 if xx % 2 == 0 else 2])
	K.hline(im, x, y, 4, timber[4])
	# the half-moon sawn through the boards, dark behind
	for p: Vector2i in [Vector2i(2, 1), Vector2i(1, 2), Vector2i(1, 3), Vector2i(1, 4), Vector2i(2, 5)]:
		K.px(im, x + p.x, y + p.y, Color("1a120c"))


# ---------------------------------------------------------------- the lodge

func lodge() -> Image:
	var w := LODGE_W
	var h := LODGE_H
	var cx := float(LODGE_DOOR_X)
	var g := LODGE_GROUND
	var c := int(cx)
	var im := K.make(w, h)
	lodge_glass.clear()
	K.shadow(im, cx, g - 1.5, 46.0, 4.5, 0.3)

	# --- the chimney: on the back wall, on the ridge line behind the apex,
	# a stub showing over the cone
	var chx := c - 2
	stone_poly(im, PackedVector2Array([Vector2(chx, 6), Vector2(chx + 5, 6), Vector2(chx + 5, 20), Vector2(chx, 20)]), 41, 0.56, 3, 2)
	shade(im, chx + 3, 6, 2, 14, granite[0], 0.0, 0.8, 0.4, false)
	K.rect(im, chx - 1, 4, 7, 2, granite[4])
	K.hline(im, chx - 1, 4, 7, granite[6])
	K.hline(im, chx - 1, 6, 7, granite[1])

	# --- the main roof: a steep cone of shingles (the front's three-sided
	# hip), its side slopes running back
	var apex := Vector2(cx, 13)
	var eave_y := 57.0
	var left := PackedVector2Array([apex, Vector2(cx - 14, eave_y), Vector2(cx - 24, eave_y - 5), Vector2(cx - 21, eave_y - 9)])
	var front := PackedVector2Array([apex, Vector2(cx + 14, eave_y), Vector2(cx - 14, eave_y)])
	var right := PackedVector2Array([apex, Vector2(cx + 21, eave_y - 9), Vector2(cx + 24, eave_y - 5), Vector2(cx + 14, eave_y)])
	shingle_poly(im, left, 0.15, 121)
	shingle_poly(im, front, -0.01, 122)
	shingle_poly(im, right, -0.15, 123)
	# the broken pitch: the last courses kick out past the slope
	var flare_l := PackedVector2Array([Vector2(cx - 24, eave_y - 5), Vector2(cx - 14, eave_y), Vector2(cx - 14, eave_y + 3), Vector2(cx - 27, eave_y - 2)])
	var flare_f := PackedVector2Array([Vector2(cx - 14, eave_y), Vector2(cx + 14, eave_y), Vector2(cx + 15, eave_y + 3), Vector2(cx - 15, eave_y + 3)])
	var flare_r := PackedVector2Array([Vector2(cx + 14, eave_y), Vector2(cx + 24, eave_y - 5), Vector2(cx + 27, eave_y - 2), Vector2(cx + 14, eave_y + 3)])
	shingle_poly(im, flare_l, 0.05, 124)
	shingle_poly(im, flare_f, -0.1, 125)
	shingle_poly(im, flare_r, -0.24, 126)
	# the hips: the facets' light tells them apart; a shade line on the right
	line(im, apex + Vector2(1, 1), Vector2(cx + 15, eave_y), shake[2])
	# the fascia under the flare
	line(im, Vector2(cx - 27, eave_y - 1), Vector2(cx - 15, eave_y + 4), timber[0])
	line(im, Vector2(cx - 15, eave_y + 4), Vector2(cx + 15, eave_y + 4), timber[0])
	line(im, Vector2(cx + 15, eave_y + 4), Vector2(cx + 27, eave_y - 1), timber[0])
	K.px(im, c, 10, shake[6])
	K.px(im, c, 11, shake[4])

	# --- the wings: a low gable roof each, tucked under the main eave, then
	# the wing's front wall, set back at its 45 degrees
	for side: int in [-1, 1]:
		var ix := cx + side * 18.0   # where the wing meets the main block
		var px_ := cx + side * 30.0  # the parapet's inner edge
		var lit := 0.08 if side < 0 else -0.16
		var roof_pts := PackedVector2Array([Vector2(px_, 58), Vector2(ix + side * 6.0, 58), Vector2(ix, 61), Vector2(ix, 67), Vector2(px_, 65)])
		shingle_poly(im, roof_pts, lit, 70 + side)
		line(im, Vector2(px_, 58), Vector2(ix + side * 6.0, 58), shake[5] if side < 0 else shake[3])
		line(im, Vector2(px_, 66), Vector2(ix, 68), timber[0])
		var wall := PackedVector2Array([Vector2(px_, 66), Vector2(ix, 68), Vector2(ix, 79), Vector2(px_, 79)])
		stone_poly(im, wall, 80 + side, 0.6 if side < 0 else 0.46)
		shade(im, mini(int(px_), int(ix)), 66, 12, 4, granite[0], 0.9, 0.0, 0.45)
		# a nine-light paired casement with its transom
		var wx := int((px_ + ix) / 2.0) - 3
		K.rect(im, wx, 69, 6, 1, sky[0].darkened(0.4))
		lodge_glass.append(Rect2i(wx, 69, 6, 1))
		casement(im, wx, 71, 6, 5, 90 + side)

	# --- the wings' parapet gable ends: broad stone gables standing over
	# the wing roofs, with concrete copings and a block at each peak
	for side: int in [-1, 1]:
		var ox := cx + side * 37.0
		var face := PackedVector2Array([
			Vector2(ox - 8, 79), Vector2(ox - 8, 60), Vector2(ox - 1, 50), Vector2(ox + 1, 50), Vector2(ox + 8, 60), Vector2(ox + 8, 79)])
		stone_poly(im, face, 60 + side, 0.62 if side < 0 else 0.46)
		if side > 0:
			shade(im, int(ox) - 8, 50, 16, 29, granite[0], 0.1, 0.35, 0.3, false)
		cap_line(im, Vector2(ox - 8, 60), Vector2(ox - 1, 50))
		cap_line(im, Vector2(ox + 1, 50), Vector2(ox + 8, 60))
		K.rect(im, int(ox) - 2, 48, 5, 3, Color("cfc8b8"))
		K.hline(im, int(ox) - 2, 48, 5, Color("e4ddcc"))
		K.hline(im, int(ox) - 2, 50, 5, Color("8e887c"))
		moon_shutter(im, int(ox) - 2, 60)

	# --- the main block's front wall, behind the porch, on a stone base
	var mw := PackedVector2Array([Vector2(cx - 18, 61), Vector2(cx + 18, 61), Vector2(cx + 18, 79), Vector2(cx - 18, 79)])
	stone_poly(im, mw, 101, 0.62)
	shade(im, c + 6, 61, 12, 18, granite[0], 0.0, 0.3, 0.3, false)
	shade(im, c - 18, 61, 36, 4, granite[0], 0.9, 0.1, 0.45)

	# the door: a Tudor arch in dressed stone, the wood door fitted to it
	var dx := c - 4
	var dtop := 65
	var dbot := 79
	for yy in range(dtop - 2, dbot):
		for xx in range(dx - 2, dx + 11):
			if _tudor_in(xx - dx + 0.5, yy - dtop + 0.5, 9.0, 2.0):
				continue
			if _tudor_in(xx - dx + 0.5, yy - dtop + 2.5, 13.0, 0.0, -2.0):
				var t := 0.66 + (K.hash2(xx / 2, yy / 3, 7) - 0.5) * 0.2 - float(xx - dx) * 0.012
				K.px(im, xx, yy, granite[clampi(roundi(t * 6.0), 0, 6)])
	for yy in range(dtop, dbot):
		for xx in range(dx, dx + 9):
			if not _tudor_in(xx - dx + 0.5, yy - dtop + 0.5, 9.0, 2.0):
				continue
			var plank := (xx - dx) / 3
			var t := 0.45 + (K.hash2(plank, yy / 5, 8) - 0.5) * 0.15 - float(xx - dx) * 0.02
			if (xx - dx) % 3 == 2:
				t -= 0.25
			K.px(im, xx, yy, timber[clampi(roundi(t * 5.0), 0, 5)])
	K.hline(im, dx + 1, 69, 4, iron[1])
	K.hline(im, dx + 1, 75, 4, iron[1])
	K.px(im, dx + 6, 73, Color("c8a050"))
	# nine-light casements either side of the door
	casement(im, c - 14, 67, 5, 6, 111)
	casement(im, c + 10, 67, 5, 6, 112)

	# --- the porch: concrete, hexagonal, between the wings
	poly(im, PackedVector2Array([Vector2(cx - 18, 79), Vector2(cx + 18, 79), Vector2(cx + 22, 81), Vector2(cx - 22, 81)]), Color("a8a194"))
	K.hline(im, c - 18, 79, 36, Color("7e776c"))
	# the two low stone walls bounding it, from the parapets forward
	for side: int in [-1, 1]:
		var a := Vector2(cx + side * 30.0, 76)
		var b := Vector2(cx + side * 15.0, 81)
		var lw := PackedVector2Array([a, b, b + Vector2(0, 5), a + Vector2(0, 8)])
		stone_poly(im, lw, 130 + side, 0.42 if side < 0 else 0.32, 3, 2)
		line(im, a + Vector2(0, -1), b + Vector2(0, -1), Color("b8b2a4"))
	# the steps: wide granite treads down to the path
	for i in 3:
		var y := 81 + i * 2
		var half := 13 + i * 2
		K.hline(im, c - half, y, half * 2, granite[5])
		K.hline(im, c - half, y + 1, half * 2, granite[2])
		K.px(im, c - half, y, granite[3])
	K.hline(im, c - 19, g - 1, 38, granite[1])
	K.outline(im, RIM)
	return im


## Inside a Tudor arch [param w] wide whose straight jambs start [param rise]
## px below the top: a flattened pointed arch, two quarter curves meeting at
## a point. [param pad] widens it (for the stone band round the opening).
func _tudor_in(x: float, y: float, w: float, rise: float, pad := 0.0) -> bool:
	var xx := x - pad
	if xx < 0.0 or xx > w:
		return false
	var top := rise + 2.0
	if y >= top:
		return true
	# the curve: high at the middle, falling to the springing at each side
	var u := absf(xx - w / 2.0) / (w / 2.0)
	var curve := top - (1.0 - u * u) * (top + 0.5) * 0.9 - (1.0 - u) * 1.2
	return y >= curve


## The glass that lights up at dusk: every window, warmer at the bottom,
## with a soft halo where it falls on the stone.
func lodge_glow(final: Image) -> Image:
	var im := K.make(final.get_width(), final.get_height())
	for r: Rect2i in lodge_glass:
		for ring in range(2, 0, -1):
			var a := 0.12 if ring == 2 else 0.2
			for yy in range(r.position.y - ring, r.end.y + ring):
				for xx in range(r.position.x - ring, r.end.x + ring):
					if not r.has_point(Vector2i(xx, yy)) and final.get_pixel(xx, yy).a > 0.5:
						K.px(im, xx, yy, Color(1.0, 0.72, 0.3, a))
		for yy in range(r.position.y, r.end.y):
			for xx in range(r.position.x, r.end.x):
				var t := float(yy - r.position.y) / maxi(1, r.size.y - 1)
				K.px(im, xx, yy, Color(1.0, 0.8 - t * 0.12, 0.38, 0.6 - t * 0.15))
	return im
