extends Node
## Screenshots of the park's falls, rivers, creeks and lakes, many spots in one
## run, for comparing the water before and after a change. Needs a window (not
## --headless). Environment:
##   SHOT_DIR      folder for the PNGs (must exist)
##   SHOT_ONLY     comma-separated names from SPOTS (default: all)
##   SHOT_EXTRA    more spots: "name:region:x:y;name:region:x:y"
##   SHOT_SEASON   0 spring, 1 summer, 2 fall, 3 winter (default 0)
##   SHOT_DAY      day of the season (default 26, near the peak of the melt)
##   SHOT_HOUR     game hour (default 11)
##   SHOT_FRAMES   frames to let run before each shot (default 30)
##   SHOT_CLIP     also save this many frames after each shot, as
##                 <name>_clip_NNN.png (run with --fixed-fps 30)
## Prints each spot's mean time per frame over the second half of the wait.
## Run: SHOT_DIR=/tmp/w xvfb-run -a godot --path . --fixed-fps 30 res://tools/shots/water_tour.tscn

## Where to stand, in region pixels.
const SPOTS := {
	"lower_yosemite": ["yosemite_village", Vector2(1440, 330)],
	"upper_yosemite_foot": ["yosemite_falls_trail", Vector2(1440, 1700)],
	"upper_yosemite": ["yosemite_falls_trail", Vector2(1392, 1100)],
	"bridalveil": ["bridalveil_fall", Vector2(832, 1040)],
	"staircase": ["curry_village", Vector2(2272, 2380)],
	"royal_arch": ["the_ahwahnee", Vector2(348, 420)],
	"sentinel": ["four_mile_trailhead", Vector2(560, 1000)],
	"wapama": ["hetch_hetchy", Vector2(2368, 360)],
	"tueeulala": ["hetch_hetchy", Vector2(1456, 350)],
	"rancheria": ["hetch_hetchy", Vector2(4304, 380)],
	"tuolumne_falls": ["glen_aulin", Vector2(2100, 1400)],
	"white_cascade": ["glen_aulin", Vector2(1310, 960)],
	"california_falls": ["grand_canyon_tuolumne", Vector2(3800, 1850)],
	"waterwheel": ["grand_canyon_tuolumne", Vector2(2040, 1040)],
	"creek_fall": ["yosemite_point", Vector2(1800, 1480)],
	"illilouette": ["illilouette", Vector2(1200, 700)],
	"merced": ["el_capitan_meadow", Vector2(1300, 1240)],
	"mirror_lake": ["mirror_lake", Vector2(1200, 640)],
	"tenaya_lake": ["tenaya_lake", Vector2(1900, 500)],
	"may_lake": ["may_lake", Vector2(1000, 560)],
	"tuolumne_river": ["tuolumne_meadows", Vector2(2400, 1500)],
}


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	seed(7)
	Transition.hold_long_frames = false
	SaveManager.save_path = "user://water_tour_save_%d.json" % OS.get_process_id()
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.season = int(_env("SHOT_SEASON", "0")) as GameClock.Season
	GameClock.day = int(_env("SHOT_DAY", "26"))
	GameClock.paused = true
	GameClock.minutes = roundi(float(_env("SHOT_HOUR", "11")) * 60.0)
	var spots := SPOTS.duplicate()
	var only := _env("SHOT_ONLY", "").split(",", false)
	for extra in _env("SHOT_EXTRA", "").split(";", false):
		var part := extra.split(":")
		spots[part[0]] = [part[1], Vector2(float(part[2]), float(part[3]))]
		if not only.is_empty():
			only.append(part[0])
	var dir := _env("SHOT_DIR", "user://")
	for spot: String in spots:
		if not only.is_empty() and spot not in only:
			continue
		await world.go_to_region(spots[spot][0], "arrival")
		world.player.global_position = (world.region as Node2D).to_global(spots[spot][1])
		world._camera().reset_smoothing()
		world.hud.visible = false
		var frames := int(_env("SHOT_FRAMES", "30"))
		var from := 0
		for i in frames:
			_clear_sky()
			await get_tree().process_frame
			if i == frames / 2:
				from = Time.get_ticks_usec()
		print("%s: %.1f ms a frame" % [spot, (Time.get_ticks_usec() - from) / 1000.0 / maxi(frames - frames / 2 - 1, 1)])
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, spot])
		for i in int(_env("SHOT_CLIP", "0")):
			_clear_sky()
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/%s_clip_%03d.png" % [dir, spot, i])
	SaveManager.delete_save()
	get_tree().quit()


## Fair weather, whatever the date rolled.
func _clear_sky() -> void:
	Weather.park_today()
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.2}
