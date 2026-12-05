extends Node
## Times the start of a game from the title: the threaded load of the world
## scene, building it, and its first frames.

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	ResourceLoader.load_threaded_request("res://scenes/world/world.tscn")
	var frames := 0
	while ResourceLoader.load_threaded_get_status("res://scenes/world/world.tscn") == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		frames += 1
	var t1 := Time.get_ticks_msec()
	var packed: PackedScene = ResourceLoader.load_threaded_get("res://scenes/world/world.tscn")
	var world := packed.instantiate()
	var t2 := Time.get_ticks_msec()
	get_tree().root.add_child(world)
	var t3 := Time.get_ticks_msec()
	var last := t3
	var slow := []
	for i in 60:
		await get_tree().process_frame
		var now := Time.get_ticks_msec()
		if now - last > 40:
			slow.append([i, now - last])
		last = now
	print("PROBE threaded load %d ms over %d frames, instantiate %d ms, ready %d ms, slow frames after %s" % [t1 - t0, frames, t2 - t1, t3 - t2, slow])
	get_tree().quit()
