class_name BikeRack
extends StaticBody2D
## A steel rack to stand bikes in (data/park/bike_racks.json; Bikes sets them
## out). At a hub of the Bike Share its bikes wait in one, free to borrow,
## and go back in any other. The plain ones, at the stores and where trails
## start, are for leaving a bike at while you walk, and a visitor's bike or
## two may be in them already. The one by your cabin comes with your own.
##
## Bikes stand side by side, front wheels in the hoops, and the rack draws
## them all, yours too. Bikes says what's in each slot and what Use does.

## The slots stand this far apart, and the bikes in them head this way
## (tools/bikes/stand_art.py paints the hoops to fit).
const SPACING := 22.0
const WAY := Vector2i(1, -1)
## From a hoop's foot to the middle of the bike standing in it.
const TO_BIKE := Vector2(-12, 5)
## The node stands this far up the screen from the hoops' feet, so everything
## in the rack draws behind whoever stops in front of it.
const LIFT := 6.0
## A bike in the first slot sticks out this far past the hoops.
const PAST_HOOPS := 20.0
const HOOPS := {
	3: preload("res://assets/sprites/bikes/rack_3.png"),
	5: preload("res://assets/sprites/bikes/rack_5.png"),
	6: preload("res://assets/sprites/bikes/rack_6.png"),
}

## Visitors leave their bikes in the plain ones from this hour to that.
const VISITORS_FROM := 8
const VISITORS_TILL := 20

## Its entry in bike_racks.json.
var entry: Dictionary = {}
var id := ""
var hub := false
## By your cabin: it isn't there until you have a bike to put in it.
var home := false
var slots := 3

## Whether visitors' bikes are in it. They come and go while you aren't
## looking.
var visited := false

var _bikes: Array[Sprite2D] = []
## Slots a bike is rolling into: shown empty till it's there.
var _held: Array[int] = []
var _hitbox: Area2D
var _solid: CollisionShape2D
var _in_view: VisibleOnScreenNotifier2D


static func make(from: Dictionary) -> BikeRack:
	var rack := BikeRack.new()
	rack.entry = from
	rack.id = from.id
	rack.hub = from.get("hub", false)
	rack.home = from.get("home", false)
	rack.slots = int(from.slots)
	rack.name = node_name(from.id)
	rack.position = Vector2(from.at[0], from.at[1]) - Vector2(0, LIFT)
	return rack


static func node_name(rack_id: String) -> String:
	return "BikeRack_" + rack_id


## Where the bike in [param slot] stands, from the middle of the hoops' feet.
static func bike_at(slot: int, of_slots: int) -> Vector2:
	return Vector2((slot - (of_slots - 1) / 2.0) * SPACING, 0.0) + TO_BIKE


## The same from the rack itself.
func slot_spot(slot: int) -> Vector2:
	return BikeRack.bike_at(slot, slots) + Vector2(0, LIFT)


## The ground its hoops and bikes take up (global).
func space() -> Rect2:
	var wide := SPACING * (slots - 1) + 38.0
	return Rect2(global_position + Vector2(-10.0 - wide / 2.0, LIFT - 4.0), Vector2(wide, 14.0))


func _ready() -> void:
	add_to_group("bike_racks")
	collision_layer = 1
	collision_mask = 0
	_solid = CollisionShape2D.new()
	_solid.shape = RectangleShape2D.new()
	add_child(_solid)
	var hoops := Sprite2D.new()
	hoops.name = "Hoops"
	hoops.texture = HOOPS[slots]
	hoops.position = Vector2(0, LIFT + 2.0 - hoops.texture.get_height() / 2.0)
	add_child(hoops)
	for slot in slots:
		var bike := Sprite2D.new()
		bike.name = "Bike%d" % slot
		bike.position = slot_spot(slot)
		bike.offset = ParkedBike.OFFSET
		bike.visible = false
		add_child(bike)
		_bikes.append(bike)
	var ground := Rect2(space().position - global_position, space().size)
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 4
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = ground.size + Vector2(20.0, 32.0)
	shape.shape = box
	shape.position = ground.get_center() + Vector2(0, 3)
	_hitbox.add_child(shape)
	add_child(_hitbox)
	_in_view = VisibleOnScreenNotifier2D.new()
	_in_view.rect = ground.grow_individual(4, 40, 4, 4)
	add_child(_in_view)
	visited = GameClock.hour_in_range(VISITORS_FROM, VISITORS_TILL)
	GameClock.time_changed.connect(_on_time_changed.unbind(2))
	Bikes.changed.connect(refresh)
	refresh()


func _on_time_changed() -> void:
	var now := GameClock.hour_in_range(VISITORS_FROM, VISITORS_TILL)
	if now != visited and not _in_view.is_on_screen():
		visited = now
		refresh()


## Shows the bikes that are in it now.
func refresh() -> void:
	var there := not home or Bikes.has_own()
	visible = there
	_solid.set_deferred("disabled", not there)
	for slot in slots:
		var style := {} if slot in _held else Bikes.in_slot(self, slot)
		_bikes[slot].visible = not style.is_empty()
		if not style.is_empty():
			_bikes[slot].texture = ParkedBike.picture(style, WAY)
	_fit_solid.call_deferred()
	_hitbox.set_deferred("monitorable", there and (hub or Bikes.riding != "" or not Bikes.yours_in(self).is_empty()))
	queue_redraw()


## Solid where there's something to see: the hoops, and the first slot's back
## wheel while a bike stands in it.
func _fit_solid() -> void:
	var ground := space()
	if not _bikes[0].visible:
		ground = ground.grow_side(SIDE_LEFT, -PAST_HOOPS)
	(_solid.shape as RectangleShape2D).size = ground.size
	_solid.position = ground.get_center() - global_position


## Shows [param slot] empty while a bike rolls into it, and then as it is.
func hold(slot: int) -> void:
	_held.append(slot)
	refresh()


func let_go(slot: int) -> void:
	_held.erase(slot)
	refresh()


func _draw() -> void:
	for bike in _bikes:
		if bike.visible:
			draw_set_transform(bike.position)
			BikeRide.draw_shadow(self, WAY, false)
	draw_set_transform(Vector2.ZERO)


## BikeRide offers what has this while you ride (without getting off first).
func for_bikes() -> void:
	pass


func get_prompt() -> String:
	return Bikes.rack_prompt(self)


func interact(player: Player) -> void:
	Bikes.use_rack(self, player)
