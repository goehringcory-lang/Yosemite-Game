extends Node
## Photographs the winter huts from outside, and the winter rangers at each of
## their snow courses, under midwinter snow, into SHOT_DIR (default
## /tmp/shots). SHOT_ONLY=name,name for some of them.
## Run: SHOT_DIR=/tmp/shots xvfb-run -a godot --path . --rendering-method forward_plus --resolution 1280x720 res://tools/shots/winter_huts_shot.tscn

const SHOTS := [
	# name, region, where you stand, day (which snow course the rangers are at), hour
	["cabin", "tuolumne_meadows", Vector2(2148, 1790), 2, 17],
	["cabin_night", "tuolumne_meadows", Vector2(2148, 1790), 2, 20],
	["course_tuolumne", "tuolumne_meadows", Vector2(2170, 1210), 1, 12],
	["course_dana", "tioga_pass", Vector2(3440, 990), 2, 11],
	["course_tenaya", "tenaya_lake", Vector2(2900, 625), 3, 13],
	["course_snow_flat", "may_lake", Vector2(3130, 1998), 4, 14],
	["snow_creek", "snow_creek", Vector2(1694, 1060), 2, 15],
	["ostrander", "ostrander_lake", Vector2(976, 1180), 2, 12],
	["glacier_point", "glacier_point", Vector2(1616, 1250), 2, 12],
	["glacier_point_lot", "glacier_point", Vector2(1616, 1590), 2, 12],
	["glacier_point_night", "glacier_point", Vector2(1616, 1250), 2, 20],
	["inside", "tuolumne_ranger_cabin", Vector2(440, 300), 2, 19],
]


func _ready() -> void:
	SaveManager.save_path = "user://winter_huts_shot_save.json"
	SaveManager.delete_save()
	var dir := OS.get_environment("SHOT_DIR")
	if dir == "":
		dir = "/tmp/shots"
	var only := OS.get_environment("SHOT_ONLY").split(",", false)
	GameClock.season = GameClock.Season.WINTER
	GameClock.day = 14
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	# without the skis the shut road turns you back (SkiTouring)
	Gear.add("nordic_skis")
	QuestLog.active["pilewski_snow_survey"] = 0
	QuestLog.changed.emit()
	for shot: Array in SHOTS:
		if not only.is_empty() and not shot[0] in only:
			continue
		GameClock.day = 12 + int(shot[3])
		GameClock.minutes = int(shot[4]) * 60
		GameClock.day_started.emit(GameClock.day, GameClock.season, GameClock.year)
		GameClock.time_changed.emit(int(shot[4]), 0)
		await world.go_to_region(shot[1], "")
		GameClock.minutes = int(shot[4]) * 60
		GameClock.paused = true
		world.player.global_position = world.region.global_position + shot[2]
		for i in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("hut_%s.png" % shot[0]))
	SaveManager.delete_save()
	get_tree().quit()
