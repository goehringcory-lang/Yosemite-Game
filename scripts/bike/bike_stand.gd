class_name BikeStand
extends InfoSign
## What stands by a hub of the Bike Share (BikeRack): Tina's blue canopy at
## Curry Village, with loaner helmets and maps on the counter, or a board
## with a bicycle on it. Either way you can read how the program works. The
## canopy is folded away while there's snow on the Valley floor, like the
## bikes.

const CANOPY := preload("res://assets/sprites/bikes/stand.png")
const BOARD := preload("res://assets/sprites/bikes/sign.png")
const TOOLS := preload("res://assets/sprites/bikes/toolbox.png")

## True for the canopy, false for a board.
var canopy := false
var _solids: Array[CollisionShape2D] = []
var _hitbox: Area2D


## What stands by the hub [param rack] (its entry in bike_racks.json).
static func make(rack: Dictionary) -> BikeStand:
	var stand := BikeStand.new()
	stand.canopy = rack.has("stand")
	var at: Array = rack.stand if stand.canopy else rack.sign
	stand.name = "BikeStand_" + str(rack.id)
	stand.position = Vector2(at[0], at[1])
	stand.title = "Bike Share"
	stand.text = "Free bikes, from Yosemite Conservancy and its donors. Take one from the rack, ride it up to two hours, and leave it at any Bike Share rack: Curry Village, Yosemite Village parking or Camp 4.\n\nKeep to paved paths and roads. Bikes aren't allowed on dirt trails or in the meadows. Ride on the right, in single file, and ring before you pass. Riders under 18 must wear a helmet, and everyone else should."
	stand.extra_text = "The bikes are put away until the snow melts."
	stand.extra_when = func() -> bool: return Bikes.put_away()
	return stand


func _ready() -> void:
	collision_mask = 0
	var picture := Sprite2D.new()
	picture.name = "Sprite"
	picture.texture = CANOPY if canopy else BOARD
	picture.offset = Vector2(0, -picture.texture.get_height() / 2.0)
	add_child(picture)
	if canopy:
		_solid(Rect2(-51, -26, 102, 25))
		var tools := Sprite2D.new()
		tools.name = "Tools"
		tools.texture = TOOLS
		tools.position = Vector2(30, -TOOLS.get_height() / 2.0 + 6.0)
		add_child(tools)
	else:
		_solid(Rect2(-24, -5, 6, 5))
		_solid(Rect2(18, -5, 6, 5))
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 4
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(90, 34) if canopy else Vector2(60, 30)
	shape.shape = box
	shape.position = Vector2(0, -8)
	_hitbox.add_child(shape)
	add_child(_hitbox)
	if canopy:
		Bikes.changed.connect(_fold)
		_fold()


func _solid(area: Rect2) -> void:
	var solid := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = area.size
	solid.shape = box
	solid.position = area.get_center()
	add_child(solid)
	_solids.append(solid)


## The canopy is up on days with no snow about.
func _fold() -> void:
	var up := not Bikes.put_away()
	visible = up
	_hitbox.set_deferred("monitorable", up)
	for solid in _solids:
		solid.set_deferred("disabled", not up)
