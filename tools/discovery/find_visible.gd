extends Node
## Checks that every hidden find (Finds) can actually be seen where it lies:
## renders the ground round it with its FindSpot shown and then hidden, and
## counts the pixels that change. A find under a tree canopy, a trunk or
## the baked edge woods changes almost none (find_spots.tscn only knows
## about sprites, not tile layers or baked woods). For each one that's
## hidden, it tries spots nearby (rings out to SEARCH px) that the player
## can walk to and that are off the path, and prints the nearest one where
## the find shows. Needs a window and a GPU:
##
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path . res://tools/discovery/find_visible.tscn
##   SHOT_FINDS=id,id ...   only these finds
##
## Prints "HIDDEN <id> <pixels>" and "MOVE <id> x,y" lines; nothing for a
## find that shows. Move them by hand in data/park/finds.json (and run
## tests/finds_test.tscn): a hand-picked spot by a boulder or a creek bend
## reads better than whatever this finds first.

const WalkCheck := preload("res://scripts/story/find_walk.gd")
## A find counts as hidden when fewer of its icon's pixels than this share
## change on screen (a thin piton or fly has few pixels to start with).
const SEEN := 0.45
const SEARCH := 160
const RING := 24.0


func _ready() -> void:
	var only := OS.get_environment("SHOT_FINDS").split(",", false)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(96, 96)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var camera := Camera2D.new()
	viewport.add_child(camera)
	GameClock.paused = true
	var by_region := {}
	for find: Dictionary in Finds.all():
		if find.has("pos") and (only.is_empty() or find.id in only):
			(by_region.get_or_add(find.region, []) as Array).append(find)
	var hidden := 0
	for region_id: String in by_region:
		var region: Region = load("res://scenes/regions/%s.tscn" % region_id).instantiate()
		viewport.add_child(region)
		StoryContent.attach(region)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var walked: Dictionary = {}
		var off: Dictionary = {}
		for find: Dictionary in by_region[region_id]:
			var seasons: Array = find.get("seasons", [])
			GameClock.season = Finds.SEASONS[seasons[0]] if not seasons.is_empty() else GameClock.Season.SUMMER
			var hours: Array = find.get("hours", [])
			GameClock.minutes = (int(hours[0]) + 1) * 60 if hours.size() == 2 else 12 * 60
			var spot := region.entities.get_node_or_null("Find_" + str(find.id)) as FindSpot
			if spot == null:
				continue
			var pos := Vector2(find.pos[0], find.pos[1])
			var full := _pixels(Finds.icon_of(find))
			var seen := await _seen(viewport, camera, spot, pos)
			if seen >= SEEN * full:
				continue
			hidden += 1
			print("HIDDEN %s %d of %d" % [find.id, seen, full])
			if walked.is_empty():
				walked = WalkCheck.new().walk(region, WalkCheck.start_of(region).global_position)
				off = WalkCheck.path_distance(region.get_ground())
			var ground := region.get_ground()
			var moved := false
			var radius := RING
			while radius <= SEARCH and not moved:
				var steps := int(TAU * radius / RING)
				for i in steps:
					var at := pos + Vector2.from_angle(TAU * i / steps) * radius
					at = (at / WalkCheck.STEP).round() * WalkCheck.STEP
					if not WalkCheck.reaches(walked, at, 8.0):
						continue
					if int(off.get(ground.local_to_map(ground.to_local(at)), 99)) < 1:
						continue
					if await _seen(viewport, camera, spot, at) >= 0.8 * full:
						print("MOVE %s %d,%d" % [find.id, int(at.x), int(at.y)])
						moved = true
						break
				radius += RING
			spot.position = pos
		viewport.remove_child(region)
		region.free()
	print("%d hidden" % hidden)
	get_tree().quit()


## Roughly how many screen pixels [param icon] covers, drawn 16 px wide.
func _pixels(icon: Texture2D) -> int:
	if icon == null:
		return 0
	var image := icon.get_image()
	if image.is_compressed():
		image.decompress()
	var n := 0
	for y in image.get_height():
		for x in image.get_width():
			n += int(image.get_pixel(x, y).a > 0.5)
	var scale := minf(16.0 / image.get_width(), 1.0)
	return int(n * scale * scale)


## How many pixels change when [param spot] stands at [param at] and shows,
## against it hidden.
func _seen(viewport: SubViewport, camera: Camera2D, spot: FindSpot, at: Vector2) -> int:
	spot.position = at
	camera.position = at + Vector2(0, -8)
	spot.visible = true
	spot.set_process(false)
	for i in 3:
		await get_tree().process_frame
	var shown := viewport.get_texture().get_image()
	spot.visible = false
	for i in 3:
		await get_tree().process_frame
	var bare := viewport.get_texture().get_image()
	var changed := 0
	for y in range(28, 68):
		for x in range(28, 68):
			var a := shown.get_pixel(x, y)
			var b := bare.get_pixel(x, y)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.12:
				changed += 1
	return changed
