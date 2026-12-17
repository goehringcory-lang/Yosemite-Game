extends Node
## Pictures of the night sky line (Stargazing), for checking it by eye: the
## group gathering at the Welcome Center at 8:50, the walk out along the
## road, the program on the Valley School field at 10 (Dara's laser, the
## scopes, red lights), your own green laser at night and by day, a sky
## reading at Glacier Point, the board on a cancelled night, and the field
## by day. Needs a window:
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/night_sky_shot.tscn
## SHOT_ONLY picks stages (comma separated: gather, walk, field, laser,
## laser_day, reading, cancelled, day, clip). CLIP=1 writes a frame sequence
## to SHOT_DIR/clip/ while the stages run, and the "clip" stage adds the
## group setting off and your laser sweeping (ffmpeg -framerate 30 -i
## %04d.png clip.mp4).

var _dir := ""
var _world: Node
var _player: Player
var _clip_n := 0


func _ready() -> void:
	SaveManager.save_path = "user://night_sky_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	_dir = OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	DirAccess.make_dir_recursive_absolute(_dir)
	_world = load("res://scenes/world/world.tscn").instantiate()
	add_child(_world)
	for i in 3:
		await get_tree().process_frame
	_player = _world.player
	_player.collision_mask = 0
	GameClock.paused = true
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 2 # a thin moon, set before dark
	Gear.add("headlamp")
	var only := OS.get_environment("SHOT_ONLY").split(",", false)
	for stage: String in ["gather", "walk", "field", "laser", "laser_day", "reading", "cancelled", "day", "clip"]:
		if only.is_empty() or stage in only:
			await call("_" + stage)
	get_tree().quit()


func _go(region: String, spawn: String, minutes: int, nudge := Vector2.ZERO) -> void:
	GameClock.minutes = minutes
	GameClock._elapsed = 0.0
	Travelers.forget()
	_world._enter_region(region, spawn)
	for i in 6:
		await get_tree().process_frame
	GameClock.paused = true
	GameClock.minutes = minutes
	GameClock._elapsed = 0.0
	_player.global_position += nudge
	_player.can_act = true
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	_world._camera().reset_smoothing()
	for i in 40:
		await get_tree().process_frame


func _snap(name: String) -> void:
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/night_sky_%s.png" % [_dir, name])
	print("shot ", name)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
		if OS.get_environment("CLIP") == "1":
			DirAccess.make_dir_recursive_absolute(_dir + "/clip")
			var frame := get_viewport().get_texture().get_image()
			frame.resize(frame.get_width() / 2, frame.get_height() / 2, Image.INTERPOLATE_NEAREST)
			frame.save_png("%s/clip/%04d.png" % [_dir, _clip_n])
			_clip_n += 1


func _gather() -> void:
	await _go("yosemite_village", "welcome_center", 20 * 60 + 52, Vector2(0, 150))
	_player.facing = Vector2i.UP
	await _frames(60)
	await _snap("gather")


func _walk() -> void:
	await _go("yosemite_village", "east_road", 21 * 60 + 18, Vector2(-120, 0))
	await _frames(60)
	await _snap("walk")


func _field() -> void:
	await _go("ahwahnee_meadow", "school", 22 * 60, Vector2(-150, 210))
	_player.facing = Vector2i.UP
	await _frames(120)
	print("field: lamp=%s level=%s courtesy=%s on_now=%s pos=%s" % [_player.headlamp.on, _player.headlamp.level, Stargazing.headlamp_courtesy(_player), Stargazing.on_now(), _world.region.to_local(_player.global_position)])
	await _snap("field")


func _laser() -> void:
	Gear.add("green_laser")
	await _go("ahwahnee_meadow", "school", 22 * 60 + 10, Vector2(-40, 230))
	_player.laser.switch_on()
	_player.laser.angle = -PI / 2.0 - 0.45
	await _frames(40)
	Input.action_press("move_right")
	await _frames(25)
	Input.action_release("move_right")
	await _frames(40)
	await _snap("laser")
	_player.laser.switch_off()
	await _frames(10)


func _laser_day() -> void:
	Gear.add("green_laser")
	await _go("ahwahnee_meadow", "school", 13 * 60, Vector2(-40, 230))
	_player.laser.switch_on()
	await _frames(40)
	await _snap("laser_day")
	_player.laser.switch_off()


func _reading() -> void:
	QuestLog.completed.append("dara_star_party")
	QuestLog.active["dara_dark_sky"] = 0
	Inventory.add("sky_quality_meter")
	QuestLog.changed.emit()
	await _go("glacier_point", "amphitheater", 22 * 60 + 30, Vector2(20, 60))
	var spot := _world.region.find_child("Work_sky_glacier_point", true, false) as WorkSpot
	if spot == null:
		print("no reading spot")
		return
	_player.global_position = spot.global_position + Vector2(0, 18)
	_player.facing = Vector2i.UP
	_world._camera().reset_smoothing()
	await _frames(20)
	print("reading spot: visible=%s state=%s blocked=%s pos=%s" % [spot.visible, spot.state(), Stargazing.reading_blocked(get_tree()), spot.global_position])
	await _snap("reading_spot")
	spot.interact(_player)
	await _frames(14)
	await _snap("reading")
	for i in 200:
		await get_tree().process_frame
		if Stewardship.is_done("sky_glacier_point"):
			break
	await _frames(20)
	print("reading done=%s value=%s lamp=%s courtesy=%s can_act=%s" % [Stewardship.is_done("sky_glacier_point"), Stargazing.readings.get("sky_glacier_point"), _player.headlamp.on, Stargazing.headlamp_courtesy(_player), _player.can_act])
	await _snap("reading_done")


func _cancelled() -> void:
	# a spring program night with rain
	GameClock.season = GameClock.Season.SPRING
	for d in range(15, 29):
		if Stargazing.cancelled_for(GameClock.year, GameClock.season, d) == "rain":
			GameClock.day = d
			break
	await _go("yosemite_village", "welcome_center", 20 * 60 + 50, Vector2(-60, 70))
	await _frames(30)
	await _snap("cancelled")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 2


## A short clip (frames in SHOT_DIR/clip): the group setting off from the
## Welcome Center with the clock running, then the field and your laser.
func _clip() -> void:
	if OS.get_environment("CLIP") != "1":
		return
	await _go("yosemite_village", "welcome_center", 20 * 60 + 58, Vector2(60, 150))
	GameClock.paused = false
	await _frames(150)
	GameClock.paused = true
	Gear.add("green_laser")
	await _go("ahwahnee_meadow", "school", 22 * 60, Vector2(-60, 200))
	_player.facing = Vector2i.UP
	await _frames(70)
	_player.laser.switch_on()
	await _frames(20)
	Input.action_press("move_left")
	await _frames(35)
	Input.action_release("move_left")
	await _frames(25)
	Input.action_press("move_right")
	await _frames(60)
	Input.action_release("move_right")
	await _frames(40)
	_player.laser.switch_off()
	await _frames(10)


func _day() -> void:
	await _go("ahwahnee_meadow", "school", 11 * 60, Vector2(-150, 160))
	await _snap("field_day")
