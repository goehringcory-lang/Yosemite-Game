class_name CabinRoom
extends Node2D
## The inside of your cabin (the guardian_cabin region): log walls, a plank
## floor, two windows and the door. Its pictures (CabinArt) change as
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

var _doorway: StaticBody2D
## The room's pictures (CabinArt) by name: the shell under what is drawn here,
## the window frames and the loft's edge over it.
var _art := {}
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
	crate.add_child(CabinArt.sprite("crate"))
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
	_hang("shell", "", Vector2.ZERO, true)
	_hang("rug", "rug", Vector2(256, 176), true)
	_hang("bedroll", "bedroll", Camp.get_piece("rope_bed").pos, true)
	_hang("crocks", "crocks", Vector2(576, 34), true)
	_hang("dry_sink", "dry_sink", Vector2(680, 100), true)
	for x: float in WINDOWS:
		_hang("window%d" % int(x), "window", Vector2(x, 20), false)
	_hang("kitchen_window", "window_kitchen", Vector2(KITCHEN_WINDOW, 20), false)
	_hang("loft", "loft_edge", Vector2(436, 0), false)
	Camp.changed.connect(_refresh)
	QuestLog.changed.connect(_refresh)
	GameClock.time_changed.connect(queue_redraw.unbind(2))
	_refresh()


## Adds one of the room's pictures, under what this node draws or over it.
func _hang(key: String, id: String, foot: Vector2, under: bool) -> void:
	var sprite := Sprite2D.new() if id == "" else CabinArt.sprite(id, foot)
	sprite.name = key.capitalize().replace(" ", "")
	sprite.centered = false
	sprite.show_behind_parent = under
	_art[key] = sprite
	add_child(sprite)


## The pictures for what the cabin has by now.
func _show_art() -> void:
	var kitchen := Camp.has("kitchen")
	var boards := "" if Camp.has("glass_windows") else "_boards"
	_art.shell.texture = CabinArt.texture("shell_%s_%s" % ["kitchen" if kitchen else "room", "chinked" if Camp.has("shake_roof") else "gaps"])
	_art.rug.visible = Camp.has("hearth")
	_art.bedroll.visible = not Camp.has("rope_bed")
	_art.crocks.visible = kitchen
	_art.dry_sink.visible = kitchen
	for x: float in WINDOWS:
		_art["window%d" % int(x)].texture = CabinArt.texture("window" + boards)
	_art.kitchen_window.texture = CabinArt.texture("window_kitchen" + boards)
	_art.kitchen_window.visible = kitchen
	_art.loft.visible = Camp.has("loft")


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
	_show_art()
	queue_redraw()


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	_draw_worn_path()
	_draw_dust_outlines()
	if Camp.has("glass_windows"):
		for x: float in WINDOWS:
			_draw_outlook(x, 40.0)
		if Camp.has("kitchen"):
			_draw_outlook(KITCHEN_WINDOW, 32.0)
	if not Camp.has("shake_roof"):
		_draw_daylight_gaps()
	if not Camp.has("roof_patch") and not Camp.has("shake_roof"):
		_draw_leaks()
		_draw_cobwebs()


## Daylight showing between the logs, until the walls are chinked.
func _draw_daylight_gaps() -> void:
	if GameClock.hour < 7 or GameClock.hour >= 18:
		return
	for i in [1, 3, 5]:
		for x in range(52 + i * 13, 460, 97):
			var behind := false
			for at: float in WINDOWS:
				behind = behind or absf(x + 5 - at) < 34.0
			if not behind:
				draw_rect(Rect2(x, i * 12 + 11, 10, 1), Color("ffe8a8"))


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


## What shows through a glass window (its frame is a sprite over this), and
## the day it lets in.
func _draw_outlook(x: float, width: float) -> void:
	var r := Rect2(x - width / 2.0, 20, width, 46)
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
	draw_line(r.position + Vector2(4, 12), r.position + Vector2(10, 4), Color(1, 1, 1, 0.6), 1.0)
	# a pale shaft of day on the floor below
	if GameClock.hour >= 7 and GameClock.hour < 18:
		draw_colored_polygon(PackedVector2Array([Vector2(r.position.x, 96), Vector2(r.end.x, 96),
			Vector2(r.end.x + 18, 150), Vector2(r.position.x + 18, 150)]), Color(1.0, 0.95, 0.8, 0.12))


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


## The flame of the crate's candle (the crate is CabinRoom._make_candle's).
class CandleCrate extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if fmod(_t, 0.3) < delta:
			queue_redraw()

	func _draw() -> void:
		if RoomLight.level > 0.05 or not LitSprites.active():
			var lean := 1.0 if fmod(_t, 0.6) < 0.3 else 0.0
			draw_rect(Rect2(-1 + lean, -37, 3, 5), Color("f7a64a"))
			draw_rect(Rect2(lean, -39, 1, 3), Color("ffd48a"))
