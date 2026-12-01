extends Node
## Screenshots of the wayfinding pass: trail signposts (Fingerpost) with their
## plates at a few junctions, the tracker leading over the trail graph, and
## the park map. Prints how many posts each area got.
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_SCALE  integer upscale (default 2)
##   SHOT_ONLY   comma-separated shot names to take (default all)
## Run: SHOT_DIR=/tmp/shots godot --path . res://tools/shots/wayfinding_shot.tscn

const JUNCTIONS := [
	["tuolumne_meadows", "glen_aulin"],
	["glen_aulin", "may_lake"],
	["cathedral_lakes", "sunrise_camp"],
	["glacier_point", "illilouette"],
	["curry_village", "glacier_point"],
]

var _dir := "user://"
var _scale := 2
var _only: PackedStringArray = []


func _snap(shot_name: String) -> void:
	for i in 12:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if _scale > 1:
		image.resize(image.get_width() * _scale, image.get_height() * _scale, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/wayfinding_%s.png" % [_dir, shot_name])
	print("saved ", shot_name)


func _wants(shot_name: String) -> bool:
	return _only.is_empty() or _only.has(shot_name)


func _ready() -> void:
	SaveManager.save_path = "user://wayfinding_shot_save.json"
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
	GameClock.paused = true
	for node in world.find_children("*", "FirstDay", false, false):
		node.set("done", PackedStringArray(FirstDay.LESSONS))
	for pair: Array in JUNCTIONS:
		var id: String = pair[0]
		if not _wants(id):
			continue
		await world.go_to_region(id, "arrival")
		for i in 6:
			await get_tree().physics_frame
		Fingerposts.place(world.region)
		var posts: Array = world.region.find_children("Fingerpost_*", "Fingerpost", true, false)
		print("%s: %d posts" % [id, posts.size()])
		MapFog.track({"kind": "area", "id": pair[1], "label": MapFog.region_name(pair[1]), "lonlat": MapFog.region_lonlat(pair[1]), "region": pair[1]})
		var best: Fingerpost = null
		for post: Fingerpost in posts:
			for arm in post.arms:
				print("   ", post.name, " ", arm.name, " / ", arm.trail, " ", arm.miles, " mi", " borrowed" if post.borrowed else "")
			if Tracker.route(id, pair[1]).is_empty():
				continue
			var first: Dictionary = Tracker.route(id, pair[1]).steps[0]
			for arm in post.arms:
				if arm.to == first.to:
					best = post
		if best == null and not posts.is_empty():
			best = posts[0]
		if best:
			world.player.global_position = best.global_position + Vector2(-18, 22)
			world._settle_view() if world.has_method("_settle_view") else null
		await get_tree().create_timer(1.2).timeout
		await _snap(id)
	if _wants("map"):
		# a few days' walking, then the park map following May Lake from Glen Aulin
		MapFog.start_new_game()
		for id: String in ["curry_village", "yosemite_village", "glacier_point", "tuolumne_meadows", "glen_aulin", "cathedral_lakes", "tenaya_lake", "mcgee_lake"]:
			await world.go_to_region(id, "arrival")
			for i in 3:
				await get_tree().process_frame
			MapFog.walk(world.region, world.region.to_local(world.player.global_position))
		await world.go_to_region("glen_aulin", "arrival")
		for i in 4:
			await get_tree().process_frame
		MapFog.track({"kind": "area", "id": "may_lake", "label": "May Lake", "lonlat": MapFog.region_lonlat("may_lake"), "region": "may_lake"})
		world.open_map()
		var map: ParkMap = world.park_map
		map._tab = ParkMap.Tab.PARK
		map._hover_nearest()
		map._refresh()
		await _snap("map")
		map._set_zoom(1)
		await _snap("map_whole")
		map.close()
	get_tree().quit()
