class_name PortraitPainter
extends RefCounted
## Paints a head-and-shoulders portrait from a look (the same Dictionary a
## walking sheet is painted from; keys in tools/npcgen/looks.gd). The cast's
## are painted ahead of time by tools/npcgen/portraits.gd; the player's is
## painted in the game from the look they chose (PlayerLook).
##
##   var strip: Image = PortraitPainter.new().strip(look, "player")
##
## The picture is 160x160 and the conversation box shows it at half its UI
## size (80x80 on the menu layer, which is scaled 2x), so one art pixel is one
## game pixel, as everywhere else. Shapes are placed on an 80-unit grid (the
## size of the box) and rasterized at the full 160: curves, hair, weave and
## features are drawn one pixel fine. Jaw, nose, brows and lips differ a
## little from person to person (seeded by their id).
##
## Everything is painted from the same ramps as the walking figures
## (PersonPass.RAMPS): a shade or a light is the next tone of the ramp, and
## the outline is the ink of what it goes round.

const R := 160
## Picture pixels to a grid unit.
const U := 2
const OUTLINE := Color("2a1f1a")
const BLUSH := Color("e07a70")
const MOUTH := Color("9a4a44")
const GLINT := Color("fbf6ea")
const EYE_WHITE := Color("f4eee2")
## Portraits.MOODS is this list. New moods go on the end, so a strip's first
## faces stay where they always were.
const MOODS := ["neutral", "happy", "sad", "surprised", "laugh", "thinking", "stern"]
## Each mood is painted three ways: as it is, blinking, and with the mouth
## open mid-word (the conversation box moves between them as the words type
## out). A strip is every mood still, then every mood blinking, then every
## mood talking.
const FRAMES := ["still", "blink", "talk"]
const STILL := 0
const BLINK := 1
const TALK := 2
const TEETH := Color("f4eee2")
const TONGUE := Color("c8605a")
## Hats that leave the crown of the head (and its hair) showing.
const OPEN_HATS := ["", "headband", "scarf", "bonnet", "headphones"]

var im: Image
var _rng := RandomNumberGenerator.new()
## This person's face: how wide the jaw, how square, which nose, how heavy
## the brows and how full the lips.
var _jaw := 0.0
var _square := 2.7
var _nose := 0
var _brow := 2
var _lips := 0


## Every mood of one person, side by side. [param id] seeds the small random
## touches, so the same person is painted the same way every time.
func strip(look: Dictionary, id: String) -> Image:
	var out := Image.create_empty(R * MOODS.size() * FRAMES.size(), R, false, Image.FORMAT_RGBA8)
	for f in FRAMES.size():
		for i in MOODS.size():
			out.blit_rect(paint(look, id, MOODS[i], f), Rect2i(0, 0, R, R), Vector2i((f * MOODS.size() + i) * R, 0))
	return out


# ------------------------------------------------------------ helpers

## [param v] as a color. A look's own colors (written as hex) land on the ramp
## the walking figure uses for them.
func col(v) -> Color:
	return v if v is Color else PersonPass.colors()[FigurePainter32._base(v)]


## A grid unit's block of pixels, for areas laid down a unit at a time.
func px(x: int, y: int, c) -> void:
	rect(x, y, 1, 1, c)


## One picture pixel, in picture coordinates.
func dot(x: int, y: int, c) -> void:
	if x >= 0 and y >= 0 and x < R and y < R:
		im.set_pixel(x, y, col(c))


## The pixel at grid point ([param x], [param y]).
func at(x: int, y: int) -> Color:
	return im.get_pixel(clampi(x * U, 0, R - 1), clampi(y * U, 0, R - 1))


func rect(x: int, y: int, w: int, h: int, c) -> void:
	im.fill_rect(Rect2i(x * U, y * U, w * U, h * U).intersection(Rect2i(0, 0, R, R)), col(c))


## A one-pixel line between two grid points.
func line(x0: float, y0: float, x1: float, y1: float, c) -> void:
	var a := Vector2(x0, y0) * U
	var b := Vector2(x1, y1) * U
	var n := maxi(ceili(maxf(absf(b.x - a.x), absf(b.y - a.y))), 1)
	var ink := col(c)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		dot(roundi(p.x), roundi(p.y), ink)


## A curve from a to b, bent toward [param via], [param thick] pixels deep.
func curve(a: Vector2, via: Vector2, b: Vector2, c, thick := 1) -> void:
	a *= U
	via *= U
	b *= U
	var n := int((a.distance_to(via) + via.distance_to(b)) * 1.5) + 1
	var ink := col(c)
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(via, t).lerp(via.lerp(b, t), t)
		for k in thick:
			dot(roundi(p.x), roundi(p.y) + k, ink)


## [param c] down its ramp, a tone or more by how strong [param k] is.
func darker(c, k := 0.22) -> Color:
	return _toned(col(c), -clampi(roundi(k / 0.17), 1, 3), k)


func lighter(c, k := 0.18) -> Color:
	return _toned(col(c), clampi(roundi(k / 0.17), 1, 3), k)


func _toned(c: Color, steps: int, k: float) -> Color:
	var i := PersonPass.exact(c)
	if i >= 0:
		return PersonPass.colors()[FigurePainter32._tone(i, steps)]
	return c.lightened(k) if steps > 0 else c.darkened(k)


## Darkens (or lights) whatever is already painted at a pixel (picture
## coordinates).
func shade_dot(x: int, y: int, k := 0.17) -> void:
	if x >= 0 and y >= 0 and x < R and y < R and im.get_pixel(x, y).a > 0.5:
		im.set_pixel(x, y, darker(im.get_pixel(x, y), k))


func light_dot(x: int, y: int, k := 0.17) -> void:
	if x >= 0 and y >= 0 and x < R and y < R and im.get_pixel(x, y).a > 0.5:
		im.set_pixel(x, y, lighter(im.get_pixel(x, y), k))


## The same for a grid unit's block.
func shade_px(x: int, y: int, k := 0.17) -> void:
	for i in U * U:
		shade_dot(x * U + i % U, y * U + i / U, k)


func light_px(x: int, y: int, k := 0.17) -> void:
	for i in U * U:
		light_dot(x * U + i % U, y * U + i / U, k)


## The weave of cloth: fine broken threads, a shade down, over whatever is
## the color [param on] between grid rows [param y0] and [param y1].
func _weave(on: Color, y0: int, y1: int) -> void:
	for y in range(y0 * U, mini(y1 * U, R)):
		for x in R:
			if (x + y * 3) % 13 == 0 and y % 4 == 0 and im.get_pixel(x, y) == on:
				im.set_pixel(x, y, darker(on, 0.14))


## An ellipse lit from the upper left: a light rim up there, shade on the
## lower right. [param from_y] clips off everything above that row. A
## [param square] over 2 fills out the corners (a face's cheeks and jaw).
func shaded(cx: float, cy: float, rx: float, ry: float, c, from_y := -100, to_y := 200, square := 2.0) -> void:
	var base := col(c)
	var dark := darker(base, 0.17)
	var deep := darker(base, 0.34)
	var light := lighter(base, 0.17)
	for y in range(maxi(floori((cy - ry) * U), from_y * U), mini(ceili((cy + ry) * U) + 1, (to_y + 1) * U)):
		for x in range(floori((cx - rx) * U), ceili((cx + rx) * U) + 1):
			var dx := ((x + 0.5) / U - cx) / rx
			var dy := ((y + 0.5) / U - cy) / ry
			var d := pow(absf(dx), square) + pow(absf(dy), square)
			if d > 1.0:
				continue
			var lit := -dx * 0.7 - dy * 0.6
			var shade := base
			if lit < -0.8:
				shade = deep
			elif lit < -0.42:
				shade = dark
			elif lit > 0.56 and d > 0.3:
				shade = light
			if x >= 0 and y >= 0 and x < R and y < R:
				im.set_pixel(x, y, shade)


## Light from the upper left on the whole silhouette: a lit edge where the
## figure meets the air above or to the left, and shadow where it meets it
## below or to the right. Only the outer edge is touched.
func _rim_light() -> void:
	var src := im.duplicate() as Image
	for y in R:
		for x in R:
			var c := src.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var air_up := y < 1 or src.get_pixel(x, y - 1).a < 0.5
			var air_left := x < 1 or src.get_pixel(x - 1, y).a < 0.5
			var air_down := y >= R - 1 or src.get_pixel(x, y + 1).a < 0.5
			var air_right := x >= R - 1 or src.get_pixel(x + 1, y).a < 0.5
			if (air_up or air_left) and not (air_down or air_right):
				im.set_pixel(x, y, lighter(c, 0.16))
			elif (air_down or air_right) and not (air_up or air_left) and y < R - 1:
				im.set_pixel(x, y, darker(c, 0.2))


func outline() -> void:
	var edge: Array[Vector2i] = []
	var inks: Array[Color] = []
	for y in R:
		for x in R:
			if im.get_pixel(x, y).a > 0.5:
				continue
			for d: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]:
				var n := Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < R and n.y < R and im.get_pixel(n.x, n.y).a > 0.5:
					var i := PersonPass.exact(im.get_pixel(n.x, n.y))
					edge.append(Vector2i(x, y))
					inks.append(PersonPass.colors()[FigurePainter32._ink(i)] if i >= 0 else OUTLINE)
					break
	for i in edge.size():
		im.set_pixelv(edge[i], inks[i])


# ------------------------------------------------------------ the portrait

func paint(look: Dictionary, id: String, mood := "neutral", frame := STILL) -> Image:
	im = Image.create_empty(R, R, false, Image.FORMAT_RGBA8)
	_rng.seed = hash(id)
	_jaw = _rng.randf_range(-0.9, 0.9)
	_square = _rng.randf_range(2.4, 3.0)
	_nose = _rng.randi_range(0, 2)
	_brow = _rng.randi_range(1, 2)
	_lips = _rng.randi_range(0, 1)
	var skin := PersonPass.colors()[FigurePainter32.skin_tone(look)]
	var hair := PersonPass.colors()[FigurePainter32.hair_tone(look.get("hair", "4a3020"))]
	look = look.duplicate()
	look["skin"] = skin
	look["hair"] = hair
	if look.has("beard_color"):
		look["beard_color"] = PersonPass.colors()[FigurePainter32.hair_tone(look.beard_color)]
	var style: String = look.get("hair_style", "short")
	var hat: String = look.get("hat", "")
	if look.get("waves", false):
		_waves_back(hair)
	elif style == "long" or style == "braid":
		_hair_back(hair, style)
	_torso(look)
	_weave(col(look.get("top", "6a6a6a")), 56, 80)
	_neck(skin)
	if look.get("top_style", "") == "vneck":
		_turtleneck(col(look.get("top2", "f4f0e4")), col(look.get("top", "6a6a6a")))
	if look.has("tattoos"):
		_tattoos(col(look.tattoos), look)
	if look.has("bandana"):
		_bandana(col(look.bandana))
	_head(skin)
	_face(look, skin, mood, frame)
	if look.get("waves", false):
		_waves_front(hair)
	else:
		_hair_front(hair, style, hat not in OPEN_HATS)
	if look.get("beard", "none") != "none":
		_beard(look.beard, col(look.get("beard_color", hair)))
	_cast_shadows(skin)
	if hat != "":
		var felt = look.get("hat_color", "5a4a3a")
		_hat(hat, col(felt), col(look.get("hat_band", darker(felt, 0.4))))
		_cast_shadows(skin)
	if look.get("glasses", false):
		_glasses(col(look.shades) if look.has("shades") else Color(0, 0, 0, 0))
	if look.has("aviators"):
		_aviators(col(look.aviators))
	var shown := "happy" if mood == "neutral" and look.get("grin", false) else mood
	if look.has("lips") and shown in ["neutral", "happy", "laugh"]:
		_full_lips(shown, col(look.lips), skin, frame)
	else:
		_mouth(shown, skin, frame)
	_rim_light()
	outline()
	return im


## Long hair or a braid, behind the shoulders.
func _hair_back(hair: Color, style: String) -> void:
	if style == "long":
		shaded(40, 45, 23, 30, hair, 20, 74)
		for x: int in [20, 23, 57, 60]:
			curve(Vector2(x + (3 if x < 40 else -3), 34), Vector2(x, 52), Vector2(x + 1, 68), darker(hair, 0.17))
	else:
		shaded(40, 36, 21, 21, hair)
		# the braid over the right shoulder
		for i in 6:
			var c := hair if i % 2 == 0 else darker(hair, 0.15)
			shaded(56 + (i % 2), 49 + i * 5, 4.4, 3.8, c)
			line(54, 49 + i * 5, 58, 51 + i * 5, darker(hair, 0.34))


func _torso(look: Dictionary) -> void:
	var top := col(look.get("top", "6a6a6a"))
	var top2 := col(look.get("top2", darker(top, 0.3)))
	var top_style: String = look.get("top_style", "shirt")
	var fold := darker(top, 0.17)
	var deep := darker(top, 0.34)
	# shoulders: a smooth slope from the neck out and down
	for y in range(57, R):
		var t := clampf((y - 57) / 11.0, 0.0, 1.0)
		var half := 13.0 + 18.0 * sqrt(1.0 - (1.0 - t) * (1.0 - t))
		for x in range(roundi(40 - half), roundi(40 + half)):
			var c := top
			if x > 40 + half - 7:
				c = fold
			elif x < 40 - half + 4 or y < 59:
				c = lighter(top, 0.1)
			px(x, y, c)
	# the arms part from the body, and a fold under each
	curve(Vector2(19, 67), Vector2(17, 72), Vector2(18, 79), deep)
	curve(Vector2(61, 67), Vector2(63, 72), Vector2(62, 79), deep)
	curve(Vector2(20, 71), Vector2(23, 73), Vector2(24, 76), fold)
	curve(Vector2(60, 71), Vector2(57, 73), Vector2(56, 76), fold)
	match top_style:
		"plaid":
			for y in range(57, R):
				for x in range(8, 72):
					if at(x, y).a < 0.5:
						continue
					var down := posmod(x, 9) == 2
					var across := posmod(y, 8) == 3
					if down or across:
						px(x, y, top2 if not (down and across) else darker(top2, 0.25))
					elif posmod(x, 9) == 6 or posmod(y, 8) == 7:
						shade_px(x, y)
			_placket(top, deep)
			_collar(lighter(top, 0.2), deep)
		"stripes":
			for y in range(62, R, 5):
				for x in range(8, 72):
					if at(x, y).a > 0.5:
						px(x, y, top2)
						if at(x, y + 1).a > 0.5:
							px(x, y + 1, top2)
			_crew_neck(darker(top2, 0.17))
		"suspenders":
			_placket(top, deep)
			_collar(col(look.get("collar", lighter(top, 0.2))), deep)
			for x: int in [23, 53]:
				rect(x, 58, 4, 22, top2)
				rect(x + 3, 58, 1, 22, darker(top2, 0.2))
				# the brass buckle
				rect(x, 70, 4, 3, Color("d8b85a"))
				px(x + 1, 71, darker(top2, 0.34))
		"vest":
			var sleeve := col(look.get("sleeve", "e0d8c8"))
			rect(10, 66, 13, 14, sleeve)
			rect(57, 66, 13, 14, darker(sleeve, 0.15))
			curve(Vector2(14, 70), Vector2(18, 72), Vector2(21, 76), darker(sleeve, 0.17))
			for y in range(58, R):
				for x in range(23, 57):
					if at(x, y).a > 0.5 and absi(x - 40) > (68 - y) / 2:
						px(x, y, top2 if x < 50 else darker(top2, 0.15))
					elif at(x, y).a > 0.5 and y < 70:
						px(x, y, sleeve)
			line(34, 58, 39, 68, darker(top2, 0.3))
			line(46, 58, 41, 68, darker(top2, 0.3))
			rect(40, 68, 1, 12, darker(top2, 0.34))
			for y: int in [70, 75]:
				_button(42, y)
			line(27, 73, 33, 73, darker(top2, 0.25))
			line(48, 73, 54, 73, darker(top2, 0.3))
		"jacket", "coat":
			# the shirt and collar showing in a V, a lapel down each side
			var shirt := col(look.get("collar", "e8e0d0")) if top_style == "coat" else top2
			for y in range(58, 72):
				var half := int((72 - y) * 0.45)
				for x in range(40 - half, 41 + half):
					px(x, y, shirt if x <= 40 else darker(shirt, 0.12))
			for side: int in [-1, 1]:
				var edge := lighter(top, 0.17) if side < 0 else top
				curve(Vector2(40 + side * 8, 57), Vector2(40 + side * 8, 66), Vector2(40 + side * 1, 72), edge, 3)
				curve(Vector2(40 + side * 11, 58), Vector2(40 + side * 11, 68), Vector2(40 + side * 1, 75), deep)
				line(40 + side * 11, 64, 40 + side * 8, 66, deep)
			line(39, 60, 39, 68, darker(shirt, 0.17))
			rect(40, 72, 1, 8, deep)
			for y: int in [74, 78]:
				_button(43, y)
			# a breast pocket with its flap
			rect(49, 70, 9, 2, lighter(top, 0.1))
			line(49, 72, 57, 72, deep)
			px(53, 71, deep)
		"shawl":
			_crew_neck(deep)
			for y in range(58, R):
				for x in range(8, 72):
					if at(x, y).a > 0.5 and absf(x - 40) > (y - 57) * 0.75:
						px(x, y, top2 if x < 52 else darker(top2, 0.15))
						# the weave
						if (x + y) % 5 == 0:
							shade_px(x, y)
			line(40, 77, 14, 58, darker(top2, 0.3))
			line(41, 77, 66, 58, darker(top2, 0.3))
			# fringe
			for i in range(0, 24, 3):
				line(40 - i - 2, 76 - i, 40 - i - 2, 79 - i, lighter(top2, 0.17))
		"blouse":
			# a rounded white collar, gathers below it, buttons down
			for side: int in [-1, 1]:
				shaded(40 + side * 7.0, 60.5, 7.5, 3.6, top2)
				curve(Vector2(40 + side * 1, 61), Vector2(40 + side * 8, 67), Vector2(40 + side * 14, 60), darker(top2, 0.17))
			for x: int in [31, 34, 46, 49]:
				line(x, 66, x, 71, fold)
			for y: int in [66, 71, 76]:
				_button(40, y)
		"sweater":
			_crew_neck(top2)
			for x in range(12, 70, 3):
				for y in range(75, R):
					shade_px(x, y)
			# a knit yoke
			for x in range(14, 68, 4):
				var y := 67 + absi(x % 8 - 4) / 2
				if at(x, y).a > 0.5:
					px(x, y, top2)
					px(x + 1, y - 1, top2)
					px(x + 2, y, top2)
		"vneck":
			# a white turtleneck rolled under the chin, filling a deep V
			var white := top2
			for y in range(58, 72):
				var half := roundi((72 - y) * 0.75)
				for x in range(40 - half, 41 + half):
					px(x, y, white if x <= 43 else darker(white, 0.12))
			for side: int in [-1, 1]:
				line(40 + side * 11, 58, 40, 72, darker(top, 0.34))
				line(40 + side * 12, 58, 40 + side * 1, 73, lighter(top, 0.17))
		"puffy":
			# a down jacket: a high collar zipped to the chin, stitched
			# baffles puffed between, a zip down the middle
			for y in range(62, R, 6):
				for x in range(8, 72):
					if at(x, y).a > 0.5:
						px(x, y, top2)
						light_px(x, y + 1)
						shade_px(x, y - 1)
			rect(28, 54, 24, 7, top)
			rect(28, 54, 24, 1, lighter(top, 0.2))
			rect(46, 55, 6, 6, fold)
			rect(39, 55, 1, 25, darker(top2, 0.3))
			rect(40, 55, 1, 25, lighter(top, 0.17))
			rect(38, 58, 3, 4, Color("c8c4bc"))
		_:
			_placket(top, deep)
			_collar(col(look.get("collar", lighter(top, 0.25))), deep)
			# a chest pocket
			line(48, 70, 56, 70, deep)
			line(48, 70, 48, 77, fold)
			line(56, 70, 56, 77, deep)
			line(48, 77, 56, 77, deep)
			line(48, 71, 56, 71, lighter(top, 0.17))
	if look.get("pack", "none") != "none":
		# the pack's padded straps over both shoulders, with their buckles
		var strap := col(look.get("pack_color", "8a5a30"))
		for x: int in [21, 55]:
			rect(x, 59, 5, 21, strap)
			rect(x, 59, 1, 21, lighter(strap, 0.17))
			rect(x + 4, 59, 1, 21, darker(strap, 0.34))
			rect(x, 71, 5, 3, darker(strap, 0.34))
			px(x + 2, 72, Color("d8b85a"))
			for y in range(61, 70, 3):
				px(x + 2, y, darker(strap, 0.17))
	if look.has("apron"):
		var apron := col(look.apron)
		rect(28, 70, 24, 10, apron)
		rect(28, 70, 24, 1, lighter(apron, 0.17))
		rect(28, 71, 24, 1, darker(apron, 0.17))
		line(29, 70, 32, 58, darker(apron, 0.17))
		line(51, 70, 48, 58, darker(apron, 0.17))
		for x: int in [34, 45]:
			line(x, 74, x, 79, darker(apron, 0.17))
	if look.get("badge", false):
		var gold := col(look.badge) if look.badge is String else Color("e0c060")
		shaded(22.5, 68.5, 3.2, 3.8, gold)
		px(21, 67, GLINT)
		px(22, 68, darker(gold, 0.34))
	if look.has("patch"):
		# a round cloth patch on the chest, a stitched rim and a light middle
		var cloth := col(look.patch)
		shaded(55, 70, 5.4, 5.4, cloth)
		for i in 12:
			var a := i * TAU / 12.0
			px(roundi(54.5 + cos(a) * 4.0), roundi(69.5 + sin(a) * 4.0), lighter(cloth, 0.35))
		line(53, 71, 55, 68, lighter(cloth, 0.35))
		line(55, 68, 57, 71, lighter(cloth, 0.35))
	if look.has("corsage"):
		# paper flowers on a red band, a sprig of green
		var paper := col(look.corsage)
		rect(18, 72, 11, 2, Color("b3362b"))
		for f: Array in [[21, 67, paper], [26, 69, lighter(paper, 0.05)]]:
			shaded(f[0], f[1], 3.6, 3.4, f[2])
			px(f[0] - 1, f[1] - 1, Color("d47a9b"))
			px(f[0], f[1], Color("d8a63b"))
		for p: Vector2i in [Vector2i(17, 70), Vector2i(16, 71), Vector2i(29, 72), Vector2i(30, 71)]:
			rect(p.x, p.y, 2, 1, Color("6a8a4a"))


## The button placket down a shirt front.
func _placket(top: Color, deep: Color) -> void:
	line(38, 62, 38, 80, lighter(top, 0.17))
	line(42, 62, 42, 80, deep)
	# stitching either side
	for y in range(63 * U, R, 4):
		dot(77, y, deep)
		dot(83, y, lighter(top, 0.25))
	for y: int in [66, 72, 78]:
		_button(40, y)


func _button(x: int, y: int) -> void:
	shaded(x, y + 1, 1.6, 1.6, Color("e8dfcc"))
	dot(x * U - 1, y * U + 2, Color("8a7a5a"))
	dot(x * U + 1, y * U + 2, Color("8a7a5a"))


## A turned-down shirt collar: two points over the shoulders.
func _collar(c: Color, shadow: Color) -> void:
	for side: int in [-1, 1]:
		var lit := c if side < 0 else darker(c, 0.12)
		for i in 7:
			var y := 57 + i
			var inner := 40 + side * maxi(1, 8 - i)
			var outer := 40 + side * (11 - i / 3)
			line(inner, y, outer, y, lit)
		line(40 + side * 8, 57, 40 + side * 1, 64, lighter(c, 0.17))
		line(40 + side * 11, 58, 40 + side * 9, 64, shadow)
		line(40 + side * 9, 64, 40 + side * 2, 65, shadow)


## A round neckline.
func _crew_neck(c: Color) -> void:
	curve(Vector2(30, 57), Vector2(40, 68), Vector2(50, 57), c, 3)
	curve(Vector2(30, 60), Vector2(40, 71), Vector2(50, 60), darker(c, 0.25))


func _neck(skin: Color) -> void:
	for y in range(48, 62):
		var half := 6 if y < 58 else 6 + (y - 57)
		for x in range(40 - half, 40 + half):
			px(x, y, skin if x < 37 else darker(skin, 0.15))
	# the chin's shadow on the neck, following the jaw
	curve(Vector2(34, 52), Vector2(40, 60), Vector2(46, 52), darker(skin, 0.3), 2)


## A turtleneck's rolled collar, up under the chin.
func _turtleneck(c: Color, sweater: Color) -> void:
	for y in range(53, 63):
		# as wide as the neck, and no wider than the sweater's V
		var half := 7 if y < 58 else mini(6 + (y - 57), roundi((72 - y) * 0.75))
		# the neck flares here: the sweater covers what the V doesn't open
		var neck := maxi(half, 6 + maxi(y - 57, 0))
		for x in range(40 - neck, 40 + neck):
			if x >= 40 - half and x < 40 + half:
				px(x, y, c if x < 43 else darker(c, 0.12))
			else:
				px(x, y, sweater)
	curve(Vector2(33, 56), Vector2(40, 60), Vector2(47, 56), darker(c, 0.15), 2)
	curve(Vector2(33, 59), Vector2(40, 63), Vector2(47, 59), darker(c, 0.25))


## Ink on the neck and the bare shoulders: a crow's wing on the left, a
## sun and a row of dots on the right, and a line up the side of the neck.
func _tattoos(ink: Color, look: Dictionary) -> void:
	var skin := col(look.get("skin", "e0ac7e"))
	# bare shoulders either side of a tank top's straps
	if look.has("sleeve"):
		for y in range(60, R):
			for x in range(8, 25):
				if at(x, y).a > 0.5:
					px(x, y, skin if x > 14 or y > 64 else lighter(skin, 0.06))
			for x in range(55, 72):
				if at(x, y).a > 0.5:
					px(x, y, darker(skin, 0.12))
	# the wing: a sweep with feathers falling from it
	curve(Vector2(12, 70), Vector2(17, 63), Vector2(23, 72), ink, 2)
	for x: int in [14, 17, 20]:
		curve(Vector2(x, 69), Vector2(x - 1, 74), Vector2(x - 3, 77), ink)
	# the sun
	shaded(61, 70, 3, 3, ink)
	for i in 8:
		var a := i * TAU / 8.0
		line(roundi(61 + cos(a) * 5), roundi(70 + sin(a) * 5), roundi(61 + cos(a) * 6), roundi(70 + sin(a) * 6), ink)
	for x in [56, 60, 64]:
		rect(x, 78, 2, 2, ink)
	curve(Vector2(43, 59), Vector2(46, 56), Vector2(44, 51), ink)


func _bandana(c: Color) -> void:
	# tied round the neck, its point falling on the chest
	for i in 12:
		var half := 11 - i
		rect(40 - half, 58 + i, half * 2, 1, c)
		px(40 + half - 1, 58 + i, darker(c, 0.2))
		px(40 - half, 58 + i, lighter(c, 0.17))
	curve(Vector2(29, 55), Vector2(40, 61), Vector2(51, 55), darker(c, 0.2), 3)
	curve(Vector2(29, 55), Vector2(40, 61), Vector2(51, 55), lighter(c, 0.17))
	for p: Vector2i in [Vector2i(36, 62), Vector2i(43, 62), Vector2i(40, 65)]:
		rect(p.x, p.y, 2, 2, Color("f4eee2"))


func _head(skin: Color) -> void:
	# ears, then the face, the jaw tapering to the chin
	for side: int in [-1, 1]:
		var c := skin if side < 0 else darker(skin, 0.12)
		shaded(40 + side * 17.0, 38, 3.6, 5.0, c)
		curve(Vector2(40 + side * 18, 35), Vector2(40 + side * 19.5, 38), Vector2(40 + side * 17, 41), darker(skin, 0.3))
	shaded(40, 34, 17.2, 19.0, skin, -100, 34, _square)
	shaded(40, 34, 17.2, 20.6 + _jaw * 0.4, skin, 35, 200, _square - 0.45 + _jaw * 0.2)


func _face(look: Dictionary, skin: Color, mood: String, frame := STILL) -> void:
	var eyes := col(look.get("eyes", "2a1f1a"))
	var hair := col(look.get("hair", "4a3020"))
	var brow := darker(hair, 0.15)
	if look.get("hair_style", "") == "bald" or hair.get_luminance() > 0.6:
		brow = darker(skin, 0.35)
	if look.has("brows"):
		brow = col(look.brows)
	for side: int in [-1, 1]:
		_eyebrow(side, mood, brow, look.has("brows"))
		var cx := 40 + side * 8
		# shut, mid-blink (glad eyes are creased shut already)
		if frame == BLINK and mood not in ["happy", "laugh"]:
			curve(Vector2(cx - 4, 37), Vector2(cx, 40), Vector2(cx + 4, 37), OUTLINE)
			curve(Vector2(cx - 3, 36), Vector2(cx, 38), Vector2(cx + 3, 36), darker(skin, 0.17))
			continue
		match mood:
			"happy", "laugh":
				curve(Vector2(cx - 4, 38), Vector2(cx, 33), Vector2(cx + 4, 38), OUTLINE, 2 if mood == "laugh" else 1)
				curve(Vector2(cx - 3, 40), Vector2(cx, 41), Vector2(cx + 3, 40), darker(skin, 0.17))
				if mood == "laugh":
					# a crease at the outer corner
					line(cx + side * 6, 36, cx + side * 7, 35, darker(skin, 0.3))
					line(cx + side * 6, 39, cx + side * 7, 40, darker(skin, 0.3))
			"surprised":
				_eye(cx, side, 33, 8, 0, eyes, skin)
			"sad":
				_eye(cx, side, 36, 5, 0, eyes, skin)
				curve(Vector2(cx - 4, 36), Vector2(cx - side * 2, 34), Vector2(cx + 4, 36), darker(skin, 0.25))
			"thinking":
				# looking up and away, working it out
				_eye(cx, side, 35, 6, 1, eyes, skin)
			"stern":
				# narrowed under a heavy lid
				_eye(cx, side, 37, 4, 0, eyes, skin)
				rect(cx - 4, 35, 9, 2, darker(skin, 0.25))
			_:
				_eye(cx, side, 35, 6, 0, eyes, skin)
		if look.get("lashes", false) and mood not in ["happy", "laugh"]:
			_long_lashes(cx, side, {"surprised": 33, "sad": 36, "stern": 37}.get(mood, 35))
	# the nose: its shaded side, the lit tip and a nostril either side
	var soft := darker(skin, 0.15)
	var firm := darker(skin, 0.32)
	var low: int = [43, 44, 42][_nose]
	if look.get("small_nose", false):
		curve(Vector2(41.5, 38), Vector2(42, 40), Vector2(41.5, 42), soft)
		curve(Vector2(38, 43), Vector2(40, 44.5), Vector2(42, 43), firm)
		rect(39, 40, 2, 2, lighter(skin, 0.14))
		_blush(skin, mood)
		return
	line(41 + (1 if _nose == 1 else 0), 38, 42 + (1 if _nose == 1 else 0), low - 2, soft)
	curve(Vector2(38 - _nose % 2, low), Vector2(40, low + 2), Vector2(43 + _nose % 2, low - 1), firm)
	rect(39, low - 3, 2, 2, lighter(skin, 0.14))
	px(37 - _nose % 2, low - 1, soft)
	# the line from the nose to the lip
	px(39, low + 3, soft)
	_blush(skin, mood)


## A blush when glad; the mouth comes last (see _mouth).
func _blush(skin: Color, mood: String) -> void:
	var blush := skin.lerp(BLUSH, 0.45 if mood in ["happy", "laugh"] else 0.2)
	for side: int in [-1, 1]:
		var cx := 40 + side * 11
		rect(cx - 2, 43, 5, 1, blush)
		if mood in ["happy", "laugh"]:
			rect(cx - 1, 42, 3, 3, blush)


## One brow, shaped by the mood: easy (happy and laughing too), tilted up in
## the middle (sad), lifted (surprised), one up (thinking), or drawn down to
## the nose (stern).
## (A look with its own "brows" color has them thin.)
func _eyebrow(side: int, mood: String, c: Color, thin := false) -> void:
	var cx := 40 + side * 8
	# the outer end, the arch and the inner end
	var h := [31.0, 29.0, 30.0]
	match mood:
		"surprised":
			h = [28.0, 25.0, 27.0]
		"sad":
			h = [33.0, 30.0, 28.0]
		"thinking":
			h = [30.0, 27.0, 28.0] if side > 0 else [32.0, 31.0, 31.0]
		"stern":
			h = [29.0, 30.0, 33.0]
		"happy", "laugh":
			h = [31.0, 28.0, 30.0]
	var out := Vector2(cx + side * 6, h[0])
	var inner := Vector2(cx - side * 4, h[2])
	var arch := Vector2(cx + side, h[1] - 0.5)
	if thin:
		curve(out + Vector2(0, 0.5), arch, inner, c)
		curve(out.lerp(arch, 0.5), arch + Vector2(0, 0.5), inner + Vector2(0, 0.5), c)
		return
	curve(out, arch, inner, c, 2)
	curve(out + Vector2(-side * 3, 0), Vector2(cx, h[1] + 0.5), inner + Vector2(0, 0.5), c, 2 if _brow == 2 or mood == "stern" else 1)
	# single hairs off the top of it
	for i in 4:
		var t := 0.2 + i * 0.2
		var p := out.lerp(arch, t).lerp(arch.lerp(inner, t), t)
		line(p.x, p.y, p.x + side * 1.0, p.y - 1.0, c)


## An open eye, [param tall] units from row [param y]: the lash line along
## the lid flicked out at the far corner, the white, a round iris looking straight at
## you (or [param aside]) with its ring, pupil and glints, and a soft lid above
## and below.
func _eye(cx: int, side: int, y: int, tall: int, aside: int, eyes: Color, skin: Color) -> void:
	var c := Vector2(cx * U, y * U + tall * U * 0.5)
	var half := Vector2(9.0, tall * U * 0.5)
	var iris := eyes if eyes.get_luminance() < 0.45 else darker(eyes, 0.17)
	var ic := c + Vector2(aside * U, 0)
	for yy in range(floori(c.y - half.y), ceili(c.y + half.y)):
		for xx in range(floori(c.x - half.x), ceili(c.x + half.x)):
			var p := Vector2(xx + 0.5, yy + 0.5)
			var e := (p - c) / half
			if pow(absf(e.x), 2.6) + pow(absf(e.y), 2.6) > 1.0:
				continue
			var color := EYE_WHITE
			var d := p.distance_to(ic)
			if d < 2.6:
				color = OUTLINE
			elif d < 5.0:
				color = iris.lightened(0.3) if p.y > ic.y + 1.5 else iris
			elif d < 5.8:
				color = iris.darkened(0.35)
			elif p.y < c.y - half.y + 2.0:
				color = Color("cfc6ba")
			dot(xx, yy, color)
	var top := floori(c.y - half.y)
	# the glints
	for p: Vector2i in [Vector2i(-2, -3), Vector2i(-1, -3), Vector2i(-2, -2), Vector2i(2, 2)]:
		if absi(p.y) < half.y:
			dot(int(ic.x) + p.x, int(c.y) + p.y, GLINT)
	# the lash line, the lashes at the far corner and the lid's crease
	var y0 := float(y)
	curve(Vector2(cx - 4.5, y0 + 0.5), Vector2(cx, y0 - 2.5), Vector2(cx + 4.5, y0 + 0.5), OUTLINE, 2)
	line(cx + side * 4.5, y0 + 0.5, cx + side * 5.5, y0 - 0.5, OUTLINE)
	curve(Vector2(cx - 4, top / 2.0 - 1.0), Vector2(cx, top / 2.0 - 3.0), Vector2(cx + 4, top / 2.0 - 1.0), darker(skin, 0.17))
	curve(Vector2(cx - 3.5, y + tall), Vector2(cx, y + tall + 1.2), Vector2(cx + 3.5, y + tall), darker(skin, 0.25))


## Long lashes swept out from the far corner of an eye whose lid is at row
## [param y] (look key "lashes").
func _long_lashes(cx: int, side: int, y: int) -> void:
	line(cx + side * 3.0, y - 1.0, cx + side * 4.6, y - 2.6, OUTLINE)
	line(cx + side * 4.0, y - 0.5, cx + side * 6.2, y - 1.8, OUTLINE)
	line(cx + side * 4.5, y + 0.5, cx + side * 6.6, y - 0.4, OUTLINE)


## The shadow that hair and a hat brim cast on the face just under them: a
## few pixels of shade wherever skin meets them from below, above the eyes.
func _cast_shadows(skin: Color) -> void:
	var src := im.duplicate() as Image
	for y in range(5, 34 * U):
		for x in range(20 * U, 60 * U):
			var c := src.get_pixel(x, y)
			if c.a < 0.5 or c != skin:
				continue
			for up in range(1, 5):
				var above := src.get_pixel(x, y - up)
				if above.a > 0.5 and not _skin_like(above, skin) and above != EYE_WHITE:
					im.set_pixel(x, y, darker(c, 0.14))
					break


func _skin_like(c: Color, skin: Color) -> bool:
	return absf(c.r - skin.r) + absf(c.g - skin.g) + absf(c.b - skin.b) < 0.33


## The mouth, drawn over any beard so the mood always shows; open mid-word
## on the talking frame.
func _mouth(mood: String, skin: Color, frame := STILL) -> void:
	var lip := darker(skin, 0.5)
	var soft := darker(skin, 0.2)
	var inside := MOUTH.darkened(0.45)
	var lower := skin.lerp(MOUTH, 0.45)
	var talk := frame == TALK
	match mood:
		"happy":
			_open(33, 47, 48, 3 if talk else 1, lip, inside, true)
			curve(Vector2(36, 52 if talk else 50), Vector2(40, 54 if talk else 52), Vector2(44, 52 if talk else 50), lower)
			px(32, 46, lip)
			px(48, 46, lip)
		"laugh":
			# wide open, head back
			_open(32, 46, 49, 6 if talk else 4, lip, inside, true)
			rect(37, 51 if talk else 50, 7, 2, TONGUE)
		"sad":
			if talk:
				_open(36, 49, 45, 2, lip, inside, false)
			curve(Vector2(35, 50), Vector2(40, 46), Vector2(45, 50), lip)
			curve(Vector2(37, 52), Vector2(40, 51), Vector2(43, 52), lower)
		"surprised":
			shaded(40, 49.5, 3.4, 4.6 if talk else 3.6, lip)
			shaded(40, 49.5, 2.0, 3.2 if talk else 2.2, inside)
		"thinking":
			# pulled to one side
			curve(Vector2(39, 49), Vector2(43, 49), Vector2(47, 47), lip)
			if talk:
				rect(41, 49, 4, 2, inside)
			px(48, 45, soft)
			px(49, 46, soft)
		"stern":
			curve(Vector2(34, 49), Vector2(40, 47), Vector2(46, 49), darker(lip, 0.25))
			if talk:
				rect(37, 49, 7, 2, inside)
			curve(Vector2(37, 51), Vector2(40, 50), Vector2(43, 51), lower)
			px(33, 51, soft)
			px(47, 51, soft)
		_:
			# an easy, closed smile
			curve(Vector2(35, 48), Vector2(40, 51), Vector2(45, 48), lip)
			if talk:
				rect(37, 50, 7, 3, inside)
				rect(38, 50, 5, 1, TEETH)
				curve(Vector2(36, 50), Vector2(40, 55), Vector2(44, 50), lip)
			else:
				curve(Vector2(37, 51), Vector2(40, 52), Vector2(43, 51), lower)
				if _lips == 1:
					rect(38, 51, 4, 1, lower)
			px(34, 47, soft)
			px(46, 47, soft)


## A full mouth in [param color] (look key "lips"), drawn picture pixel by
## picture pixel: a bowed upper lip over a rounder lower one, closed in an
## easy smile, or parted over the teeth.
func _full_lips(mood: String, color: Color, skin: Color, frame := STILL) -> void:
	var line_color := darker(color, 0.34)
	var light := lighter(color, 0.17)
	var half := 10.0 if mood == "neutral" else 12.0
	# how far the corners lift, and how far the lips part in the middle
	var lift := 2.6 if mood == "neutral" else 4.0
	var part: float = {"neutral": 0.0, "happy": 3.4, "laugh": 7.5}[mood] + (3.0 if frame == TALK else 0.0)
	for x in range(ceili(80 - half), floori(80 + half) + 1):
		var t := (x - 80) / half
		var bow := 1.0 - t * t
		# the lower edge of the upper lip, and the upper edge of the lower one
		var smile := 97.0 + lift * bow
		var under := smile + part * bow
		var top := smile - 2.6 * pow(bow, 0.8) + 1.0 * exp(-t * t * 36.0)
		var bottom := under + 3.4 * pow(bow, 0.7)
		for y in range(roundi(top), roundi(bottom) + 1):
			var c := color
			if y > roundi(smile) and y < roundi(under):
				c = TEETH if y < smile + 4.5 else MOUTH.darkened(0.45)
				if mood == "laugh" and y > smile + 5.5 and absf(t) < 0.5:
					c = TONGUE
			elif part <= 0.0 and y == roundi(smile):
				c = line_color
			elif y <= roundi(smile):
				c = darker(color, 0.17)
			elif y == roundi(under) + 1 and absf(t + 0.12) < 0.36:
				c = light
			dot(x, y, c)
	# the corners, tucked into the cheeks
	for side: int in [-1, 1]:
		var corner := roundi(80 + side * (half + 0.5))
		dot(corner, 97, line_color)
		dot(corner + side, 96, darker(skin, 0.2))


## An open mouth from grid column x0 to 80 - x0, its top at [param y] curving
## down, with a row of teeth along the top.
func _open(x0: int, y: int, _y1: int, deep: int, lip: Color, inside: Color, teeth: bool) -> void:
	for x in range(x0 * U, (80 - x0) * U + 1):
		var t := (x - 40.0 * U) / ((40.0 - x0) * U)
		var bottom := y * U + 2 + roundi((deep + 1) * U * (1.0 - t * t))
		var top := y * U + roundi(U * (1.0 - t * t))
		for yy in range(top, bottom + 1):
			dot(x, yy, inside)
		if teeth and bottom - top >= 4:
			for yy in range(top + 1, mini(top + 5, bottom - 2)):
				dot(x, yy, Color("cfc6ba") if x % 6 == 0 and yy > top + 1 else TEETH)
		dot(x, top, lip)
		dot(x, bottom, lip)


func _hair_front(hair: Color, style: String, under_hat: bool) -> void:
	var dark := darker(hair, 0.17)
	var light := lighter(hair, 0.17)
	match style:
		"bald":
			# a fringe round the sides, a shine on top
			shaded(23.5, 34, 2.8, 8, hair)
			shaded(56.5, 34, 2.8, 8, darker(hair, 0.15))
			if not under_hat:
				curve(Vector2(31, 21), Vector2(34, 17), Vector2(39, 17), lighter(col(at(34, 20)), 0.17), 2)
			return
		"balding":
			# thick dark sides, high temples and a shine on the bare crown
			for side: int in [-1, 1]:
				var c := hair if side < 0 else darker(hair, 0.15)
				shaded(40 + side * 16.5, 30, 4.0, 10, c)
				shaded(40 + side * 14.0, 23, 4.0, 5, c)
				curve(Vector2(40 + side * 16, 22), Vector2(40 + side * 10, 17), Vector2(40 + side * 4, 17), c)
			curve(Vector2(31, 22), Vector2(34, 18), Vector2(39, 18), lighter(col(at(34, 22)), 0.17), 2)
			return
		"wild":
			for i in 9:
				var x: float = 24 + i * 4.0
				var crown := 1.0 - pow((i - 4) / 4.0, 2.0)
				shaded(x, 24.0 - 7.0 * crown + _rng.randf_range(-1.5, 1.5), 5.6, 6.0, hair)
			shaded(40, 24, 20, 10, hair, -100, 28)
			shaded(23.0, 32, 3.4, 10, hair)
			shaded(57.0, 32, 3.4, 10, darker(hair, 0.15))
			# locks sticking out every which way
			for i in 9:
				var a := PI + (i + 0.5) * PI / 9.0
				var root := Vector2(40 + cos(a) * 17.0, 26 + sin(a) * 11.0)
				var tip := root + Vector2(cos(a), sin(a)) * _rng.randf_range(4.0, 7.0)
				for k in 3:
					line(roundi(root.x) + k - 1, roundi(root.y), roundi(tip.x), roundi(tip.y), hair)
			# tufts
			for i in 14:
				var sx := _rng.randi_range(20, 60)
				var sy := _rng.randi_range(14, 24)
				curve(Vector2(sx, sy + 4), Vector2(sx + 1, sy), Vector2(sx + _rng.randi_range(-4, 4), sy - 2), dark if i % 3 else light)
			return
	# the cap of hair over the forehead, with a side part
	shaded(40, 27, 19.2, 13, hair, -100, 27)
	for x in range(23, 58):
		var dip := 2 if x < 35 else 0
		if x > 50:
			dip = (x - 50) / 2 + 1
		if x < 27:
			dip += 1
		rect(x, 27, 1, 1 + dip, hair)
		if at(x, 28 + dip).a > 0.5:
			shade_px(x, 28 + dip, 0.14)
	shaded(23.5, 33, 3.0, 7, hair)
	shaded(56.5, 33, 3.0, 7, darker(hair, 0.15))
	# strands falling from the part
	for i in 6:
		var x := 25 + i * 5 + _rng.randi_range(-1, 1)
		if x < 36:
			curve(Vector2(36, 16), Vector2(x, 21), Vector2(x - 2, 29), dark)
		else:
			curve(Vector2(37, 16), Vector2(x + 2, 19), Vector2(x + 3, 28), dark)
	if not under_hat:
		curve(Vector2(26, 22), Vector2(29, 17), Vector2(35, 16), light, 2)
		curve(Vector2(40, 17), Vector2(46, 17), Vector2(51, 20), light)
		curve(Vector2(30, 24), Vector2(31, 21), Vector2(34, 19), light)
	# single hairs, lit on the left and shaded on the right
	for i in 46:
		var x := _rng.randf_range(23.0, 57.0)
		var y := _rng.randf_range(17.0, 25.0)
		if y < 14.0 + pow((x - 40.0) / 6.0, 2.0):
			continue
		var lean := (x - 37.0) * 0.18
		var tone := light if x < 34 and i % 2 == 0 else (dark if i % 3 else darker(hair, 0.34))
		curve(Vector2(x, y), Vector2(x + lean * 0.5, y + 1.5), Vector2(x + lean, y + _rng.randf_range(2.5, 4.5)), tone)
	line(36, 15, 38, 20, darker(hair, 0.34))
	match style:
		"long":
			for side: int in [-1, 1]:
				var c := hair if side < 0 else darker(hair, 0.15)
				shaded(40 + side * 17.5, 44, 3.8, 18, c, 30)
				curve(Vector2(40 + side * 17, 34), Vector2(40 + side * 20, 48), Vector2(40 + side * 17, 59), darker(hair, 0.34))
		"bun":
			if not under_hat:
				shaded(40, 11, 8, 6.8, hair)
				curve(Vector2(34, 11), Vector2(40, 6), Vector2(45, 12), light)
				curve(Vector2(35, 13), Vector2(40, 16), Vector2(45, 12), darker(hair, 0.34))


# ------------------------------------------------------------ loose waves

## Where the hair is parted, and the forehead's edge under it at grid column
## [param x]: the hair sweeps down from the part to either temple.
const PART := 46.5

static func _hairline(x: float) -> float:
	if x < PART:
		return 18.0 + 15.0 * pow(clampf((PART - x) / 25.0, 0.0, 1.0), 1.7)
	return 18.0 + 14.0 * pow(clampf((x - PART) / 11.5, 0.0, 1.0), 1.5)


## Long, loose waves (look key "waves"), behind the neck and shoulders.
func _waves_back(hair: Color) -> void:
	var back := darker(hair, 0.17)
	shaded(40, 44, 21.5, 29, back, 20, 72)
	for x: int in [30, 34, 46, 50]:
		curve(Vector2(x, 50), Vector2(x + 2, 58), Vector2(x - 1, 70), darker(hair, 0.34))


## The same in front: swept from a side part to the temples, and falling past
## the shoulders in a wavy lock on either side.
func _waves_front(hair: Color) -> void:
	var dark := darker(hair, 0.17)
	var deep := darker(hair, 0.34)
	var light := lighter(hair, 0.17)
	for y in range(11 * U, 36 * U):
		for x in range(19 * U, 61 * U):
			var gx := (x + 0.5) / U
			var gy := (y + 0.5) / U
			var d := Vector2((gx - 40.0) / 20.0, (minf(gy, 29.0) - 29.0) / 16.0).length()
			if d > 1.0 or gy > _hairline(gx):
				continue
			var lit := -(gx - 40.0) / 20.0 * 0.6 - (gy - 29.0) / 16.0 * 0.6
			var tone := hair
			if gy > _hairline(gx) - 1.0:
				tone = dark
			elif gx > 55.0 or lit < -0.25:
				tone = dark
			elif lit > 0.62 and d < 0.93:
				tone = light
			im.set_pixel(x, y, tone)
	# strands out of the part, combed over and down
	var part_at := Vector2(PART, 14.0)
	for i in 9:
		var end := Vector2(24.0 + i * 2.4, 0.0)
		end.y = _hairline(end.x) - 1.0
		var via := Vector2(lerpf(part_at.x, end.x, 0.5) - 1.5, minf(part_at.y, end.y) + 0.5 + (end.y - 14.0) * 0.18)
		curve(part_at + Vector2(-0.4 * i * 0.2, 1.0), via, end, [dark, light, dark, hair, deep][i % 5])
	for i in 4:
		var end := Vector2(57.5 - i * 2.2, 0.0)
		end.y = _hairline(end.x) - 1.0
		curve(part_at + Vector2(0.6, 1.0), Vector2(lerpf(part_at.x, end.x, 0.6) + 1.0, part_at.y + 2.0), end, [deep, dark, light, dark][i])
	line(PART, 13.5, PART - 0.5, 17.5, deep)
	for side: int in [-1, 1]:
		_wavy_lock(side, hair)


## The hair on one side, from the temple down over the shoulder: strands that
## swing in and out together and taper to a point, the ones nearer the face on
## top, each lit where a wave turns to the light.
func _wavy_lock(side: int, hair: Color) -> void:
	var base := hair if side < 0 else darker(hair, 0.17)
	# out from the face: where each starts and ends across, its last row and width
	var strands := [[14.6, 21.6, 66.0, 3.6], [15.8, 17.4, 74.0, 4.4], [15.2, 13.0, 70.0, 3.9], [14.0, 16.4, 61.0, 2.8]]
	for n in strands.size():
		var strand: Array = strands[n]
		var tall: float = strand[2] - 26.0
		for row in roundi(tall * U):
			var t := row / (tall * U)
			var swing := sin(t * PI * 3.2 + 0.4 + n * 0.55)
			var x: float = 40.0 + side * (lerpf(strand[0], strand[1], t * t) + 2.4 * smoothstep(0.0, 0.28, t) + swing * lerpf(0.0, 1.7, t))
			var r: float = strand[3] * minf(1.0, 0.8 + t * 1.2) * pow(1.0 - t, 0.42 if t > 0.6 else 0.0) * (1.0 if t <= 0.6 else 1.47)
			# where the wave turns out it catches the light, and turning in it's in shade
			var turn := cos(t * PI * 3.2 + 0.4 + n * 0.55)
			for px_x in range(roundi((x - r) * U), roundi((x + r) * U) + 1):
				var across := ((px_x + 0.5) / U - x) / maxf(r, 0.1)
				var tone := base
				if across > 0.55 + 0.25 * turn:
					tone = darker(base, 0.17)
				elif across < -0.1 and across > -0.75 and turn * -side > 0.25:
					tone = lighter(base, 0.17)
				if n > 0 and across * side < -0.86:
					tone = darker(base, 0.34)
				dot(px_x, 52 + row, tone)


func _beard(kind: String, c: Color) -> void:
	var dark := darker(c, 0.17)
	var light := lighter(c, 0.17)
	if kind == "short" or kind == "long":
		var bottom := 58 if kind == "short" else 73
		for y in range(38 * U, bottom * U):
			var gy := y / float(U)
			var half: float = 18.0 if gy < 46 else 18.0 - pow((gy - 45) / float(bottom - 45), 2.0) * (11.0 if kind == "short" else 13.0)
			for x in range(roundi((40 - half) * U), roundi((40 + half) * U)):
				var gx := x / float(U)
				# the cheeks stay bare inside a line from the ear to the mouth
				if gy < 46 and absf(gx - 40) < 16.0 - (gy - 38) * 1.1:
					continue
				# a ragged end, and ragged along the cheeks
				if gy >= bottom - 2 and (x * 7 + y / 3) % 5 < 2:
					continue
				dot(x, y, c if gx < 47 else dark)
		# single hairs all through it
		for i in (150 if kind == "short" else 240):
			var x := _rng.randf_range(23.0, 57.0)
			var y := _rng.randf_range(46.0, bottom - 3.0)
			if absf(x - 40) > 17.0 - maxf(0.0, y - 48) * 0.25:
				continue
			var lean := signf(40 - x) * _rng.randf_range(0.0, 1.2)
			line(x, y, x + lean, y + _rng.randf_range(1.5, 3.5), light if i % 3 == 0 and x < 46 else dark)
		# locks flowing down and in
		for i in 11:
			var x := 25 + i * 3
			var reach := bottom - 4 - absi(x - 40) / 2
			var from := 45 + i % 3 * 2 + (4 if absi(x - 40) < 8 else 0)
			curve(Vector2(x, from), Vector2(x + signi(40 - x), (from + reach) / 2.0), Vector2(x + signi(40 - x) * 2, reach), dark if i % 3 else light)
	if kind == "goatee":
		shaded(40, 56, 6.5, 6, c)
		line(40, 54, 40, 60, dark)
	# the mustache, parted under the nose
	for side: int in [-1, 1]:
		var tone := c if side < 0 else dark
		curve(Vector2(40 + side, 45), Vector2(40 + side * 6, 44), Vector2(40 + side * 10, 49), tone, 2)
		curve(Vector2(40 + side * 2, 46), Vector2(40 + side * 6, 46), Vector2(40 + side * 8, 48), light if side < 0 else c)


func _hat(kind: String, c: Color, band: Color) -> void:
	var dark := darker(c, 0.17)
	var deep := darker(c, 0.34)
	var light := lighter(c, 0.17)
	match kind:
		"cowboy":
			# creased crown, brim curled up at both sides
			shaded(40, 24, 30, 4.8, c)
			for side: int in [-1, 1]:
				curve(Vector2(40 + side * 22, 25), Vector2(40 + side * 31, 24), Vector2(40 + side * 31, 17), c if side < 0 else dark, 3)
			curve(Vector2(12, 25), Vector2(40, 30), Vector2(68, 25), deep, 2)
			shaded(40, 15, 14.0, 11, c, -100, 22)
			# the cattleman's crease and a pinch either side
			rect(37, 3, 7, 3, Color(0, 0, 0, 0))
			curve(Vector2(36, 6), Vector2(40, 9), Vector2(44, 6), dark)
			line(40, 8, 40, 14, deep)
			line(32, 9, 33, 17, dark)
			line(48, 9, 47, 17, deep)
			_band(27, 53, 19, band, true)
		"wide", "campaign":
			shaded(40, 24, 30, 5.2, c)
			curve(Vector2(11, 25), Vector2(40, 30), Vector2(69, 25), deep, 2)
			# stitching round the brim
			for x in range(14, 68, 3):
				var y := 25 + roundi(2.0 * (1.0 - pow((x - 40) / 29.0, 2.0)))
				px(x, y, light)
			shaded(40, 14.5, 15, 11, c, -100, 22)
			_band(26, 54, 19, band, true)
			if kind == "campaign":
				# the Montana pinch: four dents meeting at the peak
				rect(39, 3, 3, 2, Color(0, 0, 0, 0))
				line(40, 5, 40, 12, deep)
				curve(Vector2(40, 5), Vector2(33, 9), Vector2(31, 15), dark, 2)
				curve(Vector2(41, 5), Vector2(47, 9), Vector2(49, 15), deep, 2)
				px(40, 5, deep)
				# the cord and its acorns
				line(27, 18, 53, 18, Color("d8b85a"))
				rect(43, 22, 2, 3, Color("d8b85a"))
				rect(46, 22, 2, 3, Color("d8b85a"))
			else:
				curve(Vector2(30, 9), Vector2(34, 5), Vector2(42, 5), light)
		"fedora":
			shaded(40, 24, 24, 4.4, c)
			curve(Vector2(17, 25), Vector2(40, 30), Vector2(63, 25), deep, 2)
			shaded(40, 16, 15, 9, c, -100, 22)
			curve(Vector2(33, 8), Vector2(40, 13), Vector2(47, 8), deep, 2)
			curve(Vector2(31, 9), Vector2(34, 6), Vector2(39, 9), light)
			_band(26, 54, 18, band, true)
		"bowler":
			shaded(40, 24, 21, 3.6, c)
			curve(Vector2(19, 24), Vector2(40, 30), Vector2(61, 24), deep)
			shaded(40, 18, 16, 12, c, -100, 22)
			_band(25, 55, 20, band, false)
			curve(Vector2(30, 13), Vector2(31, 9), Vector2(36, 8), lighter(c, 0.35), 2)
		"top":
			shaded(40, 24, 22, 3.6, c)
			rect(26, 2, 28, 21, c)
			rect(26, 2, 28, 2, light)
			rect(29, 4, 3, 14, light)
			rect(48, 2, 6, 21, dark)
			_band(26, 54, 18, band, false)
			rect(26, 18, 28, 3, band)
		"cap":
			shaded(40, 22, 19.2, 12.5, c, -100, 26)
			# panels, the button, and the peak
			curve(Vector2(40, 10), Vector2(31, 15), Vector2(30, 25), dark)
			curve(Vector2(40, 10), Vector2(49, 15), Vector2(50, 25), dark)
			rect(39, 9, 3, 2, light)
			shaded(40, 27, 16, 3.6, dark)
			curve(Vector2(25, 28), Vector2(40, 32), Vector2(55, 28), darker(c, 0.5))
			curve(Vector2(27, 25), Vector2(40, 23), Vector2(53, 25), light)
		"toque":
			shaded(40, 9, 21, 10.5, c, -100, 18)
			for x in [31, 40, 49]:
				curve(Vector2(x, 2), Vector2(x + 2, 8), Vector2(x, 15), dark)
			rect(24, 16, 32, 11, darker(c, 0.08))
			for x in range(28, 55, 6):
				rect(x, 16, 1, 11, darker(c, 0.2))
			rect(24, 16, 32, 1, dark)
			rect(24, 26, 32, 1, deep)
		"painter_cap":
			shaded(40, 22, 18.8, 10.5, c, -100, 25)
			shaded(40, 26, 15, 3, darker(c, 0.15))
			curve(Vector2(23, 22), Vector2(40, 20), Vector2(57, 22), dark)
			for x in range(25, 56, 3):
				px(x, 23, deep)
			# a fleck of paint
			rect(46, 16, 2, 2, Color("3a86a8"))
		"beanie", "toboggan":
			shaded(40, 21, 19.6, 15, c, -100, 24)
			for x in range(22, 59, 4):
				curve(Vector2(40 + (x - 40) * 0.35, 7), Vector2(x, 12), Vector2(x, 21), dark)
			rect(21, 23, 38, 6, c)
			for x in range(21, 59, 3):
				rect(x, 23, 1, 6, dark)
				rect(x + 1, 23, 1, 6, light)
			rect(21, 28, 38, 1, deep)
			var pom := col(lighter(c, 0.1) if kind == "beanie" else band)
			shaded(40, 6, 4.4 if kind == "beanie" else 7.0, 4.0 if kind == "beanie" else 6.0, pom)
			for i in 9:
				px(40 + _rng.randi_range(-3, 3), 6 + _rng.randi_range(-3, 3), lighter(pom, 0.17) if i % 2 else darker(pom, 0.17))
		"bonnet":
			for y in range(10, 52):
				var half: float = 23.0 if y > 19 else 23.0 - pow((19 - y) / 9.0, 2.0) * 10.0
				for x in range(roundi(40 - half), roundi(40 + half)):
					if y > 24 and absi(x - 40) < 18:
						continue
					px(x, y, c if x < 52 else darker(c, 0.15))
			# the gathered ruffle framing the face
			curve(Vector2(21, 50), Vector2(16, 14), Vector2(40, 23), light, 2)
			curve(Vector2(40, 23), Vector2(64, 14), Vector2(59, 50), c, 2)
			for x in range(26, 56, 4):
				line(x, 16, x + 1, 21, dark)
			rect(36, 52, 8, 5, band)
			line(36, 56, 33, 63, band)
			line(43, 56, 47, 63, darker(band, 0.15))
		"scarf":
			shaded(40, 24, 20, 15, c, -100, 29)
			curve(Vector2(21, 29), Vector2(40, 24), Vector2(59, 29), dark, 2)
			shaded(58, 33, 4, 5, darker(c, 0.15))
			line(57, 36, 55, 44, dark)
			line(60, 36, 62, 42, dark)
			for x in range(26, 56, 7):
				rect(x, 20 - absi(x - 40) / 8, 2, 2, lighter(c, 0.3))
			curve(Vector2(27, 14), Vector2(40, 9), Vector2(53, 14), light)
		"headband":
			curve(Vector2(22, 29), Vector2(40, 21), Vector2(58, 29), c, 4)
			curve(Vector2(22, 29), Vector2(40, 21), Vector2(58, 29), light)
			curve(Vector2(22, 32), Vector2(40, 24), Vector2(58, 32), dark)
			line(57, 31, 60, 39, c)
			line(58, 31, 62, 37, dark)
		"trapper":
			# wool crown with a fleece edge, and fleece ear flaps
			shaded(40, 21, 19.6, 15, c, -100, 23)
			curve(Vector2(30, 12), Vector2(40, 7), Vector2(50, 12), light)
			for side: int in [-1, 1]:
				shaded(40 + side * 20.0, 34, 4.8, 11, band if side < 0 else darker(band, 0.15))
				line(40 + side * 20, 44, 40 + side * 17, 56, darker(band, 0.34))
			rect(20, 21, 40, 6, band)
			rect(20, 21, 40, 1, lighter(band, 0.17))
			for i in 40:
				var p := Vector2i(_rng.randi_range(21, 58), _rng.randi_range(22, 26))
				px(p.x, p.y, lighter(band, 0.17) if i % 2 else darker(band, 0.17))
		"tassel":
			shaded(40, 22, 19.2, 12, c, -100, 26)
			rect(22, 23, 36, 3, band)
			curve(Vector2(40, 10), Vector2(56, 8), Vector2(56, 20), band, 2)
			shaded(56, 24, 3.4, 4.6, band)
			for x in [54, 56, 58]:
				line(x, 26, x, 30, darker(band, 0.17))
		"bucket":
			shaded(40, 17, 16, 10, c, -100, 23)
			curve(Vector2(31, 11), Vector2(35, 7), Vector2(42, 8), light)
			rect(24, 19, 32, 3, band)
			for y in range(22, 29):
				var half := 16 + (y - 21) * 1.4
				rect(roundi(40 - half), y, roundi(half * 2), 1, c if y < 25 else dark)
			for x in range(18, 63, 3):
				px(x, 26, deep)
		"headphones":
			# over-ear headphones: a band arched over the hair, a padded cup
			# over each ear with a light on it
			for x in range(20, 61):
				var dx := (x - 40) / 21.0
				var y := roundi(36.0 - 24.0 * sqrt(maxf(0.0, 1.0 - dx * dx)))
				rect(x, y, 1, 2, band)
				px(x, y + 2, darker(band, 0.25))
				px(x, y, lighter(band, 0.17))
			for side: int in [-1, 1]:
				var cup := c if side < 0 else darker(c, 0.2)
				shaded(40 + side * 20.0, 37, 5.2, 9.5, cup, -100, 200, 3.2)
				line(40 + side * 16, 30, 40 + side * 16, 44, darker(c, 0.45))
				rect(39 + side * 21, 35, 2, 3, Color("63b3c6"))
		"helmet":
			shaded(40, 22, 21, 15, c, -100, 27)
			for x in [30, 40, 50]:
				curve(Vector2(40 + (x - 40) * 0.5, 9), Vector2(x, 14), Vector2(x, 21), deep, 2)
			rect(20, 27, 40, 2, deep)
			curve(Vector2(25, 17), Vector2(29, 10), Vector2(36, 9), lighter(c, 0.35))
			for side: int in [-1, 1]:
				line(40 + side * 18, 29, 40 + side * 8, 55, Color("2b2a30"))
		"crown":
			# tinfoil: a crinkled band with five points, a little lopsided
			rect(22, 18, 36, 8, c)
			rect(22, 24, 36, 2, band)
			for i in 5:
				var cx := 24 + i * 8
				var peak := 6 + (2 if i == 3 else 0)
				for y in range(peak, 18):
					var half := (y - peak) / 3
					rect(cx - half, y, 1 + half * 2, 1, c if cx < 48 else dark)
				rect(cx - 1, peak - 1, 2, 2, lighter(c, 0.35))
			for i in 16:
				var p := Vector2i(_rng.randi_range(23, 55), _rng.randi_range(17, 23))
				line(p.x, p.y, p.x + 2, p.y - 1, light if i % 2 else dark)


## A hat band round the crown, with a knot or a buckle on one side.
func _band(x0: int, x1: int, y: int, c: Color, buckle: bool) -> void:
	for x in range(x0, x1):
		if at(x, y + 1).a < 0.5:
			continue
		rect(x, y, 1, 3, c if x < 48 else darker(c, 0.15))
		px(x, y, lighter(c, 0.17))
	if buckle:
		rect(x1 - 7, y, 4, 3, Color("d8b85a"))
		px(x1 - 6, y + 1, darker(c, 0.34))


## Round wire glasses; dark lenses for sunglasses ([param lens] clear for none).
## Aviator sunglasses: tinted teardrop lenses in a thin metal frame.
func _aviators(lens: Color) -> void:
	var wire := Color("c8c4b8")
	for side: int in [-1, 1]:
		var cx := 40 + side * 8
		var edge: Array[Vector2] = []
		for i in 96:
			var a := i * TAU / 96.0
			var y := sin(a)
			# wide across the top, drooping toward the cheek
			var w := 6.6 - maxf(y, 0.0) * 1.2
			var x := signf(cos(a)) * pow(absf(cos(a)), 0.75) * w
			var drop := signf(y) * pow(absf(y), 0.8) * (4.2 if y < 0.0 else 6.4)
			edge.append(Vector2(cx + x + side * maxf(y, 0.0) * 0.8, 36.5 + drop) * U)
		var poly := PackedVector2Array(edge)
		for py in range(31 * U, 45 * U):
			for px_ in range((cx - 8) * U, (cx + 8) * U):
				if Geometry2D.is_point_in_polygon(Vector2(px_ + 0.5, py + 0.5), poly):
					dot(px_, py, lighter(lens, 0.17) if py > 39 * U else lens)
		for p in edge:
			dot(roundi(p.x), roundi(p.y), wire)
		line(cx - 4, 37, cx - 1, 34, GLINT)
		line(cx + side * 6.6, 36, 40 + side * 18, 35, wire)
	line(38, 34, 42, 34, wire)
	curve(Vector2(38, 36), Vector2(40, 35), Vector2(42, 36), wire)


func _glasses(lens := Color(0, 0, 0, 0)) -> void:
	for side: int in [-1, 1]:
		var cx := 40 + side * 8
		if lens.a > 0.0:
			shaded(cx + 0.5, 37.5, 5.5, 4.5, lens, -100, 200, 3.0)
			line(cx - 3, 36, cx - 1, 34, lighter(lens, 0.35))
		for i in 160:
			var a := i * TAU / 160.0
			var x := signf(cos(a)) * pow(absf(cos(a)), 0.7) * 6.5
			var y := signf(sin(a)) * pow(absf(sin(a)), 0.7) * 5.5
			dot(roundi((cx + x) * U), roundi((37.5 + y) * U), OUTLINE)
		# the glint on the glass, and the arm back to the ear
		if lens.a == 0.0:
			line(cx + 3, 40, cx + 4, 38, GLINT)
		line(cx + side * 7, 36, 40 + side * 18, 35, OUTLINE)
	curve(Vector2(39, 36), Vector2(40, 34), Vector2(42, 36), OUTLINE)
