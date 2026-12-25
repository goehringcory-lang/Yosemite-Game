extends SceneTree
## Draws the backpack icons of the clothes described only in the Wardrobe
## (Wardrobe.WEARABLES entries with a "name" that are items): climbing shoes,
## harnesses, hats, glasses, binoculars, a scarf and shirts. Each is a 32×32
## picture in assets/sprites/wardrobe/, in the colors the thing has when you
## wear it, lit from the upper left with the same dark rim as the rest of the
## backpack. Shiny ones get a gold sparkle.
## Run: godot --headless --path . -s res://tools/npcgen/wardrobe_catalog_icons.gd
## then godot --headless --path . --import

const OUT := "res://assets/sprites/wardrobe/"
const OUTLINE := Color("2a1f1a")
const CLEAR := Color(0, 0, 0, 0)

var im: Image


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for id: String in Wardrobe.WEARABLES:
		var w: Dictionary = Wardrobe.WEARABLES[id]
		if str(w.from) != "item" or not w.has("name"):
			continue
		im = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
		_draw(w)
		_outline()
		if w.get("shiny", false):
			_sparkle()
		im.save_png(ProjectSettings.globalize_path(OUT + id + ".png"))
		print("drew ", id)
	quit()


func _draw(w: Dictionary) -> void:
	var look: Dictionary = w.look
	match str(w.slot):
		"feet":
			shoe(Color(str(look.climb_shoe)))
		"harness":
			harness(Color(str(look.harness)), str(w.name).contains("Swami"))
		"hat":
			hat(str(look.hat), Color(str(look.hat_color)), Color(str(look.get("hat_band", Color(str(look.hat_color)).darkened(0.45).to_html()))))
		"eyes":
			glasses(Color(str(look.shades)))
		"neck":
			if look.has("binoculars"):
				binoculars(Color(str(look.binoculars)))
			else:
				scarf(Color(str(look.bandana)))
		"pin":
			museum_pin()
		"top":
			shirt(Color(str(look.top)), Color(str(look.top2)), str(look.top_style))


# ------------------------------------------------------------ drawing kit

func rect(x: int, y: int, w: int, h: int, c: Color) -> void:
	im.fill_rect(Rect2i(x, y, w, h).intersection(Rect2i(Vector2i.ZERO, im.get_size())), c)


func px(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < 32 and y < 32:
		im.set_pixel(x, y, c)


func lit(c: Color, k := 0.25) -> Color:
	return c.lerp(Color("fff4d8"), k)


func shade(c: Color, k := 0.3) -> Color:
	return c.lerp(Color("1d2238"), k)


## A filled ellipse, lit at the upper left and shaded at the lower right.
func blob(cx: float, cy: float, rx: float, ry: float, c: Color, top := -1, bottom := 99) -> void:
	for y in range(maxi(0, floori(cy - ry)), mini(32, ceili(cy + ry) + 1)):
		if y < top or y > bottom:
			continue
		for x in range(maxi(0, floori(cx - rx)), mini(32, ceili(cx + rx) + 1)):
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			var d := dx * dx + dy * dy
			if d > 1.0:
				continue
			var light := -dx * 0.6 - dy * 0.5
			px(x, y, lit(c, 0.3) if light > 0.55 else (shade(c, 0.32) if light < -0.35 else c))


## A dark edge round everything drawn.
func _outline() -> void:
	var src := im.duplicate()
	for y in 32:
		for x in 32:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var p := Vector2i(x, y) + d
				if p.x >= 0 and p.y >= 0 and p.x < 32 and p.y < 32 and src.get_pixelv(p).a > 0.0:
					im.set_pixel(x, y, OUTLINE)
					break


## A four-point gold sparkle in the top right corner (a shiny find).
func _sparkle() -> void:
	var core := Color("fff8e0")
	var gold := Color("f1cf6a")
	px(26, 4, core)
	for k in [1, 2]:
		px(26 - k, 4, gold if k == 1 else Color("d8a63b"))
		px(26 + k, 4, gold if k == 1 else Color("d8a63b"))
		px(26, 4 - k, gold if k == 1 else Color("d8a63b"))
		px(26, 4 + k, gold if k == 1 else Color("d8a63b"))
	px(5, 25, core)
	px(4, 25, gold)
	px(6, 25, gold)
	px(5, 24, gold)
	px(5, 26, gold)


# ------------------------------------------------------------ the things

## A round enamel pin of the Yosemite Museum under a cliff: a gilt rim, blue
## sky, the dark timbered gable and the granite story below it.
func museum_pin() -> void:
	blob(16, 16, 12, 12, Color("d8a63b"))
	blob(16, 16, 10, 10, Color("6fa8c8"))
	for y in range(7, 26):
		for x in range(5, 27):
			var d := Vector2(x + 0.5 - 16, y + 0.5 - 16)
			if d.length() > 10.0:
				continue
			if y >= 9 + absi(x - 21) / 2 + (2 if x < 17 else 0) and y < 23:
				px(x, y, Color("c9bfae") if x < 21 else Color("948a80"))
			if y >= 23:
				px(x, y, Color("437f45"))
	for y in range(12, 18): # the gable
		rect(16 - (y - 10), y, (y - 10) * 2, 1, Color("6e4224") if y > 12 else Color("a56c3f"))
	rect(8, 17, 16, 1, Color("4a2c1c"))
	rect(10, 18, 12, 5, Color("e0d6c2"))
	for x in [11, 14, 18, 20]:
		px(x, 19 + x % 3, Color("948a80"))
	rect(15, 19, 2, 4, Color("4a2c1c"))
	px(12, 20, Color("f1cf6a"))
	px(19, 20, Color("f1cf6a"))
	px(9, 9, Color("fff4d8"))
	px(10, 8, Color("fff4d8"))


## A climbing shoe from the side, toe to the left: the upper in [param c],
## a black rubber rand and sole, and a strap across the instep.
func shoe(c: Color) -> void:
	var rubber := Color("2b2a30")
	# a low upper, sloping from the heel down to a pointed toe
	for y in range(12, 22):
		var from := 17 - (y - 12) if y < 19 else 9 - (y - 19)
		rect(from, y, 26 - from, 1, c)
		px(from, y, lit(c, 0.3))
	rect(17, 11, 8, 1, lit(c, 0.3))
	rect(24, 12, 2, 10, shade(c, 0.3))
	# heel tab
	rect(24, 9, 2, 3, rubber)
	# the rand wraps a downturned toe, and the sole
	rect(5, 20, 5, 2, rubber)
	rect(4, 22, 23, 2, rubber)
	rect(6, 24, 19, 1, shade(rubber, 0.2))
	rect(8, 22, 16, 1, Color("47464d"))
	rect(22, 20, 4, 2, rubber)
	# the strap across the instep, its light buckle edge
	for i in 6:
		px(13 + i, 19 - i, Color("e4ddcc"))
		px(14 + i, 19 - i, Color("bdb8ae"))
	# stitching along the top
	for x in [19, 21, 23]:
		px(x, 13, shade(c, 0.45))


## A harness laid flat: the waist belt round, two leg loops under it, a
## steel buckle, and gear loops.
func harness(c: Color, swami := false) -> void:
	var steel := Color("bdb8ae")
	if swami:
		# webbing wrapped round and round, and a water knot
		for wrap in 4:
			for a in 64:
				var t := a / 64.0 * TAU
				var x := 16 + cos(t) * (11.5 - wrap * 0.6)
				var y := 14 + sin(t) * 7.0 + wrap * 1.5 - 2
				px(roundi(x), roundi(y), lit(c, 0.25) if sin(t) < 0.0 else (shade(c, 0.25) if wrap % 2 else c))
				px(roundi(x), roundi(y) + 1, shade(c, 0.15))
		rect(13, 19, 6, 4, c)
		rect(13, 19, 6, 1, lit(c, 0.3))
		rect(15, 23, 2, 5, shade(c, 0.1))
		rect(18, 23, 2, 4, shade(c, 0.3))
		return
	# waist belt: an ellipse ring
	for a in 64:
		var t := a / 64.0 * TAU
		var x := 16 + cos(t) * 11.5
		var y := 11 + sin(t) * 6.0
		var col := lit(c, 0.3) if sin(t) < -0.3 and cos(t) < 0.3 else (shade(c, 0.3) if sin(t) > 0.4 else c)
		rect(roundi(x) - 1, roundi(y) - 1, 3, 2, col)
	# leg loops
	for side: int in [-1, 1]:
		var cx := 16 + side * 6
		for a in 40:
			var t := a / 40.0 * TAU
			var x := cx + cos(t) * 4.5
			var y := 23 + sin(t) * 5.0
			px(roundi(x), roundi(y), shade(c, 0.15) if side > 0 else c)
			px(roundi(x) + 1, roundi(y), shade(c, 0.25) if side > 0 else lit(c, 0.1))
	# the belay loop joining them
	rect(15, 16, 2, 4, shade(c, 0.2))
	# buckle at the front
	rect(13, 15, 6, 3, steel)
	rect(14, 16, 4, 1, Color("6a6a70"))
	px(13, 15, Color("e4ddcc"))
	# gear loops hanging off the sides
	for x in [5, 26]:
		rect(x, 13, 1, 3, Color("2b2a30"))


func hat(kind: String, c: Color, band: Color) -> void:
	match kind:
		"beanie", "toboggan":
			blob(16, 18, 10, 11, c, -1, 21)
			for x in range(6, 27):
				rect(x, 20, 1, 5, c if x % 2 else shade(c, 0.25))
			rect(6, 20, 1, 5, lit(c, 0.2))
			if kind == "toboggan":
				blob(16, 6, 4.5, 4.2, band)
		"trapper":
			blob(16, 17, 10, 10, c, -1, 19)
			rect(5, 18, 22, 3, band)
			rect(5, 21, 5, 8, band)
			rect(22, 21, 5, 8, shade(band, 0.2))
			rect(5, 18, 22, 1, lit(band, 0.2))
			# fleece tufts
			for x in [6, 9, 23, 26]:
				px(x, 28, shade(band, 0.3))
		"tassel":
			blob(16, 17, 10, 8, c, -1, 20)
			rect(6, 19, 21, 3, band)
			rect(6, 19, 21, 1, lit(band, 0.2))
			# tassel cord and its fringe
			for i in 6:
				px(17 + i, 9 - i / 2, band)
			rect(22, 5, 4, 6, band)
			px(22, 5, lit(band, 0.35))
			for x in [22, 24]:
				px(x, 11, shade(band, 0.3))
		"scarf":
			# a bandana folded to a triangle, its knot at one corner
			for y in range(8, 24):
				var half := (24 - y) * 0.85
				rect(roundi(16 - half), y, roundi(half * 2), 1, c if y > 11 else lit(c, 0.2))
			for y in range(9, 23, 3):
				for x in range(10, 23, 4):
					if absf(x - 16) < (24 - y) * 0.8 - 1:
						px(x + (y % 2), y, Color("f5eee0"))
			rect(24, 6, 4, 3, shade(c, 0.2))
			rect(27, 9, 2, 4, c)
		"wide", "fedora":
			# brim
			blob(16, 22, 15, 4.5, c)
			rect(1, 22, 30, 1, shade(c, 0.15))
			# crown and band
			blob(16, 14, 8.5, 8, c, -1, 20)
			rect(8, 17, 17, 3, band)
			rect(8, 17, 17, 1, lit(band, 0.2))
			if kind == "fedora":
				rect(16, 7, 1, 6, shade(c, 0.35))
			if c.get_luminance() > 0.6:
				# straw: a weave
				for y in range(9, 26, 2):
					for x in range(2 + (y % 4), 30, 4):
						if im.get_pixel(x, y).a > 0.0 and im.get_pixel(x, y) != band:
							px(x, y, shade(c, 0.15))
		"cap":
			blob(15, 18, 10, 9, c, -1, 22)
			rect(5, 22, 23, 2, shade(c, 0.2))
			# the bill, off to the right
			for y in 4:
				rect(18, 22 + y, 12 - y, 1, shade(c, 0.1 + y * 0.08))
			px(15, 9, shade(c, 0.35))
			px(15, 10, shade(c, 0.35))
		"helmet":
			blob(16, 18, 12, 11, c, -1, 22)
			rect(4, 22, 25, 2, shade(c, 0.3))
			for x in [10, 16, 22]:
				rect(x, 11, 2, 2, shade(c, 0.4))
			# chin strap
			rect(7, 24, 1, 4, Color("2b2a30"))
			rect(25, 24, 1, 4, Color("2b2a30"))
			rect(8, 27, 17, 1, Color("2b2a30"))
		"headband":
			# a band in a loop, with its lightning bolt
			for a in 56:
				var t := a / 56.0 * TAU
				var x := 16 + cos(t) * 12.0
				var y := 16 + sin(t) * 6.5
				rect(roundi(x) - 1, roundi(y) - 1, 3, 3, lit(c, 0.2) if sin(t) > 0.0 else shade(c, 0.25))
			for p: Vector2i in [Vector2i(15, 19), Vector2i(16, 20), Vector2i(17, 21), Vector2i(16, 21), Vector2i(15, 22), Vector2i(16, 23)]:
				px(p.x, p.y + 0, Color("f5eee0"))
		"bucket":
			# crown, band, and a brim sloping down
			blob(16, 13, 8.5, 7.5, c, -1, 18)
			rect(8, 16, 17, 2, band)
			for y in 5:
				rect(4 - y / 2, 18 + y, 25 + y, 1, c if y < 3 else shade(c, 0.2))
			rect(4, 18, 4, 3, lit(c, 0.2))
			# flies hooked in the band
			px(11, 16, Color("b3362b"))
			px(14, 16, Color("f1cf6a"))
			px(19, 16, Color("3a86a8"))


## Round dark lenses with leather side shields, and a wire bridge.
func glasses(lens: Color) -> void:
	var leather := Color("92693d")
	for cx in [9, 23]:
		blob(cx, 16, 6, 6, Color("47464d"))
		blob(cx, 16, 4.5, 4.5, lens)
		px(cx - 2, 14, Color("6a6a70"))
		px(cx - 1, 13, Color("93918f"))
	rect(14, 14, 4, 1, Color("6a6a70"))
	# side shields and arms
	rect(1, 12, 3, 8, leather)
	rect(28, 12, 3, 8, shade(leather, 0.25))
	rect(1, 12, 1, 8, lit(leather, 0.2))


## Field binoculars: two barrels, a hinge, eyecups, and the strap.
func binoculars(c: Color) -> void:
	var brass := Color("d8a63b")
	# strap
	for i in 12:
		px(5 + i, 6 + i / 3, Color("6b4829"))
		px(26 - i, 6 + i / 3, Color("6b4829"))
	for cx in [10, 22]:
		rect(cx - 5, 12, 10, 14, c)
		rect(cx - 5, 12, 2, 14, lit(c, 0.25))
		rect(cx + 3, 12, 2, 14, shade(c, 0.3))
		# eyecup and the big lens end
		rect(cx - 4, 9, 8, 3, Color("47464d"))
		rect(cx - 5, 25, 10, 3, brass)
		rect(cx - 5, 25, 2, 3, lit(brass, 0.3))
		rect(cx - 3, 27, 6, 1, Color("63b3c6"))
	# hinge and focus wheel
	rect(14, 14, 4, 6, shade(c, 0.1))
	rect(15, 11, 2, 3, brass)


## A wool scarf, looped once, its fringed ends hanging.
func scarf(c: Color) -> void:
	for a in 48:
		var t := a / 48.0 * TAU
		var x := 16 + cos(t) * 10.0
		var y := 11 + sin(t) * 5.0
		rect(roundi(x) - 2, roundi(y) - 1, 4, 3, lit(c, 0.2) if sin(t) < 0.0 else c)
	rect(17, 14, 5, 13, c)
	rect(21, 14, 1, 13, shade(c, 0.3))
	rect(11, 14, 5, 10, shade(c, 0.15))
	for y in range(16, 26, 3):
		rect(17, y, 5, 1, shade(c, 0.2))
	for x in [17, 19, 21]:
		px(x, 27, lit(c, 0.3))
		px(x, 28, c)
	for x in [11, 13, 15]:
		px(x, 24, c)


## A shirt laid flat: body, sleeves, collar; plaid lines or a jacket's zip.
func shirt(c: Color, alt: Color, style: String) -> void:
	rect(9, 6, 14, 22, c)
	for i in 8:
		rect(3 + i / 2, 7 + i, 6 - i / 2, 1, lit(c, 0.2) if i < 3 else c)
		rect(23, 7 + i, 6 - i / 2, 1, shade(c, 0.2))
	rect(9, 6, 3, 22, lit(c, 0.2))
	rect(20, 6, 3, 22, shade(c, 0.25))
	match style:
		"plaid":
			for y in range(8, 28, 4):
				for x in range(3, 29):
					if im.get_pixel(x, y).a > 0.0:
						px(x, y, alt)
			for x in range(10, 23, 4):
				rect(x, 6, 1, 22, alt.lerp(c, 0.3))
			# collar
			rect(12, 4, 8, 2, shade(c, 0.1))
			rect(15, 6, 2, 2, alt)
		"jacket":
			rect(15, 5, 2, 23, alt)
			rect(15, 5, 1, 23, Color("bdb8ae"))
			rect(11, 3, 10, 3, c)
			rect(11, 3, 10, 1, lit(c, 0.25))
			# a chest pocket's zip
			rect(18, 10, 4, 1, alt)
	# clear the neck hole
	rect(15, 4, 2, 1, CLEAR)
