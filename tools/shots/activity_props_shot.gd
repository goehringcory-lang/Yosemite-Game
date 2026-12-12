extends Node
## Pictures of people with what they're doing in their hands: the Camp 4
## fire at night (a ring facing the fire, a guitar, mugs and sticks), Ansel
## Adams's camera on its tripod in Cook's Meadow, the rescue site's rope
## coiled on a tarp, Bridget Degnan with her tray, and lanterns on the walk
## home. Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/activity_props_shot.tscn
## BEFORE=1 takes the same pictures without them (ActivityProps.enabled off).
## Writes props_<name>.png (or before_<name>.png).

const SHOTS := [
	# name, region, spot to stand by, hour, minute, offset of the view
	["fire", "yosemite_village", "camp_4_fire", 19, 50, Vector2(0, -40)],
	["sar_site", "yosemite_village", "sar_site", 9, 30, Vector2(0, 40)],
	["cooks_meadow", "yosemite_village", "cooks_meadow", 6, 40, Vector2(0, 40)],
	["bakery", "yosemite_village", "degnans_bakery", 12, 30, Vector2(0, 60)],
	["curry_evening", "curry_village", "amphitheater", 20, 10, Vector2(0, 40)],
	["walk_home", "yosemite_village", "camp_4_fire", 21, 40, Vector2(0, -40)],
	# everyday visitors where there was nobody (Extras)
	["tunnel_view", "tunnel_view", "overlook", 11, 0, Vector2(0, 60)],
	["bridalveil_fall", "bridalveil_fall", "fall_base", 11, 0, Vector2(0, 80)],
	["mariposa_grove", "mariposa_grove", "grizzly_giant", 11, 0, Vector2(0, 80)],
	["tenaya_lake", "tenaya_lake", "east_beach", 11, 0, Vector2(0, 60)],
	["taft_point", "taft_point", "overlook", 17, 0, Vector2(0, 70)],
	["crane_flat", "crane_flat", "campground", 16, 0, Vector2(0, 60)],
	["tuolumne_grove", "tuolumne_grove", "picnic", 12, 0, Vector2(0, 60)],
	["white_wolf", "white_wolf", "campground", 11, 0, Vector2(0, 60)],
	["mirror_lake", "mirror_lake", "lakeshore", 9, 0, Vector2(0, 60)],
	["cathedral_lakes", "cathedral_lakes", "upper_lake", 14, 0, Vector2(0, 60)],
	["tioga_pass", "tioga_pass", "entrance_station", 11, 0, Vector2(0, 70)],
	["lyell_canyon", "lyell_canyon", "lyell_fork_camp", 7, 30, Vector2(0, 60)],
	["crane_flat_store", "crane_flat", "store", 9, 0, Vector2(0, 70)],
	["mariposa_plaza", "mariposa_grove", "welcome_plaza", 12, 0, Vector2(0, 60)],
	["white_wolf_river", "white_wolf", "middle_fork", 8, 0, Vector2(0, 60)],
	["tenaya_outlet", "tenaya_lake", "outlet", 8, 0, Vector2(0, 60)],
	# Zach Jones at his decks outside Vogelsang after dark (summer day 20:
	# the camp's open), and the same place at ten past ten, packed up
	["vogelsang_dj", "vogelsang", "camp", 21, 15, Vector2(40, -20), 20],
	["vogelsang_after_ten", "vogelsang", "camp", 22, 10, Vector2(40, -20), 20],
]


func _snap(dir: String, shot_name: String, frames := 6) -> void:
	for i in frames:
		await get_tree().process_frame
	var prefix := "before" if OS.get_environment("BEFORE") != "" else "props"
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [dir, prefix, shot_name])


func _ready() -> void:
	ActivityProps.enabled = OS.get_environment("BEFORE") == ""
	Extras.enabled = ActivityProps.enabled
	SaveManager.save_path = "user://activity_props_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var only := OS.get_environment("ONLY")
	for shot in SHOTS:
		if only != "" and not shot[0] in only.split(","):
			continue
		GameClock.season = GameClock.Season.SUMMER
		GameClock.day = shot[6] if shot.size() > 6 else 12
		if world.region == null or world.region.name != shot[1]:
			await world.go_to_region(shot[1])
		GameClock.paused = true
		GameClock.minutes = shot[3] * 60 + shot[4]
		GameClock.time_changed.emit(shot[3], shot[4])
		var marker: Marker2D = world.region.get_spawn(shot[2])
		var player: Player = world.player
		player.global_position = marker.global_position + shot[5]
		player.facing = Vector2i.UP
		world._camera().reset_smoothing()
		# let everyone get to their stop, then hold the clock there
		for i in 90:
			await get_tree().physics_frame
			GameClock.minutes = shot[3] * 60 + shot[4]
		# (the view on the place, the player just off its bottom edge)
		player.global_position = marker.global_position + shot[5] + Vector2(0, 110)
		world._camera().reset_smoothing()
		await _snap(dir, shot[0], 30)
	get_tree().quit()
