extends Node
## Checks how a timed trip feels at either end (World._trip): it says how you
## came and the time now once you're there (World.arrival_line), never the
## miles; a drive, the shuttle and a walk each have their sounds of setting
## off and arriving (TripSounds); and a trip that says nothing of itself
## passes quietly.
## Run: godot --headless --path . res://tests/trip_feel_test.tscn
## Exit code is the number of failed checks.

const World := preload("res://scripts/world/world.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://trip_feel_test_save.json"
	SaveManager.delete_save()
	_check_lines()
	_check_sounds()
	Engine.time_scale = 8.0
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	Settings.arrival_titles = false
	GameClock.minutes = 10 * 60

	# The shuttle: the line names the ride and the time you got off.
	await world.go_to_region("yosemite_village", "arrival")
	world._on_shuttle_requested({"region": "happy_isles", "spawn": "shuttle"})
	await _until_idle(world)
	var said := await _said(world)
	check(said == "%d min on the Valley shuttle. You got off at %s." % [ShuttleStop.RIDE_MINUTES, GameClock.get_time_string()],
		"the shuttle greets you with the ride and the time (%s)" % said)

	# A drive over the park's roads: the road by name, and no miles.
	world.hud.message_label.text = ""
	var leg := {}
	for each in Park.legs_from(world.region.hub_id):
		if each.open and not str(each.via).contains(" and "):
			leg = each
			break
	check(not leg.is_empty(), "a drive of one road is open from the Valley")
	if not leg.is_empty():
		await world.travel(leg)
		said = await _said(world)
		check(said.begins_with("A %s drive on %s." % [Park.format_minutes(leg.minutes), leg.via]) and said.ends_with("at %s." % GameClock.get_time_string()),
			"a drive greets you with the road and the time (%s)" % said)
		check(not said.contains(" mi ") and not said.contains("mile"), "the drive's line leaves the miles out")

	# A story trip with nothing to say passes without a line.
	world.hud.message_label.text = ""
	await world.go_to_region("yosemite_village", "arrival", 15)
	await get_tree().create_timer(0.5).timeout
	check(world.hud.message_label.text == "", "a trip that says nothing of itself shows no line (%s)" % world.hud.message_label.text)

	# A region card for a place entered under a trip's black waits for it to
	# lift, and sits under the black, so leaving mid-card covers it.
	var hud: Node = world.hud
	Settings.arrival_titles = true
	hud.fade.visible = true
	hud.fade.color.a = 1.0
	hud.show_arrival("Happy Isles", "Yosemite Valley")
	await get_tree().create_timer(0.3).timeout
	check(not hud.arrival_title.is_showing(), "the region card waits while the screen is black")
	hud.fade.color.a = 0.0
	await get_tree().create_timer(0.3).timeout
	check(hud.arrival_title.is_showing(), "and shows once the black lifts")
	check(hud.arrival_title.get_index() < hud.fade.get_index(), "the region card is drawn under the black")

	SaveManager.delete_save()
	get_tree().quit(failures)


func _check_lines() -> void:
	check(World.arrival_line(35, {"title": "Big Oak Flat Road", "miles": 16, "drive": true}, "3:40 PM") == "A 35 min drive on Big Oak Flat Road. You got in at 3:40 PM.",
		"a drive names its road")
	check(World.arrival_line(120, {"title": "Wawona Road and Glacier Point Road", "drive": true}, "1:00 PM") == "A 2 hr drive. You got in at 1:00 PM.",
		"a drive over several roads doesn't list them all")
	check(World.arrival_line(180, {"title": "Four Mile Trail", "on_foot": true}, "1:10 PM") == "3 hr on the Four Mile Trail. You got in at 1:10 PM.",
		"a trail walk names its trail")
	check(World.arrival_line(5, {"title": "Happy Isles Trailhead", "on_foot": true}, "9:05 AM") == "A 5 min walk. You got in at 9:05 AM.",
		"a short walk to a trailhead is a walk")
	check(World.arrival_line(10, {"title": "Valley shuttle", "shuttle": true}, "10:10 AM") == "10 min on the Valley shuttle. You got off at 10:10 AM.",
		"the shuttle names itself")
	check(World.arrival_line(30, {}, "10:00 AM") == "", "a trip with nothing said of it has no line")
	check(World.trip_kind({"title": "Tioga Road"}) == "drive" and World.trip_kind({"on_foot": true}) == "foot" \
		and World.trip_kind({"shuttle": true, "on_foot": false}) == "shuttle" and World.trip_kind({}) == "", "trip kinds")


func _check_sounds() -> void:
	for id: String in TripSounds.SET_OFF.values() + TripSounds.ARRIVE.values():
		check(ResourceLoader.exists("res://assets/audio/%s.wav" % id), "the trip sound %s is built" % id)
	check(Sound.VARIANTS.has(TripSounds.STEP), "a walk's steps use the footstep takes")


func _until_idle(world: Node) -> void:
	for i in 900:
		if not world._busy:
			return
		await get_tree().process_frame


## What the message line says once the trip's greeting is up.
func _said(world: Node) -> String:
	for i in 120:
		if world.hud.message_label.text != "":
			break
		await get_tree().process_frame
	return world.hud.message_label.text
