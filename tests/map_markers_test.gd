extends Node
## Checks the park map's place markers (MapMarkers) and its legend/filters
## (MapLegend): every place in map_markers.json stands on the map and none is
## a hidden find or Crow's Camp; only places you know are marked (an area you
## have walked, a trailhead you've found, every climb with the guidebook);
## sent climbs show done; closer zooms show more kinds; a badge whose spot is
## taken moves aside, or gathers with a count where there's no room, so none
## overlap; [L] opens the legend, which hides
## and shows a kind and remembers it; [E] on a gathered badge zooms in.
## Run: godot --headless --path . res://tests/map_markers_test.tscn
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


func _visit(id: String) -> void:
	var at := MapFog.region_lonlat(id)
	MapFog.visited[id] = {"name": MapFog.region_name(id), "hub": QuestTarget.hub_of(id), "lonlat": [at.x, at.y]}


func _kinds(list: Array) -> Dictionary:
	var out := {}
	for marker: Dictionary in list:
		out[marker.kind] = int(out.get(marker.kind, 0)) + 1
	return out


func _has(list: Array, kind: String, id: String) -> bool:
	return list.any(func(m: Dictionary) -> bool: return m.kind == kind and str(m.id) == id)


func _apart(groups: Array) -> bool:
	for i in groups.size():
		for j in range(i + 1, groups.size()):
			var d: Vector2 = (groups[i].at - groups[j].at).abs()
			if d.x < MapMarkers.GATHER and d.y < MapMarkers.GATHER:
				return false
	return true


func _ready() -> void:
	SaveManager.save_path = "user://map_markers_test_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MapMarkers.FILTERS))
	MapMarkers._loaded = false
	MapMarkers.shown = {}

	# --- the data and the icons
	var places := MapMarkers.places()
	var kinds := _kinds(places)
	check(kinds.get("climb", 0) >= 10 and kinds.get("shop", 0) >= 5 and kinds.get("shuttle", 0) >= 10 and kinds.get("person", 0) >= 50,
			"map_markers.json lists climbs, shops, shuttle stops and people (%s)" % kinds)
	var size := Vector2(ParkMap.PARK_MAP.get_size())
	var off := places.filter(func(p: Dictionary) -> bool:
		var m := ParkAtlas.geo_to_map(MapMarkers._v2(p.lonlat), ParkMap.PARK_MAP.get_size())
		return not Rect2(Vector2.ZERO, size).has_point(m))
	check(off.is_empty(), "every place stands on the park map (%s)" % ", ".join(off.map(func(p): return p.id)))
	check(places.all(func(p: Dictionary) -> bool: return p.kind in ["climb", "shop", "shuttle", "bikes", "person"]), "it lists no hidden finds or caches")
	var hubs := Bikes.racks().values().filter(func(r: Dictionary) -> bool: return r.get("hub", false)).map(func(r: Dictionary) -> String: return r.id)
	check(hubs.size() == kinds.get("bikes", 0) and hubs.all(func(id: String) -> bool: return _has(places, "bikes", id)), "every Bike Share hub is listed")
	check(not places.any(func(p: Dictionary) -> bool: return p.region in Wayfinding.SECRET or str(p.get("parent", "")) in Wayfinding.SECRET),
			"nothing in Crow's Camp is listed")
	var columns := 0
	for entry: Dictionary in MapMarkers.KINDS:
		columns = maxi(columns, int(entry.icon) + 1)
	check(MapMarkers.ICONS.get_width() == columns * MapMarkers.CELL and MapMarkers.ICONS.get_height() == 2 * MapMarkers.CELL,
			"one badge for each kind, plain and done (%s)" % MapMarkers.ICONS.get_size())
	var routes := {}
	for file in DirAccess.get_files_at("res://scenes/story/content/"):
		if file.ends_with(".tscn"):
			for found in RegEx.create_from_string('path="res://data/routes/([a-z0-9_]+)\\.tres"').search_all(FileAccess.get_file_as_string("res://scenes/story/content/" + file)):
				routes[found.get_string(1)] = true
	var missing := routes.keys().filter(func(id: String) -> bool: return not _has(places, "climb", id))
	check(missing.is_empty(), "every climb in the story's areas has its start listed (missing %s)" % ", ".join(missing))

	# --- what's known
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	NewGame.reset_all()
	MapFog.start_new_game()
	var fresh := MapMarkers.collect()
	check(not fresh.any(func(m: Dictionary) -> bool: return m.kind in ["climb", "shop", "shuttle", "bikes", "vista"]), "a new game knows no climbs, shops, stops, racks or vistas (%s)" % _kinds(fresh))
	check(_has(fresh, "home", Camp.REGION), "your cabin is always on it")
	_visit("yosemite_village")
	var village := MapMarkers.collect()
	check(_has(village, "climb", "swan_slab") and _has(village, "shop", "village_store") and _has(village, "shuttle", "yosemite_village") and _has(village, "bikes", "camp_4"),
			"walking Yosemite Village marks its climbs, store, stops and Bike Share racks (%s)" % _kinds(village))
	check(not _has(village, "climb", "the_nose"), "but not El Capitan's climbs yet")
	_visit("curry_village")
	check(_has(MapMarkers.collect(), "shop", "curry_mountain_shop"), "a shop indoors is known once you've walked past its door")
	var today := GameClock.season
	var rental := {}
	for season in 4:
		GameClock.season = season
		rental[season] = MapMarkers.collect().any(func(m: Dictionary) -> bool: return m.id == "raft_rental" and str(m.about).contains("Sentinel Beach"))
	GameClock.season = today
	check(rental == {0: false, 1: true, 2: false, 3: false}, "the raft rental's on it in summer, when it's up, saying what it's for (%s)" % rental)
	QuestLog.record_climb("swan_slab")
	var sent: Array = MapMarkers.collect().filter(func(m: Dictionary) -> bool: return m.kind == "climb" and m.id == "swan_slab")
	check(not sent.is_empty() and bool(sent[0].done), "a sent climb shows done")
	var known_trailheads := MapMarkers.collect().filter(func(m: Dictionary) -> bool: return m.kind in ["trailhead", "parking", "camp"])
	check(known_trailheads.all(func(m: Dictionary) -> bool: return Trailheads.is_known(str(m.id)) or HighSierraCamps.has_camp(str(m.id))),
			"trailheads and car parks show only once found")

	# --- gathering
	var a := {"kind": "climb", "id": "a", "lonlat": Vector2.ZERO}
	var b := {"kind": "giver", "id": "b", "lonlat": Vector2.ZERO}
	var c := {"kind": "shop", "id": "c", "lonlat": Vector2.ZERO}
	var far := {"kind": "shop", "id": "d", "lonlat": Vector2.ONE}
	var spots := {"a": Vector2(50, 50), "b": Vector2(53, 52), "c": Vector2(48, 49), "d": Vector2(90, 50)}
	var groups := MapMarkers.gather([a, b, c, far], func(m: Dictionary) -> Vector2: return spots[m.id], 0.0)
	check(groups.size() == 2 and groups[0].members.size() == 3 and groups[0].members[0].kind == "giver",
			"with no room, places that would touch gather, the most important on top")
	for m: Dictionary in [a, b, c]:
		m.erase("fan")
	groups = MapMarkers.gather([a, b, c], func(m: Dictionary) -> Vector2: return spots[m.id], 24.0)
	check(groups.size() == 3 and groups[0].members[0].kind == "giver" and not groups[0].members[0].has("fan"),
			"with room, each gets its own badge, the most important on its spot")
	check(_apart(groups), "and no two badges touch (%s)" % [groups.map(func(g): return g.at)])

	# --- on the map
	_visit("el_capitan_meadow")
	_visit("mirror_lake")
	_visit("the_ahwahnee")
	QuestLog.mark_event(Guidebook.ABILITY)
	world.open_map()
	var map: ParkMap = world.park_map
	if map._tab != ParkMap.Tab.PARK:
		map._unhandled_input(_key("ui_focus_next"))
	map._hover_nearest()
	check(not map._groups.is_empty(), "the map gathers the places you know (%d groups)" % map._groups.size())
	check(_apart(map._groups), "no two badges on the map touch at %dx" % map._zoom)
	var cluster: Dictionary = {}
	for marker: Dictionary in map._markers:
		if marker.kind == "cluster":
			cluster = marker
			break
	if not cluster.is_empty():
		map._cursor_at = ParkAtlas.geo_to_map(cluster.lonlat, ParkMap.PARK_MAP.get_size())
		map._hover_nearest()
		var zoom := map._zoom
		if map._hover.get("kind", "") == "cluster":
			map._unhandled_input(_key("interact"))
			check(map._zoom == mini(zoom + 1, ParkMap.ZOOM_MAX), "[E] on a gathered badge zooms in on it")
	map._set_zoom(ParkMap.ZOOM_OPEN)
	var open_clusters := map._markers.filter(func(m: Dictionary) -> bool: return m.kind == "cluster").size()
	var open_places := map._markers.filter(func(m: Dictionary) -> bool: return m.kind in ["climb", "shop", "cluster"]).size()
	check(open_places > 0, "the opening zoom shows climbs and shops")
	map._set_zoom(1)
	check(not map._markers.any(func(m: Dictionary) -> bool: return m.kind in ["climb", "shop", "shuttle"]), "the whole park shows only where to go: no climbs, shops or stops")
	map._set_zoom(ParkMap.ZOOM_MAX)
	check(not MapMarkers.is_shown("shuttle") and not map._markers.any(func(m: Dictionary) -> bool: return m.kind == "shuttle"),
			"shuttle stops start hidden (the Valley's Area map has them)")
	MapMarkers.shown["shuttle"] = true
	map._hover_nearest()
	check(map._markers.any(func(m: Dictionary) -> bool: return m.kind == "shuttle"), "ticked, the closest zoom shows them")
	var pin := map._map_point(map._here) + Vector2(0, -6)
	check(not map._groups.any(func(g: Dictionary) -> bool: return (g.at - pin).abs().x < MapMarkers.GATHER - 2.0 and (g.at - pin).abs().y < MapMarkers.GATHER - 2.0 and g.at != g.spot),
			"no badge is moved onto your pin")
	check(_apart(map._groups), "and still no two badges touch")
	var spread := map._markers.filter(func(m: Dictionary) -> bool: return m.has("fan") and m.kind != "cluster").size()
	check(spread > 0, "badges whose spot is taken move aside (%d), %d gathered at 3x" % [spread, open_clusters])
	map._cursor_at = ParkAtlas.geo_to_map(MapMarkers._v2(MapMarkers.places().filter(func(p): return p.id == "village_store")[0].lonlat), ParkMap.PARK_MAP.get_size())
	map._hover_nearest()
	map._refresh()
	check(map._info_panel.get_combined_minimum_size().y <= ParkMap.INFO_RECT.size.y, "the note for a place fits its panel (%s)" % map._hover.get("label", ""))

	# --- legend and filters
	map._unhandled_input(_key("logbook"))
	check(map._legend.visible, "[L] opens the legend")
	check(int(map._legend.counts.get("climb", 0)) >= 2, "it counts the climbs you know (%s)" % map._legend.counts.get("climb", 0))
	map._legend.row = MapMarkers.rank_of("climb")
	map._unhandled_input(_key("interact"))
	check(not MapMarkers.is_shown("climb"), "[E] on a row hides that kind")
	check(not map._markers.any(func(m: Dictionary) -> bool: return m.kind == "climb" or (m.kind == "cluster" and m.members.any(func(x): return x.kind == "climb"))),
			"and its badges leave the map")
	MapMarkers._loaded = false
	MapMarkers.shown = {}
	check(not MapMarkers.is_shown("climb"), "the choice is kept")
	map._legend.row = MapMarkers.KINDS.size()
	map._unhandled_input(_key("interact"))
	check(MapMarkers.is_shown("climb"), "the last row shows everything again")
	map._unhandled_input(_key("logbook"))
	check(not map._legend.visible and map.is_open(), "[L] puts the legend away, the map still open")
	map._unhandled_input(_key("logbook"))
	map._unhandled_input(_key("ui_cancel"))
	check(not map._legend.visible and map.is_open(), "[Esc] in the legend closes only the legend")
	map.close()

	DirAccess.remove_absolute(ProjectSettings.globalize_path(MapMarkers.FILTERS))
	SaveManager.delete_save()
	print("%d failure(s)" % failures)
	get_tree().quit(failures)
