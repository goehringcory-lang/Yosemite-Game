class_name SnowBank
extends StaticBody2D
## The deep snow across a trail that runs on over a map edge into the high
## country, while the snow has it shut (a RegionExit with a target_region and
## a closure, like the Merced River Trail up to Echo Valley). A door says it's
## closed when you press Use; an edge you walk over has nothing to press, so
## the snow itself stands in the way, along the whole of it.
##
## It opens to cross-country skis (SkiTouring.way_open), and it only holds
## people out: whoever comes down over the edge walks through it
## (HighCountry.snow_lets_out).

## The player's own layer for it, so nobody else's way changes.
const LAYER := 1 << 9
## How far inside the edge it lies, and how deep it is (pixels).
const INSET := 40.0
const DEPTH := 20.0
const PLAYER_HALF := 10.0
const TOP := Color("d6e0ee")
const BODY := Color("bccbe0")
const SHADE := Color("8a9fc0")
## Seconds between the times it says why.
const SAY_AGAIN := 6.0

var exit: RegionExit
var region: Region
## Out over the edge.
var side := Vector2i.RIGHT
var _length := 0.0
var _shape: CollisionShape2D
var _said := 0.0
var _drifts: Texture2D


static func dress(to: Region) -> void:
	for way: RegionExit in Seam.candidates(to):
		if way.closure != "":
			var bank := SnowBank.new()
			bank.exit = way
			bank.region = to
			to.add_child(bank)


func _ready() -> void:
	name = "SnowBank" + String(exit.name)
	collision_layer = LAYER
	collision_mask = 0
	var bounds := region.get_bounds()
	side = Seam._side_of(bounds, region.to_local(exit.global_position), Seam.EXIT_SLACK)
	var at := Seam._onto_edge(bounds, bounds.get_center(), side)
	position = at - Vector2(side) * INSET
	_length = bounds.size.y if side.x != 0 else bounds.size.x
	_shape = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(DEPTH, _length) if side.x != 0 else Vector2(_length, DEPTH)
	_shape.shape = box
	add_child(_shape)
	# over the ground, under everyone's feet
	z_as_relative = false
	z_index = -1
	# (the ground it matches isn't lit by the sun's light either)
	light_mask = 0
	_refresh()


func shut() -> bool:
	return not SkiTouring.way_open(exit.closure)


func _refresh() -> void:
	var on := shut()
	if visible != on:
		visible = on
		queue_redraw()


func _physics_process(delta: float) -> void:
	_said = maxf(_said - delta, 0.0)
	_refresh()
	var world := get_tree().get_first_node_in_group("world")
	var player: Player = world.player if world and "player" in world else null
	if player == null:
		return
	var off := (player.global_position - global_position).dot(Vector2(side))
	# in it or past it already: on the way down
	var holds := visible and off < -(DEPTH / 2.0 + 1.0)
	if _shape.disabled == holds:
		_shape.disabled = not holds
	if holds and off > -(DEPTH / 2.0 + PLAYER_HALF + 4.0) and _said <= 0.0 and player.can_act \
			and player.velocity.dot(Vector2(side)) >= 0.0 and Vector2(player.facing).dot(Vector2(side)) > 0.0:
		_said = SAY_AGAIN
		get_tree().call_group("hud", "show_message", "The snow is waist deep past here." + SkiTouring.hint())


## Drifts heaped along the edge, each lit on top and blue at the foot, with a
## gap where the river runs.
func _draw() -> void:
	if not shut():
		return
	if _drifts == null:
		_drifts = _heap()
	draw_texture(_drifts, (-Vector2(_drifts.get_size()) / 2.0 + Vector2(side) * (INSET - DEPTH) / 2.0).floor())


func _heap() -> Texture2D:
	var along := Vector2i(absi(side.y), absi(side.x))
	var deep := int(INSET + DEPTH) + 24
	var length := int(_length)
	var img := Image.create_empty(length if along.x else deep, length if along.y else deep, false, Image.FORMAT_RGBA8)
	var ground := region.get_ground()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(exit.name))
	var corner := global_position - Vector2(img.get_size()) / 2.0 + Vector2(side) * (INSET - DEPTH) / 2.0
	var heaps: Array[Vector3] = []
	for i in range(8, length, 13):
		for j in 3:
			var in_from := 16 + j * 20 + rng.randi_range(-5, 5)
			if side.x < 0 or side.y < 0:
				in_from = deep - in_from
			var at := along * (i + rng.randi_range(-5, 5)) + (Vector2i.ONE - along) * in_from
			if not Fishing.is_water(ground, corner + Vector2(at)):
				heaps.append(Vector3(at.x, at.y, rng.randf_range(9.0, 15.0)))
	heaps.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	for h in heaps:
		var at := Vector2(h.x, h.y)
		_mound(img, at + Vector2(0, 3), h.z, SHADE)
		_mound(img, at, h.z, BODY)
		_mound(img, at - Vector2(1, 2), h.z * 0.78, TOP)
	return ImageTexture.create_from_image(img)


## A low round of snow, in whole art pixels.
func _mound(img: Image, at: Vector2, r: float, color: Color) -> void:
	var high := roundi(r * 0.6)
	for y in range(-high, high + 1):
		var wide := roundi(r * sqrt(maxf(1.0 - pow(float(y) / (high + 0.5), 2.0), 0.0)))
		img.fill_rect(Rect2i(roundi(at.x) - wide, roundi(at.y) + y, wide * 2, 1), color)
