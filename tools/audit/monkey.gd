extends Node
## A monkey at the controls: starts a new game and mashes buttons at random
## for a while (walking, talking, opening every menu, backing out, picking
## things), hopping to another area in another season and hour now and then,
## to turn up script errors no written test walks into. It checks nothing
## itself: read its log for SCRIPT ERROR and ERROR lines.
## Environment:
##   MONKEY_SEED     which run (default 1); the same seed mashes the same keys
##   MONKEY_FRAMES   how long, in frames (default 20000)
##   MONKEY_REGIONS  comma-separated region ids to hop between (default: all)
## Run: MONKEY_SEED=3 godot --headless --path . res://tools/audit/monkey.tscn

## Buttons the monkey taps, with how often (walking is held, not tapped).
const TAPS := {
	"interact": 10, "ui_accept": 8, "ui_cancel": 6, "use_tool": 3, "gift": 2, "assist": 2,
	"journal": 2, "quests": 1, "backpack": 2, "press_book": 1, "wildlife": 1, "logbook": 1,
	"map": 2, "camera": 2, "pause": 2, "tab_next": 3, "tab_previous": 2,
	"move_up": 4, "move_down": 6, "move_left": 4, "move_right": 4,
	"climb_swap": 1, "climb_rope": 1, "climb_rack": 1, "climb_rest": 1, "skip_lesson": 1,
}
const MOVES := ["move_up", "move_down", "move_left", "move_right"]

var _rng := RandomNumberGenerator.new()
var _bag: Array[String] = []
var _held := ""


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _tap(action: String, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _ready() -> void:
	_rng.seed = int(_env("MONKEY_SEED", "1"))
	var frames := int(_env("MONKEY_FRAMES", "20000"))
	for action: String in TAPS:
		for i in int(TAPS[action]):
			_bag.append(action)
	var regions: Array[String] = []
	if OS.get_environment("MONKEY_REGIONS") != "":
		regions.assign(OS.get_environment("MONKEY_REGIONS").split(","))
	else:
		for file in DirAccess.get_files_at("res://scenes/regions/"):
			if file.ends_with(".tscn"):
				regions.append(file.get_basename())
	SaveManager.save_path = "user://monkey_%d_save.json" % _rng.seed
	SaveManager.delete_save()
	Opening.off = true
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var next_hop := 300
	var frame := 0
	while frame < frames:
		if not is_instance_valid(world) or not world.is_inside_tree():
			print("monkey: left the game for the title at frame %d" % frame)
			break
		if frame >= next_hop and not world.is_busy() and not get_tree().paused:
			next_hop = frame + _rng.randi_range(400, 1500)
			var id: String = regions[_rng.randi() % regions.size()]
			GameClock.season = _rng.randi() % 4
			GameClock.day = _rng.randi_range(1, 28)
			GameClock.minutes = _rng.randi_range(6 * 60, 23 * 60)
			print("monkey: frame %d -> %s, season %d day %d, %02d:%02d" % [
					frame, id, GameClock.season, GameClock.day, GameClock.minutes / 60, GameClock.minutes % 60])
			world.go_to_region(id)
		# Quit and Quit to title ask twice: never let the second press land.
		for menu in get_tree().get_nodes_in_group("pause_menu"):
			menu.set("_confirm_quit", false)
		# a walk in one direction for a while, or a button
		if _rng.randf() < 0.3:
			if _held != "":
				_tap(_held, false)
			_held = MOVES[_rng.randi() % 4] if _rng.randf() < 0.8 else ""
			if _held != "":
				_tap(_held, true)
		else:
			var action: String = _bag[_rng.randi() % _bag.size()]
			if action != _held:
				_tap(action, true)
				await get_tree().process_frame
				frame += 1
				_tap(action, false)
		var wait := _rng.randi_range(1, 12)
		for i in wait:
			await get_tree().process_frame
		frame += wait
	if _held != "":
		_tap(_held, false)
	print("monkey: done after %d frames" % frame)
	get_tree().quit()
