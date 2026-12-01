extends Node
## Photographs the opening (Opening) as it plays on a new game: the words on
## black, Tunnel View with the title, the walk in at dusk, the dark cabin,
## the "Day 1" card and the first morning with Lamon's note. Needs a window
## (not --headless).
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/opening_shot.tscn
##   SHOT_EVERY=2 ...  (a frame every 2 s instead of the named moments)

## Seconds into the opening -> picture name.
const AT := {3.5: "opening_1_black", 16.0: "opening_2_tunnel_view", 31.0: "opening_3_title",
	40.0: "opening_4_walk_in", 50.0: "opening_5_orchard", 62.0: "opening_6_cabin_dark",
	74.0: "opening_7_day_one"}


func _ready() -> void:
	SaveManager.save_path = "user://opening_shot_save.json"
	SaveManager.delete_save()
	Opening.from_title = true # as if from the title screen's New Game
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var every := float(OS.get_environment("SHOT_EVERY")) if OS.get_environment("SHOT_EVERY") != "" else 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	var opening: Opening = get_tree().get_first_node_in_group("opening")
	var t := 0.0
	var next_every := every
	var times := AT.keys()
	times.sort()
	while is_instance_valid(opening) and opening.is_playing():
		await get_tree().process_frame
		t += get_process_delta_time()
		if every > 0.0 and t >= next_every:
			_save(dir, "opening_t%03d" % int(t))
			next_every += every
		elif every <= 0.0 and not times.is_empty() and t >= float(times[0]):
			_save(dir, AT[times.pop_front()])
	print("Opening took %.1f s" % t)
	await get_tree().create_timer(2.5).timeout
	_save(dir, "opening_8_morning_note")
	get_tree().quit()


func _save(dir: String, name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
	print("saved ", name)
