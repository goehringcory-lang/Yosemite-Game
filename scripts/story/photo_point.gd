class_name PhotoPoint
extends Node2D
## The photo point at a restoration site (Restoration.SITES): a rebar stake
## with a tag, where the crew takes the same picture of the site every year
## to see what's changing. Reading it says how the site looks today, and,
## once the work is done, what it's waiting on. Repeat photography from a
## fixed stake is how real restoration crews keep track.

var site_id := ""
var _hitbox: Area2D


func _ready() -> void:
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 4
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(24, 24)
	shape.shape = rect
	shape.position = Vector2(0, -8)
	_hitbox.add_child(shape)
	add_child(_hitbox)


func get_prompt() -> String:
	return "Read: Photo Point"


func title() -> String:
	return "Photo Point: %s" % str(Restoration.get_site(site_id).get("title", ""))


## What the tag and the view say today.
func read_text() -> String:
	var lines := PackedStringArray()
	lines.append("A rebar stake with a numbered tag. Every year the crew stands here and takes the same picture.")
	lines.append(Restoration.photo_text(site_id))
	var progress := Restoration.work_progress(site_id)
	var now := Restoration.stage(site_id)
	if now == Restoration.Stage.DAMAGED and progress.x > 0:
		lines.append("Work done so far: %d of %d." % [progress.x, progress.y])
	var next := Restoration.next_stage_text(site_id)
	if next != "":
		lines.append("Next look: %s." % next)
	return "\n\n".join(lines)


func interact(_player: Player) -> void:
	get_tree().call_group("hud", "show_info", title(), read_text())


func _draw() -> void:
	draw_set_transform(Vector2(0, 0), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 6.0, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(-1, -16, 3, 16), Color("6b4a32"))
	draw_rect(Rect2(-1, -16, 1, 16), Color("8a6446"))
	draw_rect(Rect2(-4, -14, 8, 5), Color("c9c4b8"))
	draw_rect(Rect2(-3, -13, 6, 1), Color("5f5a52"))
	draw_rect(Rect2(-3, -11, 4, 1), Color("5f5a52"))
