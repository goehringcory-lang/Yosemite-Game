class_name PlayerLaser
extends Node
## Your green laser pointer (gear "green_laser", Dara Whitlow's reward for
## the dark-sky readings). Outdoors, press the laser key (K, or LT on a pad)
## and you stop, raise your arm and switch it on: a bright green beam from
## your hand up across the screen into the sky (LaserBeam). The walk keys,
## or either stick, sweep it across the sky; it only points up (never at a
## face, a plane is the sky's business and not yours). Press the key again,
## Esc, Talk or the pad's B to put it away; hold the key and let go to
## switch it off as you let go.
##
## At night it's a crisp green line with a soft glow; by day the air hardly
## shows it (a faint stub at your hand). Indoors it won't come on. People
## standing near look up at it: now and then someone lights up (an emote).
## Lives on the Player, like the headlamp (PlayerHeadlamp).

const GEAR_ID := "green_laser"
## The beam's sweep: radians a second at full tilt, and how far from
## straight up it may lean (about 45 degrees either side: up into the sky,
## never flat across the ground at things and people).
const SWEEP := 1.05
const LEAN := 0.8
## Holding the key longer than this before letting go switches it off
## when you let go (hold-to-shine); a quick tap leaves it on.
const HOLD := 0.35
## How far (world pixels) people notice, and seconds between their "Ooh"s.
const NOTICE := 160.0
const OOH_EVERY := 20.0
const MESSAGES := {
	"none": "You don't have a laser pointer.",
	"indoors": "Not indoors. Take it outside, after dark.",
	"day": "In daylight you can hardly see the beam.",
}

var player: Player
## Switched on, and the beam's angle (radians; straight up is -PI/2).
var on := false
var angle := -PI / 2.0
var beam: LaserBeam

var _held := 0.0
var _holding := false
var _ooh_at := -100.0
var _said_day := false


func _init(owner_player: Player) -> void:
	player = owner_player
	name = "Laser"


func owned() -> bool:
	return Gear.count(GEAR_ID) > 0


## Why it can't come on here now, or "": "none", "indoors".
func blocked() -> String:
	if not owned():
		return "none"
	if PlayerHeadlamp.darkness(get_tree()) < 0.0:
		return "indoors"
	return ""


func _unhandled_input(event: InputEvent) -> void:
	if on:
		if event.is_action_pressed("laser") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact") \
				or (event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B):
			get_viewport().set_input_as_handled()
			switch_off()
		elif event.is_action_released("laser") and _holding:
			_holding = false
			if _held > HOLD:
				switch_off()
		return
	if event.is_action_pressed("laser") and _free():
		get_viewport().set_input_as_handled()
		var why := blocked()
		if why != "":
			get_tree().call_group("hud", "show_message", MESSAGES[why])
			return
		switch_on()
		_holding = true
		_held = 0.0


## Free to take it out: walking about, not in a menu, scene or conversation.
func _free() -> bool:
	var world := get_tree().get_first_node_in_group("world")
	if player == null or not player.can_act or (world and world.get("_busy")):
		return false
	return get_tree().get_nodes_in_group("dialogue_box").is_empty()


func switch_on() -> void:
	if on:
		return
	on = true
	player.can_act = false
	player.velocity = Vector2.ZERO
	angle = -PI / 2.0 + (0.35 if player.facing == Vector2i.RIGHT else (-0.35 if player.facing == Vector2i.LEFT else 0.0))
	if beam == null or not is_instance_valid(beam):
		beam = LaserBeam.new()
		beam.name = "PlayerLaserBeam"
		LaserBeam.sky_layer(player).add_child(beam)
	beam.level = 0.0
	beam.visible = true
	Sound.play("headlamp_click", -4.0, 0.03, 1.5)
	if LaserBeam.night_level(get_tree()) < 0.3 and not _said_day:
		_said_day = true
		get_tree().call_group("hud", "show_message", MESSAGES.day)


## Puts it away; [param free] false when something else has taken hold of
## you (a conversation, sleep), which hands control back itself.
func switch_off(free := true) -> void:
	if not on:
		return
	on = false
	_holding = false
	player.clear_pose()
	if free:
		player.can_act = true
	Sound.play("headlamp_click", -4.0, 0.03, 1.2)


func _process(delta: float) -> void:
	if beam and is_instance_valid(beam) and not on:
		beam.level = move_toward(beam.level, 0.0, delta * 6.0)
		beam.visible = beam.level > 0.0
	if not on:
		return
	if _holding:
		_held += delta
	# gone indoors, asleep, or something else took hold of you
	if player._asleep or not get_tree().get_nodes_in_group("dialogue_box").is_empty():
		switch_off(false)
		return
	if PlayerHeadlamp.darkness(get_tree()) < 0.0:
		switch_off()
		return
	_aim(delta)
	var night := LaserBeam.night_level(get_tree())
	beam.level = move_toward(beam.level, night, delta * 5.0)
	beam.angle = angle
	beam.origin = hand()
	beam.length = LaserBeam.LENGTH
	# arm up, facing the way you point
	player.facing = Vector2i.UP if absf(angle + PI / 2.0) < 0.6 else (Vector2i.RIGHT if cos(angle) > 0.0 else Vector2i.LEFT)
	player.pose("arms_up" if player.facing == Vector2i.UP else "reach", 0.2)
	if night > 0.5:
		_notice()


## The walk keys or a stick lean the beam left and right; a stick pushed
## up-and-over points it straight where the stick points.
func _aim(delta: float) -> void:
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if stick.length() > 0.5 and stick.y < 0.2:
		angle = lerp_angle(angle, stick.angle(), clampf(delta * 10.0, 0.0, 1.0))
	elif move.x != 0.0:
		angle += move.x * SWEEP * delta
	elif move.y < -0.5:
		angle = lerp_angle(angle, -PI / 2.0, clampf(delta * 3.0, 0.0, 1.0))
	angle = clampf(angle, -PI / 2.0 - LEAN, -PI / 2.0 + LEAN)


## Where the beam leaves your hand (world pixels): raised above your head,
## a little to the side you're pointing.
func hand() -> Vector2:
	var at := player.sprite.global_position if player.sprite else player.global_position
	var side := clampf(cos(angle) * 8.0, -7.0, 7.0)
	return at + Vector2(side, -40.0 if player.facing == Vector2i.UP else -32.0)


## People nearby look up at the beam; now and then one says "Ooh."
func _notice() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _ooh_at < OOH_EVERY:
		return
	for node in get_tree().get_nodes_in_group("talkers"):
		if node is NPC and is_instance_valid(node) and (node as NPC).visible \
				and (node as NPC).global_position.distance_to(player.global_position) < NOTICE:
			_ooh_at = now
			Emote.pop(node, "sparkle")
			return
