extends Node
## Screenshots of the people you pass on the trails (TrailPassers): a party
## coming along toward you and saying hello, in a few areas, and a party
## resting by the trail. SHOTS=area:archetype:how,... picks them.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/trail_passers_shot.tscn

const DEFAULT := "lyell_canyon:backpackers:toward,yosemite_falls_trail:day_hikers:toward,cathedral_lakes:climbers:toward,happy_isles:family:toward,clouds_rest:thru_hiker:toward,taft_point:photographer:rest,donohue_pass:trail_crew:toward,mirror_lake:birder:toward"


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://trail_passers_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var dir := _env("SHOT_DIR", "/tmp/shots")
	DirAccess.make_dir_recursive_absolute(dir)
	TrailPassers.enabled = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	var passers: TrailPassers
	for child in world.get_children():
		if child is TrailPassers:
			passers = child
	for spec in _env("SHOTS", DEFAULT).split(","):
		var parts := spec.split(":")
		var id := parts[0]
		GameClock.season = GameClock.Season.SUMMER
		GameClock.day = 20
		GameClock.minutes = 10 * 60 + 30
		await world.go_to_region(id)
		GameClock.paused = true
		GameClock.minutes = 10 * 60 + 30
		GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
		var region: Region = world.region
		var ground := region.get_ground()
		var cell := _middle_trail_cell(ground, region)
		if cell.x == -99999:
			print("no trail in ", id)
			continue
		var player: Player = world.player
		player.global_position = ground.to_global(ground.map_to_local(cell)) + Vector2(-18, 0)
		player.velocity = Vector2.ZERO
		for i in 3:
			await get_tree().physics_frame
		world._settle_view()
		for i in 20:
			await get_tree().process_frame
		passers._clear()
		var how := parts[2] if parts.size() > 2 else "toward"
		player.velocity = Vector2.RIGHT * 100.0
		var party := passers.send_one(region, player, parts[1], how)
		player.velocity = Vector2.ZERO
		if party.is_empty():
			print("nobody sent in ", id)
			continue
		var lead: TrailPasser = party[0]
		if how == "rest":
			# walk up to them
			var to := lead.global_position
			for i in 600:
				await get_tree().physics_frame
				if not is_instance_valid(lead):
					break
				var gap := to - player.global_position
				if gap.length() < 90.0:
					break
				player.global_position += gap.normalized() * 3.0
		else:
			for i in 1500:
				await get_tree().physics_frame
				player.global_position = ground.to_global(ground.map_to_local(cell)) + Vector2(-18, 0)
				if not is_instance_valid(lead) or (lead.said_hello() != "" and lead.global_position.distance_to(player.global_position) < 70.0):
					break
		for i in 3:
			await get_tree().process_frame
		var path := "%s/trail_passers_%s.png" % [dir, id]
		get_viewport().get_texture().get_image().save_png(path)
		print("shot ", path)
	get_tree().quit()


func _middle_trail_cell(ground: TileMapLayer, region: Region) -> Vector2i:
	var cells := ground.get_used_cells().filter(func(c: Vector2i) -> bool: return TrailPassers.is_trail_cell(ground, c))
	var bounds := region.get_bounds()
	var best := Vector2i(-99999, -99999)
	var best_score := -1
	for i in range(0, cells.size(), maxi(1, cells.size() / 60)):
		var c: Vector2i = cells[i]
		if not bounds.grow(-600.0).has_point(ground.to_global(ground.map_to_local(c))):
			continue
		var score := 0
		for dy in range(-14, 15, 2):
			for dx in range(-20, 21, 2):
				if TrailPassers.is_trail_cell(ground, c + Vector2i(dx, dy)):
					score += 1
		if score > best_score:
			best_score = score
			best = c
	return best
