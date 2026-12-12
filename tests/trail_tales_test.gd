extends Node
## Plays the trail tales and trail meetings (TrailTales): every tale's
## chapters are filled in and stand somewhere real, every wild area has
## somewhere for a passerby to stand, the day's passersby roll the same each
## time and spread over the wilderness, two tales play through from start
## to finish (lateness, a lost thing, a letter carried camp to camp), a
## passerby passes on word of a tale or a find, and it all saves.
## Run: godot --headless --path . res://tests/trail_tales_test.tscn
## Exit code is the number of failed checks. Uses its own save file.

const KINDS := ["talk", "give", "find", "ask", "witness"]
const NATIVE := ["tenaya", "maggie_howard", "lucy_telles", "maria_lebrado", "carrie_bethel"]
const SUMMER := 1

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.save_path = "user://trail_tales_test_save.json"
	SaveManager.delete_save()
	var world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	Settings.tips = false
	for hub in ["glacier_point", "tuolumne_meadows", "wawona", "el_portal"]:
		Park.unlock_hub(hub)
	test_data()
	await test_on_the_map()
	test_days()
	await test_tale(world, "tin_box")
	await test_tale(world, "evies_letter")
	await test_meetings(world)
	test_save()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _long(text) -> bool:
	return DialogueBox.pages(str(text)).size() > 1


func test_data() -> void:
	var bad := []
	var ids := {}
	var camps := 0
	for tale: Dictionary in TrailTales.all_tales():
		if ids.has(tale.id):
			bad.append("%s twice" % tale.id)
		ids[tale.id] = true
		for key in ["title", "who", "look", "hearsay", "waiting", "ending", "keepsake", "chapters"]:
			if not tale.has(key):
				bad.append("%s: no %s" % [tale.id, key])
		if tale.chapters.size() != 3:
			bad.append("%s: %d chapters" % [tale.id, tale.chapters.size()])
		var through_camp := false
		var gets_keepsake := false
		var carried := {}
		for i in tale.chapters.size():
			var ch: Dictionary = tale.chapters[i]
			var name := "%s %d" % [tale.id, i + 1]
			for key in ["region", "near", "hours", "kind", "lines", "thanks", "lead", "reward"]:
				if not ch.has(key):
					bad.append("%s: no %s" % [name, key])
			if not ch.kind in KINDS:
				bad.append("%s: kind %s" % [name, ch.kind])
			if i > 0 and not ch.has("late") and ch.kind != "find":
				bad.append("%s: nothing to say when you're late" % name)
			if i > 0 and not ch.has("late") and ch.kind == "find":
				bad.append("%s: nothing to say when you're late" % name)
			match ch.kind:
				"witness":
					if not ch.has("watch"):
						bad.append("%s: nothing to watch" % name)
				"give":
					if Happenings.wanted(ch).is_empty() or not ch.has("wants_text"):
						bad.append("%s: wants nothing" % name)
				"find":
					if not ch.has("thing") or ItemDB.get_item(str(ch.thing.get("icon", ""))) == null:
						bad.append("%s: no thing to find" % name)
				"ask":
					if ch.get("options", []).size() < 2 or not ch.has("question") or not ch.has("wrong"):
						bad.append("%s: no question" % name)
			var look := str(ch.get("look", tale.look))
			if not ResourceLoader.exists("res://data/characters/visitors/%s.tres" % look) or look in NATIVE:
				bad.append("%s: look %s" % [name, look])
			for items: Dictionary in [ch.reward, ch.get("gives", {}), ch.get("take", {})]:
				for item_id in items:
					if ItemDB.get_item(item_id) == null and Gear.get_gear(item_id) == null:
						bad.append("%s: unknown %s" % [name, item_id])
			for item_id in ch.get("gives", {}):
				carried[item_id] = true
			var needs := str(ch.get("needs", ""))
			if needs != "" and not carried.has(needs):
				bad.append("%s: needs %s nobody gave" % [name, needs])
			for item_id in ch.get("take", {}):
				if not carried.has(item_id):
					bad.append("%s: takes %s nobody gave" % [name, item_id])
			if ch.reward.has(tale.keepsake):
				gets_keepsake = true
			if float(ch.hours[1]) <= float(ch.hours[0]):
				bad.append("%s: hours" % name)
			if ch.region in ["vogelsang", "merced_lake", "sunrise_camp", "glen_aulin", "may_lake"]:
				through_camp = true
			for text in ch.lines + ch.get("late", []) + [ch.thanks, ch.lead, ch.get("watch", ""), ch.get("wrong", "")] + ch.get("found_lines", []):
				if _long(text):
					bad.append("%s: long line" % name)
			if ch.lines.size() > 4:
				bad.append("%s: too much talk" % name)
		if through_camp:
			camps += 1
		if not gets_keepsake:
			bad.append("%s: no keepsake at the end" % tale.id)
		for text in [tale.hearsay, tale.waiting]:
			if _long(text):
				bad.append("%s: long hearsay" % tale.id)
	check(bad.is_empty(), "every trail tale is filled in (%s)" % [bad])
	check(TrailTales.all_tales().size() >= 5, "%d trail tales" % TrailTales.all_tales().size())
	check(camps == TrailTales.all_tales().size(), "every tale passes through a High Sierra Camp (%d)" % camps)

	bad = []
	var archetypes := {}
	for meeting: Dictionary in TrailTales.all_meetings():
		if ids.has(meeting.id):
			bad.append("%s twice" % meeting.id)
		ids[meeting.id] = true
		archetypes[meeting.look] = true
		for key in ["who", "look", "kind", "lines"]:
			if not meeting.has(key):
				bad.append("%s: no %s" % [meeting.id, key])
		if not meeting.kind in ["chat", "give"]:
			bad.append("%s: kind %s" % [meeting.id, meeting.kind])
		if meeting.kind == "give":
			if Happenings.wanted(meeting).is_empty() or not meeting.has("thanks") or not meeting.has("reward"):
				bad.append("%s: a trade with nothing in it" % meeting.id)
			for item_id in meeting.get("reward", {}):
				if ItemDB.get_item(item_id) == null:
					bad.append("%s: unknown %s" % [meeting.id, item_id])
		if not ResourceLoader.exists("res://data/characters/visitors/%s.tres" % meeting.look) or meeting.look in NATIVE:
			bad.append("%s: look %s" % [meeting.id, meeting.look])
		for region_id in meeting.get("regions", []):
			if not ResourceLoader.exists("res://scenes/regions/%s.tscn" % region_id):
				bad.append("%s: no area %s" % [meeting.id, region_id])
		for text in meeting.lines + [meeting.get("thanks", "")]:
			if _long(text):
				bad.append("%s: long line" % meeting.id)
	for key: String in TrailTales._find_tips.keys() + TrailTales._rock_tips.keys():
		var text := str(TrailTales._find_tips.get(key, TrailTales._rock_tips.get(key, "")))
		if _long(text) or text == "":
			bad.append("tip %s" % key)
	check(bad.is_empty(), "every trail meeting is filled in, and every tip fits on a page (%s)" % [bad])
	check(TrailTales.all_meetings().size() >= 30, "%d people to meet on the trail" % TrailTales.all_meetings().size())
	check(archetypes.size() >= 12, "in %d different looks" % archetypes.size())
	var tipping := TrailTales.all_meetings().filter(func(m: Dictionary) -> bool: return m.get("tips", false))
	check(tipping.size() * 2 >= TrailTales.all_meetings().size(), "most of them pass something on (%d)" % tipping.size())


func _load_region(region_id: String) -> Array:
	var holder := SubViewport.new()
	holder.world_2d = World2D.new()
	add_child(holder)
	var region: Region = (load("res://scenes/regions/%s.tscn" % region_id) as PackedScene).instantiate()
	holder.add_child(region)
	StoryContent.attach(region)
	for i in 3:
		await get_tree().physics_frame
	return [holder, region]


## Every chapter's person, and its lost thing, stands on open ground near
## their marker, and every wild area has somewhere for a passerby.
func test_on_the_map() -> void:
	var by_region := {}
	for tale: Dictionary in TrailTales.all_tales():
		for i in tale.chapters.size():
			by_region.get_or_add(tale.chapters[i].region, []).append([tale, i])
	for region_id: String in TrailTales.WILD + TrailTales.WINTER_WILD:
		by_region.get_or_add(region_id, [])
	var missing := []
	var far := []
	var no_spot := []
	for region_id: String in by_region:
		if not ResourceLoader.exists("res://scenes/regions/%s.tscn" % region_id):
			missing.append(region_id)
			continue
		var loaded := await _load_region(region_id)
		var region: Region = loaded[1]
		for pair: Array in by_region[region_id]:
			var tale: Dictionary = pair[0]
			var ch: Dictionary = tale.chapters[pair[1]]
			var name := "%s %d" % [tale.id, pair[1] + 1]
			var marker := region.get_spawn(ch.near)
			var at := TrailTaleField.spot_for(region, {"key": "tale:" + tale.id, "near": ch.near, "offset": ch.offset})
			if marker == null or at == Vector2.INF:
				missing.append(name)
				continue
			if at.distance_to(marker.global_position + ch.offset) > 96.0:
				far.append("%s (%d px off)" % [name, at.distance_to(marker.global_position + ch.offset)])
			if ch.kind == "find":
				var near := region.get_spawn(ch.thing.near)
				var lost := WalkGrid.of(region).nearest_open(near.global_position + ch.thing.offset) if near else Vector2.INF
				var way := WalkGrid.of(region).route(at, lost) if lost != Vector2.INF else PackedVector2Array()
				if lost == Vector2.INF or (way.is_empty() and at.distance_to(lost) > 32.0) or at.distance_to(lost) < 120.0:
					far.append("%s: thing %d px off, way %d" % [name, at.distance_to(lost) if lost != Vector2.INF else -1, way.size()])
		var markers := TrailTaleField.trail_markers(region)
		var spot := TrailTaleField.spot_for(region, {"key": "meet:test", "near": "", "offset": Vector2(40, 28)})
		if markers.size() < 2 or spot == Vector2.INF:
			no_spot.append(region_id)
		loaded[0].free()
	check(missing.is_empty(), "every chapter's area and marker are real (%s)" % [missing])
	check(far.is_empty(), "every tale's person stands where they're meant to (%s)" % [far])
	check(no_spot.is_empty(), "every wild area has spots for a passerby (%s)" % [no_spot])


## Two years of days: the same roll each time, about one wild area in three
## with someone in it, nobody twice in a day, everyone met some day.
func test_days() -> void:
	var came := {}
	var counts := []
	var bad := []
	for year in [1, 2]:
		for season in 4:
			for day in range(1, GameClock.DAYS_PER_SEASON + 1):
				var out := TrailTales.roll(year, season, day)
				if out != TrailTales.roll(year, season, day):
					bad.append("reroll %d:%d:%d" % [year, season, day])
				var seen := {}
				for region_id in out:
					var id: String = out[region_id]
					if seen.has(id):
						bad.append("%s twice on %d:%d:%d" % [id, year, season, day])
					seen[id] = true
					came[id] = true
					if not TrailTales._meets_in(TrailTales.get_meeting(id), region_id, season):
						bad.append("%s in %s" % [id, region_id])
				if season != 3:
					counts.append(out.size())
	check(bad.is_empty(), "the day's passersby are the same each roll, one each, where they belong (%s)" % [bad.slice(0, 5)])
	var never := TrailTales.all_meetings().filter(func(m: Dictionary) -> bool: return not came.has(m.id)).map(func(m: Dictionary) -> String: return m.id)
	check(never.is_empty(), "everyone is out on the trail some day in two years (never: %s)" % [never])
	var mean := float(counts.reduce(func(a, b): return a + b, 0)) / counts.size()
	var wild := float(TrailTales.WILD.size())
	check(mean > wild / 5.0 and mean < wild / 2.0, "about one wild area in three has someone (%.1f of %d a day)" % [mean, wild])
	check(TrailTales.roll(1, 0, 1).is_empty(), "nobody on the very first morning")


func _figure(world: Node, key: String) -> TrailFigure:
	for node in world.region.entities.get_children():
		if node is TrailFigure and node.key == key and not node.is_queued_for_deletion():
			return node
	return null


func _thing(world: Node, id: String) -> TrailThing:
	for node in world.region.entities.get_children():
		if node is TrailThing and node.tale_id == id and not node.is_queued_for_deletion():
			return node
	return null


func _find_box() -> DialogueBox:
	for child in get_tree().root.get_children():
		if child is DialogueBox and not child.is_queued_for_deletion():
			return child
	return null


## Talks to [param node] until the box closes, picking the option whose
## text starts with [param pick] (or the first), and keeps what was said.
var said: PackedStringArray = []


func _talk(node: Node, player: Player, pick := "") -> void:
	said = []
	node.interact(player)
	for i in 400:
		await get_tree().process_frame
		var box := _find_box()
		if box == null:
			if not is_instance_valid(node) or not ("_busy" in node and node._busy):
				break
			continue
		if box.has_method("current_text"):
			said.append(box.current_text())
		if not box._options.is_empty():
			box._cursor = 0
			for k in box._options.size():
				if pick != "" and box._options[k].begins_with(pick):
					box._cursor = k
		box.press()
	for i in 3:
		await get_tree().process_frame


## Goes to the day and hour of [param id]'s next chapter and returns who's
## standing there (or null).
func _go_to_chapter(world: Node, id: String, late := false) -> TrailFigure:
	var ch := TrailTales.next_chapter(id)
	var target := TrailTales.opens_on(id) + (TrailTales.LATE_DAYS if late else 0)
	# days on from where the clock is, in summer
	GameClock.year = 1
	GameClock.season = SUMMER
	GameClock.day = clampi(target - GameClock.DAYS_PER_SEASON, 2, GameClock.DAYS_PER_SEASON) if target > 0 else 2
	TrailTales.day_of = Friendship.today()
	TrailTales.out_today = {}
	await world.go_to_region(ch.region, "arrival")
	GameClock.paused = true
	GameClock.minutes = int(float(ch.hours[0]) * 60.0) + 30
	TrailTales.day_of = Friendship.today()
	TrailTales.out_today = {}
	TrailTales.changed.emit()
	for i in 4:
		await get_tree().process_frame
	return _figure(world, "tale:" + id)


## Plays tale [param id] through, each chapter as its kind asks, coming late
## to the second.
func test_tale(world: Node, id: String) -> void:
	var tale := TrailTales.get_tale(id)
	Inventory.items.clear()
	var player: Player = world.player
	for i in tale.chapters.size():
		var ch: Dictionary = tale.chapters[i]
		var late: bool = i == 1
		var figure := await _go_to_chapter(world, id, late)
		var name := "%s %d" % [id, i + 1]
		check(figure != null, "%s: %s is waiting in %s" % [name, TrailTales.who_of(id), ch.region])
		if figure == null:
			return
		check(figure.entry.camped == (i > 0), "%s: %s" % [name, "camped, tent pitched" if i > 0 else "met by chance"])
		check(TrailTales.is_late(id) == late, "%s: %s" % [name, "you're late, and they say so" if late else "on time"])
		player.global_position = figure.global_position + Vector2(0, 24)
		# The camera glides after a teleport; someone who stays till you've
		# gone is let go once they're out of view, so under load (a slow
		# frame) the view lagged and the figure was freed mid-check. A
		# walking player's view is always on them: settle it.
		world._settle_view()
		match ch.kind:
			"talk":
				await _talk(figure, player)
			"witness":
				var before := GameClock.minutes
				await _talk(figure, player, "Stay")
				check(GameClock.minutes >= before + int(ch.minutes), "%s: staying takes time" % name)
			"give":
				await _talk(figure, player)
				check(TrailTales.chapters_done(id) == i, "%s: with nothing to give, nothing happens" % name)
				Inventory.add(Happenings.wanted(ch)[0], 1)
				await _talk(figure, player, "Give")
			"find":
				await _talk(figure, player)
				check(TrailTales.has_asked(id) and TrailTales.chapters_done(id) == i, "%s: they tell you what's lost" % name)
				for k in 3:
					await get_tree().process_frame
				var thing := _thing(world, id)
				check(thing != null, "%s: %s is lying nearby" % [name, ch.thing.name])
				if thing == null:
					return
				player.global_position = thing.global_position + Vector2(0, 20)
				await _talk(thing, player)
				check(TrailTales.has_found(id) and _thing(world, id) == null, "%s: you pick it up" % name)
				player.global_position = figure.global_position + Vector2(0, 24)
				world._settle_view()
				await _talk(figure, player)
			"ask":
				var wrong: String = str(ch.options[1]).left(10)
				await _talk(figure, player, wrong)
				check(TrailTales.chapters_done(id) == i, "%s: a wrong answer isn't the end" % name)
				await _talk(figure, player, str(ch.options[0]).left(12))
		check(TrailTales.chapters_done(id) == i + 1, "%s: told" % name)
		if i < tale.chapters.size() - 1:
			check(TrailTales.lead_of(id) == ch.lead, "%s: they say where they're going next" % name)
			TrailTales.changed.emit()
			check(is_instance_valid(figure) and figure.is_done() and _figure(world, "tale:" + id) == figure, "%s: and stay till you've gone, with nothing more to tell" % name)
		for item_id in ch.get("gives", {}):
			check(Inventory.count(item_id) > 0, "%s: they hand you %s" % [name, item_id])
		for item_id in ch.get("take", {}):
			check(Inventory.count(item_id) == 0, "%s: and %s is taken off your hands" % [name, item_id])
	check(TrailTales.is_finished(id), "%s: the whole tale is told" % id)
	check(Inventory.count(tale.keepsake) == 1, "%s: you keep %s" % [id, tale.keepsake])


func test_meetings(world: Node) -> void:
	TrailTales.start_new_game()
	Inventory.items.clear()
	var player: Player = world.player
	# a ranger on patrol at Glen Aulin passes on word of a tale you haven't met
	GameClock.season = SUMMER
	GameClock.day = 9
	await world.go_to_region("glen_aulin", "arrival")
	GameClock.paused = true
	GameClock.minutes = 11 * 60
	TrailTales.day_of = Friendship.today()
	TrailTales.out_today = {"glen_aulin": "ranger_permit_check"}
	TrailTales.changed.emit()
	for i in 4:
		await get_tree().process_frame
	var ranger := _figure(world, "meet:ranger_permit_check")
	check(ranger != null, "a ranger is out on the trail at Glen Aulin")
	if ranger:
		player.global_position = ranger.global_position + Vector2(0, 24)
		var tip := TrailTales.tip_for("ranger_permit_check", "glen_aulin")
		check(tip != "", "the ranger has word to pass on: %s" % tip)
		await _talk(ranger, player)
		check(TrailTales.has_met("ranger_permit_check") and TrailTales.is_spent("meet:ranger_permit_check"), "met, and in the Logbook")
	# keep a tale's person waiting, and a passerby mentions them
	TrailTales.tales = {"first_season": {"ch": 1, "since": Friendship.today() - 10, "lead": "Waterwheel Falls tomorrow."}}
	var tip := TrailTales.tip_for("old_timer", "glen_aulin")
	check(tip.contains("Teo") and tip.contains("Waterwheel"), "someone mentions a tale's person you kept waiting: %s" % tip)
	# with no tale to tell of, they pass on a hidden find not found yet
	for tale: Dictionary in TrailTales.all_tales():
		TrailTales.tales[tale.id] = {"ch": tale.chapters.size(), "since": 0, "lead": ""}
	tip = TrailTales.tip_for("old_timer", "glen_aulin")
	var hearsay := TrailTales.all_tales().map(func(t: Dictionary) -> String: return t.hearsay)
	check(tip != "" and not tip in hearsay, "or word of something real not found yet: %s" % tip)
	# a trade: food for something
	TrailTales.out_today = {"glen_aulin": "bear_lost_food"}
	TrailTales.done_today = []
	TrailTales.changed.emit()
	for i in 4:
		await get_tree().process_frame
	var hungry := _figure(world, "meet:bear_lost_food")
	check(hungry != null, "a backpacker who lost their food to a bear is on the trail")
	if hungry:
		player.global_position = hungry.global_position + Vector2(0, 24)
		await _talk(hungry, player)
		check(not TrailTales.is_done_today("bear_lost_food"), "with no food, nothing changes hands")
		Inventory.add("trail_mix", 1)
		await _talk(hungry, player, "Give")
		check(Inventory.count("trail_mix") == 0 and Inventory.count("lost_headlamp") == 1, "you trade them trail mix for a headlamp")
	TrailTales.out_today = {}
	GameClock.minutes = 21 * 60
	check(TrailTales.here_now("glen_aulin").is_empty(), "nobody's out on the trail after dark (but the stargazer)")
	Rescues.current = "happy_isles_cold"
	GameClock.minutes = 11 * 60


func test_save() -> void:
	Rescues.current = ""
	TrailTales.start_new_game()
	TrailTales.tales = {"tin_box": {"ch": 2, "since": 40, "lead": "Donohue."}}
	TrailTales.heard = {"then_and_now": 30}
	TrailTales.met = {"packer_string": 2}
	var data := TrailTales.save_data()
	TrailTales.start_new_game()
	check(TrailTales.met_count() == 0 and not TrailTales.is_started("tin_box"), "a new game has met nobody")
	TrailTales.load_data(JSON.parse_string(JSON.stringify(data)))
	check(TrailTales.chapters_done("tin_box") == 2 and TrailTales.lead_of("tin_box") == "Donohue." and TrailTales.opens_on("tin_box") == 41,
		"how far each tale has got, and where they went, is saved")
	check(TrailTales.heard.has("then_and_now") and TrailTales.has_met("packer_string"), "and who you've heard of and met")
	TrailTales.load_data({"tales": {"no_such": {"ch": 1}}, "met": {"nobody": 1}, "day": Friendship.today(), "out": {"glen_aulin": "nobody"}})
	check(TrailTales.tales.is_empty() and TrailTales.met.is_empty() and TrailTales.out_today.is_empty(), "an old or odd save loads cleanly (%s %s %s)" % [TrailTales.tales, TrailTales.met, TrailTales.out_today])
	TrailTales.load_data({})
	check(TrailTales.met_count() == 0, "and an empty one")
