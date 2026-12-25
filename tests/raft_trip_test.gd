extends Node
## A raft trip played through in the real game: rent one from Wade at Curry
## Village, float, save and load on the water, pull over, swim and dive off the
## beach, save and load there too, cross from one area into the next, come out
## at Sentinel Beach and ride the shuttle back. Then the ways it can go
## otherwise: paying with food, the river closed, the raft left behind, off
## somewhere else in the middle of it, and beaches thick with trees. The river's
## own rules are in river_test.
## Run: godot --headless --path . res://tests/raft_trip_test.tscn
## Exit code is the number of failed checks.

const DAY := 12
## How much faster than real time it plays, with the physics as fine as ever.
const FAST := 8

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://raft_trip_test_save.json"
	SaveManager.delete_save()
	NewGame.reset_all()
	Settings.tips = false
	seed(12)
	await _open_world()
	await world.go_to_region(RaftStand.REGION, "arrival")
	_set_day(DAY, 11)
	await test_stand()
	await test_first_trip()
	await test_saved_afloat()
	await test_ashore()
	await test_swim()
	await test_saved_ashore()
	await test_next_area()
	await test_off_elsewhere()
	await test_landing()
	await test_paying()
	await test_closed()
	await test_left_behind()
	await test_beaches()
	await test_put_away()
	_run_at(1)
	Weather._today_key = ""
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


# ------------------------------------------------------------------- helpers

## The world as the game opens it, at the game's own speed so that the river
## doesn't run on through the slow frames.
func _open_world() -> void:
	_run_at(1)
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	for i in 5:
		await get_tree().process_frame
	GameClock.paused = true
	_run_at(FAST)


func _run_at(times: int) -> void:
	Engine.time_scale = times
	Engine.physics_ticks_per_second = 60 * times
	Engine.max_physics_steps_per_frame = 8 * times


## A fair summer's day, at [param hour].
func _set_day(day: int, hour: float) -> void:
	GameClock.paused = true
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = day
	GameClock.minutes = roundi(hour * 60.0)
	Weather.park_today()
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.2}
	GameClock.day_started.emit(day, GameClock.season, GameClock.year)


## Waits for [param done], for so many seconds of the game's time.
func _until(done: Callable, seconds := 12.0) -> bool:
	for i in roundi(seconds * 60.0):
		if done.call():
			return true
		await get_tree().physics_frame
	return done.call()


func _press(action: String) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)


## Talks on, a press at a time, until [param done].
func _talk_until(done: Callable, presses := 60) -> bool:
	for i in presses:
		if done.call():
			return true
		_press("interact")
		for k in 20:
			await get_tree().physics_frame
		# (a slow machine fits all of those between two pictures)
		for k in 2:
			await get_tree().process_frame
	return done.call()


func _at_the_counter() -> void:
	var player: Player = world.player
	player.global_position = RaftStand.AT + Vector2(0, 14)
	player.facing = Vector2i.UP
	player.interaction_area.position = Vector2(0, -24)
	for i in 12:
		await get_tree().physics_frame


## In a raft at [param x] with [param who], in the area that's there.
func _afloat(x: float, who := "raft_opal") -> void:
	var at := Vector2(x, River.lane(x))
	var id := River.home_of(at)
	if world.region.region_id != id:
		await world.go_to_region(id, "arrival")
	world.player.global_position = at - ValleyAtlas.pos(id)
	Rafting.out = true
	Rafting.mate = who
	Rafting.trip = {"bumps": 0, "from": GameClock.minutes, "hat": "given"}
	Rafting.raft_at = at
	Rafting.raft_heading = PI
	Rafting._board(world.player)
	for i in 4:
		await get_tree().physics_frame


## True with the player on dry land, in the clear.
func _stands_free() -> bool:
	var player: Player = world.player
	return RiverChart.to_bank(Rafting.you_at()) < 0.0 and not player.test_move(player.global_transform, Vector2.ZERO)


func _use() -> String:
	var target: Node = world.player.get_target()
	return target.get_prompt() if target else ""


# --------------------------------------------------------------------- checks

func test_stand() -> void:
	var entities: Node = world.region.entities
	var stand: RaftStand = entities.get_node_or_null("RaftStand")
	check(stand != null and stand.visible, "the raft stand's up at Curry Village in summer")
	if stand == null:
		return
	check(entities.get_children().all(func(n: Node) -> bool: return not String(n.name).begins_with("Plant") or not RaftStand.TRODDEN.has_point((n as Node2D).position)),
		"nothing grows through it")
	var parked: Node2D = entities.get_node("RaftStand_parked")
	check(parked.visible, "with a raft waiting on the sand")
	await _until(func() -> bool: return stand._hand.is_out(), 2.0)
	await _at_the_counter()
	check(world.player.get_target() == stand and _use() == "Rent a raft", "at the counter, Use rents a raft (%s)" % _use())


func test_first_trip() -> void:
	var player: Player = world.player
	var minutes := GameClock.minutes
	var pack := Inventory.items.duplicate()
	check(await _talk_until(func() -> bool: return Rafting.aboard and player.can_act), "Wade puts you in a raft")
	var ride := Rafting.ride
	check(player.ride == ride and Rafting.out and Rafting.mate == "raft_opal", "with Opal along")
	check(Inventory.items == pack, "the first one's free")
	check(GameClock.minutes == minutes + 10, "ten minutes later")
	check(not player.sprite.visible, "you're sitting down in it")
	check(not (world.region.entities.get_node("RaftStand_parked") as Node2D).visible, "and it isn't still on the sand")
	check(is_instance_valid(Rafting.hud_card) and Rafting.hud_card.strip, "the river strip's up")
	check(is_instance_valid(Rafting.company) and Rafting.company.boats.size() == 3, "there are three more rafts on the river")
	var from := ride.body.at
	await _wait(3.0)
	check(ride.body.at.x < from.x - 60.0, "left alone, it goes down the river (%.0f px)" % (from.x - ride.body.at.x))
	check(RiverChart.to_bank(ride.body.at) > 4.0, "on the water")
	check(player.global_position.distance_to(ride.here(ride.body.at)) < 2.0, "and takes you with it")
	# (in open water: how far it has gone by now depends on the machine, and
	# there's a rock on the way that turns it back)
	ride.body.at = Vector2(5860.0, River.lane(5860.0))
	ride.body.velocity = Vector2.ZERO
	Input.action_press("move_up")
	var y := ride.body.at.y
	check(await _until(func() -> bool: return ride.body.at.y < y - 12.0, 2.0), "paddling takes it where you point")
	Input.action_release("move_up")
	check(_use() != "Rent a raft", "Use is the raft's now")


func _wait(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		await get_tree().physics_frame


func _save_and_load() -> void:
	SaveManager.save_game()
	world.free()
	NewGame.reset_all()
	check(not Rafting.out and not is_instance_valid(Rafting.company), "      (a fresh start has no raft)")
	await _open_world()
	_set_day(DAY, 12)
	for i in 6:
		await get_tree().physics_frame


func test_saved_afloat() -> void:
	Rafting.trip["bumps"] = 2
	Rafting.stamp("trout")
	var at := Rafting.ride.body.at
	await _save_and_load()
	check(Rafting.aboard and is_instance_valid(Rafting.ride) and world.player.ride == Rafting.ride, "a game saved on the river goes on from there")
	if not is_instance_valid(Rafting.ride):
		return
	check(Rafting.ride.body.at.distance_to(at) < 60.0, "where you were on it (%.0f px off)" % Rafting.ride.body.at.distance_to(at))
	check(Rafting.mate == "raft_opal" and int(Rafting.trip.bumps) == 2 and Rafting.card.has("trout"), "with the same trip behind you")


func test_ashore() -> void:
	var player: Player = world.player
	var ride := Rafting.ride
	ride.body.at = Vector2(6360, River.lane(6360))
	ride.body.velocity = Vector2.ZERO
	check(await _until(func() -> bool: return _use() == "Pull over", 4.0), "by a beach, Use pulls over")
	_press("interact")
	check(await _until(func() -> bool: return not Rafting.aboard, 8.0), "it noses up on the sand and you hop out")
	check(Rafting.out and player.ride == null and player.sprite.visible, "on your own feet, with the raft still yours")
	check(_stands_free(), "on dry ground")
	check(is_instance_valid(Rafting._beached) and Rafting._beached.position.distance_to(player.global_position) < 130.0, "beside it")
	check(Rafting.card.has("beach"), "that's a hole in the River Card")
	check(is_instance_valid(Rafting._towel), "there's a towel laid out")


func test_swim() -> void:
	var player: Player = world.player
	if not is_instance_valid(Rafting._towel):
		return
	player.global_position = Rafting._towel.position + Vector2(0, 10)
	player.facing = Vector2i.UP
	player.interaction_area.position = Vector2(0, -24)
	check(await _until(func() -> bool: return _use() == "Go for a swim", 1.0), "from the towel you can go for a swim (%s)" % _use())
	_press("interact")
	check(await _until(func() -> bool: return Rafting.swimming(), 3.0), "in you go")
	var swim := Rafting.swim
	await _wait(1.0)
	var from := swim.at
	Input.action_press("move_up")
	await _wait(0.8)
	Input.action_release("move_up")
	check(swim.at.y < from.y - 15.0, "you swim where you point (%.0f px)" % (from.y - swim.at.y))
	await _wait(0.5)
	check(Rafting.card.has("swim"), "that's a hole too")
	Input.action_press("run")
	await _until(func() -> bool: return swim.depth > 0.9, 2.0)
	check(swim.depth > 0.9 and swim.breath < 1.0, "Run ducks you under")
	check(Sound.muffle_target() == Sound.UNDER_HZ, "where the world above sounds far off")
	await _until(func() -> bool: return swim.breath <= 0.0, SwimRide.BREATH + 2.0)
	await _until(func() -> bool: return swim.depth < 0.1, 2.0)
	check(swim.depth < 0.1 and Sound.muffle_target() > Sound.UNDER_HZ, "and up you come when your breath's gone")
	Input.action_release("run")
	check(is_instance_valid(Rafting.glint), "there's something on the bottom")
	if is_instance_valid(Rafting.glint):
		var id := Rafting.glint.id
		swim.at = Rafting.glint.at + Vector2(12, 0)
		await _wait(0.2)
		check(_use() == "Dive for it", "over it, Use dives (%s)" % _use())
		_press("interact")
		check(await _until(func() -> bool: return id in Rafting.trip.get("found", []), 4.0), "and brings it up (%s)" % id)
	# up the river and down, you're kept near the raft
	Input.action_press("move_right")
	await _wait(7.0)
	Input.action_release("move_right")
	check(absf(swim.at.x - Rafting.raft_at.x) <= SwimRide.LEASH + 45.0, "you don't go far from the raft")
	# a game saved in the water starts on the sand
	SaveManager.save_game()
	var kept := swim.at
	world.free()
	NewGame.reset_all()
	await _open_world()
	_set_day(DAY, 12)
	await _until(func() -> bool: return is_instance_valid(Rafting._beached) and _stands_free(), 2.0)
	check(Rafting.out and not Rafting.swimming() and _stands_free(), "a game saved while swimming (%s) starts on the sand by the raft" % kept.round())


func test_saved_ashore() -> void:
	var at := Rafting.raft_at
	await _save_and_load()
	check(Rafting.out and not Rafting.aboard and is_instance_valid(Rafting._beached), "a game saved on a beach has the raft waiting")
	check(Rafting.raft_at.distance_to(at) < 1.0 and is_instance_valid(Rafting._towel), "where it was, towel and all")
	var player: Player = world.player
	var foot := RaftRide.step_out(player, Rafting.raft_at, -RiverChart.off_bank(Rafting.raft_at), ValleyAtlas.pos(world.region.region_id))
	player.global_position = foot
	# (the sand slopes any which way there, so it may be off to one side)
	for i in 60:
		await get_tree().physics_frame
		if _use() == "Get back in the raft":
			break
		var way := player.global_position.direction_to(Rafting._beached.global_position)
		player.move_and_collide(way)
		player.interaction_area.position = way * 24.0
	check(_use() == "Get back in the raft", "walk up to it and Use gets you back in (%s)" % _use())
	_press("interact")
	check(await _until(func() -> bool: return Rafting.aboard and player.can_act, 4.0), "and off you go")


## Over the edge from one area into the next, still in the raft.
func test_next_area() -> void:
	var ride := Rafting.ride
	if not is_instance_valid(ride):
		return
	ride.body.at = Vector2(5860, River.lane(5860))
	ride.body.velocity = Vector2(-60, 0)
	var was: String = world.region.region_id
	Input.action_press("move_left")
	var over := await _until(func() -> bool: return world.region.region_id != was and not world.is_busy(), 14.0)
	Input.action_release("move_left")
	check(over and Rafting.aboard and world.player.ride == ride, "the raft runs on from %s into %s" % [was, world.region.region_id])
	var last := ride.body.at
	await _wait(0.5)
	check(ride.body.at.x < last.x and ride.body.at.distance_to(last) < 90.0, "without a jump")
	check(world.player.global_position.distance_to(ride.here(ride.body.at)) < 2.0, "and you with it")


func test_off_elsewhere() -> void:
	await world.go_to_region("el_portal", "arrival")
	for i in 5:
		await get_tree().process_frame
	check(not Rafting.out and world.player.ride == null and world.player.sprite.visible, "gone off somewhere else, you're out of the raft and it's back with the crew")
	check(not is_instance_valid(Rafting.hud_card), "and the river strip's gone")


func test_landing() -> void:
	await _afloat(-820.0, "greg")
	Rafting.trip["found"] = ["sandal"]
	var player: Player = world.player
	var warmth := int(Friendship.points.get("greg", 0))
	var floats := Rafting.floats
	var apples := Inventory.count(Rafting.LOST_PAY)
	check(await _until(func() -> bool: return not Rafting.aboard, 25.0), "at Sentinel Beach a rope brings you in")
	check(Rafting.floats == floats + 1 and _stands_free(), "and you step out on the sand, one float to the good")
	check(world.player.get_node_or_null("RaftRide") == null, "with the ride put away")
	var mate: Node = world.region.entities.get_node_or_null("MateAshore")
	check(mate != null or is_instance_valid(Rafting._mate_ashore), "Greg's on the beach too")
	check(int(Friendship.points.get("greg", 0)) == warmth + Rafting.FLOAT_POINTS, "and thinks the better of you for the day out")
	check(await _talk_until(func() -> bool: return world.region.region_id == RaftStand.REGION and player.can_act, 90), "Rory talks, the card's punched, and the shuttle takes you back to Curry Village")
	check(Inventory.count(Rafting.LOST_PAY) == apples + 1, "Rory pays for what you brought up")
	check(not Rafting.out and Rafting.mate == "", "the raft's handed in")
	check(Rafting.card.get("sentinel_beach", false) and Rafting.card.get("clean_run", false), "the landing and a clean run are punched")
	check((world.region.entities.get_node("RaftStand_parked") as Node2D).visible, "there's a raft on the sand again")


func test_paying() -> void:
	var player: Player = world.player
	_set_day(DAY, 11)
	for id: String in FoodDB.edible_in_inventory():
		Inventory.remove(id, Inventory.count(id))
	await _at_the_counter()
	_press("interact")
	await _until(func() -> bool: return not player.can_act, 2.0)
	check(await _talk_until(func() -> bool: return player.can_act, 30) and not Rafting.out, "after the first, a raft costs a lunch, and you haven't got one")
	Inventory.add("trail_mix", 2)
	await _at_the_counter()
	check(await _talk_until(func() -> bool: return Rafting.aboard and player.can_act), "with something to eat you can rent one")
	check(Inventory.count("trail_mix") < 2, "and it's been paid for")
	# whoever comes along isn't standing about at home too
	Rafting.mate = "greg"
	var greg := NPC.new()
	greg.character = load("res://data/characters/staff/greg.tres")
	check(not greg.is_here(), "somebody out in the raft with you isn't at their own place")
	Rafting.mate = "raft_opal"
	check(greg.is_here(), "and somebody else is")
	greg.free()
	player.end_ride()
	await get_tree().process_frame
	check(not Rafting.out, "getting off some other way hands the raft back")


func test_closed() -> void:
	var player: Player = world.player
	Calendar.known.erase("raft_season")
	for day: Array in [[1, 11.0, "high"], [DAY, 16.0, "late"], [DAY, 9.5, "early"]]:
		_set_day(day[0], day[1])
		check(River.closed_reason() == day[2], "      (closed: %s)" % day[2])
		await _at_the_counter()
		_press("interact")
		await _until(func() -> bool: return not player.can_act, 2.0)
		check(await _talk_until(func() -> bool: return player.can_act, 30) and not Rafting.out, "Wade says why not, and you keep your feet dry")
	check(Calendar.heard("raft_season") == "from Wade Linden", "and the days they go are on your calendar")


func test_left_behind() -> void:
	_set_day(DAY, 12)
	await _afloat(4500.0)
	var beach := RiverLife.shore(4500.0, true, 19.0)
	Rafting.ride.body.at = beach
	var foot := RaftRide.step_out(world.player, beach, -RiverChart.off_bank(beach), ValleyAtlas.pos(world.region.region_id))
	Rafting.go_ashore(world.player, foot)
	await _wait(0.5)
	check(Rafting.out, "leave it on a beach and it waits for you")
	await world.go_to_region("el_capitan_meadow", "arrival")
	check(await _until(func() -> bool: return not Rafting.out, 5.0), "but not for ever: gone right down the Valley, the crew brings it in")


## Pulled up where the woods come down to the sand, the raft and the towel are
## still there to be seen.
func test_beaches() -> void:
	var player: Player = world.player
	var lost: Array[String] = []
	var bare: Array[String] = []
	var faint: Array[String] = []
	# (places on each beach where a tree or a fern would have been over them)
	for spot: Array in [[6350, true], [4326, true], [4586, true], [4265, false], [2092, false], [2272, false], [431, false], [551, false], [-304, true], [-350, false], [-690, false], [-750, true]]:
		await _afloat(spot[0])
		var beach := RiverLife.shore(spot[0], spot[1], 19.0)
		Rafting.ride.body.at = beach
		Rafting.go_ashore(player, RaftRide.step_out(player, beach, -RiverChart.off_bank(beach), ValleyAtlas.pos(world.region.region_id)))
		await _wait(0.6)
		if not is_instance_valid(Rafting._towel):
			bare.append(str(spot[0]))
			continue
		for thing: Node2D in [Rafting._towel, Rafting._beached]:
			var hidden := _hidden(thing.global_position)
			if hidden > HiddenSpots.COVERED:
				lost.append("%s at %d (%d%%)" % [thing.name, spot[0], roundi(hidden * 100.0)])
		Rafting._put_away()
		await _wait(0.1)
		for area: Region in Rafting._areas():
			for sprite: Array in HiddenSpots.scenery(area):
				if minf(sprite[0].modulate.a, sprite[3].modulate.a) < 1.0:
					faint.append("%s at %d" % [sprite[3].name, spot[0]])
	check(bare.is_empty(), "there's room for a towel on every beach %s" % str(bare))
	check(lost.is_empty(), "no tree, fern or flower hides it or the raft while you're ashore %s" % str(lost))
	check(faint.is_empty(), "and they're all themselves again once you've gone %s" % str(faint))


## How much of the middle of what lies at [param at] is under scenery that isn't
## faint.
func _hidden(at: Vector2) -> float:
	var mask := PackedByteArray()
	mask.resize(HiddenSpots.FACE_HALF * 2 * HiddenSpots.FACE_TALL)
	for area: Region in Rafting._areas():
		var foot := area.to_local(at) + Vector2(0, HiddenSpots.FACE_TALL / 2.0)
		for sprite: Array in HiddenSpots.scenery(area):
			if sprite[1] > foot.y - HiddenSpots.FACE_TALL and (sprite[2] as Rect2).has_point(area.to_local(at)) \
					and minf(sprite[0].modulate.a, sprite[3].modulate.a) > 0.5:
				HiddenSpots._cover_mask(sprite[0], area, foot, mask)
	return float(mask.count(1)) / mask.size()


func test_put_away() -> void:
	await world.go_to_region(RaftStand.REGION, "arrival")
	GameClock.season = GameClock.Season.FALL
	GameClock.day = 3
	GameClock.day_started.emit(3, GameClock.season, GameClock.year)
	await _wait(0.5)
	var entities: Node = world.region.entities
	var up := ["RaftStand", "RaftStand_parked", "RaftStand_stack", "RaftStand_slate", "RaftStandBack"].filter(func(n: String) -> bool: return (entities.get_node(n) as Node2D).visible)
	check(up.is_empty(), "the stand's packed away in fall %s" % str(up))
	var shape: CollisionShape2D = entities.get_node("RaftStand").find_children("*", "CollisionShape2D", true, false)[0]
	check(shape.disabled, "and there's nothing left to walk into")
