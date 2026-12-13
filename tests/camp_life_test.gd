extends Node
## Headless test of a High Sierra Camp's everyday life (CampLife,
## CampLifePerson): who's in camp today and their day; at every camp, the
## guests at breakfast, setting off up the trail, in for lunch, walking in
## all afternoon, at dinner, round the fire and gone to bed; the crew at
## breakfast and dinner service, at dishes and cards, out in the high
## country on an afternoon, and late at night round their own fire out of
## camp (CrewFireRing, open dry ground, well away from the cabins; a lantern
## and no fire at Vogelsang, above the wood-fire line), with a few beers;
## nobody in the way of Vogelsang's DJ; a festival day leaves the evening to
## the festival.
## Run: godot --headless --path . res://tests/camp_life_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	GameClock.paused = true
	GameClock.year = 1
	test_states()
	test_roster()
	test_sheets()
	await test_camps()
	await test_staged()
	await test_off_season()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _at(season: int, day: int, minutes := 12 * 60) -> void:
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = minutes


func test_states() -> void:
	_at(GameClock.Season.SUMMER, 4)
	check(CampLife.state_for("glen_aulin").ends_with(":closed"), "Summer 4: Glen Aulin's not open yet, backpackers only")
	_at(GameClock.Season.SUMMER, 20)
	for camp: String in HighSierraCamps.LOOP:
		var state := CampLife.state_for(camp)
		check(state.begins_with(camp + ":") and state.get_slice(":", 4) in ["day", "festival", "wet", "after"], "Summer 20: %s is open: %s" % [camp, state])
	_at(GameClock.Season.WINTER, 5)
	check(HighSierraCamps.LOOP.all(func(c: String) -> bool: return CampLife.state_for(c) == ""), "nobody in winter")
	check(CampLife.state_for("") == "" and CampLife.state_for("tuolumne_meadows") == "", "nobody outside a camp")


func test_roster() -> void:
	_at(GameClock.Season.SUMMER, 20)
	var list := CampLife.roster("may_lake", "day")
	var guests := list.filter(func(p: Dictionary) -> bool: return p.kind == "guest")
	var crew := list.filter(func(p: Dictionary) -> bool: return p.kind == "crew")
	var named := list.filter(func(p: Dictionary) -> bool: return p.kind == "named")
	check(guests.size() >= 10 and crew.size() == 4 and named.size() == 3, "May Lake today: %d guests, 4 more crew, and the 3 camp crew at night" % guests.size())
	check(CampLife.roster("may_lake", "day") == list, "the same day gives the same people")
	_at(GameClock.Season.SUMMER, 21)
	var tomorrow := CampLife.roster("may_lake", "day")
	check(tomorrow.map(func(p: Dictionary) -> String: return p.sheet) != list.map(func(p: Dictionary) -> String: return p.sheet), "...and the next day different guests")
	_at(GameClock.Season.SUMMER, 20)
	var leaving := guests.filter(func(p: Dictionary) -> bool: return str(p.id).contains("leaving"))
	check(leaving.size() == 3 and leaving.all(func(p: Dictionary) -> bool: return p.steps.back().what == "leave" and p.steps.back().where == "leave" and p.steps.back().at < 10 * 60),
		"three guests set off round the loop after breakfast")
	var leave_times: Array = leaving.map(func(p: Dictionary) -> int: return p.steps.back().at)
	check(leave_times.max() - leave_times.min() >= 30, "...staggered through the morning: %s" % str(leave_times))
	var arriving := guests.filter(func(p: Dictionary) -> bool: return str(p.id).contains("arriving"))
	check(arriving.size() == 3 and arriving.all(func(p: Dictionary) -> bool: return p.steps[0].what == "appear" and p.steps[0].where == "arrive" and p.steps[0].at >= 14 * 60 - CampLife.JITTER),
		"new guests walk in from the trail in the afternoon")
	check(guests.any(func(p: Dictionary) -> bool: return str(p.id).contains("day_hiker") and p.steps.any(func(s: Dictionary) -> bool: return s.where == "lunch")),
		"day hikers come in for lunch")
	check(guests.all(func(p: Dictionary) -> bool: return p.steps.back().what == "leave" and p.steps.back().at <= 21 * 60 + 40),
		"every guest is in their cabin, or gone down the trail, by 9:40 PM")
	for i in crew.size():
		var whats: Array = crew[i].steps.map(func(s: Dictionary) -> String: return s.where)
		check("serve" in whats and "crew_fire" in whats and whats.count("serve") >= 1, "crew %s serves a meal and ends the night at the crew fire" % crew[i].name)
	check(crew.any(func(p: Dictionary) -> bool: return p.steps.any(func(s: Dictionary) -> bool: return s.where == "wash")), "...somebody's on dishes")
	check(crew.any(func(p: Dictionary) -> bool: return p.steps.any(func(s: Dictionary) -> bool: return s.where == "high" and s.what == "leave")), "...somebody's out in the high country in the afternoon")
	check(crew.any(func(p: Dictionary) -> bool: return p.steps.any(func(s: Dictionary) -> bool: return s.pose == "cards")), "...and cards after dinner")
	check(crew.all(func(p: Dictionary) -> bool: return p.steps.any(func(s: Dictionary) -> bool: return s.where == "crew_fire" and s.pose in ["beer", "guitar"])), "...a few beers round the fire")
	check(named.all(func(p: Dictionary) -> bool: return p.steps[0].at >= 21 * 60 + 30 - CampLife.JITTER), "the camp's own three join them once they're done for the day")
	# a festival day: the evening's the festival's
	var festive := CampLife.roster("may_lake", "festival")
	check(festive.all(func(p: Dictionary) -> bool: return p.steps.all(func(s: Dictionary) -> bool: return s.at <= CampLife.FESTIVAL_FROM)),
		"on a festival day nobody's here after 4:30 PM (they're at the festival)")
	var wet := CampLife.roster("may_lake", "wet")
	check(wet.all(func(p: Dictionary) -> bool: return not p.steps.any(func(s: Dictionary) -> bool: return s.where == "crew_fire")), "no crew fire in heavy rain")


func test_sheets() -> void:
	for i in CampLife.GUESTS.size():
		var sheet: Texture2D = load(CampLife.SHEET_DIR + "guest_%d.png" % i)
		var bare: Texture2D = load(CampLife.SHEET_DIR + "guest_%d_bare.png" % i)
		check(sheet != null and bare != null and sheet.get_width() == bare.get_width() and sheet.get_width() >= 448, "guest %d has sheets with and without the pack" % i)
	for i in CampLife.CREW_LOOKS.size():
		check(ResourceLoader.exists(CampLife.SHEET_DIR + "crew_%d.png" % i), "crew look %d has a sheet" % i)
	for camp: String in CampLife.CREW:
		for who: Array in CampLife.CREW[camp]:
			check(int(who[1]) < CampLife.CREW_LOOKS.size(), "%s at %s has a look" % [who[0], camp])


func test_camps() -> void:
	_at(GameClock.Season.SUMMER, 20)
	for camp: String in HighSierraCamps.LOOP:
		var region: Region = load("res://scenes/regions/%s.tscn" % HighSierraCamps.region_of(camp)).instantiate()
		add_child(region)
		for i in 3:
			await get_tree().physics_frame
		var grid := WalkGrid.of(region)
		var ground := region.find_child("Ground", true, false) as TileMapLayer
		var short := CampSetupCrew.short_name(camp)
		var fire_at: Vector2 = CampLife.PLACES[camp].crew_fire
		var camp_at := region.to_local(region.get_spawn(HighSierraCamps.marker(camp, "camp")).global_position)
		check(fire_at.distance_to(camp_at) >= 300.0, "%s: the crew's spot is out of camp (%d px)" % [short, int(fire_at.distance_to(camp_at))])
		var tents_near := region.entities.get_children().filter(func(n: Node) -> bool:
			return n is Node2D and (str(n.name).begins_with("TentCabin") or str(n.name).begins_with("GuestTent")) \
				and region.to_local((n as Node2D).global_position).distance_to(fire_at) < 200.0)
		check(tents_near.is_empty(), "...away from the tent cabins")
		check(CampFestivalField._room(grid, region.to_global(fire_at), Rect2(-80, -48, 160, 96), ground), "...on open, dry ground")
		var ring := CampLife.place_crew_fire(region)
		if camp in CampLife.NO_FIRE:
			check(ring == null, "...no fire ring above the wood line")
		else:
			check(ring != null and ring.name == "CrewFireRing" and ring.get_parent() == region.entities, "...a ring of stones, Entities/CrewFireRing")
			check(region.entities.get_node_or_null("CrewFireCooler") != null and region.entities.get_node_or_null("CrewFireSeat0") != null, "...seats and a cooler round it")
			await get_tree().process_frame
			var fire := ring.get_node_or_null("WaxBoxFire") as WaxBoxFire
			check(fire != null, "...with a fire on it (WaxBoxFire)")
			GameClock.minutes = 22 * 60
			check(fire != null and fire.is_lit(), "...lit at 10 PM")
			GameClock.minutes = 12 * 60
		var places := CampLife.Places.new(region, camp)
		check(places.ok and places.tents.size() >= 6, "%s: the camp's places and %d tent cabins" % [short, places.tents.size()])
		var dressing := places.dress()
		region.entities.add_child(dressing)
		check(dressing.get_node_or_null("WashStand") != null, "...a wash stand by the kitchen")
		if camp in CampLife.NO_FIRE:
			check(dressing.get_node_or_null("CrewLantern") != null, "...and the crew's lantern out on the slabs")
		var list := CampLife.roster(camp, "day")
		var lines := []
		for i in list.size():
			lines.append(places.timeline(list[i], i))
		check(lines.all(func(t: Array) -> bool: return not t.is_empty()), "...everyone's day works out")
		# where everyone is through the day
		_count(region, camp, list, lines, 7 * 60 + 15, "dining", 5, "at breakfast")
		_count(region, camp, list, lines, 12 * 60 + 30, "lunch", 2, "in for lunch")
		_count(region, camp, list, lines, 18 * 60, "dining", 6, "at dinner")
		_count(region, camp, list, lines, 20 * 60, "fire", 3, "round the fire")
		_count(region, camp, list, lines, 23 * 60, "crew_fire", 6, "crew at their fire late")
		var walking := 0
		for i in list.size():
			var seg: Dictionary = _seg(lines[i], 8 * 60 + 50)
			if seg.get("kind", "") == "walk" and list[i].kind == "guest":
				walking += 1
		check(walking >= 1, "...at ten to nine someone's walking off up the trail (%d)" % walking)
		var guests_up := 0
		for i in list.size():
			if list[i].kind == "guest" and _seg(lines[i], 23 * 60).get("kind", "gone") != "gone":
				guests_up += 1
		check(guests_up == 0, "...and by 11 PM every guest's gone to bed")
		var on_open := true
		for i in list.size():
			for seg: Dictionary in lines[i]:
				if seg.kind == "stand" and not grid.is_open(region.to_global(seg.at)):
					on_open = false
					print("   not open: %s %s at %s" % [list[i].id, seg.get("say", ""), seg.at])
		check(on_open, "...everyone stands on open ground")
		if CampLife.KEEP_CLEAR.has(camp):
			var keep: Array = CampLife.KEEP_CLEAR[camp]
			var clear := true
			for i in list.size():
				for seg: Dictionary in lines[i]:
					if seg.kind == "stand" and seg.at.distance_to(keep[0]) < keep[1] - 1.0:
						clear = false
			check(clear, "...nobody stands in the DJ's way")
		# a person put out and talked to
		var person := CampLifePerson.make(list[0], camp)
		person.timeline = lines[0]
		GameClock.minutes = 7 * 60 + 15
		region.entities.add_child(person)
		await get_tree().physics_frame
		check(person.visible and person.global_position.distance_to(region.to_global(_seg(lines[0], 7 * 60 + 15).at)) < 2.0, "...someone put out at breakfast stands at their place")
		check(person.line_now() != "", "...and has a word: %s" % person.line_now())
		GameClock.minutes = 23 * 60
		await get_tree().physics_frame
		await get_tree().create_timer(0.8).timeout
		check(not person._shown, "...at 11 PM they've gone in")
		region.queue_free()
		await get_tree().process_frame
		GameClock.minutes = 12 * 60


## Walking into a camp, nobody's put out the frame the area changes (the
## camera's hand-over over a seam), then a person a frame.
func test_staged() -> void:
	_at(GameClock.Season.SUMMER, 20, 18 * 60)
	var holder_script := GDScript.new()
	holder_script.source_code = "extends Node\nvar region: Region\n"
	holder_script.reload()
	var holder := Node.new()
	holder.set_script(holder_script)
	add_child(holder)
	var field := CampLife.new()
	holder.add_child(field)
	var region: Region = load("res://scenes/regions/%s.tscn" % HighSierraCamps.region_of("glen_aulin")).instantiate()
	holder.add_child(region)
	await get_tree().process_frame
	holder.set("region", region)
	await get_tree().process_frame
	check(field.people.is_empty(), "staged: nobody's put out the frame you walk in")
	var most := 0
	var frames := 0
	for i in 60:
		var had := field.people.size()
		await get_tree().process_frame
		most = maxi(most, field.people.size() - had)
		frames += 1
		if field._queue.is_empty() and not field.people.is_empty():
			break
	check(field.people.size() >= 10, "...then the camp's day is put out (%d people, %d frames)" % [field.people.size(), frames])
	check(most <= CampLife.PER_FRAME, "...a few a frame, not all at once (most in a frame: %d)" % most)
	holder.queue_free()
	await get_tree().process_frame


func _seg(timeline: Array, minutes: float) -> Dictionary:
	for seg: Dictionary in timeline:
		if minutes >= float(seg.from) and minutes < float(seg.to):
			return seg
	return {}


## Checks at least [param least] people stand at [param where] at
## [param minutes] (within reach of where the place puts them).
func _count(region: Region, camp: String, list: Array, lines: Array, minutes: int, where: String, least: int, what: String) -> void:
	var n := 0
	for i in list.size():
		var seg := _seg(lines[i], minutes)
		if seg.get("kind", "") != "stand":
			continue
		var step_where := ""
		for s: Dictionary in list[i].steps:
			if s.at <= minutes:
				step_where = s.where
		if step_where == where or (where == "dining" and step_where == "serve"):
			n += 1
	check(n >= least, "...%d %s at %s" % [n, what, CampLife._clock(minutes)])


## Out of season, while Tioga Road's open, the camps aren't empty:
## backpackers at the backpackers' camp, through-hikers passing, and for a
## few days after closing the crew striking camp.
func test_off_season() -> void:
	_at(GameClock.Season.SUMMER, 2)
	check(HighSierraCamps.LOOP.all(func(c: String) -> bool: return CampLife.state_for(c).ends_with(":closed")), "Summer 2: every camp's closed but has backpackers")
	_at(GameClock.Season.FALL, 12)
	check(HighSierraCamps.LOOP.all(func(c: String) -> bool: return CampLife.state_for(c).ends_with(":closing")), "Fall 12: the crews are striking camp")
	_at(GameClock.Season.FALL, 20)
	check(HighSierraCamps.LOOP.all(func(c: String) -> bool: return CampLife.state_for(c).ends_with(":closed")), "Fall 20: backpackers only")
	_at(GameClock.Season.FALL, 26)
	check(HighSierraCamps.LOOP.all(func(c: String) -> bool: return CampLife.state_for(c) == ""), "Fall 26: Tioga's shut, nobody up there")
	for date: Array in [[GameClock.Season.SUMMER, 3, "closed"], [GameClock.Season.FALL, 12, "closing"]]:
		_at(date[0], date[1])
		for camp: String in HighSierraCamps.LOOP:
			var region: Region = load("res://scenes/regions/%s.tscn" % HighSierraCamps.region_of(camp)).instantiate()
			add_child(region)
			for i in 3:
				await get_tree().physics_frame
			var grid := WalkGrid.of(region)
			var short := "%s %s" % [CampSetupCrew.short_name(camp), date[2]]
			var list := CampLife.roster(camp, date[2])
			var places := CampLife.Places.new(region, camp)
			places.off_season = true
			places.bp_windows = CampLife.bp_tent_windows(list)
			var dressing := places.dress()
			region.entities.add_child(dressing)
			var tents := dressing.get_children().filter(func(n: Node) -> bool: return n is CampLife.BpTent)
			check(tents.size() >= 2 and dressing.get_node_or_null("WashStand") == null, "%s: %d backpackers' tents, no wash stand" % [short, tents.size()])
			var dry := true
			for i in places.bp_windows.size():
				if places._on_trail(places._bp_tent(i)):
					dry = false
			check(dry, "...none pitched on the trail or in the water")
			var crew := list.filter(func(p: Dictionary) -> bool: return p.kind == "crew")
			check(crew.size() == (4 if date[2] == "closing" else 0), "...%d crew striking camp" % crew.size())
			check(list.all(func(p: Dictionary) -> bool: return p.kind != "named"), "...the named crew aren't here")
			var lines := []
			for i in list.size():
				lines.append(places.timeline(list[i], i))
			check(lines.all(func(t: Array) -> bool: return not t.is_empty()), "...everyone's day works out")
			for at: int in [7 * 60, 11 * 60 + 45, 16 * 60 + 45, 19 * 60 + 30]:
				var out := 0
				for t: Array in lines:
					if _seg(t, at).get("kind", "gone") != "gone":
						out += 1
				check(out >= 2, "...%d people about at %s" % [out, CampLife._clock(at)])
			_count(region, camp, list, lines, 19 * 60 + 30, "bp", 2, "sitting out at the backpackers' camp")
			var on_open := true
			for i in list.size():
				for seg: Dictionary in lines[i]:
					if seg.kind == "stand" and not grid.is_open(region.to_global(seg.at)):
						on_open = false
						print("   not open: %s %s at %s" % [list[i].id, seg.get("say", ""), seg.at])
			check(on_open, "...everyone stands on open ground")
			var person := CampLifePerson.make(list[0], camp)
			check(person != null and person.character.affiliation == "Backpacker" and person.line_now() != "", "...a backpacker to talk to")
			if person:
				person.free()
			region.queue_free()
			await get_tree().process_frame
	GameClock.minutes = 12 * 60
