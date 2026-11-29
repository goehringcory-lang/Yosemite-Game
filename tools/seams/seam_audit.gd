extends Node
## Walks the player over every seam in the park in the real game and saves
## frames just before and just after each crossing, all from one camera held
## still over the seam, so anything that changes as one area hands over to
## the next (the grade, the mist, the backdrops, the woods past the maps)
## shows as a difference between two pictures of the same ground.
## tools/seams/seam_pops.py measures them. Prints each seam it finds:
##   SEAM  a:Exit -> b  high=<a>/<b>  ft=<a>/<b>
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://); SHOT_NOPNG=1 skips them
##   SHOT_HOUR   game hour (default 12)
##   SHOT_SEASON 0 spring, 1 summer, 2 fall, 3 winter (default 1)
##   SHOT_ONLY   only seams whose "a:Exit" contains one of these (comma-separated)
## Run: SHOT_DIR=/tmp/audit xvfb-run -a godot --path . res://tools/seams/seam_audit.tscn

const STEP := 3.0


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


## Every seam once, as [region id, exit name, target id], read from the scenes.
static func all_seams() -> Array:
	var out: Array = []
	var seen := {}
	var cache := {}
	for file in DirAccess.get_files_at("res://scenes/regions/"):
		if not file.ends_with(".tscn"):
			continue
		var id := file.get_basename()
		var a := _load(id, cache)
		if a == null or a.indoors:
			continue
		for exit in Seam.candidates(a):
			var b := _load(exit.target_region, cache)
			if b == null or b.indoors:
				continue
			# Seam.make needs the maps in the tree for their bounds only
			var s := Seam.make(a, exit, b)
			if s == null:
				continue
			var key := [id, exit.target_region]
			key.sort()
			if seen.has(str(key)):
				continue
			seen[str(key)] = true
			out.append([id, String(exit.name), exit.target_region])
	for r: Region in cache.values():
		if r:
			r.free()
	return out


static func _load(id: String, cache: Dictionary) -> Region:
	if cache.has(id):
		return cache[id]
	var path := "res://scenes/regions/%s.tscn" % id
	var r: Region = null
	if ResourceLoader.exists(path):
		r = load(path).instantiate() as Region
	cache[id] = r
	return r


func _ready() -> void:
	SaveManager.save_path = "user://seam_audit_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	Settings.wayfinding = false
	Wind.enabled = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.season = int(_env("SHOT_SEASON", "1"))
	var minutes := roundi(float(_env("SHOT_HOUR", "12")) * 60.0)
	var dir := _env("SHOT_DIR", "user://")
	var pngs := OS.get_environment("SHOT_NOPNG") != "1"
	var only := OS.get_environment("SHOT_ONLY")
	var seams := all_seams()
	print("SEAMS %d" % seams.size())
	for s: Array in seams:
		var tag := "%s:%s" % [s[0], s[1]]
		if only != "" and not Array(only.split(",")).any(func(part: String) -> bool: return tag.contains(part)):
			continue
		await world.go_to_region(s[0], "arrival")
		GameClock.minutes = minutes
		GameClock.paused = true
		world.hud.visible = false
		var exit := world.region.find_child(s[1], true, false) as RegionExit
		var bounds: Rect2 = world.region.get_bounds()
		var at: Vector2 = world.region.to_local(exit.global_position).clamp(bounds.position + Vector2(48, 48), bounds.end - Vector2(48, 48))
		world.player.global_position = world.region.to_global(at)
		world._update_seam(true)
		var seam: Seam = world.seam
		if seam == null or seam.exit != exit:
			print("SEAM %s -> %s  NOT LAID OUT" % [tag, s[2]])
			continue
		var side := Vector2(seam.side)
		# A camera of our own, held still over the seam on the first map
		# whichever map is the player's: so the two pictures show exactly the
		# same ground, and anything that differs changed at the crossing.
		var home: Region = world.region
		var spot: Vector2 = seam.point
		var cam := Camera2D.new()
		cam.zoom = world._camera().zoom
		add_child(cam)
		cam.global_position = home.to_global(spot)
		cam.make_current()
		var start: Vector2 = seam.point - side * 140.0
		world.player.process_mode = Node.PROCESS_MODE_DISABLED
		world.player.global_position = world.region.to_global(start)
		for f in 40:
			cam.global_position = home.to_global(spot)
			await get_tree().process_frame
		var early: Image = null
		var before: Image = null
		var after: Image = null
		var from: String = world.region.region_id
		var frames_after := -1
		for f in 400:
			if frames_after < 0:
				world.player.global_position += side * STEP
			await get_tree().physics_frame
			cam.global_position = home.to_global(spot)
			await get_tree().process_frame
			if world.region.region_id != from and frames_after < 0:
				frames_after = 0
			if frames_after < 0:
				early = before
				before = get_viewport().get_texture().get_image()
			else:
				cam.global_position = home.to_global(spot)
				frames_after += 1
				if frames_after == 4:
					after = get_viewport().get_texture().get_image()
					break
		world.player.process_mode = Node.PROCESS_MODE_INHERIT
		cam.queue_free()
		world._camera().make_current()
		if after == null:
			print("SEAM %s -> %s  NO CROSSING" % [tag, s[2]])
			continue
		print("SEAM %s -> %s  high=%s/%s  ft=%d/%d" % [tag, s[2],
			HighCountry.is_high(s[0]), HighCountry.is_high(s[2]),
			Climate.elevation(s[0], _hub(s[0])), Climate.elevation(s[2], _hub(s[2]))])
		if pngs:
			if early:
				early.save_png("%s/%s_%s_0.png" % [dir, s[0], s[1]])
			before.save_png("%s/%s_%s_a.png" % [dir, s[0], s[1]])
			after.save_png("%s/%s_%s_b.png" % [dir, s[0], s[1]])
	get_tree().quit()


static func _hub(id: String) -> String:
	var path := "res://scenes/regions/%s.tscn" % id
	var r := load(path).instantiate() as Region
	var hub := r.hub_id
	r.free()
	return hub
