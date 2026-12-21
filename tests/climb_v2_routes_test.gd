extends Node
## Headless test that the new climbing (v2) can be played to the top of every
## roped route on what the game really gives you: the route's required gear
## (cams in the sizes the game hands out), the partner's loan, and the food
## the route card says to bring. A careful bot (ClimbV2ReaderBot) leads each
## one with every real system and no assists. Also checks the rules that made that possible:
##   - the partner lends a size the route's cracks take that you don't own;
##   - a piece that rips in a fall is back on the harness at once;
##   - a fall never leaves you hanging with no hold in reach;
##   - the big wall takes its nights, with a meal for each.
## The long routes run in climb_v2_big_routes_test (same script, its own list).
## Run: godot --headless --path . res://tests/climb_v2_routes_test.tscn

## The routes this scene plays ([] = every roped route not in LONG).
@export var only: PackedStringArray = []
## Whether to run the rule checks (once, in the short scene).
@export var rules := true

## Routes long enough to need their own scene.
const LONG := ["astroman", "steck_salathe", "the_nose", "royal_arches"]
## A route passes if the bot tops out on one of this many tries.
const TRIES := 3

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	var saved_fear := Settings.runout_fear
	Settings.runout_fear = Settings.RunoutFear.FULL
	if rules:
		test_partner_loan()
		test_ripped_gear_comes_back()
		test_never_left_in_space()
		test_mantel_cannot_be_skipped()
		test_late_start()
	test_routes()
	Settings.runout_fear = saved_fear
	Gear.start_new_game()
	Inventory.start_new_game()
	ClimbSystems.pins.clear()
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


func _route_ids() -> Array[String]:
	var ids: Array[String] = []
	for file in DirAccess.get_files_at("res://data/routes"):
		var id := file.trim_suffix(".remap").trim_suffix(".tres")
		if ids.has(id) or not file.contains(".tres"):
			continue
		var route := load("res://data/routes/%s.tres" % id) as RouteData
		if route == null or route.boulder or not WallPlan.has_file(id):
			continue
		if only.is_empty() and id in LONG:
			continue
		if not only.is_empty() and not only.has(id):
			continue
		ids.append(id)
	ids.sort()
	return ids


func test_routes() -> void:
	var ids := _route_ids()
	check(not ids.is_empty(), "there are routes to lead (%d)" % ids.size())
	for id in ids:
		var route := load("res://data/routes/%s.tres" % id) as RouteData
		var said := ""
		var ok := false
		for seed in TRIES:
			ClimbV2LeaderBot.kit_up(route)
			var director := ClimbDirector.new()
			director.setup(route, seed + 1, ClimbV2LeaderBot.day_for(route))
			director.start()
			var bot := ClimbV2ReaderBot.new(director)
			ok = bot.run(2500)
			var r := director.session.result
			said = "try %d: %d of %d pitches, %d falls, %d placed, %dh%02d, %s" % [seed + 1, r.pitches_done, director.pitch_count(), r.falls,
				r.placements.size(), director.session.minutes / 60, director.session.minutes % 60, r.reason if director.done else "ran out of steps"]
			if ok:
				if route.nights > 0:
					check(r.nights.size() == route.nights, "%s: %d night(s) on the wall (%d)" % [id, route.nights, r.nights.size()])
				break
		check(ok, "%s can be led to the top on the game's own kit and food (%s)" % [id, said])


func test_partner_loan() -> void:
	var route := load("res://data/routes/glacier_point_apron.tres") as RouteData
	ClimbV2LeaderBot.kit_up(route)
	var mine := V2Rack.from_gear()
	var need := PartnerRack.widths(route)
	var gaps := 0
	for w in need:
		if not TradGear.rack_fits(mine, w):
			gaps += 1
	check(gaps > 0, "the Apron's cracks take sizes the two starting cams don't fit (%d spots)" % gaps)
	var director := ClimbDirector.new()
	director.setup(route, 1, ClimbV2LeaderBot.day_for(route))
	check(not director.lent.is_empty() and director.lent.size() <= PartnerRack.MAX_LOAN, "the partner lends a few pieces for them (%s)" % PartnerRack.words(director.lent))
	var left := 0
	for w in need:
		if not TradGear.rack_fits(director.session.rack, w):
			left += 1
	check(left < gaps, "with the loan fewer cracks are beyond your rack (%d -> %d)" % [gaps, left])
	var own := ClimbDirector.new()
	own.setup(route, 1, ClimbV2LeaderBot.day_for(route), V2Rack.from_gear())
	check(own.lent.is_empty(), "a rack handed to the climb (tests) gets no loan")
	check(PartnerRack.pick(director.session.rack, need, PartnerRack._catalog()).size() <= director.lent.size(), "a rack that already covers the route is lent nothing more")


func test_ripped_gear_comes_back() -> void:
	var route := load("res://data/routes/nutcracker.tres") as RouteData
	ClimbV2LeaderBot.kit_up(route)
	var director := ClimbDirector.new()
	director.setup(route, 1, ClimbV2LeaderBot.day_for(route))
	director.start()
	var s := director.session
	var falls := s.sys.falls
	var p := V2Piece.new()
	p.id = "test_cam"
	p.kind = &"cam"
	p.gear_id = "cam_1"
	p.pos = Vector2(3.0, 4.0)
	s.pieces[p.id] = p
	var before := s.rack.count("cam_1")
	falls._slides_down(p)
	check(s.rack.count("cam_1") == before + 1 and p.tags.has("back_on_rack"), "a cam that rips is back on the harness at once")
	falls._slides_down(p)
	check(s.rack.count("cam_1") == before + 1, "and only once")
	p.popped = true
	falls.clean_pitch()
	check(s.rack.count("cam_1") == before + 1, "the partner doesn't hand it back a second time at the belay")


func test_never_left_in_space() -> void:
	var route := load("res://data/routes/the_nose.tres") as RouteData
	ClimbV2LeaderBot.kit_up(route)
	var director := ClimbDirector.new()
	director.setup(route, 1, ClimbV2LeaderBot.day_for(route))
	director.start()
	var s := director.session
	# Hang well off to the side of everything, as after a fall past a roof.
	director.hang_at(Vector2(s.wall.start.x + 40.0, s.wall.top.y * 0.5))
	check(s.sys.body.reachable(&"lh").is_empty() and s.sys.body.reachable(&"rh").is_empty(), "out in space nothing is in reach")
	director._back_to_rock()
	check(not s.sys.body.reachable(&"lh").is_empty() or not s.sys.body.reachable(&"rh").is_empty(), "the partner lowers you to rock you can climb")


func test_mantel_cannot_be_skipped() -> void:
	var route := load("res://data/routes/midnight_lightning.tres") as RouteData
	var wall := RouteWall.build(route, 0)
	var kept: Array[V2Hold] = []
	for h in wall.holds:
		if not h.id.begins_with("mantel_") or h.id == "mantel_exit":
			kept.append(h)
	wall.holds = kept
	check(not WallCheck.search(wall, Callable(), false).has("path"), "there is no way up Midnight Lightning that skips the mantel")


## The late-start rule runs on the new climbing's clock, not the old one's.
func test_late_start() -> void:
	var saved: Variant = ClimbV2.force
	ClimbV2.force = true
	var route := load("res://data/routes/nutcracker.tres") as RouteData
	var takes := WallPlan.estimate_minutes(route)
	var bedtime := GameClock.PASS_OUT_HOUR * 60
	check(takes > 4 * 60 and takes < 8 * 60, "the Nutcracker is budgeted a few hours (%d min)" % takes)
	check(ClimbState.starts_too_late(route, bedtime - takes + 30) and not ClimbState.starts_too_late(route, bedtime - takes - 30), "a start that would still be on the wall at 2 AM is refused")
	ClimbV2.force = saved
