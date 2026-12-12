extends Node
## Starts each minigame screen the way its spot in the world does, then
## plays it like a restless player: mashes every button (keys and pad), holds
## some, looks away from the window, presses the menu keys over it. Then it
## lets go and only mashes Accept / Cancel / Start, as someone trying to get
## out would. After each screen, the player should be free to walk with the
## clock running and nothing left over the world.
##
##   godot --headless --path . res://tools/fuzz/chaos_minigames.tscn -- seed=1 only=ski
##
## Prints "STUCK" (never got out) and "ODD" (got out, but in a bad state).

const ACTIONS := [
	"move_up", "move_down", "move_left", "move_right", "use_tool", "assist",
	"gift", "interact", "run", "slack_jump", "tab_next", "tab_previous", "map",
	"journal", "quests", "backpack", "press_book", "wildlife", "logbook",
	"camera", "climb_swap", "climb_rope", "climb_rack", "climb_rest", "pause",
	"skip_lesson", "ui_accept", "ui_cancel", "ui_up", "ui_down", "ui_left", "ui_right",
]
const ROUTES := ["firefall_slab", "the_nose", "midnight_lightning", "astroman", "glacier_point_apron", "cathedral_peak"]

var rng := RandomNumberGenerator.new()
var world: Node
var problems := 0
var _held: Array[InputEvent] = []
var _root_before: Array[Node] = []


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	rng.seed = int(args.get("seed", "1"))
	var only: String = args.get("only", "")
	var rounds := int(args.get("rounds", "2"))
	Engine.time_scale = float(args.get("speed", "2"))
	await get_tree().process_frame
	Settings.path = "user://chaos_mini_settings_%d.cfg" % rng.seed
	Settings.load_settings()
	Settings.reset_defaults()
	SaveManager.save_path = "user://chaos_mini_%d.json" % rng.seed
	SaveManager.delete_save()
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	for i in 4:
		await get_tree().process_frame
	var kinds := ["climb", "ski", "slackline", "cables", "volleyball", "fishing", "viewer"]
	for r in rounds:
		for kind: String in kinds:
			if only != "" and kind != only:
				continue
			await _run(kind, r)
	print("\nchaos minigames seed %d: %d problem(s)" % [rng.seed, problems])
	get_tree().paused = false
	get_tree().quit(problems)


## Never let the mashing pick Quit or Quit to title (they'd end the run).
func _process(_delta: float) -> void:
	var pm := get_tree().get_first_node_in_group("pause_menu") as PauseMenu
	if pm:
		pm._confirm_quit = false


func _start(kind: String) -> void:
	var p: Player = world.player
	var region: Node = world.region
	match kind:
		"climb":
			var start := ClimbStart.new()
			start.route = load("res://data/routes/%s.tres" % ROUTES[rng.randi() % ROUTES.size()])
			region.add_child(start)
			start.climb(p)
		"ski":
			var lift := SkiLift.new()
			region.add_child(lift)
			p.can_act = false
			lift.ride(p)
		"slackline":
			var spot := SlacklineSpot.new()
			region.add_child(spot)
			p.can_act = false
			spot.walk(p)
		"cables":
			var game := CablesMinigame.new()
			get_tree().root.add_child(game)
			p.can_act = false
			GameClock.paused = true
			game.start("quiet")
			var done := func() -> void:
				await game.finished
				game.queue_free()
				GameClock.paused = false
				p.can_act = true
			done.call()
		"volleyball":
			var court := VolleyballCourt.new()
			region.add_child(court)
			p.can_act = false
			var run := func() -> void:
				await court.play(p)
				p.can_act = true
			run.call()
		"fishing":
			var game := FishingMinigame.new()
			get_tree().root.add_child(game)
			p.can_act = false
			GameClock.paused = true
			var fish := Fishing.get_fish("rainbow_trout")
			game.start(fish, -1, {})
			var done := func() -> void:
				await game.finished
				GameClock.paused = false
				p.can_act = true
				game.queue_free()
			done.call()
		"viewer":
			var viewer := ScenicViewer.new()
			region.add_child(viewer)
			viewer.interact(p)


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


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _tap(action: String, pad := false, hold := 1) -> void:
	var e := _event_for(action, pad)
	_press(e, true)
	await _frames(hold)
	_press(e, false)
	await get_tree().process_frame


func _release_all() -> void:
	for e in _held:
		_press(e, false)
	_held.clear()


func _run(kind: String, round_n: int) -> void:
	_root_before = get_tree().root.get_children()
	var p: Player = world.player
	p.can_act = true
	GameClock.paused = false
	print("== %s round %d" % [kind, round_n])
	_start(kind)
	await _frames(10)
	var frames := 0
	var limit := rng.randi_range(200, 900)
	while frames < limit:
		var r := rng.randf()
		if r < 0.05:
			var away := get_tree().get_first_node_in_group("look_away") as LookAway
			if away:
				away.away()
				await _frames(2)
				away._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
				await _tap("ui_accept", rng.randf() < 0.5)
		elif r < 0.12:
			await _tap(["pause", "journal", "map", "camera", "backpack"][rng.randi() % 5], rng.randf() < 0.5)
		else:
			var action: String = ACTIONS[rng.randi() % ACTIONS.size()]
			var e := _event_for(action, rng.randf() < 0.4)
			_press(e, true)
			if rng.randf() < 0.25:
				_held.append(e)
			else:
				await _frames(rng.randi_range(0, 8))
				_press(e, false)
			if rng.randf() < 0.1:
				_release_all()
		await _frames(rng.randi_range(0, 3))
		frames += 4
	_release_all()
	await _recover(kind)


func _screen_left() -> Array[String]:
	var out: Array[String] = []
	for n in get_tree().root.get_children():
		if n in _root_before or n.is_queued_for_deletion():
			continue
		out.append("%s(%s)" % [n.name, n.get_script().resource_path.get_file() if n.get_script() else n.get_class()])
	return out


func _free() -> bool:
	var p: Player = world.player
	var pm := get_tree().get_first_node_in_group("pause_menu") as PauseMenu
	return p.can_act and not world._busy and not get_tree().paused and not world._dialogue_open() \
			and (pm == null or not pm.is_open()) and not world.park_map.is_open() and _screen_left().is_empty()


func _state() -> String:
	var p: Player = world.player
	var pm := get_tree().get_first_node_in_group("pause_menu") as PauseMenu
	var la := get_tree().get_first_node_in_group("look_away") as LookAway
	return "can_act=%s busy=%s tree_paused=%s clock_paused=%s dialogue=%s pause_menu=%s look_away=%s map=%s left=%s" % [
		p.can_act, world._busy, get_tree().paused, GameClock.paused, world._dialogue_open(),
		pm.is_open() if pm else false, la.is_holding() if la else false, world.park_map.is_open(), _screen_left()]


func _recover(kind: String) -> void:
	for i in 3000:
		if _free():
			await _frames(30)
			if not _free():
				continue
			print("     out after %d presses" % i)
			if GameClock.paused:
				problems += 1
				print("ODD  %s: player free but the clock is stopped (%s)" % [kind, _state()])
			return
		# mostly Cancel/Start (getting out), some Accept (through the cards),
		# and some steering, as the minigames want
		var action: String = ["ui_cancel", "ui_accept", "pause", "ui_cancel", "move_up", "interact", "ui_accept", "move_right", "move_left"][rng.randi() % 9]
		await _tap(action, rng.randf() < 0.4, rng.randi_range(1, 6))
		await _frames(2)
	problems += 1
	print("STUCK %s: %s" % [kind, _state()])
	for n in get_tree().root.get_children():
		if n is SkiMinigame:
			var st: SkiState = n.state
			print("     ski phase=%d y=%.1f/%.1f speed=%.2f angle=%.2f status=%d x=%.1f center=%.1f" % [n._phase, st.y, st.run.length, st.speed, st.angle, st.status, st.x, st.center(st.y)])
	# clean up so the next screen can run
	for n in get_tree().root.get_children():
		if not n in _root_before:
			n.queue_free()
	get_tree().paused = false
	GameClock.paused = false
	world.player.can_act = true
	for b in get_tree().get_nodes_in_group("dialogue_box"):
		b.queue_free()
	await _frames(5)
