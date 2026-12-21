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
			var x := roundf(lerpf(-18.0, 18.0, phase * 2.0))
			var a := sin(phase * 2.0 * PI)
			draw_rect(Rect2(x, -12, 1, 5), Color(GLINT, 0.8 * a))
			draw_rect(Rect2(x - 2, -10, 5, 1), Color(GLINT, 0.8 * a))
			draw_rect(Rect2(x - 1, -11, 3, 3), Color(GLINT, 0.35 * a))


## A rounded, slightly lumpy outline (the same every time for this spot), in
## whole pixels: an uneven ring of corners with smaller chips between them.
func _blob_points(center: Vector2, rx: float, ry: float, salt: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d" % [note_id, salt])
	var points := PackedVector2Array()
	var n := 26 if rx > 12.0 else 14
	var k := 1.0
	for i in n:
		var a := TAU * i / n
		if i % 2 == 0:
			k = rng.randf_range(0.88, 1.06)
		var chip := k + rng.randf_range(-0.035, 0.035)
		var p := (center + Vector2(cos(a) * rx * chip, sin(a) * ry * chip)).round()
		if points.is_empty() or points[points.size() - 1] != p:
			points.append(p)
	return points


## A blob of rock with an ink edge, a lit top and rim, a shaded foot and a
## fine grain of flecks.
func _blob(center: Vector2, rx: float, ry: float, base: Color, salt: int, lit := Color.TRANSPARENT, dark := Color.TRANSPARENT) -> void:
	var inner := _blob_points(center, rx, ry, salt)
	draw_colored_polygon(_blob_points(center, rx + 1.0, ry + 1.0, salt), INK)
	draw_colored_polygon(inner, base)
	if dark.a > 0.0:
		draw_colored_polygon(_blob_points(center + Vector2(0, ry * 0.45), rx * 0.85, ry * 0.45, salt + 1), dark)
	if lit.a > 0.0:
		draw_colored_polygon(_blob_points(center - Vector2(rx * 0.2, ry * 0.45), rx * 0.55, ry * 0.3, salt + 2), lit)
	if rx < 7.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:grain:%d" % [note_id, salt])
	for i in int(rx * ry / 6.0):
		var at := (center + Vector2(rng.randf_range(-0.8, 0.8) * rx, rng.randf_range(-0.7, 0.7) * ry)).round()
		if not Geometry2D.is_point_in_polygon(at, inner):
			continue
		var fleck := base.lightened(0.22) if at.y < center.y else base.darkened(0.2)
		draw_rect(Rect2(at, Vector2(1 + i % 2, 1)), fleck)
	# the upper-left rim catches the light
	for p in inner:
		if p.y < center.y and p.x < center.x + rx * 0.3:
			draw_rect(Rect2(p + Vector2(1, 1), Vector2(2, 1)), base.lightened(0.35))


## A hairline crack that steps as it goes.
func _crack(from: Vector2, to: Vector2, c: Color) -> void:
	var steps := int(absf(to.x - from.x) / 4.0) + 1
	var last := from
	for i in range(1, steps + 1):
		var next := from.lerp(to, float(i) / steps).round() + Vector2(0, (i % 2) * 2 - 1 if i < steps else 0)
		draw_line(last, next, c, 1.0)
		last = next


func _shadow(rx: float) -> void:
	draw_colored_polygon(_blob_points(Vector2(0, 2), rx, 6.0, 99), SHADOW)


## A low slab, smooth and pale: polish (a shine), potholes (round holes with
## water in them), or an old lake floor (sand drifted over it).
func _draw_slab() -> void:
	_shadow(44.0)
	_blob(Vector2(0, -8), 42.0, 14.0, GRANITE, 1, GRANITE_LIT, GRANITE_DK)
	match kind():
		"polish":
			draw_colored_polygon(_blob_points(Vector2(-4, -12), 26.0, 7.0, 5), POLISH)
			draw_line(Vector2(-18, -14), Vector2(-2, -14), SHEEN, 1.0)
			draw_line(Vector2(-14, -12), Vector2(-7, -12), Color(SHEEN, 0.5), 1.0)
			draw_line(Vector2(4, -12), Vector2(16, -12), Color(SHEEN, 0.6), 1.0)
			# striations, scratched by stones the ice dragged over it
			for i in 6:
				var x := -31.0 + i * 10
				draw_line(Vector2(x, -3 - i % 3), Vector2(x + 10, -8 - i % 3), Color(INK, 0.28), 1.0)
		"potholes":
			for c in [Vector2(-16, -10), Vector2(12, -8)]:
				_blob(c, 8.0, 4.0, WATER, int(c.x))
				draw_line(c + Vector2(-5, -2), c + Vector2(1, -2), WATER_LIT, 1.0)
				draw_line(c + Vector2(0, 1), c + Vector2(4, 1), Color(WATER_LIT, 0.6), 1.0)
		"lake_floor":
			draw_colored_polygon(_blob_points(Vector2(2, -8), 34.0, 8.0, 6), SAND)
			for i in 5:
				var at := Vector2(-24 + i * 11, -11 + (i * 5) % 8)
				draw_line(at, at + Vector2(7, 0), Color(INK, 0.15), 1.0)
				draw_line(at + Vector2(1, 1), at + Vector2(5, 1), Color(1, 1, 1, 0.3), 1.0)


## A lone boulder, rounder and a different gray from the slab it sits on.
func _draw_erratic() -> void:
	_shadow(40.0)
	_blob(Vector2(0, -6), 38.0, 10.0, GRANITE, 1, GRANITE_LIT, GRANITE_DK)
	_blob(Vector2(2, -24), 22.0, 18.0, Color("8f8a84"), 2, Color("b9b3aa"), Color("6c6762"))
	_crack(Vector2(6, -34), Vector2(18, -20), Color(INK, 0.45))
	# dark speckles: it's a different rock, from somewhere else
	for c in [Vector2(8, -26), Vector2(-6, -20), Vector2(12, -16), Vector2(-10, -30), Vector2(1, -23), Vector2(-3, -13), Vector2(15, -25)]:
		draw_rect(Rect2(c, Vector2(2, 1)), INK)
		draw_rect(Rect2(c + Vector2(0, 1), Vector2.ONE), Color("b9b3aa"))


## Curved sheets of granite lifting off, or a hole right through them.
func _draw_sheets() -> void:
	_shadow(40.0)
	for i in 3:
		var y := -8.0 - i * 10.0
		_blob(Vector2(i * 3, y), 38.0 - i * 10.0, 9.0, GRANITE, 10 + i, GRANITE_LIT, GRANITE_DK)
		_crack(Vector2(-24 + i * 10, y + 6), Vector2(20 - i * 6, y + 6), Color(INK, 0.55))
	if kind() == "arch":
		_blob(Vector2(2, -18), 7.0, 5.0, INK, 20)
		_blob(Vector2(2, -18), 5.0, 3.0, Color("8fb4c8"), 21)


## Gray granite with a pale band straight through it.
func _draw_dike() -> void:
	_shadow(40.0)
	_blob(Vector2(0, -12), 38.0, 16.0, GRANITE, 1, GRANITE_LIT, GRANITE_DK)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, -26), Vector2(-10, -26), Vector2(14, 2), Vector2(6, 2)]), APLITE)
	draw_line(Vector2(-18, -26), Vector2(6, 2), Color(INK, 0.3), 1.0)
	draw_line(Vector2(-10, -26), Vector2(14, 2), GRANITE_LIT, 1.0)
	for i in 8:
		draw_rect(Rect2(-12 + i * 3, -23 + i * 3 + i % 2, 2, 1), GRANITE)


## Granite studded with big white rectangles of feldspar, standing proud.
func _draw_crystals() -> void:
	_shadow(40.0)
	_blob(Vector2(0, -12), 38.0, 16.0, GRANITE, 1, GRANITE_LIT, GRANITE_DK)
	for c in [Vector2(-24, -16), Vector2(-10, -10), Vector2(4, -20), Vector2(16, -12), Vector2(-16, -6), Vector2(8, -6), Vector2(22, -18)]:
		draw_rect(Rect2(c - Vector2.ONE, Vector2(8, 6)), Color(INK, 0.35))
		draw_rect(Rect2(c, Vector2(6, 4)), FELDSPAR)
		draw_rect(Rect2(c + Vector2(4, 1), Vector2(2, 3)), APLITE)
		draw_rect(Rect2(c + Vector2(0, 4), Vector2(6, 1)), GRANITE_DK)


## Rusty, layered rock beside the gray: another kind of rock altogether.
func _draw_meta() -> void:
	_shadow(42.0)
	_blob(Vector2(-18, -8), 22.0, 10.0, GRANITE, 1, GRANITE_LIT, GRANITE_DK)
	_blob(Vector2(12, -16), 26.0, 18.0, META, 2, Color("a8775c"), META_DK)
	for y in [-27, -22, -17, -12, -7]:
		_crack(Vector2(-6, y), Vector2(30, y - 4), META_DK)
		draw_line(Vector2(0, y + 1), Vector2(14, y - 1), Color("a8775c"), 1.0)


## A heap of rough, mixed stones: a moraine's crest, or fresh rockfall.
func _draw_rubble() -> void:
	_shadow(42.0)
	var fresh := kind() == "rockfall"
	var base := Color("d4cfc6") if fresh else GRANITE
	var spots := [Vector2(-24, -8), Vector2(-6, -18), Vector2(18, -10), Vector2(4, -6), Vector2(-14, -26), Vector2(28, -4)]
	for i in spots.size():
		var r := 10.0 - (i % 3) * 2.0
		_blob(spots[i], r + 2.0, r, base if i % 2 == 0 else Color("958f86"), 30 + i, GRANITE_LIT, GRANITE_DK)


## A little round pond with a granite lip.
func _draw_kettle() -> void:
	_blob(Vector2(0, -8), 38.0, 14.0, GRANITE_DK, 1)
	_blob(Vector2(0, -8), 32.0, 10.0, WATER, 2)
	draw_line(Vector2(-18, -12), Vector2(2, -12), WATER_LIT, 1.0)
	draw_line(Vector2(-6, -9), Vector2(5, -9), Color(WATER_LIT, 0.6), 1.0)
	draw_line(Vector2(6, -5), Vector2(20, -5), Color(WATER_LIT, 0.45), 1.0)
	_blob(Vector2(30, -12), 8.0, 6.0, GRANITE, 3, GRANITE_LIT)


## For a feature you see from here (a glacier, a cirque, a cliff's joints,
## a hanging valley): a flat rock to kneel on, with a small cairn.
func _draw_cairn() -> void:
	_shadow(36.0)
	_blob(Vector2(0, -6), 34.0, 10.0, GRANITE, 1, GRANITE_LIT, GRANITE_DK)
	_crack(Vector2(-24, -5), Vector2(-4, -2), Color(INK, 0.4))
	_blob(Vector2(14, -18), 10.0, 5.0, GRANITE, 2, GRANITE_LIT, GRANITE_DK)
	_blob(Vector2(14, -26), 7.0, 4.0, GRANITE, 3, GRANITE_LIT)
	_blob(Vector2(14, -32), 4.0, 3.0, GRANITE, 4, GRANITE_LIT)
