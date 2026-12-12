extends Node
## Checks what people have with them as they go about their day
## (ActivityProps): the right thing for who they are and what they're doing
## (a mug or plate at a meal, a guitar by the fire for a musician, a camera
## on its tripod for a photographer at work, a lantern walking after dark,
## nothing in bed or for the Native characters), and then in the world that
## the Camp 4 fire's ring faces the fire with something in hand, that gear
## is set down beside someone at work, and that walkers after dark carry a
## lit lantern. Zach Jones sets out his decks outside Vogelsang after dark,
## until ten, while the camp's open.
## Run: godot --headless --path . res://tests/activity_props_test.tscn
## Exit code is the number of failed checks.

const P := ActivityProps.Prop

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://activity_props_test_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	GameClock.paused = true
	test_pick()
	test_extras()
	test_dj()
	await test_world()
	SaveManager.delete_save()
	print("OK: %d failure(s)" % failures if failures == 0 else "FAILED: %d failure(s)" % failures)
	get_tree().quit(failures)


func test_pick() -> void:
	var meal: Dictionary = ActivityProps.pick("ansel_adams", "meal", 12 * 60, false)
	check(meal.held in [P.MUG, P.PLATE] and meal.ground == P.NONE, "a meal: a mug or a plate in hand")
	check(ActivityProps.pick("ansel_adams", "meal", 7 * 60, false).held == P.MUG, "breakfast: a mug")
	check(ActivityProps.pick("mateo_reyes", "fire", 20 * 60, false).held == P.GUITAR, "a musician brings a guitar to the fire")
	check(ActivityProps.pick("dick_leonard", "fire", 20 * 60, false).held in [P.STICK, P.MUG], "by the fire: a stick or a mug")
	check(ActivityProps.pick("ansel_adams", "work", 7 * 60, false).ground == P.CAMERA_TRIPOD, "a photographer at work: camera on its tripod")
	check(ActivityProps.pick("thomas_hill", "", 10 * 60, false).ground == P.EASEL, "a painter at work: an easel")
	check(ActivityProps.pick("dick_leonard", "work", 10 * 60, false).ground in [P.ROPE_TARP, P.RACK_TARP], "a climber at work: rope or rack on a tarp")
	check(ActivityProps.pick("clare_hodges", "work", 10 * 60, false).held == P.CLIPBOARD, "a ranger at work: a clipboard")
	check(ActivityProps.pick("enid_michael", "work", 10 * 60, false).held == P.NOTEBOOK, "a naturalist at work: a field notebook")
	check(ActivityProps.pick("bridget_degnan", "work", 10 * 60, false).held == P.BREAD_TRAY, "a baker at work: a tray of loaves")
	check(ActivityProps.pick("hsc_may_lake_cook", "work", 10 * 60, false).ground == P.CAMP_POT, "a camp cook at work: a pot on the coals")
	check(ActivityProps.pick("james_lamon", "work", 10 * 60, false).ground == P.CHOP_BLOCK, "a woodcutter at work: a chopping block")
	check(IdleHabits.needs_gear(IdleHabits.CHOP) and IdleHabits.needs_gear(IdleHabits.STIR) and not IdleHabits.needs_gear(IdleHabits.COIL),
			"chopping and stirring are done at the gear")
	for id: String in IdleHabits.REVIEWED:
		for habit: Array in IdleHabits.habits_for(id):
			for beat: Array in habit:
				check(int(beat[0]) < CharacterSheet.Col.SIT, "%s (awaiting review) does nothing new" % id)
	check(ActivityProps.pick("clare_hodges", "", 21 * 60 + 30, true).held == P.LANTERN, "walking after dark: a lantern")
	check(ActivityProps.pick("clare_hodges", "", 14 * 60, true).held == P.NONE, "walking by day: nothing in hand")
	var bed: Dictionary = ActivityProps.pick("ansel_adams", "bed", 23 * 60, false)
	check(bed.held == P.NONE and bed.ground == P.NONE, "turned in: nothing")
	for id: String in IdleHabits.REVIEWED:
		for doing in ["work", "meal", "fire", "porch", ""]:
			var got: Dictionary = ActivityProps.pick(id, doing, 21 * 60, doing == "")
			check(got.held == P.NONE and got.ground == P.NONE, "%s (awaiting review) carries nothing new (%s)" % [id, doing])


## The everyday visitors (Extras): real visitors, placed by markers that
## exist, never two of the same person in one place, and only in places that
## had nobody about (not the wilderness, which stays quiet).
func test_extras() -> void:
	var regions: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/regions.json"))["regions"]
	var known := {}
	for entry: Dictionary in regions:
		known[entry.id] = entry
	for region_id: String in Extras.data():
		if region_id.begins_with("_"):
			continue
		check(known.has(region_id) and not known[region_id].get("indoors", false), "extras: %s is an outdoor area" % region_id)
		var scene_path := "res://scenes/regions/%s.tscn" % region_id
		var region: Region = (load(scene_path) as PackedScene).instantiate() if ResourceLoader.exists(scene_path) else null
		var seen := []
		for entry: Dictionary in Extras.for_region(region_id):
			var who: String = entry.who
			check(who.begins_with("visitor_") and ResourceLoader.exists(Extras.VISITOR_DIR % who), "extras: %s in %s is an everyday visitor" % [who, region_id])
			check(not who in seen, "extras: only one %s in %s" % [who, region_id])
			seen.append(who)
			check(region != null and region.get_spawn(entry.near) != null, "extras: %s in %s stands by a marker there (%s)" % [who, region_id, entry.near])
			var span := Extras.hours(entry.get("hours", "9:00-18:00"))
			check(span.size() == 2 and span[0] < span[1], "extras: %s in %s keeps sensible hours" % [who, region_id])
			check(entry.get("doing", "") == "" or Routines.ACTIVITIES.has(entry.doing), "extras: %s in %s does something known" % [who, region_id])
		if region:
			region.free()


## Zach Jones at his decks outside Vogelsang: the decks set out in front of
## him (no lantern: they glow), out only after dark, packed up at ten, and
## only while the camp's open.
func test_dj() -> void:
	var at_work: Dictionary = ActivityProps.pick("visitor_zach_jones", "work", 21 * 60, false)
	check(at_work.ground == P.DJ_DECKS and at_work.held == P.NONE, "Zach: decks set out, nothing in hand after dark")
	check(ActivityProps.is_ground(P.DJ_DECKS), "the decks stand on the ground")
	var home := Vector2(100, 100)
	check(ActivityProps.gear_spot("Extra_visitor_zach_jones_camp", home, P.DJ_DECKS) == home + Vector2(0, ActivityProps.DECKS_AHEAD), "the decks stand in front of him")
	var entries := Extras.for_region("vogelsang").filter(func(e: Dictionary) -> bool: return e.who == "visitor_zach_jones")
	check(entries.size() == 1, "Zach keeps his evenings at Vogelsang")
	if entries.is_empty():
		return
	var entry: Dictionary = entries[0]
	var zach := Extra.new()
	zach.after_dark = entry.get("after_dark", false)
	zach.camp = entry.get("camp", "")
	var span := Extras.hours(entry.hours)
	zach.out_from = span[0]
	zach.out_until = span[1]
	zach.seasons = entry.seasons.map(func(s: String) -> int: return Extras.SEASONS[s])
	var season := GameClock.season
	var day := GameClock.day
	var minutes := GameClock.minutes
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 20
	check(HighSierraCamps.is_open("vogelsang"), "Vogelsang's open on summer day 20")
	var out_at := func(h: int, m: int) -> bool:
		GameClock.minutes = h * 60 + m
		return zach.keeps_hours()
	check(not out_at.call(12, 0), "Zach isn't out at noon")
	check(not out_at.call(20, 0), "nor at 8 PM in summer, while it's still light")
	check(out_at.call(21, 15), "he's at his decks at 9:15 PM, after dark")
	check(out_at.call(21, 55), "still playing at 9:55 PM")
	check(not out_at.call(22, 0), "packed up by 10 PM")
	check(not out_at.call(23, 30), "and gone for the night")
	GameClock.season = GameClock.Season.FALL
	GameClock.day = 3
	check(out_at.call(20, 0), "in early fall it's dark sooner: out by 8 PM")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 2
	check(not HighSierraCamps.is_open("vogelsang") and not out_at.call(21, 15), "not before the camp opens for the summer")
	GameClock.season = GameClock.Season.WINTER
	GameClock.day = 10
	check(not out_at.call(19, 0), "not in winter")
	zach.free()
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = minutes


func _npc(region: Node, id: String) -> NPC:
	for node in region.find_children("*", "NPC", true, false):
		if (node as NPC).character and node.character.id == id:
			return node
	return null


func _set_time(world: Node, minutes: int) -> void:
	GameClock.paused = true
	GameClock.minutes = minutes
	GameClock.time_changed.emit(minutes / 60, minutes % 60)
	for i in 30:
		await get_tree().physics_frame
		GameClock.minutes = minutes


func test_world() -> void:
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 12
	await world.go_to_region("yosemite_village", "degnans_bakery")
	# the fire: a ring facing it, something in hand
	await _set_time(world, 19 * 60 + 50)
	var fire: Marker2D = world.region.get_spawn("camp_4_fire")
	world.player.global_position = fire.global_position + Vector2(0, 600)
	await _set_time(world, 19 * 60 + 50)
	var ring := 0
	var facing := 0
	var holding := 0
	for node in world.region.find_children("*", "NPC", true, false):
		var npc := node as NPC
		if npc.activity() != "fire" or not npc.visible:
			continue
		ring += 1
		var to_fire := (fire.global_position - npc.global_position).normalized()
		if Vector2(npc.facing).dot(to_fire) > 0.3:
			facing += 1
		var props := npc.get_node_or_null("ActivityProps") as ActivityProps
		if props and props.held_prop() != P.NONE:
			holding += 1
	check(ring >= 3, "people gather at the Camp 4 fire in the evening (%d)" % ring)
	check(facing >= ring - 1, "the ring faces the fire (%d of %d)" % [facing, ring])
	check(holding >= ring - 1, "by the fire they've something in hand (%d of %d)" % [holding, ring])
	var mateo := _npc(world.region, "mateo_reyes")
	check(mateo != null and mateo.get_node("ActivityProps").held_prop() == P.GUITAR, "Mateo plays the guitar at the fire")
	# sat down round it, on the ground
	await get_tree().create_timer(0.8).timeout
	var seated := 0
	for node in world.region.find_children("*", "NPC", true, false):
		var npc := node as NPC
		if npc.activity() == "fire" and npc.visible and npc._seated:
			seated += 1
			var col := npc._sprite.frame % npc._sprite.hframes
			check(col in [CharacterSheet.Col.SIT, CharacterSheet.Col.SIT_BLINK, CharacterSheet.Col.CROUCH] or npc._pose_left > 0.0,
					"%s sits by the fire" % npc.character.id)
	check(seated >= ring - 1, "the ring sits down round the fire (%d of %d)" % [seated, ring])
	if mateo:
		mateo._talking = true
		mateo._idle_life(0.016)
		check(not mateo._seated, "talked to, they get up")
		mateo._talking = false
	# at work: gear set down beside them
	await _set_time(world, 10 * 60)
	await get_tree().create_timer(0.8).timeout
	var leonard := _npc(world.region, "dick_leonard")
	var gear := leonard.get_node("ActivityProps") as ActivityProps if leonard else null
	check(gear != null and gear.ground_prop() in [P.ROPE_TARP, P.RACK_TARP], "Dick Leonard's gear is set down at Camp 4")
	if gear and is_instance_valid(gear._ground):
		check(gear._ground.global_position.distance_to(leonard._home) < 40.0, "set down beside his spot")
		check(gear._ground.get_parent() == leonard.get_parent(), "drawn among the people (sorted with them)")
	# after dark, walking home with a lantern
	await _set_time(world, 21 * 60 + 25)
	world.player.global_position = fire.global_position + Vector2(0, 2000)
	await _set_time(world, 21 * 60 + 35)
	var clare := _npc(world.region, "clare_hodges")
	var seen_lantern := false
	for i in 120:
		await get_tree().physics_frame
		GameClock.minutes = 21 * 60 + 35
		if clare and clare.is_travelling() and clare.get_node("ActivityProps").held_prop() == P.LANTERN:
			seen_lantern = true
			break
	check(seen_lantern, "Clare Hodges walks home with a lantern after dark")
	if seen_lantern:
		# 2000 px off the player stood in the area laid beside Camp 4, whose
		# lanterns came first; come within sight of her and hers is lit
		world.player.global_position = clare.global_position + Vector2(0, 240)
		for i in 60:
			await get_tree().physics_frame
			GameClock.minutes = 21 * 60 + 35
		var light := clare.get_node("ActivityProps")._light as NightLight
		check(clare.get_node("ActivityProps").held_prop() == P.LANTERN and light != null and light.visible, "the lantern is lit")
	check(ActivityProps._lanterns_lit <= ActivityProps.MAX_LANTERNS, "no more than %d lanterns lit at once" % ActivityProps.MAX_LANTERNS)
	world.queue_free()
	await get_tree().process_frame
