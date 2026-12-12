extends Node
## Checks the open-world map: the Park map's fog clears as you walk and
## arrive (MapFog), a high lookout clears the country around it, a save keeps
## it and an old save is seeded from what it had discovered; the first
## arrival in an area brings up its title card; stamps go down and come up;
## tracking points the way (Tracker), straight at a spot in the same area and
## through the right way out toward another; and the Park map's cursor,
## zoom and stamp picker work.
## Run: godot --headless --path . res://tests/map_fog_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _key(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _tracker(world: Node) -> Tracker:
	for node in world.hud.find_children("*", "Control", true, false):
		if node is Tracker:
			return node
	return null


func _ready() -> void:
	SaveManager.save_path = "user://map_fog_test_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	Settings.wayfinding = true
	Settings.arrival_titles = true
	Engine.time_scale = 4.0
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame

	# --- the fog itself
	MapFog.start_new_game()
	check(MapFog.seen_fraction() == 0.0, "a new game's park map is all fog")
	var village := Vector2(-119.5885, 37.7486)
	var fresh := MapFog.reveal(village, 500.0)
	check(fresh > 0 and MapFog.is_seen_at(village), "walking clears the map around you (%d px)" % fresh)
	check(not MapFog.is_seen_at(Vector2(-119.36, 37.875)), "Tuolumne stays fogged")
	check(MapFog.reveal(village, 500.0) == 0, "clearing the same spot again clears nothing new")
	var road := MapFog.reveal_path(PackedVector2Array([village, Vector2(-119.36, 37.875)]), 300.0)
	check(road > 20 and MapFog.is_seen_at(village.lerp(Vector2(-119.36, 37.875), 0.5)), "a trip clears a ribbon along the way (%d px)" % road)
	var image := MapFog.fog_image((load("res://assets/map/park_map.png") as Texture2D).get_image())
	var c := Vector2i(MapFog.to_cell(village))
	check(image.get_pixelv(c).a == 0.0 and image.get_pixel(5, 5).a == 1.0, "the fog picture is clear where seen and parchment elsewhere")

	# --- walking about: arriving somewhere new
	MapFog.start_new_game()
	await world.go_to_region("el_capitan_meadow", "arrival")
	for i in 30:
		await get_tree().process_frame
	MapFog.walk(world.region, world.region.to_local(world.player.global_position))
	check(MapFog.visited.has("el_capitan_meadow"), "walking into an area records it on the map")
	check(MapFog.is_seen_at(MapFog.region_lonlat("el_capitan_meadow")), "and clears the map around it")
	check(world.hud.arrival_title.is_showing(), "its name comes up across the screen the first time")
	check(MapFog.subtitle_for("el_capitan_meadow", "yosemite_valley") == "Yosemite Valley", "under it, the part of the park it's in")
	var before := MapFog.seen_fraction()
	await world.go_to_region("glacier_point", "arrival")
	for i in 10:
		await get_tree().process_frame
	MapFog.walk(world.region, world.region.to_local(world.player.global_position))
	check(MapFog.seen_fraction() > before + 0.01 and MapFog.is_seen_at(Vector2(-119.53, 37.746)), "a high lookout clears the country all around (Half Dome too)")

	# --- saving
	var saved := MapFog.save_data()
	var seen_then := MapFog.seen_fraction()
	MapFog.start_new_game()
	MapFog.load_data(JSON.parse_string(JSON.stringify(saved)))
	check(is_equal_approx(MapFog.seen_fraction(), seen_then) and MapFog.visited.has("glacier_point"), "a save keeps the map as it was")
	# a save from before the fog
	Discoveries.start_new_game()
	Discoveries.found[Discoveries.key_for("mirror_lake", MapFog.region_name("mirror_lake"))] = true
	MapFog.load_data({})
	await get_tree().process_frame
	await get_tree().process_frame
	check(MapFog.visited.has("mirror_lake") and MapFog.is_seen_at(MapFog.region_lonlat("mirror_lake")), "an old save's map is cleared around what it had found")

	# --- stamps and tracking
	MapFog.start_new_game()
	check(MapFog.add_stamp("fish", Vector2(-119.57, 37.74)) and MapFog.stamps.size() == 1, "a stamp goes down")
	check(not MapFog.add_stamp("dragon", village), "only the known kinds of stamp")
	for i in MapFog.MAX_STAMPS:
		MapFog.add_stamp("star", village)
	check(MapFog.stamps.size() == MapFog.MAX_STAMPS, "the map holds %d stamps at most" % MapFog.MAX_STAMPS)
	var stamp := {"kind": "stamp", "id": "0", "label": "Fishing spot", "lonlat": Vector2(-119.57, 37.74), "region": ""}
	check(MapFog.track(stamp) and MapFog.is_tracked(stamp), "a stamp can be tracked")
	check(not MapFog.track(stamp) and MapFog.tracked.is_empty(), "tracking it again stops")
	MapFog.track(stamp)
	MapFog.remove_stamp(0)
	check(MapFog.tracked.is_empty() and MapFog.stamps.size() == MapFog.MAX_STAMPS - 1, "taking a tracked stamp up stops tracking it")

	# --- the tracker in the world
	check(Tracker.distance_text(340.0) == "340 m" and Tracker.distance_text(2400.0) == "2.4 km", "distances read nicely")
	check(Tracker.short_label("Ledge Trail, down to Curry Village") == "Ledge Trail", "exit names are cut to the trail's name")
	await world.go_to_region("curry_village", "arrival")
	for i in 30:
		await get_tree().process_frame
	var region: Region = world.region
	var spot := region.get_bounds().get_center() + Vector2(600, 0)
	check(Tracker.local_of(region, Wayfinding.lonlat_of(region, spot)).distance_to(spot) < 1.0, "a map position and its longitude/latitude go both ways")
	var tracker := _tracker(world)
	check(tracker != null, "the HUD has a tracker")
	MapFog.track({"kind": "stamp", "id": "x", "label": "Star", "lonlat": Wayfinding.lonlat_of(region, spot), "region": ""})
	var sign := tracker.point(world)
	check(not sign.is_empty() and str(sign.via).ends_with("m"), "a stamp in this area: the sign gives the distance (%s)" % sign.get("via", ""))
	var toward: Vector2 = region.to_global(spot) - world.player.global_position
	check(sign.get("dir", Vector2.ZERO).dot(toward.normalized()) > 0.7 or sign.get("on_screen", false), "and points at it")
	var glacier := MapFog.region_lonlat("glacier_point")
	MapFog.track({"kind": "area", "id": "glacier_point", "label": "Glacier Point", "lonlat": glacier, "region": "glacier_point"})
	var exit := Tracker.best_exit(region, glacier, "glacier_point")
	check(exit.get("to", "") == "glacier_point", "toward Glacier Point, Curry Village's way out is the trail up (%s)" % exit.get("label", ""))
	sign = tracker.point(world)
	check(str(sign.get("via", "")).begins_with("via "), "the sign names the way (%s)" % sign.get("via", ""))
	MapFog.track({"kind": "area", "id": "curry_village", "label": "Curry Village", "lonlat": MapFog.region_lonlat("curry_village"), "region": "curry_village"})
	tracker.point(world)
	check(MapFog.tracked.is_empty(), "reaching a tracked area stops tracking it")
	var standing := Wayfinding.lonlat_of(region, region.to_local(world.player.global_position))
	MapFog.track({"kind": "waypoint", "id": "waypoint", "label": "Waypoint", "lonlat": standing, "region": ""})
	tracker.point(world)
	check(MapFog.tracked.is_empty(), "standing on a waypoint takes it up")

	# --- the park map
	MapFog.start_new_game()
	MapFog.walk(region, region.to_local(world.player.global_position))
	world.open_map()
	var map: ParkMap = world.park_map
	map._unhandled_input(_key("ui_focus_next"))
	check(map._tab == ParkMap.Tab.PARK and map._looking(), "Tab shows the park map, looking around")
	check(Rect2(Vector2(16, 16), ParkMap.WINDOW - Vector2(32, 32)).has_point(map._map_point(map._here)), "it opens with you well inside the window (%s)" % map._map_point(map._here))
	check(map._fog_rect.texture != null, "the fog is drawn on it")
	map._hover_nearest()
	check(map._hover.get("kind", "") in ["area", "hub", "trailhead"], "the cursor starts on where you are (%s)" % map._hover.get("label", ""))
	map._cursor_at = Vector2(20, 230)
	map._hover_nearest()
	check(map._hover.is_empty(), "out on bare map the cursor is on nothing")
	map._unhandled_input(_key("interact"))
	check(not map._picking and MapFog.tracked.get("kind", "") == "waypoint", "[E] on bare map drops a waypoint and follows it")
	map._hover_nearest()
	check(map._hover.get("kind", "") == "waypoint", "the cursor is on the waypoint")
	check(map._route_points().size() >= 2, "a route is drawn to it (%d points)" % map._route_points().size())
	check(map._following_text().begins_with("Following Waypoint ("), "the note gives its distance and time (%s)" % map._following_text())
	map._unhandled_input(_key("interact"))
	check(MapFog.tracked.is_empty(), "[E] on the waypoint takes it up")
	map._unhandled_input(_key("use_tool"))
	check(map._picking, "[Space] on bare map opens the stamp picker")
	map._unhandled_input(_key("move_right"))
	map._unhandled_input(_key("interact"))
	check(not map._picking and MapFog.stamps.size() == 1 and MapFog.stamps[0].kind == MapFog.STAMPS[1], "choosing one puts it down there")
	map._hover_nearest()
	check(map._hover.get("kind", "") == "stamp", "the cursor is on the new stamp")
	map._unhandled_input(_key("interact"))
	check(MapFog.tracked.get("kind", "") == "stamp", "[E] on it tracks it")
	map._unhandled_input(_key("use_tool"))
	check(MapFog.stamps.is_empty() and MapFog.tracked.is_empty(), "[Space] takes it up")
	# the Places list: pick somewhere you know, and clear it again
	map._unhandled_input(_key("quests"))
	check(map._places.visible and not map._info_panel.visible, "[Q] opens the Places list over the note")
	check(not map._places.rows.is_empty() and map._places.rows[0].kind != "clear", "it lists the places you know, with nothing to clear yet")
	var picked: Dictionary = map._places.rows[map._places.cursor]
	map._unhandled_input(_key("interact"))
	check(not map._places.visible and map._info_panel.visible, "[E] chooses one and the list closes")
	check(str(MapFog.tracked.get("id", "")) == str(picked.id), "what you chose is your destination (%s)" % picked.label)
	map._unhandled_input(_key("quests"))
	check(map._places.rows[0].kind == "clear", "with a destination, the list's top row clears it")
	map._places.cursor = 0
	map._unhandled_input(_key("interact"))
	check(MapFog.tracked.is_empty(), "choosing it clears the destination")
	map._unhandled_input(_key("quests"))
	map._unhandled_input(_key("move_right"))
	check(map._places.filter == 1, "left and right change the kind of place shown")
	map._unhandled_input(_key("quests"))
	check(not map._places.visible, "[Q] again closes the list")
	check(map._zoom == ParkMap.ZOOM_OPEN, "looking around, the map opens zoomed in (%d)" % map._zoom)
	# the view glides: a zoom eases in over a few frames, toward the cursor
	map._cursor_at = ParkAtlas.geo_to_map(map._here, ParkMap.PARK_MAP.get_size())
	map._settle_view()
	var cursor_on_screen := map._view_of(map._cursor_at)
	map._unhandled_input(_key("assist"))
	check(map._zoom == ParkMap.ZOOM_OPEN + 1 and map._view_zoom < map._zoom, "[Shift] zooms in, gliding (%.2f of %d)" % [map._view_zoom, map._zoom])
	map._glide_view(1.0 / 60.0)
	var halfway := map._view_zoom
	check(halfway > ParkMap.ZOOM_OPEN and halfway < ParkMap.ZOOM_OPEN + 1, "a frame later it's part way there (%.2f)" % halfway)
	for i in 60:
		map._glide_view(1.0 / 60.0)
	check(map._view_zoom == map._zoom and map._park_layers.scale == Vector2(map._zoom, map._zoom), "and settles in about a second at the most")
	check(map._view_of(map._cursor_at).distance_to(cursor_on_screen) <= 2.0, "the cursor stays put on screen as it zooms (%s, was %s)" % [map._view_of(map._cursor_at), cursor_on_screen])
	map._unhandled_input(_key("assist"))
	check(map._zoom == 1, "and back out to the whole park")
	map._settle_view()
	var pin := map._map_point(map._here)
	check(Rect2(Vector2.ZERO, ParkMap.WINDOW).has_point(pin), "the whole park fits the window, you in it (%s)" % pin)
	check(map._info_panel.get_combined_minimum_size().y <= ParkMap.INFO_RECT.size.y, "the note fits its panel")
	check(map._hint_label.text.contains("Find me"), "the hints say how to find yourself")
	# the gamepad's right stick pans the map; the cursor rides along
	map._set_zoom(ParkMap.ZOOM_MAX)
	var pan_before := map._pan
	var cursor_before := map._view_of(map._cursor_at)
	map._pan_by(Vector2(-6, 0))
	check(map._pan.x < pan_before.x and map._view_of(map._cursor_at).distance_to(cursor_before) <= 1.0, "panning slides the map under a cursor that stays put")
	# wandered off, "find me" glides back to you, centered
	map._pan_by(Vector2(60, 40))
	map._cursor_at += Vector2(60, 40)
	map._settle_view()
	var away := map._map_point(map._here)
	map._unhandled_input(_key("camera"))
	check(map._focusing, "[F] glides back to you")
	for i in 90:
		map._glide_view(1.0 / 60.0)
	var mid := ParkMap.WINDOW / 2.0
	check(map._map_point(map._here).distance_to(mid) <= 6.0, "and you're in the middle of the view (%s, was %s)" % [map._map_point(map._here), away])
	check(map._cursor_at.distance_to(ParkAtlas.geo_to_map(map._here, ParkMap.PARK_MAP.get_size())) < 0.5, "with the cursor on you")
	# zooming out from far in eases out, and the view stays on the picture
	map._zoom_step(-1)
	map._zoom_step(-1)
	map._zoom_step(-1)
	for i in 90:
		map._glide_view(1.0 / 60.0)
	check(map._zoom == 1 and map._view_zoom == 1.0, "three steps out is the whole park")
	check(map._pan == map._clamp_pan(map._pan), "the view stays on the picture")
	map.close()

	# travel mode keeps its choice when the view moves (it never hovers)
	world.open_map()
	map._travel = true
	var chosen := map._selected
	map._set_zoom(2)
	map._zoom_step(-1)
	for i in 60:
		map._glide_view(1.0 / 60.0)
	check(map._selected == chosen, "travel choices don't change with the zoom")
	map._travel = false
	map.close()

	Engine.time_scale = 1.0
	SaveManager.delete_save()
	print("%d failure(s)" % failures)
	get_tree().quit(failures)
