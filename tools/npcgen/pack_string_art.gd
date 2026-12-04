extends SceneTree
## Paints the pack strings of the High Sierra Camps (scripts/world/mule_string.gd)
## into assets/sprites/pack_string.png, like the deer and bears: shaded, lit
## from the upper left, with the dark rim, at the 32px art's size.
##
##   godot --headless --path . -s res://tools/npcgen/pack_string_art.gd
##   godot --headless --path . --import
##
## All facing right (the game mirrors them going left). Rows 0-4 are pack
## mules, 48x44 a frame, one coat and load a row (MULES order): walking,
## the other step, legs passing, standing, and standing with an ear turned
## back and the head low (resting at the corral). Row 5 is the same five
## mules bare, at rest, one a frame. Row 6 is the packer's saddle horse with
## the packer up, 48x60 a frame, in the same five poses.
##
## What they're drawn from: a Yosemite string is five or so mules tied head
## to tail, led by a packer riding a saddle horse. The mules carry sawbuck
## pack saddles (wooden crossbucks over a pad, britching round the rump, a
## breast collar in front), the usual Sierra rig, with a load hung on each
## side down to the elbow: canvas pack bags (kyacks), wooden boxes, the
## camps' propane bottles slung lengthwise, the crew's duffels; a low top
## pack under a tarp over the spine, and a lash rope thrown in a diamond. A mule has long ears, a short upright (roached) mane, a
## heavier head than a horse, a horse's tail and small hard hooves; the
## packer wears a felt cowboy hat, a canvas jacket or work shirt, leather
## chaps and boots in the stirrups.
##
## Also paints the Tuolumne Meadows Stables (scripts/world/tuolumne_stables.gd)
## into assets/sprites/buildings/: a hay barn of weathered board and batten
## under a galvanized roof (stables_barn.png), a pole corral seen from the
## south, its back and sides (stables_corral_back.png) and its front rail with
## the gate (stables_corral_front.png), a long hitch rail (stables_hitch.png)
## and the next day's loads stacked by it (stables_loads.png).

const W := 48
const H := 44
const HORSE_H := 60
const OUT := "res://assets/sprites/pack_string.png"
const Polish := preload("res://tools/npcgen/sprite_polish.gd")
const OUTLINE := Color("1e1612")
const EYE := Color("0c0a08")
const NOSE := Color("1a1412")
const HOOF := Color("2a2220")
const ROPE := Color("d8cca8")
const LEATHER := Color("6a4426")
const LEATHER_DARK := Color("4a2e1a")
const PAD := Color("8a3a2a")
const CANVAS := Color("e2d8bc")
const WOOD := Color("8c6a44")
const STEEL := Color("b8bcc0")
const DUFFEL := Color("4a6a5a")
const DUFFEL_2 := Color("8a3a32")

## Each mule: its coat, mane, muzzle (a mule's mealy nose is paler), and load.
## (Rows 0-4 loaded; row 5 the same coats bare, one a frame, standing at rest
## in the corral with only a halter.)
const MULES := [
	{"coat": "6a4228", "mane": "2a1a12", "muzzle": "b8a080", "points": "2a1e18", "load": "kyacks"},
	{"coat": "9a5a30", "mane": "6a3a1e", "muzzle": "d0b088", "load": "panniers"},
	{"coat": "2e2622", "mane": "1a1412", "muzzle": "9a8a78", "load": "propane"},
	{"coat": "8a8078", "mane": "4a4440", "muzzle": "d0c8bc", "load": "kyacks"},
	{"coat": "5a3626", "mane": "1e1410", "muzzle": "b09a7a", "points": "221812", "load": "duffels"},
]
const HORSE := {"coat": "5a3020", "mane": "1e1410", "blaze": "ece6da"}
const PACKER := {"hat": "8a7458", "band": "3a2a1a", "skin": "c89068", "shirt": "6a7a8a",
	"jacket": "5a7a9a", "chaps": "7a5236", "jeans": "3a4a62", "boot": "3a2418", "bandana": "a83a2a"}

var im: Image


func _init() -> void:
	im = Image.create_empty(W * 5, H * (MULES.size() + 1) + HORSE_H, false, Image.FORMAT_RGBA8)
	for row in MULES.size():
		for frame in 5:
			_mule(MULES[row], frame, Vector2i(frame * W, row * H))
		_mule(MULES[row].merged({"load": "none"}, true), 4, Vector2i(row * W, MULES.size() * H))
	for frame in 5:
		_horse(frame, Vector2i(frame * W, H * (MULES.size() + 1)))
	Polish.polish(im, [OUTLINE], [EYE, NOSE])
	im.save_png(OUT)
	var preview := Image.create_empty(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8)
	preview.fill(Color("8a9a5e"))
	preview.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO)
	preview.resize(im.get_width() * 4, im.get_height() * 4, Image.INTERPOLATE_NEAREST)
	preview.save_png("res://docs/pack_string_preview.png")
	_stables()
	print("Pack string written to %s. Run godot --headless --path . --import next." % OUT)
	quit()


func px(o: Vector2i, x: int, y: int, color: Color, size := Vector2i(W, H)) -> void:
	if x >= 0 and y >= 0 and x < size.x and y < size.y:
		im.set_pixel(o.x + x, o.y + y, color)


func rect(o: Vector2i, x: int, y: int, w: int, h: int, color: Color, size := Vector2i(W, H)) -> void:
	for yy in h:
		for xx in w:
			px(o, x + xx, y + yy, color, size)


func blob(o: Vector2i, cx: float, cy: float, rx: float, ry: float, base: Color, size := Vector2i(W, H)) -> void:
	for y in range(floori(cy - ry), ceili(cy + ry) + 1):
		for x in range(floori(cx - rx), ceili(cx + rx) + 1):
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			if dx * dx + dy * dy > 1.0:
				continue
			var lit := -dx * 0.5 - dy * 0.85
			var shade := base
			if lit > 0.6:
				shade = base.lightened(0.16)
			elif lit < -0.55:
				shade = base.darkened(0.22)
			px(o, x, y, shade, size)


func line(o: Vector2i, a: Vector2, b: Vector2, color: Color, w := 1, size := Vector2i(W, H)) -> void:
	var n := maxi(int(a.distance_to(b) * 2.0), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		for j in w:
			px(o, int(p.x) + j, int(p.y), color, size)


## A sturdy leg, thicker at the forearm or gaskin, down to a small hoof.
func leg(o: Vector2i, top: Vector2, foot: Vector2, color: Color, size := Vector2i(W, H)) -> void:
	var knee := top.lerp(foot, 0.45)
	line(o, top, knee, color, 3, size)
	line(o, knee, foot, color, 2, size)
	px(o, int(foot.x), int(foot.y), HOOF, size)
	px(o, int(foot.x) + 1, int(foot.y), HOOF, size)
	px(o, int(foot.x) + 2, int(foot.y), HOOF, size)


func outline(o: Vector2i, size: Vector2i) -> void:
	var edge: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			if im.get_pixel(o.x + x, o.y + y).a > 0.5:
				continue
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n := Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < size.x and n.y < size.y and im.get_pixel(o.x + n.x, o.y + n.y).a > 0.5:
					edge.append(Vector2i(x, y))
					break
	for p in edge:
		im.set_pixel(o.x + p.x, o.y + p.y, OUTLINE)


## Leg spread for a frame: walking steps, passing, standing.
func _stride(frame: int) -> float:
	match frame:
		0:
			return 3.0
		1:
			return -3.0
	return 0.0


## The body of an equine (mule or horse) facing right, with its feet on
## [param foot]; returns where its back and head are, for tack and riders.
## [param legs_color] darkens the lower legs (a bay's black points).
func _body(o: Vector2i, coat: Color, mane: Color, muzzle: Color, frame: int, mule: bool, size: Vector2i, foot: int, points := Color(0, 0, 0, 0)) -> Dictionary:
	var legs := coat.darkened(0.1) if points.a == 0.0 else points
	var s := _stride(frame)
	var body := Vector2(21.0, foot - 17.0)
	# the far legs, darker, behind the body
	leg(o, Vector2(12, body.y + 3), Vector2(12 - s, foot), legs.darkened(0.25), size)
	leg(o, Vector2(29, body.y + 3), Vector2(29 + s, foot), legs.darkened(0.25), size)
	# the tail: a mule's is thin at the dock with a tuft below; a horse's full
	var tail_top := Vector2(body.x - 12.0, body.y - 3.0)
	var swish := 1.0 if frame == 1 else 0.0
	if mule:
		line(o, tail_top, Vector2(tail_top.x - 2.0, tail_top.y + 8.0), coat.darkened(0.2), 1, size)
		line(o, Vector2(tail_top.x - 2.0, tail_top.y + 8.0), Vector2(tail_top.x - 3.0 + swish, tail_top.y + 14.0), mane, 2, size)
	else:
		line(o, tail_top, Vector2(tail_top.x - 2.0, tail_top.y + 4.0), mane, 2, size)
		line(o, Vector2(tail_top.x - 2.0, tail_top.y + 4.0), Vector2(tail_top.x - 3.0 + swish, tail_top.y + 13.0), mane, 3, size)
	# barrel and quarters
	blob(o, body.x, body.y, 12.0, 6.4, coat, size)
	blob(o, body.x - 8.0, body.y - 1.0, 5.0, 5.6, coat, size)
	blob(o, body.x + 8.5, body.y - 0.5, 4.6, 5.8, coat, size)
	# a mule's pale belly
	if mule:
		rect(o, int(body.x) - 6, int(body.y) + 4, 12, 1, muzzle.lerp(coat, 0.5), size)
	# near legs
	leg(o, Vector2(14, body.y + 3), Vector2(14 + s, foot), legs, size)
	leg(o, Vector2(31, body.y + 3), Vector2(31 - s, foot), legs, size)
	# neck and head: a mule carries a thick neck out level, the poll barely
	# above the withers; lower still at rest
	var head := Vector2(41.0, foot - 22.0) if mule else Vector2(40.0, foot - 27.0)
	if frame == 4:
		head = Vector2(42.0, foot - 16.0)
	var neck_base := Vector2(body.x + 9.0, body.y - 2.0)
	for i in 9:
		var t := i / 8.0
		blob(o, lerpf(neck_base.x, head.x - 3.0, t), lerpf(neck_base.y, head.y + 1.5, t), 4.8 - t * 1.4, 4.6 - t * 1.2, coat, size)
	# the head: long, with a heavy jaw; a mule's muzzle mealy pale
	blob(o, head.x, head.y, 3.6, 3.0, coat, size)
	blob(o, head.x + 3.4, head.y + 1.8, 2.6, 2.3, coat, size)
	blob(o, head.x + 4.6, head.y + 2.6, 1.8, 1.7, muzzle, size)
	# the mane: roached short and upright on a mule, flowing on the horse
	for i in 8:
		var t := i / 7.0
		var at := Vector2(lerpf(neck_base.x - 1.0, head.x - 3.0, t), lerpf(neck_base.y - 4.0, head.y - 2.5, t))
		px(o, int(at.x), int(at.y), mane, size)
		if mule:
			px(o, int(at.x), int(at.y) - 1, mane, size)
		else:
			px(o, int(at.x) - 1, int(at.y) + 1, mane, size)
			px(o, int(at.x) - 1, int(at.y) + 2, mane.lightened(0.1), size)
	# ears: a mule's are long (one laid back at rest); a horse's short
	if mule:
		var back := frame == 4
		line(o, Vector2(head.x - 1.5, head.y - 2.0), Vector2(head.x - (8.0 if back else 3.0), head.y - (6.0 if back else 11.0)), coat.darkened(0.05), 2, size)
		line(o, Vector2(head.x - 0.5, head.y - 2.0), Vector2(head.x + 1.0, head.y - 11.0), coat.darkened(0.15), 2, size)
	else:
		line(o, Vector2(head.x - 1.0, head.y - 2.0), Vector2(head.x - 1.0, head.y - 4.0), coat, 2, size)
	return {"body": body, "head": head, "neck": neck_base}


func _face(o: Vector2i, head: Vector2, size: Vector2i, ring := Color(0, 0, 0, 0)) -> void:
	if ring.a > 0.0:
		# a mule's pale eye ring
		px(o, int(head.x) - 1, int(head.y) - 1, ring, size)
		px(o, int(head.x) + 1, int(head.y) - 1, ring, size)
		px(o, int(head.x), int(head.y) - 2, ring, size)
		px(o, int(head.x), int(head.y), ring, size)
	px(o, int(head.x), int(head.y) - 1, EYE, size)
	px(o, int(head.x) + 5, int(head.y) + 2, NOSE, size)


func _halter(o: Vector2i, head: Vector2, size: Vector2i, color: Color) -> void:
	# noseband and crownpiece
	line(o, Vector2(head.x + 2.0, head.y + 0.5), Vector2(head.x + 2.0, head.y + 3.5), color, 1, size)
	line(o, Vector2(head.x - 1.5, head.y - 1.5), Vector2(head.x - 1.5, head.y + 2.0), color, 1, size)


func _mule(look: Dictionary, frame: int, o: Vector2i) -> void:
	var size := Vector2i(W, H)
	var foot := H - 2
	var points := Color(look.points) if look.has("points") else Color(0, 0, 0, 0)
	var at := _body(o, Color(look.coat), Color(look.mane), Color(look.muzzle), frame, true, size, foot, points)
	var body: Vector2 = at.body
	var load := str(look.get("load", "none"))
	if load != "none":
		_pack(o, body, load, size)
	_halter(o, at.head, size, ROPE.darkened(0.15))
	outline(o, size)
	_face(o, at.head, size, Color(look.muzzle))


## A sawbuck pack saddle and its load, seen from the near side: the wooden
## crossbucks over the withers and the loins, britching round the rump and a
## breast collar, the side loads hanging on the barrel down to the elbow, a
## low tarp-covered top pack over the spine, all lashed with a diamond.
func _pack(o: Vector2i, body: Vector2, load: String, size: Vector2i) -> void:
	var bx := int(body.x)
	var by := int(body.y)
	# pad, britching, breast collar
	rect(o, bx - 11, by - 7, 22, 2, PAD, size)
	line(o, Vector2(body.x - 11.0, body.y - 4.0), Vector2(body.x - 16.0, body.y + 1.0), LEATHER, 1, size)
	line(o, Vector2(body.x - 16.0, body.y + 1.0), Vector2(body.x - 10.0, body.y + 4.0), LEATHER_DARK, 1, size)
	line(o, Vector2(body.x + 11.0, body.y - 4.0), Vector2(body.x + 15.0, body.y + 1.0), LEATHER, 1, size)
	# the side load: hanging from the bucks down the barrel to the elbow
	var top := by - 8
	var bottom := by + 4
	match load:
		"kyacks":
			# canvas pack bags, a darker tan than the tarp over them
			var bag := Color("b89a68")
			rect(o, bx - 10, top, 20, bottom - top, bag, size)
			rect(o, bx - 10, top, 1, bottom - top, bag.lightened(0.12), size)
			rect(o, bx + 9, top, 1, bottom - top, bag.darkened(0.25), size)
			rect(o, bx - 10, bottom - 1, 20, 1, bag.darkened(0.3), size)
			rect(o, bx - 6, top + 2, 12, 1, bag.darkened(0.2), size)
		"panniers":
			rect(o, bx - 10, top, 20, bottom - top, WOOD, size)
			rect(o, bx - 10, top, 20, 1, WOOD.lightened(0.2), size)
			rect(o, bx + 9, top, 1, bottom - top, WOOD.darkened(0.3), size)
			rect(o, bx - 10, top + 6, 20, 1, WOOD.darkened(0.2), size)
			rect(o, bx - 10, bottom - 1, 20, 1, WOOD.darkened(0.35), size)
		"propane":
			# a gas bottle slung lengthwise each side, in a canvas sling
			rect(o, bx - 10, top + 1, 20, 8, CANVAS.darkened(0.25), size)
			blob(o, body.x, by - 1.0, 9.0, 3.4, STEEL.lightened(0.15), size)
			rect(o, bx + 8, by - 3, 2, 4, Color("3a3a3a"), size)
			rect(o, bx - 10, by + 2, 20, 1, ROPE.darkened(0.3), size)
		"duffels":
			blob(o, body.x - 4.5, by - 2.0, 5.5, 5.0, DUFFEL, size)
			blob(o, body.x + 5.0, by - 1.5, 5.0, 4.6, DUFFEL_2, size)
	# the top pack, low and rounded under a tarp
	var tarp := CANVAS if load != "duffels" else Color("6a5a3a")
	blob(o, body.x, top - 1.0, 9.0, 2.6, tarp, size)
	# the crossbucks, front and back, peeking above
	for x in [bx - 8, bx + 7]:
		px(o, x - 1, top - 4, WOOD, size)
		px(o, x + 1, top - 4, WOOD, size)
		px(o, x, top - 3, WOOD.darkened(0.2), size)
	# the lash rope: a diamond over the side load and the top pack
	var r := ROPE.darkened(0.35)
	line(o, Vector2(body.x - 10.0, by - 2.0), Vector2(body.x, top - 2.0), r, 1, size)
	line(o, Vector2(body.x, top - 2.0), Vector2(body.x + 9.0, by - 2.0), r, 1, size)
	line(o, Vector2(body.x + 9.0, by - 2.0), Vector2(body.x, bottom - 1.0), r, 1, size)
	line(o, Vector2(body.x, bottom - 1.0), Vector2(body.x - 10.0, by - 2.0), r, 1, size)


func _horse(frame: int, o: Vector2i) -> void:
	var size := Vector2i(W, HORSE_H)
	var foot := HORSE_H - 2
	var coat := Color(HORSE.coat)
	var at := _body(o, coat, Color(HORSE.mane), coat.darkened(0.15), frame, false, size, foot)
	var body: Vector2 = at.body
	var head: Vector2 = at.head
	# a white blaze down the face, and the bridle
	px(o, int(head.x) + 3, int(head.y) + 1, Color(HORSE.blaze), size)
	px(o, int(head.x) + 4, int(head.y) + 2, Color(HORSE.blaze), size)
	_halter(o, head, size, LEATHER_DARK)
	# a western saddle: blanket, seat, horn, fender and stirrup
	var seat := Vector2(body.x + 1.0, body.y - 7.0)
	rect(o, int(seat.x) - 8, int(seat.y) + 1, 15, 3, Color("6a7a8a"), size)
	rect(o, int(seat.x) - 7, int(seat.y) - 1, 13, 3, LEATHER, size)
	rect(o, int(seat.x) - 7, int(seat.y) - 2, 3, 1, LEATHER, size)
	rect(o, int(seat.x) + 5, int(seat.y) - 3, 2, 2, LEATHER_DARK, size)
	# the packer, sitting it: chaps and boot down the near side
	var p := PACKER
	var hip := Vector2(seat.x - 1.0, seat.y - 1.0)
	# thigh forward along the saddle, chap leg down the horse's side
	line(o, Vector2(hip.x, hip.y), Vector2(hip.x + 4.0, hip.y + 2.0), Color(p.chaps), 3, size)
	line(o, Vector2(hip.x + 4.0, hip.y + 2.0), Vector2(hip.x + 3.0, hip.y + 10.0), Color(p.chaps), 3, size)
	px(o, int(hip.x) + 5, int(hip.y) + 4, Color(p.chaps).darkened(0.3), size)
	px(o, int(hip.x) + 5, int(hip.y) + 7, Color(p.chaps).darkened(0.3), size)
	rect(o, int(hip.x) + 2, int(hip.y) + 10, 6, 2, Color(p.boot), size)
	rect(o, int(hip.x) + 2, int(hip.y) + 12, 6, 1, LEATHER_DARK, size)
	# torso in a canvas jacket, a bandana, the near arm forward to the reins
	var bob := 1.0 if frame == 1 else 0.0
	rect(o, int(hip.x) - 3, int(hip.y - 9.0 + bob), 7, 9, Color(p.jacket), size)
	rect(o, int(hip.x) - 3, int(hip.y - 9.0 + bob), 1, 9, Color(p.jacket).lightened(0.15), size)
	rect(o, int(hip.x) + 3, int(hip.y - 9.0 + bob), 1, 9, Color(p.jacket).darkened(0.25), size)
	rect(o, int(hip.x) - 2, int(hip.y - 10.0 + bob), 5, 1, Color(p.bandana), size)
	line(o, Vector2(hip.x + 1.0, hip.y - 7.0 + bob), Vector2(hip.x + 6.0, hip.y - 3.0 + bob), Color(p.jacket).darkened(0.1), 2, size)
	px(o, int(hip.x) + 7, int(hip.y - 3.0 + bob), Color(p.skin), size)
	line(o, Vector2(hip.x + 8.0, hip.y - 3.0 + bob), head + Vector2(-1.0, 2.0), LEATHER_DARK, 1, size)
	# the lead rope back to the first mule, coiled at the saddle horn
	px(o, int(seat.x) + 6, int(seat.y) - 1, ROPE, size)
	# head and hat: a felt cowboy hat, creased crown, brim curled up each side
	var hy := hip.y - 15.0 + bob
	rect(o, int(hip.x) - 2, int(hy), 5, 5, Color(p.skin), size)
	rect(o, int(hip.x) - 2, int(hy), 2, 3, Color("3a2a1e"), size)
	var hat := Color(p.hat)
	rect(o, int(hip.x) - 2, int(hy) - 3, 5, 3, hat, size)
	px(o, int(hip.x), int(hy) - 3, hat.darkened(0.3), size)
	rect(o, int(hip.x) - 2, int(hy) - 1, 5, 1, Color(p.band), size)
	rect(o, int(hip.x) - 5, int(hy), 11, 1, hat, size)
	px(o, int(hip.x) - 5, int(hy) - 1, hat, size)
	px(o, int(hip.x) + 5, int(hy) - 1, hat, size)
	outline(o, size)
	_face(o, head, size)
	px(o, int(hip.x) + 2, int(hy) + 2, EYE, size)


const BARN_OUT := "res://assets/sprites/buildings/stables_barn.png"
const CORRAL_BACK_OUT := "res://assets/sprites/buildings/stables_corral_back.png"
const CORRAL_FRONT_OUT := "res://assets/sprites/buildings/stables_corral_front.png"
const HITCH_OUT := "res://assets/sprites/buildings/stables_hitch.png"
const LOADS_OUT := "res://assets/sprites/buildings/stables_loads.png"
const BOARD := Color("7a5a3e")
const ROOF := Color("9aa0a4")
const POLE := Color("a88a62")
const HAY := Color("d8c070")


func _stables() -> void:
	var keep := im
	# the barn, 224x112: a long low hay and tack barn, board and batten
	# walls, a corrugated gable roof, a hayloft door, the big sliding door
	# and a tack-room door at the west end
	im = Image.create_empty(224, 112, false, Image.FORMAT_RGBA8)
	var o := Vector2i.ZERO
	var size := Vector2i(224, 112)
	var wall_top := 50
	var foot := 108
	rect(o, 8, wall_top, 208, foot - wall_top, BOARD, size)
	for x in range(8, 216, 6):
		rect(o, x, wall_top, 1, foot - wall_top, BOARD.darkened(0.3), size)
		rect(o, x + 1, wall_top, 1, foot - wall_top, BOARD.lightened(0.1), size)
	rect(o, 8, wall_top, 1, foot - wall_top, BOARD.lightened(0.2), size)
	rect(o, 215, wall_top, 1, foot - wall_top, BOARD.darkened(0.35), size)
	# the roof: the ridge runs east-west, so from the south it's a long
	# slope of corrugated metal, lit along the ridge
	for y in range(14, wall_top + 4):
		var t := float(y - 14) / float(wall_top - 10)
		var inset := int(lerpf(18.0, 0.0, t))
		for x in range(inset, 224 - inset):
			var c := ROOF.lightened(0.14 - t * 0.2)
			if x % 4 == 0:
				c = c.darkened(0.14)
			px(o, x, y, c, size)
	rect(o, 18, 13, 188, 2, ROOF.darkened(0.2), size)
	rect(o, 0, wall_top + 3, 224, 1, ROOF.darkened(0.35), size)
	# hayloft door under the eave, hay showing
	rect(o, 104, 40, 16, 12, BOARD.darkened(0.35), size)
	rect(o, 106, 43, 12, 9, HAY, size)
	rect(o, 106, 43, 12, 1, HAY.lightened(0.15), size)
	# the big sliding door on its track, open a little: hay and shade inside
	rect(o, 88, 62, 48, foot - 62, BOARD.darkened(0.15), size)
	rect(o, 86, 60, 52, 2, Color("3a3430"), size)
	rect(o, 104, 64, 16, foot - 64, Color("2a2018"), size)
	rect(o, 105, foot - 14, 14, 14, HAY.darkened(0.2), size)
	line(o, Vector2(88, 64), Vector2(103, foot - 1), BOARD.darkened(0.4), 1, size)
	line(o, Vector2(121, 64), Vector2(135, foot - 1), BOARD.darkened(0.4), 1, size)
	# the tack room door and its window, saddles on a rack outside
	rect(o, 28, 70, 16, foot - 70, BOARD.darkened(0.3), size)
	px(o, 41, 88, STEEL, size)
	rect(o, 52, 72, 12, 9, Color("2a3238"), size)
	rect(o, 52, 72, 12, 1, BOARD.lightened(0.2), size)
	rect(o, 160, 84, 30, 2, WOOD.darkened(0.2), size)
	for x in [164, 178]:
		rect(o, x, 78, 9, 6, LEATHER, size)
		rect(o, x, 78, 9, 1, LEATHER.lightened(0.2), size)
		rect(o, x + 1, 84, 2, 6, LEATHER_DARK, size)
	# a horseshoe over the door, bales along the wall
	px(o, 111, 56, STEEL, size)
	px(o, 112, 56, STEEL, size)
	px(o, 110, 57, STEEL, size)
	px(o, 113, 57, STEEL, size)
	for bale in [Vector2i(194, 98), Vector2i(194, 88), Vector2i(12, 98)]:
		rect(o, bale.x, bale.y, 18, 10, HAY, size)
		rect(o, bale.x, bale.y, 18, 1, HAY.lightened(0.15), size)
		rect(o, bale.x, bale.y + 5, 18, 1, HAY.darkened(0.25), size)
	outline(o, size)
	im.save_png(BARN_OUT)

	# the corral, 144x88, as seen from the south: back rail along the top,
	# side rails down each side (the front rail is its own sprite)
	im = Image.create_empty(144, 88, false, Image.FORMAT_RGBA8)
	size = Vector2i(144, 88)
	for x in range(4, 140, 27):
		_post(o, x, 4, 18, size)
	for y in [8, 14]:
		rect(o, 4, y, 136, 2, POLE, size)
		rect(o, 4, y, 136, 1, POLE.lightened(0.18), size)
	for side in [4, 137]:
		for y in range(20, 84, 20):
			_post(o, side, y, 14, size)
		for k in 2:
			line(o, Vector2(side + 1, 9 + k * 6), Vector2(side + 1, 76 + k * 6), POLE.darkened(0.1), 2, size)
	# trampled ground, a water trough and a hay feeder inside
	rect(o, 100, 30, 32, 8, WOOD.darkened(0.2), size)
	rect(o, 102, 31, 28, 4, Color("5a7a8a"), size)
	rect(o, 20, 26, 24, 10, HAY, size)
	rect(o, 20, 26, 24, 1, HAY.lightened(0.2), size)
	outline(o, size)
	im.save_png(CORRAL_BACK_OUT)

	# the front rail, 144x24, with the gate shut between two posts
	im = Image.create_empty(144, 24, false, Image.FORMAT_RGBA8)
	size = Vector2i(144, 24)
	for x in [4, 31, 58, 92, 110, 137]:
		_post(o, x, 2, 20, size)
	for y in [6, 12]:
		rect(o, 4, y, 56, 2, POLE, size)
		rect(o, 4, y, 56, 1, POLE.lightened(0.18), size)
		rect(o, 92, y, 48, 2, POLE, size)
		rect(o, 92, y, 48, 1, POLE.lightened(0.18), size)
	# the gate: three boards and a brace
	for y in [5, 10, 15]:
		rect(o, 61, y, 30, 2, POLE.darkened(0.08), size)
	line(o, Vector2(61, 16), Vector2(89, 5), POLE.darkened(0.15), 2, size)
	outline(o, size)
	im.save_png(CORRAL_FRONT_OUT)

	# a long hitch rail, 168x24, a halter hung on it, and a stack of
	# loads waiting: pack bags, boxes and a propane bottle
	im = Image.create_empty(168, 24, false, Image.FORMAT_RGBA8)
	size = Vector2i(168, 24)
	for x in [4, 56, 108, 160]:
		_post(o, x, 4, 18, size)
	rect(o, 4, 6, 160, 3, POLE, size)
	rect(o, 4, 6, 160, 1, POLE.lightened(0.2), size)
	line(o, Vector2(30, 9), Vector2(28, 15), LEATHER, 1, size)
	line(o, Vector2(28, 15), Vector2(34, 15), LEATHER, 1, size)
	line(o, Vector2(34, 15), Vector2(32, 9), LEATHER, 1, size)
	outline(o, size)
	im.save_png(HITCH_OUT)
	# the loads, 64x24, weighed and paired for tomorrow
	im = Image.create_empty(64, 24, false, Image.FORMAT_RGBA8)
	size = Vector2i(64, 24)
	rect(o, 2, 10, 16, 12, Color("b89a68"), size)
	rect(o, 2, 10, 16, 1, Color("b89a68").lightened(0.15), size)
	rect(o, 20, 8, 16, 14, WOOD, size)
	rect(o, 20, 8, 16, 1, WOOD.lightened(0.2), size)
	rect(o, 20, 14, 16, 1, WOOD.darkened(0.25), size)
	blob(o, 46.0, 15.0, 4.0, 7.0, STEEL.lightened(0.15), size)
	rect(o, 44, 7, 4, 2, Color("3a3a3a"), size)
	blob(o, 57.0, 17.0, 5.0, 5.0, CANVAS, size)
	outline(o, size)
	im.save_png(LOADS_OUT)
	im = keep


func _post(o: Vector2i, x: int, y: int, h: int, size: Vector2i) -> void:
	rect(o, x, y, 3, h, POLE.darkened(0.15), size)
	rect(o, x, y, 1, h, POLE.lightened(0.1), size)
	rect(o, x, y, 3, 1, POLE.lightened(0.25), size)
