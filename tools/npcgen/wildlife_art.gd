extends SceneTree
## Paints the park's smaller wildlife into assets/sprites/wildlife.png: the
## squirrels, the pika and the marmot and every ground bird of
## scripts/world/critters.gd, the peregrine falcon (Falcons), the great gray
## owl (Owls), the bobcat (Bobcats), the coyote (Coyotes), and the pictures
## the Wildlife journal uses for the voices you only hear. They are painted at the 32px
## art's size, in the bears' style (shaded, lit from the upper left, with
## the dark rim every sprite has), so they skip tools/art32.
##
##   godot --headless --path . -s res://tools/npcgen/wildlife_art.gd
##   godot --headless --path . --import
##
## Every cell is 40x32 with the animal's feet on row 30 (WildlifeSheet has
## the rows and frames). Everything faces right.

const Sheet := preload("res://scripts/world/wildlife_sheet.gd")
const W := 40
const H := 32
const FOOT := 30
const OUT := "res://assets/sprites/wildlife.png"
const Polish := preload("res://tools/npcgen/sprite_polish.gd")
const OUTLINE := Color("1e1612")
const EYE := Color("0c0a08")
const NOSE := Color("2a1a18")
const GLINT := Color("fbf6ea")

## Squirrels: coat, belly, tail, tail fringe, legs, and markings.
const SQUIRRELS := {
	"western_gray_squirrel": {"coat": "8a8c92", "belly": "eeeae2", "tail": "8e9096", "fringe": "e4e2de", "legs": "6a6c72", "bushy": 3.3, "size": 1.0},
	"california_ground_squirrel": {"coat": "8e7458", "belly": "c8b494", "tail": "7e6650", "fringe": "b8a688", "legs": "6a5440", "bushy": 2.1, "size": 0.95, "mottle": "c4ac88", "mantle": "aaa69e"},
	"douglas_squirrel": {"coat": "6e5e48", "belly": "e0a050", "tail": "4e4234", "fringe": "c8b090", "legs": "54473a", "bushy": 2.6, "size": 0.82, "side": "2a2420"},
	"golden_mantled_ground_squirrel": {"coat": "8a7a64", "belly": "d8c8a8", "tail": "7a6a56", "fringe": "b8a890", "legs": "64584a", "bushy": 1.9, "size": 0.8, "head": "c4883e", "stripes": true},
	# The naturalist's line: the picket-pin Belding's (a short tail, a
	# cinnamon back, bolt upright when it's on the alert) and the two
	# chipmunks (stripes across the face). The pika, the marmot and the fence
	# lizard are painted on their own (_pika, _marmot, _lizard).
	"beldings_ground_squirrel": {"coat": "968a76", "belly": "cdbfa6", "tail": "8a5e3e", "fringe": "a87c58", "legs": "6e604e", "bushy": 1.0, "size": 0.84, "head": "9a8e7a", "back": "a8744c", "food": "", "tail_len": 0.45, "stand": 3.0},
	"alpine_chipmunk": {"coat": "a89a80", "belly": "ece6d8", "tail": "a08c70", "fringe": "d8ccb4", "legs": "807260", "bushy": 1.5, "size": 0.62, "head": "b0a088", "stripes": true, "face_stripes": true},
	"lodgepole_chipmunk": {"coat": "9a6a40", "belly": "e8e0d0", "tail": "8a5a38", "fringe": "c8a070", "legs": "6a4a30", "bushy": 1.6, "size": 0.66, "head": "a87448", "stripes": true, "face_stripes": true},
}
## The ground birds, in four frames (standing, pecking, wings up, wings
## down), each at its own size ("size" is the body's half width and half
## height: a junco is a six inch bird, a jay nearly a foot) and with its own
## field marks. "cling" adds a woodpecker's two frames on a trunk, "bob" the
## dipper's knee-bend.
const BIRDS := {
	"acorn_woodpecker": {"body": "1e1c22", "head": "1e1c22", "breast": "eeeae0", "wing": "18161c", "tail": "18161c", "beak": "3a3a40",
		"cap": "d02a28", "face": "f2eed8", "throat": "e8d888", "size": [6.4, 4.2], "patch": "f4f2ea", "cling": true},
	"clarks_nutcracker": {"body": "8e9094", "head": "9a9ca0", "breast": "a4a6aa", "wing": "1c1c22", "tail": "2a2a30", "tail_edge": "f0f0ec", "beak": "1a1a1a",
		"face": "e0e0dc", "size": [7.2, 4.6], "patch": "f0f0ec", "long_beak": true},
	# The naturalist's line. A dipper is a plump slate-gray ball with a brown
	# wash on the head, a stub of a tail and long pale legs.
	"american_dipper": {"body": "666a72", "head": "766c64", "breast": "70747c", "wing": "585c64", "tail": "50545c", "beak": "2a2a2a", "size": [5.6, 4.6],
		"tail_len": 0.4, "tail_rise": 3.0, "legs": 3, "leg_color": "b8a898", "bob": true},
	"mountain_bluebird": {"body": "78b4e6", "head": "68ace4", "breast": "acd2ee", "wing": "4a8ed0", "tail": "4a86c8", "beak": "202020", "size": [5.6, 3.8], "vent": "eef2f4"},
	"gray_crowned_rosy_finch": {"body": "6e4c40", "head": "3a2a24", "crown": "a8a8b0", "breast": "7c5448", "wing": "86565e", "tail": "4a3430", "beak": "c8b040", "size": [5.4, 3.8], "patch": "e08aa4", "flank": "c8788c"},
	"white_headed_woodpecker": {"body": "1c1c20", "head": "f2f0ea", "crown": "c82a28", "breast": "1c1c20", "wing": "18181c", "tail": "18181c", "beak": "3a3a40", "size": [6.2, 4.2], "patch": "f4f2ea", "cling": true},
	# The mountain quail: gray head and breast, a chestnut throat edged in
	# white, chestnut flanks barred boldly in white, two long straight plumes.
	"mountain_quail": {"body": "6e6a58", "head": "6a7088", "breast": "6a7088", "throat_patch": "8a4428", "wing": "7a6a4e", "tail": "5a5648", "beak": "2a2a2a", "size": [7.2, 5.6],
		"plume": "1e1e24", "flank": "8a4a2c", "bars": "f0ece0", "tail_len": 0.5, "tail_rise": -2.0, "hood": true},
	# The first four, at the 32px art's size. A Steller's jay is black from
	# its crest to its shoulders and deep blue behind, with fine black bars
	# across the wings and tail and pale blue streaks on the brow.
	"stellers_jay": {"body": "2a5cb0", "head": "1c1e28", "breast": "2e68c0", "wing": "2458b4", "tail": "1e4ea8", "beak": "141418", "size": [7.0, 4.4],
		"crest": true, "hood": true, "mantle": "1c1e28", "wing_bars": "10203e", "brow": "8ac0f4", "tail_len": 1.2, "tail_rise": 0.0},
	# The Oregon junco: a black hood, a brown back, pinkish flanks, a white
	# belly, a pink bill and white outer tail feathers.
	"junco": {"body": "8a6a4c", "head": "26262c", "breast": "eeeae2", "wing": "6a5a4e", "tail": "3a3a40", "tail_edge": "f6f4ee", "beak": "eab8a8", "size": [5.0, 3.6],
		"hood": true, "flank": "c89a80", "tail_len": 0.9, "tail_rise": 2.0},
	# A robin: gray-brown above, a brick-red breast, a blackish head with a
	# broken white eye ring, a yellow bill, white under the tail.
	"robin": {"body": "6a625a", "head": "2a2826", "breast": "c8562a", "wing": "5a524c", "tail": "34302e", "beak": "e8b830", "size": [6.6, 4.6],
		"breast_size": 0.82, "eye_ring": true, "vent": "eee8de", "legs": 3, "tail_rise": 1.0},
	# A California quail (a cock): a black face edged in white, a chestnut
	# cap, a gray-blue breast, a scaled buff belly, and a black topknot that
	# curls forward like a comma.
	"quail": {"body": "7a6850", "head": "6a3c28", "breast": "7c8696", "wing": "7a6248", "tail": "5e6470", "beak": "1c1a1a", "size": [6.6, 5.2],
		"face": "1c1a1a", "face_edge": "f2eee4", "topknot": "1c1a1a", "flank": "d8c48c", "scaled": "5a4630", "streaks": "f0ece0", "tail_len": 0.55, "tail_rise": -2.0, "hood": true},
	# More of the park's birds, each true to its field marks.
	# A western tanager (a male in spring): a flame-red face over a yellow
	# body, a black back, wings and tail, and two pale wing bars.
	"western_tanager": {"body": "f0cc3a", "head": "e2502e", "breast": "f4d64a", "wing": "1e1c22", "tail": "1e1c22", "beak": "c8b070", "size": [5.8, 4.0],
		"mantle": "1e1c22", "wing_bars": "f4e88a", "face_blend": "f0cc3a", "tail_len": 0.9, "tail_rise": 1.5},
	# A red-shafted northern flicker: a brown back barred black, a gray face
	# with a red mustache (the male's), a black crescent bib on a buff breast
	# spotted black, and salmon-red under the wings and tail in flight.
	"northern_flicker": {"body": "9a7a5e", "head": "a8a29a", "breast": "e8d8c2", "wing": "8a6c52", "tail": "2a2420", "beak": "3a3434", "size": [7.0, 4.4],
		"crown": "8a6a4e", "malar": "c83a30", "bib": "1e1a1a", "spots": "2a2420", "back_bars": "2a2420", "underwing": "e8785a", "long_beak": true, "tail_rise": 2.0},
	# A pileated woodpecker, crow-sized: black, with a tall red crest, a white
	# stripe from the bill down the neck, and white under the wings in flight.
	"pileated_woodpecker": {"body": "1a1a20", "head": "1a1a20", "breast": "1e1e24", "wing": "16161c", "tail": "16161c", "beak": "5a5a5e", "size": [8.4, 5.0],
		"crest": true, "crest_color": "d42a26", "neck_stripe": "f2f0ea", "malar": "d42a26", "underwing": "f2f0ea", "long_beak": true, "cling": true, "tail_rise": 2.5},
	# A belted kingfisher: blue-gray and shaggy-crested, a huge dagger of a
	# bill, a white collar, and a blue-gray band across a white breast.
	"belted_kingfisher": {"body": "4e7090", "head": "48688a", "breast": "f2f0ea", "wing": "3e5e80", "tail": "3e5e80", "beak": "1e1e24", "size": [6.6, 4.6],
		"crest": true, "collar": "f2f0ea", "band": "4e7090", "long_beak": true, "big_head": true, "tail_len": 0.7, "tail_rise": 2.0, "legs": 1, "bob": true},
	# A spotted towhee: a black hood and back spotted white, rusty flanks, a
	# white belly, a long black tail with white corners, and a red eye.
	"spotted_towhee": {"body": "1e1c22", "head": "1e1c22", "breast": "f2eee4", "wing": "1e1c22", "tail": "1e1c22", "tail_edge": "f2eee4", "beak": "1e1c22", "size": [6.0, 4.2],
		"hood": true, "flank": "c0662e", "breast_size": 0.5, "wing_spots": "f2eee4", "eye": "c8282a", "tail_len": 1.2, "tail_rise": 2.5},
	# A sooty grouse (a cock): big and dusky gray, mottled brown on the wings,
	# a black tail with a pale gray band at the tip, and a yellow-orange comb
	# over the eye.
	"sooty_grouse": {"body": "5c5e66", "head": "54565e", "breast": "6a6c74", "wing": "6a5a48", "tail": "26262c", "tail_edge": "a8a8ac", "beak": "2a2a2a", "size": [9.0, 6.4],
		"comb": "f0a030", "mottle": "8a7458", "tail_len": 0.6, "tail_rise": 0.0},
}
## Birds you only hear, a single picture each (standing; the swift flying).
const HEARD_BIRDS := {
	"canyon_wren": {"body": "8a5a3a", "head": "a0846a", "breast": "f2ece0", "wing": "7a4a30", "tail": "a8602e", "beak": "3a3030", "size": [5.2, 3.6], "long_beak": true, "patch": "f2ece0"},
	"common_raven": {"body": "1c1c24", "head": "1c1c24", "breast": "26262e", "wing": "16161c", "tail": "16161c", "beak": "1a1a20", "size": [8.6, 5.4], "long_beak": true},
	"white_throated_swift": {"body": "2a2a30", "head": "2a2a30", "face": "f0f0ec", "breast": "f0f0ec", "wing": "202026", "tail": "202026", "beak": "1a1a1a", "size": [5.2, 3.0], "frame": 2},
}

var im: Image


func _init() -> void:
	im = Image.create_empty(W * Sheet.COLUMNS, H * Sheet.ROWS.size(), false, Image.FORMAT_RGBA8)
	for id: String in SQUIRRELS:
		for frame in 4:
			_squirrel(SQUIRRELS[id], frame, _cell(id, frame))
	for id: String in BIRDS:
		for frame in 4:
			_bird(BIRDS[id], frame, _cell(id, frame))
		if BIRDS[id].get("cling", false):
			_cling(BIRDS[id], false, _cell(id, 4))
			_cling(BIRDS[id], true, _cell(id, 5))
		if BIRDS[id].get("bob", false):
			_bird(BIRDS[id], 4, _cell(id, 4))
	for frame in 4:
		_pika(frame, _cell("american_pika", frame))
		_marmot(frame, _cell("yellow_bellied_marmot", frame))
	for frame in 5:
		_falcon(frame, _cell("peregrine_falcon", frame))
	for frame in 5:
		_owl(frame, _cell("great_gray_owl", frame))
	for frame in 7:
		_bobcat(frame, _cell("bobcat", frame))
	_chickadee(_cell("mountain_chickadee", 0))
	for frame in 4:
		_lizard(frame, _cell("western_fence_lizard", frame))
	for id: String in HEARD_BIRDS:
		_bird(HEARD_BIRDS[id], int(HEARD_BIRDS[id].get("frame", 0)), _cell(id, 0))
	for frame in 7:
		_coyote(frame, _cell("coyote", frame))
	_frog(_cell("sierran_treefrog", 0), {"skin": "6aa848", "belly": "d8d8b0", "mask": "1e1a16"})
	_frog(_cell("yosemite_toad", 0), {"skin": "7a7a4a", "belly": "d0c8a0", "blotch": "2a2a1e", "toad": true})
	_horned_owl(_cell("great_horned_owl", 0))
	for frame in 6:
		_fox(frame, _cell("gray_fox", frame))
		_bighorn(frame, _cell("bighorn_sheep", frame))
		_porcupine(frame, _cell("porcupine", frame))
	_fish(_cell("rainbow_trout", 0), {"back": "5e6e44", "side": "b8bca0", "stripe": "d8788a", "belly": "e6e8e2", "spots": true})
	_fish(_cell("sacramento_sucker", 0), {"back": "5a5038", "side": "8a7c58", "belly": "d8d0b0", "sucker": true})
	Polish.polish(im, [OUTLINE], [EYE, NOSE, GLINT])
	im.save_png(OUT)
	var preview := Image.create_empty(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8)
	preview.fill(Color("5a9a3e"))
	preview.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO)
	preview.resize(im.get_width() * 4, im.get_height() * 4, Image.INTERPOLATE_NEAREST)
	preview.save_png("res://docs/wildlife_preview.png")
	print("Wildlife written to %s. Run godot --headless --path . --import next." % OUT)
	quit()


func _cell(id: String, frame: int) -> Vector2i:
	return Vector2i(frame * W, Sheet.row(id) * H)


func px(o: Vector2i, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < W and y < H:
		im.set_pixel(o.x + x, o.y + y, color)


## A blob lit from the upper left.
func blob(o: Vector2i, cx: float, cy: float, rx: float, ry: float, base: Color) -> void:
	for y in range(floori(cy - ry), ceili(cy + ry) + 1):
		for x in range(floori(cx - rx), ceili(cx + rx) + 1):
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			if dx * dx + dy * dy > 1.0:
				continue
			var lit := -dx * 0.5 - dy * 0.85
			var shade := base
			if lit > 0.6:
				shade = base.lightened(0.18)
			elif lit > 0.25:
				shade = base.lightened(0.07)
			elif lit < -0.55:
				shade = base.darkened(0.25)
			px(o, x, y, shade)


## A filled polygon, a little lighter along its top.
func poly(o: Vector2i, points: PackedVector2Array, base: Color) -> void:
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	for y in range(floori(box.position.y), ceili(box.end.y) + 1):
		for x in range(floori(box.position.x), ceili(box.end.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), points):
				var t := (y + 0.5 - box.position.y) / maxf(box.size.y, 1.0)
				px(o, x, y, base.lightened(0.1) if t < 0.3 else (base.darkened(0.15) if t > 0.75 else base))


## A one pixel line from [param a] to [param b].
func line(o: Vector2i, a: Vector2, b: Vector2, color: Color) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		px(o, int(p.x), int(p.y), color)


## A leg from [param top] down to [param foot_y], [param w] wide.
func leg(o: Vector2i, x: int, top: int, foot_y: int, w: int, color: Color) -> void:
	for y in range(top, foot_y + 1):
		for i in w:
			px(o, x + i, y, color if i > 0 else color.lightened(0.08))
	for i in w:
		px(o, x + i, foot_y, color.darkened(0.2))


func outline(o: Vector2i) -> void:
	var edge: Array[Vector2i] = []
	for y in H:
		for x in W:
			if im.get_pixel(o.x + x, o.y + y).a > 0.5:
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n := Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < W and n.y < H and im.get_pixel(o.x + n.x, o.y + n.y).a > 0.5:
					edge.append(Vector2i(x, y))
					break
	for p in edge:
		im.set_pixel(o.x + p.x, o.y + p.y, OUTLINE)


## A bushy tail as a chain of blobs from [param a] through [param mid] to
## [param b], [param r] thick, with a pale fringe.
func tail(o: Vector2i, a: Vector2, mid: Vector2, b: Vector2, r: float, look: Dictionary) -> void:
	for i in 9:
		var t := i / 8.0
		var p := a.lerp(mid, t).lerp(mid.lerp(b, t), t)
		blob(o, p.x, p.y, r + 0.6, r + 0.6, Color(look.fringe))
	for i in 9:
		var t := i / 8.0
		var p := a.lerp(mid, t).lerp(mid.lerp(b, t), t)
		blob(o, p.x, p.y, r * 0.8, r * 0.8, Color(look.tail))


# ------------------------------------------------------------- squirrels

## Frame 0 sitting up nibbling, 1 sitting up on the alert, 2 and 3 bounding.
func _squirrel(look: Dictionary, frame: int, o: Vector2i) -> void:
	var s: float = look.size
	var coat := Color(look.coat)
	var legs := Color(look.legs)
	var belly := Color(look.belly)
	var bushy: float = look.bushy
	var cx := 20.0
	var head: Vector2
	var face_right := true
	if frame <= 1:
		# the tail curls up behind, the body sits upright on its haunches
		var up: float = (look.get("stand", 1.0) if frame == 1 else 0.0)
		var tl: float = look.get("tail_len", 1.0)
		if tl < 1.0:
			# a ground squirrel's short tail, out flat behind it
			tail(o, Vector2(cx - 4 * s, FOOT - 2), Vector2(cx - 7 * s, FOOT - 2), Vector2(cx - 4 * s - 14 * s * tl, FOOT - 3), bushy * s, look)
		else:
			# a tree squirrel's plume: up close behind the back, the tip
			# curling out and away at the top, like a question mark
			var r := bushy * s
			var top := Vector2(cx - 2.5 * s - r * 0.9, FOOT - 15 * s - up)
			tail(o, Vector2(cx - 5 * s, FOOT - 2), Vector2(cx - 7 * s - r * 0.8, FOOT - 7 * s), top, r, look)
			tail(o, top, top + Vector2(-0.5, -3.0 * s), top + Vector2(-3.5 * s - r * 0.3, -2.0 * s), r * 0.8, look)
		blob(o, cx - 1 * s, FOOT - 4 * s, 5.0 * s, 4.6 * s, coat)
		blob(o, cx + 1.5 * s, FOOT - 9.5 * s - up, 4.0 * s, 5.6 * s, coat)
		blob(o, cx + 2.6 * s, FOOT - 8.5 * s - up, 1.8 * s, 3.8 * s, belly)
		head = Vector2(cx + 3.0 * s, FOOT - 16.0 * s - up)
		blob(o, head.x, head.y, 3.4 * s, 3.0 * s, Color(look.get("head", look.coat)))
		blob(o, head.x - 1.2 * s, head.y - 3.0 * s, 1.1, 1.3, Color(look.get("head", look.coat)).darkened(0.1))
		# the hind foot flat on the ground, and the paws
		for x in range(int(cx - 1 * s), int(cx + 4 * s)):
			px(o, x, FOOT, legs)
		if frame == 0:
			blob(o, head.x + 2.2 * s, head.y + 3.2 * s, 1.4, 1.3, legs)
		else:
			blob(o, cx + 3.4 * s, FOOT - 9.0 * s, 1.1, 1.6, legs)
	else:
		var bunched := frame == 3
		var body_y := FOOT - (5.5 if bunched else 4.5) * s
		var tl: float = look.get("tail_len", 1.0)
		if bunched:
			tail(o, Vector2(cx - 5 * s, body_y - 1), Vector2(cx - 11 * s * tl, body_y - 4 * s * tl), Vector2(cx - 5 * s - 4 * s * tl, body_y - 11 * s * tl), bushy * s, look)
		else:
			tail(o, Vector2(cx - 6 * s, body_y), Vector2(cx - 6 * s - 6 * s * tl, body_y - 2 * s * tl), Vector2(cx - 6 * s - 11 * s * tl, body_y - 5 * s * tl), bushy * s, look)
		var reach := 1.0 if bunched else 3.0
		leg(o, int(cx - (2 if bunched else 7) * s), int(body_y), FOOT, 2, legs.darkened(0.15))
		leg(o, int(cx + (2 if bunched else 6) * s), int(body_y), FOOT, 2, legs.darkened(0.15))
		blob(o, cx, body_y, (5.0 if bunched else 7.0) * s, (3.6 if bunched else 3.0) * s, coat)
		blob(o, cx + 1, body_y + 1.6 * s, (3.4 if bunched else 5.0) * s, 1.2 * s, belly)
		leg(o, int(cx - (1 if bunched else 6) * s), int(body_y + 1), FOOT, 2, legs)
		leg(o, int(cx + (reach + 2) * s), int(body_y + 1), FOOT, 2, legs)
		head = Vector2(cx + (6.5 if bunched else 8.5) * s, body_y - 2.0 * s)
		blob(o, head.x, head.y, 3.2 * s, 2.7 * s, Color(look.get("head", look.coat)))
		blob(o, head.x - 1.4 * s, head.y - 2.6 * s, 1.0, 1.2, Color(look.get("head", look.coat)).darkened(0.1))
	if look.has("mottle"):
		# a ground squirrel's speckled back and silvery shoulders
		var rng := RandomNumberGenerator.new()
		rng.seed = 7 + frame
		for i in 22:
			var p := Vector2(rng.randf_range(cx - 6 * s, cx + 4 * s), rng.randf_range(FOOT - 14 * s, FOOT - 2))
			if im.get_pixel(o.x + int(p.x), o.y + int(p.y)) .is_equal_approx(coat) or im.get_pixel(o.x + int(p.x), o.y + int(p.y)).is_equal_approx(coat.lightened(0.07)):
				px(o, int(p.x), int(p.y), Color(look.mottle))
		blob(o, head.x - 2.5 * s, head.y + 2.5 * s, 1.6, 1.4, Color(look.mantle))
	outline(o)
	# the face, and markings over the rim
	px(o, int(head.x) + 1, int(head.y) - 1, EYE)
	px(o, int(head.x) + 1, int(head.y) - 2, GLINT if face_right else EYE)
	px(o, int(head.x + 3.2 * look.size), int(head.y), NOSE)
	if look.has("side"):
		# a Douglas squirrel's black line between back and orange belly
		if frame <= 1:
			line(o, Vector2(cx - 0.5, FOOT - 13 * look.size), Vector2(cx - 1, FOOT - 4), Color(look.side))
		else:
			line(o, Vector2(cx - 4 * look.size, FOOT - 4.5 * look.size), Vector2(cx + 4 * look.size, FOOT - 4.5 * look.size), Color(look.side))
	if look.get("stripes", false):
		# golden-mantled: a white stripe edged in black down each side
		var a := Vector2(cx + 1, FOOT - 13 * look.size) if frame <= 1 else Vector2(cx - 4 * look.size, FOOT - 6.5 * look.size)
		var b := Vector2(cx - 2, FOOT - 3) if frame <= 1 else Vector2(cx + 4 * look.size, FOOT - 6.5 * look.size)
		var across := Vector2(1, 0) if frame <= 1 else Vector2(0, 1)
		line(o, a - across, b - across, Color("1e1a16"))
		line(o, a, b, Color("f0ece0"))
		line(o, a + across, b + across, Color("1e1a16"))
	if look.has("back"):
		# a Belding's: a cinnamon wash down the back
		if frame <= 1:
			line(o, Vector2(cx - 2, FOOT - 12 * look.size), Vector2(cx - 4, FOOT - 3), Color(look.back))
		else:
			line(o, Vector2(cx - 5 * look.size, FOOT - 6.8 * look.size), Vector2(cx + 4 * look.size, FOOT - 6.8 * look.size), Color(look.back))
	if look.get("face_stripes", false):
		# a chipmunk's dark stripe through the eye, pale above and below
		px(o, int(head.x) - 1, int(head.y) - 1, Color("2a2018"))
		px(o, int(head.x), int(head.y) - 1, Color("2a2018"))
		px(o, int(head.x) + 2, int(head.y) - 1, Color("2a2018"))
		px(o, int(head.x), int(head.y) - 2, Color("f0ece0"))
		px(o, int(head.x), int(head.y), Color("f0ece0"))
	if frame == 0 and look.get("food", "7a5430") != "":
		px(o, int(head.x + 2.6 * look.size), int(head.y + 3.0 * look.size), Color(look.get("food", "7a5430"))) # an acorn (a pika's flower)


# ------------------------------------------------------------- birds

## A ground bird: 0 standing, 1 pecking, 2 wings up, 3 wings down, 4 (the
## dipper) mid-bob, knees bent and a white eyelid flashing.
func _bird(look: Dictionary, frame: int, o: Vector2i) -> void:
	var size: Array = look.size
	var rx: float = size[0]
	var ry: float = size[1]
	var flying := frame == 2 or frame == 3
	var bob := frame == 4
	var legs: int = 1 if bob else int(look.get("legs", 2))
	var body_y := FOOT - legs - ry + 0.5 if not flying else FOOT - 5.0 - ry
	var cx := 19.0
	var hr := clampf(rx * 0.56, 2.8, 3.9)
	if look.get("big_head", false):
		hr = 4.2 # a kingfisher's: too big for the bird
	# the tail, behind
	var tl: float = look.get("tail_len", 1.0)
	var rise: float = look.get("tail_rise", 4.0) + (2.0 if bob else 0.0)
	var root := Vector2(cx - rx * 0.5, body_y)
	var tip := root + Vector2(-9.0 * tl, -rise)
	poly(o, PackedVector2Array([root + Vector2(0, -2), tip + Vector2(0, -1.5), tip + Vector2(0, 1.5), root + Vector2(0, 2)]), Color(look.tail))
	if look.has("tail_edge"):
		line(o, tip + Vector2(0, 1.5), root + Vector2(-1, 1.5), Color(look.tail_edge))
	blob(o, cx, body_y, rx, ry, Color(look.body))
	var bs: float = look.get("breast_size", 0.6)
	blob(o, cx + 1.6, body_y + ry * (1.0 - bs) * 0.9, rx * bs, ry * bs, Color(look.breast))
	if look.has("flank"):
		blob(o, cx - 0.5, body_y + ry * 0.45, rx * 0.6, ry * 0.42, Color(look.flank))
	if look.has("vent"):
		blob(o, cx - rx * 0.35, body_y + ry * 0.7, rx * 0.4, ry * 0.3, Color(look.vent))
	var head := Vector2(cx + rx * 0.75, body_y - ry * 1.1) if frame != 1 else Vector2(cx + rx * 0.9, body_y + 1.0)
	if bob:
		head.y += 1.0
	if look.get("hood", false):
		# the hood comes down over the throat and the top of the breast
		blob(o, cx + rx * 0.6, body_y - ry * 0.25, rx * 0.45, ry * 0.75, Color(look.head) if not look.has("face") else Color(look.breast))
	if look.has("mantle"):
		blob(o, cx + rx * 0.2, body_y - ry * 0.45, rx * 0.6, ry * 0.6, Color(look.mantle))
	if look.get("crest", false):
		# a jay's crest: tall, pointed, raked back (a kingfisher's ragged, a
		# pileated's a red flame)
		var crest_color := Color(look.get("crest_color", look.head))
		poly(o, PackedVector2Array([head + Vector2(-2.5, -1), head + Vector2(-5.5, -8.5), head + Vector2(-3.5, -7.5), head + Vector2(1.5, -2.5)]), crest_color)
		if look.get("big_head", false):
			poly(o, PackedVector2Array([head + Vector2(-3.5, -1), head + Vector2(-7.0, -5.5), head + Vector2(-2.0, -3.5)]), crest_color)
	blob(o, head.x, head.y, hr, hr * 0.94, Color(look.head))
	if look.has("crest_color"):
		blob(o, head.x - 0.6, head.y - 1.8, hr * 0.8, hr * 0.5, Color(look.crest_color))
	if look.has("face"):
		blob(o, head.x + 1.2, head.y + 0.8, hr * 0.62, hr * 0.55, Color(look.face))
	if look.has("cap"):
		blob(o, head.x - 0.4, head.y - 2.4, 2.6, 1.5, Color(look.cap))
	if look.has("crown"):
		blob(o, head.x - 1.6, head.y - 1.8, 2.0, 1.4, Color(look.crown))
	if look.has("throat"):
		px(o, int(head.x) + 1, int(head.y) + 3, Color(look.throat))
		px(o, int(head.x) + 2, int(head.y) + 3, Color(look.throat))
	if look.has("throat_patch"):
		blob(o, head.x + 1.0, head.y + 2.2, 2.0, 1.6, Color(look.throat_patch))
	if look.has("collar"):
		# a white collar right round the neck, under the big head
		blob(o, head.x - 0.5, head.y + hr * 0.9, hr * 0.8, 1.4, Color(look.collar))

	# the wing: folded on the side, or beating
	var wing := Color(look.wing)
	match frame:
		0, 1, 4:
			blob(o, cx - 1.5, body_y - 0.8, rx * 0.7, ry * 0.55, wing)
			if look.has("patch"):
				px(o, int(cx) - 4, int(body_y) - 1, Color(look.patch))
				px(o, int(cx) - 3, int(body_y) - 1, Color(look.patch))
		2:
			poly(o, PackedVector2Array([Vector2(cx - 4, body_y - 1), Vector2(cx - 3, body_y - 11), Vector2(cx + 2, body_y - 9), Vector2(cx + 2, body_y - 1)]), wing)
			if look.has("patch"):
				blob(o, cx - 0.5, body_y - 7, 1.2, 1.2, Color(look.patch))
		3:
			# the downstroke shows the underwing: a flicker's flash of salmon,
			# a pileated's of white
			var under := Color(look.underwing) if look.has("underwing") else wing.darkened(0.1)
			poly(o, PackedVector2Array([Vector2(cx - 4, body_y), Vector2(cx - 3, body_y + 8), Vector2(cx + 2, body_y + 7), Vector2(cx + 2, body_y)]), under)
			if look.has("patch"):
				blob(o, cx - 0.5, body_y + 4, 1.2, 1.2, Color(look.patch))
	if look.has("plume"):
		# a mountain quail's tall straight plumes
		line(o, Vector2(head.x - 0.5, head.y - 3), Vector2(head.x - 2.5, head.y - 10), Color(look.plume))
		line(o, Vector2(head.x + 0.5, head.y - 3), Vector2(head.x - 1.5, head.y - 10), Color(look.plume))
	if look.has("topknot"):
		# a California quail's: a thin stalk and a fat teardrop nodding forward
		line(o, Vector2(head.x, head.y - 3), Vector2(head.x + 1, head.y - 6), Color(look.topknot))
		blob(o, head.x + 2.4, head.y - 6.2, 1.6, 1.3, Color(look.topknot))
	outline(o)
	# the markings, the eye, the beak, and the legs go on after the rim
	if look.has("wing_bars") and not flying:
		for i in 4:
			var bx := int(cx - 1.5 - rx * 0.55) + 1 + i * 2
			px(o, bx, int(body_y - 0.8), Color(look.wing_bars))
			px(o, bx, int(body_y - 0.8) + 1, Color(look.wing_bars))
		for i in 3:
			var t := 0.3 + i * 0.25
			var p := root.lerp(tip, t)
			px(o, int(p.x), int(p.y), Color(look.wing_bars))
			px(o, int(p.x), int(p.y) + 1, Color(look.wing_bars))
	if look.has("bars") and not flying:
		for i in 3:
			var bx := int(cx - 3) + i * 3
			for j in 3:
				px(o, bx + (1 if j == 0 else 0), int(body_y + ry * 0.2) + j, Color(look.bars))
	if look.has("scaled") and not flying:
		for i in 5:
			px(o, int(cx - 3) + i * 2, int(body_y + ry * 0.5) + i % 2, Color(look.scaled))
		for i in 3:
			px(o, int(cx - 4) + i * 3, int(body_y + ry * 0.1), Color(look.streaks))
	if look.has("face_edge"):
		# white round the black face: a band over the brow, a bib line under
		for i in 4:
			px(o, int(head.x) - 1 + i, int(head.y) - 2, Color(look.face_edge))
		px(o, int(head.x) - 2, int(head.y) - 1, Color(look.face_edge))
		px(o, int(head.x) - 2, int(head.y), Color(look.face_edge))
		px(o, int(head.x) - 1, int(head.y) + 1, Color(look.face_edge))
		for i in 4:
			px(o, int(head.x) - 1 + i, int(head.y) + 3, Color(look.face_edge))
	if look.has("throat_patch"):
		for i in 3:
			px(o, int(head.x) - 2 + i, int(head.y) + 1 + i, Color("f0ece0"))
	if look.has("brow"):
		px(o, int(head.x) + 1, int(head.y) - 3, Color(look.brow))
		px(o, int(head.x) + 2, int(head.y) - 2, Color(look.brow))
	if look.has("back_bars") and not flying:
		# fine black bars across a flicker's brown back and wings
		for i in 4:
			var bx := int(cx - rx * 0.6) + i * 3
			px(o, bx, int(body_y - ry * 0.55), Color(look.back_bars))
			px(o, bx + 1, int(body_y - ry * 0.2), Color(look.back_bars))
	if look.has("spots") and not flying:
		# black spots down the buff breast
		for p: Vector2i in [Vector2i(2, 1), Vector2i(4, 2), Vector2i(1, 3), Vector2i(3, 4), Vector2i(5, 0)]:
			px(o, int(cx) + p.x, int(body_y) + p.y, Color(look.spots))
	if look.has("bib") and not flying and frame != 1:
		# a crescent of black across the top of the breast
		for i in 4:
			px(o, int(head.x) - 2 + i, int(head.y + hr) + (1 if i in [0, 3] else 2), Color(look.bib))
	if look.has("mottle") and not flying:
		# a grouse's brown-mottled wing coverts and flanks
		for p: Vector2i in [Vector2i(-6, -1), Vector2i(-4, 0), Vector2i(-2, -2), Vector2i(0, 0), Vector2i(-5, 2), Vector2i(-1, 2), Vector2i(2, 3), Vector2i(-3, 3)]:
			px(o, int(cx) + p.x, int(body_y) + p.y, Color(look.mottle))
		for i in 3:
			px(o, int(cx - 2) + i * 3, int(body_y + ry * 0.6), Color("eeeae0"))
	if look.has("wing_spots") and not flying:
		# a towhee's white spots on the black back and wing
		for p: Vector2i in [Vector2i(-4, -2), Vector2i(-2, -1), Vector2i(-5, 0), Vector2i(-1, 1), Vector2i(-3, 1)]:
			px(o, int(cx) + p.x, int(body_y) + p.y, Color(look.wing_spots))
	if look.has("band") and not flying:
		# a kingfisher's blue-gray band across the white breast
		for i in 4:
			px(o, int(cx + rx * 0.55) + i - 1, int(body_y - ry * 0.3) + (1 if i == 0 else 0), Color(look.band))
	if look.has("neck_stripe"):
		# white from the bill down the side of the neck
		for i in 4:
			px(o, int(head.x) - 1 + (1 if i == 0 else 0) - i / 3, int(head.y) + 1 + i, Color(look.neck_stripe))
	if look.has("malar"):
		# the mustache, from the base of the bill back under the eye
		px(o, int(head.x) + 2, int(head.y) + 1, Color(look.malar))
		px(o, int(head.x) + 1, int(head.y) + 1, Color(look.malar))
	px(o, int(head.x) + 1, int(head.y) - 1, Color(look.eye) if look.has("eye") else EYE)
	if look.has("comb"):
		# a grouse's bare comb over the eye
		px(o, int(head.x), int(head.y) - 2, Color(look.comb))
		px(o, int(head.x) + 1, int(head.y) - 2, Color(look.comb))
		px(o, int(head.x) + 2, int(head.y) - 2, Color(look.comb))
	if look.has("face") and not look.has("cap"):
		px(o, int(head.x) + 1, int(head.y) - 1, Color("5a3a2a")) # an eye in a black face
	if look.get("eye_ring", false):
		px(o, int(head.x) + 1, int(head.y) - 2, GLINT)
		px(o, int(head.x) + 1, int(head.y), GLINT)
	if bob and not look.get("big_head", false):
		px(o, int(head.x) + 1, int(head.y) - 1, GLINT) # the dipper's white eyelid
	if look.has("cap"):
		px(o, int(head.x) + 1, int(head.y) - 1, Color("f4f0d8")) # a woodpecker's pale eye
		px(o, int(head.x) + 2, int(head.y) - 1, EYE)
	var beak_len := 4 if look.get("long_beak", false) else (2 if hr < 3.2 else 3)
	if look.get("big_head", false):
		beak_len = 6
	var bx0 := int(head.x + hr)
	for i in beak_len:
		px(o, bx0 + i, int(head.y) + (i / 2 if frame == 1 else 0), Color(look.beak))
		if i < beak_len - 1:
			px(o, bx0 + i, int(head.y) + 1 + (i / 2 if frame == 1 else 0), Color(look.beak).lightened(0.2))
	if not flying:
		var leg_color := Color(look.get("leg_color", "3a3030"))
		for y in range(int(body_y + ry), FOOT + 1):
			px(o, int(cx) - 1, y, leg_color)
			px(o, int(cx) + 2, y, leg_color)
		px(o, int(cx), FOOT, leg_color)
		px(o, int(cx) + 3, FOOT, leg_color)


## A woodpecker on a trunk (the trunk is just off the right of the bird):
## upright, braced on its stiff tail, head up; or, [param drumming], the head
## thrown forward into the bark.
func _cling(look: Dictionary, drumming: bool, o: Vector2i) -> void:
	var size: Array = look.size
	var rx: float = size[1] # turned on end: the long way is up
	var ry: float = size[0]
	var cx := 20.0
	var cy := 18.0
	# the tail, braced down against the bark
	poly(o, PackedVector2Array([Vector2(cx - 1.5, cy + ry - 2), Vector2(cx + 2.5, cy + ry - 2), Vector2(cx + 5.5, cy + ry + 6), Vector2(cx + 3.5, cy + ry + 6)]), Color(look.tail))
	blob(o, cx, cy, rx, ry, Color(look.body))
	blob(o, cx + 1.4, cy + 1.0, rx * 0.55, ry * 0.6, Color(look.breast))
	blob(o, cx - 1.2, cy + 0.5, rx * 0.6, ry * 0.75, Color(look.wing))
	var head := Vector2(cx + 1.0, cy - ry - 1.5) if not drumming else Vector2(cx + 2.6, cy - ry - 0.5)
	blob(o, head.x, head.y, 3.6, 3.4, Color(look.head))
	if look.has("face"):
		blob(o, head.x + 1.2, head.y + 0.6, 2.2, 1.8, Color(look.face))
	if look.has("cap"):
		blob(o, head.x - 0.6, head.y - 2.2, 2.6, 1.5, Color(look.cap))
	if look.has("crown"):
		blob(o, head.x - 1.8, head.y - 1.6, 2.0, 1.4, Color(look.crown))
	if look.has("crest_color"):
		# a pileated's red crest, raked back off the crown
		poly(o, PackedVector2Array([head + Vector2(-1.5, -1.0), head + Vector2(-5.0, -5.5), head + Vector2(-2.0, -5.0), head + Vector2(2.0, -2.5)]), Color(look.crest_color))
		blob(o, head.x - 0.4, head.y - 1.8, 2.8, 1.6, Color(look.crest_color))
	if look.has("patch"):
		px(o, int(cx) - 2, int(cy) + 2, Color(look.patch))
		px(o, int(cx) - 2, int(cy) + 3, Color(look.patch))
	outline(o)
	px(o, int(head.x) + 1, int(head.y) - 1, EYE)
	if look.has("cap"):
		px(o, int(head.x) + 1, int(head.y) - 1, Color("f4f0d8"))
		px(o, int(head.x) + 2, int(head.y) - 1, EYE)
	for i in 3:
		px(o, int(head.x) + 4 + i, int(head.y), Color(look.beak))
	if look.has("neck_stripe"):
		for i in 4:
			px(o, int(head.x) + 1 - i / 2, int(head.y) + 1 + i, Color(look.neck_stripe))
	if look.has("malar"):
		px(o, int(head.x) + 2, int(head.y) + 1, Color(look.malar))
		px(o, int(head.x) + 3, int(head.y) + 1, Color(look.malar))
	# the feet, gripping the bark
	px(o, int(cx + rx) + 1, int(cy) + 1, Color("3a3030"))
	px(o, int(cx + rx) + 1, int(cy) + 4, Color("3a3030"))


# ------------------------------------------------------------- pika and marmot

## An American pika: a round gray-buff ball of fur the size of a potato, with
## big round pale-rimmed ears and no tail to see. 0 hunched on its rock,
## 1 head up, calling, 2 and 3 running with a sprig of flowers for the haypile.
func _pika(frame: int, o: Vector2i) -> void:
	var coat := Color("9a8a72")
	var belly := Color("c8bca2")
	var ear := Color("6e6252")
	var running := frame >= 2
	var body := Vector2(18.5, FOOT - 4.4)
	var head := Vector2(24.0, FOOT - 6.6)
	if frame == 1:
		body = Vector2(18.5, FOOT - 4.8)
		head = Vector2(23.6, FOOT - 8.4)
	elif running:
		body = Vector2(18.0, FOOT - (4.4 if frame == 2 else 5.0))
		head = Vector2(25.0, FOOT - 6.2)
		for x: int in ([12, 23] if frame == 2 else [15, 20]):
			px(o, x, FOOT, ear)
			px(o, x, FOOT - 1, ear)
			px(o, x + 1, FOOT, ear)
	blob(o, body.x, body.y, 6.2 if running else 5.6, 3.6 if running else 4.4, coat)
	blob(o, body.x + 1.0, body.y + 2.4, 4.0, 1.4, belly)
	blob(o, head.x, head.y, 3.3, 3.0, coat.lightened(0.04))
	blob(o, head.x - 2.0, head.y - 2.8, 2.0, 2.0, ear)
	if not running:
		for x in range(int(body.x) + 1, int(body.x) + 5):
			px(o, x, FOOT, ear)
		px(o, int(body.x) - 4, FOOT, ear)
	outline(o)
	# the pale rim of the ear, the eye, the nose
	px(o, int(head.x) - 3, int(head.y) - 4, Color("e4dcc8"))
	px(o, int(head.x) - 2, int(head.y) - 5, Color("e4dcc8"))
	px(o, int(head.x) - 1, int(head.y) - 4, Color("e4dcc8"))
	px(o, int(head.x) + 1, int(head.y) - 1, EYE)
	px(o, int(head.x) + 3, int(head.y), NOSE)
	if frame == 1:
		px(o, int(head.x) + 3, int(head.y) + 1, Color("3a1a1a")) # mouth open: "eenk!"
	if running:
		# the hay: green stems crosswise in its mouth, flowers at the ends
		var m := Vector2(head.x + 3.0, head.y + 1.0)
		line(o, m, m + Vector2(4, -4), Color("5a8a3a"))
		line(o, m, m + Vector2(5, 0), Color("6a9a44"))
		line(o, m, m + Vector2(3, 3), Color("5a8a3a"))
		px(o, int(m.x) + 4, int(m.y) - 5, Color("d870a8"))
		px(o, int(m.x) + 5, int(m.y) - 4, Color("d870a8"))
		px(o, int(m.x) + 6, int(m.y), Color("f0d040"))
		px(o, int(m.x) + 6, int(m.y) - 1, Color("f0d040"))
		px(o, int(m.x) + 4, int(m.y) + 3, Color("f4f0e8"))


## A yellow-bellied marmot: a heavy, grizzled ground squirrel the size of a
## house cat, with a yellow-buff belly, a pale patch across the muzzle and a
## short dark bushy tail. 0 sprawled flat on a boulder in the sun, 1 upright
## on its haunches, whistling, 2 and 3 loping for its burrow.
func _marmot(frame: int, o: Vector2i) -> void:
	var coat := Color("7c6448")
	var frost := Color("b8a684")
	var belly := Color("d0a44a")
	var dark := Color("4a3a2c")
	var tail_look := {"tail": "5a4230", "fringe": "7a5c40"}
	var head: Vector2
	match frame:
		0:
			tail(o, Vector2(9, FOOT - 3), Vector2(6, FOOT - 3), Vector2(3, FOOT - 4), 1.7, tail_look)
			blob(o, 18.5, FOOT - 4.6, 10.5, 4.6, coat)
			blob(o, 19.0, FOOT - 1.4, 8.0, 1.4, belly)
			head = Vector2(30.5, FOOT - 4.4)
			for x in [31, 32, 33]:
				px(o, x, FOOT, dark) # a forepaw out in front
			for x in [8, 9, 10]:
				px(o, x, FOOT, dark)
		1:
			tail(o, Vector2(13, FOOT - 2), Vector2(9, FOOT - 2), Vector2(6, FOOT - 3), 1.7, tail_look)
			blob(o, 18.0, FOOT - 5.4, 7.2, 5.6, coat)
			blob(o, 20.0, FOOT - 12.5, 5.4, 7.0, coat)
			blob(o, 22.4, FOOT - 10.0, 2.8, 6.4, belly)
			head = Vector2(21.6, FOOT - 20.5)
			blob(o, 24.0, FOOT - 12.5, 1.3, 1.8, dark) # the forepaws at its chest
			for x in range(18, 25):
				px(o, x, FOOT, dark)
		_:
			var up := 1.0 if frame == 3 else 0.0
			tail(o, Vector2(9, FOOT - 9 - up), Vector2(5, FOOT - 10 - up), Vector2(3, FOOT - 12 - up), 1.7, tail_look)
			var spread := 0 if frame == 3 else 3
			leg(o, 11 - spread, FOOT - 6, FOOT, 2, dark)
			leg(o, 25 + spread, FOOT - 6, FOOT, 2, dark)
			blob(o, 18.5, FOOT - 7.5 - up, 9.6, 5.0, coat)
			blob(o, 19.0, FOOT - 4.4 - up, 7.0, 1.6, belly)
			leg(o, 13 - spread / 2, FOOT - 5, FOOT, 2, dark.lightened(0.1))
			leg(o, 23 + spread / 2, FOOT - 5, FOOT, 2, dark.lightened(0.1))
			head = Vector2(29.5, FOOT - 9.5 - up)
	blob(o, head.x, head.y, 3.8, 3.3, coat.darkened(0.12))
	blob(o, head.x - 2.2, head.y - 2.6, 1.2, 1.2, coat.darkened(0.2)) # a small round ear
	blob(o, head.x + 2.6, head.y + 0.9, 1.7, 1.3, Color("d8ccb0")) # the pale muzzle
	blob(o, head.x - 1.6, head.y + 2.6, 1.8, 1.2, Color("c0a070")) # buff on the side of the neck
	# frosting: the pale tips of the long hairs over the back
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 + frame
	for i in 34:
		var p := Vector2(rng.randf_range(8, 28), rng.randf_range(FOOT - 20, FOOT - 3))
		var c := im.get_pixel(o.x + int(p.x), o.y + int(p.y))
		if c.is_equal_approx(coat) or c.is_equal_approx(coat.lightened(0.07)) or c.is_equal_approx(coat.lightened(0.18)):
			px(o, int(p.x), int(p.y), frost)
	outline(o)
	px(o, int(head.x) + 1, int(head.y) - 1, EYE)
	px(o, int(head.x) + 4, int(head.y), NOSE)
	if frame == 1:
		px(o, int(head.x) + 4, int(head.y) + 1, Color("3a1a1a")) # whistling


# ------------------------------------------------------------- peregrine falcon

## Seen from above as it flies (the overworld looks down on it): 0 gliding,
## wings swept, 1 wings up on the beat, 2 stooping with wings folded, 3 wings
## down on the beat; 4 perched, from the side.
func _falcon(frame: int, o: Vector2i) -> void:
	var back := Color("5a6878")
	var wing := Color("4c5868")
	var tips := Color("2a3038")
	var helmet := Color("22262e")
	var cy := 16.0
	match frame:
		0, 1, 3:
			var span: float = [14.0, 9.0, 0.0, 12.0][frame]
			var sweep: float = [9.0, 4.0, 0.0, 6.0][frame]
			for side in [-1.0, 1.0]:
				var tip := Vector2(21 - sweep, cy + side * span)
				poly(o, PackedVector2Array([Vector2(24, cy + side * 1), Vector2(22.5, cy + side * span * 0.55), tip, Vector2(tip.x - 1.5, tip.y - side * 1), Vector2(18, cy + side * span * 0.45), Vector2(17, cy + side * 1)]), wing)
				line(o, tip, tip.lerp(Vector2(22.5, cy + side * span * 0.55), 0.45), tips)
			poly(o, PackedVector2Array([Vector2(14, cy - 1.5), Vector2(6, cy - 3.0), Vector2(6, cy + 3.0), Vector2(14, cy + 1.5)]), back.darkened(0.1))
			blob(o, 19.5, cy, 6.5, 2.6, back)
			blob(o, 26.5, cy, 2.6, 2.3, helmet)
			outline(o)
			px(o, 29, int(cy), Color("e8c040"))
			px(o, 27, int(cy) - 1, Color("e8c040"))
			for x in [8, 10, 12]:
				px(o, x, int(cy), tips) # bars on the tail
		2:
			# a teardrop: wings folded tight along the body
			poly(o, PackedVector2Array([Vector2(25, cy - 1.5), Vector2(11, cy - 4), Vector2(8, cy - 3), Vector2(23, cy + 0.5)]), wing)
			poly(o, PackedVector2Array([Vector2(25, cy + 1.5), Vector2(11, cy + 4), Vector2(8, cy + 3), Vector2(23, cy - 0.5)]), wing.darkened(0.1))
			poly(o, PackedVector2Array([Vector2(13, cy - 1), Vector2(7, cy - 1.5), Vector2(7, cy + 1.5), Vector2(13, cy + 1)]), back.darkened(0.15))
			blob(o, 19.0, cy, 7.0, 2.3, back)
			blob(o, 27.0, cy, 2.4, 2.1, helmet)
			outline(o)
			px(o, 29, int(cy), Color("e8c040"))
		4:
			# perched upright: slate back, pale barred breast, dark helmet
			# and the black "mustache" under the eye
			poly(o, PackedVector2Array([Vector2(17, 22), Vector2(15, FOOT), Vector2(19, FOOT), Vector2(21, 22)]), back.darkened(0.2))
			blob(o, 19.0, 21.0, 5.0, 7.5, back)
			blob(o, 21.0, 22.0, 3.0, 6.0, Color("e8e2d4"))
			blob(o, 20.0, 12.0, 3.6, 3.4, helmet)
			blob(o, 21.6, 13.4, 1.6, 1.6, Color("f0ece4"))
			outline(o)
			for y in range(18, 28, 2):
				px(o, 21, y, Color("8a8a90"))
				px(o, 22, y + 1, Color("8a8a90"))
			px(o, 21, 11, Color("e8c040"))
			px(o, 22, 11, EYE)
			px(o, 21, 13, helmet)
			px(o, 21, 14, helmet)
			px(o, 24, 12, Color("e8c040"))
			px(o, 24, 13, Color("2a2a2a"))
			px(o, 19, FOOT, Color("e8c040"))
			px(o, 21, FOOT, Color("e8c040"))


# ------------------------------------------------------------- great gray owl

## 0 sitting in the grass, its great round face to you; 1 the face turned to
## listen; 2 wings up and 3 wings down, from above as it glides low; 4 the
## plunge, wings up and talons down into the grass.
func _owl(frame: int, o: Vector2i) -> void:
	var gray := Color("8a8a86")
	var dark := Color("5e5e5a")
	var disk := Color("b4b4ae")
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + frame
	match frame:
		0, 1, 4:
			if frame == 4:
				for side in [-1.0, 1.0]:
					poly(o, PackedVector2Array([Vector2(20 + side * 3, 14), Vector2(20 + side * 17, 4), Vector2(20 + side * 18, 9), Vector2(20 + side * 13, 18), Vector2(20 + side * 4, 22)]), gray)
			blob(o, 20.0, 22.0, 6.8, 8.0, gray)
			var face := Vector2(20.0 if frame != 1 else 21.0, 13.0 if frame != 4 else 15.0)
			blob(o, face.x, face.y, 6.6, 5.8, gray.darkened(0.05))
			blob(o, face.x, face.y + 0.4, 5.6, 4.8, disk)
			# streaks down the breast and mottling on the wings
			for i in 26:
				var p := Vector2(rng.randf_range(14, 26), rng.randf_range(19, 29))
				if im.get_pixel(o.x + int(p.x), o.y + int(p.y)).a > 0.5:
					px(o, int(p.x), int(p.y), dark if i % 3 else Color("c8c8c2"))
			if frame == 4:
				# talons reaching down into the grass
				line(o, Vector2(18, 28), Vector2(17, FOOT), Color("3a3430"))
				line(o, Vector2(22, 28), Vector2(23, FOOT), Color("3a3430"))
			outline(o)
			# rings round the face, little yellow eyes, the white "bow tie"
			for a in range(0, 360, 20):
				var r := Vector2(cos(deg_to_rad(a)) * 3.6, sin(deg_to_rad(a)) * 3.0)
				px(o, int(face.x + r.x), int(face.y + 0.4 + r.y), Color("8e8e88"))
			if frame == 1:
				px(o, int(face.x) + 1, int(face.y) - 1, Color("e8d040"))
				px(o, int(face.x) + 2, int(face.y) - 1, EYE)
				px(o, int(face.x) + 4, int(face.y) + 1, Color("e8d888"))
			else:
				for side in [-1, 1]:
					px(o, int(face.x) + side * 2, int(face.y) - 1, Color("e8d040"))
					px(o, int(face.x) + side * 2 + (0 if side < 0 else -1) + (1 if side < 0 else 0), int(face.y) - 1, Color("e8d040"))
					px(o, int(face.x) + side * 2, int(face.y), EYE)
				px(o, int(face.x), int(face.y) + 1, Color("e8d888"))
				px(o, int(face.x), int(face.y) + 2, Color("e8d888"))
			var tie := int(face.y) + 6
			for x in [-3, -2, 2, 3]:
				px(o, int(face.x) + x, tie, Color("f4f4f0"))
			px(o, int(face.x), tie, Color("1e1e1e"))
		2, 3:
			var span := 13.0 if frame == 2 else 11.0
			for side in [-1.0, 1.0]:
				poly(o, PackedVector2Array([Vector2(24, 16 + side * 1), Vector2(24, 16 + side * span * 0.7), Vector2(21, 16 + side * span),
					Vector2(16, 16 + side * span), Vector2(14, 16 + side * span * 0.6), Vector2(15, 16 + side * 1)]), gray)
				for f in 3:
					px(o, 16 + f * 2, int(16 + side * (span - 0.5)), dark) # fingered tips
			poly(o, PackedVector2Array([Vector2(14, 14), Vector2(8, 13), Vector2(8, 19), Vector2(14, 18)]), gray.darkened(0.1))
			blob(o, 19.0, 16.0, 6.0, 3.6, gray)
			blob(o, 26.0, 16.0, 3.8, 3.8, gray.darkened(0.05))
			for i in 24:
				var p := Vector2(rng.randf_range(10, 28), rng.randf_range(4, 28))
				if im.get_pixel(o.x + int(p.x), o.y + int(p.y)).a > 0.5:
					px(o, int(p.x), int(p.y), dark if i % 2 else Color("b0b0aa"))
			outline(o)


# ------------------------------------------------------------- bobcat

## 0 and 2 walking, 1 the legs passing, 3 crouched and stalking, 4 frozen,
## looking straight at you, 5 the pounce, 6 sitting.
func _bobcat(frame: int, o: Vector2i) -> void:
	var coat := Color("b08a5c")
	var legs := Color("94724c")
	var belly := Color("e6d8c0")
	var spot := Color("5a3e28")
	var head := Vector2(31.0, 15.0)
	var front := true
	match frame:
		0, 1, 2:
			# a padding walk: the legs swing in diagonal pairs (they used to
			# stand straight in every frame, so the cat slid along)
			var stride: int = [3, 0, -3][frame]
			_stout_leg(o, Vector2(10, 21), Vector2(10 - stride, FOOT), legs.darkened(0.2), legs.darkened(0.45))
			_stout_leg(o, Vector2(24, 21), Vector2(24 + stride, FOOT), legs.darkened(0.2), legs.darkened(0.45))
			_bob_tail(o, Vector2(8, 17 + (1 if frame == 1 else 0)))
			blob(o, 12.0, 19.5, 4.6, 4.4, coat)
			blob(o, 19.0, 20.0 + (0.5 if frame == 1 else 0.0), 8.0, 3.8, coat)
			blob(o, 25.5, 19.5, 4.0, 4.6, coat)
			blob(o, 19.0, 23.0, 6.0, 1.4, belly)
			_stout_leg(o, Vector2(12, 22), Vector2(12 + stride, FOOT), legs, legs.darkened(0.3))
			_stout_leg(o, Vector2(26, 22), Vector2(26 - stride, FOOT), legs, legs.darkened(0.3))
			head = Vector2(31.0, 15.0 + (1.0 if frame == 1 else 0.0))
		3:
			# low to the ground, shoulders up, head out, every step slow
			leg(o, 9, 24, FOOT, 2, legs.darkened(0.2))
			leg(o, 26, 23, FOOT, 2, legs.darkened(0.2))
			_bob_tail(o, Vector2(7, 22))
			blob(o, 11.0, 24.0, 4.6, 4.0, coat)
			blob(o, 18.5, 25.0, 8.0, 3.2, coat)
			blob(o, 25.0, 22.5, 4.0, 4.0, coat)
			blob(o, 18.5, 27.0, 6.0, 1.0, belly)
			leg(o, 13, 26, FOOT, 2, legs)
			leg(o, 28, 24, FOOT, 2, legs)
			head = Vector2(32.0, 21.0)
		4:
			leg(o, 10, 20, FOOT, 2, legs.darkened(0.2))
			leg(o, 25, 20, FOOT, 2, legs.darkened(0.2))
			_bob_tail(o, Vector2(8, 17))
			blob(o, 12.0, 19.5, 4.6, 4.4, coat)
			blob(o, 19.0, 20.0, 8.0, 3.8, coat)
			blob(o, 25.5, 19.5, 4.0, 4.6, coat)
			blob(o, 19.0, 23.0, 6.0, 1.4, belly)
			leg(o, 12, 21, FOOT, 2, legs)
			leg(o, 26, 21, FOOT, 2, legs)
			head = Vector2(30.0, 14.0)
			front = false
		5:
			# springing: stretched out in the air, forepaws reaching
			_bob_tail(o, Vector2(8, 22))
			line(o, Vector2(9, 24), Vector2(3, 28), legs.darkened(0.1))
			line(o, Vector2(10, 24), Vector2(4, 28), legs.darkened(0.1))
			blob(o, 12.0, 22.0, 4.6, 4.0, coat)
			blob(o, 19.0, 19.0, 8.0, 3.8, coat)
			blob(o, 25.0, 16.5, 4.0, 4.0, coat)
			blob(o, 19.0, 21.5, 6.0, 1.2, belly)
			line(o, Vector2(27, 19), Vector2(34, 21), legs)
			line(o, Vector2(27, 20), Vector2(34, 22), legs)
			head = Vector2(31.0, 13.0)
		6:
			# sitting up, tail round its feet
			_bob_tail(o, Vector2(13, 28))
			blob(o, 18.0, 25.0, 6.0, 5.0, coat)
			blob(o, 22.5, 19.0, 4.2, 6.0, coat)
			blob(o, 24.0, 21.0, 2.2, 4.0, belly)
			leg(o, 23, 22, FOOT, 2, legs)
			leg(o, 26, 22, FOOT, 2, legs.darkened(0.1))
			head = Vector2(25.5, 11.0)
	# spots along the flanks
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	for i in 26:
		var p := Vector2(rng.randf_range(7, 30), rng.randf_range(14, 28))
		var c := im.get_pixel(o.x + int(p.x), o.y + int(p.y))
		if c.a > 0.5 and (c.is_equal_approx(coat) or c.is_equal_approx(coat.lightened(0.07)) or c.is_equal_approx(coat.darkened(0.25))):
			px(o, int(p.x), int(p.y), spot)
	# the head: a round face with a ruff of cheek fur and tufted ears
	blob(o, head.x, head.y, 4.0, 3.6, coat)
	if front:
		blob(o, head.x - 1.6, head.y - 3.8, 1.4, 2.0, coat.darkened(0.1))
		blob(o, head.x + 0.8, head.y - 3.8, 1.3, 1.8, coat)
		blob(o, head.x + 3.0, head.y + 1.2, 2.0, 1.5, belly)
		blob(o, head.x - 2.2, head.y + 2.4, 1.6, 1.4, belly)
	else:
		blob(o, head.x - 2.6, head.y - 3.6, 1.4, 2.0, coat)
		blob(o, head.x + 2.6, head.y - 3.6, 1.4, 2.0, coat)
		blob(o, head.x, head.y + 1.6, 2.4, 1.6, belly)
		blob(o, head.x - 3.6, head.y + 2.0, 1.4, 1.6, belly)
		blob(o, head.x + 3.6, head.y + 2.0, 1.4, 1.6, belly)
	outline(o)
	# ear tufts, eyes and nose over the rim
	if front:
		px(o, int(head.x) - 2, int(head.y) - 6, OUTLINE)
		px(o, int(head.x) + 1, int(head.y) - 6, OUTLINE)
		px(o, int(head.x) + 1, int(head.y) - 1, Color("c8c040"))
		px(o, int(head.x) + 2, int(head.y) - 1, EYE)
		px(o, int(head.x) + 4, int(head.y), NOSE)
		px(o, int(head.x) - 1, int(head.y), spot)
	else:
		px(o, int(head.x) - 3, int(head.y) - 6, OUTLINE)
		px(o, int(head.x) + 3, int(head.y) - 6, OUTLINE)
		for side in [-1, 1]:
			px(o, int(head.x) + side * 2 - (1 if side > 0 else 0), int(head.y) - 1, Color("c8c040"))
		px(o, int(head.x) - 2, int(head.y) - 1, EYE)
		px(o, int(head.x) + 1, int(head.y) - 1, EYE)
		px(o, int(head.x), int(head.y) + 1, NOSE)
		px(o, int(head.x) - 1, int(head.y) + 1, NOSE)


## A bobcat's short tail, black on top at the tip, white under it.
func _bob_tail(o: Vector2i, at: Vector2) -> void:
	blob(o, at.x, at.y, 2.6, 1.6, Color("a07e54"))
	px(o, int(at.x) - 2, int(at.y) - 1, Color("1e1612"))
	px(o, int(at.x) - 1, int(at.y) - 1, Color("1e1612"))
	px(o, int(at.x) - 1, int(at.y) + 1, Color("f0ece0"))


# ------------------------------------------------------------- heard, not seen

## The Wildlife journal's pictures for the birds you only hear.
func _chickadee(o: Vector2i) -> void:
	poly(o, PackedVector2Array([Vector2(16, 22), Vector2(9, 26), Vector2(10, 28), Vector2(17, 25)]), Color("6e7074"))
	blob(o, 19.0, 23.0, 5.4, 4.0, Color("8a8c90"))
	blob(o, 20.5, 25.0, 3.6, 2.4, Color("e4e0d4"))
	blob(o, 23.0, 18.0, 3.4, 3.2, Color("1c1c20"))
	blob(o, 23.6, 18.6, 2.0, 1.4, Color("f2f0ea"))
	blob(o, 17.5, 22.5, 3.4, 2.0, Color("6a6c70"))
	outline(o)
	px(o, 22, 16, Color("f2f0ea")) # the white eyebrow
	px(o, 23, 16, Color("f2f0ea"))
	px(o, 24, 17, EYE)
	px(o, 27, 18, Color("2a2a2a"))
	for y in range(27, FOOT + 1):
		px(o, 18, y, Color("3a3030"))
		px(o, 21, y, Color("3a3030"))


func _horned_owl(o: Vector2i) -> void:
	var brown := Color("7a5e40")
	blob(o, 20.0, 21.0, 6.4, 8.6, brown)
	blob(o, 20.0, 23.0, 4.2, 6.0, Color("b89a70"))
	blob(o, 20.0, 12.0, 5.6, 4.6, brown)
	blob(o, 20.0, 12.6, 4.2, 3.4, Color("c88a4a"))
	blob(o, 16.4, 7.0, 1.2, 2.2, brown) # the "horns", tufts of feathers
	blob(o, 23.6, 7.0, 1.2, 2.2, brown)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 30:
		var p := Vector2(rng.randf_range(14, 26), rng.randf_range(18, 29))
		if im.get_pixel(o.x + int(p.x), o.y + int(p.y)).a > 0.5:
			px(o, int(p.x), int(p.y), Color("4a3826"))
	outline(o)
	for side in [-1, 1]:
		px(o, 20 + side * 2, 12, Color("f0b030"))
		px(o, 20 + side * 2 - (1 if side > 0 else 0) + (1 if side < 0 else 0), 12, Color("f0b030"))
		px(o, 20 + side * 2, 12, EYE)
	px(o, 20, 14, Color("3a3430"))
	for x in range(17, 24):
		px(o, x, 17, Color("f0ece0")) # the white throat


## A western fence lizard, side on, low to the rock: 0 basking, 1 doing a
## push-up (front legs straight, blue belly showing), 2 and 3 scurrying.
func _lizard(frame: int, o: Vector2i) -> void:
	var back := Color("6a6250")
	var scales := Color("4a4436")
	var belly := Color("3a6aa8")
	var up := 3.0 if frame == 1 else 0.0
	var y := float(FOOT) - 2.0
	# the long tapering tail, then the body and head
	for i in 14:
		var t := i / 13.0
		blob(o, 15.0 - i * 1.0, y + t * 0.6, 1.8 * (1.0 - t) + 0.5, 1.5 * (1.0 - t) + 0.5, back)
	blob(o, 21.0, y - up * 0.4, 6.0, 2.4, back)
	blob(o, 28.0, y - 1.0 - up, 3.0, 2.0, back.lightened(0.05))
	if frame == 1:
		blob(o, 22.0, y + 0.6, 4.0, 1.0, belly)
	var step := 1 if frame == 3 else 0
	for x: int in [17 + step, 24 - step]:
		leg(o, x, int(y), FOOT, 1, back.darkened(0.2))
	if frame == 1:
		leg(o, 25, int(y - up), FOOT, 1, back.darkened(0.2))
	outline(o)
	for x in range(16, 26, 3):
		px(o, x, int(y - up * 0.4) - 1, scales)
	px(o, 29, int(y - 2.0 - up), EYE)


## A coyote: lean and long-legged, grizzled gray-buff with rusty legs, ears
## and muzzle, a pale throat and belly, big pointed ears, a narrow muzzle and
## a bushy black-tipped tail carried low. 0 and 2 trotting, 1 the legs
## passing, 3 stopped with its head cocked down, listening for a vole, 4 the
## mousing pounce (up and over, nose and forepaws coming down together),
## 5 looking at you, 6 sitting, muzzle up, howling.
func _coyote(frame: int, o: Vector2i) -> void:
	var coat := Color("9c8a70")
	var rust := Color("a87a4e")
	var pale := Color("e0d6c0")
	var dark := Color("4a4038")
	var tail_look := {"tail": "8c7a62", "fringe": "a89678"}
	var head := Vector2(30.0, 11.5)
	var nose := Vector2(6.5, 2.0) # from the head to the tip of the muzzle
	var front := false
	match frame:
		0, 1, 2, 3, 5:
			var stride: int = [3, 0, -3, 0, 0][mini(frame, 4)] if frame != 5 else 0
			tail(o, Vector2(9, 17), Vector2(6, 21), Vector2(4, 25), 1.9, tail_look)
			blob(o, 4.0, 25.5, 1.5, 1.6, Color("241e1a"))
			# a trot: the legs swing in diagonal pairs
			_slim_leg(o, Vector2(11, 19), Vector2(11 + stride * 1.3, FOOT), rust.darkened(0.25))
			_slim_leg(o, Vector2(24, 19), Vector2(24 - stride * 1.3, FOOT - (4 if frame == 3 else 0)), rust.darkened(0.25))
			blob(o, 12.0, 17.0, 4.2, 4.0, coat)
			blob(o, 18.0, 17.2, 8.0, 3.4, coat)
			blob(o, 24.0, 17.0, 4.4, 4.4, coat)
			blob(o, 18.0, 15.0, 7.0, 1.5, coat.darkened(0.14))
			blob(o, 18.5, 20.0, 6.0, 1.3, pale)
			_slim_leg(o, Vector2(13, 20), Vector2(13 - stride * 1.3, FOOT), rust)
			_slim_leg(o, Vector2(26, 20), Vector2(26 + stride * 1.3, FOOT), rust)
			if frame == 3:
				head = Vector2(31.0, 17.0)
				nose = Vector2(5.0, 4.5)
			elif frame == 5:
				head = Vector2(29.0, 10.5)
				front = true
			elif frame == 1:
				head.y += 1.0
			# the neck
			for i in 4:
				var t := i / 3.0
				blob(o, lerpf(26.0, head.x - 1.5, t), lerpf(15.0, head.y + 1.5, t), 2.6, 2.6, coat)
			blob(o, lerpf(26.0, head.x - 1.0, 0.6) + 1.0, lerpf(15.0, head.y + 1.5, 0.6) + 1.6, 1.6, 1.6, pale)
		4:
			# the pounce: arched over, hind legs trailing, forepaws and nose
			# stabbing down together into the grass
			tail(o, Vector2(8, 11), Vector2(4, 9), Vector2(2, 6), 1.8, tail_look)
			blob(o, 2.0, 5.5, 1.4, 1.5, Color("241e1a"))
			line(o, Vector2(9, 14), Vector2(5, 21), rust.darkened(0.2))
			line(o, Vector2(10, 14), Vector2(6, 21), rust.darkened(0.2))
			line(o, Vector2(11, 14), Vector2(8, 22), rust)
			line(o, Vector2(12, 14), Vector2(9, 22), rust)
			blob(o, 11.5, 12.5, 4.2, 3.8, coat)
			blob(o, 18.0, 9.5, 7.6, 3.4, coat)
			blob(o, 24.5, 11.5, 4.2, 4.0, coat)
			blob(o, 18.0, 12.0, 5.4, 1.2, pale)
			line(o, Vector2(26, 14), Vector2(31, 25), rust.darkened(0.2))
			line(o, Vector2(27, 14), Vector2(32, 25), rust)
			line(o, Vector2(28, 14), Vector2(33, 25), rust)
			for i in 3:
				blob(o, 26.5 + i * 1.6, 13.5 + i * 1.6, 2.5, 2.5, coat)
			head = Vector2(31.5, 18.5)
			nose = Vector2(3.5, 6.0)
		6:
			tail(o, Vector2(13, 27), Vector2(10, 28), Vector2(8, 28), 1.8, tail_look)
			blob(o, 7.5, 28.0, 1.4, 1.4, Color("241e1a"))
			blob(o, 16.5, 25.0, 5.2, 4.8, coat)
			blob(o, 20.0, 19.0, 4.2, 6.6, coat)
			blob(o, 22.0, 20.0, 2.0, 5.0, pale)
			leg(o, 21, 22, FOOT, 2, rust.darkened(0.15))
			leg(o, 23, 22, FOOT, 2, rust)
			for x in range(13, 19):
				px(o, x, FOOT, rust.darkened(0.2))
			for i in 3:
				blob(o, 21.0 + i * 0.8, 13.5 - i * 1.5, 2.6, 2.6, coat)
			head = Vector2(23.5, 8.5)
			nose = Vector2(4.5, -5.0)
	# grizzle: the black tips of the guard hairs along the back
	var rng := RandomNumberGenerator.new()
	rng.seed = 61 + frame
	for i in 30:
		var p := Vector2(rng.randf_range(8, 28), rng.randf_range(7, 18))
		var c := im.get_pixel(o.x + int(p.x), o.y + int(p.y))
		if c.is_equal_approx(coat.lightened(0.18)) or c.is_equal_approx(coat.lightened(0.07)):
			px(o, int(p.x), int(p.y), dark if i % 3 else coat.lightened(0.25))
	if front:
		# face on: a wedge of a face, an ear out to each side
		poly(o, PackedVector2Array([head + Vector2(-4.5, -1), head + Vector2(-4.0, -7), head + Vector2(-1.0, -3)]), rust)
		poly(o, PackedVector2Array([head + Vector2(4.5, -1), head + Vector2(4.0, -7), head + Vector2(1.0, -3)]), rust)
		blob(o, head.x, head.y, 3.8, 3.2, coat)
		blob(o, head.x, head.y + 2.6, 1.8, 2.2, rust.lightened(0.1))
		blob(o, head.x - 2.6, head.y + 2.0, 1.4, 1.4, pale)
		blob(o, head.x + 2.6, head.y + 2.0, 1.4, 1.4, pale)
	else:
		var tip := head + nose
		var across := Vector2(-nose.y, nose.x).normalized()
		# the ears first, tall and pointed, then the head and the long muzzle
		var up := -across if across.y > 0.0 else across
		poly(o, PackedVector2Array([head - nose.normalized() * 2.5 + up * 1.0, head - nose.normalized() * 2.0 + up * 7.0, head + up * 2.0]), rust.darkened(0.2))
		poly(o, PackedVector2Array([head - nose.normalized() * 0.5 + up * 1.5, head + nose.normalized() * 0.5 + up * 7.5, head + nose.normalized() * 2.0 + up * 2.0]), rust)
		blob(o, head.x, head.y, 3.4, 3.0, coat)
		poly(o, PackedVector2Array([head + across * 2.0 + nose * 0.2, tip + across * 1.0, tip - across * 0.8, head - across * 1.6 + nose * 0.2]), rust.lightened(0.08))
	outline(o)
	if front:
		px(o, int(head.x) - 2, int(head.y) - 1, Color("c8a040"))
		px(o, int(head.x) + 1, int(head.y) - 1, Color("c8a040"))
		px(o, int(head.x) - 1, int(head.y) + 4, NOSE)
		px(o, int(head.x), int(head.y) + 4, NOSE)
	else:
		var tip := head + nose
		px(o, int(head.x + nose.normalized().x * 1.5), int(head.y + nose.normalized().y * 1.5 - 1.0), EYE)
		px(o, int(tip.x), int(tip.y), NOSE)
		if frame == 6:
			px(o, int(tip.x) - 1, int(tip.y) + 2, Color("3a1a1a")) # mouth open to the sky


## A coyote's leg: slim, two pixels wide, from [param top] to its paw.
func _slim_leg(o: Vector2i, top: Vector2, foot: Vector2, color: Color) -> void:
	var n := int(foot.y - top.y)
	for i in n + 1:
		var p := top.lerp(foot, float(i) / maxi(n, 1))
		px(o, int(p.x), int(p.y), color.lightened(0.08))
		px(o, int(p.x) + 1, int(p.y), color)
	px(o, int(foot.x), int(foot.y), color.darkened(0.3))
	px(o, int(foot.x) + 1, int(foot.y), color.darkened(0.3))
	px(o, int(foot.x) + 2, int(foot.y), color.darkened(0.3))


## A frog or a toad, crouched, side on, for the Wildlife journal: a Sierran
## treefrog with its black eye mask, or a Yosemite toad, warty and blotched.
func _frog(o: Vector2i, look: Dictionary) -> void:
	var skin := Color(look.skin)
	var toad: bool = look.get("toad", false)
	# the folded hind leg, the body, the head, the front leg
	blob(o, 15.0, 26.0, 5.0, 3.2, skin.darkened(0.12))
	blob(o, 20.0, 23.0, 8.0 if toad else 7.0, 5.4 if toad else 4.6, skin)
	blob(o, 21.0, 26.0, 6.0, 2.0, Color(look.belly))
	blob(o, 27.0, 20.0, 4.0, 3.2, skin.lightened(0.04))
	blob(o, 26.0, 17.0, 1.8, 1.6, skin.lightened(0.1)) # the eye bump
	leg(o, 25, 25, FOOT, 2, skin.darkened(0.15))
	poly(o, PackedVector2Array([Vector2(10, 28), Vector2(19, 29), Vector2(12, FOOT)]), skin.darkened(0.2)) # the long foot
	if look.has("blotch"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 41
		for i in 9:
			blob(o, rng.randf_range(14, 25), rng.randf_range(19, 24), 1.2, 1.0, Color(look.blotch))
	if toad:
		blob(o, 24.0, 18.6, 1.6, 1.0, skin.lightened(0.2)) # the parotoid gland
	outline(o)
	if look.has("mask"):
		for x in range(22, 31):
			px(o, x, 18, Color(look.mask)) # the dark stripe through the eye
	px(o, 26, 16, EYE)
	px(o, 27, 16, Color("e8c060") if toad else Color("c8a040"))


## A fish from the side, for the Wildlife journal: a rainbow trout with its
## rosy stripe and black spots, or a sucker with its soft, downturned mouth.
func _fish(o: Vector2i, look: Dictionary) -> void:
	var cy := 18.0
	# the tail fin, and the fins on the back and belly
	poly(o, PackedVector2Array([Vector2(8, cy), Vector2(2, cy - 5), Vector2(4, cy), Vector2(2, cy + 5)]), Color(look.back))
	poly(o, PackedVector2Array([Vector2(17, cy - 3), Vector2(20, cy - 7), Vector2(23, cy - 3)]), Color(look.back))
	poly(o, PackedVector2Array([Vector2(13, cy + 2), Vector2(15, cy + 6), Vector2(18, cy + 2)]), Color(look.side))
	blob(o, 19.0, cy, 13.0, 4.2, Color(look.side))
	blob(o, 19.0, cy - 1.8, 12.0, 2.0, Color(look.back))
	blob(o, 20.0, cy + 2.2, 10.0, 1.6, Color(look.belly))
	outline(o)
	if look.has("stripe"):
		line(o, Vector2(9, cy), Vector2(29, cy + 0.5), Color(look.stripe))
	if look.get("spots", false):
		for p: Vector2i in [Vector2i(5, 15), Vector2i(10, 16), Vector2i(14, 15), Vector2i(18, 15), Vector2i(22, 16), Vector2i(12, 20), Vector2i(3, 18), Vector2i(26, 15)]:
			px(o, p.x, p.y, Color("1e1a16"))
	px(o, 28, int(cy) - 1, EYE)
	if look.get("sucker", false):
		px(o, 31, int(cy) + 2, Color("c8a888"))
		px(o, 30, int(cy) + 3, Color("c8a888"))


# ------------------------------------------------------------- gray fox, bighorn, porcupine

## A gray fox: small and short-legged next to a coyote, grizzled silver-gray
## on the back, rusty orange down the neck, the sides and the legs, a white
## throat and cheeks, a black streak from the eye to the muzzle, and a long
## bushy tail with a black stripe along its top and a black tip. 0 and 2
## trotting, 1 the legs passing, 3 nose down in the leaf litter, 4 looking
## at you, 5 sitting.
func _fox(frame: int, o: Vector2i) -> void:
	var coat := Color("8e9094")
	var rust := Color("b8703a")
	var pale := Color("f0ece4")
	var dark := Color("2a2626")
	var tail_look := {"tail": "8a8a8e", "fringe": "b0703e"}
	var head := Vector2(29.0, 15.0)
	var nose := Vector2(5.5, 1.5)
	var front := false
	match frame:
		0, 1, 2, 3, 4:
			var stride: int = [3, 0, -3, 0, 0][frame]
			tail(o, Vector2(10, 19), Vector2(5, 20), Vector2(1, 22), 2.3, tail_look)
			# the black stripe down the top of the tail and its black tip
			line(o, Vector2(9, 17), Vector2(3, 19), dark)
			blob(o, 1.5, 22.0, 1.6, 1.6, dark)
			_slim_leg(o, Vector2(12, 22), Vector2(12 + stride, FOOT), rust.darkened(0.3))
			_slim_leg(o, Vector2(23, 22), Vector2(23 - stride, FOOT), rust.darkened(0.3))
			blob(o, 13.0, 20.0, 4.0, 3.6, coat)
			blob(o, 18.0, 20.0, 6.6, 3.0, coat)
			blob(o, 23.0, 19.6, 4.0, 3.8, coat)
			blob(o, 18.0, 22.2, 6.2, 1.2, rust)
			blob(o, 19.0, 23.0, 4.0, 0.9, pale)
			_slim_leg(o, Vector2(14, 23), Vector2(14 - stride, FOOT), rust.darkened(0.1))
			_slim_leg(o, Vector2(25, 23), Vector2(25 + stride, FOOT), rust.darkened(0.1))
			if frame == 3:
				head = Vector2(30.0, 22.0)
				nose = Vector2(4.0, 4.5)
			elif frame == 4:
				head = Vector2(28.0, 14.0)
				front = true
			elif frame == 1:
				head.y += 1.0
			for i in 3:
				var t := i / 2.0
				blob(o, lerpf(24.5, head.x - 1.5, t), lerpf(18.0, head.y + 1.0, t), 2.6, 2.6, rust if i > 0 else coat)
		5:
			tail(o, Vector2(14, 28), Vector2(9, 29), Vector2(4, 28), 2.2, tail_look)
			line(o, Vector2(13, 27), Vector2(6, 27), dark)
			blob(o, 3.5, 28.0, 1.6, 1.4, dark)
			blob(o, 17.0, 25.5, 5.0, 4.4, coat)
			blob(o, 20.5, 20.0, 3.8, 5.6, coat)
			blob(o, 22.0, 21.0, 1.8, 4.2, pale)
			blob(o, 19.0, 26.0, 3.0, 2.6, rust)
			leg(o, 21, 23, FOOT, 2, rust.darkened(0.1))
			leg(o, 23, 23, FOOT, 2, rust)
			head = Vector2(23.0, 12.5)
	# grizzle: the black-and-white banded guard hairs along the back
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 + frame
	for i in 26:
		var p := Vector2(rng.randf_range(9, 27), rng.randf_range(14, 22))
		var c := im.get_pixel(o.x + int(p.x), o.y + int(p.y))
		if c.is_equal_approx(coat.lightened(0.18)) or c.is_equal_approx(coat.lightened(0.07)) or c.is_equal_approx(coat):
			px(o, int(p.x), int(p.y), dark if i % 2 else coat.lightened(0.3))
	if front:
		poly(o, PackedVector2Array([head + Vector2(-4.0, -1), head + Vector2(-4.0, -6), head + Vector2(-1.0, -3)]), coat.darkened(0.1))
		poly(o, PackedVector2Array([head + Vector2(4.0, -1), head + Vector2(4.0, -6), head + Vector2(1.0, -3)]), coat)
		blob(o, head.x, head.y, 3.6, 3.0, coat)
		blob(o, head.x - 2.6, head.y + 1.8, 1.4, 1.4, pale)
		blob(o, head.x + 2.6, head.y + 1.8, 1.4, 1.4, pale)
		blob(o, head.x, head.y + 2.4, 1.6, 1.8, pale)
	else:
		var tip := head + nose
		var across := Vector2(-nose.y, nose.x).normalized()
		var up := -across if across.y > 0.0 else across
		poly(o, PackedVector2Array([head - nose.normalized() * 2.0 + up * 1.0, head - nose.normalized() * 1.5 + up * 6.0, head + up * 2.0]), coat.darkened(0.15))
		poly(o, PackedVector2Array([head - nose.normalized() * 0.5 + up * 1.5, head + nose.normalized() * 0.5 + up * 6.5, head + nose.normalized() * 2.0 + up * 2.0]), coat)
		blob(o, head.x, head.y, 3.2, 2.8, coat)
		poly(o, PackedVector2Array([head + across * 1.8 + nose * 0.2, tip + across * 0.8, tip - across * 0.7, head - across * 1.6 + nose * 0.2]), coat.lightened(0.05))
		# the white cheek and throat
		blob(o, head.x + nose.x * 0.3, head.y + 2.0, 2.0, 1.2, pale)
	outline(o)
	if front:
		px(o, int(head.x) - 2, int(head.y) - 1, EYE)
		px(o, int(head.x) + 1, int(head.y) - 1, EYE)
		px(o, int(head.x) - 2, int(head.y), dark)
		px(o, int(head.x) + 2, int(head.y), dark)
		px(o, int(head.x) - 1, int(head.y) + 3, NOSE)
		px(o, int(head.x), int(head.y) + 3, NOSE)
	else:
		var tip := head + nose
		var eye := Vector2(head.x + nose.normalized().x * 1.5, head.y + nose.normalized().y * 1.5 - 1.0)
		px(o, int(eye.x), int(eye.y), EYE)
		# the black streak from the eye down the muzzle
		line(o, eye + Vector2(1, 1), eye.lerp(tip, 0.6) + Vector2(0, 1), dark)
		px(o, int(tip.x), int(tip.y), NOSE)


## A Sierra Nevada bighorn ram: stocky and brown-gray, a big white rump
## patch, a white muzzle and belly, the backs of the legs white, and heavy
## horns curling back, down and round past the eye. 0 and 2 walking, 1 the
## legs passing, 3 grazing, head down, 4 looking at you, 5 springing up the
## rocks.
func _bighorn(frame: int, o: Vector2i) -> void:
	var coat := Color("6e5c48")
	var pale := Color("ece6da")
	var horn := Color("cfc09a")
	var hoof := Color("2a2420")
	var head := Vector2(30.0, 10.0)
	var down := false
	var front := false
	match frame:
		0, 1, 2, 3, 4:
			var stride: int = [2, 0, -2, 0, 0][frame]
			# the far legs, the body, then the near legs
			_stout_leg(o, Vector2(9, 19), Vector2(9 + stride, FOOT), coat.darkened(0.3), hoof)
			_stout_leg(o, Vector2(24, 19), Vector2(24 - stride, FOOT), coat.darkened(0.3), hoof)
			blob(o, 11.0, 16.0, 5.0, 5.0, coat)
			blob(o, 17.5, 16.5, 8.0, 4.6, coat)
			blob(o, 24.0, 15.5, 5.0, 5.4, coat)
			blob(o, 17.5, 20.0, 6.4, 1.5, pale) # the white belly
			blob(o, 7.5, 15.0, 2.4, 3.6, pale) # the rump patch
			blob(o, 6.5, 13.0, 1.2, 1.4, coat.darkened(0.35)) # the short dark tail
			_stout_leg(o, Vector2(11, 20), Vector2(11 - stride, FOOT), coat.darkened(0.1), hoof)
			_stout_leg(o, Vector2(26, 20), Vector2(26 + stride, FOOT), coat.darkened(0.1), hoof)
			if frame == 3:
				head = Vector2(32.0, 21.0)
				down = true
			elif frame == 4:
				head = Vector2(28.0, 9.0)
				front = true
			elif frame == 1:
				head.y += 1.0
			# a thick neck
			for i in 3:
				var t := i / 2.0
				blob(o, lerpf(25.5, head.x - 1.0, t), lerpf(13.0, head.y + 1.5, t), 3.4, 3.4, coat)
		5:
			# springing up a ledge: hind legs pushing off, forelegs tucked
			_stout_leg(o, Vector2(9, 18), Vector2(5, FOOT - 1), coat.darkened(0.3), hoof)
			blob(o, 12.0, 15.0, 5.0, 4.8, coat)
			blob(o, 18.5, 13.5, 8.0, 4.4, coat)
			blob(o, 25.0, 11.0, 5.0, 5.0, coat)
			blob(o, 18.5, 17.0, 6.0, 1.4, pale)
			blob(o, 8.5, 14.0, 2.4, 3.4, pale)
			_stout_leg(o, Vector2(11, 18), Vector2(6, FOOT), coat.darkened(0.1), hoof)
			_stout_leg(o, Vector2(26, 14), Vector2(31, 18), coat.darkened(0.1), hoof)
			_stout_leg(o, Vector2(24, 14), Vector2(29, 19), coat.darkened(0.3), hoof)
			head = Vector2(31.0, 6.0)
			for i in 2:
				blob(o, lerpf(27.0, head.x - 1.0, i), lerpf(9.0, head.y + 1.5, i), 3.2, 3.2, coat)
	# the face: a blocky head and a pale muzzle, then the horns over it
	if front:
		blob(o, head.x, head.y, 3.2, 3.6, coat)
		blob(o, head.x, head.y + 2.6, 2.0, 1.8, pale)
		# the horns, out from the crown and curling down past each ear
		for side in [-1.0, 1.0]:
			var center := head + Vector2(side * 3.6, -0.5)
			for i in 8:
				var a: float = -PI / 2.0 + side * i * 0.5
				var p := center + Vector2(cos(a), sin(a)) * (3.0 - i * 0.1)
				blob(o, p.x, p.y, 1.8 - i * 0.12, 1.8 - i * 0.12, horn if i < 6 else horn.darkened(0.15))
	else:
		var muzzle := Vector2(4.0, 1.0) if not down else Vector2(2.5, 3.5)
		blob(o, head.x + 1.0, head.y, 3.0, 2.7, coat)
		blob(o, head.x + 1.0 + muzzle.x, head.y + muzzle.y, 2.2, 1.9, pale)
		# the horn: from the crown back, down behind the jaw and forward
		# round under the eye, heavy at the base and tapering
		for i in 10:
			var p := _horn_point(head, down, i)
			blob(o, p.x, p.y, 1.7 - i * 0.09, 1.7 - i * 0.09, horn if i < 7 else horn.darkened(0.12))
		# the ear, inside the curl
		var ear := _horn_point(head, down, 0).lerp(_horn_point(head, down, 5), 0.5)
		blob(o, ear.x, ear.y, 1.0, 1.0, coat.darkened(0.1))
	outline(o)
	if front:
		px(o, int(head.x) - 2, int(head.y) - 1, EYE)
		px(o, int(head.x) + 1, int(head.y) - 1, EYE)
		px(o, int(head.x) - 1, int(head.y) + 3, NOSE)
		px(o, int(head.x), int(head.y) + 3, NOSE)
	else:
		px(o, int(head.x) + 2, int(head.y) - 1, EYE)
		var muzzle := Vector2(4.0, 1.0) if not down else Vector2(2.5, 3.5)
		px(o, int(head.x + muzzle.x) + 2, int(head.y + muzzle.y), NOSE)
		# rings on the horn
		for i in [2, 4, 6]:
			var p := _horn_point(head, down, i)
			px(o, int(p.x), int(p.y), horn.darkened(0.35))
			px(o, int(p.x) + 1, int(p.y), horn.darkened(0.35))


## A point [param i] (0 at the base, 9 at the tip) along a ram's horn, curling
## from the crown back, down behind the jaw and forward under the eye.
func _horn_point(head: Vector2, down: bool, i: int) -> Vector2:
	var center := head + (Vector2(-1.0, 0.5) if not down else Vector2(-0.5, 0.0))
	var a := -PI * 0.35 - i * 0.55
	var r := 4.6 - i * 0.12
	return center + Vector2(cos(a), sin(a)) * r


## A sturdy leg from [param top] to [param foot], three pixels wide at the
## top and two at the hoof, with a dark hoof.
func _stout_leg(o: Vector2i, top: Vector2, foot: Vector2, color: Color, hoof: Color) -> void:
	var n := int(maxf(absf(foot.y - top.y), absf(foot.x - top.x)))
	for i in n + 1:
		var t := float(i) / maxi(n, 1)
		var p := top.lerp(foot, t)
		px(o, int(p.x), int(p.y), color.lightened(0.08))
		px(o, int(p.x) + 1, int(p.y), color)
		if t < 0.45:
			px(o, int(p.x) + 2, int(p.y), color.darkened(0.08))
	px(o, int(foot.x), int(foot.y), hoof)
	px(o, int(foot.x) + 1, int(foot.y), hoof)


## A porcupine: a dark brown-black mound on short legs, a coat of long
## quills tipped pale yellow, a small blunt face and a thick spiked tail.
## 0 and 2 waddling, 1 between, 3 nibbling, head down, 4 looking at you,
## 5 quills up, back turned, tail lashing.
func _porcupine(frame: int, o: Vector2i) -> void:
	var fur := Color("3a3028")
	var quill := Color("d8c890")
	var face := Color("4a3c30")
	var cy := 22.0
	var head := Vector2(29.0, 24.0)
	var bristle := frame == 5
	var sway: int = [1, 0, -1, 0, 0, 0][frame]
	if frame == 3:
		head = Vector2(30.0, 27.0)
	elif frame == 4:
		head = Vector2(28.0, 22.0)
	# the legs, short and bowed, the body, the tail
	leg(o, 13 + sway, int(cy) + 3, FOOT, 2, fur.darkened(0.3))
	leg(o, 24 - sway, int(cy) + 3, FOOT, 2, fur.darkened(0.3))
	poly(o, PackedVector2Array([Vector2(9, cy + 2), Vector2(3, cy + 5 - (4 if bristle else 0)), Vector2(4, cy + 7 - (4 if bristle else 0)), Vector2(10, cy + 5)]), fur)
	var hump := 9.5 if bristle else 7.5
	blob(o, 18.0, cy, 10.0, hump, fur)
	blob(o, 18.5, cy + 4.0, 7.5, 2.4, fur.lightened(0.06))
	leg(o, 15 - sway, int(cy) + 4, FOOT, 2, fur.darkened(0.15))
	leg(o, 26 + sway, int(cy) + 4, FOOT, 2, fur.darkened(0.15))
	# the head
	blob(o, head.x, head.y, 3.4, 3.0, face)
	blob(o, head.x + 2.2, head.y + 0.6, 1.8, 1.6, face.lightened(0.1))
	outline(o)
	# the quills: pale-tipped spikes standing out over the back, longer and
	# straight up when it's alarmed
	var rng := RandomNumberGenerator.new()
	rng.seed = 23 + frame
	var count := 22 if bristle else 16
	for i in count:
		var a := lerpf(PI * 1.05, PI * 1.92, float(i) / (count - 1)) + rng.randf_range(-0.06, 0.06)
		var root := Vector2(18.0 + cos(a) * 8.0, cy + sin(a) * (hump - 1.5))
		var length := rng.randf_range(3.0, 4.5) * (1.4 if bristle else 1.0)
		var dir := Vector2(cos(a), sin(a)).rotated(-0.35 if not bristle else 0.0)
		var tip := root + dir * length
		line(o, root, tip, fur.lightened(0.15))
		px(o, int(tip.x), int(tip.y), quill)
	for i in 10:
		var p := Vector2(rng.randf_range(10, 26), rng.randf_range(cy - hump + 2, cy + 2))
		if im.get_pixel(o.x + int(p.x), o.y + int(p.y)).a > 0.5:
			px(o, int(p.x), int(p.y), quill.darkened(0.2))
	if frame == 4:
		px(o, int(head.x) - 1, int(head.y) - 1, EYE)
		px(o, int(head.x) + 2, int(head.y) - 1, EYE)
		px(o, int(head.x) + 1, int(head.y) + 1, NOSE)
	else:
		px(o, int(head.x) + 1, int(head.y) - 1, EYE)
		px(o, int(head.x) + 4, int(head.y) + 1, NOSE)
	if frame == 3:
		px(o, int(head.x) + 5, int(head.y) + 2, Color("6a8a3a")) # a green shoot
