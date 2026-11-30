extends Node
## Checks the ValleyAtlas (data/park/valley_atlas.json), which places the
## Valley floor's areas in one frame so World lays out all of them near the
## view at once: each entry's bounds are its map's, no two maps lie over each
## other (past a seam's own overlap), every seam between two of them agrees
## with the atlas within a few pixels, and in the world, walking about where
## several meet, areas are laid out around the player's and stay put on
## screen as the player crosses from one to the next.
## Run: godot --headless --path . res://tests/valley_atlas_test.tscn
## Exit code is the number of failed checks.

## How far (px) a seam's own lining up (exit, spawn, nudge) may be from where
## the atlas puts the next map.
const SEAM_SLACK := 8.0

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://valley_atlas_test_save.json"
	SaveManager.delete_save()
	_check_data()
	Engine.time_scale = 4.0
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	await _check_world(world)
	SaveManager.delete_save()
	get_tree().quit(failures)


func _check_data() -> void:
	var ids := ValleyAtlas.ids()
	check(ids.size() >= 10, "the atlas places the Valley's areas (%d)" % ids.size())
	var made := {}
	for id: String in ids:
		var path := "res://scenes/regions/%s.tscn" % id
		if not ResourceLoader.exists(path):
			check(false, "%s has a region scene" % id)
			continue
		var r: Region = (load(path) as PackedScene).instantiate()
		add_child(r)
		made[id] = r
		check(not r.indoors, "%s is outdoors" % id)
		var own := r.get_bounds()
		var listed := ValleyAtlas.rect_in(id, id)
		check(own == listed, "%s: the atlas has its map's bounds (%s, listed %s)" % [id, own, listed])
	var overlaps := 0
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a := ValleyAtlas.rect_in(ids[0], ids[i])
			var b := ValleyAtlas.rect_in(ids[0], ids[j])
			var over := a.intersection(b)
			if over.has_area() and minf(over.size.x, over.size.y) > Seam.OVERLAP + 1.0:
				overlaps += 1
				check(false, "%s and %s don't lie over each other (%s)" % [ids[i], ids[j], over.size])
	check(overlaps == 0, "no two areas in the atlas lie over each other")
	var seams := 0
	for id: String in made:
		var r: Region = made[id]
		for exit in Seam.candidates(r):
			var n: Region = made.get(exit.target_region)
			if n == null:
				continue
			var own := Seam.make(r, exit, n, true, false)
			if own == null:
				continue
			seams += 1
			var want := ValleyAtlas.delta(id, n.region_id)
			check(own.offset.distance_to(want) <= SEAM_SLACK,
					"%s %s: the seam into %s lines up where the atlas puts it (%s vs %s)" % [id, exit.name, n.region_id, own.offset, want])
			check(Seam.make(r, exit, n).offset == want, "and is laid out exactly there")
	check(seams >= 10, "found the seams between atlas areas (%d)" % seams)
	for r: Region in made.values():
		r.free()


## Tenaya Canyon is narrow: from its middle, Mirror Lake to the west and
## Crow's Camp to the east are both in sight. Walking west into Mirror Lake,
## nothing is streamed in or out at the crossing, and the area left behind
## stays where it was on screen.
func _check_world(world: Node) -> void:
	var stream: WorldStream = world.stream
	await world.go_to_region("tenaya_canyon", "arrival")
	var r: Region = world.region
	var bounds := r.get_bounds()
	var road: Vector2 = r.to_local(world.player.global_position)
	world.player.global_position = r.to_global(Vector2(bounds.get_center().x, road.y))
	# Both neighbours stream in over about 110 frames; wait up to 300 so a
	# busy machine doesn't fail it.
	for i in 300:
		await get_tree().process_frame
		var ids: Array = stream.loaded_regions().map(func(x: Region) -> String: return x.region_id)
		if i >= 120 and "mirror_lake" in ids and "crows_camp" in ids:
			break
	var both: Array = stream.loaded_regions().map(func(x: Region) -> String: return x.region_id)
	check("mirror_lake" in both and "crows_camp" in both,
			"from the middle of Tenaya Canyon, Mirror Lake and Crow's Camp are both laid out (%s)" % [both])
	check(world._extras.size() >= 1, "one of them as an area around it, not the seam's (%s)" % [world._extras.keys()])
	world.player.global_position = r.to_global(Vector2(bounds.position.x + 360.0, road.y))
	for i in 120:
		await get_tree().process_frame
	var laid: Array = stream.loaded_regions().map(func(x: Region) -> String: return x.region_id)
	check("mirror_lake" in laid, "by Tenaya Canyon's west edge, Mirror Lake is laid out (%s)" % [laid])
	var came: Array[String] = []
	var went: Array[String] = []
	stream.region_streamed_in.connect(func(x: Region) -> void: came.append(x.region_id))
	stream.region_streamed_out.connect(func(x: Region) -> void: went.append(x.region_id))
	var mirror: Region = world._regions.get("mirror_lake")
	var on_screen := Vector2.INF
	if mirror:
		on_screen = mirror.global_position - (world._camera() as Camera2D).get_screen_center_position()
	Input.action_press("move_left")
	var crossed := false
	for i in 900:
		if world.region.region_id == "mirror_lake":
			crossed = true
			break
		await get_tree().process_frame
	Input.action_release("move_left")
	check(crossed, "walked west over into Mirror Lake")
	check(went.is_empty(), "nothing was taken away walking over (%s)" % [went])
	if mirror:
		var now: Vector2 = mirror.global_position - (world._camera() as Camera2D).get_screen_center_position()
		# the view walked on a little meanwhile: Mirror Lake moved on screen
		# only by that walk, west to east, not by any jump up or down
		check(absf(now.y - on_screen.y) < 24.0, "Mirror Lake stayed put on screen, up and down (%.1f px)" % (now.y - on_screen.y))
	var behind: Region = world._regions.get("tenaya_canyon")
	check(behind != null and stream.is_streamed(behind), "Tenaya Canyon behind is still laid out")
	if behind:
		check(behind.position.is_equal_approx(ValleyAtlas.delta("mirror_lake", "tenaya_canyon")),
				"where the atlas puts it beside Mirror Lake (%s)" % behind.position)
