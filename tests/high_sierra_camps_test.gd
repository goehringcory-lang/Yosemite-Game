extends Node
## The High Sierra Camps registry (HighSierraCamps): every camp file in
## data/park/high_sierra_camps is whole and names markers its area has, and
## (on a camp file of the test's own, set in Glen Aulin) coming into a camp's
## area marks the visit, a night there marks the stay and wakes you in camp,
## and out of season the camp turns you away.
## Run: godot --headless --path . res://tests/high_sierra_camps_test.tscn
## Exit code is the number of failed checks. Uses its own save file.

const FIXTURE := "user://hsc_test_camps"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	test_real_files()
	SaveManager.save_path = "user://hsc_test_save.json"
	SaveManager.delete_save()
	_write_fixture()
	HighSierraCamps.dir_path = FIXTURE
	HighSierraCamps.reload()
	var world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	Settings.tips = false
	test_registry()
	await test_visit_and_stay(world)
	SaveManager.delete_save()
	HighSierraCamps.dir_path = HighSierraCamps.DIR
	HighSierraCamps.reload()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_real_files() -> void:
	HighSierraCamps.reload()
	var problems := HighSierraCamps.check()
	check(problems.is_empty(), "every camp file is whole and its markers are on its map %s" % [problems])
	for id in HighSierraCamps.all():
		check(id in HighSierraCamps.LOOP, "%s is one of the five camps" % id)
		check(HighSierraCamps.camp_in(HighSierraCamps.region_of(id)) == id, "%s is the camp in its area" % id)
	# A night at each camp is a quest step (curry_marys_lake, the loop), and
	# only a bed in the camp's own area counts it (HighSierraCamps.stay).
	for id in HighSierraCamps.LOOP:
		var region: Node = (load("res://scenes/regions/%s.tscn" % HighSierraCamps.region_of(id)) as PackedScene).instantiate()
		var beds := region.find_children("*", "", true, false).filter(func(n: Node) -> bool:
			return (n is HscBed or n is HscGuestTent or n is HscTentCabin) and str(n.get("camp_id")) == id)
		check(not beds.is_empty(), "%s has a bed to stay the night in (%d)" % [id, beds.size()])
		region.free()
	# the camps open one by one after the road, as the setup crew gets round
	var order := PackedStringArray()
	var last := 0
	var in_order := true
	for id in HighSierraCamps.LOOP:
		var at := HighSierraCamps.opens(id)
		in_order = in_order and at[0] == GameClock.Season.SUMMER and at[1] > last
		last = at[1]
		order.append("%s %d" % [id, at[1]])
	check(in_order, "the camps open on their own summer days, round the loop: %s" % ", ".join(order))
	check(HighSierraCamps.opens("glen_aulin")[1] > 1 and HighSierraCamps.opens("vogelsang")[1] <= GameClock.DAYS_PER_SEASON / 2, "the first a few days after the Tioga Road, the last by midsummer")
	check(not HighSierraCamps.is_open_on(GameClock.Season.SUMMER, 1), "no camp's open the day the road opens")
	check(HighSierraCamps.phase_on("glen_aulin", GameClock.Season.SUMMER, 4) == HighSierraCamps.SETTING_UP
		and HighSierraCamps.phase_on("glen_aulin", GameClock.Season.SUMMER, 6) == HighSierraCamps.OPEN
		and HighSierraCamps.phase_on("vogelsang", GameClock.Season.SUMMER, 6) == HighSierraCamps.CLOSED, "Summer 4 Glen Aulin's being set up; by Summer 6 it's open and Vogelsang still shut")
	check(HighSierraCamps.is_open_on(GameClock.Season.SUMMER, 6) and not HighSierraCamps.is_open_on(GameClock.Season.SUMMER, 6, "all"), "Summer 6: a camp is open, not all of them")
	check(HighSierraCamps.is_open_on(GameClock.Season.SUMMER, 14, "all") and HighSierraCamps.is_open_on(GameClock.Season.FALL, 10, "vogelsang"), "all five by Summer 14, till Fall 10")
	var crew_days := 0
	for day in range(1, GameClock.DAYS_PER_SEASON + 1):
		var setting := HighSierraCamps.setting_up_on(GameClock.Season.SUMMER, day)
		if setting != "":
			crew_days += 1
	check(crew_days == HighSierraCamps.SETUP_DAYS * HighSierraCamps.LOOP.size(), "the crew sets up one camp at a time, %d days each (%d days)" % [HighSierraCamps.SETUP_DAYS, crew_days])


func _write_fixture() -> void:
	DirAccess.make_dir_recursive_absolute(FIXTURE)
	var camp := {
		"name": "Glen Aulin High Sierra Camp", "short": "Glen Aulin", "region": "glen_aulin",
		"elevation_ft": 7800, "lonlat": [-119.4198, 37.9101], "opened": 1927, "guests": 32,
		"miles": 7.6, "order": 1, "trail": "Down the Tuolumne River past Tuolumne Falls",
		"blurb": "Test camp.",
		"markers": {"camp": "camp", "dining_tent": "camp", "kitchen": "pool", "corral": "south", "arrival": "arrival"},
	}
	var file := FileAccess.open(FIXTURE + "/glen_aulin.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(camp))
	file.close()


func test_registry() -> void:
	check(Array(HighSierraCamps.all()) == ["glen_aulin"], "the test's camp is read from its file")
	check(HighSierraCamps.info("glen_aulin").name == "Glen Aulin High Sierra Camp", "info() gives the file")
	check(HighSierraCamps.region_of("glen_aulin") == "glen_aulin", "region_of")
	check(HighSierraCamps.camp_in("glen_aulin") == "glen_aulin" and HighSierraCamps.camp_in("tuolumne_meadows") == "", "camp_in")
	check(HighSierraCamps.marker("glen_aulin", "corral") == "south" and HighSierraCamps.marker("glen_aulin", "store") == "", "marker()")
	check(HighSierraCamps.is_built("glen_aulin"), "Glen Aulin's area is built")
	check(HighSierraCamps.check().is_empty(), "the test's camp checks out %s" % [HighSierraCamps.check()])
	check(HighSierraCamps.is_open_on(GameClock.Season.SUMMER, 1), "open in summer")
	check(HighSierraCamps.is_open_on(GameClock.Season.FALL, 10), "open the first days of fall")
	check(not HighSierraCamps.is_open_on(GameClock.Season.FALL, 11), "closed later in fall")
	check(not HighSierraCamps.is_open_on(GameClock.Season.WINTER, 5), "closed in winter")
	check(not HighSierraCamps.is_open_on(GameClock.Season.SPRING, 20), "closed in spring")


func test_visit_and_stay(world: Node) -> void:
	var visited := []
	HighSierraCamps.camp_visited.connect(func(id: String) -> void: visited.append(id))
	check(not HighSierraCamps.has_visited("glen_aulin"), "not visited at the start")
	world.go_to_region("glen_aulin", "arrival")
	for i in 10:
		await get_tree().process_frame
	GameClock.paused = true
	check(HighSierraCamps.has_visited("glen_aulin"), "coming into Glen Aulin marks the visit")
	check(QuestLog.is_unlocked("hsc_visit_glen_aulin"), "as quest ability hsc_visit_glen_aulin")
	check(visited == ["glen_aulin"], "camp_visited fires once on the way in, not every frame")
	check(HighSierraCamps.visited_count() == 1, "visited_count")

	GameClock.season = GameClock.Season.WINTER
	check(not HighSierraCamps.stay("glen_aulin"), "no stay out of season")
	check(not HighSierraCamps.has_stayed("glen_aulin"), "and no stay marked")

	GameClock.season = GameClock.Season.SUMMER
	var day: int = GameClock.day
	check(HighSierraCamps.stay("glen_aulin"), "a stay in summer")
	check(QuestLog.is_unlocked("hsc_stay_glen_aulin"), "marks hsc_stay_glen_aulin")
	var waited := 0
	while world.get("_busy") and waited < 3000:
		await get_tree().process_frame
		waited += 1
	check(GameClock.day != day, "the night passes")
	check(world.region.region_id == "glen_aulin", "and you wake at the camp, not at home (%s)" % world.region.region_id)
	var camp: Marker2D = world.region.get_spawn("camp")
	check(camp != null and world.player.global_position.distance_to(camp.global_position) < 64.0, "by the camp marker")
	check(HighSierraCamps.stayed_count() == 1, "stayed_count")
	# every night is a night (HighSierraStory counts nights in a row)
	var stayed := []
	HighSierraCamps.camp_stayed.connect(func(id: String) -> void: stayed.append(id))
	check(HighSierraCamps.stay("glen_aulin"), "a second night")
	waited = 0
	while world.get("_busy") and waited < 3000:
		await get_tree().process_frame
		waited += 1
	check(stayed == ["glen_aulin"], "camp_stayed fires for the second night too")

	var bed: HscBed = (load("res://scenes/objects/hsc_bed.tscn") as PackedScene).instantiate()
	bed.camp_id = "glen_aulin"
	world.region.entities.add_child(bed)
	check(bed.get_prompt() == "Sleep: Glen Aulin tent cabin", "the shared bed offers a night in season (%s)" % bed.get_prompt())
	GameClock.season = GameClock.Season.WINTER
	check(bed.get_prompt() == "Look at the tent cabin", "and only a look out of season")
	GameClock.season = GameClock.Season.SUMMER
	bed.queue_free()
