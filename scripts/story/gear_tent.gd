class_name GearTent
extends Node2D
## Your gear tent, pitched in the grass east of the cabin at the homestead:
## a canvas wall tent with its door flaps tied back, a rope coil and a rack
## of cams hanging inside. It's pitched once you own any climbing gear.
## Walk up and press E to go in: GearTentView lays everything you've
## collected out on a tarp to look at, and to choose what goes in your gear
## bag for the next climb.
##
## Like Cabin it draws itself (its canvas is a picture made in Blender, see
## Cabin.ART), so the homestead map needs no rebuild.

## Where the middle of the tent's front stands at the homestead.
const POS := Vector2(1000, 292)
## Map decoration under the tent that gives way to it, relative to POS.
const CLEAR := Rect2(-64, -76, 128, 92)
## Its solid footprint, and how far in front of it you can reach the door.
const FOOT := Vector2(92, 26)
## Kinds of gear that mean you climb, and so need a tent for it.
const CLIMBING := ["cam", "nut", "rope", "draw", "wall", "ice"]

const INK := CampPiece.INK
const WOOD := CampPiece.WOOD
const ROPE := CampPiece.ROPE_RED
const ROPE_HI := CampPiece.ROPE_HI
const SHADOW := Color(0, 0, 0, 0.22)

var _body: StaticBody2D
var _hitbox: Area2D
var _busy := false


## Pitches the tent at the homestead (Camp.dress), clearing the plants and
## rocks the map put under it.
static func build(region: Node) -> void:
	if region.entities.has_node("GearTent"):
		return
	var area := Rect2(POS + CLEAR.position, CLEAR.size)
	var dressing: Node = region.entities.get_node_or_null("WildDressing")
	for parent: Node in [region.entities, dressing]:
		if parent == null:
			continue
		for child in parent.get_children():
			if not child is Node2D or (parent == region.entities and not str(child.name).begins_with("Dec_")):
				continue
			if area.has_point((child as Node2D).global_position if child.is_inside_tree() else (child as Node2D).position):
				child.free()
	var tent := GearTent.new()
	tent.name = "GearTent"
	tent.position = POS
	region.entities.add_child(tent)


## True once you own climbing gear (or anything already hangs at camp).
static func is_pitched() -> bool:
	if Gear.any_cached():
		return true
	for gear: GearData in Gear.GEAR:
		if gear.kind in CLIMBING and not gear.generic and Gear.count(gear.id) > 0:
			return true
	return false


func _ready() -> void:
	_body = StaticBody2D.new()
	_body.name = "Body"
	_body.collision_mask = 0
	var solid := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = FOOT
	solid.shape = rect
	solid.position = Vector2(0, -FOOT.y / 2.0)
	_body.add_child(solid)
	add_child(_body)
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 4
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	var reach := RectangleShape2D.new()
	reach.size = Vector2(FOOT.x + 8.0, 40)
	shape.shape = reach
	shape.position = Vector2(0, -10)
	_hitbox.add_child(shape)
	add_child(_hitbox)
	Gear.changed.connect(_refresh)
	Camp.changed.connect(_refresh)
	GameClock.day_started.connect(func(_day: int, _season: int, _year: int) -> void: queue_redraw())
	_refresh()


func _refresh() -> void:
	var shown := is_pitched()
	visible = shown
	if _hitbox:
		_hitbox.set_deferred("monitorable", shown)
	if _body:
		for child in _body.get_children():
			(child as CollisionShape2D).set_deferred("disabled", not shown)
	queue_redraw()


func get_prompt() -> String:
	return "Go into your gear tent"


func interact(player: Player) -> void:
	if not is_pitched() or _busy:
		return
	_busy = true
	var view := GearTentView.open(player)
	await view.closed
	_busy = false


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if not is_pitched():
		return
	# shadow on the grass
	draw_rect(Rect2(-48, -6, 100, 9), SHADOW)
	if Camp.has("tent_floor"):
		# Anderson's plank floor, and a step out front of the door
		draw_texture(Cabin.art("tent_floor"), Vector2(-49, -5))
	draw_texture(Cabin.art("gear_tent", Cabin.snowed_in()), Vector2(-60, -66))
	_inside_gear()
	_draw_twinkle()


## A twinkle over the tent while it (or its floor) is new.
func _process(delta: float) -> void:
	if not (Camp.is_new("gear_tent") or Camp.is_new("tent_floor")) or not visible:
		return
	_twinkle += delta
	if fmod(_twinkle, 0.25) < delta:
		queue_redraw()
	var scene := get_tree().get_first_node_in_group("world")
	var player: Node2D = scene.get("player") if scene else null
	if player and player.is_inside_tree() and player.global_position.distance_to(global_position) < CampPiece.SEEN_REACH + 30.0:
		Camp.mark_seen("gear_tent")
		Camp.mark_seen("tent_floor")
		Sparkle.burst(get_parent(), global_position + Vector2(0, -70), Sparkle.GLOW)
		queue_redraw()


var _twinkle := 0.0


func _draw_twinkle() -> void:
	if not (Camp.is_new("gear_tent") or Camp.is_new("tent_floor")):
		return
	var big := int(_twinkle * 4.0) % 2 == 0
	var c := Vector2(0, -74)
	var arm := 5.0 if big else 4.0
	draw_rect(Rect2(c + Vector2(-1, -arm - 1), Vector2(3, arm * 2 + 3)), INK)
	draw_rect(Rect2(c + Vector2(-arm - 1, -1), Vector2(arm * 2 + 3, 3)), INK)
	draw_rect(Rect2(c + Vector2(0, -arm), Vector2(1, arm * 2 + 1)), CampPiece.FLAME_HI)
	draw_rect(Rect2(c + Vector2(-arm, 0), Vector2(arm * 2 + 1, 1)), CampPiece.FLAME_HI)


## What you see through the door: a coiled rope on a peg and a run of cams
## in their colors, from what's in the tent right now.
func _inside_gear() -> void:
	draw_line(Vector2(-9, -34), Vector2(9, -34), WOOD, 1.0)
	if Gear.have("rope") > 0:
		draw_arc(Vector2(-4, -27), 5.0, 0.0, TAU, 12, ROPE, 2.0)
		draw_arc(Vector2(-4, -27), 2.0, 0.0, TAU, 8, ROPE_HI, 1.0)
	var x := 3.0
	for id: String in Gear.of_kind("cam"):
		if Gear.count(id) <= 0 or x > 9.0:
			continue
		var gear := Gear.get_gear(id)
		draw_rect(Rect2(x, -33, 1, 6), Color("93918f"))
		draw_rect(Rect2(x, -27, 1, 2), gear.color)
		x += 2.0
