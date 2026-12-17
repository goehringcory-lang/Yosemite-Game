class_name RedFlashlight
extends Node2D
## A red flashlight in the hand of someone on the night sky program
## (AstronomyProgram): after dark from the gathering until they go in, a
## dim red lens and a small red pool on the ground. Red keeps everyone's
## night vision (the eye's rods hardly see deep red), so the program carries
## these instead of lanterns. Added to each of its Travelers.

const LENS := Color(2.0, 0.35, 0.25)
const FROM := 20 * 60 + 15

var _light: NightLight
var _npc: NPC


func _ready() -> void:
	_npc = get_parent() as NPC
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add
	z_index = 1
	_light = NightLight.new()
	_light.strength = 0.32
	_light.radius = 26.0
	_light.halo = 0.25
	_light.outdoor_only = true
	add_child(_light)
	_light.color = Color(1.0, 0.18, 0.12)
	_light.position = Vector2(0, 10)


func _process(_delta: float) -> void:
	var on := (GameClock.minutes >= FROM or GameClock.minutes < 4 * 60) and PlayerHeadlamp.darkness(get_tree()) > 0.3
	visible = on
	if not on or _npc == null:
		return
	# held at the side, a little forward of the way they face
	var f: Vector2i = _npc.facing
	position = Vector2(7 if f != Vector2i.LEFT else -7, -16) if f != Vector2i.UP else Vector2(6, -18)
	z_index = -1 if f == Vector2i.UP else 1
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-1, -1, 2, 2), LENS)
