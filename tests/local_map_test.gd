extends Node
## Checks the map's "Here" tab (LocalMap) and planning trailhead trips on the
## park map (TripPicker): every outdoor area has its baked picture, M opens
## an area away from the Valley on it, its ways out sit at its edges and lead
## where the area's exits go, the way toward what you follow is gold, [E]
## follows a marker, labels stay on the picture without overlapping, [Tab]
## steps out a level at a time, and a trailhead's trip planner opens on the
## park map, hops between found places and sets off on [E].
## Run: godot --headless --path . res://tests/local_map_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://local_map_test_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	Engine.time_scale = 20.0
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 10 * 60
	var map: ParkMap = world.park_map

	# --- every outdoor area has a picture
	var missing: Array = LocalMap.outdoor_areas().filter(func(id: String) -> bool: return not LocalMap.has_map(id))
	check(missing.is_empty(), "every outdoor area has a baked local map (missing: %s; run tools/map/bake_local_maps)" % ", ".join(missing))

	# --- away from the Valley, M opens on the area you're in
	await world.go_to_region("merced_lake", "arrival")
	_press("map")
	await get_tree().process_frame
	check(map.visible and map._tab == ParkMap.Tab.LOCAL, "M at Merced Lake opens its own map")
	var local: LocalMap = map._local
	check(local.visible and local._picture.texture != null, "with its picture showing")
	var exits := local.markers.filter(func(m: Dictionary) -> bool: return m.kind == "exit")
	var tos := exits.map(func(m: Dictionary) -> String: return str(m.get("to", "")))
	check("echo_creek" in tos and "fletcher_creek" in tos, "both ways out are marked (%s)" % ", ".join(tos))
	for m: Dictionary in exits:
		check(m.side != Vector2.ZERO, "the way to %s sits at the picture's edge" % m.name)
	var box := Rect2(Vector2.ZERO, local._canvas.size)
	check(local.markers.all(func(m: Dictionary) -> bool: return box.grow(1).has_point(m.at)), "every marker is on the picture")
	check(box.has_point(local.to_picture(local.here)), "so is your pin (%s)" % local.to_picture(local.here))
	_check_labels(local)
	check(map.next_tab_name() == "Park", "[Tab] goes out to the Park map")
	_press("ui_focus_next")
	check(map._tab == ParkMap.Tab.PARK, "and does")
	_press("ui_focus_next")
	check(map._tab == ParkMap.Tab.LOCAL, "and wraps back to Here")
	_press("map")
	check(not map.visible, "M closes it")

	# --- following: the way out turns gold, [E] on a marker follows it
	MapFog.track({"kind": "area", "id": "vogelsang", "label": "Vogelsang", "lonlat": MapFog.region_lonlat("vogelsang"), "region": "vogelsang"})
	world.open_map()
	var gold := local.markers.filter(func(m: Dictionary) -> bool: return m.get("gold", false))
	check(gold.size() == 1 and str(gold[0].get("to", "")) == "fletcher_creek", "following Vogelsang, the Fletcher Creek trail is gold (%s)" % [gold.map(func(m: Dictionary) -> String: return str(m.name))])
	check(local.cursor >= 0 and local.markers[local.cursor].get("gold", false), "and the cursor starts on it")
	var echo := -1
	for i in local.markers.size():
		if str(local.markers[i].get("to", "")) == "echo_creek":
			echo = i
	local.cursor = echo
	local.follow_selected()
	check(str(MapFog.tracked.get("id", "")) == "echo_creek", "[E] on Echo Creek's way follows Echo Creek")
	check(local._footer.text.contains("Stop following"), "the note offers to stop: %s" % local._footer.text)
	local.follow_selected()
	check(MapFog.tracked.is_empty(), "and [E] again stops")
	var was := local.cursor
	local.step(Vector2.RIGHT)
	check(local.cursor != was, "the arrow keys move between markers")
	map.close()

	# --- in the Valley: Here, Valley, Park
	await world.go_to_region("yosemite_village", "arrival")
	world.open_map()
	check(map._tab == ParkMap.Tab.AREA, "in the Valley M still opens the Valley map")
	check(map._tabs() == [ParkMap.Tab.LOCAL, ParkMap.Tab.AREA, ParkMap.Tab.PARK], "with Here, Valley and Park tabs")
	check(map.next_tab_name() == "Park", "[Tab] from the Valley map goes out to the Park")
	var hubs := local.markers.filter(func(m: Dictionary) -> bool: return m.kind == "bikes")
	check(hubs.size() == 2 and hubs.all(func(m: Dictionary) -> bool: return Rect2(Vector2.ZERO, local._canvas.size).has_point(m.at)), "Here marks both of the Village's Bike Share hubs")
	map.close()

	# --- trips from a trailhead, planned on the park map
	for point: Dictionary in Trailheads.all():
		Trailheads.register(point.id, false)
	var from: Dictionary = Trailheads.points_in("yosemite_village")[0]
	Trailheads.plan_trip(world.player, from.id, true)
	await get_tree().process_frame
	check(map.visible and map._trip != null and map._tab == ParkMap.Tab.PARK, "a trailhead plans trips on the park map")
	var picker: TripPicker = map._trip
	check(picker.choices.size() == Trailheads.total() - 1, "every other found place is on it (%d)" % picker.choices.size())
	check(picker.pick >= 0 and picker.picked().point.id != "home", "the quickest trip starts picked (%s)" % picker.title())
	check(map._name_label.text == picker.title() and map._sub_label.text.contains("min"), "the note gives the place and how long (%s)" % map._sub_label.text)
	var before := picker.pick
	var moved := false
	for dir: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		if picker.step(dir):
			moved = true
			break
	check(moved and picker.pick != before, "the arrow keys hop to another place")
	picker.pick = -1
	for i in picker.choices.size():
		if picker.choices[i].point.id == "four_mile":
			picker.pick = i
	check(picker.pick >= 0, "Four Mile Trailhead is a choice")
	map._refresh()
	var clock := GameClock.minutes
	map._unhandled_input(_action("interact"))
	await get_tree().create_timer(3.0).timeout
	for i in 200:
		if not world.get("_busy"):
			break
		await get_tree().process_frame
	check(not map.visible, "[E] closes the map and sets off")
	check(world.region.region_id == picker.choices[picker.pick].point.region if picker.pick >= 0 else false, "arriving at Four Mile Trailhead's area (%s)" % world.region.region_id)
	check(GameClock.minutes > clock, "the clock moved on")

	# --- staying put
	Trailheads.plan_trip(world.player, "four_mile", false)
	await get_tree().process_frame
	map._unhandled_input(_action("ui_cancel"))
	await get_tree().process_frame
	check(not map.visible and world.player.can_act, "Esc closes the planner and you stay")

	SaveManager.delete_save()
	get_tree().quit(failures)


func _check_labels(local: LocalMap) -> void:
	# _labels ends with each drawn name, in order
	var names := local._labels.slice(local._labels.size() - local._names.size())
	var box := Rect2(Vector2.ZERO, local._canvas.size)
	var overlaps := 0
	for i in names.size():
		check(box.encloses(names[i]), "a label fits the picture (%s)" % names[i])
		for j in range(i + 1, names.size()):
			if (names[i] as Rect2).intersects(names[j]):
				overlaps += 1
	check(overlaps == 0, "no two labels overlap (%d do)" % overlaps)
	check(names.size() >= 3, "most markers are named (%d of %d)" % [names.size(), local.markers.size()])


func _action(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	var release := InputEventAction.new()
	release.action = action
	Input.parse_input_event(release)
	Input.flush_buffered_events()
