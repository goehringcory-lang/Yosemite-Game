extends Node
## Headless test of the indoor rooms' polish: painted wall lamps light up
## after dark and a lamplit room goes darker than a bare one (RoomWindows,
## RoomLight); the forge glows; the Guardian's cave is dressed without
## standing anything where the finale's crowd stands (RoomFixtures,
## data/park/room_dressing.json); hearths and stoves warm you against the
## winter cold, windows show the hour, pianos play (RoomFixture); and your
## cabin has its candle and its windows from the first night (CabinRoom);
## and the dressing laid over the thinner rooms (tools/hubs/interiors32/
## room_dressing.py) stands on the floor, clear of the furniture, the way in
## from the door, the windows and the room's people, and lights its lamps;
## furniture has its shadows, and the lamps their pools of light on the floor.
## Run: godot --headless --path . res://tests/room_polish_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	Park.open_world = false
	SaveManager.save_path = "user://room_polish_test_save.json"
	SaveManager.delete_save()
	Engine.time_scale = 20.0
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	NewGame.reset()
	GameClock.season = GameClock.Season.SPRING
	GameClock.day = 3
	GameClock.minutes = 12 * 60

	await test_wall_lamps(world)
	await test_forge(world)
	await test_cave(world)
	await test_fixtures(world)
	test_warmth()
	test_window_lines()
	await test_cabin(world)
	await test_dressing(world)
	await test_shadows(world)

	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func go(world: Node, id: String) -> Region:
	await world.go_to_region(id, "door")
	for i in 4:
		await get_tree().process_frame
	return world.region


func test_wall_lamps(world: Node) -> void:
	var degnans := await go(world, "degnans")
	var windows := degnans.get_node_or_null("RoomWindows")
	check(windows != null, "Degnan's has its room windows and wall lamps")
	var lamps := 0
	if windows:
		for child in windows.get_children():
			if child is NightLight:
				lamps += 1
	check(lamps >= 2, "Degnan's painted wall lamps each have a light (%d)" % lamps)
	var lit := RoomLight.night_for(degnans)
	check(lit.v < RoomLight.NIGHT.v, "a lamplit room goes darker at night than a bare one")
	check(RoomLight.night_for(null) == RoomLight.NIGHT, "no room keeps the soft night")
	var lamplit := world.get_node_or_null("RoomLight") as RoomLight
	check(lamplit != null and lamplit.night == lit, "RoomLight takes a lamplit room's darker night on arrival")
	# the player's own headlamp never counts as the room's light
	var bare := await go(world, "bests_studio")
	var own := 0
	for light in bare.find_children("*", "PointLight2D", true, false):
		if RoomLight._counts(light, bare):
			own += 1
	check(own == 0 and RoomLight.night_for(bare) == RoomLight.NIGHT, "a room with no lamps of its own keeps the soft night (%d)" % own)
	var room_light := world.get_node_or_null("RoomLight") as RoomLight
	check(room_light != null and room_light.night == RoomLight.NIGHT, "RoomLight takes the room's night on arrival")
	for id: String in ["valley_post_office", "wawona_hotel_dining"]:
		var spec: Dictionary = RoomWindows.data().get(id, {})
		check(spec.get("lamps", []).size() >= 2, "%s has painted wall lamps in the windows data" % id)


func test_forge(world: Node) -> void:
	var smithy := await go(world, "blacksmith_shop")
	var forge_lit := false
	for light in smithy.find_children("*", "PointLight2D", true, false):
		var holder := light.get_parent()
		for s in holder.get_children():
			if s is Sprite2D and (s as Sprite2D).texture and (s as Sprite2D).texture.resource_path.ends_with("forge.png"):
				forge_lit = true
	check(forge_lit, "the blacksmith's forge gives light")


func test_cave(world: Node) -> void:
	var cave := await go(world, "guardian_cave")
	var spec: Dictionary = RoomFixtures.data().get("guardian_cave", {})
	var pieces: Array = spec.get("pieces", [])
	check(pieces.size() >= 6, "the cave is dressed (%d pieces)" % pieces.size())
	check(cave.get_node_or_null("Decal_CaveFloor") != null, "the cave's floor picture is laid")
	# Nothing solid where the finale stands the cast, or in the aisle to the mirror.
	var crowd: Array[Vector2] = []
	for x: int in GuardianMirror.COLUMNS:
		for y: int in GuardianMirror.ROWS:
			crowd.append(Vector2(x, y))
	var clear := true
	for p: Dictionary in pieces:
		var foot: Array = p.get("foot", [0, 0])
		var tex: Texture2D = load(p.tex)
		var w := tex.get_width() / int(p.get("frames", 1))
		# the whole picture, not just its footprint: nobody stands in a bed
		var r := Rect2(float(p.x) - w / 2.0, float(p.y) - 20.0, w, 20.0)
		for c in crowd:
			if r.grow(14.0).has_point(c):
				clear = false
				print("  ", p.name, " is where the crowd stands at ", c)
		if foot.size() == 2 and Rect2(440, 220, 80, 300).intersects(Rect2(float(p.x) - float(foot[0]) / 2.0, float(p.y) - float(foot[1]), foot[0], foot[1])):
			clear = false
			print("  ", p.name, " is in the aisle to the mirror")
	check(clear, "the cave's dressing keeps clear of the finale's crowd and the aisle")
	var candle := cave.entities.get_node_or_null("Candle")
	check(candle != null and candle.get_node_or_null("NightLight") != null, "a candle burns by the mirror")
	var mirror := cave.entities.get_node_or_null("GuardianMirror")
	check(mirror != null and mirror.get_script() == load("res://scripts/story/guardian_mirror.gd"), "the mirror is left as it was")
	var looks := 0
	for child in cave.entities.get_children():
		var f := child.get_node_or_null("Fixture") as RoomFixture
		if f and f.kind == RoomFixture.Kind.LOOK and f.text != "":
			looks += 1
			check(f.text.find("tin box") < 0 and f.text.find("sheet") < 0, "%s says nothing of the tin box" % child.name)
	check(looks >= 4, "the cave has things to look at (%d)" % looks)


func _fixtures(region: Region, kind: RoomFixture.Kind) -> Array[RoomFixture]:
	var out: Array[RoomFixture] = []
	for f in region.find_children("*", "Node2D", true, false):
		if f is RoomFixture and (f as RoomFixture).kind == kind:
			out.append(f)
	return out


func test_fixtures(world: Node) -> void:
	var store := await go(world, "curry_store")
	check(not _fixtures(store, RoomFixture.Kind.WARM).is_empty(), "the Camp Curry Store's stove warms your hands")
	check(not _fixtures(store, RoomFixture.Kind.WINDOW).is_empty(), "the Camp Curry Store's windows look out")
	var lounge := await go(world, "ahwahnee_great_lounge")
	var pianos := _fixtures(lounge, RoomFixture.Kind.PIANO)
	check(not pianos.is_empty(), "the Great Lounge's piano plays")
	if not pianos.is_empty():
		var sign := pianos[0].get_parent() as InfoSign
		check(sign != null and sign.get_prompt().begins_with("Read"), "the grand piano is read first")
		if sign:
			sign.interact(null)
			check(sign.get_prompt() == "Play the piano", "then it's played")
	check(not _fixtures(lounge, RoomFixture.Kind.WARM).is_empty(), "the Great Lounge's hearth warms your hands")
	var smithy := await go(world, "blacksmith_shop")
	# the forge is a sign (read it); its fixture would only steal the prompt
	var forge_fixture := false
	for f in _fixtures(smithy, RoomFixture.Kind.WARM):
		if f.fire == "forge":
			forge_fixture = true
	check(not forge_fixture, "a fire that's a sign keeps its sign")
	for f in _fixtures(lounge, RoomFixture.Kind.WINDOW):
		check(f.get_prompt() == "Look out the window", "a window's prompt")
		check(f.interact_priority < 0, "a window gives way to signs and people")
		break


func test_warmth() -> void:
	GameClock.season = GameClock.Season.WINTER
	Gear.remove(Warmth.JACKET, Gear.count(Warmth.JACKET))
	Warmth.warm_until = -1
	Warmth.outdoors = true
	check(Warmth.is_cold(), "outdoors in winter without a jacket, you're cold")
	var line := RoomFixture.warm_line("stove", GameClock.Season.WINTER, false)
	check(line.find("couple of hours") >= 0, "warming up in winter says how long it lasts")
	Warmth.warm_up()
	check(not Warmth.is_cold(), "after warming your hands at a fire, the cold doesn't slow you")
	GameClock.advance_minutes(Warmth.WARM_MINUTES + 5)
	check(Warmth.is_cold(), "a couple of hours later the cold is back")
	NewGame.reset()
	check(Warmth.warm_until == -1, "a new game forgets the warm-up")
	GameClock.season = GameClock.Season.SPRING


func test_window_lines() -> void:
	var seen := {}
	for hour in [3.0, 6.5, 12.0, 19.8, 23.0]:
		for weather: Dictionary in [{}, {"rain": 1.0}, {"snow": 1.0}, {"clouds": 0.9}]:
			for season in 4:
				var line := RoomFixture.window_line(hour, weather, season, false)
				if line == "":
					check(false, "a window line at %.1f %s %d" % [hour, weather, season])
				seen[line] = true
	check(seen.size() >= 8, "windows show many different views (%d)" % seen.size())
	check(RoomFixture.window_line(23.0, {}, 1, true).find("moon") >= 0, "a full moon shows at night")


func test_cabin(world: Node) -> void:
	var cabin := await go(world, "guardian_cabin")
	var crate := cabin.entities.get_node_or_null("CandleCrate")
	check(crate != null and crate.get_node_or_null("NightLight") != null, "the cabin has a candle from the first night")
	var windows := 0
	for child in cabin.entities.get_children():
		if child is RoomFixture and (child as RoomFixture).kind == RoomFixture.Kind.WINDOW:
			windows += 1
	check(windows == CabinRoom.WINDOWS.size(), "you can look out of the cabin's windows")
	# the candle stands clear of every inside piece keepers will give
	var clear := true
	for part: Dictionary in Camp.CABIN:
		if part.where != "outside" and part.has("pos"):
			var foot: Vector2 = CabinPiece.FOOTPRINT.get(part.id, Vector2(16, 8))
			var r := Rect2(part.pos.x - foot.x / 2.0, part.pos.y - foot.y, foot.x, foot.y)
			if r.grow(4.0).intersects(Rect2(CabinRoom.CANDLE_AT - Vector2(12, 8), Vector2(24, 8))):
				clear = false
				print("  the candle is where the ", part.id, " goes")
	check(clear, "the candle crate keeps clear of the gifts' places")


## Every room dressed from the data file (but the cave, checked above): each
## piece that stands on the floor is on the floor, not in another piece of
## furniture, not in the way in from the door, not at a window you look out
## of and not where one of the room's people stands; lanterns and lamps light.
func test_dressing(world: Node) -> void:
	GameClock.minutes = 13 * 60
	var rooms := 0
	for id: String in RoomFixtures.data():
		if id == "guardian_cave":
			continue
		rooms += 1
		var room := await go(world, id)
		var spec: Dictionary = RoomFixtures.data()[id]
		var names := {}
		for p: Dictionary in spec.get("pieces", []):
			names[str(p.name)] = true
		var solid: Array[Rect2] = []
		var spots: Array[Vector2] = []
		for child in room.entities.get_children():
			if child is CharacterBody2D and child != world.player:
				spots.append((child as Node2D).position)
			elif child is RoomFixture and (child as RoomFixture).kind == RoomFixture.Kind.WINDOW:
				spots.append((child as Node2D).position)
			elif child is StaticBody2D and not names.has(str(child.name)):
				var r := _foot_of(child as Node2D)
				if r.size != Vector2.ZERO:
					solid.append(r)
		var door := room.get_node_or_null("Markers/door") as Node2D
		var blocker := room.get_node_or_null("Blocker") as TileMapLayer
		var ok := true
		var lit := true
		for p: Dictionary in spec.get("pieces", []):
			var node := room.entities.get_node_or_null(str(p.name)) as Node2D
			if node == null:
				ok = false
				print("  ", id, " ", p.name, " was not laid")
				continue
			if p.has("light") and node.get_node_or_null("NightLight") == null:
				lit = false
			if (str(p.tex).find("/lamp") >= 0 or str(p.tex).find("table_lamp") >= 0 or str(p.tex).find("stove") >= 0) and node.find_children("*", "PointLight2D", true, false).is_empty():
				lit = false
				print("  ", id, " ", p.name, " gives no light")
			var foot := _foot_of(node)
			if foot.size == Vector2.ZERO:
				continue
			for r in solid:
				if r.intersects(foot):
					ok = false
					print("  ", id, " ", p.name, " stands in other furniture at ", r)
			for s in spots:
				if foot.grow(14.0).has_point(s):
					ok = false
					print("  ", id, " ", p.name, " stands where someone stands or looks out at ", s)
			if door and Rect2(door.position.x - 44.0, door.position.y - 120.0, 88.0, 160.0).intersects(foot):
				ok = false
				print("  ", id, " ", p.name, " is in the way in from the door")
			if blocker:
				for corner in [foot.position, foot.end, Vector2(foot.position.x, foot.end.y), Vector2(foot.end.x, foot.position.y)]:
					var cell := blocker.local_to_map(blocker.to_local(room.to_global(corner)))
					if blocker.get_cell_source_id(cell) != -1:
						ok = false
						print("  ", id, " ", p.name, " stands in the wall at ", corner)
						break
		check(ok, "%s's dressing stands clear of the way, the windows and its people" % id)
		check(lit, "%s's lamps and lanterns light" % id)
	check(rooms >= 12, "the thinner rooms are dressed (%d)" % rooms)


func _foot_of(body: Node2D) -> Rect2:
	var shape := body.get_node_or_null("Collision") as CollisionShape2D
	if shape == null or not shape.shape is RectangleShape2D:
		return Rect2()
	var size := (shape.shape as RectangleShape2D).size
	return Rect2(body.position + shape.position - size / 2.0, size)


## Indoors every standing piece of furniture gets a contact shadow on the
## floor (RoomShadows), and the lantern stood on a table and the wall
## pictures don't. Outdoors there's none: the sun casts those.
func test_shadows(world: Node) -> void:
	var degnans := await go(world, "degnans")
	var shadows := degnans.get_node_or_null("RoomShadows") as RoomShadows
	check(shadows != null, "a room gets furniture shadows")
	if shadows == null:
		return
	var spots := shadows.spots()
	check(spots.size() >= 10, "Degnan's tables, chairs and counters each get one (%d)" % spots.size())
	var counter := degnans.entities.get_node_or_null("Counter1") as Node2D
	var under := false
	for s: Vector3 in spots:
		if counter and absf(s.y - counter.position.y) <= 6.0 and absf(s.x - counter.position.x) < 20.0:
			under = true
	check(under, "the counter's shadow lies at its foot")
	await test_pools(degnans)
	var cabin := await go(world, "lamon_homestead")
	check(cabin.get_node_or_null("RoomShadows") == null, "outdoors has no room shadows")
	check(cabin.get_node_or_null("RoomPools") == null, "outdoors has no lamplight pools")


## After dark a room's lamps throw pools of light on its floor (RoomPools),
## one at the foot of each, and by day there are none.
func test_pools(room: Region) -> void:
	var pools := room.get_node_or_null("RoomPools") as RoomPools
	check(pools != null, "a room gets lamplight pools")
	if pools == null:
		return
	var lamps := 0
	for light in room.find_children("*", "PointLight2D", true, false):
		if light is NightLight and (light as NightLight).radius >= RoomPools.MIN_RADIUS and RoomLight._counts(light, room):
			lamps += 1
	check(lamps > 0 and pools.pools().size() == lamps, "one for each of Degnan's lamps (%d)" % lamps)
	var minutes := GameClock.minutes
	GameClock.minutes = 12 * 60
	for i in 3:
		await get_tree().process_frame
	check(not pools.visible, "no lamplight on the floor at noon")
	GameClock.minutes = 22 * 60
	for i in 3:
		await get_tree().process_frame
	check(pools.visible == (RoomLight.level > 0.01), "the pools come up with the room's lamps")
	GameClock.minutes = minutes
	await get_tree().process_frame
