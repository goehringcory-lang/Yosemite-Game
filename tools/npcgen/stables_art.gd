extends SceneTree
## Paints the Tuolumne Meadows Stables (scripts/world/tuolumne_stables.gd)
## into assets/sprites/buildings/: a hay barn of weathered board and batten
## under a galvanized roof (stables_barn.png), a pole corral seen from the
## south, its back and sides (stables_corral_back.png) and its front rail with
## the gate (stables_corral_front.png), a long hitch rail (stables_hitch.png)
## and the next day's loads stacked by it (stables_loads.png).
## The mules, the horse and the packer are painted by tools/wildlife/animals.
## (Look Test C has since recoloured these pictures, docs/LOOK_TEST.md: painting
## them again puts the older colours back.)
##
##   godot --headless --path . -s res://tools/npcgen/stables_art.gd
##   godot --headless --path . --import

const OUTLINE := Color("1e1612")
const LEATHER := Color("6a4426")
const LEATHER_DARK := Color("4a2e1a")
const CANVAS := Color("e2d8bc")
const WOOD := Color("8c6a44")
const STEEL := Color("b8bcc0")
const BARN_OUT := "res://assets/sprites/buildings/stables_barn.png"
const CORRAL_BACK_OUT := "res://assets/sprites/buildings/stables_corral_back.png"
const CORRAL_FRONT_OUT := "res://assets/sprites/buildings/stables_corral_front.png"
const HITCH_OUT := "res://assets/sprites/buildings/stables_hitch.png"
const LOADS_OUT := "res://assets/sprites/buildings/stables_loads.png"
const BOARD := Color("7a5a3e")
const ROOF := Color("9aa0a4")
const POLE := Color("a88a62")
const HAY := Color("d8c070")

var im: Image


func _init() -> void:
	_stables()
	print("Stables written. Run godot --headless --path . --import next.")
	quit()


func px(o: Vector2i, x: int, y: int, color: Color, size: Vector2i) -> void:
	if x >= 0 and y >= 0 and x < size.x and y < size.y:
		im.set_pixel(o.x + x, o.y + y, color)


func rect(o: Vector2i, x: int, y: int, w: int, h: int, color: Color, size: Vector2i) -> void:
	for yy in h:
		for xx in w:
			px(o, x + xx, y + yy, color, size)


func blob(o: Vector2i, cx: float, cy: float, rx: float, ry: float, base: Color, size: Vector2i) -> void:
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


func line(o: Vector2i, a: Vector2, b: Vector2, color: Color, w: int, size: Vector2i) -> void:
	var n := maxi(int(a.distance_to(b) * 2.0), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		for j in w:
			px(o, int(p.x) + j, int(p.y), color, size)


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


func _stables() -> void:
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


func _post(o: Vector2i, x: int, y: int, h: int, size: Vector2i) -> void:
	rect(o, x, y, 3, h, POLE.darkened(0.15), size)
	rect(o, x, y, 1, h, POLE.lightened(0.1), size)
	rect(o, x, y, 3, 1, POLE.lightened(0.25), size)
