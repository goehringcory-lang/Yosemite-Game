extends Node
## Boulder problems and rescue climbs on the new climbing: no rope or gear,
## falls onto the pad with five tries, a send with no anchor to build, and the
## climb to a stuck party opening the v2 screen.
## Run: godot --headless --path . res://tests/climb_v2_boulder_test.tscn

const ROUTE := preload("res://data/routes/midnight_lightning.tres")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	# The new climbing is off unless asked for; this test is about it.
	OS.set_environment("VALLEY_CLIMB_V2", "1")
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	test_rack_and_switch()
	test_falls()
	test_top()
	test_bot_sends_it()
	await test_screen()
	await test_rescue_climb()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _director(seed_value := 1) -> ClimbDirector:
	ClimbV2LeaderBot.kit_up(ROUTE)
	var d := ClimbDirector.new()
	d.setup(ROUTE, seed_value, ClimbV2LeaderBot.day_for(ROUTE))
	d.start()
	d.handle_verb(&"commit", true)
	return d


func test_rack_and_switch() -> void:
	check(ClimbStart.uses_v2(ROUTE), "a boulder problem starts the new climbing")
	Gear.start_new_game()
	Gear.add("cam", 4)
	Gear.add("quickdraw", 8)
	Gear.pack_all()
	var d := ClimbDirector.new()
	d.setup(ROUTE, 1)
	d.start()
	check(d.session.rack.items.is_empty() and d.lent.is_empty(), "nothing on the harness, nothing lent")
	d.handle_verb(&"commit", true)
	check(not d.handle_verb(&"rope", true) and not d.handle_verb(&"rack", true), "nothing to clip or place")


func test_falls() -> void:
	var d := _director()
	var s := d.session
	var start := s.pose.to_dict()
	check(d.tries_left() == ClimbDirector.BOULDER_TRIES, "five tries to begin with")
	var fall := d.take_fall()
	check(fall.lands_on == &"pad" and fall.caught_by == "" and s.phase == &"fall", "off the wall you land on the pad")
	check(absf(s.pose.hip.y - s.wall.start.y) < 1.0, "down at the bottom, not hanging on a rope")
	check(d.tries_left() == 4 and s.minutes >= ClimbState.MINUTES_BETWEEN_TRIES, "a try spent, and the minutes between goes")
	check(not d.handle_verb(&"rest", true), "no rope to hang and shake out on")
	s.result.perfect_cruxes = 2
	d.handle_verb(&"commit", true)
	check(s.phase == &"climb" and s.pose.to_dict().hip == start.hip, "Space gets you up and back on the starting holds")
	check(s.result.perfect_cruxes == 0, "the cruxes start over with the new go")
	check(s.effort.pump > 0.0 and s.effort.pump <= EffortTuning.PAD_PUMP_MAX, "with a little less in the arms (%.2f)" % s.effort.pump)
	var guard := 0
	while not d.done and guard < 10:
		guard += 1
		d.take_fall()
		d.handle_verb(&"commit", true)
	check(d.done and not s.result.success and s.result.reason == &"tries" and s.result.falls == ClimbDirector.BOULDER_TRIES, "the fifth fall ends the session")


func test_top() -> void:
	var d := _director()
	var s := d.session
	var phases: Array[StringName] = []
	s.bus.phase_changed.connect(func(_from: StringName, to: StringName) -> void: phases.append(to))
	for h: V2Hold in s.wall.holds:
		if h.has_tag("anchor"):
			s.pose.set_limb(&"lh", V2Limb.make(&"hold", h.pos, h.id))
	d._top_out()
	check(d.done and s.result.success and not phases.has(&"belay"), "standing on top ends it, with no anchor to build")


func test_bot_sends_it() -> void:
	var sends := 0
	for seed_value in 5:
		var d := _director(seed_value + 1)
		var bot := ClimbV2LeaderBot.new(d)
		for i in 600:
			if d.done:
				break
			bot.step()
		if d.session.result.success:
			sends += 1
	check(sends >= 3, "a careful climber sends it most sessions (%d of 5)" % sends)


func test_screen() -> void:
	ClimbV2LeaderBot.kit_up(ROUTE)
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(ROUTE, 1, ClimbV2LeaderBot.day_for(ROUTE))
	screen.auto_close = false
	add_child(screen)
	await get_tree().process_frame
	check(screen.world.get_node_or_null("BoulderGround") != null, "the pad and spotter are there")
	check(screen.overlays.get_node_or_null("rope") == null, "and there's no rope card")
	screen.director.handle_verb(&"commit", true)
	screen.director.take_fall()
	for i in 30:
		await get_tree().process_frame
	screen.director.handle_verb(&"commit", true)
	for i in 5:
		await get_tree().process_frame
	check(screen.session.phase == &"climb", "up again on the screen")
	screen.queue_free()
	await get_tree().process_frame


## A rescue call's climb (top_out false) through the sign, as Rescues runs it:
## the v2 screen comes up, and you're left at the foot of the route.
func test_rescue_climb() -> void:
	SaveManager.save_path = "user://climb_v2_boulder_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	world._enter_region("curry_village", "apron_trailhead")
	await get_tree().process_frame
	var start: ClimbStart = world.find_child("GlacierPointApron", true, false)
	check(start != null, "the Apron's sign is in Curry Village")
	if start == null:
		world.queue_free()
		return
	QuestLog.record_climb(start.route.id)
	ClimbV2LeaderBot.kit_up(start.route)
	GameClock.minutes = 9 * 60
	var done := [false, false]
	var run := func() -> void:
		done[1] = await start.climb(world.player, false)
		done[0] = true
	run.call()
	await get_tree().process_frame
	var screen: ClimbScreenV2 = null
	for child in get_tree().root.get_children():
		if child is ClimbScreenV2:
			screen = child
	check(screen != null, "the climb to the stuck party is on the new screen")
	if screen:
		screen.director.finish(true)
		for i in 8:
			await get_tree().process_frame
		check(done[0] and done[1], "reaching them counts")
		check(world.region.region_id == "curry_village", "and you stay at the foot to lower them")
	GameClock.paused = true
	world.queue_free()
	await get_tree().process_frame
	SaveManager.delete_save()
