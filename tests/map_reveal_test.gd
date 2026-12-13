extends Node
## Checks how the park map fills in as you explore (MapFog, MapFogLayer):
## country you've only seen is sketched and ground you've walked is in
## color; a new area sketches its whole outline; a lookout sketches the
## country around and colors the near part; what's new inks in the next
## time the park map opens; trail signs put places on the map by name, never
## a secret one; each part of the park keeps a tally of its areas; and a
## save from before the December geography rebuilds is moved onto the park
## as it is now. Also that data/park/regions.json lists every area there is.
## Run: godot --headless --path . res://tests/map_reveal_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _cell(lonlat: Vector2) -> Vector2i:
	return Vector2i(MapFog.to_cell(lonlat).floor())


func _ready() -> void:
	SaveManager.save_path = "user://map_reveal_test_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	Settings.wayfinding = true
	Settings.arrival_titles = true
	Engine.time_scale = 4.0

	# --- regions.json is the park as it is
	var ids := PackedStringArray()
	for file in DirAccess.get_files_at("res://scenes/regions/"):
		if file.ends_with(".tscn"):
			ids.append(file.get_basename())
	var listed := MapFog.regions()
	var missing := Array(ids).filter(func(id: String) -> bool: return not listed.has(id))
	var stale := listed.keys().filter(func(id: String) -> bool: return not id in ids)
	check(missing.is_empty() and stale.is_empty(), "regions.json lists every area and no gone ones (missing %s, stale %s); rerun tools/map/list_regions.tscn" % [missing, stale])
	var no_outline := Array(MapFog.tally_areas()).filter(func(id: String) -> bool: return MapFog.area_outline(id).size() < 3)
	check(no_outline.is_empty(), "every outdoor area has its outline on the map (%s)" % [no_outline])

	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame

	# --- seen and walked
	MapFog.start_new_game()
	var village := MapFog.region_lonlat("yosemite_village")
	check(MapFog.sketch(village, 2000.0) > 0 and MapFog.cell_state(_cell(village)) == MapFog.SKETCHED, "country seen from afar is sketched")
	check(MapFog.is_seen_at(village) and not MapFog.is_walked_at(village), "sketched counts as seen, not walked")
	MapFog.reveal(village, 600.0)
	check(MapFog.is_walked_at(village), "walking there colors it in")
	check(MapFog.sketch(village, 600.0) == 0 and MapFog.is_walked_at(village), "and seeing it again never takes the color away")
	check(MapFog.walked_fraction() < MapFog.seen_fraction(), "walked is a part of what's seen")

	# --- arriving: the whole area's outline is sketched
	MapFog.start_new_game()
	check(MapFog.sketch_area("tenaya_lake") > 20, "a new area sketches its whole outline (Tenaya Lake)")
	var outline := MapFog.area_outline("tenaya_lake")
	var east := outline[0]
	var west := outline[0]
	for p in outline:
		east = p if p.x > east.x else east
		west = p if p.x < west.x else west
	var inside := func(p: Vector2) -> Vector2i: return Vector2i(p.lerp(MapFog.to_cell(MapFog.region_lonlat("tenaya_lake")), 0.2).floor())
	check(MapFog.is_seen(inside.call(east)) and MapFog.is_seen(inside.call(west)), "out to both ends of the lake")
	check(not MapFog.is_seen_at(MapFog.region_lonlat("tuolumne_meadows")), "but not the next area along")

	# --- a lookout
	MapFog.start_new_game()
	var lookouts: Array = []
	MapFog.surveyed.connect(func(info: Dictionary) -> void: lookouts.append(info))
	var glacier := MapFog.region_lonlat("glacier_point")
	MapFog.survey(glacier, 6500.0, "Glacier Point")
	var half_dome := Vector2(-119.5332, 37.7459)
	check(MapFog.is_seen_at(half_dome) and not MapFog.is_walked_at(half_dome), "a lookout sketches the country it looks over (Half Dome)")
	check(MapFog.is_walked_at(glacier), "and colors the ground near it")
	check(lookouts.size() == 1 and lookouts[0].title == "Glacier Point", "and says the map's been updated")
	check(MapFog.survey(glacier, 6500.0, "Glacier Point") == 0 and lookouts.size() == 1, "a second look adds nothing and says nothing")

	# --- what's new inks in when the park map opens
	MapFog.start_new_game()
	MapFog.mark_shown()
	check(not MapFog.has_fresh(), "nothing new on a fresh map")
	MapFog.reveal(village, 600.0)
	check(MapFog.has_fresh() and MapFog.fresh_count() > 0, "walking makes news for the map")
	var map: ParkMap = world.park_map
	await world.go_to_region("curry_village", "arrival")
	for i in 10:
		await get_tree().process_frame
	MapFog.watching = false
	MapFog.reveal(village, 900.0)
	world.open_map()
	map._tab = ParkMap.Tab.AREA
	map._refresh()
	check(MapFog.has_fresh() and not map._fog_rect.is_revealing(), "on the area map the news waits")
	map._tab = ParkMap.Tab.PARK
	map._refresh()
	check(map._fog_rect.is_revealing() and not MapFog.has_fresh(), "on the park map it inks in, and then it's shown")
	await get_tree().create_timer(map._fog_rect.REVEAL_MAX * 1.2 / Engine.time_scale + 0.5).timeout
	check(not map._fog_rect.is_revealing(), "the inking finishes")
	map.close()
	world.open_map()
	map._tab = ParkMap.Tab.PARK
	map._refresh()
	check(not map._fog_rect.is_revealing(), "opening again with nothing new inks nothing")
	map.close()

	# --- names from trail signs
	MapFog.start_new_game()
	var named: Array = []
	MapFog.heard.connect(func(fresh: Array) -> void: named.append_array(fresh))
	var fresh := MapFog.hear_of(["cathedral_lakes", "crows_camp", "ahwahnee_lobby", "nowhere", "cathedral_lakes"])
	check(fresh == ["cathedral_lakes"] and named == ["cathedral_lakes"], "a sign puts the places it names on the map (%s)" % [fresh])
	check(not MapFog.heard_of.has("crows_camp") and not MapFog.can_hear_of("crows_camp"), "never Crow's Camp")
	check(not MapFog.heard_of.has("ahwahnee_lobby"), "nor a room indoors")
	check(MapFog.hear_of(["cathedral_lakes"]).is_empty(), "a place already named isn't news")
	var plate: SignPlate = null
	for node in world.hud.find_children("*", "SignPlate", true, false):
		plate = node
	var post := Fingerpost.new()
	post.arms.append({"to": "may_lake", "name": "May Lake", "trail": "", "miles": 2.0, "closed": false, "drive": false, "dir": Vector2.UP})
	post.arms.append({"to": "crows_camp", "name": "Up Tenaya Creek", "trail": "", "miles": 1.0, "closed": false, "drive": false, "dir": Vector2.LEFT})
	plate._hud = world.hud
	plate._read(post)
	post.free()
	check(MapFog.heard_of.has("may_lake") and not MapFog.heard_of.has("crows_camp"), "standing by a trail sign reads it onto the map")
	world.open_map()
	map._tab = ParkMap.Tab.PARK
	map._refresh()
	map._build_markers()
	var heard_markers := map._markers.filter(func(m: Dictionary) -> bool: return m.kind == "heard")
	check(heard_markers.size() == 2, "the park map marks the places named (%d)" % heard_markers.size())
	check(not map._markers.any(func(m: Dictionary) -> bool: return str(m.get("id", "")) == "crows_camp"), "and nothing at Crow's Camp")
	map._cursor_at = MapFog.to_cell(MapFog.region_lonlat("may_lake"))
	map._hover_nearest()
	map._refresh()
	check(map._hover.get("kind", "") == "heard" and map._name_label.text == "May Lake", "the cursor settles on one and names it")
	map._track_hover()
	check(MapFog.tracked.get("kind", "") == "area" and MapFog.tracked.get("region", "") == "may_lake", "and it can be followed like any area")
	map.close()
	MapFog.untrack()
	var saved := MapFog.save_data()
	MapFog.start_new_game()
	MapFog.load_data(JSON.parse_string(JSON.stringify(saved)))
	check(MapFog.heard_of.has("may_lake") and MapFog.heard_of.has("cathedral_lakes"), "a save keeps the names")

	# --- tallies
	MapFog.start_new_game()
	var tuolumne := MapFog.tally("tuolumne_meadows")
	check(tuolumne.x == 0 and tuolumne.y >= 10, "Tuolumne has its areas to explore (%d)" % tuolumne.y)
	check(not "crows_camp" in MapFog.tally_areas(), "a secret place is never counted")
	check(not MapFog.tally_areas().has("ahwahnee_lobby"), "nor a room")
	await world.go_to_region("glacier_point", "arrival")
	for i in 10:
		await get_tree().process_frame
	MapFog.walk(world.region, world.region.to_local(world.player.global_position))
	check(MapFog.visited.has("glacier_point") and MapFog.tally("glacier_point").x == 1, "walking in counts it")
	check(MapFog.tally_line("glacier_point").begins_with("Area 1 of %d in Glacier Point" % MapFog.tally("glacier_point").y), "the tally says so (%s)" % MapFog.tally_line("glacier_point"))
	check(world.hud.arrival_title._title == "Glacier Point" and world.hud.arrival_title._note.is_empty(), "the title leaves routine counts on the map")
	for id in MapFog.tally_areas("el_portal"):
		MapFog.visited[id] = {"name": id, "hub": "el_portal", "lonlat": [0, 0]}
	check(MapFog.tally_line(MapFog.tally_areas("el_portal")[0]) == "Every area of El Portal explored", "and when a part of the park is done")
	world.open_map()
	map._tab = ParkMap.Tab.PARK
	map._select("glacier_point")
	map._hover = {"kind": "hub", "id": "glacier_point", "label": "Glacier Point", "lonlat": MapFog.region_lonlat("glacier_point"), "region": "glacier_point"}
	map._refresh()
	check("Explored: 1 of" in map._sub_label.text, "the park map gives each part of the park's tally (%s)" % map._sub_label.text.replace("\n", " / "))
	check(map._info_panel.get_combined_minimum_size().y <= ParkMap.INFO_RECT.size.y, "and the note still fits")
	map.close()

	# --- an old save, from before the geography rebuilds
	MapFog.start_new_game()
	var old_seen := PackedByteArray()
	old_seen.resize(MapFog.SIZE.x * MapFog.SIZE.y)
	var old_spot := Vector2(-119.40, 37.80)
	old_seen[_cell(old_spot).y * MapFog.SIZE.x + _cell(old_spot).x] = 1
	MapFog.load_data({
		"seen": Marshalls.raw_to_base64(old_seen.compress(FileAccess.COMPRESSION_DEFLATE)),
		"visited": {"tenaya_lake": {"name": "Tenaya Lake", "hub": "tuolumne_meadows", "lonlat": [-119.40, 37.80]}, "gone_meadow": {"name": "Gone", "hub": "yosemite_valley", "lonlat": [-119.6, 37.7]}},
		"tracked": {"kind": "area", "id": "tenaya_lake", "label": "Tenaya Lake", "lonlat": [-119.40, 37.80], "region": "tenaya_lake"},
	})
	var now := MapFog.region_lonlat("tenaya_lake")
	check(MapFog._v2(MapFog.visited.tenaya_lake.lonlat) == now and now != old_spot, "an old save's area is moved to where it is now")
	check(MapFog.is_seen_at(now) and MapFog.sketch_area("tenaya_lake") == 0, "with its outline on the map there")
	check(not MapFog.visited.has("gone_meadow"), "an area that's gone is let go")
	check(MapFog._v2(MapFog.tracked.lonlat) == now, "and what it followed points at the place as it is")
	check(not MapFog.has_fresh(), "loading inks nothing in")
	check(int(MapFog.save_data().get("fog_v", 0)) == MapFog.FOG_VERSION, "saved again, it's marked as moved")

	# --- the picture (CPU copy of the shader)
	MapFog.start_new_game()
	MapFog.sketch(village, 3000.0)
	MapFog.reveal(village, 600.0)
	var image := MapFog.fog_image((load("res://assets/map/park_map.png") as Texture2D).get_image())
	var sketched_at := _cell(village) + Vector2i(6, 0)
	check(MapFog.cell_state(sketched_at) == MapFog.SKETCHED and image.get_pixelv(sketched_at).a == 1.0, "sketched country is drawn in ink")
	check(image.get_pixelv(_cell(village)).a == 0.0, "walked ground is clear")
	check(image.get_pixel(5, 5).a == 1.0 and image.get_pixel(5, 5).r > 0.75, "and never-seen country is parchment")

	MapFog.watching = true
	Engine.time_scale = 1.0
	SaveManager.delete_save()
	print("%d failure(s)" % failures)
	get_tree().quit(failures)
