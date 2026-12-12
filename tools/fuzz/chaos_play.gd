extends Node
## Plays the game the way a restless player does, to find soft locks and
## errors the scripted tests miss: walks up to random things and presses
## them, mashes every button (keys and gamepad mixed), opens menus over
## whatever is going on, looks away from the window, saves and loads at odd
## moments, sleeps, and jumps between areas. Every so often it lets go of
## everything and mashes only Accept and Cancel: a game that never gives the
## player back control after that is stuck, and the state is printed.
##
##   godot --headless --path . res://tools/fuzz/chaos_play.tscn -- seed=3 steps=600
##
## Look for "STUCK" and "ODD" lines, and ERROR / SCRIPT ERROR lines, in the
## output. Exit code is the number of stuck states found.

const SAVE_PATH := "user://chaos_save.json"
const SETTINGS_PATH := "user://chaos_settings.cfg"

const ACTIONS := [
	"move_up", "move_down", "move_left", "move_right", "use_tool", "assist",
	"gift", "interact", "run", "slack_jump", "tab_next", "tab_previous", "map",
	"journal", "quests", "backpack", "press_book", "wildlife", "logbook",
	"camera", "climb_swap", "climb_rope", "climb_rack", "climb_rest", "pause",
	"skip_lesson", "ui_accept", "ui_cancel", "ui_up", "ui_down", "ui_left", "ui_right",
]

var rng := RandomNumberGenerator.new()
var world: Node
var stuck := 0
var steps := 400
var region_hops := true
var log_steps := false
var _held: Array[InputEvent] = []


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	rng.seed = int(args.get("seed", "1"))
	steps = int(args.get("steps", "400"))
	region_hops = args.get("hops", "1") == "1"
	log_steps = args.get("log", "0") == "1"
	Engine.time_scale = float(args.get("speed", "3"))
	await get_tree().process_frame
	Settings.path = SETTINGS_PATH.replace(".cfg", "_%d.cfg" % rng.seed)
	Settings.load_settings()
	Settings.reset_defaults()
	Settings.pause_away = true
	SaveManager.save_path = SAVE_PATH.replace(".json", "_%d.json" % rng.seed)
	for n in range(1, SaveManager.SLOTS + 1):
		SaveManager.delete_slot(n)
	await _new_world()
	for step in steps:
		if log_steps:
			print("step %d" % step)
		await _one_step(step)
		if step % 25 == 24:
			await _recover("step %d" % step)
	await _recover("end")
	_release_all()
	get_tree().paused = false
	print("\nchaos seed %d: %d stuck state(s)" % [rng.seed, stuck])
	SaveManager.delete_save()
	get_tree().quit(stuck)


## Never let the mashing pick Quit or Quit to title (they'd end the run).
func _process(_delta: float) -> void:
	var pm := get_tree().get_first_node_in_group("pause_menu") as PauseMenu
	if pm:
		pm._confirm_quit = false


func _new_world() -> void:
	if world and is_instance_valid(world):
		world.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	get_tree().paused = false
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	for i in 4:
		await get_tree().process_frame


func _player() -> Player:
	return world.player if world and is_instance_valid(world) else null


func _event_for(action: String, pad: bool) -> InputEvent:
	var events := InputMap.action_get_events(action)
	var best: InputEvent = null
	for e in events:
		var is_pad := e is InputEventJoypadButton or e is InputEventJoypadMotion
		if is_pad == pad:
			best = e
			break
	if best == null and not events.is_empty():
		best = events[0]
	if best == null:
		var act := InputEventAction.new()
		act.action = action
		best = act
	return best.duplicate()


func _press(e: InputEvent, pressed: bool) -> void:
	var ev := e.duplicate()
	if ev is InputEventJoypadMotion:
		var m := ev as InputEventJoypadMotion
		m.axis_value = (1.0 if m.axis_value >= 0 else -1.0) if pressed else 0.0
	elif "pressed" in ev:
		ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _release_all() -> void:
	for e in _held:
		_press(e, false)
	_held.clear()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _tap(action: String, pad := false, hold := 1) -> void:
	var e := _event_for(action, pad)
	_press(e, true)
	await _frames(hold)
	_press(e, false)
	await get_tree().process_frame


func _one_step(step: int) -> void:
	var p := _player()
	if p == null:
		await _new_world()
		return
	var roll := rng.randf()
	var pad := rng.randf() < 0.4
	if roll < 0.18:
		await _walk_to_thing()
		await _tap("interact", pad)
	elif roll < 0.48:
		# mash: a burst of random presses, some held over the next ones
		for i in rng.randi_range(3, 12):
			var action: String = ACTIONS[rng.randi() % ACTIONS.size()]
			var e := _event_for(action, rng.randf() < 0.4)
			_press(e, true)
			if rng.randf() < 0.3:
				_held.append(e)
			else:
				await _frames(rng.randi_range(0, 3))
				_press(e, false)
			await _frames(rng.randi_range(0, 4))
		if rng.randf() < 0.6:
			_release_all()
	elif roll < 0.62:
		# walk somewhere for a while
		var dir: String = ["move_up", "move_down", "move_left", "move_right"][rng.randi() % 4]
		var e := _event_for(dir, pad)
		_press(e, true)
		if rng.randf() < 0.5:
			await _tap("run", pad)
		await _frames(rng.randi_range(10, 60))
		_press(e, false)
	elif roll < 0.68:
		# look away from the window, then come back and press something
		var away := get_tree().get_first_node_in_group("look_away") as LookAway
		if away:
			away.away()
			await _frames(3)
			away._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
			await _tap(ACTIONS[rng.randi() % ACTIONS.size()], pad)
	elif roll < 0.74:
		# save mid-whatever, in any slot
		SaveManager.slot = rng.randi_range(1, SaveManager.SLOTS)
		var ok := SaveManager.save_game()
		if not ok:
			print("ODD  step %d: save failed (%s)" % [step, _state()])
	elif roll < 0.78:
		# load: the game as the title's Load would start it
		var n := rng.randi_range(1, SaveManager.SLOTS)
		if SaveManager.slot_used(n):
			_release_all()
			SaveManager.slot = n
			print("     step %d: loading slot %d" % [step, n])
			# as the pause menu's Quit to title and then Load would
			SaveManager.clear_pending()
			SaveManager._fresh = false
			NewGame.reset_all()
			await _new_world()
	elif roll < 0.82:
		GameClock.advance_minutes(rng.randi_range(30, 240))
	elif roll < 0.85:
		if world.has_method("sleep") and not world._busy:
			world.sleep()
			await _frames(rng.randi_range(0, 30))
			await _tap(ACTIONS[rng.randi() % ACTIONS.size()], pad)
	elif roll < 0.90 and region_hops:
		await _hop()
	else:
		await _frames(rng.randi_range(5, 40))


func _hop() -> void:
	if world._busy:
		return
	var ids: Array = []
	for hub in ParkAtlas.HUBS:
		ids.append(hub.arrival_region if hub.arrival_region != "" else hub.id)
	if ids.is_empty():
		return
	var id: String = ids[rng.randi() % ids.size()]
	if not ResourceLoader.exists("res://scenes/regions/%s.tscn" % id):
		return
	var minutes := 20 if rng.randf() < 0.5 else 0
	world.go_to_region(id, "arrival", minutes, {"title": "x"} if minutes > 0 else {})
	# keep pressing things under the fade
	for i in rng.randi_range(0, 8):
		await _tap(ACTIONS[rng.randi() % ACTIONS.size()], rng.randf() < 0.5)


func _walk_to_thing() -> void:
	var p := _player()
	var region: Node = world.region
	if region == null or not p.can_act:
		return
	var things: Array = []
	for area: Area2D in region.find_children("*", "Area2D", true, false):
		if area.collision_layer & 4 == 0:
			continue
		var target := area.get_parent()
		if target and target.has_method("interact") and target is Node2D and target.is_visible_in_tree():
			things.append(area)
	if things.is_empty():
		return
	var area: Area2D = things[rng.randi() % things.size()]
	p.global_position = area.global_position + Vector2(0, 20)
	p.facing = Vector2i.UP
	p.interaction_area.position = Vector2(p.facing) * 24.0
	if log_steps:
		print("     at %s (%s)" % [area.get_parent().name, area.get_parent().get_script().resource_path.get_file() if area.get_parent().get_script() else ""])
	await _frames(3)


## What's holding the player: the UI that's up and the flags that freeze them.
func _state() -> String:
	var p := _player()
	if p == null:
		return "no player"
	var bits: Array[String] = []
	bits.append("region=%s" % (world.region.region_id if world.region else "?"))
	bits.append("can_act=%s busy=%s tree_paused=%s clock_paused=%s" % [p.can_act, world._busy, get_tree().paused, GameClock.paused])
	for group in ["dialogue_box", "pause_menu", "look_away", "problem_report", "hud"]:
		for n in get_tree().get_nodes_in_group(group):
			if n is PauseMenu and (n as PauseMenu).is_open():
				bits.append("pause_menu open page=%d" % (n as PauseMenu).page())
			elif n is LookAway and (n as LookAway).is_holding():
				bits.append("look_away holding")
			elif n is DialogueBox:
				bits.append("dialogue_box %s" % n.name)
	if world.park_map and world.park_map.is_open():
		bits.append("park_map open")
	# any CanvasLayer showing over the world that isn't the HUD
	for n in world.get_children() + get_tree().root.get_children():
		if n is CanvasLayer and n.visible and n != world.hud and n.get_script():
			var shown := false
			for c in n.get_children():
				if c is CanvasItem and c.visible:
					shown = true
					break
			if shown:
				bits.append("layer %s(%s)" % [n.name, n.get_script().resource_path.get_file()])
	return ", ".join(bits)


## Lets go of everything and mashes only Accept and Cancel (and Start), as a
## player trying to get back to walking would. The player should be able to
## walk again within a while.
func _recover(where: String) -> void:
	_release_all()
	for i in 240:
		var p := _player()
		if p and p.can_act and not world._busy and not get_tree().paused and not world._dialogue_open() \
				and not (world.park_map and world.park_map.is_open()):
			var pm := get_tree().get_first_node_in_group("pause_menu") as PauseMenu
			if pm == null or not pm.is_open():
				if i > 0 and log_steps:
					print("     recovered after %d presses" % i)
				_check_consistent(where)
				return
		var action: String = ["ui_accept", "ui_cancel", "ui_accept", "pause", "interact"][i % 5]
		await _tap(action, i % 7 < 3, 2)
		await _frames(4)
	stuck += 1
	print("STUCK at %s: %s" % [where, _state()])
	# get out of it so the run goes on
	await _new_world()


## Free to walk: the clock should be running and nothing paused.
func _check_consistent(where: String) -> void:
	if GameClock.paused:
		print("ODD  at %s: player free but GameClock.paused (%s)" % [where, _state()])
	if get_tree().paused:
		print("ODD  at %s: player free but tree paused (%s)" % [where, _state()])
