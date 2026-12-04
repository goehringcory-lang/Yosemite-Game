extends Node
## Headless test of the High Sierra Camps' staggered openings and the setup
## crew (CampSetupCrew, CampSetupSite, CampSetupHand): each camp is put up
## in turn after the Tioga Road opens and opens on its own day; while it's
## being set up the brown-shirted crew is there at work by day, at a cookout
## after work and asleep at night; the foreman says when it opens and where
## they go next; the tent cabins say it isn't open yet; the camp's own crew
## and the guided group wait for it; and every camp has room for them.
## Run: godot --headless --path . res://tests/camp_setup_test.tscn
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
	test_words()
	test_travelers()
	await test_sites()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _at(season: int, day: int, hour := 12) -> void:
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = hour * 60


func test_states() -> void:
	_at(GameClock.Season.SUMMER, 2)
	check(CampSetupCrew.state_for("glen_aulin") == "", "Summer 2: the crew's not out yet")
	_at(GameClock.Season.SUMMER, 4, 10)
	check(CampSetupCrew.state_for("glen_aulin") == "glen_aulin:1:work", "Summer 4, mid-morning: at work on Glen Aulin, its first day")
	check(CampSetupCrew.state_for("may_lake") == "", "...and nowhere else")
	_at(GameClock.Season.SUMMER, 5, 19)
	check(CampSetupCrew.state_for("glen_aulin") == "glen_aulin:2:party", "Summer 5, evening: the cookout")
	_at(GameClock.Season.SUMMER, 5, 2)
	check(CampSetupCrew.state_for("glen_aulin") == "glen_aulin:2:night", "...and at 2 AM they're asleep")
	_at(GameClock.Season.SUMMER, 6, 10)
	check(CampSetupCrew.state_for("glen_aulin") == "" and HighSierraCamps.is_open("glen_aulin"), "Summer 6: Glen Aulin's open and the crew's moved on")
	check(CampSetupCrew.state_for("may_lake") == "may_lake:1:work", "...to May Lake")
	_at(GameClock.Season.SUMMER, 13, 10)
	check(CampSetupCrew.state_for("vogelsang") == "vogelsang:2:work" and not HighSierraCamps.is_open("vogelsang"), "Summer 13: Vogelsang last")
	_at(GameClock.Season.WINTER, 5, 10)
	check(HighSierraCamps.all().all(func(c: String) -> bool: return CampSetupCrew.state_for(c) == ""), "no crew in winter")


func test_words() -> void:
	_at(GameClock.Season.SUMMER, 4)
	var lines := CampSetupCrew.foreman_lines("glen_aulin")
	check(lines.size() == 2 and lines[0].contains("Glen Aulin") and lines[0].contains("Summer 6") and lines[1].contains("May Lake") and lines[1].contains("Summer 8"),
		"the foreman says Glen Aulin opens Summer 6, then they're off to May Lake: %s" % " / ".join(lines))
	check(CampSetupCrew.foreman_lines("vogelsang")[1].contains("last of the five"), "...and at Vogelsang that it's the last")
	check(CampSetupCrew.tent_text("sunrise").contains("Summer 10"), "a tent cabin being set up says when the camp opens")
	var bed: HscBed = (load("res://scenes/objects/hsc_bed.tscn") as PackedScene).instantiate()
	bed.camp_id = "glen_aulin"
	_at(GameClock.Season.SUMMER, 4)
	check(bed.get_prompt() == "Look at the tent cabin", "no bed while the crew's putting the camp up")
	_at(GameClock.Season.SUMMER, 6)
	check(bed.get_prompt().begins_with("Sleep:"), "...and a bed from its opening day")
	bed.free()
	for i in CampSetupCrew.HANDS.size():
		check(CampSetupCrew.HANDS[i].look.top == CampSetupCrew.BROWN, "%s wears the brown shirt" % CampSetupCrew.HANDS[i].name)
	var data := CampSetupSite.character_for(1, "may_lake", "party")
	check(data.visitor and data.sprite_sheet != null and data.sprite_sheet.get_width() > 0 and not data.idle_lines.is_empty()
		and not Array(data.idle_lines).any(func(l: String) -> bool: return l.contains("{")), "a hand has a sheet drawn from his look, and lines with the camp filled in")


func test_travelers() -> void:
	var plans := Travelers.plans()
	if plans.has("hsc_vogelsang_manager"):
		var plan: Dictionary = plans.hsc_vogelsang_manager
		check(plan.camps_open == "vogelsang", "a camp's own crew keeps to their camp's season")
		check(not Travelers.travels_on(plan, GameClock.Season.SUMMER, false, 8) and Travelers.travels_on(plan, GameClock.Season.SUMMER, false, 14),
			"...so Vogelsang's manager isn't there Summer 8, and is from Summer 14")
	if plans.has(GuidedHikes.LEADER):
		check(not Travelers.travels_on(plans[GuidedHikes.LEADER], GameClock.Season.SUMMER, false, 10)
			and Travelers.travels_on(plans[GuidedHikes.LEADER], GameClock.Season.SUMMER, false, 14), "the ranger's loop hike waits till every camp's open")


func test_sites() -> void:
	for camp: String in HighSierraCamps.LOOP:
		var region: Region = load("res://scenes/regions/%s.tscn" % HighSierraCamps.region_of(camp)).instantiate()
		add_child(region)
		for i in 3:
			await get_tree().physics_frame
		var at := CampFestivalField.spot(region, camp, CampSetupCrew.SPOT_KEY)
		check(at != Vector2.INF and CampFestivalField._room(WalkGrid.of(region), at, CampFestivalField.FOOTPRINTS[CampSetupCrew.SPOT_KEY]),
			"the setup crew has room at %s" % CampSetupCrew.short_name(camp))
		if camp == "glen_aulin" or camp == "vogelsang":
			var site := CampSetupSite.new()
			region.entities.add_child(site)
			site.setup(region, region.to_local(at), "%s:1:work" % camp)
			await get_tree().process_frame
			check(site.hands.size() == CampSetupCrew.HANDS.size() and site.get_node_or_null("TentFrame0") != null and site.get_node_or_null("Canvas2") != null,
				"%s, first day: frames bare, canvas rolled, the crew at it" % CampSetupCrew.short_name(camp))
			check(site.hands[0].say_instead.size() == 2 and site.hands[0].pose == "clipboard" and site.hands[1].pose == "hammer", "...the foreman with his clipboard, the others working")
			site.free()
			var party := CampSetupSite.new()
			region.entities.add_child(party)
			party.setup(region, region.to_local(at), "%s:2:party" % camp)
			check(party.get_node_or_null("Lantern") != null and party.hands.any(func(h: CampSetupHand) -> bool: return h.pose == "play"), "...after work, a lantern and a guitar")
			party.free()
			var night := CampSetupSite.new()
			region.entities.add_child(night)
			night.setup(region, region.to_local(at), "%s:2:night" % camp)
			check(night.hands.is_empty() and night.get_node_or_null("Crates") != null, "...and at night just the half-built camp")
			night.free()
		region.queue_free()
		await get_tree().process_frame
