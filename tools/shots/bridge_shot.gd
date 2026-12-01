extends Node
## Photographs footbridges (and anything else at a tile) in snow: one picture
## per place, at the tile asked for, in winter morning light by default.
## Environment:
##   SHOT_DIR     folder for the PNGs (default user://)
##   SHOT_AT      comma-separated region:tx:ty (tile of the Ground layer)
##   SHOT_SEASON  0 spring .. 3 winter (default 3)
##   SHOT_DAY     day of the season (default 14: deep snow)
##   SHOT_HOUR    hour of the day (default 10)
##   SHOT_TAG     file name tag (default "now")
## File names: <region>_<tx>_<ty>_<tag>.png
## Run: SHOT_AT=upper_pines:32:13 xvfb-run -a -s "-screen 0 960x540x24" godot --resolution 960x540 --fixed-fps 30 --path . res://tools/shots/bridge_shot.tscn


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	Transition.hold_long_frames = false
	Wind.enabled = false
	SaveManager.save_path = "user://bridge_shot_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	world.backdrop.layout_budget_usec = 1 << 40
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	for at in _env("SHOT_AT", "upper_pines:32:13").split(",", false):
		var bits := at.split(":")
		await world.go_to_region(bits[0], "arrival")
		world.hud.visible = false
		var tile := Vector2(float(bits[1]) + 0.5, float(bits[2]) + 0.5) * 32.0
		world.player.global_position = world.region.to_global(tile)
		world._camera().reset_smoothing()
		GameClock.season = int(_env("SHOT_SEASON", "3"))
		GameClock.day = int(_env("SHOT_DAY", "14"))
		Weather.park_today()
		Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.2}
		GameClock.minutes = roundi(float(_env("SHOT_HOUR", "10")) * 60.0)
		GameClock.paused = true
		for i in 40:
			await get_tree().process_frame
		var image := get_viewport().get_texture().get_image()
		image.save_png("%s/%s_%s_%s_%s.png" % [dir, bits[0], bits[1], bits[2], _env("SHOT_TAG", "now")])
	get_tree().quit()
