extends Node
## Headless test of the Valley Welcome Center: Ranger Rosa Delgado at the desk
## (WelcomeRanger) and reaching her over the counter, everything she can be
## asked, the hikes (data/park/hikes.json) and how each is today, her picks,
## the map screen by keys (HikePlanner), marking a trailhead on your map, the
## kiosk and the conditions board.
## Run: godot --headless --path . res://tests/welcome_center_test.tscn
## Exit code is the number of failed checks.

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://welcome_center_test_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(3)
	GameClock.paused = true
	_date(GameClock.Season.SUMMER, 10)
	GameClock.minutes = 11 * 60
	test_hikes()
	test_conditions()
	test_picks()
	test_answers()
	await world.go_to_region("welcome_center", "door")
	await _frames(5)
	await test_room()
	await test_planner()
	await test_talk()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _date(season: int, day: int) -> void:
	GameClock.season = season
	GameClock.day = day


func test_hikes() -> void:
	var regions := {}
	for r: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/park/regions.json")).regions:
		regions[r.id] = true
	var ids := {}
	var bad := PackedStringArray()
	var areas := WelcomeDesk.areas().map(func(a: Array) -> String: return a[0])
	for h: Dictionary in WelcomeDesk.hikes():
		if ids.has(h.id) or h.area not in areas or h.length not in ["hour", "half", "day"] or h.see.is_empty() or not str(h.source).begins_with("https://www.nps.gov/"):
			bad.append(h.id)
		ids[h.id] = true
		if h.has("closure") and not Park.SEASONAL.has(h.closure) or h.has("falls") and not Seasons.FALLS.has(h.falls):
			bad.append("%s keys" % h.id)
		var stops: Array = [h.start, h.goal]
		stops.append_array(h.get("via", []))
		for stop: Dictionary in stops:
			if stop.region != "" and not regions.has(stop.region):
				bad.append("%s region %s" % [h.id, stop.region])
		var line := WelcomeDesk.route(h)
		var box := Rect2(ParkAtlas.MAP_WEST, ParkAtlas.MAP_SOUTH, ParkAtlas.MAP_EAST - ParkAtlas.MAP_WEST, ParkAtlas.MAP_NORTH - ParkAtlas.MAP_SOUTH)
		if line.size() < 2 or not Array(line).all(func(p: Vector2) -> bool: return box.has_point(p)) \
				or line[0].distance_to(WelcomeDesk._at(h.start)) > 0.0001 or line[-1].distance_to(WelcomeDesk._at(h.goal)) > 0.0001:
			bad.append("%s route" % h.id)
	check(WelcomeDesk.hikes().size() >= 30 and bad.is_empty(), "every hike is whole, in a real area, and has a way on the map %s" % [bad])
	check(areas.all(func(a: String) -> bool: return not WelcomeDesk.hikes_in(a).is_empty()), "every area of the map screen has hikes")


func test_conditions() -> void:
	var cathedral := WelcomeDesk.hike("cathedral_lakes")
	_date(GameClock.Season.WINTER, 14)
	var shut := WelcomeDesk.status(cathedral)
	check(shut.level == WelcomeDesk.Level.SHUT and "Tioga Road" in shut.text, "in winter the Tioga Road shuts the high country's hikes")
	check(WelcomeDesk.status(WelcomeDesk.hike("half_dome")).level == WelcomeDesk.Level.CAREFUL, "the cables are down in winter, so take care")
	check("closed" in WelcomeDesk.board_text(), "the board says the road is closed")
	_date(GameClock.Season.SUMMER, 26)
	check(WelcomeDesk.status(cathedral).level != WelcomeDesk.Level.SHUT, "in late summer they're open again")
	_date(GameClock.Season.FALL, 12)
	check(Seasons.waterfall_flow("yosemite") > 0.0 or "dry" in WelcomeDesk.falls_line(), "she says so when Yosemite Falls is dry")
	_date(GameClock.Season.SUMMER, 10)
	check(WelcomeDesk.weather_lines().size() == 3, "the weather here, up high and tomorrow")


func test_picks() -> void:
	var thin := PackedStringArray()
	for season in 4:
		_date(season, 14)
		for length in ["hour", "half", "day"]:
			for see in ["falls", "views", "lakes", "trees", ""]:
				var picks := WelcomeDesk.suggest(length, see)
				if picks.is_empty() or picks.any(func(h: Dictionary) -> bool: return WelcomeDesk.status(h).level == WelcomeDesk.Level.SHUT):
					thin.append("%d %s %s" % [season, length, see])
				if length == "hour" and not picks.is_empty() and picks[0].length != "hour":
					thin.append("too long: %d %s" % [season, see])
	check(thin.is_empty(), "she has an open hike for every season, time and taste %s" % [thin])
	_date(GameClock.Season.SUMMER, 10)
	var picks := WelcomeDesk.suggest("day", "falls")
	check(picks.size() == WelcomeDesk.PICKS and picks.all(func(h: Dictionary) -> bool: return "falls" in h.see), "a day of waterfalls is all waterfalls")


func test_answers() -> void:
	var count := 0
	var bad := PackedStringArray()
	for subject: Dictionary in WelcomeDesk.subjects():
		for q: Dictionary in subject.questions:
			count += 1
			if q.q == "" or q.a == "":
				bad.append(q.q)
			for text: String in [q.q, q.a, q.get("back", ""), q.get("more", "")]:
				if "\u2014" in text or "\u2013" in text or "http" in text or "keepbearswild" in text:
					bad.append(text)
	for m: Dictionary in WelcomeDesk.myths():
		if m.claim == "" or m.verdict == "" or m.why == "":
			bad.append(m.claim)
	check(count >= 120 and WelcomeDesk.myths().size() >= 30, "she can answer over a hundred questions (%d, and %d mistakes)" % [count, WelcomeDesk.myths().size()])
	check(bad.is_empty(), "every answer is whole and in house style %s" % [bad])


func test_room() -> void:
	var entities: Node = world.region.entities
	var ranger := entities.get_node_or_null("RangerRosa") as WelcomeRanger
	check(ranger != null and ranger.visible, "a ranger is at the Welcome Center's desk")
	check(Portraits.for_speaker(WelcomeRanger.SPEAKER) != null, "she has a portrait")
	var player: Player = world.player
	for spot: Array in [[Vector2(480, 214), "RangerRosa"], [Vector2(228, 218), "PlannerKiosk"], [Vector2(724, 214), "ConditionsBoard"]]:
		player.global_position = world.region.to_global(spot[0])
		player.set("facing", Vector2i.UP)
		player.interaction_area.position = Vector2(0, -24)
		for i in 4:
			await get_tree().physics_frame
		var target: Node = player.get_target()
		check(target != null and target.name == spot[1], "you can reach %s (%s)" % [spot[1], target])


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await _frames(2)
	event = InputEventAction.new()
	event.action = action
	Input.parse_input_event(event)
	await _frames(2)


func test_planner() -> void:
	var player: Player = world.player
	var kiosk: Node = world.region.entities.get_node("PlannerKiosk")
	kiosk.interact(player)
	await _frames(3)
	var view := get_tree().get_first_node_in_group("hike_planner") as HikePlanner
	check(view != null and not player.can_act, "the kiosk opens the map screen")
	if view == null:
		return
	var first: String = view.hike().id
	await _press("move_down")
	check(view.hike().id != first, "Down goes to the next hike")
	await _press("move_right")
	check(view.tab == 1 and view.row == 0, "Right goes to the next area")
	await _press("map")
	check(view.whole_park, "Map shows the whole park")
	await _press("interact")
	check(view.marked == view.hike() and str(MapFog.tracked.get("label", "")) == view.hike().name, "E marks the trailhead on your map")
	WelcomeDesk.mark(view.hike())
	check(WelcomeDesk.is_marked(view.hike()), "marking it twice keeps it")
	# every hike's words fit the screen
	var over := PackedStringArray()
	for i in view._tabs.size():
		view.tab = i
		for j in view.listed().size():
			view._select(j)
			if view._about.position.y + view._about.get_combined_minimum_size().y > HikePlanner.SIDE.size.y or not view._tip.visible:
				over.append(view.hike().id)
	check(over.is_empty(), "every hike's words and tip fit the screen %s" % [over])
	await _press("ui_cancel")
	await _frames(3)
	check(not is_instance_valid(view) and player.can_act, "Esc puts it away and gives you back")
	MapFog.untrack()


## Opens the box's next page or takes its option [param index].
func _choose(index: int) -> void:
	var box := _box()
	for i in 80:
		if box != null and not box._options.is_empty():
			break
		if box != null:
			box.press()
		await _frames(1)
		box = _box()
	if box == null:
		return
	box.reveal_all()
	box._cursor = index
	box.press()
	await _frames(3)


func _box() -> DialogueBox:
	for node in get_tree().root.find_children("*", "DialogueBox", true, false):
		if not node.is_queued_for_deletion():
			return node
	return null


func test_talk() -> void:
	var player: Player = world.player
	var ranger: WelcomeRanger = world.region.entities.get_node("RangerRosa")
	ranger.interact(player)
	await _frames(3)
	# plan a hike: half a day, waterfalls
	await _choose(0)
	await _choose(1)
	await _choose(0)
	var view: HikePlanner = null
	for i in 60:
		view = get_tree().get_first_node_in_group("hike_planner") as HikePlanner
		if view:
			break
		if _box():
			_box().press()
		await _frames(1)
	check(view != null and view.picks.size() > 0 and view._tabs[0][0] == HikePlanner.FOR_YOU, "she puts her picks up on the map")
	if view:
		view.mark()
		view.close()
		await _frames(3)
	check(not player.can_act, "the talk goes on after the map")
	# a question about animals, with more, then away
	await _choose(2)
	await _choose(3)
	await _choose(0)
	await _choose(0)
	check(_box() != null, "she answers a question")
	await _choose(WelcomeDesk.subjects()[3].questions.size())
	await _choose(WelcomeDesk.subjects().size() + 2)
	await _choose(6)
	for i in 80:
		if _box() == null:
			break
		_box().press()
		await _frames(1)
	check(_box() == null and player.can_act and WelcomeRanger.MET in QuestLog.heard_beats, "and lets you go, remembering you")
