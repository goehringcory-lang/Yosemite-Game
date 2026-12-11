extends Node
## Photographs every outdoor area for a visual-glitch sweep: from the arrival
## spot and up to two of the area's biggest named places, at morning, at
## sunset and at night, in each season. Run it once per renderer (High =
## forward_plus, Low = gl_compatibility) and lay the pictures out with
## tools/shots/contact_sheet.py. Needs a window (xvfb-run is fine).
## Environment:
##   SHOT_DIR       folder for the PNGs (default user://)
##   SHOT_REGIONS   comma-separated region ids (default: every outdoor area)
##   SHOT_SEASONS   comma-separated seasons, 0 spring .. 3 winter (default 0,1,2,3)
##   SHOT_DAY       day of each season (default 20: summer day 1 still has
##                  late snow up high)
##   SHOT_TIMES     comma-separated: morning, dusk, night or an hour (default
##                  morning,dusk,night; morning/dusk follow the season's sun)
##   SHOT_SPOTS     how many spots per area, arrival first (default 3)
##   SHOT_MORE_SEASONS  seasons for the spots after the arrival (default:
##                  SHOT_SEASONS), to keep a long sweep shorter
##   SHOT_WEATHER   "clear" (default), the day's own weather ("day"), or a
##                  storm at full strength all day: "rain" or "snow"
## File names: <region>_<spot>_s<season>_<time>.png
## Run: SHOT_DIR=/tmp/sweep/high xvfb-run -a -s "-screen 0 960x540x24" godot --resolution 960x540 --fixed-fps 60 --path . --rendering-method forward_plus res://tools/shots/glitch_sweep.tscn

const SPOT_GAP := 700.0


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


## The arrival spot, then the named places with the biggest reach, each at
## least SPOT_GAP from the spots already picked.
func _spots(region: Region, count: int) -> Array:
	var spots := []
	var arrival := region.get_spawn("arrival")
	if arrival:
		spots.append(["arrival", arrival.global_position])
	var places := region.get_places().duplicate()
	places.sort_custom(func(a: Place, b: Place) -> bool: return a.radius > b.radius)
	for place in places:
		if spots.size() >= count:
			break
		if not place.show_banner:
			continue
		var far := true
		for spot in spots:
			if (spot[1] as Vector2).distance_to(place.global_position) < SPOT_GAP:
				far = false
		if far:
			spots.append([String(place.name).to_snake_case(), place.global_position])
	if spots.is_empty():
		spots.append(["middle", region.to_global(region.get_bounds().get_center())])
	return spots


func _hour(time: String) -> float:
	var sun := Sun.times()
	match time:
		"morning":
			return sun.x + 1.5
		"dusk":
			return sun.y - 0.15
		"night":
			return 22.5
	return float(time)


func _ready() -> void:
	print("Renderer: %s" % RenderingServer.get_current_rendering_method())
	Transition.hold_long_frames = false
	Wind.enabled = false
	# SHOT_NO_GI=1 / SHOT_UNLIT=1: High without RadianceGI, or without lit
	# sprites at all, to tell which pass a look comes from
	RadianceGI.enabled = OS.get_environment("SHOT_NO_GI") != "1"
	LitSprites.enabled = OS.get_environment("SHOT_UNLIT") != "1"
	SaveManager.save_path = "user://glitch_sweep_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	world.backdrop.layout_budget_usec = 1 << 40
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	# the Half Dome summit view plays once on arrival and would stay over every
	# area photographed after it
	Backcountry.mark(Backcountry.SUMMIT)
	var dir := _env("SHOT_DIR", "user://")
	var ids: PackedStringArray = OS.get_environment("SHOT_REGIONS").split(",", false)
	if ids.is_empty():
		for file in DirAccess.get_files_at("res://scenes/regions"):
			if file.ends_with(".tscn"):
				var text := FileAccess.get_file_as_string("res://scenes/regions/" + file)
				if not text.contains("indoors = true"):
					ids.append(file.get_basename())
	var seasons: PackedStringArray = _env("SHOT_SEASONS", "0,1,2,3").split(",", false)
	var times: PackedStringArray = _env("SHOT_TIMES", "morning,dusk,night").split(",", false)
	var more_seasons: PackedStringArray = _env("SHOT_MORE_SEASONS", ",".join(seasons)).split(",", false)
	var count := int(_env("SHOT_SPOTS", "3"))
	var day := int(_env("SHOT_DAY", "20"))
	var weather := _env("SHOT_WEATHER", "clear")
	var forced := {
		"clear": {"snow": 0.0, "rain": 0.0, "clouds": 0.2},
		"rain": {"snow": 0.0, "rain": 0.8, "clouds": 1.0},
		"snow": {"snow": 0.8, "rain": 0.0, "clouds": 1.0},
	}
	Weather.shape_off = weather != "clear" and forced.has(weather)
	for id in ids:
		var t0 := Time.get_ticks_msec()
		var all_seasons := seasons.duplicate()
		for season in more_seasons:
			if not season in all_seasons:
				all_seasons.append(season)
		for season in all_seasons:
			# the season is set before the area loads, so what an area puts out
			# when you arrive (finds to pick up, people, animals) is the
			# season's own, as after a night's sleep
			GameClock.season = int(season)
			GameClock.day = day
			if forced.has(weather):
				Weather.park_today()
				Weather._today = forced[weather].duplicate()
			await world.go_to_region(id, "arrival")
			world.hud.visible = false
			# the storm's grey light and the rain in the air ease in over some
			# seconds, as a shower rolls in: take them whole for the picture
			for node_name in ["Atmosphere", "ValleyAir"]:
				var node := world.get_node_or_null(node_name)
				if node and "_storm" in node:
					node._storm = -1.0
				if node and "_murk" in node:
					node._murk = -1.0
			for spot in _spots(world.region, count):
				if not season in (seasons if spot[0] == "arrival" else more_seasons):
					continue
				world.player.global_position = spot[1]
				world._camera().reset_smoothing()
				for time in times:
					GameClock.minutes = roundi(_hour(time) * 60.0)
					GameClock.paused = true
					for i in 10:
						await get_tree().process_frame
					var image := get_viewport().get_texture().get_image()
					image.save_png("%s/%s_%s_s%s_%s.png" % [dir, id, spot[0], season, time])
		print("%s done in %d ms" % [id, Time.get_ticks_msec() - t0])
	get_tree().quit()
