extends Node
## Headless test of the slackline screen's settings (SlacklineScenery,
## SlacklineLife): every outdoor area has its own, with a real painted view
## behind it, trees that grow there, and ground, boughs and litter for each
## kind of country at noon and at night, in summer and under snow.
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
	var blind: Array[String] = []
	for r in _outdoor():
		if not data.regions.has(r.id):
			missing.append(r.id)
			continue
		var view: String = data.regions[r.id].vista
		if not VistaPicture.has_view(view):
			blind.append("%s:%s" % [r.id, view])
	check(missing.is_empty(), "every outdoor area has a slackline setting %s" % [missing])
	check(blind.is_empty(), "every area has a painted view behind it %s" % [blind])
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
				var snow := 0.6 if season == GameClock.Season.WINTER else 0.0
				var t: Dictionary = prof.terrain
				var ok := SlacklineScenery.floor_colors(t, pal, season, snow).size() == 7
				ok = ok and ResourceLoader.exists("res://assets/sprites/%s%s.png" % [SlacklineScenery.WOODS, SlacklineScenery.litter_of(t, season, snow)])
				for sp: String in t.trees:
					var crown: String = SlacklineScenery.trunk_of(sp, false).crown
					var boughs := SlacklineScenery.boughs_of(sp, crown, season, snow)
					ok = ok and (boughs == "" or ResourceLoader.exists("res://assets/sprites/%s%s.png" % [SlacklineScenery.WOODS, boughs]))
				var stands := SlacklineScenery.things(t, 20.0, 5, false, season, snow)
				for it: Dictionary in stands:
					if it.has("sprite") and MiniArt.sprite(it.sprite) == null:
						ok = false
					# nothing grows in the water, or on the line
					var land := SlacklineScenery.reach_of(t, 20.0)
					if land.shore > 0.0 and it.along > SlacklineScenery.shore_at(land.shore, it.x) and it.along < land.bank:
						ok = false
					if absf(it.x) < 1.0 and it.along < 20.0:
						ok = false
				if not ok or stands.size() < 10:
					check(false, "%s is set out at %d:00 in season %d" % [tid, hour, season])
					return
				var life := SlacklineLife.new()
				var water := Rect2(6, SlacklineScenery.FOOT, 468, 8) if t.water != "none" else Rect2()
				life.setup(prof, {"horizon": SlacklineScenery.FOOT, "water": water}, pal, 3, true, season, 0.0)
				for i in 600:
					life.update(1.0 / 30.0)
	GameClock.season = GameClock.Season.SPRING
	check(seen.size() >= 12, "%d kinds of country all paint by day and night, summer and snow" % seen.size())


func test_trees() -> void:
	var bad: Array[String] = []
	for kind in ["ponderosa pine", "giant sequoia", "quaking aspen", "black oak", "lodgepole pine", "white fir", "black cottonwood", "Sierra juniper"]:
		for young in [false, true]:
			var t := SlacklineScenery.trunk_of(SlacklineScenery.species_of(kind), young)
			if float(t.half) < 0.08 or float(t.half) > 1.0 or t.cols.size() != 4:
				bad.append(kind + (" (young)" if young else ""))
			var rng := RandomNumberGenerator.new()
			rng.seed = 3
			if SlacklineScenery.crown_of(SlacklineScenery.species_of(kind), t, 8.5 if young else 24.0, young, rng).is_empty() and t.crown != "high":
				bad.append("boughs of " + kind)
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
