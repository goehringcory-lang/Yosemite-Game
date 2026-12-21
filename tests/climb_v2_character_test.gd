extends Node
## Headless test of what makes each v2 route itself: the rock's own rules
## (scripts/climb/v2/wall/rock_feel.gd: friction, loose holds, snow bridges,
## slush, hollow flakes), the shapes a plan can ask for (splitters, knob
## fields, a chimney with a way round), and that every route says how it climbs
## and names its famous spots.
## Run: godot --headless --path . res://tests/climb_v2_character_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	test_every_route_has_character()
	test_friction()
	test_loose()
	test_bridge()
	test_slush()
	test_hollow()
	test_splitter()
	test_knob_field()
	test_bypass()
	test_way_up_without_loose()
	test_moments()
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


## A climb of [param id] standing at the foot of pitch [param pitch] (0 = first).
func climb(id: String, pitch: int) -> ClimbDirector:
	var route := load("res://data/routes/%s.tres" % id) as RouteData
	ClimbV2LeaderBot.kit_up(route)
	var d := ClimbDirector.new()
	d.setup(route, 1, ClimbV2LeaderBot.day_for(route))
	d.start()
	if pitch > 0:
		d._begin_pitch(pitch)
	return d


func zone(wall: V2Wall, kind: StringName) -> V2Zone:
	for z in wall.zones:
		if z.kind == kind:
			return z
	return null


## A hand hold of [param wall] inside [param z] (a stance or anchor won't do).
func hold_in(wall: V2Wall, z: V2Zone) -> V2Hold:
	for h in wall.holds:
		if h.hand and h.kind != &"stance" and not h.has_tag("anchor") and z.rect.has_point(h.pos):
			return h
	return null


## A made-up move to [param h], marked by the rock.
func move_to(s: ClimbSession, h: V2Hold, reach := 0.6, strain := 0.1, hip := Vector2(0, -0.6)) -> V2Move:
	var m := V2Move.new()
	m.hold_id = h.id
	m.hip = h.pos + hip
	m.reach = reach
	m.strain = strain
	RockFeel.mark(s, m)
	return m


func test_every_route_has_character() -> void:
	var seen := {}
	for file in DirAccess.get_files_at("res://data/routes"):
		if not file.ends_with(".tres"):
			continue
		var route := load("res://data/routes/" + file) as RouteData
		var says := str(WallPlan.for_route(route).get("character", ""))
		check(says.length() > 20 and says.length() < 200, "%s says how it climbs in a line or two" % route.id)
		check(not seen.has(says), "%s doesn't share its words" % route.id)
		seen[says] = true


func test_friction() -> void:
	var s := climb("snake_dike", 0).session
	var z := zone(s.wall, &"friction")
	check(z != null, "Snake Dike starts on friction")
	var h := hold_in(s.wall, z)
	var short := move_to(s, h, 0.55)
	var long := move_to(s, h, 0.95)
	var longer := move_to(s, h, 1.0)
	check(short.has_tag(RockFeel.FRICTION) and RockFeel.causes(s, short).is_empty(), "a small step on friction is safe")
	check(RockFeel.pump_mult(short) < 1.0, "and easy on the arms")
	check(long.has_tag(RockFeel.SKATE) and RockFeel.causes(s, long).get(&"friction", 0.0) > 0.0, "a long reach skates")
	check(RockFeel.causes(s, longer)[&"friction"] > RockFeel.causes(s, long)[&"friction"], "and a longer one skates more")
	check(RockFeel.warns(long) and RockFeel.words(long) != "" and not RockFeel.warns(short), "you're told before you go")
	var dry: float = RockFeel.causes(s, long)[&"friction"]
	s.mods.wet = 1.0
	check(RockFeel.causes(s, long)[&"friction"] > dry, "rain makes friction worse")
	s.mods.wet = 0.0
	var before := var_to_str(s.snapshot())
	RockFeel.mark(s, V2Move.new())
	move_to(s, h, 0.95)
	check(var_to_str(s.snapshot()) == before, "looking at a move changes nothing")
	var steep := climb("the_nose", 0).session
	check(zone(steep.wall, &"friction") == null, "The Nose has none of it")


func test_loose() -> void:
	var d := climb("royal_arches", 0)
	var s := d.session
	var h: V2Hold = null
	for i in d.pitch_count():
		d._begin_pitch(i)
		h = s.wall.hold("loose0")
		if h:
			break
	check(h != null and h.has_tag("loose"), "Royal Arches has rotten holds")
	var under := move_to(s, h)
	var out := move_to(s, h, 0.6, 0.1, Vector2(0.6, -0.1))
	var hard := move_to(s, h, 0.6, 0.6)
	check(under.has_tag(RockFeel.LOOSE) and RockFeel.causes(s, under).is_empty(), "pulled straight down, a loose hold stays")
	check(out.has_tag(RockFeel.SNAP) and RockFeel.causes(s, out).get(&"loose", 0.0) > 0.0, "pulled sideways, it snaps")
	check(hard.has_tag(RockFeel.SNAP), "strained on, it snaps")
	RockFeel.fell(s, "pump", h.id)
	check(h.hand, "falling off for another reason leaves it there")
	RockFeel.fell(s, "loose", h.id)
	check(not h.hand and not h.foot and h.has_tag("broken"), "once it snaps it's gone")
	var sound: V2Hold = null
	for other in s.wall.holds:
		if other.hand and not other.has_tag("loose"):
			sound = other
			break
	RockFeel.fell(s, "loose", sound.id)
	check(sound.hand, "sound holds never break")


func test_bridge() -> void:
	var d := climb("lyell_glacier", 2)
	var s := d.session
	s.start_minutes = 6 * 60
	s.minutes = 0
	var z := zone(s.wall, &"bridge")
	check(z != null, "the Lyell Glacier has snow bridges")
	var h := hold_in(s.wall, z)
	var bears := RockFeel.bears(s, z)
	check(bears >= 3, "a cold bridge bears a few moves (%d)" % bears)
	for i in bears:
		check(not move_to(s, h).has_tag(RockFeel.SAG), "move %d on it holds" % (i + 1))
		RockFeel.grabbed(s, move_to(s, h))
	var late := move_to(s, h)
	var first: float = RockFeel.causes(s, late).get(&"bridge", 0.0)
	check(late.has_tag(RockFeel.SAG) and first > 0.0, "one more and it's going")
	RockFeel.grabbed(s, late)
	check(RockFeel.causes(s, move_to(s, h)).get(&"bridge", 0.0) > first, "and it only gets worse")
	RockFeel.fell(s, "bridge", h.id)
	check(RockFeel.crossed(s, z) == 0 and h.hand, "after a fall you cross on fresh snow")
	s.pose.limb(&"rh").kind = &"hold"
	s.pose.limb(&"rh").pos = h.pos
	RockFeel.rested(s)
	check(RockFeel.crossed(s, z) == 1, "resting on it weighs on it too")
	s.minutes = 8 * 60
	check(RockFeel.bears(s, z) == bears - 1, "the afternoon sun weakens it")


func test_slush() -> void:
	var s := climb("lyell_glacier", 0).session
	var z := zone(s.wall, &"sun")
	var h: V2Hold = null
	for other in s.wall.holds:
		if z and other.has_tag("axe") and z.rect.has_point(other.pos):
			h = other
			break
	check(h != null, "the snowfield gets the sun")
	s.start_minutes = 6 * 60
	s.minutes = 0
	check(RockFeel.gas_mult(move_to(s, h)) == 1.0, "morning snow is firm")
	s.minutes = 8 * 60
	check(RockFeel.gas_mult(move_to(s, h)) > 1.0, "afternoon slush costs more")


func test_hollow() -> void:
	var s := climb("the_nose", 3).session
	var boot := s.wall.crack("boot")
	check(boot != null and boot.tags.has("hollow"), "the Boot Flake is hollow")
	var reading := {"fits": true, "kind": "cam", "e": 0.4, "crack": "boot"}
	var hollow: float = s.sys.gear.quality_of(reading)
	boot.tags = PackedStringArray()
	var solid: float = s.sys.gear.quality_of(reading)
	check(hollow > 0.0 and hollow < solid * 0.6, "gear behind it is poor (%.2f, %.2f in sound rock)" % [hollow, solid])


func test_splitter() -> void:
	var s := climb("the_nose", 1).session
	var jams := 0
	var others := 0
	for h in s.wall.holds:
		if h.hand and h.kind == &"jam":
			jams += 1
		elif h.has_tag("shakeout"):
			others += 1
	check(jams >= 12 and others == 0, "the Stovelegs are jams with no jugs to shake out on (%d, %d)" % [jams, others])


func test_knob_field() -> void:
	var s := climb("cathedral_peak", 0).session
	var across := {}
	var slings := 0
	for h in s.wall.holds:
		if h.has_tag("knob"):
			across[floori(h.pos.x)] = true
			slings += 1 if h.has_tag("slingable") else 0
	check(across.size() >= 5, "Cathedral Peak's knobs go right across the face (%d m)" % across.size())
	check(slings >= 3, "and some take a sling (%d)" % slings)


func test_bypass() -> void:
	var d := climb("cathedral_peak", 0)
	var s := d.session
	for i in d.pitch_count():
		d._begin_pitch(i)
		for z in s.wall.zones:
			if bool(z.data.get("bypass", false)):
				var inside: Dictionary = s.sys.cruxes.special_spot_at(z.rect.get_center())
				var beside: Dictionary = s.sys.cruxes.special_spot_at(Vector2(z.rect.end.x + 1.2, z.rect.get_center().y))
				check(not inside.is_empty(), "the chimney catches you when you're in it")
				check(beside.is_empty(), "and lets you by on the face beside it")
				return
	check(false, "Cathedral Peak has a chimney you can climb round")


## Rotten holds are extras: with every one gone each pitch is still sound.
func test_way_up_without_loose() -> void:
	for id: String in ["royal_arches", "higher_cathedral_spire", "lyell_glacier"]:
		var d := climb(id, 0)
		var n := 0
		for i in d.pitch_count():
			d._begin_pitch(i)
			var wall := d.session.wall
			var kept: Array[V2Hold] = []
			for h in wall.holds:
				if h.has_tag("loose") and h.id.begins_with("loose"):
					n += 1
				else:
					kept.append(h)
			if kept.size() < wall.holds.size():
				wall.holds = kept
				var wrong := WallCheck.problems(wall)
				check(wrong.is_empty(), "%s p%d goes with its loose holds gone %s" % [id, i + 1, wrong])
		check(n > 0, "%s has loose rock (%d)" % [id, n])


func test_moments() -> void:
	var d := climb("the_nose", 1)
	var s := d.session
	var o := s.sys.wall.make_overlay() as RockOverlay
	add_child(o)
	var z := zone(s.wall, &"moment")
	check(z != null and str(z.data.get("say", "")) != "", "the Stovelegs are a named spot")
	check(o.showing() == "", "nothing is named at the belay")
	s.pose.hip = z.rect.get_center()
	s.bus.move_committed.emit(V2Move.new())
	check(o.showing() == str(z.data.name), "you're told when you reach it")
	o._process(RockOverlay.SHOW_SECONDS + 0.1)
	s.bus.move_committed.emit(V2Move.new())
	check(o.showing() == "", "once, and then it's out of the way")
	o.free()
