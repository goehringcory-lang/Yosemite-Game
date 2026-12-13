extends Node
## Your headlamp after dark (PlayerHeadlamp): standing about when night
## falls you put it on (hands, over the head, a click) and its beam lies
## ahead of you, turning as you walk; walking, it goes on without stopping
## you after a few seconds; it clicks off indoors and on again outside with
## no second put-on; at dawn it clicks off and comes off; a save loaded at
## night has it on already; no headlamp, no light; and the lamp finds your
## head on any sheet.
## Run: godot --headless --path . res://tests/headlamp_test.tscn
## Exit code is the number of failed checks.

var failures := 0
var world: Node
var player: Player
var lamp: PlayerHeadlamp


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://headlamp_test_save.json"
	SaveManager.delete_save()
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	player = world.player
	lamp = player.headlamp
	GameClock.paused = true
	check(lamp != null, "the player has a headlamp slot")
	await test_no_headlamp()
	Gear.add("headlamp")
	await test_put_on()
	await test_beam_follows()
	await test_indoors()
	await test_dawn()
	await test_walking()
	await test_snap_and_sleep()
	test_head_finder()
	SaveManager.delete_save()
	get_tree().quit(failures)


func _set_hour(hour: float) -> void:
	GameClock.minutes = int(hour * 60.0)
	# let DayNight's tint catch up
	for i in 8:
		await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _secs(s: float) -> void:
	var until := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


func _stand() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "run"]:
		Input.action_release(a)
	player.can_act = true
	player.velocity = Vector2.ZERO
	await _frames(4)


func test_no_headlamp() -> void:
	await _stand()
	await _set_hour(12.0)
	lamp.snap()
	check(not lamp.owned(), "you start without a headlamp")
	await _set_hour(22.5)
	await _secs(0.5)
	check(PlayerHeadlamp.darkness(get_tree()) >= PlayerHeadlamp.ON_DARK, "10:30 PM is dark enough (%.2f)" % PlayerHeadlamp.darkness(get_tree()))
	check(not lamp.worn and lamp.level == 0.0 and not lamp.beam.visible, "no headlamp, no light at night")
	await _set_hour(12.0)


func test_put_on() -> void:
	await _stand()
	await _set_hour(12.0)
	lamp.snap()
	check(not lamp.worn and lamp.level == 0.0, "by day it's off and not on your head")
	player.facing = Vector2i.UP
	await _set_hour(22.5)
	await _frames(3)
	check(lamp.anim == "put_on", "night falls standing about: you put it on (%s)" % lamp.anim)
	check(player.facing == Vector2i.DOWN, "facing away, you turn round to do it")
	check(player.hold_still > 0.0, "you hold still while you do")
	var saw_reach := false
	var saw_up := false
	var clicked_at := -1.0
	var start := Time.get_ticks_msec()
	while lamp.anim != "" and Time.get_ticks_msec() - start < 3000:
		var col: int = player.sprite.frame % player.sprite.hframes
		if col == CharacterSheet.Col.REACH:
			saw_reach = true
		if col == CharacterSheet.Col.ARMS_UP:
			saw_up = true
		if lamp.on and clicked_at < 0.0:
			clicked_at = lamp.anim_t
		await get_tree().process_frame
	check(saw_reach and saw_up, "hands out with it, then up over your head (reach %s, up %s)" % [saw_reach, saw_up])
	check(clicked_at >= PlayerHeadlamp.PUT_SETTLE - 0.05, "it clicks on once it's on your head (%.2f s)" % clicked_at)
	check(lamp.worn and lamp.on, "on your head and on")
	await _secs(0.4)
	check(lamp.level > 0.6 and lamp.beam.visible, "the beam is shining (%.2f)" % lamp.level)
	check(player.headlamp_level() == lamp.level, "headlamp_level reads the beam")
	check(lamp.beam.texture == HeadlampBeam.cone_texture(), "a beam ahead, not a round glow")


func test_beam_follows() -> void:
	await _stand()
	Input.action_press("move_right")
	await _secs(0.5)
	Input.action_release("move_right")
	await _stand()
	var d := lamp.direction()
	if LitSprites.active():
		var air := world.get_node("ValleyAir") as ValleyAir
		var beam: Vector4 = air._mat.get_shader_parameter("beam")
		check(air.visible and beam.z > 0.0 and air._mat.get_shader_parameter("lamp") > 0.0, "air scattering turns with the lamp")
	check(d.x > 0.9, "walking right, the beam swings to point right (%s)" % d)
	check(lamp.beam.gi_spot().x > player.global_position.x + 40.0, "its light lands ahead of you, not round you")
	player.facing = Vector2i.LEFT
	await _secs(0.4)
	check(lamp.direction().x < -0.9, "turning to face left, it follows (%s)" % lamp.direction())


func test_indoors() -> void:
	var tint := NightLight.world_tint(get_tree())
	tint.visible = false # what going indoors does to the world's night tint
	await _frames(4)
	check(PlayerHeadlamp.darkness(get_tree()) < 0.0, "indoors reads as indoors")
	check(lamp.worn and not lamp.on, "indoors it clicks off but stays on your head")
	await _secs(0.4)
	check(lamp.level == 0.0 and not lamp.beam.visible, "no beam in a lamplit room")
	tint.visible = true
	await _frames(4)
	check(lamp.on and lamp.anim == "", "outside again it clicks on, no second put-on")


func test_dawn() -> void:
	await _stand()
	await _set_hour(9.0)
	await _frames(3)
	check(not lamp.on, "morning: it clicks off")
	check(lamp.anim == "take_off", "and comes off (%s)" % lamp.anim)
	await _secs(0.8)
	check(not lamp.worn and lamp.anim == "", "off your head by the end")


func test_walking() -> void:
	await _stand()
	player.collision_mask = 0
	Input.action_press("move_right")
	await _frames(4)
	await _set_hour(22.5)
	await _secs(1.0)
	check(not lamp.worn and lamp.anim == "", "walking as night falls, you aren't stopped")
	await _secs(PlayerHeadlamp.WAIT_FOR_PAUSE)
	check(lamp.worn and lamp.on and lamp.anim == "", "a few seconds on, it goes on as you walk")
	check(player.hold_still == 0.0, "...without holding you up")
	Input.action_release("move_right")
	await _stand()


func test_snap_and_sleep() -> void:
	await _set_hour(12.0)
	lamp.snap()
	check(not lamp.worn, "snapped by day: off")
	await _set_hour(22.5)
	lamp.snap()
	check(lamp.worn and lamp.on and lamp.anim == "" and lamp.level > 0.5, "a save loaded at night: on already, no animation")
	player.lie_down(true)
	await _frames(3)
	check(not lamp.worn and lamp.level == 0.0, "into bed it comes off")
	player.lie_down(false)
	await _set_hour(12.0)


func test_head_finder() -> void:
	var sheet: Texture2D = player.sprite.texture
	var cols := CharacterSheet.columns(sheet)
	for row in 4:
		var head := lamp._head(sheet, row * cols)
		check(head.x >= 0 and head.x < 8 and head.y < head.z and head.z - head.y >= 6,
			"row %d: the head is found at the top of the frame (%s)" % [row, head])
