extends Node
## Saves screenshots of the map filling in as you explore (MapFog,
## MapFogLayer): sketched and walked country, the ink-in reveal after a
## lookout, places named on trail signs, a new area's tally on its title
## card, and a hub's tally on the park map.
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_SCALE  integer upscale (default 2)
## Run: SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/map_reveal_shot.tscn


func _snap(dir: String, scale: int, shot_name: String, frames := 10) -> void:
	for i in frames:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if scale > 1:
		image.resize(image.get_width() * scale, image.get_height() * scale, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/reveal_%s.png" % [dir, shot_name])


func _visit(world: Node, id: String) -> void:
	await world.go_to_region(id, "arrival")
	for i in 4:
		await get_tree().process_frame
	MapFog.walk(world.region, world.region.to_local(world.player.global_position))


func _ready() -> void:
	SaveManager.save_path = "user://map_reveal_shot_save.json"
	SaveManager.delete_save()
	Settings.arrival_titles = true
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.minutes = 11 * 60
	GameClock.paused = true
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var scale := int(OS.get_environment("SHOT_SCALE")) if OS.get_environment("SHOT_SCALE") != "" else 2
	MapFog.start_new_game()
	# a morning on the Valley floor, walked end to end
	for id: String in ["yosemite_village", "leidig_meadow", "el_capitan_meadow", "the_ahwahnee", "mirror_lake", "curry_village"]:
		await _visit(world, id)
	# and the walk itself: steps across Curry Village
	var region: Region = world.region
	var box := region.get_bounds()
	for i in 12:
		MapFog.walk(region, box.position + box.size * Vector2(0.1 + 0.07 * i, 0.5 + 0.2 * sin(i)))
	MapFog.hear_of(["happy_isles", "upper_pines", "four_mile_trailhead", "little_yosemite_valley", "crows_camp"])
	world.open_map()
	var map: ParkMap = world.park_map
	map._tab = ParkMap.Tab.PARK
	map._hover_nearest()
	map._refresh()
	map._fog_rect.skip()
	await _snap(dir, scale, "1_valley_walked")
	map._set_zoom(1)
	await _snap(dir, scale, "2_whole_park")
	map.close()
	# up to Glacier Point: the lookout sketches the country all around
	MapFog.untrack()
	await _visit(world, "glacier_point")
	# (the first day follows the story again; let it go for a clear card)
	MapFog.untrack()
	world.hud.arrival_title.show_title("Glacier Point", MapFog.subtitle_for("glacier_point", "glacier_point"), MapFog.tally_line("glacier_point"))
	await get_tree().create_timer(1.0).timeout
	MapFog.untrack()
	await _snap(dir, scale, "3_arrival_tally", 2)
	world.hud.arrival_title.visible = false
	world.open_map()
	map._tab = ParkMap.Tab.PARK
	map._refresh()
	map._set_zoom(2)
	var start := Time.get_ticks_msec()
	for f: float in [0.2, 0.45, 0.7]:
		while Time.get_ticks_msec() - start < map._fog_rect._duration * 1000.0 * f:
			await get_tree().process_frame
		await _snap(dir, scale, "4_inking_in_%d" % roundi(f * 100), 1)
	map._fog_rect.skip()
	await _snap(dir, scale, "5_after_lookout")
	map.close()
	# Tuolumne by the Tioga Road: the drive sketches a ribbon; a sign names the lakes
	await _visit(world, "tuolumne_meadows")
	world.hud.arrival_title.visible = false
	MapFog.hear_of(["cathedral_lakes", "glen_aulin", "lyell_canyon", "gaylor_lakes", "vogelsang"])
	world.open_map()
	map._tab = ParkMap.Tab.PARK
	map._refresh()
	map._fog_rect.skip()
	map._select("tuolumne_meadows")
	map._refresh()
	await _snap(dir, scale, "6_hub_tally")
	map._cursor_at = ParkAtlas.geo_to_map(MapFog.region_lonlat("cathedral_lakes"), ParkMap.PARK_MAP.get_size())
	map._hover_nearest()
	map._refresh()
	await _snap(dir, scale, "7_named_on_a_sign")
	map.close()
	get_tree().quit()
