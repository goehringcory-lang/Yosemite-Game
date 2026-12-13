extends Node
## Checks the people you pass on the trails (TrailPassers): every look has a
## sheet and a face, what they say fits the bubble and the box, busy trails
## are busier than quiet ones and nobody's out at night or in the High
## Sierra Camps' own areas; snow keeps all but snowshoers off. In the world
## a party comes along the trail from out of sight, keeps to it, says hello
## as it passes you, talks when stopped, and goes on out of sight for good;
## a party resting ahead sits by the trail; and walking a trail at midday
## you meet people often.
## Run: godot --headless --path . res://tests/trail_passers_test.tscn
## Exit code is the number of failed checks.

var failures := 0
var shown: Array[String] = []


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func on_line(_speaker: String, text: String, _mood: String) -> void:
	shown.append(text)


func _ready() -> void:
	add_to_group("talkers")
	SaveManager.save_path = "user://trail_passers_test_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	test_data()
	test_rates()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true
	await test_world(world)
	world.queue_free()
	await get_tree().process_frame
	SaveManager.delete_save()
	print("OK: %d failure(s)" % failures if failures == 0 else "FAILED: %d failure(s)" % failures)
	get_tree().quit(failures)


func test_data() -> void:
	var missing := []
	for kind: String in TrailPassers.LOOKS:
		for n in TrailPassers.LOOKS[kind].size():
			if not ResourceLoader.exists(TrailPassers.sheet_path(kind, n)):
				missing.append("sheet " + kind + str(n))
			if not ResourceLoader.exists("res://assets/sprites/portraits/trail/%s_%d.png" % [kind, n]):
				missing.append("face " + kind + str(n))
	check(missing.is_empty(), "every passer has a sheet and a face %s" % [missing])
	var bad := []
	for id: String in TrailPassers.ARCHETYPES:
		var a: Dictionary = TrailPassers.ARCHETYPES[id]
		if not TrailPassers.LOOKS.has(id) or TrailPassers.LOOKS[id].size() < 2:
			bad.append(id + " has too few looks")
		for text: String in a.hello:
			if text.length() > 48:
				bad.append(text)
		for text: String in a.talk:
			if DialogueBox.pages(text).size() > 1:
				bad.append(text)
		if a.hello.size() < 3 or a.talk.size() < 3:
			bad.append(id + " has too little to say")
	for region: String in TrailPassers.AREA_HELLO:
		for text: String in TrailPassers.AREA_HELLO[region]:
			if text.length() > 48:
				bad.append(text)
	check(bad.is_empty(), "every archetype has looks and short lines %s" % [bad])
	var sheet: Texture2D = load(TrailPassers.sheet_path("backpackers", 0))
	check(sheet and CharacterSheet.has_acted(sheet), "passers' sheets have every pose (they sit, wave and talk)")


func test_rates() -> void:
	var summer := GameClock.Season.SUMMER
	var busy := TrailPassers.parties_per_minute("half_dome", 12.0, summer, false)
	var high := TrailPassers.parties_per_minute("lyell_canyon", 12.0, summer, false)
	var far := TrailPassers.parties_per_minute("pate_valley", 12.0, summer, false)
	check(busy > high and high > far and far > 0.0, "busy trails are busier than the high country, and that than the far canyons (%.2f %.2f %.2f a minute)" % [busy, high, far])
	check(busy * 5.0 >= 6.0, "on a busy trail at midday you meet six or more parties in five minutes (%.1f)" % (busy * 5.0))
	check(high * 5.0 >= 3.0, "in the high country at midday, three or more (%.1f)" % (high * 5.0))
	check(TrailPassers.parties_per_minute("half_dome", 23.0, summer, false) == 0.0
		and TrailPassers.parties_per_minute("half_dome", 3.0, summer, false) == 0.0, "nobody comes along at night")
	check(TrailPassers.parties_per_minute("half_dome", 12.0, summer, true) < busy * 0.5, "rain sends most people home")
	check(TrailPassers.parties_per_minute("glen_aulin", 12.0, summer, false) == 0.0, "the High Sierra Camps' own areas are left to their own people")
	var snowy := TrailPassers.who_might("happy_isles", GameClock.Season.WINTER, 12.0, true)
	check(snowy.size() == 1 and snowy[0] == "snowshoers", "on snow only snowshoers are out (%s)" % [snowy])
	var kids := TrailPassers.who_might("pate_valley", summer, 12.0, false)
	check(not "family" in kids and not kids.is_empty(), "no families in the far canyons, but someone (%s)" % [kids])
	check(not "trail_runner" in TrailPassers.who_might("half_dome", summer, 15.0, false), "trail runners are out in the morning only")


func test_world(world: Node) -> void:
	var passers: TrailPassers = null
	for child in world.get_children():
		if child is TrailPassers:
			passers = child
	check(passers != null, "the world has trail passers")
	if passers == null:
		return
	TrailPassers.enabled = false
	_set_time(GameClock.Season.SUMMER, 12 * 60)
	await world.go_to_region("cathedral_lakes")
	GameClock.paused = true
	_set_time(GameClock.Season.SUMMER, 12 * 60)
	var region: Region = world.region
	var player: Player = world.player
	var ground := region.get_ground()
	var cell := _middle_trail_cell(ground, region)
	check(cell.x != -99999, "Cathedral Lakes has a long trail")
	player.global_position = ground.to_global(ground.map_to_local(cell))
	player.velocity = Vector2.ZERO
	player.can_act = true
	await _frames(2)
	world._settle_view()
	await _frames(4)
	var view := passers._view()
	var party := passers.send_one(region, player, "backpackers", "toward")
	check(not party.is_empty(), "a party of backpackers sets out along the trail")
	if party.is_empty():
		return
	await _frames(1)
	var all_out := true
	for p: TrailPasser in party:
		if view.grow(-4.0).has_point(p.global_position):
			all_out = false
	check(all_out, "they come from out of sight, not out of nowhere")
	var lead: TrailPasser = party[0]
	var off_trail := 0
	var helloed := ""
	Engine.time_scale = 4.0
	var end := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < end and is_instance_valid(lead) and not lead.is_queued_for_deletion():
		await get_tree().physics_frame
		if not is_instance_valid(lead):
			break
		if _trail_distance(ground, lead.global_position) > 40.0:
			off_trail += 1
		if helloed == "" and lead.said_hello() != "":
			helloed = lead.said_hello()
		# stay out of their way: just stand by the trail
		player.global_position = ground.to_global(ground.map_to_local(cell))
	Engine.time_scale = 1.0
	check(off_trail == 0, "they keep to the trail as they go (%d frames off it)" % off_trail)
	check(helloed != "", "they say hello passing you (\"%s\")" % helloed)
	var gone := not is_instance_valid(lead) or lead.is_queued_for_deletion()
	check(gone and passers.parties().is_empty(), "and walk on out of sight, gone for good")

	# a party you stop to talk to
	party = passers.send_one(region, player, "day_hikers", "toward")
	if not party.is_empty():
		lead = party[0]
		await _until(func() -> bool: return not is_instance_valid(lead) or lead.global_position.distance_to(player.global_position) < 90.0, 20.0)
		if is_instance_valid(lead):
			shown.clear()
			await _talk(lead, player)
			check(not shown.is_empty() and shown[0] != "", "stopped, they have a word for you (\"%s\")" % [shown[0] if not shown.is_empty() else ""])
			check(not lead.busy(), "and go on after")
	passers._clear()

	# a party resting ahead
	player.velocity = Vector2.RIGHT * 100.0
	party = passers.send_one(region, player, "day_hikers", "rest")
	player.velocity = Vector2.ZERO
	check(not party.is_empty() and party[0].resting and party[0]._seated, "now and then a party sits resting by the trail ahead")
	passers._clear()

	# walk the trail at midday and people come along
	TrailPassers.enabled = true
	passers._wait = 0.0
	var met := 0
	Engine.time_scale = 4.0
	var seen := {}
	end = Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < end:
		await get_tree().physics_frame
		player.global_position = ground.to_global(ground.map_to_local(cell))
		for p: Array in passers.parties():
			if not seen.has(p[0]):
				seen[p[0]] = true
				met += 1
	Engine.time_scale = 1.0
	check(met >= 1, "standing by a busy trail at midday, people come along (%d parties)" % met)
	TrailPassers.enabled = false
	passers._clear()

	# nobody at night
	_set_time(GameClock.Season.SUMMER, 23 * 60)
	TrailPassers.enabled = true
	passers._wait = 0.0
	await _frames(30)
	check(passers.parties().is_empty(), "at night nobody comes along")
	TrailPassers.enabled = true


## A trail cell with a long way of trail around it, or (-99999, -99999).
func _middle_trail_cell(ground: TileMapLayer, region: Region) -> Vector2i:
	var cells := ground.get_used_cells().filter(func(c: Vector2i) -> bool: return TrailPassers.is_trail_cell(ground, c))
	var bounds := region.get_bounds()
	var best := Vector2i(-99999, -99999)
	var best_score := -1
	for i in range(0, cells.size(), maxi(1, cells.size() / 60)):
		var c: Vector2i = cells[i]
		var at := ground.to_global(ground.map_to_local(c))
		if not bounds.grow(-600.0).has_point(at):
			continue
		var score := 0
		for dy in range(-14, 15, 2):
			for dx in range(-20, 21, 2):
				if TrailPassers.is_trail_cell(ground, c + Vector2i(dx, dy)):
					score += 1
		if score > best_score:
			best_score = score
			best = c
	return best


func _trail_distance(ground: TileMapLayer, at: Vector2) -> float:
	var center := ground.local_to_map(ground.to_local(at))
	var best := INF
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var c := center + Vector2i(dx, dy)
			if TrailPassers.is_trail_cell(ground, c):
				best = minf(best, ground.to_global(ground.map_to_local(c)).distance_to(at))
	return best


func _set_time(season: int, minutes: int) -> void:
	GameClock.season = season
	GameClock.minutes = minutes
	GameClock.time_changed.emit(minutes / 60, minutes % 60)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _until(cond: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not cond.call():
		await get_tree().physics_frame


func _find_box() -> DialogueBox:
	for child in get_tree().root.get_children():
		if child is DialogueBox and not child.is_queued_for_deletion():
			return child
	return null


func _talk(npc: NPC, player: Player) -> void:
	npc.interact(player)
	for i in 400:
		await get_tree().process_frame
		var box := _find_box()
		if box == null:
			if not npc._talking:
				return
			continue
		box.press()
