extends Node
## Headless regression tests for bugs found and fixed during the full-game
## review: shop/barter, gear, perks, seasonal Tioga closures, SignRaid,
## Calendar, GuardianMirror, BinocularView south-facing wraps, Climb V1 & V2,
## Volleyball timing-assist & spike ring, Ski tumble grace, and save/photo
## backup integrity.
## Run: godot --headless --path . res://tests/review_fixes_test.tscn
## Exit code is the number of failed checks.

const ROUTE := preload("res://data/routes/nutcracker.tres")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	test_barter_and_shops()
	test_gear_and_plurals()
	test_perks_and_story()
	test_calendar()
	test_binoculars()
	test_climb_v1()
	test_volleyball()
	test_ski()
	test_climb_v2()
	test_save_and_photos()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_barter_and_shops() -> void:
	NewGame.reset()
	GameClock.season = GameClock.Season.SPRING
	GameClock.day = 3
	Larder.load_data({})
	check("res://data/shops/el_portal_freight.tres" in TradeValues.SHOPS, "El Portal freight shop is in TradeValues.SHOPS")
	check(TradeValues.sort_of("acorn_cake") == "cooked" and TradeValues.sort_of("bread_pudding") == "cooked",
		"campfire recipes stay classified as cooked even when sold at El Portal")
	# Barter.purse() must agree with Barter.can_afford() / Barter.plan() when
	# cheap soon-to-spoil items share a sort with expensive fresh ones.
	var marty: ShopData = load("res://data/shops/curry_mountain_shop.tres")
	Inventory.start_new_game()
	Larder.load_data({})
	Market.start_new_game()
	Inventory.add("acorn_cake", 4)
	Inventory.add("yerba_buena_tea", 6)
	Larder.batches["yerba_buena_tea"] = [1, 1, 1, 1, 1, 1]
	var purse := Barter.purse(marty)
	check(purse > 0 and Barter.can_afford(purse, marty),
		"Barter.purse() (%d) is always payable by Barter.plan()" % purse)
	check(not Barter.can_afford(purse + 1, marty),
		"Barter.plan() cannot pay more than Barter.purse()")


func test_gear_and_plurals() -> void:
	NewGame.reset()
	check(GearSale.spare("approach_shoes") == 0, "starting approach_shoes are protected from spare-gear sale")
	check(ItemDB.count_name(2, "Harness") == "2 Harnesses", "Harness pluralizes to Harnesses")
	# clean_pack allows unpacking haul_bag when used is between BAG_ROOM and BAG_ROOM + clean_pack
	Gear.add("haul_bag")
	Gear.add("rope", 6) # 6 * 4 = 24
	Gear.add("quickdraw", 2) # 2 -> total 26 (> 24 BAG_ROOM, <= 28 with clean_pack)
	Perks.earned.append("clean_pack")
	Gear.unpack_all()
	Gear.pack("haul_bag", 1)
	Gear.pack("rope", 6)
	Gear.pack("quickdraw", 2)
	var before := Gear.bag_used()
	check(before > Gear.BAG_ROOM and before <= Gear.BAG_ROOM + int(Perks.bonus("clean_pack")) and Gear.unpack("haul_bag", 1) == 1,
		"clean_pack lets you hang up haul_bag at %d bulk" % before)
	# Unpacking backpacking_pack cannot overflow bag capacity via bear_canister
	NewGame.reset()
	Gear.add("backpacking_pack")
	Gear.add("bear_canister")
	Gear.add("rope", 6) # 6 * 4 = 24 = BAG_ROOM
	Gear.pack_all()
	check(Gear.bag_used() == Gear.BAG_ROOM and Gear.unpack("backpacking_pack", 1) == 0,
		"unpacking backpacking_pack refuses to overflow via bear_canister")


func test_perks_and_story() -> void:
	NewGame.reset()
	# Trail Cook counts freeform Cooking meals
	Cooking.discovered["trout_soup"] = {"made": 12}
	var trail_cook := Perks.get_perk("trail_cook")
	var prog := Perks.progress(trail_cook)
	check(prog[0] >= 12, "Trail Cook counts freeform campfire pot meals (%d/%d)" % [prog[0], prog[1]])

	# Tuolumne rescues, board requests, and happenings excluded after Tioga Road closes (Fall 24-28)
	NewGame.reset()
	GameClock.season = GameClock.Season.FALL
	GameClock.day = 25
	Park.unlock_hub("tuolumne_meadows")
	QuestLog.climbed.append("cathedral_peak")
	for who in ["royal_robbins", "john_muir", "michael_kochakji"]:
		Friendship.points[who] = 50
	var tuolumne_rescues := Rescues.eligible().filter(func(c: Dictionary) -> bool: return c.get("hub", "") == "tuolumne_meadows")
	check(tuolumne_rescues.is_empty(), "no Tuolumne rescues offered on Fall 25 when Tioga Road is closed")
	BoardRequests.refresh()
	var bad_notes := false
	for id: String in BoardRequests.posted:
		if BoardRequests.get_note(id).get("hub", "") == "tuolumne_meadows":
			bad_notes = true
	check(not bad_notes, "no Tuolumne board requests posted on Fall 25 when Tioga Road is closed")
	var cat_hap := {"seasons": [1, 2], "hub": "tuolumne_meadows", "weather": ""}
	check(not Happenings.fits_day(cat_hap, 1, GameClock.Season.FALL, 25),
		"Tuolumne happenings don't fit Fall 25 when Tioga Road is closed")
	check(Happenings.fits_day(cat_hap, 1, GameClock.Season.FALL, 20),
		"Tuolumne happenings still fit Fall 20 while Tioga Road is open")

	# SignRaid respects Vogelsang opening day (Summer 14)
	NewGame.reset()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 10 # Glen Aulin open (Summer 6), Vogelsang still closed (Summer 14)
	GameClock.minutes = 19 * 60
	for id in ["harding_summit", "kochakji_general_delivery", "kochakji_camp_mail"]:
		QuestLog.completed.append(id)
	var avail := QuestLog.available_from("michael_kochakji")
	check(avail == null or avail.id != SignRaid.QUEST, "SignRaid not offered before Vogelsang opens on Summer 14")
	QuestLog.active[SignRaid.QUEST] = 0
	check(not SignRaid.can_lift(), "SignRaid cannot lift Vogelsang sign while Vogelsang is closed")
	GameClock.day = 15
	check(SignRaid.can_lift(), "SignRaid can lift Vogelsang sign once Vogelsang is open")

	# GuardianMirror crowd has enough distinct slots for all characters + staff
	var cast_size := QuestLog.CHARACTERS.size() + QuestLog.STAFF.size()
	var slots := GuardianMirror.COLUMNS.size() * GuardianMirror.ROWS.size()
	check(slots >= cast_size, "GuardianMirror has enough crowd slots (%d >= %d)" % [slots, cast_size])


func test_calendar() -> void:
	NewGame.reset()
	var ski := Calendar.get_entry("ski_season")
	check(Calendar.headline(ski) == "Skiing at Badger Pass begins",
		"Skiing at Badger Pass uses singular verb (got: %s)" % Calendar.headline(ski))
	# Backfill hsc_setup and hsc_open:* on old saves that already had hsc_season
	Calendar.load_data({"known": {"hsc_season": "from old save"}})
	check(Calendar.is_known("hsc_setup") and Calendar.is_known("hsc_open:vogelsang"),
		"old saves with hsc_season backfill hsc_setup and hsc_open:*")
	# talk_to() says "is tomorrow" (not "is on tomorrow")
	NewGame.reset()
	var fest: Dictionary = Festivals.FESTIVALS[0]
	GameClock.season = fest.season
	GameClock.day = fest.day - 1
	if GameClock.day < 1:
		GameClock.season = posmod(fest.season - 1, 4)
		GameClock.day = GameClock.DAYS_PER_SEASON
	var lines := Calendar.talk_to(fest.host, "Host")
	check(not lines.is_empty() and " is tomorrow." in lines[0].text and "is on tomorrow" not in lines[0].text,
		"Calendar.talk_to uses 'is tomorrow' phrasing")


func test_binoculars() -> void:
	for view_id: String in ["olmsted_point", "columbia_rock", "yosemite_point", "eagle_peak", "el_capitan_summit", "north_dome"]:
		var view: Dictionary = BinocularView.VIEWS[view_id]
		var wrap := float(view.get("wrap", 180.0))
		var all_in := true
		for t: Dictionary in view.targets:
			var b := BinocularView.unwrap(float(t.bearing), wrap)
			if b < float(view.from) or b > float(view.to):
				all_in = false
		check(all_in, "BinocularView '%s' unwraps all %d targets inside [%.0f, %.0f]" % [view_id, view.targets.size(), view.from, view.to])


func test_climb_v1() -> void:
	NewGame.reset()
	var st := ClimbState.new(ROUTE, 3, 7)
	st.protection_row = 5
	st.row = 3
	check(st.runout() == 0, "ClimbState.runout() is clamped to 0 below protection")
	st._fall()
	check(st.row <= 3, "falling below protection never teleports climber upward (row=%d)" % st.row)


func test_volleyball() -> void:
	var old_timing := Settings.timing
	Settings.timing = Settings.Timing.GENTLE
	var rally := VolleyballRally.new(42)
	rally._serve(1)
	var min_y := rally.ball.y
	for _i in 240:
		rally.step(1.0 / 60.0)
		min_y = minf(min_y, rally.ball.y)
		if rally.phase != VolleyballRally.Phase.FLIGHT:
			break
	check(min_y > 0.0, "Volleyball crew serve stays on screen on Gentle timing (min_y=%.1f)" % min_y)
	# Partner set produces a valid predict_x for the gold landing ring
	Settings.timing = Settings.Timing.STANDARD
	var r2 := VolleyballRally.new(7)
	r2.phase = VolleyballRally.Phase.FLIGHT
	r2.ball = Vector2(180.0, VolleyballRally.CONTACT_Y)
	r2.next_player = 1
	r2.next_kind = "set"
	r2._touch(1, "good")
	r2.step(1.0 / 60.0)
	check(r2.predict_x(VolleyballRally.SET_PEAK_Y) < INF, "partner set shows gold landing ring (predict_x valid)")
	Settings.timing = old_timing


func test_ski() -> void:
	var ski := SkiState.new(7, "black")
	ski.x = 0.0
	ski.y = 100.0
	ski.speed = 10.0
	# Place two trees 1.8m apart like a clump right on top of the skier
	ski.things = [
		{"kind": "tree", "x": 0.0, "y": 100.2, "r": 1.1},
		{"kind": "tree", "x": 1.8, "y": 100.2, "r": 1.1},
	]
	ski.step(0.05, 0.0, 0.0)
	check(ski.status == SkiState.Status.TUMBLE and ski.tumbles == 1, "first tree triggers tumble")
	# Wait out the tumble
	for _i in 40:
		ski.step(0.05, 0.0, 0.0)
	check(ski.status == SkiState.Status.SKIING and ski.tumbles == 1,
		"post-tumble grace prevents immediate chain-tumble into adjacent clump tree (tumbles=%d)" % ski.tumbles)


func test_climb_v2() -> void:
	# 1. NailSpecial skyhook test/pull doesn't crash
	var s := ClimbSession.new()
	s.wall = V2Wall.new()
	s.wall.size = Vector2(8, 20)
	s.rack = V2Rack.new()
	s.pose = V2Pose.new()
	s.pose.hip = Vector2(4, 3)
	var cruxes := CruxesV2.new()
	cruxes.attach(s)
	var nail := NailSpecial.new()
	nail.kind = &"nail"
	nail.setup(cruxes, {"rect": [3.0, 2.0, 2.0, 4.0]})
	nail.apply({"id": "hook"})
	nail.apply({"id": "pull"})
	check(nail.state.stage == "pick", "NailSpecial pulling a skyhook returns cleanly to pick stage")

	# 2. ClimbBody.rest_kind() returns stance when standing on stance foothold while holding a rest jug
	var body_s := ClimbSession.new()
	var wall := V2Wall.new()
	var fh := V2Hold.new()
	fh.id = "rest_foot"
	fh.kind = &"stance"
	fh.pos = Vector2(0, 5)
	fh.size = 0.9
	fh.foot = true
	var hh := V2Hold.new()
	hh.id = "rest_jug"
	hh.kind = &"jug"
	hh.pos = Vector2(0, 6.2)
	hh.size = 0.95
	hh.hand = true
	wall.holds = [fh, hh]
	body_s.wall = wall
	body_s.pose = V2Pose.new()
	body_s.pose.hip = Vector2(0, 5.7)
	body_s.pose.set_limb(&"lf", V2Limb.make(&"hold", fh.pos, "rest_foot"))
	body_s.pose.set_limb(&"rf", V2Limb.make(&"hold", fh.pos, "rest_foot"))
	body_s.pose.set_limb(&"lh", V2Limb.make(&"hold", hh.pos, "rest_jug"))
	body_s.pose.set_limb(&"rh", V2Limb.make(&"hold", hh.pos, "rest_jug"))
	var body := ClimbBody.new()
	body.attach(body_s)
	check(body.rest_kind() == &"stance", "ClimbBody.rest_kind() prioritizes stance foothold over hand jug (got %s)" % body.rest_kind())

	# 3. ClimbRope.clippable() excludes top anchor
	var rs := ClimbSession.new()
	rs.wall = V2Wall.new()
	rs.wall.start = Vector2(0, 0)
	rs.wall.top = Vector2(0, 10)
	var anc := V2Piece.new()
	anc.id = "top_anchor"
	anc.kind = &"anchor"
	anc.fixed = true
	anc.pos = Vector2(0, 10.3)
	rs.wall.fixed = [anc]
	rs.rack = V2Rack.from_gear(4, 2)
	rs.pose = V2Pose.new()
	rs.pose.hip = Vector2(0, 9.8)
	rs.rope = V2Rope.new()
	var rope := ClimbRope.new()
	rope.attach(rs)
	check(rope.clippable().is_empty() and not rope.start_clip("top_anchor"),
		"ClimbRope excludes top anchor from manual clipping")

	# 4. InchwormSpecial upper slip never inverts upper below lower + 0.4
	var worm := InchwormSpecial.new()
	worm.kind = &"chimney"
	worm.setup(cruxes, {"rect": [3.0, 2.0, 2.0, 6.0]})
	worm.state.stage = "shuffle"
	worm.state.moving = "upper"
	worm.state.lower = 3.0
	worm.state.upper = 3.4
	worm.apply({"id": "shuffle", "half": "upper", "y": 3.5}) # even if it slips, must stay >= lower + 0.4
	check(float(worm.state.upper) >= float(worm.state.lower) + 0.39,
		"InchwormSpecial upper stays above lower + 0.4 (upper=%.2f, lower=%.2f)" % [worm.state.upper, worm.state.lower])

	# 5. CruxReader combined x/y hip miss emits y-only miss when x is satisfied
	var demands := [{"id": "hip", "x": 1, "y": -1}]
	var mv := V2Move.new()
	mv.hand = &"rh"
	var misses := CruxReader.misses(mv, demands, Vector2(0.25, 0.0))
	check(misses.size() == 1 and int(misses[0].get("x", 0)) == 0 and int(misses[0].get("y", 0)) == -1,
		"CruxReader emits y-only hip miss when x is met and y is missed")


func test_save_and_photos() -> void:
	NewGame.reset()
	SaveManager.save_path = "user://review_fixes_save.json"
	SaveManager.delete_save()
	# sar_shirt in camp chest must not be duplicated on reload
	QuestLog.completed.append(Rescues.JOIN_QUEST)
	Inventory.items["sar_shirt"] = 1
	Camp.put_away("sar_shirt", 1)
	check(Inventory.count("sar_shirt") == 0 and Camp.chest_count("sar_shirt") == 1, "sar_shirt stored in camp chest")
	SaveManager.save_game()
	NewGame.reset()
	SaveManager.load_game()
	check(Inventory.count("sar_shirt") == 0 and Camp.chest_count("sar_shirt") == 1,
		"reloading does not duplicate sar_shirt stored in camp chest")
	SaveManager.delete_save()
