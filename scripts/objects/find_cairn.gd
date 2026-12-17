class_name FindCairn
extends Node2D
## A duck: two to four stones stacked on purpose, the way hikers and climbers
## mark a way over rock where a trail gives out. A few of them in a line lead
## off the trail toward a find nobody talks about (Finds, "cairns") or a rock
## worth kneeling at (RockNotes). The last one stands a little short of the
## thing, so you still have to look. They stay after it's found, like real
## ones, and you can look at one to read what it means.
##
## Drawn in the props' pixel style (art pixels 2x2, lit from the upper left,
## a dark rim), no body: you walk round it or past it.

const INK := Color("2a1b14")
const STONE := Color("a9a39a")
const STONE_LIT := Color("d3cdc1")
const STONE_DK := Color("78726a")
const SHADOW := Color(0, 0, 0, 0.2)
const LICHEN := Color("b8a64a")
const LINES := [
	"A duck: stones stacked on purpose, the way people mark a route where the trail gives out. Somebody came this way, and meant to be followed.",
	"Another duck. Whoever stacked these was going somewhere off the trail.",
	"Three stones, one on another. Stones don't do that on their own.",
]

var _hitbox: Area2D


## Stands a cairn at [param pos] in [param region] (its feet).
static func lay(region: Region, pos: Vector2) -> FindCairn:
	var cairn := FindCairn.new()
	cairn.name = "Cairn_%d_%d" % [int(pos.x), int(pos.y)]
	cairn.position = pos
	region.entities.add_child(cairn)
	return cairn


func _ready() -> void:
	add_to_group("find_cairn")
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 4
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18, 16)
	shape.shape = rect
	shape.position = Vector2(0, -6)
	_hitbox.add_child(shape)
	add_child(_hitbox)


## How many stones: two to four, the same every time for one spot.
func stones() -> int:
	return 2 + absi(hash(name)) % 3


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	draw_rect(Rect2(-5, -1, 10, 2), SHADOW)
	var y := 0.0
	var n := stones()
	var lean := 1.0 if absi(hash(name)) % 2 == 0 else -1.0
	for i in n:
		# flat river-worn slabs, each a little narrower, set a little off
		var w: float = [8.0, 6.0, 5.0, 3.0][i] if n > 2 else [8.0, 5.0][i]
		var h := 3.0 if i < n - 1 else 2.0
		var shift: float = [0.0, lean, -lean * 0.5, lean * 0.5][i]
		var r := Rect2(-w / 2.0 + shift, y - h, w, h)
		_stone(r.grow(1.0), INK)
		_stone(r, STONE if i % 2 == 0 else STONE_DK.lerp(STONE, 0.55))
		draw_rect(Rect2(r.position.x + 1.0, r.position.y, r.size.x - 2.0, 1.0), STONE_LIT)
		draw_rect(Rect2(r.end.x - 1.0, r.position.y + 1.0, 1.0, r.size.y - 1.0), STONE_DK)
		if i == 0:
			draw_rect(Rect2(r.position.x + 1.0, r.end.y - 1.0, 2.0, 1.0), LICHEN)
		y -= h
	draw_set_transform(Vector2.ZERO)


## A stone with its corners knocked off.
func _stone(r: Rect2, color: Color) -> void:
	draw_rect(Rect2(r.position.x + 1.0, r.position.y, r.size.x - 2.0, r.size.y), color)
	draw_rect(Rect2(r.position.x, r.position.y + 1.0, r.size.x, r.size.y - 2.0), color)


func get_prompt() -> String:
	return "Look: Cairn"


func interact(_player: Player) -> void:
	Sound.play("cairn", 0.0, 0.05)
	get_tree().call_group("hud", "show_message", LINES[absi(hash(name)) % LINES.size()])
