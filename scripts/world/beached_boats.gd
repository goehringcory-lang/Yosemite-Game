class_name BeachedBoats
extends StaticBody2D
## A boat hauled up on a bank while its season lasts: a rental raft on the
## Merced by Camp Curry, a canoe and a kayak on Tenaya Lake's east beach.
## Painted by tools/art32/vehicles32. Out of season it's put away, collision
## and all. (Nothing floats on Hetch Hetchy or May Lake: both are drinking
## water.)

const ART := "res://assets/sprites/boats/%s.png"
## region -> [art, foot position, footprint]
const SPOTS := {
	"curry_village": [["raft", Vector2(462, 562), Vector2(92, 30)]],
	"tenaya_lake": [["canoe", Vector2(2644, 606), Vector2(116, 16)], ["kayak", Vector2(2766, 712), Vector2(78, 10)]],
}
## The rafts rent in summer only; the lake is open water from summer into fall.
const SEASONS := {
	"raft": [GameClock.Season.SUMMER],
	"canoe": [GameClock.Season.SUMMER, GameClock.Season.FALL],
	"kayak": [GameClock.Season.SUMMER, GameClock.Season.FALL],
}

var art := ""
var _shape: CollisionShape2D


static func dress(region: Region) -> void:
	for spot: Array in SPOTS.get(region.region_id, []):
		var node_name := "Boat_" + str(spot[0])
		if region.entities.has_node(node_name):
			continue
		var boat := BeachedBoats.new()
		boat.name = node_name
		boat.art = spot[0]
		boat.position = spot[1]
		boat.collision_mask = 0
		var sprite := Sprite2D.new()
		sprite.name = "Sprite"
		sprite.texture = load(ART % boat.art)
		sprite.offset = Vector2(0, -sprite.texture.get_height() / 2.0)
		boat.add_child(sprite)
		var shape := CollisionShape2D.new()
		shape.name = "Collision"
		var box := RectangleShape2D.new()
		box.size = spot[2]
		shape.shape = box
		shape.position = Vector2(0, -(spot[2] as Vector2).y / 2.0)
		boat.add_child(shape)
		boat._shape = shape
		region.entities.add_child(boat)


func _ready() -> void:
	GameClock.day_started.connect(_on_day_started)
	_refresh()


func _on_day_started(_day: int, _season: int, _year: int) -> void:
	_refresh()


func _refresh() -> void:
	visible = GameClock.season in SEASONS[art]
	_shape.set_deferred("disabled", not visible)
