extends Node
## Screenshots of the park's one trail sign (TrailSignArt) at spots where
## several signs used to stand together, with the plate (SignPlate) up.
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_SCALE  integer upscale (default 2)
##   SHOT_ONLY   comma-separated shot names to take (default all)
## Run: SHOT_DIR=/tmp/shots godot --path . res://tools/shots/trail_sign_shot.tscn

## [name, region, spawn, where the player stands (area pixels)].
const SHOTS := [
	["dewey_road", "dewey_point", "arrival", Vector2(2836, 800)],
	["glacier_four_mile", "glacier_point", "arrival", Vector2(1250, 1200)],
	["may_lake_trailhead", "may_lake", "trailhead", Vector2(2896, 1908)],
	["yosemite_point_junction", "yosemite_point", "arrival", Vector2(1180, 1280)],
	["white_wolf_junction", "white_wolf", "arrival", Vector2(1380, 870)],
	["glen_aulin_junction", "glen_aulin", "arrival", Vector2(680, 390)],
	["tioga_mono_pass", "tioga_pass", "arrival", Vector2(3240, 1590)],
]
## Trailheads to look at too, standing just below each (Trailheads points).
const TRAILHEADS := ["happy_isles", "mirror_lake", "four_mile", "el_cap_meadow", "bridalveil", "upper_pines", "mcgurk_meadow", "taft_point", "tuolumne_grove", "sunrise_lakes_trailhead"]

var _dir := "user://"
var _scale := 2
var _only: PackedStringArray = []


func _snap(shot_name: String) -> void:
	for i in 12:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if _scale > 1:
		image.resize(image.get_width() * _scale, image.get_height() * _scale, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/trail_sign_%s.png" % [_dir, shot_name])
	print("saved ", shot_name)


func _ready() -> void:
	SaveManager.save_path = "user://trail_sign_shot_save.json"
	SaveManager.delete_save()
	_dir = OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	_scale = int(OS.get_environment("SHOT_SCALE")) if OS.get_environment("SHOT_SCALE") != "" else 2
	if OS.get_environment("SHOT_ONLY") != "":
		_only = OS.get_environment("SHOT_ONLY").split(",")
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.minutes = 11 * 60
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 20
	GameClock.paused = true
	for node in world.find_children("*", "FirstDay", false, false):
		node.set("done", PackedStringArray(FirstDay.LESSONS))
	var shots: Array = SHOTS.duplicate()
	for id: String in TRAILHEADS:
		var point := Trailheads.get_point(id)
		shots.append(["th_" + id, point.region, point.spawn, (point.pos as Vector2) + Vector2(-12, 36)])
	for shot: Array in shots:
		if not _only.is_empty() and not _only.has(shot[0]):
			continue
		await world.go_to_region(shot[1], shot[2])
		world.player.global_position = world.region.to_global(shot[3])
		if world.has_method("_settle_view"):
			world._settle_view()
		await get_tree().create_timer(2.5).timeout
		await _snap(shot[0])
	get_tree().quit()
