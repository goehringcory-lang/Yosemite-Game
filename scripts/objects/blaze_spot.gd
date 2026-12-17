class_name BlazeSpot
extends StaticBody2D
## One old mark on a tree (Blazes): the tree itself, drawn from the high
## country's own tree art, with the mark cut through its bark at a rider's
## eye height. A government blaze is a T: a short cut across, a long one
## down, the wood gone gray and the bark rolled in round the edges over a
## century. A herder's carving is letters and a date, black in the scar.
## No twinkle: you notice the mark. Standing close, a low warm glint picks
## it out, as rock notes do (RockSpot).
##
## Interact to look closely: the first time, the mark is logged (Logbook,
## and a pin on the park map). After that it's still there to look at.
## Nothing is taken from the tree, and nothing is added to it.

const BARK_SCAR := Color("b9ab92")
const BARK_SCAR_LIT := Color("d6caa9")
const BARK_ROLL := Color("4a3626")
const CUT := Color("2a1b14")
const CHARCOAL := Color(0.12, 0.11, 0.1, 0.55)
const GLINT := Color(1.0, 0.86, 0.55)
## How close (px) you stand before the warm glint shows.
const GLINT_NEAR := 120.0
## Where the trunk is, at a rider's eye: the middle of the mark.
const MARK_AT := Vector2(0, -30)

## Its id in data/park/blazes.json.
var blaze_id := ""

var _sprite: Sprite2D
var _hitbox: Area2D
var _busy := false
var _time := 0.0
var _near := false
var _check := 0.0


func _ready() -> void:
	add_to_group("blaze_spot")
	collision_mask = 0
	var body := CollisionShape2D.new()
	body.name = "Collision"
	var trunk := RectangleShape2D.new()
	trunk.size = Vector2(14, 8)
	body.shape = trunk
	body.position = Vector2(0, -4)
	add_child(body)
	var blaze := entry()
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	var path := Blazes.TREES % str(blaze.get("tree", "lodgepole_a"))
	if ResourceLoader.exists(path):
		_sprite.texture = load(path)
		# the trunk's foot on this spot, as the regions' trees stand
		_sprite.offset = Vector2(0, -_sprite.texture.get_height() / 2.0 + 6.0)
	# the mark is drawn by this node, over its tree
	_sprite.show_behind_parent = true
	add_child(_sprite)
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 4
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40, 36)
	shape.shape = rect
	shape.position = Vector2(0, -10)
	_hitbox.add_child(shape)
	add_child(_hitbox)
	_time = float(hash(blaze_id) % 100) * 0.1
	_refresh()


func entry() -> Dictionary:
	return Blazes.get_blaze(blaze_id)


func kind() -> String:
	return str(entry().get("kind", "t"))


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.5
		_refresh()
	if _near and visible:
		_time += delta
		queue_redraw()


func _refresh() -> void:
	var was := _near
	_near = false
	var world := get_tree().get_first_node_in_group("world") if is_inside_tree() else null
	if world and world.get("player") is Node2D and not Settings.low():
		_near = (world.player as Node2D).global_position.distance_to(global_position) < GLINT_NEAR
	if was != _near:
		queue_redraw()


func get_prompt() -> String:
	return "Look closely: %s" % Blazes.seen_as(entry())


func interact(player: Player) -> void:
	if _busy or not is_inside_tree():
		return
	_busy = true
	var blaze := entry()
	player.pose("crouch", Player.PICK_TIME * 2.0)
	var region := _region()
	var lonlat := Wayfinding.lonlat_of(region, position) if region else Vector2.INF
	var first := Blazes.find(blaze_id, lonlat)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		var text := Blazes.text_of(blaze)
		if Blazes.takes_rubbing(blaze):
			text += "\n\n" + Blazes.RUBBING
		if first:
			text += "\n\nIt goes in your Logbook, and on your park map."
			Sound.play("discover", -4.0, 0.0)
		hud.show_info(str(blaze.get("title", Blazes.seen_as(blaze))) if Blazes.knows_kind(kind()) else Blazes.seen_as(blaze), text, not first)
	queue_redraw()
	await get_tree().create_timer(0.4).timeout
	_busy = false


func _region() -> Region:
	var node := get_parent()
	while node and not node is Region:
		node = node.get_parent()
	return node as Region


func _draw() -> void:
	# over the trunk, in whole 1 px steps like the tree art
	var c := MARK_AT
	if kind() == "herder":
		_draw_carving(c)
	else:
		_draw_t(c)
	if bool(entry().get("charcoal", false)):
		# someone took a rubbing here before you: the scar is clean of
		# lichen, and there's charcoal dust in the needles at the foot
		draw_rect(Rect2(c + Vector2(-5, -7), Vector2(10, 14)), Color(1, 1, 1, 0.08))
		for x in [-5, -2, 1, 4]:
			draw_rect(Rect2(Vector2(x, 2), Vector2(2, 1)), CHARCOAL)
	if _near:
		var phase := fposmod(_time * 0.45, 1.0)
		if phase < 0.5:
			var y := lerpf(c.y - 6.0, c.y + 6.0, phase * 2.0)
			var a := sin(phase * 2.0 * PI)
			draw_rect(Rect2(c.x + 2, y, 1, 1), Color(GLINT, 0.8 * a))
			draw_rect(Rect2(c.x + 1, y + 1, 3, 1), Color(GLINT, 0.45 * a))


## The government blaze: a short bar across, a long cut down, the bark
## grown back in a rolled lip round both.
func _draw_t(c: Vector2) -> void:
	# the healed lip
	draw_rect(Rect2(c + Vector2(-4, -8), Vector2(8, 4)), BARK_ROLL)
	draw_rect(Rect2(c + Vector2(-2, -5), Vector2(4, 13)), BARK_ROLL)
	# the old wood, weathered gray
	draw_rect(Rect2(c + Vector2(-3, -7), Vector2(6, 2)), BARK_SCAR)
	draw_rect(Rect2(c + Vector2(-1, -5), Vector2(2, 12)), BARK_SCAR)
	draw_rect(Rect2(c + Vector2(-3, -7), Vector2(6, 1)), BARK_SCAR_LIT)
	draw_rect(Rect2(c + Vector2(-1, -5), Vector2(1, 12)), BARK_SCAR_LIT)


## A herder's carving: an oval scar with letters and a date cut in it.
func _draw_carving(c: Vector2) -> void:
	draw_rect(Rect2(c + Vector2(-4, -8), Vector2(8, 16)), BARK_ROLL)
	draw_rect(Rect2(c + Vector2(-3, -7), Vector2(6, 14)), BARK_SCAR)
	draw_rect(Rect2(c + Vector2(-3, -7), Vector2(1, 14)), BARK_SCAR_LIT)
	# two initials, a cross, and a year
	for at: Vector2 in [Vector2(-2, -6), Vector2(-2, -5), Vector2(-2, -4), Vector2(-1, -4),
			Vector2(1, -6), Vector2(1, -5), Vector2(1, -4), Vector2(2, -6),
			Vector2(0, -2), Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(0, 0),
			Vector2(-2, 3), Vector2(-1, 3), Vector2(1, 3), Vector2(2, 3), Vector2(-2, 4), Vector2(1, 4)]:
		draw_rect(Rect2(c + at, Vector2(1, 1)), CUT)
