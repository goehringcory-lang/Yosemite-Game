class_name RiverLayers
extends RefCounted
## What goes over and under you while you're on the river or in it (RaftRide,
## SwimRide). The area past the south bank is a map of its own, drawn under
## this one: its trees stand nearer than you do, so they're lifted over you,
## and whichever of them would hide you goes faint (RaftView). A bridge's deck
## is painted flat in the ground, so a copy of it is laid over your heads.

## How near a bridge (px along the river) the deck goes over.
const DECK_NEAR := 110.0

## True while a deck's laid out near you: draw on Z_UNDER then, or it covers
## nothing.
var under := false
const Z_UNDER := -2

var _raised: Array[Region] = []
var _decks: Array[Sprite2D] = []


## For someone at [param at] (the Valley's one frame), who is [param player]
## on the map.
func tick(delta: float, world: Node, player: Node2D, at: Vector2) -> void:
	var areas: Array[Region] = world.laid_neighbors()
	areas.append(world.region)
	var shown := Rafting.on_the_beach()
	shown.append(RaftView.hull(player.global_position))
	Rafting.view.tick(delta, areas, shown)
	var up: Array[Region] = []
	for near: Region in areas:
		if near.global_position.y > player.global_position.y - 40.0 and near != world.region:
			up.append(near)
	for was: Variant in _raised:
		if is_instance_valid(was) and not was in up:
			(was as Region).entities.z_index = 0
	for near in up:
		near.entities.z_index = 1
	_raised = up
	under = false
	for bridge: Dictionary in River.bridges():
		var deck := Rect2(bridge.deck[0], bridge.deck[1], bridge.deck[2], bridge.deck[3])
		if absf(at.x - deck.get_center().x) < DECK_NEAR + deck.size.x * 0.5:
			under = true
			_cover_with(world, bridge, deck)
	if not under:
		_lift_decks()
	if Rafting.company:
		Rafting.company.under_bridge(under)


## Lays a copy of [param bridge]'s deck, cut from the ground, over the river.
func _cover_with(world: Node, bridge: Dictionary, deck: Rect2) -> void:
	for sprite: Variant in _decks:
		if is_instance_valid(sprite) and (sprite as Node).name == "Deck_" + str(bridge.id):
			return
	var area: Region = RiverThing.laid(world, bridge.ground)
	if area == null:
		return
	var ground := WaterSurface._find_ground(area)
	if ground == null or ground.texture == null:
		return
	var sprite := Sprite2D.new()
	sprite.name = "Deck_" + str(bridge.id)
	sprite.texture = ground.texture
	sprite.region_enabled = true
	sprite.centered = false
	var at := deck.position - ValleyAtlas.pos(bridge.ground)
	sprite.region_rect = Rect2((at - ground.position) / ground.scale, deck.size / ground.scale)
	sprite.scale = ground.scale
	sprite.position = at
	sprite.z_index = -1
	area.add_child(sprite)
	_decks.append(sprite)


func _lift_decks() -> void:
	for sprite: Variant in _decks:
		if is_instance_valid(sprite):
			(sprite as Node).queue_free()
	_decks.clear()


## Puts it all back, but for the trees: Rafting still has a raft to keep in sight.
func clear() -> void:
	for was: Variant in _raised:
		if is_instance_valid(was):
			(was as Region).entities.z_index = 0
	_raised.clear()
	_lift_decks()
