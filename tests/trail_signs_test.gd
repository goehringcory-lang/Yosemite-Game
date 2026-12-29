extends Node
## Checks the wayfinding pass: the pointer's way over the trails and roads
## (Tracker.route), the trail signposts every area gets beside its ways out
## (Fingerposts), the plate that shows by one, and following quests from the
## Quests tab.
##
## Every outdoor area is loaded once: each trail or road out of it must be
## on a post, every post must stand on open ground inside the area, and the
## first step of the way to anywhere must be something in the area the
## pointer can point at.
## Run: godot --headless --path . res://tests/trail_signs_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://trail_signs_test_save.json"
	SaveManager.delete_save()
	_routes()
	await _every_area()
	await _plate_and_journal()
	SaveManager.delete_save()
	print("%d failure(s)" % failures)
	get_tree().quit(failures)


func _first(from: String, to: String) -> String:
	var trip := Tracker.route(from, to)
	return str(trip.steps[0].to) if not trip.is_empty() else ""


# ---------------------------------------------------------------- routes

func _routes() -> void:
	# the old rule (the exit nearest the goal as the crow flies) sent you
	# back to Tuolumne for May Lake; the trail goes on past McGee Lake
	check(_first("glen_aulin", "may_lake") == "mcgee_lake", "from Glen Aulin, May Lake is on past McGee Lake (%s)" % _first("glen_aulin", "may_lake"))
	check(_first("tuolumne_meadows", "glen_aulin") == "glen_aulin", "from Tuolumne Meadows, Glen Aulin is straight up its trail")
	# (it's spring and the snow has the high country shut: skis go up anyway)
	check(Tracker.route("ahwahnee_meadow", "tuolumne_meadows").is_empty(), "no way up to Tuolumne through the spring snow on foot")
	Gear.add(SkiTouring.SKIS)
	var trip := Tracker.route("ahwahnee_meadow", "tuolumne_meadows")
	check(not trip.is_empty() and int(trip.minutes) > 60, "the Valley to Tuolumne is a long way (%s min)" % trip.get("minutes", "?"))
	check(Tracker.time_text(45) == "45 min" and Tracker.time_text(84) == "1 h 20 min" and Tracker.time_text(240) == "4 h", "times read nicely")
	# anywhere the travel graph reaches, the pointer finds a way too
	var g := TravelNet.graph()
	var missing: Array[String] = []
	for from: String in ["yosemite_village", "tuolumne_meadows", "glacier_point", "wawona", "hetch_hetchy", "merced_lake"]:
		if not g.has(from):
			continue
		for to: String in g:
			if to == from or g[to].indoors:
				continue
			if not TravelNet.route(from, to).is_empty() and Tracker.route(from, to).is_empty():
				missing.append("%s>%s" % [from, to])
	check(missing.is_empty(), "the pointer has a way wherever the travel graph does %s" % [missing.slice(0, 6)])


# ---------------------------------------------------------------- every area

func _every_area() -> void:
	var g := TravelNet.graph()
	var ids: Array = g.keys()
	ids.sort()
	var unsigned: Array[String] = []
	var walled: Array[String] = []
	var outside: Array[String] = []
	var crowded: Array[String] = []
	var doubled: Array[String] = []
	var no_way: Array[String] = []
	var posts_total := 0
	var areas := 0
	var goals := ["tuolumne_meadows", "yosemite_village", "glacier_point", "glen_aulin", "wawona"]
	for id: String in ids:
		if g[id].indoors:
			continue
		var scene: PackedScene = load(TravelNet.REGION_DIR + id + ".tscn")
		if scene == null:
			continue
		var region: Region = scene.instantiate()
		add_child(region)
		for i in 3:
			await get_tree().physics_frame
		areas += 1
		Fingerposts.place(region)
		var posts: Array[Fingerpost] = []
		for node in region.find_children("*", "Fingerpost", true, false):
			posts.append(node as Fingerpost)
		posts_total += posts.size()
		var signed := {}
		for post in posts:
			for arm: Dictionary in post.arms:
				signed[arm.to] = true
				check_arm(arm, id, post)
			if not region.get_bounds().has_point(post.position):
				outside.append("%s/%s" % [id, post.name])
			if not post.borrowed and not Fingerposts._clear(region, region.get_world_2d().direct_space_state, post.position) \
					and Fingerposts._clear(region, region.get_world_2d().direct_space_state, Fingerposts.center_of(region.find_child(post.name.trim_prefix("Fingerpost_"), true, false))):
				walled.append("%s/%s" % [id, post.name])
			for other in posts:
				if other != post and not other.borrowed and not post.borrowed and other.position.distance_to(post.position) < Fingerposts.MERGE:
					crowded.append("%s/%s" % [id, post.name])
		# one trail sign at a spot: the signs baked into the area and the posts
		# that draw their own stand apart
		var standing: Array[Node2D] = []
		for node: Node in region.find_children("*", "", true, false):
			if TrailSignArt.is_trail_sign(node) or (node is Fingerpost and not (node as Fingerpost).borrowed):
				standing.append(node as Node2D)
		for i in standing.size():
			for j in range(i + 1, standing.size()):
				if standing[i].global_position.distance_to(standing[j].global_position) < 100.0:
					doubled.append("%s/%s+%s" % [id, standing[i].name, standing[j].name])
		for way: Node in Fingerposts.ways(region):
			var arm := Fingerposts.arm_of(region, way)
			if not arm.is_empty() and not signed.has(arm.to):
				unsigned.append("%s/%s" % [id, way.name])
		var exits: Array = region.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is RegionExit or n is RegionDoor)
		for goal: String in goals:
			if goal == id or not g.has(goal):
				continue
			var trip := Tracker.route(id, goal)
			if trip.is_empty():
				continue
			# a way from a story overlay (World lays those on in play) isn't
			# in the bare area
			var in_scene := FileAccess.get_file_as_string(TravelNet.REGION_DIR + id + ".tscn").contains('"%s"' % trip.steps[0].to)
			if Tracker.way_node(region, exits, trip.steps[0]) == null and (in_scene or trip.steps[0].mode == "drive"):
				no_way.append("%s>%s (%s %s)" % [id, goal, trip.steps[0].mode, trip.steps[0].to])
		region.queue_free()
		await get_tree().process_frame
	print("%d areas, %d signposts" % [areas, posts_total])
	check(posts_total > areas, "the areas got signposts (%d in %d areas)" % [posts_total, areas])
	check(unsigned.is_empty(), "every trail and road out is on a signpost %s" % [unsigned.slice(0, 8)])
	check(walled.is_empty(), "no signpost stands in a wall or the water %s" % [walled.slice(0, 8)])
	check(outside.is_empty(), "every signpost is inside its area %s" % [outside.slice(0, 8)])
	check(crowded.is_empty(), "signposts close together are one post %s" % [crowded.slice(0, 8)])
	check(doubled.is_empty(), "no two trail signs stand side by side %s" % [doubled.slice(0, 8)])
	check(no_way.is_empty(), "the first step of every way out is something in the area to point at %s" % [no_way.slice(0, 8)])


var _bad_arms := 0


func check_arm(arm: Dictionary, id: String, post: Fingerpost) -> void:
	if str(arm.name) == "" or not (arm.dir is Vector2) or float(arm.miles) < 0.0:
		_bad_arms += 1
		if _bad_arms <= 3:
			check(false, "%s/%s has a sign arm with a name and a way (%s)" % [id, post.name, arm])


# ---------------------------------------------------------------- in play

func _plate_and_journal() -> void:
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	for node in world.find_children("*", "FirstDay", false, false):
		node.set("done", PackedStringArray(FirstDay.LESSONS))
	GameClock.season = GameClock.Season.SUMMER
	await world.go_to_region("tuolumne_meadows", "arrival")
	for i in 10:
		await get_tree().physics_frame
	var plate: SignPlate = null
	for node in world.hud.find_children("*", "Control", true, false):
		if node is SignPlate:
			plate = node
	check(plate != null, "the HUD has a sign plate")
	var post: Fingerpost = null
	for node in world.region.find_children("*", "Fingerpost", true, false):
		for arm: Dictionary in (node as Fingerpost).arms:
			if arm.to == "glen_aulin":
				post = node
	check(post != null, "Tuolumne Meadows has a signpost for the Glen Aulin Trail")
	if post and plate:
		MapFog.track({"kind": "area", "id": "glen_aulin", "label": "Glen Aulin", "lonlat": MapFog.region_lonlat("glen_aulin"), "region": "glen_aulin"})
		world.player.global_position = post.global_position + Vector2(0, 20)
		for i in 60:
			await get_tree().process_frame
		check(plate._alpha > 0.5 and plate._shown == post, "standing by it, its plate shows")
		var gold := plate.lines(post).filter(func(row: Dictionary) -> bool: return row.gold)
		check(gold.size() == 1 and str(gold[0].name).contains("Glen Aulin"), "following Glen Aulin, its way is gold on the plate")
		world.player.global_position = post.global_position + Vector2(400, 300)
		for i in 60:
			await get_tree().process_frame
		check(plate._alpha < 0.1, "walking on, it goes")
		MapFog.untrack()
	# following quests from the Quests tab
	var journal: Journal = null
	for node in world.find_children("*", "Journal", false, false):
		journal = node
	check(journal != null, "the world has a journal")
	if journal:
		var list := journal.followable()
		check(not list.is_empty(), "a new game has a quest to follow (%d)" % list.size())
		if not list.is_empty():
			journal.open(Journal.Tab.QUESTS)
			journal.follow_next()
			check(str(MapFog.tracked.get("id", "")) == list[0].quest.id, "[E] on the Quests tab follows the first (%s)" % list[0].quest.title)
			for i in list.size():
				journal.follow_next()
			check(MapFog.tracked.is_empty(), "and past the last, nothing")
			journal.close()
