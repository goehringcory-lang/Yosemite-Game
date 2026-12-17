extends Node
## Ranger Hodges's summer line on the Army's tree blazes (Blazes,
## data/park/blazes.json, the hodges_blaze_* quests): the list is sound (ids,
## sets, kinds, trees, regions), every blaze stands where the player can walk
## to it, close by the trail, and is laid out in its area; looking at one
## logs it once, with a pin on the park map; until Hodges explains it a T is
## "an old scar in the bark"; the three quests are offered in summer only, in
## order, and played start to finish (with a real night camped out on the old
## patrol); and their payoffs land: the map tracing and the framed rubbings in
## the cabin, the patrol drawn on the park map with the fog lifted along it,
## the boards at the ranger station and Wawona standing for good, the Register
## pages, and the Guardian sighting. It all saves and loads.
## Run: godot --headless --path . res://tests/blazes_test.tscn
## Exit code is the number of failed checks.

const WalkCheck := preload("res://scripts/story/find_walk.gd")
const Terrain := preload("res://scripts/world/terrain.gd")
## The areas the line is meant to bring to life (they had no quests).
const HOMES := ["lyell_canyon", "echo_creek", "fletcher_creek", "upper_long_meadow", "snow_creek", "clouds_rest"]
const SETS := {"army_map": 5, "herder": 3, "gap": 3}

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func said(lines: Array[Dictionary], text: String) -> bool:
	return lines.any(func(l: Dictionary) -> bool: return text in l.text)


func _ready() -> void:
	Park.open_world = false
	SaveManager.save_path = "user://blazes_test_save.json"
	SaveManager.delete_save()
	NewGame.reset()
	_check_list()
	await _check_spots()
	_check_seeing()
	var world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	await _check_chain(world)
	_check_saves()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _fresh() -> void:
	NewGame.reset()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 5
	GameClock.minutes = 10 * 60


func _check_list() -> void:
	var ids := {}
	var regions := {}
	for blaze: Dictionary in Blazes.all():
		var id := str(blaze.get("id", ""))
		check(id != "" and not ids.has(id), "%s: has an id of its own" % id)
		ids[id] = true
		regions[blaze.region] = true
		check(ResourceLoader.exists("res://scenes/regions/%s.tscn" % blaze.region), "%s: lies in a region that exists" % id)
		check(Blazes.KINDS.has(str(blaze.get("kind", ""))), "%s: is a known kind" % id)
		check(Blazes.SETS.has(str(blaze.get("set", ""))), "%s: belongs to one of Hodges's quests" % id)
		check(ResourceLoader.exists(Blazes.TREES % str(blaze.get("tree", ""))), "%s: stands on real tree art (%s)" % [id, blaze.get("tree", "")])
		check(blaze.has("pos") and (blaze.pos as Array).size() == 2, "%s: has a spot" % id)
		check(str(blaze.get("title", "")) != "" and str(blaze.get("text", "")).length() > 80 and str(blaze.get("plain", "")) != "", "%s: has a title, a real text, and what it looks like before you know" % id)
		check(not blaze.has("reward"), "%s: gives nothing to carry off" % id)
		check(not "stands for" in str(blaze.text), "%s: doesn't claim what the T stood for" % id)
	for set_id: String in SETS:
		check(Blazes.of_set(set_id).size() == SETS[set_id], "%s holds %d marks (%d)" % [set_id, SETS[set_id], Blazes.of_set(set_id).size()])
	for home: String in HOMES:
		check(regions.has(home), "a blaze in %s, which had no quest" % home)
	check(Blazes.of_kind("herder").all(func(b: Dictionary) -> bool: return str(b.tree).begins_with("lodgepole")),
		"herders' carvings are on lodgepole, as most of Yosemite's are (NPS)")
	# the line's quests
	for id: String in [Blazes.FIRST, Blazes.SHEEP, Blazes.PATROL]:
		var quest := QuestLog.get_quest(id)
		check(quest != null and quest.giver == "clare_hodges", "%s is Ranger Hodges's" % id)
		check(quest != null and quest.offered_in == 1 << GameClock.Season.SUMMER, "%s is offered in summer" % id)
		check(StoryTree.branch_of(id) == "backcountry", "%s is on the backcountry branch" % id)
		check(not RegisterPages.HISTORY.get(id, "").is_empty(), "%s has a source note" % id)
	check(Camp.reward_line(Blazes.FIRST) != "" and Camp.reward_line(Blazes.PATROL) != "", "the first and last quests bring something home")


## Every blaze can be walked up to from its area's arrival, beside the
## trail, and is laid out there (StoryContent).
func _check_spots() -> void:
	var walker := WalkCheck.new()
	var by_region := {}
	for blaze: Dictionary in Blazes.all():
		(by_region.get_or_add(blaze.region, []) as Array).append(blaze)
	for region_id: String in by_region:
		var region: Region = (load("res://scenes/regions/%s.tscn" % region_id) as PackedScene).instantiate()
		add_child(region)
		StoryContent.attach(region)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var start := WalkCheck.start_of(region)
		var walked := walker.walk(region, start.global_position)
		var ground := region.get_ground()
		var off := WalkCheck.path_distance(ground)
		for blaze: Dictionary in by_region[region_id]:
			var pos := Vector2(blaze.pos[0], blaze.pos[1])
			check(region.get_bounds().has_point(pos), "%s: lies inside %s" % [blaze.id, region_id])
			check(WalkCheck.reaches(walked, pos), "%s: can be walked to from %s's arrival" % [blaze.id, region_id])
			var cell := ground.local_to_map(ground.to_local(pos))
			check(int(off.get(cell, 99)) <= int(blaze.spot.get("within", 6)), "%s: stands near the trail (%d cells)" % [blaze.id, int(off.get(cell, 99))])
			var spot := region.entities.get_node_or_null("Blaze_" + str(blaze.id))
			check(spot is BlazeSpot and spot.position == pos, "%s: is laid out in the area" % blaze.id)
			check(spot is BlazeSpot and (spot.get_node("Sprite") as Sprite2D).texture != null, "%s: its tree is drawn" % blaze.id)
			for find: Dictionary in Finds.in_region(region_id):
				if find.has("pos"):
					check(pos.distance_to(Vector2(find.pos[0], find.pos[1])) >= 96.0, "%s: isn't on top of the find %s" % [blaze.id, find.id])
			for note: Dictionary in RockNotes.in_region(region_id):
				if note.has("pos"):
					check(pos.distance_to(Vector2(note.pos[0], note.pos[1])) >= 96.0, "%s: isn't on top of the rock note %s" % [blaze.id, note.id])
		remove_child(region)
		region.free()


## Knowing changes what you see; looking logs a blaze once.
func _check_seeing() -> void:
	_fresh()
	var t := Blazes.get_blaze("blaze_lyell_lower")
	var carving := Blazes.get_blaze("carving_echo")
	check(Blazes.seen_as(t) == Blazes.KINDS.t.seen, "before Hodges explains, a T is '%s'" % Blazes.seen_as(t))
	check(Blazes.text_of(t) == str(t.plain), "and reads as an old scar")
	check(Blazes.find("blaze_lyell_lower", Vector2(-119.27, 37.8)), "looking at one logs it")
	check(not Blazes.find("blaze_lyell_lower"), "and only once")
	check(Blazes.seen_as(t) == Blazes.KINDS.t.name, "once logged, it's a %s" % Blazes.KINDS.t.name)
	check(Blazes.seen_as(carving) == Blazes.KINDS.herder.seen, "a carving is still just letters in the bark")
	var pins := MapMarkers.collect().filter(func(m: Dictionary) -> bool: return m.kind == "blaze")
	check(pins.size() == 1 and pins[0].id == "blaze_lyell_lower", "it's pinned on the park map (%d pins)" % pins.size())
	check(MapMarkers.icon_of("blaze") >= 0 and MapMarkers.ICONS.get_width() >= (MapMarkers.icon_of("blaze") + 1) * MapMarkers.CELL, "with a badge of its own")
	check(not Blazes.route_known(), "the patrol isn't drawn on the map yet")


## The three quests, start to finish.
func _check_chain(world: Node) -> void:
	_fresh()
	for quest: QuestData in QuestLog.QUESTS:
		if quest.giver == "clare_hodges" and not quest.id.begins_with("hodges_blaze_"):
			QuestLog.completed.append(quest.id)
	QuestLog.completed.append("partner_apron")
	# out of season, she says so
	GameClock.season = GameClock.Season.FALL
	var lines := QuestLog.talk_to("clare_hodges")
	check(not QuestLog.active.has(Blazes.FIRST) and said(lines, "snow's off the high country"), "in fall she says to come back in summer")
	GameClock.season = GameClock.Season.SUMMER
	lines = QuestLog.talk_to("clare_hodges")
	check(QuestLog.active.has(Blazes.FIRST), "in summer she offers The Government Blaze")
	check(said(lines, "distinctive government blaze, which is a T"), "quoting the record")
	check(said(lines, "can't tell you what the T stood for"), "and not guessing what the T meant")
	check(said(lines, "don't cut one"), "and telling you not to cut one")
	check(Blazes.seen_as(Blazes.get_blaze("blaze_fletcher")) == Blazes.KINDS.t.name, "now you know a T when you see one")
	check(QuestTarget.ability_region(Blazes.SETS.army_map) == "lyell_canyon", "the map points up Lyell Canyon first")
	# the first T for real: walk up to it in Lyell Canyon and look
	world._enter_region("lyell_canyon", "")
	await get_tree().physics_frame
	var spot := world.region.entities.get_node_or_null("Blaze_blaze_lyell_lower") as BlazeSpot
	check(spot != null, "the blaze stands in Lyell Canyon")
	if spot:
		world.player.global_position = spot.global_position + Vector2(0, 20)
		check(spot.get_prompt() == "Look closely: Government blaze", "its prompt: %s" % spot.get_prompt())
		spot.interact(world.player)
		await get_tree().create_timer(0.5).timeout
		check(Blazes.is_found("blaze_lyell_lower") and Blazes.lonlat_of("blaze_lyell_lower") != Vector2.INF, "looking at it logs it, with where it stands")
		var map_at := Blazes.lonlat_of("blaze_lyell_lower")
		check(Wayfinding.meters_between(map_at, MapFog.region_lonlat("lyell_canyon")).length() < 6000.0, "its pin is in Lyell Canyon on the map")
	check(QuestLog.objective_text(QuestLog.get_quest(Blazes.FIRST)).ends_with("(1 of 5 found)"), "the objective counts: %s" % QuestLog.objective_text(QuestLog.get_quest(Blazes.FIRST)))
	for blaze: Dictionary in Blazes.of_set("army_map"):
		Blazes.find(blaze.id, MapFog.region_lonlat(blaze.region))
	check(QuestLog.is_unlocked(Blazes.SETS.army_map), "all five found")
	lines = QuestLog.talk_to("clare_hodges")
	check(QuestLog.is_completed(Blazes.FIRST), "The Government Blaze is done")
	check(said(lines, "24th Infantry") and said(lines, "9th Cavalry") and said(lines, "1903") and said(lines, "1904"), "she names the Buffalo Soldiers' units and years")
	check(said(lines, "doesn't give one man's name"), "and that the report names no man")
	check(not said(lines, "Charles Young"), "and doesn't put Charles Young in Yosemite")
	check(Camp.has("patrol_map"), "the Army's map goes on your cabin wall")
	# Two Kinds of Tree
	lines = QuestLog.talk_to("clare_hodges")
	check(QuestLog.active.has(Blazes.SHEEP), "then Two Kinds of Tree")
	check(said(lines, "out one side of the park") and said(lines, "the other"), "the herders out one side, the flocks out the other")
	check(said(lines, "take the reports with salt"), "and the Army's own claims taken with salt")
	check(said(lines, "Mexico, Portugal, France, Chile"), "who the herders were")
	for blaze: Dictionary in Blazes.of_set("herder"):
		Blazes.find(blaze.id, MapFog.region_lonlat(blaze.region))
	lines = QuestLog.talk_to("clare_hodges")
	check(QuestLog.is_completed(Blazes.SHEEP), "Two Kinds of Tree is done")
	check(QuestLog.is_unlocked(Blazes.RUBBINGS), "and you have paper and charcoal for rubbings")
	check(Blazes.takes_rubbing(Blazes.get_blaze("blaze_fletcher")), "so a blaze you look at now gives a rubbing")
	# Where the Map Stops
	lines = QuestLog.talk_to("clare_hodges")
	check(QuestLog.active.has(Blazes.PATROL), "then Where the Map Stops")
	for blaze: Dictionary in Blazes.of_set("gap"):
		Blazes.find(blaze.id, MapFog.region_lonlat(blaze.region))
	lines = QuestLog.talk_to("clare_hodges")
	check(not QuestLog.is_completed(Blazes.PATROL), "the blazes alone don't finish it: it wants a night out")
	# a real night out on the line, camped clean at Clouds Rest
	Gear.add(Backpacking.PACK)
	Gear.add(Backcountry.CANISTER)
	Inventory.add(Backcountry.PERMIT)
	world._enter_region("clouds_rest", "")
	await get_tree().physics_frame
	var at = _find_spot(world.region, _clean(world.region))
	check(at != null, "a clean spot to camp at Clouds Rest")
	if at != null:
		world.player.global_position = at
		GameClock.minutes = 21 * 60
		await world.camp_out(at, Backpacking.problems(world.region, at))
	check(QuestLog.is_unlocked(Blazes.NIGHT) and Blazes.nights == 1, "a morning at Clouds Rest is a night out on the patrol")
	lines = QuestLog.talk_to("clare_hodges")
	if not QuestLog.is_completed(Blazes.PATROL):
		lines.append_array(QuestLog.talk_to("clare_hodges"))
	check(QuestLog.is_completed(Blazes.PATROL), "Where the Map Stops is done")
	check(said(lines, "first marked nature trail"), "she tells of the 9th's arboretum at Wawona")
	check(Camp.has("blaze_rubbings"), "the framed rubbings go on your cabin wall")
	# the map, the world, the Register, the Guardian
	check(Blazes.route_known() and Blazes.route_lonlats().size() == 8, "the old patrol is drawn on the park map, through all eight T blazes")
	var mid := Blazes.route_lonlats()[5].lerp(Blazes.route_lonlats()[6], 0.5)
	check(MapFog.is_seen_at(mid), "and the country along it is sketched in")
	for region_id: String in Blazes.BOARDS:
		world._enter_region(region_id, "")
		await get_tree().physics_frame
		var board := world.region.entities.get_node_or_null(str(Blazes.BOARDS[region_id].name)) as PatrolBoard
		check(board != null and board.is_up() and board.visible, "the board at %s is up" % region_id)
		check(board != null and _clear_ground(world.region, board.position), "and stands on open ground at %s" % region_id)
	check("9th Cavalry" in str(Blazes.BOARDS.yosemite_village.text) and "24th Infantry" in str(Blazes.BOARDS.yosemite_village.text), "the station board names the units")
	var pages := RegisterPages.PAGES.filter(func(p: Dictionary) -> bool: return str(p.quest).begins_with("hodges_blaze_"))
	check(pages.size() == 3, "three Register pages")
	check(GuardianSearch.SIGHTINGS.any(func(s: Dictionary) -> bool: return s.quest == Blazes.PATROL), "and a Guardian sighting")
	var beat := QuestLog.get_character("clare_hodges").latest_beat(func(q: String) -> bool: return QuestLog.is_completed(q))
	check(" ".join(beat.get("lines", [])).contains("charcoal"), "Hodges passes on the packer's story of the rubbing")


func _check_saves() -> void:
	var saved := Blazes.save_data()
	var count := Blazes.count()
	NewGame.reset()
	check(Blazes.count() == 0 and Blazes.nights == 0, "a new game starts with no blazes")
	Blazes.load_data(saved)
	check(Blazes.count() == count and Blazes.nights == 1, "blazes and nights save and load (%d)" % count)
	check(Blazes.lonlat_of("blaze_lyell_lower") != Vector2.INF, "with their map pins")


func _clear_ground(region: Region, at: Vector2) -> bool:
	var ground := region.get_ground()
	var type := Backpacking.type_at(ground, at)
	return type >= 0 and not Terrain.is_solid(type) and not type in Backpacking.WATER


func _find_spot(region: Region, want: Callable) -> Variant:
	var ground := region.get_ground()
	var bounds := region.get_bounds().grow(-Backpacking.EDGE_MARGIN - 32.0)
	for cell in ground.get_used_cells():
		var at := ground.to_global(ground.map_to_local(cell))
		if bounds.has_point(ground.to_local(at)) and want.call(ground, at):
			return at
	return null


func _clean(region: Region) -> Callable:
	return func(ground: TileMapLayer, at: Vector2) -> bool:
		var type := Backpacking.type_at(ground, at)
		return not Terrain.is_solid(type) and type >= 0 and type != Terrain.CREEK \
			and Backpacking.problems(region, at).is_empty()
