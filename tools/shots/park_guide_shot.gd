extends Node
## Photographs the Yosemite Guide (ParkGuide): the rack beside the Camp 4
## board with a new issue sticking up, then each page of the spring issue
## and the front page of the summer one.
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://)
## Run: SHOT_DIR=/tmp/shots xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . res://tools/shots/park_guide_shot.tscn


func _ready() -> void:
	SaveManager.save_path = "user://park_guide_shot_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(2)
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	await world.go_to_region("yosemite_village", "arrival")
	await _frames(12)
	GameClock.minutes = 11 * 60
	GameClock.season = GameClock.Season.SPRING
	GameClock.day = 2
	GameClock.paused = true
	var board := world.region.find_child("RouteBoard", true, false) as Node2D
	if board:
		world.player.global_position = board.global_position + Vector2(14, 34)
	await _frames(20)
	world.hud.message_label.modulate.a = 0.0
	_save(dir, "guide_rack")
	var view := GuideView.open(world.player, ParkGuide.read())
	await _frames(20)
	for page in view.page_count():
		view.show_page(page)
		await _frames(6)
		_save(dir, "guide_page_%d" % (page + 1))
	view.close()
	await _frames(10)
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 10
	view = GuideView.open(world.player, ParkGuide.read())
	await _frames(20)
	_save(dir, "guide_summer")
	view.close()
	await _frames(10)
	for spot: Array in [["tuolumne_meadows", "TuolumneBoard"], ["wawona", "WawonaBoard"]]:
		await world.go_to_region(spot[0], "arrival")
		await _frames(12)
		var other := world.region.find_child(spot[1], true, false) as Node2D
		if other:
			world.player.global_position = other.global_position + Vector2(14, 34)
		await _frames(20)
		world.hud.message_label.modulate.a = 0.0
		_save(dir, "guide_rack_%s" % spot[0])
	get_tree().quit()


func _save(dir: String, shot_name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, shot_name])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
