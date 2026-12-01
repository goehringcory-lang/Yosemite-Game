extends Node
## Screenshots of the Valley's two sides laid out as one map (ValleyAtlas):
## the corner where Leidig Meadow, the Village and Four Mile meet, wading the
## Merced at Leidig Meadow over to Four Mile on the south side, and Ahwahnee
## Meadow's river with Housekeeping Camp on its far bank, and Southside
## Woods under the south wall.
## SHOT_SET=west shoots the west end instead: El Capitan Bridge and Pohono
## Bridge over to Bridalveil Fall, the fall, and Wawona Road up to Tunnel View.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/valley_atlas_shot.tscn


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _snap(dir: String, shot_name: String, frames := 30) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/valley_%s.png" % [dir, shot_name])


func _go(world: Node, id: String, at: Vector2) -> void:
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 3
	GameClock.minutes = 12 * 60
	await world.go_to_region(id, "arrival")
	GameClock.paused = true
	GameClock.minutes = 12 * 60
	GameClock._elapsed = 0.0
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	world.player.global_position = world.region.to_global(at)
	(world.player.get_node("Camera") as Camera2D).reset_smoothing()
	for i in 60:
		await get_tree().physics_frame


func _walk(world: Node, action: String, frames: int) -> void:
	Input.action_press(action)
	for i in frames:
		await get_tree().physics_frame
	Input.action_release(action)


func _laid(world: Node) -> String:
	return str(world.stream.loaded_regions().map(func(r: Region) -> String: return r.region_id))


func _ready() -> void:
	SaveManager.save_path = "user://valley_atlas_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	Engine.time_scale = 1.0
	if _env("SHOT_SET", "") == "west":
		await _west(world, dir)
		SaveManager.delete_save()
		get_tree().quit()
		return

	# The corner: the Village's south road at its west edge.
	await _go(world, "yosemite_village", Vector2(260, 1840))
	await _snap(dir, "corner", 120)
	print("corner: ", _laid(world))
	# Leidig Meadow's ford (Devil's Elbow), wading south over the Merced
	# and on into Four Mile on the south side.
	await _go(world, "leidig_meadow", Vector2(792, 900))
	await _snap(dir, "leidig_river", 90)
	print("leidig: ", _laid(world))
	await _walk(world, "move_down", 200)
	await _snap(dir, "four_mile_from_river", 30)
	print("after wading: in ", world.region.region_id, " ", _laid(world))
	# Ahwahnee Meadow's river, Housekeeping Camp on the far bank.
	await _go(world, "ahwahnee_meadow", Vector2(1100, 960))
	await _snap(dir, "ahwahnee_river", 120)
	print("ahwahnee meadow: ", _laid(world))
	await _go(world, "housekeeping_camp", Vector2(900, 200))
	await _snap(dir, "housekeeping", 120)
	print("housekeeping: ", _laid(world))
	# Southside Woods: south off the Village's road into the woods, and the
	# Old Village's clearing.
	await _go(world, "yosemite_village", Vector2(1280, 1880))
	await _walk(world, "move_down", 160)
	await _snap(dir, "southside_from_road", 60)
	print("south of the road: in ", world.region.region_id, " ", _laid(world))
	await _go(world, "southside_woods", Vector2(1280, 300))
	await _snap(dir, "old_village", 120)
	print("old village: ", _laid(world))
	SaveManager.delete_save()
	get_tree().quit()


func _west(world: Node, dir: String) -> void:
	# El Capitan Bridge, looking south over the river to Bridalveil.
	await _go(world, "el_capitan_meadow", Vector2(2336, 1360))
	await _snap(dir, "el_cap_bridge", 120)
	print("el cap bridge: ", _laid(world))
	await _walk(world, "move_down", 160)
	await _snap(dir, "bridalveil_from_bridge", 30)
	print("over the bridge: in ", world.region.region_id, " ", _laid(world))
	# Pohono Bridge at the west end.
	await _go(world, "el_capitan_meadow", Vector2(608, 1360))
	await _snap(dir, "pohono_bridge", 120)
	print("pohono: ", _laid(world))
	# Bridalveil Fall from its lot.
	await _go(world, "bridalveil_fall", Vector2(720, 1100))
	await _snap(dir, "bridalveil_fall", 120)
	# Wawona Road at the seam with Tunnel View.
	await _go(world, "bridalveil_fall", Vector2(120, 1248))
	await _snap(dir, "wawona_road", 120)
	print("wawona road: ", _laid(world))
	# Southside Drive at the seam with Four Mile.
	await _go(world, "bridalveil_fall", Vector2(1940, 128))
	await _snap(dir, "southside_east", 120)
	print("southside east: ", _laid(world))
