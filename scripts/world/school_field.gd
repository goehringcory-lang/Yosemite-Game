class_name SchoolField
extends Node2D
## The Valley School's ballfield in Ahwahnee Meadow, across the road from
## the school, where the Conservancy's night sky program looks up (see
## Stargazing, AstronomyProgram). Placed by the Ahwahnee Meadow story overlay
## at the region's origin; everything is in the region's pixels.
##
## By day it's a small school field: a dirt infield with white bases and
## foul lines, a chain-link backstop behind home plate, mown stripes in the
## grass. It draws itself (pictures made here once and shared), so the
## generated map was never rebuilt for it; the clutter the map scattered on
## this ground is put away when the field arrives (_clear_ground).
##
## On a program night the telescopes are set up on the grass from about
## 8:30 until 11:30 (three of them, each one you can look through), and
## while Dara is at her post she sweeps a green laser over the group's heads
## from star to star (LaserBeam). Look through a telescope during the
## program to attend it: Stargazing.attend.

## The field's ground, in Ahwahnee Meadow's pixels (south of the road).
const RECT := Rect2(64, 548, 380, 154)
## The diamond: home plate at the north (behind it the backstop, facing
## you), first base to the east, second to the south, third to the west.
const HOME := Vector2(196, 574)
const FIRST := Vector2(266, 616)
const SECOND := Vector2(196, 658)
const THIRD := Vector2(126, 616)
const MOUND := Vector2(196, 618)
## Telescopes: where each stands, and its kind ("dob", "refractor", "sct").
const SCOPES := [
	{"pos": Vector2(300, 646), "kind": "dob", "name": "Dobsonian"},
	{"pos": Vector2(360, 632), "kind": "refractor", "name": "refractor"},
	{"pos": Vector2(330, 684), "kind": "sct", "name": "Schmidt-Cassegrain"},
]
## When the scopes are out, on a program night (minutes since midnight).
const SCOPES_FROM := 20 * 60 + 30
const SCOPES_TO := 23 * 60 + 30
## Names of the map's clutter put away from the field.
const CLUTTER := ["Plant", "Rock", "Log", "Flower", "Clutter", "Fern", "Shrub", "Tree", "Wild"]
## Where it's put away from: the field, and the strip below it whose tall
## things (a cedar, a boulder, fallen logs) would stand up over the infield.
const CLEAR := Rect2(54, 540, 400, 232)

const DIRT := Color("b0805a")
const DIRT_DARK := Color("94663f")
const DIRT_LIGHT := Color("c8996e")
const CHALK := Color("f2efe6")
const STRIPE := Color(1.0, 1.0, 0.85, 0.09)
const INFIELD_GRASS := Color(0.47, 0.62, 0.3, 0.85)

var _scopes: Array[Node2D] = []
var _laser: LaserBeam
var _sky_layer: CanvasLayer
var _sweep_t := 0.0
var _target := -PI / 2.0
var _aim := -PI / 2.0
var _next_target := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	y_sort_enabled = true
	_rng.seed = 2026
	var ground := Node2D.new()
	ground.name = "FieldGround"
	ground.z_index = -7
	ground.draw.connect(_draw_ground.bind(ground))
	add_child(ground)
	add_child(_backstop())
	for i in SCOPES.size():
		var scope := Telescope.new()
		scope.name = "Telescope%d" % (i + 1)
		scope.kind = SCOPES[i].kind
		scope.title = SCOPES[i].name
		scope.position = SCOPES[i].pos
		add_child(scope)
		_scopes.append(scope)
	_clear_ground.call_deferred()
	# and again once the story overlay has been moved into the region, and
	# now and then after (forage grows back each day: ForageSpawner)
	var again := Timer.new()
	again.wait_time = 3.0
	again.autostart = true
	again.timeout.connect(_clear_ground)
	add_child(again)
	get_tree().create_timer(0.2).timeout.connect(_clear_ground)
	_refresh()


## Puts away the map's clutter (flowers, rocks, logs, a tree) that stood
## on the field, or so close below it that it hid the infield: a mown field
## has none. The black oaks stay.
func _clear_ground() -> void:
	var region := _region()
	if region == null:
		return
	var things: Array = []
	for child in region.entities.get_children():
		if String(child.name).begins_with("Forage"):
			# whatever grows here today, whatever it's called
			for item in child.get_children():
				if item is Node2D and not item.has_meta("put_away") and CLEAR.has_point(region.to_local((item as Node2D).global_position)):
					(item as Node2D).visible = false
					_mark_put_away(item)
		elif String(child.name) in ["Flora", "WildDressing"]:
			things.append_array(child.get_children())
		else:
			things.append(child)
	for child in things:
		if child == self or not child is Node2D:
			continue
		if child.has_meta("put_away") or not CLEAR.has_point(region.to_local((child as Node2D).global_position)):
			continue
		for prefix: String in CLUTTER:
			if String(child.name).begins_with(prefix):
				# hidden and stepped through rather than freed: the seasons
				# (SeasonalDressing) still hold some of them
				(child as Node2D).visible = false
				_mark_put_away(child)
				if child is CollisionObject2D:
					(child as CollisionObject2D).collision_layer = 0
				break
	var flora := region.get_node_or_null("Flora") as TileMapLayer
	if flora:
		var a := flora.local_to_map(CLEAR.position)
		var b := flora.local_to_map(CLEAR.end)
		for x in range(a.x, b.x + 1):
			for y in range(a.y, b.y + 1):
				flora.erase_cell(Vector2i(x, y))


## Tags [param node] and its pictures so the seasons (SeasonalDressing)
## don't show them again, and switches off anything in it you could press.
static func _mark_put_away(node: Node) -> void:
	node.set_meta("put_away", true)
	if node is CollisionObject2D:
		(node as CollisionObject2D).collision_layer = 0
	if node is Area2D:
		(node as Area2D).set_deferred("monitorable", false)
	for child in node.get_children():
		_mark_put_away(child)


func _region() -> Region:
	var node := get_parent()
	while node and not node is Region:
		node = node.get_parent()
	return node as Region


func _process(delta: float) -> void:
	_refresh()
	_sweep(delta)
	_share_readings()


## With the five readings done (Darker Than You Think's last step), coming
## onto the field during the program lets Dara read them to the group.
func _share_readings() -> void:
	if QuestLog.is_unlocked("readings_shared") or QuestLog.active.get("dara_dark_sky", -1) != 1:
		return
	var world := get_tree().get_first_node_in_group("world")
	var player: Node2D = world.player if world and "player" in world else null
	var region := _region()
	if player and region and RECT.grow(32).has_point(region.to_local(player.global_position)) and AstronomyProgram.on_field(get_tree()):
		QuestLog.mark_event("readings_shared", "Dara waves you over: she wants the group to hear your readings.")


## The scopes out on a program night; Dara's laser while she's at her post.
func _refresh() -> void:
	var out := Stargazing.runs_tonight() and GameClock.minutes >= SCOPES_FROM and GameClock.minutes < SCOPES_TO
	for scope in _scopes:
		scope.set_out(out)


## Dara sweeps her laser from star to star over the group: a target, a slow
## glide to it, a pause on it, now and then off while she talks.
func _sweep(delta: float) -> void:
	var dara := AstronomyProgram.leader_node(get_tree()) if is_inside_tree() else null
	var showing := dara != null and AstronomyProgram.on_field(get_tree()) and not dara.busy()
	if not showing:
		if _laser:
			_laser.level = move_toward(_laser.level, 0.0, delta * 3.0)
			_laser.visible = _laser.level > 0.0
		return
	if _laser == null:
		_sky_layer = LaserBeam.sky_layer(self)
		_laser = LaserBeam.new()
		_laser.name = "DaraLaser"
		_sky_layer.add_child(_laser)
	_sweep_t += delta
	if _sweep_t >= _next_target:
		_sweep_t = 0.0
		_next_target = _rng.randf_range(2.5, 5.0)
		# up over the field, rarely past 40 degrees from straight up
		_target = -PI / 2.0 + _rng.randf_range(-0.45, 0.45)
	_aim = lerp_angle(_aim, _target, clampf(delta * 1.6, 0.0, 1.0))
	var pause_off := fmod(Time.get_ticks_msec() / 1000.0, 23.0) > 19.0
	var want := 0.0 if pause_off else LaserBeam.night_level(get_tree())
	_laser.level = move_toward(_laser.level, want, delta * 2.5)
	_laser.visible = _laser.level > 0.0
	_laser.angle = _aim
	_laser.origin = dara.global_position + Vector2(5, -30)
	_laser.length = 300.0


func _exit_tree() -> void:
	if _laser and is_instance_valid(_laser):
		_laser.queue_free()
	_laser = null


func _draw_ground(on: Node2D) -> void:
	# mown stripes across the grass, so it reads as a kept field
	for i in int(RECT.size.x / 24.0):
		if i % 2 == 0:
			on.draw_rect(Rect2(RECT.position.x + i * 24, RECT.position.y, 24, RECT.size.y), STRIPE)
	# the infield's dirt: the base paths as a wide band, home and the mound
	var ring := PackedVector2Array([HOME, FIRST, SECOND, THIRD])
	on.draw_colored_polygon(_grow(ring, 6.0), DIRT)
	on.draw_colored_polygon(_grow(ring, -6.0), INFIELD_GRASS)
	_ellipse(on, HOME, Vector2(18, 11), DIRT)
	_ellipse(on, MOUND, Vector2(9, 6), DIRT)
	_ellipse(on, MOUND + Vector2(0, 1), Vector2(6, 3), DIRT_DARK)
	on.draw_rect(Rect2(MOUND + Vector2(-3, -1), Vector2(6, 1)), CHALK)
	# speckle so the dirt isn't flat
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var outer := _grow(ring, 6.0)
	var inner := _grow(ring, -6.0)
	for i in 160:
		var p := Vector2(rng.randf_range(THIRD.x - 10, FIRST.x + 10), rng.randf_range(HOME.y - 10, SECOND.y + 10))
		if Geometry2D.is_point_in_polygon(p, outer) and not Geometry2D.is_point_in_polygon(p, inner):
			on.draw_rect(Rect2(p.floor(), Vector2.ONE), DIRT_LIGHT if i % 3 else DIRT_DARK)
	# chalk foul lines from home out past first and third, to the field's edge
	for base: Vector2 in [FIRST, THIRD]:
		var dir := (base - HOME).normalized()
		var p := HOME
		var end := base.distance_to(HOME) + 30.0
		while RECT.has_point(p) and p.distance_to(HOME) < end:
			on.draw_rect(Rect2(p.floor(), Vector2(2, 1)), CHALK)
			p += dir
	# the bases and home plate
	for base: Vector2 in [FIRST, SECOND, THIRD]:
		on.draw_rect(Rect2(base + Vector2(-2, -2), Vector2(5, 4)), CHALK)
		on.draw_rect(Rect2(base + Vector2(-2, 1), Vector2(5, 1)), Color("c9c4b8"))
	on.draw_colored_polygon(PackedVector2Array([HOME + Vector2(-3, -2), HOME + Vector2(3, -2), HOME + Vector2(3, 0), HOME + Vector2(0, 2), HOME + Vector2(-3, 0)]), CHALK)


## [param poly] pushed out (or in, negative) by [param by] pixels.
static func _grow(poly: PackedVector2Array, by: float) -> PackedVector2Array:
	var grown := Geometry2D.offset_polygon(poly, by, Geometry2D.JOIN_MITER)
	return grown[0] if not grown.is_empty() else poly


static func _ellipse(on: CanvasItem, at: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append((at + Vector2(cos(a) * radii.x, sin(a) * radii.y)).round())
	on.draw_colored_polygon(pts, color)


# ------------------------------------------------------------------ backstop

## The chain-link backstop behind home plate, facing you: galvanized posts,
## a top rail and the mesh, with a short wing angling back on each side. It
## stands on the ground (y-sorted at its foot) and you can't walk through.
func _backstop() -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = "Backstop"
	body.position = Vector2(HOME.x, HOME.y - 14)
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(76, 6)
	shape.shape = rect
	body.add_child(shape)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = backstop_texture()
	sprite.centered = false
	sprite.offset = Vector2(-sprite.texture.get_width() / 2.0, -sprite.texture.get_height() + 2)
	body.add_child(sprite)
	return body


static var _backstop_tex: Texture2D


static func backstop_texture() -> Texture2D:
	if _backstop_tex:
		return _backstop_tex
	var w := 96
	var h := 44
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var post := Color("9aa0a6")
	var post_hi := Color("d4d8dc")
	var post_dark := Color("5c6268")
	var mesh := Color(0.78, 0.82, 0.86, 0.55)
	var mesh_dark := Color(0.45, 0.5, 0.55, 0.45)
	# the mesh: a diamond weave between the posts, see-through
	for y in range(4, h - 2):
		for x in range(6, w - 6):
			if (x + y) % 4 == 0 or (x - y + 400) % 4 == 0:
				img.set_pixel(x, y, mesh if y < h - 8 else mesh_dark)
	# the wings: the mesh's ends angle back, drawn a little darker and lower
	for x in range(0, 8):
		for y in range(8 + x / 2, h - 2):
			if (x + y) % 4 == 0:
				img.set_pixel(x, y, mesh_dark)
				img.set_pixel(w - 1 - x, y, mesh_dark)
	# the top rail
	for x in range(5, w - 5):
		img.set_pixel(x, 3, post_hi)
		img.set_pixel(x, 4, post)
	# the posts, lit from the upper left
	for px in [6, 30, 48, 66, w - 7]:
		for y in range(2, h):
			img.set_pixel(px - 1, y, post_hi)
			img.set_pixel(px, y, post)
			img.set_pixel(px + 1, y, post_dark)
	# a little dark where it meets the ground
	for x in range(4, w - 4):
		img.set_pixel(x, h - 1, Color(0.2, 0.18, 0.12, 0.5))
	_backstop_tex = ImageTexture.create_from_image(img)
	return _backstop_tex
