extends Node
## The Merced as the rental rafts find it (scripts/raft): the chart runs from
## the launch to Sentinel Beach over water, what stands in it leaves room to go
## by, the gage falls through the summer and says when rafts may go, a steered
## raft gets all the way down at any level, and everybody has something to say
## about everything. The trip itself is played in raft_trip_test.
## Run: godot --headless --path . res://tests/river_test.tscn
## Exit code is the number of failed checks.

const DT := 1.0 / 60.0
## The longest line that fits the talk without running on (docs/WRITING.md).
const LONGEST := 180

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	GameClock.paused = true
	Weather.shape_off = true
	test_chart()
	test_snags()
	test_places()
	test_summer()
	test_hours()
	test_floats()
	test_talk()
	test_people()
	test_card()
	test_view()
	River.pinned_gage = -1.0
	Weather.shape_off = false
	Weather._today_key = ""
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _on(day: int, hour := 12.0) -> void:
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = day
	GameClock.minutes = roundi(hour * 60.0)


func test_chart() -> void:
	River.pinned_gage = 4.4
	check(RiverChart.to_bank(Rafting.LAUNCH) > -RaftBody.HULL_R, "rafts are launched at the water's edge")
	var narrow := 999.0
	var back := 0
	var x := Rafting.LAUNCH.x
	while x > RaftLanding.RAFT_AT.x:
		var p := Vector2(x, River.lane(x))
		narrow = minf(narrow, RiverChart.to_bank(p))
		if RiverChart.current(p).x >= 0.0:
			back += 1
		x -= 20.0
	check(narrow > RaftBody.SQUEEZED, "the channel's water all the way down (%.0f px to the bank at the narrowest)" % narrow)
	check(back == 0, "and it runs downstream the whole way (%d places it doesn't)" % back)
	check(RiverChart.sand(RiverLife.shore(RaftLanding.RAFT_AT.x, true, 0.0)) > 0.5, "Sentinel Beach is sand where the rafts come in")


## A tree that stands over the raft goes faint and comes back, wherever it's kept
## in its area, and a crowd of things laid out on the way is measured bit by bit.
func test_view() -> void:
	var view := RaftView.new()
	var area := Region.new()
	area.entities = Node2D.new()
	add_child(area.entities)
	var wild := Node2D.new()
	area.entities.add_child(wild)
	var thing := func(to: Node2D, at: Vector2, tall: float) -> Node2D:
		var node := StaticBody2D.new()
		node.position = at
		var picture := Sprite2D.new()
		picture.name = "Sprite"
		picture.texture = PlaceholderTexture2D.new()
		(picture.texture as PlaceholderTexture2D).size = Vector2(80, tall)
		picture.position = Vector2(0, -tall / 2.0)
		node.add_child(picture)
		to.add_child(node)
		return node
	var by: Node2D = thing.call(area.entities, Vector2(0, 60), 140.0)
	var behind: Node2D = thing.call(area.entities, Vector2(0, -20), 140.0)
	var low: Node2D = thing.call(area.entities, Vector2(10, 40), 50.0)
	var pine: Node2D = thing.call(wild, Vector2(20, 70), 140.0)
	var look := func(at: Vector2, ticks: int) -> void:
		for i in ticks:
			view.tick(DT, [area] as Array[Region], [RaftView.hull(at)] as Array[Rect2])
	look.call(Vector2.ZERO, 30)
	check(is_equal_approx(by.modulate.a, RaftView.FAINT) and is_equal_approx(pine.modulate.a, RaftView.FAINT), "trees that stand over the raft go faint")
	check(behind.modulate.a == 1.0 and low.modulate.a == 1.0, "and what's behind it or lower stays as it is")
	look.call(Vector2(-400, 0), 30)
	check(by.modulate.a == 1.0 and pine.modulate.a == 1.0, "and they come back once you're by")
	for i in RaftView.MEASURE * 3:
		thing.call(wild, Vector2(900 + i, 0), 30.0)
	var late: Node2D = thing.call(area.entities, Vector2(-400, 60), 140.0)
	var known := view._seen.size()
	look.call(Vector2(-400, 0), 1)
	check(view._seen.size() - known <= RaftView.MEASURE, "an area just laid out isn't measured all in one frame")
	look.call(Vector2(-400, 0), 60)
	check(is_equal_approx(late.modulate.a, RaftView.FAINT), "but its trees are found before you're under them")
	view.clear()
	check(late.modulate.a == 1.0, "and they stand as they did when you get out")
	area.entities.queue_free()
	area.free()


## Rocks, logs and piers stand in the water, clear of the launch, and at any
## level there's a way by them wide enough for a raft.
func test_snags() -> void:
	var dry: Array[String] = []
	for snag in River.all_snags():
		if maxf(RiverChart.to_bank(snag.at), RiverChart.to_bank(snag.to)) < -snag.r:
			dry.append("%s %s" % [snag.id, snag.at])
	check(dry.is_empty(), "everything in the river is in the river %s" % str(dry))
	var put := 0
	for id: String in ValleyAtlas.ids():
		put += River.snags_in(id).size()
	check(put == River.all_snags().size(), "and each stands in one area of the Valley (%d of %d)" % [put, River.all_snags().size()])
	check(River.all_snags().all(func(snag: River.Snag) -> bool: return snag.nearest(Rafting.LAUNCH).distance_to(Rafting.LAUNCH) > snag.r + 60.0),
		"nothing stands at the launch")
	River.pinned_gage = 6.6
	var few := River.snags().size()
	River.pinned_gage = 1.9
	check(River.snags().size() > few, "gravel bars come up as the river drops (%d, then %d things in it)" % [few, River.snags().size()])


func test_places() -> void:
	for beach: Dictionary in River.beaches():
		var middle := (float(beach.x[0]) + float(beach.x[1])) * 0.5
		var most := 0.0
		var found := {}
		for k in 9:
			var shore := RiverLife.shore(lerpf(beach.x[0], beach.x[1], (k + 0.5) / 9.0), beach.south, 4.0)
			most = maxf(most, RiverChart.sand(shore))
			if found.is_empty():
				found = River.beach_at(shore)
		check(most > 0.6 and not found.is_empty(), "%s is sand, on the %s bank (%d)" % [beach.name, "south" if beach.south else "north", middle])
	for bridge: Dictionary in River.bridges():
		var deck := Rect2(bridge.deck[0], bridge.deck[1], bridge.deck[2], bridge.deck[3])
		var x := deck.get_center().x
		check(deck.has_point(Vector2(x, River.lane(x))), "%s goes over the channel" % bridge.name)
	for sight: Dictionary in River.sights():
		check(RaftSights.VIEWS.has(sight.id) and VistaPicture.has_view(RaftSights.VIEWS[sight.id].painted.view), "%s has a view to look up at" % sight.name)
		check(RiverCard.SPOTS.has(sight.id), "and a place on the River Card")


## The gage falls all summer: too high to go in the first days of June, a slow
## river at the end of August.
func test_summer() -> void:
	River.pinned_gage = -1.0
	var gages: Array[float] = []
	var paces: Array[float] = []
	for day in range(1, GameClock.DAYS_PER_SEASON + 1):
		_on(day)
		gages.append(River.gage())
		paces.append(River.pace())
	check(range(1, gages.size()).all(func(i: int) -> bool: return gages[i] <= gages[i - 1]), "the river drops all summer (%.1f to %.1f feet)" % [gages[0], gages[-1]])
	check(gages[0] >= River.TOO_HIGH and gages[4] < River.TOO_HIGH, "it's too high as summer starts, and rafts are going within the week")
	var days := River.open_days()
	check(gages[days[0][1] - 2] >= River.TOO_HIGH and gages[days[0][1] - 1] < River.TOO_HIGH, "the first day out is the first the river's low enough: Summer %d" % days[0][1])
	var season := Calendar.get_entry("raft_season")
	check(season.from == days[0] and season.to == days[1] and Calendar.when_short(season) == "Summer %d to 28" % days[0][1], "the calendar has the same days: %s, %s" % [Calendar.when_short(season), season.hours])
	check(Calendar.headline(season) == "Rafting the Merced begins", "...and says so in English: %s" % Calendar.headline(season))
	check(paces[0] > paces[-1] * 1.7, "it runs quick in June and lazy in August (%.0f to %.0f px a second)" % [paces[0], paces[-1]])


func test_hours() -> void:
	Weather.park_today()
	var fair := {"snow": 0.0, "rain": 0.0, "clouds": 0.2}
	_on(12, 9.9)
	Weather.park_today()
	Weather._today = fair
	check(River.closed_reason() == "early", "nobody goes before ten")
	_on(12, 10.0)
	check(River.closed_reason() == "", "rafts go from ten")
	_on(12, 14.9)
	check(River.closed_reason() == "", "until three")
	_on(12, 15.0)
	check(River.closed_reason() == "late", "and then it's too late to be back for the shuttle")
	check(RaftLanding.shuttle_running(), "which is still running at three")
	_on(12, 18.0)
	check(not RaftLanding.shuttle_running(), "and quits at six")
	_on(12, 12.0)
	Weather._today = {"snow": 0.0, "rain": 0.9, "clouds": 1.0}
	check(River.closed_reason() == "storm", "nobody goes out in a storm")
	_on(1, 12.0)
	Weather.park_today()
	Weather._today = fair
	check(River.closed_reason() == "high", "nor with the gage at seven feet or over")
	GameClock.season = GameClock.Season.FALL
	check(River.closed_reason() == "season", "nor out of season")


## Rafts kept to the channel by whoever's at the paddles get down at any level,
## quicker in high water, and never hang up for good.
func test_floats() -> void:
	var took := {}
	for level: float in [6.6, 4.0, 1.9]:
		River.pinned_gage = level
		took[level] = _float_down()
		check(took[level] > 0.0, "a steered raft gets down at %.1f feet (%.0f seconds)" % [level, took[level]])
	check(took[6.6] < took[4.0] and took[4.0] < took[1.9], "sooner in high water than low")
	check(took[6.6] > 60.0 and took[1.9] < 200.0, "it's a ride, not a race and not a wait")


## Seconds from the launch to the landing, or -1 if it hangs up.
func _float_down() -> float:
	var raft := RaftBody.new()
	raft.at = Vector2(6200, River.lane(6200))
	raft.heading = PI
	var t := 0.0
	var held := 0.0
	while raft.at.distance_to(RaftLanding.RAFT_AT) > RaftLanding.REACH:
		raft.tick(DT, raft.helm(), false)
		t += DT
		held = held + DT if raft.velocity.length() < 5.0 else 0.0
		if held > 1.5 and raft.on_bar:
			raft.shove_off() # what Use does there
			held = 0.0
		if held > 8.0 or t > 400.0 or raft.at.x < RaftLanding.RAFT_AT.x - 200.0:
			print("      stopped at %s after %.0f s" % [raft.at.round(), t])
			return -1.0
	return t


func test_talk() -> void:
	var kinds := ["set_off", "rock", "log", "pier", "bar", "bank", "raft", "quiet", "beach", "back_in", "swim", "far", "storm", "gave", "splash"]
	var saw := ["trout", "hat", "common_merganser", "great_blue_heron", "belted_kingfisher"]
	var missing: Array[String] = []
	for who: String in Rafting.MATES:
		for kind: String in kinds:
			if RiverTalk.lines(who, kind).is_empty():
				missing.append("%s %s" % [who, kind])
		for place: Dictionary in River.places():
			if RiverTalk.place(who, place.id) == "":
				missing.append("%s at %s" % [who, place.id])
		for id: String in saw:
			if RiverTalk.saw(who, id) == "":
				missing.append("%s sees %s" % [who, id])
		for bumps: int in [0, 1, RiverTalk.SOAKED]:
			if RiverTalk.landing(who, {"bumps": bumps}, 2).size() != 2:
				missing.append("%s after %d bumps" % [who, bumps])
		for id: String in RaftSights.VIEWS:
			if not RaftSights.VIEWS[id].words.has(who):
				missing.append("%s looking at %s" % [who, id])
	for crew: String in RiverCompany.CREWS:
		for kind: String in ["near", "splash", "hat", "bump"]:
			if RiverTalk.raft(crew, kind) == "":
				missing.append("%s %s" % [crew, kind])
		check(ResourceLoader.exists(Rafting.CREW_DIR % (crew + "_left")) and ResourceLoader.exists(Rafting.CREW_DIR % (crew + "_right")), "the %s crew is drawn" % crew)
	for id: String in RiverGlint.IDS:
		for kind: String in ["got", "rory"]:
			if RiverTalk.lost(id, kind) == "":
				missing.append("%s %s" % [id, kind])
	for kind: String in ["rope", "first", "again", "paid"]:
		if RiverTalk.rory(kind) == "":
			missing.append("rory %s" % kind)
	check(missing.is_empty(), "everyone has a word about everything %s" % str(missing))
	var long: Array[String] = []
	var dashed: Array[String] = []
	for text in _strings(RiverTalk._load(), []):
		if text.length() > LONGEST:
			long.append(text)
		if "\u2014" in text or "\u2013" in text or "--" in text:
			dashed.append(text)
	check(long.is_empty(), "no line runs past %d characters %s" % [LONGEST, str(long)])
	check(dashed.is_empty(), "and none has a dash in it %s" % str(dashed))


func _strings(from: Variant, out: Array) -> Array:
	if from is String:
		out.append(from)
	elif from is Array:
		for one: Variant in from:
			_strings(one, out)
	elif from is Dictionary:
		for key: String in from:
			if key != "_about":
				_strings(from[key], out)
	return out


func test_people() -> void:
	for who: String in Rafting.MATES:
		var path := "res://data/characters/%s.tres" % Rafting.MATES[who].who
		var person: CharacterData = load(path) if ResourceLoader.exists(path) else null
		check(person != null and person.id == who and person.display_name == Rafting.MATES[who].name, "%s is who they say they are" % who)
		check(ResourceLoader.exists(Rafting.CREW_DIR % who), "%s can sit in a raft" % who)
	for hand: CharacterData in [RaftStand.WADE, RaftLanding.RORY]:
		check(hand.display_name in [RaftStand.NAME, RaftLanding.NAME] and Portraits.for_speaker(hand.display_name) != null, "%s has a face to talk with" % hand.display_name)


func test_card() -> void:
	Rafting.start_new_game()
	check(RiverCard.SPOTS.size() == 12 and not RiverCard.full(), "a new River Card has twelve things to do")
	var sheet := RiverCard.PICTURES.get_size()
	check(sheet.x >= RiverCard.PICTURE.x * 6 and sheet.y >= RiverCard.PICTURE.y * 2, "and a picture of each")
	check(Rafting.stamp("trout") and not Rafting.stamp("trout"), "each is punched once")
	check(not Rafting.stamp("nothing"), "and only what's on it")
	check(Rafting.fresh_holes() == ["trout"] and Rafting.fresh_holes().is_empty(), "a new hole is shown being punched the first time you look")
	for id: String in RiverCard.SPOTS:
		Rafting.stamp(id)
	check(RiverCard.full(), "doing all twelve fills it")
	check(ItemDB.get_item(Rafting.CAP) != null and ItemDB.get_item(Rafting.CAP).icon != null, "there's a cap for that")
	var kept := Rafting.save_data()
	Rafting.start_new_game()
	check(Rafting.card.is_empty(), "a new game starts with a clean card")
	Rafting.load_data(JSON.parse_string(JSON.stringify(kept)))
	check(RiverCard.full(), "a saved one keeps its holes")
	Rafting.start_new_game()
	for crew: String in RiverCompany.THANKS:
		check(ItemDB.get_item(RiverCompany.THANKS[crew]) != null, "the %s have %s to give for a hat" % [crew, RiverCompany.GIFT_WORDS[RiverCompany.THANKS[crew]]])
