class_name CabinRoom
extends Node2D
## The inside of your cabin (the guardian_cabin region): log walls, a plank
## floor, two windows and the door, drawn here so the room can change as
## keepers fix it up and furnish it (Camp.CABIN). The scene itself
## (tools/hubs/build_cabin.gd) only holds the walls' tiles, the way out and
## the spots; Camp.dress calls [method furnish] to add this, the furniture
## (CabinPiece) and the bed you sleep in: a bedroll on the floor from the
## first night, Lamon's rope bed once he gives it.
##
## The room is sized for the finished cabin: the lean-to kitchen through
## the east wall is shut off (a wall and darkness) until Bridget Degnan
## builds it.

## Tile size, and the room's size in tiles (walls included).
const T := 32
const W := 24
const H := 12
## The main room's floor, and the kitchen's.
const MAIN := Rect2(32, 96, 448, 256)
const KITCHEN := Rect2(512, 96, 224, 256)
## The way between them, through the east wall.
const DOORWAY := Rect2(480, 192, 32, 64)
## The front door's gap in the south wall.
const DOOR_X := Vector2(224, 288)
## Windows in the back wall (centres).
const WINDOWS := [128.0, 384.0]
const KITCHEN_WINDOW := 680.0
## The crate with the candle on it, beside the bed.
const CANDLE_AT := Vector2(136, 236)
## Where you wake after sleeping in the bed (a marker in the scene).
const BED_SPOT := "bed"

const INK := CampPiece.INK
const LOG := Cabin.LOG
const LOG_HI := Cabin.LOG_HI
const LOG_DARK := Cabin.LOG_DARK
const LOG_END := Cabin.LOG_END
const CHINK := Cabin.CHINK
const GAP := Cabin.GAP
const FLOOR := Color("ad7642")
const FLOOR_HI := Color("cf9656")
const FLOOR_DARK := Color("4a2812")
## The boards' own tones, honey fir weathered unevenly, picked board by board.
const BOARDS := [Color("ad7642"), Color("a06a3a"), Color("b8804a"), Color("9a6234")]
## A back-wall log from its sunlit top to its shaded underside.
const LOG_RAMP := [Color("d6995a"), Color("b47440"), Color("975c31"), Color("7a4524"), Color("5a3018")]
## The log ends at the room's corners: bark, sapwood and the rings.
const END_BARK := Color("4a2812")
const END_WOOD := Color("e0b070")
const END_RING := Color("b8844a")
## The walls' tops seen from above.
const TOP_INK := Color("1e0e06")
const TOP_BODY := Color("53301a")
const TOP_LIT := Color("8a5230")

var _doorway: StaticBody2D
var _bed: StaticBody2D


## Furnishes the cabin region: the room's picture, every inside thing keepers
## can give, the bed, and the wall that shuts off the kitchen.
static func furnish(region: Node) -> void:
	var room := CabinRoom.new()
	room.name = "CabinRoom"
	room._bed = _make_bed()
	region.entities.add_child(room)
	# a sibling in Entities, there before World looks for beds and tents
	region.entities.add_child(room._bed)
	for part: Dictionary in Camp.CABIN:
		if part.where != "outside" and part.has("pos"):
			region.entities.add_child(CabinPiece.make(part, part.pos))
	region.entities.add_child(CabinPiece.make(Camp.LAMON_NOTE, Camp.LAMON_NOTE.pos))
	# the camp things that belong indoors: pictures, the shelves of
	# keepsakes, the fish board, the framed press sheets
	for piece: Dictionary in Camp.PIECES:
		if piece.has("room"):
			region.entities.add_child(CampPiece.make(piece, piece.room))
	region.entities.add_child(_make_candle())
	for x: float in WINDOWS:
		var look := RoomFixture.make(RoomFixture.Kind.WINDOW, Vector2(x, 124), Vector2(40, 28))
		look.name = "Window%d" % int(x)
		region.entities.add_child(look)


## The crate by the bed with a candle on it, there from the first night, so
## the cabin is never quite dark.
static func _make_candle() -> StaticBody2D:
	var crate := StaticBody2D.new()
	crate.name = "CandleCrate"
	crate.collision_mask = 0
	crate.position = CANDLE_AT
	var solid := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(22, 8)
	solid.shape = rect
	solid.position = Vector2(0, -4)
	crate.add_child(solid)
	var art := CandleCrate.new()
	art.name = "Art"
	crate.add_child(art)
	var light := NightLight.new()
	light.name = "NightLight"
	light.radius = 110.0
	light.strength = 0.9
	light.flicker = 0.3
	light.position = Vector2(0, -30)
	crate.add_child(light)
	light.color = Color(1.0, 0.74, 0.44)
	return crate


## The bed sleeps like a tent does (World connects anything with
## sleep_requested). The cabin is where you sleep from the first night: on a
## bedroll on the floor, until Lamon gives you his rope bed.
static func _make_bed() -> StaticBody2D:
	var bed := StaticBody2D.new()
	bed.name = "Bed"
	bed.set_script(load("res://scripts/story/cabin_bed.gd"))
	bed.collision_layer = 0
	bed.collision_mask = 0
	bed.position = Camp.get_piece("rope_bed").pos
	var hitbox := Area2D.new()
	hitbox.name = "Hitbox"
	hitbox.collision_layer = 4
	hitbox.collision_mask = 0
	hitbox.monitoring = false
	var reach := CollisionShape2D.new()
	var reach_rect := RectangleShape2D.new()
	reach_rect.size = Vector2(84, 52)
	reach.shape = reach_rect
	reach.position = Vector2(0, -16)
	hitbox.add_child(reach)
	bed.add_child(hitbox)
	return bed


func _ready() -> void:
	z_index = -8
	_doorway = StaticBody2D.new()
	_doorway.name = "KitchenWall"
	_doorway.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = DOORWAY.size
	shape.shape = rect
	shape.position = DOORWAY.get_center()
	_doorway.add_child(shape)
	add_child(_doorway)
	Camp.changed.connect(_refresh)
	QuestLog.changed.connect(_refresh)
	GameClock.time_changed.connect(queue_redraw.unbind(2))
	_refresh()


## The bed you sleep in (a bedroll, then the rope bed).
func bed() -> StaticBody2D:
	return _bed


func _refresh() -> void:
	var kitchen := Camp.has("kitchen")
	# Until the kitchen opens, the camera frames just the main room (World
	# reads "view_bounds"): the shut kitchen is only darkness, and the room
	# sat off to the left with a third of the screen black beside it.
	var region := get_parent().get_parent() if get_parent() else null
	if region is Region:
		if kitchen:
			region.remove_meta("view_bounds")
		else:
			region.set_meta("view_bounds", Rect2(0, 0, DOORWAY.end.x, 384))
	for child in _doorway.get_children():
		(child as CollisionShape2D).set_deferred("disabled", kitchen)
	queue_redraw()


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	var kitchen := Camp.has("kitchen")
	_draw_back_wall(Rect2(32, 0, 448, 96))
	_draw_floor(MAIN)
	_draw_worn_path()
	_draw_dust_outlines()
	if kitchen:
		_draw_back_wall(Rect2(512, 0, 224, 96))
		_draw_floor(KITCHEN)
		_draw_floor(DOORWAY)
		_draw_kitchen_things()
	for x: float in WINDOWS:
		_draw_window(x, 40.0)
	if kitchen:
		_draw_window(KITCHEN_WINDOW, 32.0)
	if not Camp.has("roof_patch") and not Camp.has("shake_roof"):
		_draw_leaks()
		_draw_cobwebs()
	_draw_wall_shade(MAIN)
	if Camp.has("hearth"):
		_draw_rug(Vector2(256, 176))
	if Camp.has("loft"):
		_draw_loft()
	if not Camp.has("rope_bed"):
		_draw_bedroll(Camp.get_piece("rope_bed").pos)
	# the walls' tops: west, east (or the partition), the kitchen's east,
	# and the front wall with the door's gap
	_draw_wall_top(Rect2(0, 0, 32, 384))
	if kitchen:
		_draw_wall_top(Rect2(480, 0, 32, DOORWAY.position.y))
		_draw_wall_top(Rect2(480, DOORWAY.end.y, 32, 384 - DOORWAY.end.y))
		_draw_wall_top(Rect2(736, 0, 32, 384))
		_draw_wall_top(Rect2(DOOR_X.y, 352, 768 - DOOR_X.y, 32))
	else:
		_draw_wall_top(Rect2(480, 0, 32, 384))
		_draw_wall_top(Rect2(DOOR_X.y, 352, 512 - DOOR_X.y, 32))
	_draw_wall_top(Rect2(0, 352, DOOR_X.x, 32))
	# the threshold
	draw_rect(Rect2(DOOR_X.x, 352, DOOR_X.y - DOOR_X.x, 32), FLOOR_DARK)
	draw_rect(Rect2(DOOR_X.x, 352, DOOR_X.y - DOOR_X.x, 3), FLOOR_HI)


func _draw_back_wall(r: Rect2) -> void:
	var chinked := Camp.has("shake_roof")
	var logs := 8
	var h := r.size.y / logs
	for i in logs:
		var y := r.position.y + i * h
		# a round log: lit along its top, falling into shade underneath
		var bands := [1.0, 2.0, 3.0, 3.0, 1.0]
		var by := y
		for k in LOG_RAMP.size():
			var bh: float = bands[k] * (h - 2.0) / 10.0
			draw_rect(Rect2(r.position.x, by, r.size.x, bh + 0.5), LOG_RAMP[k])
			by += bh
		# a gap under it, or white chinking once the roof is fixed
		draw_rect(Rect2(r.position.x, y + h - 2, r.size.x, 2), CHINK if chinked else GAP)
		if chinked:
			draw_rect(Rect2(r.position.x, y + h - 1, r.size.x, 1), CHINK.darkened(0.2))
		# the grain: long dark streaks and a pale check here and there
		for x in range(int(r.position.x) + (i * 37) % 50, int(r.end.x), 53):
			draw_rect(Rect2(x, y + 4, 16, 1), LOG_RAMP[3])
			draw_rect(Rect2(x + 22, y + 6, 9, 1), LOG_RAMP[4])
			draw_rect(Rect2(x + 8, y + 2, 6, 1), LOG_RAMP[0].lightened(0.1))
		# a knot now and then
		for x in range(int(r.position.x) + 30 + (i * 61) % 90, int(r.end.x) - 10, 131):
			draw_rect(Rect2(x, y + 4, 4, 3), LOG_RAMP[4])
			draw_rect(Rect2(x + 1, y + 5, 2, 1), LOG_RAMP[1])
		if not chinked and i % 2 == 1:
			# daylight through the gaps
			for x in range(int(r.position.x) + 20 + i * 13, int(r.end.x) - 20, 97):
				draw_rect(Rect2(x, y + h - 2, 10, 1), Color("ffe8a8"))
		# the log ends where the walls cross, at both corners
		for ex: float in [r.position.x, r.end.x - h]:
			_draw_log_end(Vector2(ex + h / 2.0, y + (h - 2.0) / 2.0), (h - 2.0) / 2.0)
	# the wall's foot: a dark sill log
	draw_rect(Rect2(r.position.x, r.end.y - 6, r.size.x, 6), LOG_RAMP[4])
	draw_rect(Rect2(r.position.x, r.end.y - 6, r.size.x, 1), LOG_RAMP[2])
	draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), TOP_INK)


## A sawn log end: bark round the outside, pale sapwood and two growth rings.
func _draw_log_end(c: Vector2, radius: float) -> void:
	draw_circle(c, radius + 0.5, END_BARK)
	draw_circle(c, radius - 1.0, END_WOOD)
	draw_arc(c, radius * 0.6, 0.0, TAU, 12, END_RING, 1.0)
	draw_rect(Rect2(c - Vector2(0.5, 0.5), Vector2(1, 1)), END_RING)


func _draw_floor(r: Rect2) -> void:
	draw_rect(r, FLOOR)
	var row := 0
	var y := r.position.y
	while y < r.end.y:
		var x := r.position.x + float((row * 71) % 96)
		var start := r.position.x
		var board := 0
		while start < r.end.x:
			var end := minf(x, r.end.x)
			var n := fposmod(sin(row * 12.9898 + board * 78.233) * 43758.5453, 1.0)
			var tone: Color = BOARDS[int(n * 997.0) % BOARDS.size()]
			draw_rect(Rect2(start, y, end - start, 16), tone)
			# each board rounded by the light: a lit upper edge, a shaded lower
			draw_rect(Rect2(start, y + 1, end - start, 1), tone.lightened(0.16))
			draw_rect(Rect2(start, y + 14, end - start, 1), tone.darkened(0.16))
			# grain lines along the board
			var gx := start + 6.0 + n * 20.0
			while gx < end - 14.0:
				draw_rect(Rect2(gx, y + 5 + int(gx) % 3 * 3, 12 + int(n * 9.0), 1), tone.darkened(0.1))
				gx += 34.0
			if n > 0.78 and end - start > 30.0:
				var kx := start + (end - start) * n * 0.7
				draw_rect(Rect2(kx, y + 6, 5, 3), FLOOR_DARK.lightened(0.1))
				draw_rect(Rect2(kx + 1, y + 7, 2, 1), tone.lightened(0.1))
			# nail heads at the board's ends
			draw_rect(Rect2(end - 4, y + 4, 1, 1), FLOOR_DARK)
			draw_rect(Rect2(end - 4, y + 11, 1, 1), FLOOR_DARK)
			if x < r.end.x:
				draw_rect(Rect2(x, y, 1, 16), FLOOR_DARK)
				draw_rect(Rect2(x + 1, y, 1, 16), tone.lightened(0.1))
			start = x
			x += 96.0
			board += 1
		# the seam between rows
		draw_rect(Rect2(r.position.x, y, r.size.x, 1), FLOOR_DARK)
		y += 16.0
		row += 1
	# shade under the back wall
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 4), Color(0.1, 0.04, 0.01, 0.3))
	draw_rect(Rect2(r.position.x, r.position.y + 4, r.size.x, 6), Color(0.1, 0.04, 0.01, 0.14))


func _draw_wall_top(r: Rect2) -> void:
	draw_rect(r, TOP_INK)
	draw_rect(r.grow(-2), TOP_BODY)
	draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 2)), TOP_LIT)
	draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(2, r.size.y - 4)), TOP_LIT.darkened(0.15))
	draw_rect(Rect2(r.position.x + 2, r.end.y - 4, r.size.x - 4, 2), TOP_BODY.darkened(0.3))


## The sky outside at this hour.
func _sky() -> Color:
	var h := GameClock.hour
	if h >= 20 or h < 5:
		return Color("1c2848")
	if h < 7:
		return Color("e8a878")
	if h >= 18:
		return Color("f0a060")
	return Color("a8d4ec")


func _draw_window(x: float, width: float) -> void:
	var r := Rect2(x - width / 2.0, 20, width, 46)
	draw_rect(r.grow(3), INK)
	draw_rect(r.grow(2), LOG_END)
	if Camp.has("glass_windows"):
		var sky := _sky()
		draw_rect(r, sky)
		# the far wall of the valley and the treetops
		draw_rect(Rect2(r.position.x, r.position.y + 22, r.size.x, 10), sky.darkened(0.25).lerp(Color("8c877c"), 0.5))
		for i in int(width / 8.0):
			var tx := r.position.x + 4 + i * 8
			draw_colored_polygon(PackedVector2Array([Vector2(tx - 4, r.end.y), Vector2(tx, r.end.y - 14 - (i % 2) * 4), Vector2(tx + 4, r.end.y)]), Color("2f5a34").lerp(sky, 0.15))
		if sky == Color("1c2848"):
			for i in 4:
				draw_rect(Rect2(r.position.x + 5 + i * 9, r.position.y + 4 + (i % 2) * 7, 1, 1), Color("f4f0d0"))
		draw_rect(Rect2(x - 1, r.position.y, 2, r.size.y), LOG_DARK)
		for k in 2:
			draw_rect(Rect2(r.position.x, r.position.y + 15 + k * 15, r.size.x, 2), LOG_DARK)
		draw_line(r.position + Vector2(4, 12), r.position + Vector2(10, 4), Color(1, 1, 1, 0.6), 1.0)
		# a pale shaft of day on the floor below
		if GameClock.hour >= 7 and GameClock.hour < 18:
			draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, 96), Vector2(r.end.x, 96),
				Vector2(r.end.x + 18, 150), Vector2(r.position.x + 18, 150)]), Color(1.0, 0.95, 0.8, 0.12))
	else:
		# shutters, light at the cracks by day
		draw_rect(r, Color("5a3e28"))
		for i in 5:
			draw_rect(Rect2(r.position.x + i * width / 5.0, r.position.y, 1, r.size.y), Color("3a2818"))
		if GameClock.hour >= 7 and GameClock.hour < 18:
			draw_rect(Rect2(x - 1, r.position.y, 1, r.size.y), Color("f0e0b0"))
		draw_rect(Rect2(r.position.x, r.position.y + 10, r.size.x, 3), Color("6a4a30"))
		draw_rect(Rect2(r.position.x, r.end.y - 13, r.size.x, 3), Color("6a4a30"))
	draw_rect(Rect2(r.position.x - 4, r.end.y + 2, r.size.x + 8, 4), LOG_END)


func _draw_leaks() -> void:
	# the old roof lets the weather in: sun spots by day, a puddle, leaves
	if GameClock.hour >= 7 and GameClock.hour < 18:
		for spot: Vector2 in [Vector2(150, 200), Vector2(330, 160), Vector2(260, 290)]:
			draw_set_transform(spot, 0.0, Vector2(1.0, 0.5))
			draw_circle(Vector2.ZERO, 12.0, Color(1.0, 0.95, 0.75, 0.22))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_set_transform(Vector2(352, 240), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 18.0, Color(0.45, 0.6, 0.7, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for leaf: Vector2 in [Vector2(80, 300), Vector2(96, 312), Vector2(200, 130), Vector2(420, 320), Vector2(300, 200), Vector2(440, 140)]:
		draw_rect(Rect2(leaf, Vector2(4, 2)), Color("b8862e"))
		draw_rect(Rect2(leaf + Vector2(1, 1), Vector2(2, 2)), Color("8a5a22"))


## A braided rag rug before the hearth: rings of red, mustard, teal and
## cream wound round an oval, each ring stitched with darker flecks.
func _draw_rug(at: Vector2) -> void:
	var rings := [Color("2a160a"), Color("b8402e"), Color("e0a83a"), Color("2f6a5e"),
		Color("e8d4a8"), Color("b8402e"), Color("7a3a2a"), Color("e0a83a"), Color("2f6a5e")]
	var squash := 0.45
	# a soft shadow under the edge
	draw_set_transform(at + Vector2(2, 3), 0.0, Vector2(1.0, squash))
	draw_circle(Vector2.ZERO, 58.0, Color(0.1, 0.04, 0.01, 0.25))
	for i in rings.size():
		var radius := 58.0 - i * 6.0
		draw_set_transform(at, 0.0, Vector2(1.0, squash))
		draw_circle(Vector2.ZERO, radius, rings[i])
		if i > 0:
			# the braid: flecks round the ring
			var count := int(radius * 0.7)
			var fleck: Color = (rings[i] as Color).darkened(0.25)
			for k in count:
				var a := TAU * (float(k) + 0.5 * (i % 2)) / float(count)
				var p := Vector2(cos(a), sin(a)) * (radius - 3.0)
				draw_set_transform(at, 0.0, Vector2.ONE)
				draw_rect(Rect2(Vector2(p.x, p.y * squash).round() - Vector2(1, 0), Vector2(2, 1)), fleck)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Your bedroll on the floor where the rope bed will go: a canvas ground
## sheet, a rolled jacket for a pillow and a wool blanket.
func _draw_bedroll(at: Vector2) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2(0, -2), 34.0, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(at + Vector2(-31, -27), Vector2(60, 24)).grow(1), INK)
	draw_rect(Rect2(at + Vector2(-31, -27), Vector2(60, 24)), Color("8a7a52"))
	draw_rect(Rect2(at + Vector2(-28, -24), Vector2(12, 18)), Color("5a6a4a"))
	draw_rect(Rect2(at + Vector2(-28, -24), Vector2(12, 3)), Color("7a8a62"))
	draw_rect(Rect2(at + Vector2(-13, -26), Vector2(40, 22)).grow(1), INK)
	draw_rect(Rect2(at + Vector2(-13, -26), Vector2(40, 22)), Color("4a5a7a"))
	draw_rect(Rect2(at + Vector2(-13, -26), Vector2(40, 2)), Color("6a7a9a"))
	for x in [-1.0, 13.0]:
		draw_rect(Rect2(at + Vector2(x, -26), Vector2(2, 22)), Color("c8b070"))


func _draw_loft() -> void:
	# the loft's edge across the top of the back wall, a bedroll showing
	var r := Rect2(392, 0, 88, 30)
	draw_rect(r, LOG_DARK)
	draw_rect(Rect2(r.position.x, r.end.y - 8, r.size.x, 8), Color("9a6c40"))
	draw_rect(Rect2(r.position.x, r.end.y - 8, r.size.x, 1), FLOOR_HI)
	draw_rect(Rect2(404, 8, 36, 12), Color("3f6fa8"))
	draw_rect(Rect2(404, 8, 36, 2), Color("6c98cc"))
	for x in range(396, 480, 12):
		draw_rect(Rect2(x, r.end.y - 18, 2, 10), LOG_END)
	draw_rect(Rect2(r.position.x, r.end.y - 20, r.size.x, 3), LOG_END)


func _draw_kitchen_things() -> void:
	# a dry sink and a shelf of crocks along the back wall
	var sink := Rect2(648, 70, 64, 30)
	draw_rect(sink.grow(1), INK)
	draw_rect(sink, Color("7a5434"))
	draw_rect(Rect2(652, 72, 56, 8), Color("5a6a70"))
	draw_rect(Rect2(652, 72, 56, 2), Color("8a9aa0"))
	draw_rect(Rect2(540, 34, 72, 4), Color("7a5434"))
	for i in 5:
		var c := Rect2(544 + i * 14, 22, 10, 12)
		draw_rect(c.grow(1), INK)
		draw_rect(c, [Color("d8ccb0"), Color("8a5a3a"), Color("c8b890")][i % 3])
	# strings of drying apples and chilies
	for i in 6:
		draw_rect(Rect2(540 + i * 4, 44 + (i % 2) * 2, 3, 3), Color("b83a2a") if i % 2 else Color("e0b040"))


## Lamon's dust: a paler patch of floor where each of his old things stood,
## until whoever gives you its like puts something there again.
func _draw_dust_outlines() -> void:
	for part: Dictionary in Camp.CABIN:
		if part.where == "outside" or not part.has("pos") or Camp.has(part.id):
			continue
		var foot: Vector2 = CabinPiece.FOOTPRINT.get(part.id, Vector2.ZERO)
		if foot.x < 20.0 or part.id == "rope_bed" or (part.id == "kitchen"):
			continue
		var p: Vector2 = part.pos
		if not MAIN.has_point(p - Vector2(0, 4)):
			continue
		var r := Rect2(p.x - foot.x / 2.0 - 2, p.y - foot.y - 6, foot.x + 4, foot.y + 6)
		draw_rect(r, Color(1.0, 0.92, 0.76, 0.07))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color(1.0, 0.92, 0.76, 0.1))
		draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), Color(0, 0, 0, 0.08))


## Cobwebs in the back corners, while the old roof still leaks.
func _draw_cobwebs() -> void:
	var web := Color(0.9, 0.88, 0.82, 0.35)
	for corner: Array in [[Vector2(32, 0), 1.0], [Vector2(480, 0), -1.0]]:
		var c: Vector2 = corner[0]
		var dir: float = corner[1]
		for i in 4:
			var a := (float(i) + 0.5) / 4.0 * PI / 2.0
			draw_line(c, c + Vector2(cos(a) * 26.0 * dir, sin(a) * 26.0), web, 1.0)
		for r in [9.0, 17.0, 24.0]:
			var pts := PackedVector2Array()
			for k in 5:
				var a := float(k) / 4.0 * PI / 2.0
				pts.append(c + Vector2(cos(a) * r * dir, sin(a) * r))
			draw_polyline(pts, web, 1.0)


## A path worn pale in the boards from the door toward the hearth and the bed.
func _draw_worn_path() -> void:
	var door := Vector2((DOOR_X.x + DOOR_X.y) / 2.0, 352)
	for target: Vector2 in [Vector2(256, 140), Vector2(110, 250)]:
		for k in 24:
			var t := float(k) / 24.0
			var p := door.lerp(target, t)
			var w := 18.0 - t * 8.0
			draw_rect(Rect2(p.x - w / 2.0, p.y - 4, w, 8), Color(1.0, 0.9, 0.7, 0.035 * (1.0 - t * 0.6)))


## Darker boards along the foot of every wall, where the light doesn't reach.
func _draw_wall_shade(r: Rect2) -> void:
	for i in 4:
		var a := 0.12 - i * 0.03
		draw_rect(Rect2(r.position.x, r.position.y + i * 4, r.size.x, 4), Color(0, 0, 0, a))
		draw_rect(Rect2(r.position.x + i * 4, r.position.y, 4, r.size.y), Color(0, 0, 0, a))
		draw_rect(Rect2(r.end.x - 4 - i * 4, r.position.y, 4, r.size.y), Color(0, 0, 0, a))
		draw_rect(Rect2(r.position.x, r.end.y - 4 - i * 4, r.size.x, 4), Color(0, 0, 0, a * 0.6))


## The crate and its candle (drawn by CabinRoom._make_candle's piece).
class CandleCrate extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if fmod(_t, 0.3) < delta:
			queue_redraw()

	func _draw() -> void:
		# shadow, the crate, its slats and the stencil on its side
		draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 16.0, Color(0, 0, 0, 0.22))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var box := Rect2(-12, -20, 24, 20)
		draw_rect(box.grow(1), CampPiece.INK)
		draw_rect(box, Color("9a7048"))
		draw_rect(Rect2(-12, -20, 24, 4), Color("b8895a"))
		for y in [-13.0, -6.0]:
			draw_rect(Rect2(-12, y, 24, 1), Color("6a4a2e"))
		draw_rect(Rect2(-6, -11, 12, 3), Color("5a3a22", 0.6))
		# the candle in a tin holder, wax run down its side
		draw_rect(Rect2(-6, -22, 12, 2), Color("8a9098"))
		draw_rect(Rect2(-3, -30, 6, 8), Color("efe6cc"))
		draw_rect(Rect2(-3, -30, 1, 8), Color("fffaf0"))
		draw_rect(Rect2(2, -26, 1, 4), Color("e0d6b8"))
		draw_rect(Rect2(0, -32, 1, 2), CampPiece.INK)
		if RoomLight.level > 0.05 or not LitSprites.active():
			var lean := 1.0 if fmod(_t, 0.6) < 0.3 else 0.0
			draw_rect(Rect2(-1 + lean, -37, 3, 5), Color("f7a64a"))
			draw_rect(Rect2(lean, -39, 1, 3), Color("ffd48a"))
