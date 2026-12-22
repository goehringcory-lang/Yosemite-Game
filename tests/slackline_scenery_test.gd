extends Node
## Headless test of the slackline screen's settings (SlacklineScenery,
## SlacklineLife): every outdoor area has its own, with a skyline of real
## landmarks, trees that grow there, and a picture that paints for each kind
## of country at noon and at night, in summer and under snow.
## Run: godot --headless --path . res://tests/slackline_scenery_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	test_every_area()
	test_paints()
	test_trees()
	await test_screen()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _outdoor() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/regions.json"))
	for r: Dictionary in data.regions:
		if not r.get("indoors", false):
			out.append(r)
	return out


func test_every_area() -> void:
	var data := SlacklineScenery.data()
	var missing: Array[String] = []
	var bad_marks: Array[String] = []
	for r in _outdoor():
		if not data.regions.has(r.id):
			missing.append(r.id)
			continue
		for spec: Dictionary in data.regions[r.id].view:
			if not ClimbLandscape.LANDMARKS.has(spec.k):
				bad_marks.append("%s:%s" % [r.id, spec.k])
	check(missing.is_empty(), "every outdoor area has a slackline setting %s" % [missing])
	check(bad_marks.is_empty(), "every skyline names a real landmark %s" % [bad_marks])
	var unknown: Array[String] = []
	for id: String in data.regions:
		if not data.terrains.has(data.regions[id].terrain):
			unknown.append(id)
	check(unknown.is_empty(), "every area's terrain is defined %s" % [unknown])
	check(SlacklineScenery.profile_for("").terrain.id == "camp4", "Camp 4's lines stand in Camp 4")
	check(SlacklineScenery.profile_for("mariposa_grove").terrain.trees.has("sequoia"), "Mariposa Grove has its sequoias")
	check(SlacklineScenery.profile_for("tenaya_lake").terrain.water == "lake", "Tenaya Lake has its lake")
	check(SlacklineScenery.profile_for("no_such_place", "tuolumne_meadows").terrain.has("trees"), "an unknown area falls back to its height")


func test_paints() -> void:
	var data := SlacklineScenery.data()
	var seen := {}
	for id: String in data.regions:
		var tid: String = data.regions[id].terrain
		if seen.has(tid):
			continue
		seen[tid] = true
		for hour in [12.0, 23.0]:
			for season in [GameClock.Season.SUMMER, GameClock.Season.WINTER]:
				GameClock.season = season
				var pal := ClimbSky.palette(hour)
				var prof := SlacklineScenery.profile_for(id)
				var scene := SlacklineScenery.build(pal, prof, 4, 0.6 if season == GameClock.Season.WINTER else 0.0)
				var ok: bool = scene.layers.size() >= 5 and scene.sky is Texture2D
				for layer: Dictionary in scene.layers:
					if float(layer.par) != 0.0 and (layer.tex as Texture2D).get_width() < 480 + SlacklineScenery.MARGIN * 2:
						ok = false
				if not ok:
					check(false, "%s paints at %d:00 in season %d" % [tid, hour, season])
					return
				if prof.terrain.water != "none" and scene.water.size.x < 400.0:
					check(false, "%s's water band crosses the screen" % tid)
				var life := SlacklineLife.new()
				life.setup(prof, scene, pal, 3, true, season, 0.0)
				for i in 600:
					life.update(1.0 / 30.0)
	GameClock.season = GameClock.Season.SPRING
	check(seen.size() >= 12, "%d kinds of country all paint by day and night, summer and snow" % seen.size())


func test_trees() -> void:
	var pal := ClimbSky.palette(12.0)
	var bad: Array[String] = []
	for kind in ["ponderosa pine", "giant sequoia", "quaking aspen", "black oak", "lodgepole pine", "white fir", "black cottonwood", "Sierra juniper"]:
		for young in [false, true]:
			var t := SlacklineScenery.trunk_of(SlacklineScenery.species_of(kind), young)
			if float(t.half) < 0.08 or float(t.half) > 1.0 or t.cols.size() != 4:
				bad.append(kind + (" (young)" if young else ""))
	for crown in ["needles", "high", "leaves"]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var b := SlacklineScenery.bough(pal, crown, 2.4, rng, GameClock.Season.SUMMER, 0.0)
		if (b.image as Image).get_used_rect().size.x < 80:
			bad.append("a bough of " + crown)
	check(bad.is_empty(), "every kind of tree a line hangs from has a trunk to tie to and boughs %s" % [bad])
	check(SlacklineScenery.species_of("giant sequoia") == "sequoia" and SlacklineScenery.species_of("") == "ponderosa", "trees are told apart by name")


func test_screen() -> void:
	SaveManager.save_path = "user://slackline_scenery_test_save.json"
	QuestLog.start_new_game()
	Perks.start_new_game()
	var line := SlacklineState.travel_line(20, "Tenaya Lake")
	line["region"] = "tenaya_lake"
	line["hub"] = "tuolumne_meadows"
	line["trees"] = ["lodgepole pine", "lodgepole pine"]
	var game: SlacklineMinigame = load("res://scripts/slackline/slackline_minigame.gd").new()
	game.setup(5, line)
	add_child(game)
	await get_tree().process_frame
	check(game.region_id == "tenaya_lake", "your own line knows where it's rigged")
	check(game._stage.scene.water.size.x > 0.0, "and paints the lake behind it")
	check(game._stage.far_half() <= 0.22, "the far tree is a slim lodgepole (%.2f m)" % (game._stage.far_half() * 2.0))
	check(game._stage._items.all(func(it: Control) -> bool: return it.name != "Prize"), "with no six-pack waiting out here")
	var far := game._stage.view.tree_z()
	game.go()
	game.state.progress = 0.9
	game._move(0.0)
	check(game._stage.view.tree_z() < far * 0.5, "and it comes nearer as you walk (%.0f m, then %.0f)" % [far, game._stage.view.tree_z()])
	game.queue_free()
	await get_tree().process_frame
	SaveManager.delete_save()
