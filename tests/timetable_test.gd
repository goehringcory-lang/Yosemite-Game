extends Node
## Checks the people who keep a timetable (NPC.timetable) and the towns
## they walk through: each town is dressed with its clutter, the walk grid
## routes round buildings (and the clutter), every stop in each town is reachable from every
## other, and a visitor walks to each stop when its time comes, walks home
## at night and goes in, and comes back out of home in the morning. When the
## clock jumps, people are put where they'd be by then without pushing you:
## neither one who was walking past, nor one whose place is where you stand.
## Run: godot --headless --path . res://tests/timetable_test.tscn
## Exit code is the number of failed checks.

const TOWNS := ["curry_village", "yosemite_village"]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://timetable_test_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true
	for town: String in TOWNS:
		GameClock.minutes = 9 * 60 + 15
		await world.go_to_region(town, "arrival")
		# let the town settle, as it would have behind a fade
		for i in 60:
			await get_tree().physics_frame
		await test_town(world)
	SaveManager.delete_save()
	print("OK: %d failure(s)" % failures if failures == 0 else "FAILED: %d failure(s)" % failures)
	get_tree().quit(failures)


func _keepers(region: Region) -> Array[NPC]:
	var out: Array[NPC] = []
	for node in region.find_children("*", "NPC", true, false):
		if not (node as NPC).timetable.is_empty():
			out.append(node)
	return out


func test_town(world: Node) -> void:
	var region: Region = world.region
	var town := region.region_id
	var start := Time.get_ticks_msec()
	var grid := WalkGrid.of(region)
	print("      walk grid for %s built in %d ms" % [town, Time.get_ticks_msec() - start])
	var dressing := region.get_node_or_null("Entities/Dressing")
	check(dressing != null and dressing.get_child_count() >= 15, "%s is dressed with the town clutter (%d pieces)" % [town, dressing.get_child_count() if dressing else 0])
	var keepers := _keepers(region)
	check(keepers.size() >= 4, "%s has people keeping a timetable (%d)" % [town, keepers.size()])
	# Every stop anyone keeps is reachable from every other.
	var spots := {}
	for npc in keepers:
		for stop: Array in NPC.parse_timetable(npc.timetable):
			check(region.get_spawn(stop[1]) != null, "%s: %s's stop '%s' is a spot" % [town, npc.name, stop[1]])
			spots[stop[1]] = true
	var bad := []
	for a: String in spots:
		for b: String in spots:
			if a >= b or region.get_spawn(a) == null or region.get_spawn(b) == null:
				continue
			var to := region.get_spawn(b).global_position
			var path := grid.route(grid.nearest_open(region.get_spawn(a).global_position), to)
			if path.is_empty() or path[path.size() - 1].distance_to(to) > 64.0:
				bad.append("%s-%s" % [a, b])
			else:
				for p in path:
					if not grid.is_open(p):
						bad.append("%s-%s (through a wall)" % [a, b])
						break
	check(bad.is_empty(), "%s: every stop can be walked to from every other %s" % [town, bad])
	# One visitor's day, sped up (people with quests stay out at night).
	var npc: NPC = keepers.filter(func(n: NPC) -> bool: return n.character.visitor)[0]
	var stops := NPC.parse_timetable(npc.timetable)
	npc.travel_speed = 480.0
	for i in range(1, mini(stops.size(), 4)):
		GameClock.minutes = stops[i][0] + 5
		var spot: Vector2 = region.get_spawn(stops[i][1]).global_position
		npc._routine_check = 0.0
		npc._process(0.016)
		check(npc.is_travelling() or npc.global_position.distance_to(spot) < 64.0, "%s: %s sets off for %s at its hour" % [town, npc.name, stops[i][1]])
		await _until(func() -> bool: return not npc.is_travelling(), 20.0)
		check(npc.global_position.distance_to(spot) < 64.0, "%s: %s gets to %s (%d px away)" % [town, npc.name, stops[i][1], npc.global_position.distance_to(spot)])
	# Home at night: they walk there, then go in.
	GameClock.minutes = 23 * 60
	npc._routine_check = 0.0
	npc._process(0.016)
	var home: Vector2 = region.get_spawn(stops[0][1]).global_position
	await _until(func() -> bool: return not npc.visible, 20.0)
	check(not npc.visible and npc.global_position.distance_to(home) < 64.0, "%s: %s walks home and goes in at night" % [town, npc.name])
	# Out again in the morning, from home.
	GameClock.minutes = stops[0][0] + 10
	npc._routine_check = 0.0
	npc._process(0.016)
	await get_tree().create_timer(1.0).timeout
	var rainy: bool = Weather.today().rain > 0.4
	check(rainy or (npc.visible and npc.global_position.distance_to(home) < 64.0), "%s: %s comes out of home in the morning" % [town, npc.name])
	npc.travel_speed = NPC.TRAVEL_SPEED
	await test_jump(world, npc, stops)


## The clock jumps (a climb, a long job, a trip) with [param npc] walking past the
## player, close enough to touch; then with the player standing right where they
## have to be by then.
func test_jump(world: Node, npc: NPC, stops: Array) -> void:
	var player: Player = world.player
	var region: Region = world.region
	var town := region.region_id
	var early: Array = stops[0]
	var home: Vector2 = region.get_spawn(early[1]).global_position
	await _jump(npc, early)
	# their last stop of the day that's a good way from the first, with nobody
	# else standing there now
	var late: Array = stops.filter(func(stop: Array) -> bool:
		var place: Vector2 = npc._spot_position(stop[1])
		return stop[0] < 20 * 60 and place.distance_to(home) > 200.0 and not player.test_move(Transform2D(0.0, place), Vector2.ZERO))[-1]
	var at := player.global_position
	npc.global_position = at + Vector2(6, 4)
	npc._go_to(late[1])
	for i in 2:
		await get_tree().physics_frame
	check(npc.is_travelling() and npc.global_position.distance_to(at) < 12.0 and player.global_position == at, "%s: %s walks past, right through you" % [town, npc.name])
	await _jump(npc, late)
	var there: Vector2 = npc._spot_position(late[1])
	check(not npc.is_travelling() and npc.global_position.distance_to(there) < 1.0, "%s: when the clock jumps they're at the stop they'd be at by then" % town)
	check(player.global_position == at, "%s: and you aren't pushed as they go (%s)" % [town, player.global_position - at])
	await _jump(npc, early)
	player.global_position = there
	for i in 2:
		await get_tree().physics_frame
	check(npc.global_position.distance_to(home) < 64.0 and npc.collision_layer == 1 and player.global_position == there, "%s: they're back at the first one, in the way there, and you're where they'll be" % town)
	await _jump(npc, late)
	check(npc.global_position.distance_to(there) < 1.0 and player.global_position == there, "%s: put just where you stand, they don't push you off it (%s)" % [town, player.global_position - there])
	player.global_position = at
	for i in 4:
		await get_tree().physics_frame
	check(npc.collision_layer == 1, "%s: and are in the way again once you've gone" % town)


## The clock goes straight to just after [param npc] is due at [param stop].
func _jump(npc: NPC, stop: Array) -> void:
	GameClock.minutes = stop[0] + 10
	npc._routine_check = 0.0
	npc._process(0.016)
	for i in 4:
		await get_tree().physics_frame


func _until(done: Callable, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not done.call():
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
