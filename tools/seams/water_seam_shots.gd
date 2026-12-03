extends Node
## Screenshots of the water where two areas meet, in the game's own World
## (both maps laid out, as when walking), at spots listed in SHOT_SPOTS:
##   "region:x,y;region:x,y" in the region's own pixels (the view centres
##   there; the player stands just beside it, hidden), or SHOT_FROM=path to
##   the JSON water_seams.tscn writes (WATER_JSON), which shoots the middle
##   of each pair's longest stretch of water from the first map's side.
## Noon in summer, no HUD. Needs a window:
##   SHOT_DIR=/tmp/w xvfb-run -a godot --path . --resolution 960x540 res://tools/seams/water_seam_shots.tscn

const INSIDE := 96.0


func _spots() -> Array:
	var spots: Array = []
	for spec in OS.get_environment("SHOT_SPOTS").split(";", false):
		var parts := spec.split(":")
		var xy := parts[1].split(",")
		spots.append({"region": parts[0], "at": Vector2(float(xy[0]), float(xy[1])), "name": parts[0] + "_" + parts[1].replace(",", "_")})
	var from := OS.get_environment("SHOT_FROM")
	if from != "":
		var only := OS.get_environment("SHOT_ONLY").split(",", false)
		for res: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(from)):
			if res.bad <= 0 or (not only.is_empty() and not res.region in only and not res.neighbor in only):
				continue
			# the middle of all the water along the edge on either side
			var lo := INF
			var hi := -INF
			for run: String in res.runs:
				var ab := run.split("-")
				lo = minf(lo, float(ab[0]))
				hi = maxf(hi, float(ab[1]))
			var at := Vector2(res.edge[0], res.edge[1])
			var side := {"west": Vector2.LEFT, "east": Vector2.RIGHT, "north": Vector2.UP, "south": Vector2.DOWN}[res.side] as Vector2
			at -= side * INSIDE
			at[int(res.axis)] = (lo + hi) * 0.5
			spots.append({"region": res.region, "at": at, "name": "%s__%s" % [res.region, res.neighbor]})
	return spots


func _ready() -> void:
	seed(7)
	Transition.hold_long_frames = false
	Wind.enabled = false
	SaveManager.save_path = "user://water_seam_shots_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	Park.open_world = true
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	for spot: Dictionary in _spots():
		GameClock.season = GameClock.Season.SUMMER
		GameClock.day = 20
		GameClock.minutes = 12 * 60
		if world.region == null or world.region.region_id != spot.region:
			await world.go_to_region(spot.region, "arrival")
		GameClock.paused = true
		world.hud.visible = false
		var r: Region = world.region
		world.player.global_position = r.to_global(spot.at)
		world.player.visible = false
		world._settle_view()
		for i in 60:
			await get_tree().physics_frame
		# the areas round it, laid out now rather than over the next frames
		world._update_extras(true)
		for i in 30:
			await get_tree().physics_frame
		world._settle_view()
		for i in 30:
			await get_tree().process_frame
		if OS.get_environment("SHOT_HIDE_GROUND") != "":
			for g in Seam._grounds(r):
				g.visible = false
			for i in 5:
				await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, spot.name])
		if OS.get_environment("SHOT_DEBUG") != "":
			for g in Seam._grounds(r):
				var m := g.material as ShaderMaterial
				print("  ", r.region_id, " edges ", m.get_shader_parameter("edge_count"), " ", m.get_shader_parameter("edge_band"), " seam_on ", m.get_shader_parameter("seam_on"))
		print("shot ", spot.name, " laid ", world.laid_neighbors().map(func(n: Region) -> String: return n.region_id))
	SaveManager.delete_save()
	get_tree().quit()
