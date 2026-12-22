class_name PortraitPainter
extends RefCounted
## Paints a head-and-shoulders portrait from a look (the same Dictionary a
## walking sheet is painted from; keys in tools/npcgen/looks.gd). The cast's
## are painted ahead of time by tools/npcgen/portraits.gd; the player's is
## painted in the game from the look they chose (PlayerLook).
##
##   var strip: Image = PortraitPainter.new().strip(look, "player")
##
## Faces are laid out on a 40-dot grid (S) and painted at K pixels a dot,
## so the round shapes (head, hair, hats, shoulders) are shaded at the full
## 80 pixels the conversation box shows, while eyes, brows and mouths keep
## their crisp two-pixel dots.
##
## Everything is painted from the same ramps as the walking figures
## (PersonPass.RAMPS): a shade or a light is the next tone of the ramp, and
## the outline is the ink of what it goes round.

const S := 40
const K := 2
const R := S * K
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

var im: Image
var _rng := RandomNumberGenerator.new()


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


func px(x: int, y: int, c) -> void:
	if x >= 0 and y >= 0 and x < S and y < S:
		im.fill_rect(Rect2i(x * K, y * K, K, K), col(c))


## The color at dot ([param x], [param y]).
func at(x: int, y: int) -> Color:
	return im.get_pixel(x * K, y * K)


func rect(x: int, y: int, w: int, h: int, c) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			px(xx, yy, c)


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


## An ellipse lit from the upper left: a light rim up there, shade on the
## lower right. [param from_y] clips off everything above that row. A
## [param square] over 2 fills out the corners (a face's cheeks and jaw).
func shaded(cx: float, cy: float, rx: float, ry: float, c, from_y := -100, to_y := 100, square := 2.0) -> void:
	var base := col(c)
	var dark := darker(base, 0.17)
	var deep := darker(base, 0.34)
	var light := lighter(base, 0.17)
	# walked in pixels, not dots, so curves and shading are as fine as the
	# picture is
	for y in range(maxi(floori((cy - ry) * K), from_y * K), mini(ceili((cy + ry) * K) + 1, (to_y + 1) * K)):
		for x in range(floori((cx - rx) * K), ceili((cx + rx) * K) + 1):
			var dx := ((x + 0.5) / K - cx) / rx
			var dy := ((y + 0.5) / K - cy) / ry
			var d := pow(absf(dx), square) + pow(absf(dy), square)
			if d > 1.0:
				continue
			var lit := -dx * 0.7 - dy * 0.6
			var shade := base
			# four clean tones: a deep shadow at the far edge, the shadow,
			# the base, and the light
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
## below or to the right, so hair, hats and shirts read as round instead of
## flat fills. Only the outer edge is touched, never eyes or mouths.
func _rim_light() -> void:
	_form_shade()
	var src := im.duplicate() as Image
	for y in R:
		for x in R:
			var c := src.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var air_up := y < K or src.get_pixel(x, y - K).a < 0.5
			var air_left := x < K or src.get_pixel(x - K, y).a < 0.5
			var air_down := y >= R - K or src.get_pixel(x, y + K).a < 0.5
			var air_right := x >= R - K or src.get_pixel(x + K, y).a < 0.5
			if (air_up or air_left) and not (air_down or air_right):
				im.set_pixel(x, y, lighter(c, 0.16))
			elif (air_down or air_right) and not (air_up or air_left) and y < R - 1:
				im.set_pixel(x, y, darker(c, 0.2))


## Rounds the wide flat fills (shirts, hat crowns, hair): along each row, a
## run of one color drops a tone near its far end.
func _form_shade() -> void:
	var src := im.duplicate() as Image
	for y in R:
		var x := 0
		while x < R:
			var c := src.get_pixel(x, y)
			var end := x + 1
			while end < R and src.get_pixel(end, y) == c:
				end += 1
			var run := end - x
			if c.a > 0.5 and run >= 12:
				var dark := darker(c, 0.14)
				for i in run:
					var t := float(i) / run
					var at := x + i
					if t > 0.78:
						im.set_pixel(at, y, dark)
			x = end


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
	var skin := PersonPass.colors()[FigurePainter32.skin_tone(look)]
	var hair := PersonPass.colors()[FigurePainter32.hair_tone(look.get("hair", "4a3020"))]
	look = look.duplicate()
	look["skin"] = skin
	look["hair"] = hair
	if look.has("beard_color"):
		look["beard_color"] = PersonPass.colors()[FigurePainter32.hair_tone(look.beard_color)]
	var style: String = look.get("hair_style", "short")
	var hat: String = look.get("hat", "")
	if style == "long" or style == "braid":
		_hair_back(hair, style)
	_torso(look)
	_neck(skin)
	if look.has("tattoos"):
		_tattoos(col(look.tattoos), look)
	if look.has("bandana"):
		_bandana(col(look.bandana))
	_head(skin)
	_face(look, skin, mood, frame)
	_hair_front(hair, style, hat != "" and hat not in ["headband", "scarf", "bonnet", "headphones"])
	if look.get("beard", "none") != "none":
		_beard(look.beard, col(look.get("beard_color", hair)))
	if hat != "":
		_hat(hat, col(look.get("hat_color", "5a4a3a")), col(look.get("hat_band", darker(look.get("hat_color", "5a4a3a"), 0.4))), hair)
	_cast_shadows(skin)
	if look.get("glasses", false):
		_glasses(col(look.shades) if look.has("shades") else Color(0, 0, 0, 0))
	_mouth(mood, skin, frame)
	_rim_light()
	# a rim as heavy as one dot (two pixels), like every sprite in the game
	for i in K:
		outline()
	return im


## Long hair or a braid, behind the shoulders.
func _hair_back(hair: Color, style: String) -> void:
	if style == "long":
		shaded(20, 22, 11, 14, hair, 10, 37)
	else:
		shaded(20, 18, 10, 10, hair)
		# the braid over the right shoulder
		for i in 5:
			shaded(27 + (i % 2), 26 + i * 3, 2.2, 2.0, hair if i % 2 == 0 else darker(hair, 0.15))


func _torso(look: Dictionary) -> void:
	var top := col(look.get("top", "6a6a6a"))
	var top2 := col(look.get("top2", darker(top, 0.3)))
	var top_style: String = look.get("top_style", "shirt")
	# shoulders: a wide rounded block from y 30 down off the bottom edge
	for y in range(29, S):
		# sloped, rounded shoulders rather than a block
		var inset := maxi(0, 5 - int((y - 29) * 1.6))
		for x in range(5 + inset, 35 - inset):
			var c := top
			if x > 28 - inset:
				c = darker(top, 0.18)
			elif x < 9 and y < 33:
				c = lighter(top, 0.1)
			px(x, y, c)
	match top_style:
		"plaid":
			for y in range(29, S):
				for x in range(5, 35):
					if at(x, y).a > 0.5 and (x % 4 == 0 or y % 4 == 1):
						px(x, y, top2 if (x % 4 == 0) != (y % 4 == 1) else darker(top2, 0.25))
		"stripes":
			for y in range(30, S, 3):
				for x in range(5, 35):
					if at(x, y).a > 0.5:
						px(x, y, top2)
		"suspenders":
			rect(12, 29, 2, 11, top2)
			rect(26, 29, 2, 11, top2)
		"vest":
			var sleeve := col(look.get("sleeve", "e0d8c8"))
			rect(5, 31, 7, 9, sleeve)
			rect(28, 31, 7, 9, darker(sleeve, 0.15))
			rect(12, 29, 16, 11, top2)
			rect(19, 30, 2, 10, darker(top2, 0.3))
			px(17, 34, GLINT)
			px(17, 37, GLINT)
		"jacket", "coat":
			# lapels in a V, the shirt showing between
			for i in 7:
				rect(15 + i / 2, 29 + i, 1, 1, top2)
				rect(24 - i / 2, 29 + i, 1, 1, top2)
			rect(18, 29, 4, 6, look.get("collar", "e8e0d0") if top_style == "coat" else top2)
			rect(17, 29, 1, 8, darker(top, 0.3))
			rect(22, 29, 1, 8, darker(top, 0.3))
		"shawl":
			for y in range(29, S):
				for x in range(5, 35):
					if at(x, y).a > 0.5 and absi(x - 20) > (y - 28) * 1.2:
						px(x, y, top2 if (x + y) % 4 else darker(top2, 0.2))
		"blouse":
			rect(16, 29, 8, 2, top2)
			px(15, 30, top2)
			px(24, 30, top2)
			for x in [17, 19, 21, 23]:
				px(x, 31, darker(top2, 0.15))
		"sweater":
			rect(15, 29, 10, 2, top2)
			for x in range(6, 34, 2):
				px(x, 39, darker(top, 0.25))
		"puffy":
			# a down jacket: a high collar zipped to the chin, stitched
			# baffles puffed between, a zip down the middle
			for y in range(32, S, 3):
				for x in range(5, 35):
					if at(x, y).a > 0.5:
						px(x, y, top2)
			for y in range(31, S, 3):
				for x in range(5, 35):
					if at(x, y).a > 0.5 and at(x, y) != top2:
						px(x, y, lighter(at(x, y), 0.12))
			rect(14, 27, 12, 3, top)
			rect(14, 27, 12, 1, lighter(top, 0.2))
			rect(23, 28, 3, 2, darker(top, 0.18))
			rect(19, 28, 1, 12, darker(top2, 0.25))
		_:
			# a shirt collar
			var collar := col(look.get("collar", lighter(top, 0.25)))
			for i in 3:
				rect(16 + i, 29 + i, 1, 1, collar)
				rect(23 - i, 29 + i, 1, 1, collar)
			rect(19, 32, 2, 8, darker(top, 0.15))
	if look.get("pack", "none") != "none":
		# the pack's straps over both shoulders
		var strap := col(look.get("pack_color", "8a5a30"))
		rect(11, 29, 2, 11, strap)
		rect(27, 29, 2, 11, darker(strap, 0.15))
		rect(13, 31, 1, 9, darker(at(14, 34), 0.17))
	if look.has("apron"):
		var apron := col(look.apron)
		rect(14, 35, 12, 5, apron)
		rect(14, 35, 12, 1, darker(apron, 0.1))
	if look.get("badge", false):
		var gold := col(look.badge) if look.badge is String else Color("e0c060")
		rect(10, 33, 2, 2, gold)
		px(10, 33, GLINT)
	if look.has("patch"):
		# a round cloth patch on the chest, a stitched rim and a light middle
		var cloth := col(look.patch)
		shaded(27.5, 35.5, 2.6, 2.6, cloth)
		px(27, 35, lighter(cloth, 0.35))
	if look.has("corsage"):
		# paper flowers on a red band, a sprig of green
		var paper := col(look.corsage)
		rect(9, 36, 5, 1, Color("b3362b"))
		shaded(10.5, 33.5, 1.8, 1.8, paper)
		shaded(13, 34.5, 1.6, 1.6, lighter(paper, 0.05))
		px(10, 33, Color("d47a9b"))
		px(13, 34, Color("d8a63b"))
		px(8, 35, Color("6a8a4a"))
		px(14, 36, Color("6a8a4a"))


func _neck(skin: Color) -> void:
	rect(17, 25, 6, 6, darker(skin, 0.15))
	rect(17, 25, 2, 4, darker(skin, 0.08))
	# the chin's shadow on the neck (the head covers all but its lower edge)
	rect(17, 27, 6, 1, darker(skin, 0.3))


## Ink on the neck and the bare shoulders: a crow's wing on the left, a
## sun and a row of dots on the right, and a line up the side of the neck.
func _tattoos(ink: Color, look: Dictionary) -> void:
	var skin := col(look.get("skin", "e0ac7e"))
	# bare shoulders either side of a tank top's straps
	if look.has("sleeve"):
		for y in range(31, S):
			for x in range(5, 13):
				if at(x, y).a > 0.5:
					px(x, y, skin if x > 7 or y > 32 else lighter(skin, 0.06))
			for x in range(27, 35):
				if at(x, y).a > 0.5:
					px(x, y, darker(skin, 0.12))
	for p in [Vector2i(6, 34), Vector2i(7, 33), Vector2i(8, 33), Vector2i(9, 34), Vector2i(10, 35), Vector2i(7, 35),
			Vector2i(8, 36), Vector2i(9, 37), Vector2i(6, 37), Vector2i(7, 38)]:
		px(p.x, p.y, ink)
	for p in [Vector2i(30, 34), Vector2i(29, 35), Vector2i(31, 35), Vector2i(30, 36), Vector2i(28, 34), Vector2i(32, 34),
			Vector2i(29, 38), Vector2i(31, 38), Vector2i(33, 38)]:
		px(p.x, p.y, ink)
	for y in range(26, 30):
		px(21 + (y % 2), y, ink)


func _bandana(c: Color) -> void:
	for i in 4:
		rect(16 + i, 28 + i, 8 - i * 2, 1, c if i < 3 else darker(c, 0.2))
	rect(15, 28, 10, 1, darker(c, 0.15))


func _head(skin: Color) -> void:
	# ears, then the face
	shaded(11.5, 19, 1.8, 2.5, skin)
	shaded(28.5, 19, 1.8, 2.5, darker(skin, 0.12))
	shaded(20, 17.5, 8.6, 9.8, skin, -100, 100, 2.7)


func _face(look: Dictionary, skin: Color, mood: String, frame := STILL) -> void:
	var eyes := col(look.get("eyes", "2a1f1a"))
	var brow := darker(col(look.get("hair", "4a3020")), 0.15)
	if look.get("hair_style", "") == "bald" or col(look.get("hair", "4a3020")).get_luminance() > 0.6:
		brow = darker(skin, 0.35)
	# brows: easy (happy and laughing too), tilted up in the
	# middle (sad), one up (thinking), or drawn down to the nose (stern)
	match mood:
		"surprised":
			rect(15, 14, 3, 1, brow)
			rect(22, 14, 3, 1, brow)
		"sad":
			rect(15, 16, 2, 1, brow)
			px(17, 15, brow)
			px(22, 15, brow)
			rect(23, 16, 2, 1, brow)
		"thinking":
			rect(15, 16, 3, 1, brow)
			rect(22, 15, 3, 1, brow)
			px(24, 14, brow)
		"stern":
			px(15, 15, brow)
			rect(16, 16, 2, 1, brow)
			rect(22, 16, 2, 1, brow)
			px(24, 15, brow)
		_:
			rect(15, 15, 3, 1, brow)
			rect(22, 15, 3, 1, brow)
	var lid := darker(skin, 0.3)
	for x0 in [15, 22]:
		# shut, mid-blink (glad eyes are creased shut already)
		if frame == BLINK and mood not in ["happy", "laugh"]:
			rect(x0, 19, 3, 1, lid)
			fine(x0 * K, 19 * K + 1, 3 * K, 1, OUTLINE)
			continue
		match mood:
			"happy", "laugh":
				rect(x0, 19, 3, 1, eyes)
				px(x0 + 1, 18, eyes)
				if mood == "laugh":
					# squeezed tight, with a crease at the outer corner
					px(x0 + (2 if x0 == 22 else 0), 18, eyes)
			"surprised":
				_eye(x0, 34, 6, 0, eyes)
			"sad":
				_eye(x0, 36, 4, 0, eyes)
				fine(x0 * K, 35, 3 * K, 1, lid)
			"thinking":
				# looking up and away, working it out
				_eye(x0, 35, 5, 1, eyes)
				fine(x0 * K, 39, 3 * K, 1, EYE_WHITE)
			"stern":
				# narrowed under a heavy lid
				_eye(x0, 37, 3, 0, eyes)
				fine(x0 * K, 35, 3 * K, 2, lid)
			_:
				_eye(x0, 35, 5, 0, eyes)
	# nose and its shadow
	px(20, 20, darker(skin, 0.12))
	px(20, 21, darker(skin, 0.2))
	px(21, 21, darker(skin, 0.28))
	# a blush when glad; the mouth comes last (see _mouth)
	if mood == "happy" or mood == "laugh":
		for x in [13, 14, 26, 27]:
			px(x, 22, BLUSH.lerp(skin, 0.3))


## An open eye in picture pixels, [param tall] from row [param y]: the lash
## line, the white either side, a big dark iris looking straight at you (or
## [param aside]), a lighter lower edge to it, and the glint.
func _eye(x0: int, y: int, tall: int, aside: int, eyes: Color) -> void:
	var x := x0 * K
	fine(x, y, 3 * K, tall, EYE_WHITE)
	fine(x, y - 1, 3 * K, 1, OUTLINE)
	fine(x + 1 + aside, y, 4, tall, eyes)
	if tall > 3:
		fine(x + 2 + aside, y + tall - 1, 2, 1, eyes.lightened(0.3))
	fine(x + 1 + aside, y, 2, 2 if tall > 3 else 1, GLINT)


## A rect in picture pixels rather than dots, for lines finer than a dot
## (an eyelid, the lower half of an iris).
func fine(x: int, y: int, w: int, h: int, c) -> void:
	im.fill_rect(Rect2i(x, y, w, h).intersection(Rect2i(0, 0, R, R)), col(c))


## The shadow that hair, a hat brim and the brows cast on the face just under
## them: a dot of shade wherever skin meets them from below, above the eyes.
func _cast_shadows(skin: Color) -> void:
	var src := im.duplicate() as Image
	for y in range(1, 18 * K):
		for x in range(10 * K, 30 * K):
			var c := src.get_pixel(x, y)
			if c.a < 0.5 or not _skin_like(c, skin):
				continue
			var above := src.get_pixel(x, y - 1)
			var above2 := src.get_pixel(x, maxi(0, y - 2))
			var from_above := above.a > 0.5 and not _skin_like(above, skin) and above != EYE_WHITE
			var from_two := above2.a > 0.5 and not _skin_like(above2, skin) and above2 != EYE_WHITE and _skin_like(above, skin)
			if from_above or from_two:
				im.set_pixel(x, y, darker(c, 0.14))


func _skin_like(c: Color, skin: Color) -> bool:
	return absf(c.r - skin.r) + absf(c.g - skin.g) + absf(c.b - skin.b) < 0.33


## The mouth, drawn over any beard so the mood always shows; open mid-word
## on the talking frame.
func _mouth(mood: String, skin: Color, frame := STILL) -> void:
	var lip := darker(skin, 0.5)
	var inside := MOUTH.darkened(0.45)
	var talk := frame == TALK
	match mood:
		"happy":
			if talk:
				px(17, 23, lip)
				px(22, 23, lip)
				rect(18, 23, 4, 1, TEETH)
				rect(18, 24, 4, 1, inside)
				rect(19, 25, 2, 1, lip)
			else:
				rect(18, 24, 4, 1, lip)
				px(17, 23, lip)
				px(22, 23, lip)
				rect(18, 23, 4, 1, TEETH)
		"laugh":
			# wide open, head back
			px(16, 22, lip)
			px(23, 22, lip)
			rect(17, 23, 6, 1, TEETH)
			rect(17, 24, 6, 1, inside)
			rect(18, 25, 4, 1, TONGUE if not talk else inside)
			if talk:
				rect(18, 26, 4, 1, TONGUE)
			px(17, 23, lip)
			px(22, 23, lip)
		"sad":
			if talk:
				rect(18, 23, 4, 1, lip)
				rect(19, 24, 2, 1, inside)
				px(17, 24, lip)
				px(22, 24, lip)
			else:
				rect(18, 23, 4, 1, lip)
				px(17, 24, lip)
				px(22, 24, lip)
		"surprised":
			rect(19, 23, 2, 2 if not talk else 3, darker(lip, 0.35))
			px(18, 23, lip)
			px(21, 23, lip)
			if talk:
				px(18, 24, lip)
				px(21, 24, lip)
		"thinking":
			# pulled to one side
			if talk:
				rect(20, 23, 2, 2, inside)
				px(22, 23, lip)
			else:
				rect(20, 23, 3, 1, lip)
				px(19, 23, darker(skin, 0.18))
				px(23, 22, darker(skin, 0.18))
		"stern":
			if talk:
				rect(18, 23, 4, 1, darker(lip, 0.25))
				rect(19, 24, 2, 1, inside)
			else:
				rect(17, 23, 6, 1, darker(lip, 0.25))
			px(16, 24, darker(skin, 0.2))
			px(23, 24, darker(skin, 0.2))
		_:
			if talk:
				rect(18, 23, 4, 1, lip)
				rect(18, 24, 4, 1, inside)
				px(17, 23, darker(skin, 0.18))
				px(22, 23, darker(skin, 0.18))
			else:
				# an easy, closed smile
				rect(18, 23, 4, 1, lip)
				px(17, 22, darker(skin, 0.34))
				px(22, 22, darker(skin, 0.34))


func _hair_front(hair: Color, style: String, under_hat: bool) -> void:
	match style:
		"bald":
			# a fringe round the sides, a shine on top
			rect(11, 15, 2, 5, hair)
			rect(27, 15, 2, 5, darker(hair, 0.15))
			if not under_hat:
				px(16, 10, lighter(Color("ffffff"), 0.0).lerp(hair, 0.3))
			return
		"wild":
			for i in 9:
				var x: float = 10 + i * 2.5
				shaded(x, 9 + _rng.randf_range(-1.5, 1.5), 3.2, 3.6, hair)
			shaded(20, 11, 10, 5, hair, -100, 14)
			rect(11, 12, 2, 8, hair)
			rect(27, 12, 2, 8, darker(hair, 0.15))
			return
	# the cap of hair over the forehead, with a side part
	shaded(20, 13, 9.6, 6.5, hair, -100, 14)
	for x in range(12, 29):
		var y := 14 + (1 if x < 18 else 0) + (1 if x > 25 else 0)
		px(x, y, hair if x != 18 else darker(hair, 0.2))
	rect(11, 13, 2, 6, hair)
	rect(27, 13, 2, 6, darker(hair, 0.15))
	if not under_hat:
		# a band of sheen across the crown, and a few strands
		for x in range(14, 25):
			if (x % 2 == 0) or x < 21:
				fine(x * K, 10 * K + (1 if x > 20 else 0), K, 1, lighter(hair, 0.16))
		for i in 3:
			var sx := _rng.randi_range(13, 25)
			px(sx, 11 + i % 2, darker(hair, 0.18))
			px(sx + (1 if sx < 20 else -1), 12 + i % 2, darker(hair, 0.18))
	px(15, 10, lighter(hair, 0.2))
	px(16, 9, lighter(hair, 0.2))
	match style:
		"long":
			rect(10, 17, 3, 12, hair)
			rect(27, 17, 3, 12, darker(hair, 0.15))
		"bun":
			if not under_hat:
				shaded(20, 5.5, 4, 3.4, hair)
				px(19, 4, lighter(hair, 0.2))


func _beard(kind: String, c: Color) -> void:
	match kind:
		"mustache":
			rect(17, 22, 6, 1, c)
			px(16, 23, c)
			px(23, 23, darker(c, 0.15))
		"goatee":
			rect(17, 22, 6, 1, c)
			rect(18, 24, 4, 3, c)
			px(19, 27, darker(c, 0.15))
		"short", "long":
			var bottom := 28 if kind == "short" else 36
			for y in range(19, bottom):
				var half: float = 9.0 if y < 25 else 9 - (y - 24) * (1 if kind == "short" else 0.5)
				for x in range(int(20 - half), int(20 + half)):
					if y < 22 and absi(x - 20) < 7:
						continue # cheeks stay bare above the mustache
					var strand := c if x < 24 else darker(c, 0.15)
					# long strands, not specks
					if x % 4 == 1 and (y + x) % 7 < 4:
						strand = darker(strand, 0.18)
					px(x, y, strand)
			rect(17, 22, 6, 1, darker(c, 0.1))


func _hat(kind: String, c: Color, band: Color, _hair: Color) -> void:
	match kind:
		"cowboy":
			# creased crown, brim curled up at both sides
			shaded(20, 12, 15, 2.4, c)
			rect(5, 10, 2, 2, c)
			rect(33, 10, 2, 2, darker(c, 0.2))
			rect(7, 12, 26, 1, darker(c, 0.25))
			shaded(20, 7, 7.0, 5, c, -100, 11)
			# a cattleman's crease: a dent down the middle of the crown, the
			# top narrowed, and a pinch on each side at the front
			for x in [13, 14, 26, 27]:
				px(x, 3, Color(0, 0, 0, 0))
			px(13, 4, Color(0, 0, 0, 0))
			px(27, 4, Color(0, 0, 0, 0))
			for y in [2, 3, 4]:
				px(20, y, darker(c, 0.35))
			px(19, 2, Color(0, 0, 0, 0))
			px(21, 2, Color(0, 0, 0, 0))
			px(20, 2, darker(c, 0.2))
			rect(16, 5, 1, 3, darker(c, 0.3))
			rect(24, 5, 1, 3, darker(c, 0.3))
			rect(13, 10, 14, 1, band)
		"wide", "campaign":
			shaded(20, 12, 15, 2.6, c)
			rect(5, 12, 30, 1, darker(c, 0.25))
			shaded(20, 7, 7.5, 5, c, -100, 11)
			rect(13, 10, 14, 1, band)
			if kind == "campaign":
				# the Montana pinch
				px(20, 2, Color(0, 0, 0, 0))
				px(18, 3, darker(c, 0.3))
				px(22, 3, darker(c, 0.3))
				px(20, 4, darker(c, 0.3))
		"fedora":
			shaded(20, 12, 12, 2.2, c)
			shaded(20, 8, 7.5, 4.5, c, -100, 11)
			px(20, 4, darker(c, 0.3))
			px(20, 5, darker(c, 0.3))
			rect(13, 10, 14, 1, band)
		"bowler":
			shaded(20, 12, 10.5, 1.8, c)
			shaded(20, 9, 8, 6, c, -100, 11)
			rect(12, 11, 16, 1, band)
			px(16, 5, lighter(c, 0.3))
		"top":
			shaded(20, 12, 11, 1.8, c)
			rect(13, 1, 14, 11, c)
			rect(24, 1, 3, 11, darker(c, 0.15))
			rect(13, 9, 14, 2, band)
		"cap":
			shaded(20, 11, 9.6, 6, c, -100, 13)
			rect(13, 13, 14, 2, darker(c, 0.3))
			rect(12, 14, 16, 1, darker(c, 0.4))
			px(20, 5, darker(c, 0.2))
		"toque":
			rect(12, 8, 16, 6, darker(c, 0.08))
			for x in range(14, 27, 3):
				rect(x, 8, 1, 6, darker(c, 0.2))
			rect(12, 13, 16, 1, darker(c, 0.3))
			shaded(20, 4.5, 10.5, 5, c, -100, 9)
		"painter_cap":
			shaded(20, 11, 9.4, 5, c, -100, 13)
			rect(14, 12, 12, 2, darker(c, 0.2))
		"beanie":
			shaded(20, 10.5, 9.8, 7.5, c, -100, 14)
			for x in range(11, 30):
				px(x, 13, darker(c, 0.2) if x % 2 else c)
				px(x, 14, darker(c, 0.3) if x % 2 else darker(c, 0.1))
			shaded(20, 2.5, 2.2, 2, lighter(c, 0.1))
		"bonnet":
			for y in range(5, 26):
				var half: float = 11.5 if y > 9 else 11.5 - (9 - y) * 1.2
				for x in range(int(20 - half), int(20 + half)):
					var dx := absi(x - 20)
					if y > 11 and dx < 9:
						continue
					px(x, y, c if x < 26 else darker(c, 0.15))
			rect(12, 11, 16, 1, darker(c, 0.2))
			rect(18, 26, 4, 3, band)
		"scarf":
			shaded(20, 12, 10, 7.5, c, -100, 15)
			for x in range(11, 30):
				px(x, 15, darker(c, 0.2))
			rect(27, 15, 3, 4, darker(c, 0.15))
			for x in range(13, 28, 4):
				px(x, 11, lighter(c, 0.2))
		"headband":
			rect(11, 12, 18, 2, c)
			rect(11, 13, 18, 1, darker(c, 0.2))
			rect(28, 13, 2, 4, darker(c, 0.1))
		"toboggan":
			# a knit toboggan: ribbed cuff, and a fat pom-pom on top
			shaded(20, 10.5, 9.8, 7.5, c, -100, 14)
			for x in range(11, 30):
				px(x, 13, darker(c, 0.2) if x % 2 else c)
				px(x, 14, darker(c, 0.3) if x % 2 else darker(c, 0.1))
			shaded(20, 2.5, 3.4, 3, band)
		"trapper":
			# wool crown with a fleece edge, and fleece ear flaps hanging
			# down over the ears
			shaded(20, 10.5, 9.8, 7.5, c, -100, 12)
			rect(10, 11, 20, 2, band)
			rect(11, 11, 18, 1, lighter(band, 0.15))
			rect(8, 12, 4, 10, band)
			rect(28, 12, 4, 10, darker(band, 0.15))
			px(8, 21, darker(band, 0.2))
			px(31, 21, darker(band, 0.3))
		"tassel":
			# a soft cap with a band, and its tassel falling to one side
			shaded(20, 11, 9.6, 6, c, -100, 13)
			rect(11, 12, 18, 1, band)
			for i in 5:
				px(22 + i, 5 + i, band)
			rect(26, 10, 3, 3, band)
			px(26, 10, lighter(band, 0.25))
		"bucket":
			# a short crown and a soft brim turned down all round
			shaded(20, 8.5, 8, 5, c, -100, 12)
			rect(12, 10, 16, 1, band)
			rect(9, 11, 22, 1, c)
			rect(8, 12, 24, 1, darker(c, 0.1))
			rect(8, 13, 3, 1, darker(c, 0.2))
			rect(29, 13, 3, 1, darker(c, 0.3))
		"headphones":
			# over-ear headphones: a band arched over the hair, a padded cup
			# over each ear with a light on it
			for x in range(10, 31):
				var dx := (x - 20) / 10.5
				var y := int(round(13.0 - 10.5 * sqrt(maxf(0.0, 1.0 - dx * dx))))
				px(x, y, band)
				px(x, y + 1, darker(band, 0.25))
			rect(6, 13, 5, 9, c)
			rect(29, 13, 5, 9, darker(c, 0.25))
			rect(6, 13, 5, 1, lighter(c, 0.25))
			rect(10, 14, 1, 7, darker(c, 0.4))
			rect(29, 14, 1, 7, darker(c, 0.5))
			px(8, 17, Color("63b3c6"))
			px(31, 17, Color("3a86a8"))
		"helmet":
			shaded(20, 11, 10.5, 7.5, c, -100, 14)
			rect(10, 14, 20, 1, darker(c, 0.3))
		"crown":
			# tinfoil: a crinkled band with five points, a little lopsided
			rect(11, 9, 18, 4, c)
			rect(11, 12, 18, 1, band)
			for i in 5:
				var cx := 12 + i * 4
				var top := 3 + (1 if i == 3 else 0)
				for y in range(top, 9):
					var half := (y - top) / 3
					rect(cx - half, y, 1 + half * 2, 1, c if cx < 24 else darker(c, 0.15))
				px(cx, top, lighter(c, 0.4))
			for x in range(12, 28, 3):
				px(x, 10, lighter(c, 0.3))
				px(x + 1, 11, darker(c, 0.2))


## Round wire glasses; dark lenses for sunglasses ([param lens] clear for none).
func _glasses(lens := Color(0, 0, 0, 0)) -> void:
	for x0 in [14, 21]:
		if lens.a > 0.0:
			rect(x0 + 1, 18, 3, 2, lens)
			px(x0 + 1, 18, lighter(lens, 0.35))
		rect(x0, 17, 5, 1, OUTLINE)
		rect(x0, 20, 5, 1, OUTLINE)
		px(x0, 18, OUTLINE)
		px(x0, 19, OUTLINE)
		px(x0 + 4, 18, OUTLINE)
		px(x0 + 4, 19, OUTLINE)
	rect(19, 18, 2, 1, OUTLINE)
