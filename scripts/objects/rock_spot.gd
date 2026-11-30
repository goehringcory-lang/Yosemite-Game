class_name RockSpot
extends Node2D
## One rock note (RockNotes) where it lies: the feature itself drawn on the
## ground, a slab with a sheen on it, a lone boulder, rock peeling in sheets,
## a pale stripe through gray granite. No twinkle: you notice the shape. Only
## when you're standing close does a low warm glint pick it out, the way the
## light catches polish when you're right on top of it.
##
## Interact to kneel and look: the first time, a page goes in the Logbook's
## Rock notes. After that it's still there to look at again.

const INK := Color("2a1b14")
const GRANITE := Color("a9a39a")
const GRANITE_LIT := Color("cfc9bd")
const GRANITE_DK := Color("7b766e")
const POLISH := Color("dcdad2")
const SHEEN := Color(1.0, 0.97, 0.86, 0.85)
const APLITE := Color("e9e2cf")
const FELDSPAR := Color("f2ece0")
const META := Color("8a5a44")
const META_DK := Color("5f3b2e")
const SAND := Color("d8c9a3")
const WATER := Color("5d86a0")
const WATER_LIT := Color("9cc3d6")
const SHADOW := Color(0, 0, 0, 0.18)
const GLINT := Color(1.0, 0.86, 0.55)
## How close (px) you stand before the warm glint shows.
const GLINT_NEAR := 120.0

## Its id in data/park/rock_notes.json.
var note_id := ""

var _hitbox: Area2D
var _busy := false
var _time := 0.0
var _near := false
var _check := 0.0


func _ready() -> void:
	add_to_group("rock_spot")
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 4
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44, 30)
	shape.shape = rect
	shape.position = Vector2(0, -8)
	_hitbox.add_child(shape)
	add_child(_hitbox)
	_time = float(hash(note_id) % 100) * 0.1
	_refresh()


func entry() -> Dictionary:
	return RockNotes.get_note(note_id)


func kind() -> String:
	return str(entry().get("kind", ""))


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.5
		_refresh()
	if _near and visible:
		_time += delta
		queue_redraw()


func _refresh() -> void:
	var out := RockNotes.is_out(entry())
	visible = out
	_hitbox.monitorable = out
	var was := _near
	_near = false
	var world := get_tree().get_first_node_in_group("world") if is_inside_tree() else null
	if out and world and world.get("player") is Node2D and not Settings.low():
		_near = (world.player as Node2D).global_position.distance_to(global_position) < GLINT_NEAR
	if was != _near:
		queue_redraw()


func get_prompt() -> String:
	return "Look closely: %s" % RockNotes.seen_as(entry())


func interact(player: Player) -> void:
	if _busy or not visible or not is_inside_tree():
		return
	_busy = true
	var e := entry()
	player.pose("crouch", Player.PICK_TIME * 2.0)
	var first := RockNotes.note(note_id)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("show_rock_note"):
		hud.show_rock_note(e, first)
	queue_redraw()
	await get_tree().create_timer(0.4).timeout
	_busy = false


func _draw() -> void:
	# in whole 2x2 art pixels, like the rest of the world's art
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	match kind():
		"polish", "potholes", "lake_floor":
			_draw_slab()
		"erratic":
			_draw_erratic()
		"exfoliation", "arch":
			_draw_sheets()
		"dike":
			_draw_dike()
		"crystals":
			_draw_crystals()
		"metamorphic":
			_draw_meta()
		"moraine", "rockfall":
			_draw_rubble()
		"kettle":
			_draw_kettle()
		_:
			_draw_cairn()
	if _near:
		# a slow, low warm glint sliding over it
		var phase := fposmod(_time * 0.45, 1.0)
		if phase < 0.5:
			var x := lerpf(-9.0, 9.0, phase * 2.0)
			var a := sin(phase * 2.0 * PI)
			draw_rect(Rect2(x, -5, 1, 1), Color(GLINT, 0.8 * a))
			draw_rect(Rect2(x - 1, -4, 3, 1), Color(GLINT, 0.45 * a))


## A rounded, slightly lumpy outline (the same every time for this spot), in
## whole art pixels.
func _blob_points(center: Vector2, rx: float, ry: float, salt: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d" % [note_id, salt])
	var points := PackedVector2Array()
	var n := 14
	for i in n:
		var a := TAU * i / n
		var k := rng.randf_range(0.86, 1.08)
		points.append((center + Vector2(cos(a) * rx * k, sin(a) * ry * k)).round())
	return points


## A blob of rock with an ink edge, a lit top and a shaded foot.
func _blob(center: Vector2, rx: float, ry: float, base: Color, salt: int, lit := Color.TRANSPARENT, dark := Color.TRANSPARENT) -> void:
	var outer := _blob_points(center, rx + 1.0, ry + 1.0, salt)
	draw_colored_polygon(outer, INK)
	draw_colored_polygon(_blob_points(center, rx, ry, salt), base)
	if dark.a > 0.0:
		draw_colored_polygon(_blob_points(center + Vector2(0, ry * 0.45), rx * 0.85, ry * 0.45, salt + 1), dark)
	if lit.a > 0.0:
		draw_colored_polygon(_blob_points(center - Vector2(rx * 0.2, ry * 0.45), rx * 0.55, ry * 0.3, salt + 2), lit)


func _shadow(rx: float) -> void:
	draw_colored_polygon(_blob_points(Vector2(0, 1), rx, 3.0, 99), SHADOW)


## A low slab, smooth and pale: polish (a shine), potholes (round holes with
## water in them), or an old lake floor (sand drifted over it).
func _draw_slab() -> void:
	_shadow(22.0)
	_blob(Vector2(0, -4), 21.0, 7.0, GRANITE, 1, GRANITE_LIT, GRANITE_DK)
	match kind():
		"polish":
			draw_colored_polygon(_blob_points(Vector2(-2, -6), 13.0, 3.5, 5), POLISH)
			draw_line(Vector2(-9, -7), Vector2(-1, -7), SHEEN, 1.0)
			draw_line(Vector2(2, -6), Vector2(8, -6), Color(SHEEN, 0.6), 1.0)
			# striations, scratched by stones the ice dragged over it
			for i in 4:
				draw_line(Vector2(-15 + i * 7, -2 - i % 2), Vector2(-10 + i * 7, -4 - i % 2), Color(INK, 0.28), 1.0)
		"potholes":
			for c in [Vector2(-8, -5), Vector2(6, -4)]:
				_blob(c, 4.0, 2.0, WATER, int(c.x))
				draw_line(c + Vector2(-2, -1), c + Vector2(1, -1), WATER_LIT, 1.0)
		"lake_floor":
			draw_colored_polygon(_blob_points(Vector2(1, -4), 17.0, 4.0, 6), SAND)
			draw_line(Vector2(-9, -4), Vector2(-4, -4), Color(INK, 0.15), 1.0)
			draw_line(Vector2(4, -2), Vector2(10, -2), Color(INK, 0.15), 1.0)


## A lone boulder, rounder and a different gray from the slab it sits on.
func _draw_erratic() -> void:
	_shadow(20.0)
	_blob(Vector2(0, -3), 19.0, 5.0, GRANITE, 1, GRANITE_LIT, GRANITE_DK)
	_blob(Vector2(1, -12), 11.0, 9.0, Color("8f8a84"), 2, Color("b9b3aa"), Color("6c6762"))
	# dark speckles: it's a different rock, from somewhere else
	for c in [Vector2(4, -13), Vector2(-3, -10), Vector2(6, -8), Vector2(-5, -15)]:
		draw_rect(Rect2(c, Vector2.ONE), INK)


## Curved sheets of granite lifting off, or a hole right through them.
func _draw_sheets() -> void:
	_shadow(20.0)
	for i in 3:
		var y := -4.0 - i * 5.0
		_blob(Vector2(i * 1.5, y), 19.0 - i * 5.0, 4.5, GRANITE, 10 + i, GRANITE_LIT, GRANITE_DK)
		draw_line(Vector2(-12 + i * 5, y + 3), Vector2(10 - i * 3, y + 3), Color(INK, 0.55), 1.0)
	if kind() == "arch":
		_blob(Vector2(1, -9), 3.5, 2.5, INK, 20)
		_blob(Vector2(1, -9), 2.5, 1.5, Color("8fb4c8"), 21)


## Gray granite with a pale band straight through it.
func _draw_dike() -> void:
	_shadow(20.0)
	_blob(Vector2(0, -6), 19.0, 8.0, GRANITE, 1, GRANITE_LIT, GRANITE_DK)
	draw_colored_polygon(PackedVector2Array([Vector2(-9, -13), Vector2(-5, -13), Vector2(7, 1), Vector2(3, 1)]), APLITE)
	draw_line(Vector2(-9, -13), Vector2(3, 1), Color(INK, 0.3), 1.0)


## Granite studded with big white rectangles of feldspar, standing proud.
func _draw_crystals() -> void:
	_shadow(20.0)
	_blob(Vector2(0, -6), 19.0, 8.0, GRANITE, 1, GRANITE_LIT, GRANITE_DK)
	for c in [Vector2(-12, -8), Vector2(-5, -5), Vector2(2, -10), Vector2(8, -6), Vector2(-8, -3), Vector2(4, -3), Vector2(11, -9)]:
		draw_rect(Rect2(c, Vector2(3, 2)), FELDSPAR)
		draw_rect(Rect2(c + Vector2(0, 2), Vector2(3, 1)), GRANITE_DK)


## Rusty, layered rock beside the gray: another kind of rock altogether.
func _draw_meta() -> void:
	_shadow(21.0)
	_blob(Vector2(-9, -4), 11.0, 5.0, GRANITE, 1, GRANITE_LIT, GRANITE_DK)
	_blob(Vector2(6, -8), 13.0, 9.0, META, 2, Color("a8775c"), META_DK)
	for y in [-12, -9, -6]:
		draw_line(Vector2(-3, y), Vector2(15, y - 2), META_DK, 1.0)


## A heap of rough, mixed stones: a moraine's crest, or fresh rockfall.
func _draw_rubble() -> void:
	_shadow(21.0)
	var fresh := kind() == "rockfall"
	var base := Color("d4cfc6") if fresh else GRANITE
	var spots := [Vector2(-12, -4), Vector2(-3, -9), Vector2(9, -5), Vector2(2, -3), Vector2(-7, -13), Vector2(14, -2)]
	for i in spots.size():
		var r := 5.0 - (i % 3)
		_blob(spots[i], r + 1.0, r, base if i % 2 == 0 else Color("958f86"), 30 + i, GRANITE_LIT, GRANITE_DK)


## A little round pond with a granite lip.
func _draw_kettle() -> void:
	_blob(Vector2(0, -4), 19.0, 7.0, GRANITE_DK, 1)
	_blob(Vector2(0, -4), 16.0, 5.0, WATER, 2)
	draw_line(Vector2(-9, -6), Vector2(1, -6), WATER_LIT, 1.0)
	_blob(Vector2(15, -6), 4.0, 3.0, GRANITE, 3, GRANITE_LIT)


## For a feature you see from here (a glacier, a cirque, a cliff's joints,
## a hanging valley): a flat rock to kneel on, with a small cairn.
func _draw_cairn() -> void:
	_shadow(18.0)
	_blob(Vector2(0, -3), 17.0, 5.0, GRANITE, 1, GRANITE_LIT, GRANITE_DK)
	_blob(Vector2(7, -9), 5.0, 2.5, GRANITE, 2, GRANITE_LIT, GRANITE_DK)
	_blob(Vector2(7, -13), 3.5, 2.0, GRANITE, 3, GRANITE_LIT)
	_blob(Vector2(7, -16), 2.0, 1.5, GRANITE, 4, GRANITE_LIT)
