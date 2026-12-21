class_name TrailPasser
extends NPC
## Someone out on the trail (see TrailPassers): walks the way they were
## given, keeping to their right, steps a little further aside as they pass
## you and says hello, and walks on out of sight. In a party the rest follow
## the leader a few steps apart. Sat resting by the trail, they wait till
## you've come by (or a while), then get up and go on. Stop them and they
## say a line or two.

## Steps between one of a party and the next, along the way.
const GAP := 26.0
## This near you, they say hello (once).
const HELLO_REACH := 110.0
## This near and ahead of them, they slow and step aside.
const PASS_REACH := 48.0
## Seconds a hello stays up.
const HELLO_TIME := 2.6
## Seconds they look about at the end of an out-and-back before turning.
const TURN_PAUSE := 3.0

## Which of TrailPassers.ARCHETYPES they are.
var archetype := ""
## A child of a family (drawn smaller).
var kid := false
## The way they walk (their area's pixels), its length, and how fast.
var points := PackedVector2Array()
var length := 0.0
var speed := 48.0
## Their place in the party (0 leads) and the leader (null for the leader).
var place := 0
var leader: TrailPasser
## Where they turn back on an out-and-back (-1 for none).
var back_at := -1.0
## How far off the trail's middle they walk in the party (sideways).
var side := 0.0
## How far along they are, and seconds since they set out.
var along := 0.0
var age := 0.0
var resting := false

var _aside := 0.0
var _helloed := false
var _seen := false
var _paused := 0.0
var _turned := false
var _rest_left := 0.0
var _say: Node2D


func _ready() -> void:
	super._ready()
	# they keep to the trail; you can walk through them (and they you)
	collision_mask = 0
	collision_layer = 0
	if _sprite:
		if kid:
			PixelScale.shrink(_sprite, TrailPassers.KID_SCALE)
		else:
			LitSprites.attach_sprite(_sprite)


## Puts them [param at] along their way, walking, or sat beside it
## ([param sit]); they fade in.
func start(at: float, sit := false) -> void:
	along = clampf(at, 0.0, length)
	resting = sit
	_rest_left = TrailPassers.REST_FOR + randf_range(-8.0, 8.0)
	_put(0.0)
	if resting:
		# a few steps off the trail, packs down, facing it
		var to_side := _right_at(along)
		global_position += to_side * (30.0 + 12.0 * place)
		facing = Vector2i.UP if to_side.y > 0.5 else (Vector2i.DOWN if to_side.y < -0.5 else (Vector2i.LEFT if to_side.x > 0.0 else Vector2i.RIGHT))
		_seated = true
	_update_frame(false)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)


## Their own day: just the little things people do (blinks, glances).
func _process(delta: float) -> void:
	_idle_life(delta)


func busy() -> bool:
	return _talking


## True at the end of their way (out of sight).
func at_end() -> bool:
	return not resting and along >= length - 0.5


## True once they've gone by [param player] and are well away.
func went_by(player: Node2D) -> bool:
	if player == null:
		return true
	return (_seen or age > 25.0) and global_position.distance_to(player.global_position) > 520.0


func _physics_process(delta: float) -> void:
	age += delta
	var player := _the_player()
	if not _seen and _on_screen():
		_seen = true
	if _talking:
		velocity = Vector2.ZERO
		return
	if resting:
		_sit_about(delta, player)
		return
	if leader and is_instance_valid(leader):
		# a step or two behind whoever's ahead in the party
		if leader.resting or leader._talking or leader._paused > 0.0:
			_halt_walk()
			return
		# (and on to the end of the way, once the leader's there)
		var want := length if leader.at_end() else leader.along - GAP * place
		var go := clampf(want - along, 0.0, speed * 1.5 * delta)
		if go <= 0.01:
			_halt_walk()
			return
		along = minf(along + go, length)
	else:
		if _paused > 0.0:
			_paused -= delta
			_halt_walk()
			return
		var pace := speed
		if player and _in_the_way(player):
			pace *= 0.45
		along = minf(along + pace * delta, length)
		if back_at > 0.0 and not _turned and along >= back_at:
			_turned = true
			_paused = TURN_PAUSE
	_aside = move_toward(_aside, TrailPassers.STEP_ASIDE if player and _close(player) else 0.0, 30.0 * delta)
	_put(delta)
	_walk_time += delta
	_update_frame(true)
	if player and not _helloed and leader == null:
		_maybe_hello(player)


func _sit_about(delta: float, player: Node2D) -> void:
	if player and not _helloed and leader == null:
		_maybe_hello(player)
	if leader and is_instance_valid(leader):
		if not leader.resting:
			_rise()
		return
	if not _seen:
		return
	_rest_left -= delta
	var away: bool = player == null or global_position.distance_to(player.global_position) > 200.0
	if _rest_left <= 0.0 and away:
		_rise()


## Up, packs on, and on their way: back onto the trail in a few steps.
func _rise() -> void:
	resting = false
	_seated = false
	_aside = 30.0 + 12.0 * place - TrailPassers.KEEP_RIGHT - side
	_update_frame(false)


## Puts them on their way at [param along], keeping right of the middle.
func _put(delta: float) -> void:
	var at: Array = Travelers.point_along(points, along)
	var local: Vector2 = at[0] + _right_at(along) * (TrailPassers.KEEP_RIGHT + side + _aside)
	var region := _find_region()
	var target := region.to_global(local) if region else local
	if delta > 0.0:
		velocity = (target - global_position) / delta
		move_and_slide()
	global_position = target
	if at[1] != Vector2.ZERO:
		_face_walking(at[1])


## The way to their right at [param distance] along (the trail's heading
## turned a quarter clockwise, on the screen).
func _right_at(distance: float) -> Vector2:
	var at: Array = Travelers.point_along(points, minf(distance + 4.0, length))
	var heading: Vector2 = at[1]
	if heading == Vector2.ZERO:
		heading = (Travelers.point_along(points, maxf(distance - 4.0, 0.0))[1])
	return Vector2(-heading.y, heading.x)


func _halt_walk() -> void:
	if velocity != Vector2.ZERO:
		velocity = Vector2.ZERO
		_update_frame(false)


func _close(player: Node2D) -> bool:
	return global_position.distance_to(player.global_position) < PASS_REACH * 1.6


## True while you stand in the trail just ahead of them.
func _in_the_way(player: Node2D) -> bool:
	var ahead: Array = Travelers.point_along(points, minf(along + 20.0, length))
	var region := _find_region()
	var spot: Vector2 = region.to_global(ahead[0]) if region else ahead[0]
	return player.global_position.distance_to(spot) < PASS_REACH


func _maybe_hello(player: Node2D) -> void:
	if global_position.distance_to(player.global_position) > HELLO_REACH or not _on_screen():
		return
	if "can_act" in player and not player.can_act:
		return
	_helloed = true
	say_hello(hello_line())
	# the rest of the party smile and nod
	for other in get_parent().get_children():
		if other is TrailPasser and other.leader == self and randf() < 0.5:
			Emote.ambient(other, "glad")


## What they say passing you: their own kind of hello, or one about here.
func hello_line() -> String:
	var a: Dictionary = TrailPassers.ARCHETYPES.get(archetype, {})
	var region := _find_region()
	var here: Array = TrailPassers.AREA_HELLO.get(region.region_id if region else "", [])
	if not here.is_empty() and not kid and randf() < TrailPassers.AREA_CHANCE and not bool(a.get("snow", false)):
		return here[randi() % here.size()]
	var lines: Array = a.get("hello", ["Hello!"])
	return lines[randi() % lines.size()]


## Shows [param text] over their head for a moment, in a little bubble.
func say_hello(text: String) -> void:
	if _say and is_instance_valid(_say):
		_say.queue_free()
	_say = SayBubble.new()
	_say.text = text
	add_child(_say)
	_speaking = clampf(text.length() * TALK_PER_LETTER, TALK_MIN, TALK_MAX)
	var tween := _say.create_tween()
	tween.tween_interval(HELLO_TIME)
	tween.tween_property(_say, "modulate:a", 0.0, 0.4)
	tween.tween_callback(_say.queue_free)


## The line they say to you now and then (shown by tests).
func said_hello() -> String:
	return _say.text if _say and is_instance_valid(_say) else ""


func _on_screen() -> bool:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return true
	var extent := get_viewport_rect().size / camera.zoom
	return Rect2(camera.get_screen_center_position() - extent / 2.0, extent).grow(-8.0).has_point(global_position)


func _the_player() -> Node2D:
	if not is_instance_valid(_world):
		_world = get_tree().get_first_node_in_group("world")
	return _world.player if _world and "player" in _world else null


func interact(player: Player) -> void:
	_talking = true
	_last_emote = ""
	velocity = Vector2.ZERO
	_face(player.global_position - global_position)
	_update_frame(false)
	_hop()
	var speaker := character.display_name if character else ""
	var lines := []
	var known := Echoes.stranger_line("passer:" + archetype, Echoes.TRAIL_CHANCE)
	if known == "" and not kid:
		known = Noticed.passer_line(archetype)
	if known != "":
		lines.append({"speaker": speaker, "text": known})
	else:
		var talk: Array = TrailPassers.ARCHETYPES.get(archetype, {}).get("talk", [])
		if kid:
			talk = ["Are you a ranger? You look like a ranger.", "I saw a lizard do push-ups!", "My legs are tired but my eyes aren't."]
		if not talk.is_empty():
			lines.append({"speaker": speaker, "text": talk[randi() % talk.size()]})
	var face := Portraits.lend(speaker, TrailPassers.PORTRAIT_DIR + character.id.trim_prefix("passer_")) if character else ""
	await DialogueBox.say_to(player, lines)
	if character:
		Portraits.lend(speaker, face)
	_talking = false
	talked_to.emit()


## A word bubble with a few words in it, over someone's head, drawn like
## Emote's (an outlined cream bubble with a tail).
class SayBubble:
	extends Node2D

	const SIZE := 10
	var text := ""

	func _ready() -> void:
		position = Vector2(0, -62)
		z_index = 50

	func _draw() -> void:
		var theme := ThemeDB.get_project_theme()
		var font: Font = theme.default_font if theme and theme.default_font else ThemeDB.fallback_font
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
		var box := Rect2(Vector2(-roundf(width / 2.0) - 4.0, -12.0), Vector2(ceilf(width) + 8.0, 14.0))
		draw_rect(Rect2(box.position + Vector2(1, 1), box.size), Emote.SHADOW)
		draw_rect(box.grow(1.0), Emote.INK)
		draw_rect(box, Emote.BUBBLE)
		draw_rect(Rect2(box.position.x, box.end.y - 2.0, box.size.x, 2.0), Emote.BUBBLE_SHADE)
		# the tail, down toward their head
		for i in 3:
			draw_rect(Rect2(-1.0 - (2 - i), box.end.y + i, 2.0 + 2.0 * (2 - i), 1.0), Emote.INK if i == 2 else Emote.BUBBLE)
		draw_string(font, Vector2(box.position.x + 4.0, box.end.y - 4.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Emote.INK)
