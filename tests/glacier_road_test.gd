extends Node
## The Glacier Point Road country (tools/hubs/rebuild_glacier_road.sh):
## Badger Pass, Dewey Point and Ostrander Lake stand where the real places
## are, count under Glacier Point's hub, and have what the real ones have
## (the 1935 lodge and its chairlifts, Summit Meadow; Stanford, Crocker and
## Dewey Points in order west to east along the rim with El Capitan painted
## over the drop; the stone ski hut under Horse Ridge). The ways between
## them join both ways, the way the real roads and trails do: Glacier Point
## Road walks on from Bridalveil Creek to Badger Pass and down to the Wawona
## Road; the McGurk Meadow trail walks on from Bridalveil Creek to the rim;
## the Pohono Trail runs Tunnel View -> Dewey Point -> Taft Point; the
## Ostrander Lake trail leaves the road across from the campground. Then a
## walk over the McGurk seam carries on into Dewey Point with no fade.
## Run: godot --headless --path . res://tests/glacier_road_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _region(id: String) -> Region:
	var r: Region = load("res://scenes/regions/%s.tscn" % id).instantiate()
	add_child(r)
	return r


func _ready() -> void:
	await get_tree().process_frame
	_check_badger_pass()
	_check_dewey_point()
	_check_ostrander_lake()
	_check_links()
	await _check_walk_over()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _check_badger_pass() -> void:
	var r := _region("badger_pass")
	check(r.region_id == "badger_pass" and r.hub_id == "glacier_point", "Badger Pass counts under Glacier Point")
	check(r.geo_anchor.distance_to(Vector2(-119.6636, 37.6619)) < 0.003, "Badger Pass is at 37.662 N, 119.664 W")
	check(Climate.elevation("badger_pass") == 7300, "the ski area's base is about 7,200 feet")
	check(r.walk_minutes > 0, "walking past Badger Pass takes clock time")
	var lodge := r.entities.get_node_or_null("BadgerPassLodge")
	check(lodge != null and "1935" in String(lodge.get("text")), "the 1935 lodge stands at the foot of the runs")
	check(r.entities.get_node_or_null("EagleLift") != null and r.entities.get_node_or_null("BruinLift") != null,
		"Eagle and Bruin chairlifts run up the hill")
	check(r.find_child("SummitMeadow", true, false) != null, "Summit Meadow is a place on the map")
	var west := r.find_child("GlacierPointRoadWest", true, false) as RegionExit
	check(west != null and west.travel_to != "", "the road drives on down to Chinquapin and the Wawona Road")
	r.queue_free()


func _check_dewey_point() -> void:
	var r := _region("dewey_point")
	check(r.region_id == "dewey_point" and r.hub_id == "glacier_point", "Dewey Point counts under Glacier Point")
	check(Backcountry.is_backcountry("dewey_point"), "a night at Crocker Point is a night in the wilderness")
	check("dewey_point" in Discoveries.VIEWPOINTS, "Dewey Point looks over the Valley")
	var xs := []
	for m in ["stanford_point", "crocker_point", "dewey_point"]:
		var n := r.get_node_or_null("Markers/" + m) as Node2D
		check(n != null, "Dewey Point's map has a %s marker" % m)
		xs.append(n.position.x if n else 0.0)
	check(xs[0] < xs[1] and xs[1] < xs[2], "Stanford, Crocker and Dewey Points run west to east")
	var dewey := r.get_node_or_null("Markers/dewey_point") as Node2D
	var crocker := r.get_node_or_null("Markers/crocker_point") as Node2D
	check(dewey and crocker and dewey.position.y < crocker.position.y, "Dewey Point juts out furthest over the Valley")
	var view := r.find_child("DeweyPointView", true, false) as Sprite2D
	check(view != null and view.material is ShaderMaterial
		and String((view.material as ShaderMaterial).get_shader_parameter("painting").resource_path).ends_with("dewey_vista.png"),
		"the drop shows the painting of El Capitan across the Valley")
	check(r.entities.get_node_or_null("DeweyPointCamp") is BackcountryCamp, "there's a backcountry camp back from the rim")
	r.queue_free()


func _check_ostrander_lake() -> void:
	var r := _region("ostrander_lake")
	check(r.region_id == "ostrander_lake" and r.hub_id == "glacier_point", "Ostrander Lake counts under Glacier Point")
	check(Climate.elevation("ostrander_lake") == 8500, "the lake is at 8,500 feet")
	var hut := r.entities.get_node_or_null("OstranderHut")
	check(hut != null and "1941" in String(hut.get("text")), "the 1941 stone ski hut stands by the lake")
	var ridge := r.get_node_or_null("Markers/hut") as Node2D
	var lake := r.get_node_or_null("Markers/lake") as Node2D
	check(ridge and lake and ridge.position.y > lake.position.y, "the hut is on the near shore, Horse Ridge across the lake")
	r.queue_free()


## Every link here, and its way back.
func _check_links() -> void:
	var links := [
		# [from region, node, to region, spawn, seam (minutes 0)]
		["bridalveil_creek", "GlacierPointRoadSouth", "badger_pass", "north", true],
		["badger_pass", "GlacierPointRoadNorth", "bridalveil_creek", "south", true],
		["bridalveil_creek", "McGurkMeadowTrail", "dewey_point", "mcgurk_trail", true],
		["dewey_point", "McGurkMeadowTrail", "bridalveil_creek", "mcgurk_trail", true],
		["dewey_point", "PohonoTrailEast", "taft_point", "west", false],
		["taft_point", "PohonoTrailWest", "dewey_point", "pohono_east", false],
		["dewey_point", "PohonoTrailWest", "tunnel_view", "arrival", false],
		["bridalveil_creek", "OstranderLakeTrail", "ostrander_lake", "trail", false],
		["ostrander_lake", "OstranderTrail", "bridalveil_creek", "ostrander_trailhead", false],
	]
	for l: Array in links:
		var r := _region(l[0])
		var node := r.find_child(l[1], true, false)
		check(node != null and node.get("target_region") == l[2] and node.get("target_spawn") == l[3],
			"%s's %s goes to %s/%s" % [l[0], l[1], l[2], l[3]])
		if node:
			var mins := int(node.get("minutes"))
			check((mins == 0) == bool(l[4]), "%s's %s is %s" % [l[0], l[1], "a seam" if l[4] else "a timed trail (%d min)" % mins])
		r.queue_free()
		var there := _region(l[2])
		check(there.get_node_or_null("Markers/" + l[3]) != null, "%s has the spawn %s" % [l[2], l[3]])
		there.queue_free()
	# Tunnel View's trail up the rim now comes out at Dewey Point.
	var story: Node = load("res://scenes/story/content/tunnel_view.tscn").instantiate()
	var up := story.get_node_or_null("PohonoTrailUp")
	check(up != null and up.get("target_region") == "dewey_point" and up.get("target_spawn") == "west",
		"Tunnel View's Pohono Trail climbs to Dewey Point")
	story.free()
	# Taft Point's promontory is Profile Cliff; Crocker Point is out west.
	var taft := _region("taft_point")
	check(taft.find_child("ProfileCliff", true, false) != null and taft.find_child("CrockerPoint", true, false) == null,
		"the cliff by Taft Point is Profile Cliff, not Crocker Point")
	taft.queue_free()


## Walking west off Bridalveil Creek along the McGurk Meadow trail carries on
## into Dewey Point with no fade.
func _check_walk_over() -> void:
	SaveManager.save_path = "user://glacier_road_test_save.json"
	SaveManager.delete_save()
	Engine.time_scale = 4.0
	var world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	Settings.tips = false
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 9 * 60
	await world.go_to_region("bridalveil_creek", "mcgurk_trail")
	for i in 60:
		await get_tree().process_frame
	Input.action_press("move_left")
	for i in 600:
		await get_tree().physics_frame
		if world.region.region_id == "dewey_point":
			break
	Input.action_release("move_left")
	check(world.region.region_id == "dewey_point", "walking west along the McGurk trail carries on into Dewey Point")
	Engine.time_scale = 1.0
	world.queue_free()
	SaveManager.delete_save()
