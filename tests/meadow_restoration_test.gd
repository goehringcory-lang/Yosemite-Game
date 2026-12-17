extends Node
## Plays the meadow below Cathedral Lakes from the sheep damage to the
## thriving meadow (Restoration): John Muir's "Hoofed Locusts" and "Sod and
## Sedge", the work spots and the first-light reading after a night out,
## Enid Michael's "What the Meadow Remembers" waiting on the seasons, the
## stages arriving on their days, a save and load at every stage, the
## region dressing itself by stage, the upswept moonwort growing only once
## the meadow is back, the wildlife and forage it gives back, and the
## homestead pieces. Also checks the data and the Register notes.
## Run: godot --headless --path . res://tests/meadow_restoration_test.tscn
## Exit code is the number of failed checks.

const SITE := "cathedral_meadow"
const REGION := "cathedral_lakes"
const QUESTS := ["muir_hoofed_locusts", "muir_sod_and_sedge", "enid_meadow_remembers"]
const PLANT := "upswept_moonwort"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.save_path = "user://meadow_restoration_test_save.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.save_path))
	_check_data()
	_check_timeline()
	_play_the_work()
	await _check_stages_and_saves()
	_play_the_wait()
	await _check_region()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.save_path))
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func new_game(season: int, day := 5) -> void:
	NewGame.reset()
	GameClock.paused = true
	GameClock.year = 2
	set_day(season, day)


func set_day(season: int, day: int, year := -1) -> void:
	if year > 0:
		GameClock.year = year
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = 10 * 60


## Everything up to the meadow line is done, so John Muir has nothing
## else to offer first.
func finish_the_rest() -> void:
	for quest: QuestData in QuestLog.QUESTS:
		if not quest.id in QUESTS:
			QuestLog.completed.append(quest.id)
	QuestLog.unlocks.append(Guidebook.ABILITY)
	QuestLog.unlocks.append(Herbarium.ABILITY)


func said(lines: Array[Dictionary], text: String) -> bool:
	return lines.any(func(l: Dictionary) -> bool: return text in l.text)


func spot_node(id: String) -> WorkSpot:
	var node := WorkSpot.make(Stewardship.get_spot(id))
	add_child(node)
	return node


## Does every spot of [param task] the way the player does, at its spot.
func do_all(task: String) -> void:
	for spot: Dictionary in Stewardship.spots_for(task):
		var node := spot_node(spot.id)
		node.interact(null)
		node.queue_free()


# ------------------------------------------------------------------ data

func _check_data() -> void:
	var site := Restoration.get_site(SITE)
	check(not site.is_empty() and site.region == REGION, "the meadow site is in Cathedral Lakes")
	check(Restoration.STAGE_IDS.size() == Restoration.Stage.THRIVING + 1, "a name for every stage")
	var rect: Rect2 = site.rect
	for task: String in site.tasks:
		check(Stewardship.TASKS.has(task), "the site's task %s is a Stewardship task" % task)
		check(not Stewardship.spots_for(task).is_empty(), "%s has spots" % task)
		check(Restoration.site_of_task(task) == SITE, "%s belongs to the site" % task)
		for spot: Dictionary in Stewardship.spots_for(task):
			check(spot.region == REGION and rect.grow(8).has_point(spot.pos), "%s stands in the meadow" % spot.id)
	for stage_id in ["wetting", "sedges", "wildflowers", "thriving"]:
		check(site.timeline.has(stage_id), "the timeline says when %s comes" % stage_id)
		check(str(site.news.get(stage_id, "")) != "", "there's news for %s" % stage_id)
	for stage_id in Restoration.STAGE_IDS:
		check(str(site.photo.get(stage_id, "")) != "", "the photo point has words for %s" % stage_id)
	# the quests
	for id: String in QUESTS:
		check(QuestLog.get_quest(id) != null, "%s is in the quest log" % id)
		check(not QuestLog.get_quest(id).guardian_line, "%s doesn't change the Guardian's Year's count" % id)
	check(QuestLog.get_quest("muir_hoofed_locusts").giver == "john_muir", "John Muir starts it")
	check(QuestLog.get_quest("enid_meadow_remembers").giver == "enid_michael", "Enid Michael watches it come back")
	check(QuestLog.get_quest("muir_hoofed_locusts").is_offered_in(GameClock.Season.SUMMER)
		and not QuestLog.get_quest("muir_hoofed_locusts").is_offered_in(GameClock.Season.WINTER), "it starts in summer")
	var stages := PackedStringArray()
	for step: Dictionary in QuestLog.get_quest("enid_meadow_remembers").steps:
		if step.type == "restored":
			stages.append(step.stage)
			check(step.site == SITE and step.get("place") == REGION, "the %s step points at the meadow" % step.stage)
	check(stages == PackedStringArray(["sedges", "wildflowers", "thriving"]), "Enid waits on the sedge, the flowers and the full meadow (%s)" % [stages])
	# the plant
	var plant := Herbarium.get_plant(PLANT)
	check(not plant.is_empty() and plant.get("restored") == SITE and plant.grows.has(REGION), "the moonwort comes back only to the meadow")
	check(plant.get("protected", false) and Herbarium.rarity(plant) == Herbarium.VERY_RARE, "it's very rare, and sketched, not picked")
	check(Herbarium.PLANTS.filter(func(p: Dictionary) -> bool: return p.has("restored")).size() == 1, "only the moonwort waits on a meadow")
	check(Naturalist.zone_of(PLANT) == "hudsonian", "it's a subalpine plant")
	check(not Herbarium.pressing_notes(PLANT).is_empty(), "its press-book page has a family and detail")
	check(Herbarium.PLANTS[Herbarium.PLANTS.size() - 1].id == PLANT, "it's last in the book, so no other plant's picture moves")
	# the Register and the homestead
	for id in ["muir_hoofed_locusts", "enid_meadow_remembers"]:
		check(RegisterPages.HISTORY.has(id), "%s has a source note" % id)
		check(RegisterPages.PAGES.any(func(p: Dictionary) -> bool: return p.quest == id), "%s writes a page" % id)
	check(str(RegisterPages.HISTORY["muir_hoofed_locusts"]).contains("hoofed locusts"), "Muir's note quotes him")
	for piece in ["lily_bed", "sedge_trough", "photo_plates"]:
		check(not Camp.get_piece(piece).is_empty(), "%s is a homestead piece" % piece)


## The stages arrive on the days the timeline says, from any start.
func _check_timeline() -> void:
	new_game(GameClock.Season.SUMMER, 3)
	Restoration.finished[SITE] = Restoration.today()
	var start := Restoration.today()
	check(Restoration.stage(SITE) == Restoration.Stage.WORKED, "the day the work is done, the meadow's worked")
	check(Restoration.stage_day(SITE, Restoration.Stage.WETTING) == start + 7, "a week later it holds water")
	check(Restoration.stage_day(SITE, Restoration.Stage.SEDGES) == Restoration.day_index(18, GameClock.Season.SUMMER, 3), "sedge on Summer 18 of the next year, as the snow melts out")
	check(Restoration.stage_day(SITE, Restoration.Stage.FLOWERS) == Restoration.day_index(24, GameClock.Season.SUMMER, 3), "flowers on Summer 24")
	check(Restoration.stage_day(SITE, Restoration.Stage.THRIVING) == Restoration.day_index(4, GameClock.Season.FALL, 3), "thriving from Fall 4")
	# the snow's off the meadow when the sedge is due, most years
	check(Seasons.snow_cover(3, GameClock.Season.SUMMER, 18, REGION, "tuolumne_meadows") < 0.3, "the sedge stage isn't hidden under snow")
	# worked as early or as late as the road allows: never much more than
	# five seasons
	for when: Array in [[GameClock.Season.SUMMER, 1], [GameClock.Season.FALL, 22]]:
		set_day(when[0], when[1])
		Restoration.finished[SITE] = Restoration.today()
		var wait := Restoration.stage_day(SITE, Restoration.Stage.THRIVING) - Restoration.today()
		check(wait > 0 and wait <= 5 * GameClock.DAYS_PER_SEASON + 7, "work done on %s %d comes back within about five seasons (%d days)" % [GameClock.SEASON_NAMES[when[0]], when[1], wait])
	check(Restoration.stage_day(SITE, Restoration.Stage.WETTING) <= Restoration.stage_day(SITE, Restoration.Stage.SEDGES), "stages never come out of order")
	# age_to, which the playthrough uses, on a day each stage can be had
	var days := {"damaged": [1, 10], "worked": [1, 10], "wetting": [1, 20], "sedges": [1, 20], "wildflowers": [1, 26], "thriving": [2, 8]}
	for stage_id: String in Restoration.STAGE_IDS:
		set_day(days[stage_id][0], days[stage_id][1])
		Restoration.age_to(SITE, stage_id)
		check(Restoration.stage_id(SITE) == stage_id, "age_to puts the meadow at %s" % stage_id)
	Restoration.start_new_game()


# ------------------------------------------------------------------ play

func _play_the_work() -> void:
	new_game(GameClock.Season.WINTER)
	finish_the_rest()
	check(QuestLog.available_from("john_muir") == null, "nothing from Muir in winter, with the meadows under snow")
	var lines := QuestLog.talk_to("john_muir")
	check(said(lines, "summer"), "he says to come back in summer")
	set_day(GameClock.Season.SUMMER, 4)
	check(Restoration.stage(SITE) == Restoration.Stage.DAMAGED, "the meadow starts damaged")
	lines = QuestLog.talk_to("john_muir")
	check(QuestLog.active.has("muir_hoofed_locusts"), "in summer Muir asks for help with the meadow")
	check(said(lines, "Hoofed locusts"), "and owns up to the sheep")
	# no work spot asks for anything until Enid's been asked
	check(not Stewardship.is_wanted("meadow_gully"), "first, ask Enid")
	lines = QuestLog.talk_to("enid_michael")
	check(said(lines, "Plug it"), "Enid says how to mend it")
	check(Stewardship.is_wanted("meadow_gully"), "then the gully is wanted")
	var plug := spot_node("cathedral_plug_1")
	check(plug.state() == "todo" and plug.is_usable() and plug.get_prompt() == "Plug the gully", "a plug spot to work")
	plug.queue_free()
	do_all("meadow_gully")
	check(Stewardship.is_wanted("meadow_rut"), "the rut is next without going back")
	do_all("meadow_rut")
	check(QuestLog.objective_text(QuestLog.get_quest("muir_hoofed_locusts")).begins_with("All done"), "then tell Muir")
	lines = QuestLog.talk_to("john_muir")
	check(QuestLog.is_completed("muir_hoofed_locusts"), "Hoofed Locusts is done")
	check(Camp.has("lily_bed"), "the leopard lilies go in the yard")
	check(Restoration.stage(SITE) == Restoration.Stage.DAMAGED, "half the work doesn't start the clock")
	var post := PhotoPoint.new()
	post.site_id = SITE
	check(post.read_text().contains("Work done so far: 4 of"), "the photo point counts the work so far")
	post.free()

	lines = QuestLog.talk_to("john_muir")
	check(QuestLog.active.has("muir_sod_and_sedge"), "Muir asks for the rest")
	do_all("meadow_lodgepole")
	do_all("meadow_sedge")
	# the water is read at first light, after a night out here
	var well := spot_node("cathedral_well")
	GameClock.minutes = 7 * 60
	well.interact(null)
	check(not Stewardship.is_done("cathedral_well"), "no reading without a night out at the lakes")
	Restoration.woke_out("tuolumne_meadows")
	well.interact(null)
	check(not Stewardship.is_done("cathedral_well"), "a night somewhere else doesn't count")
	Restoration.woke_out(REGION)
	GameClock.minutes = 11 * 60
	well.interact(null)
	check(not Stewardship.is_done("cathedral_well"), "nor reading it after the morning's gone")
	GameClock.minutes = 7 * 60
	well.interact(null)
	check(Stewardship.is_done("cathedral_well"), "at first light after a night by the lakes, the water's read")
	well.queue_free()
	do_all("meadow_seed")
	check(Restoration.stage(SITE) == Restoration.Stage.DAMAGED, "not worked until the shortcuts are roped")
	do_all("meadow_trails")
	check(Restoration.stage(SITE) == Restoration.Stage.WORKED and Restoration.finished.get(SITE) == Restoration.today(),
		"the last spot starts the clock today")
	lines = QuestLog.talk_to("john_muir")
	check(QuestLog.is_completed("muir_sod_and_sedge"), "Sod and Sedge is done")
	check(Camp.has("sedge_trough"), "the sedge nursery goes in the yard")
	lines = QuestLog.talk_to("enid_michael")
	check(QuestLog.active.has("enid_meadow_remembers"), "Enid starts keeping the record")
	check(Restoration.news_for(SITE) != "" and Restoration.news_for(SITE) == "", "the news is told once a stage")


## At every stage: the patch draws, the photo point says the right thing,
## the moonwort waits, and a save and load keeps it all.
func _check_stages_and_saves() -> void:
	var region: Region = load("res://scenes/regions/%s.tscn" % REGION).instantiate()
	add_child(region)
	StoryContent.attach(region)
	var patch := region.get_node_or_null(RestorationPatch.node_name(SITE)) as RestorationPatch
	check(patch != null, "Cathedral Lakes dresses itself with the meadow")
	check(patch and patch.get_index() == region.get_node("Ground").get_index() + 1, "the meadow is drawn on the ground, under the plants")
	var post := region.entities.get_node_or_null("PhotoPoint_" + SITE) as PhotoPoint
	check(post != null, "with a photo point to read")
	var stages := ["worked", "wetting", "sedges", "wildflowers", "thriving"]
	var started: int = Restoration.finished[SITE]
	for stage_id: String in stages:
		# move the calendar on to the day this stage arrives
		var at := Restoration.stage_day(SITE, Restoration.stage_index(stage_id))
		@warning_ignore("integer_division")
		var year := at / (4 * GameClock.DAYS_PER_SEASON) + 1
		@warning_ignore("integer_division")
		set_day((at / GameClock.DAYS_PER_SEASON) % 4, at % GameClock.DAYS_PER_SEASON + 1, year)
		check(Restoration.stage_id(SITE) == stage_id, "on %s %d of year %d the meadow is %s" % [GameClock.SEASON_NAMES[GameClock.season], GameClock.day, GameClock.year, stage_id])
		check(post and post.read_text().contains(Restoration.get_site(SITE).photo[stage_id]), "the photo point describes it (%s)" % stage_id)
		patch.queue_redraw()
		await get_tree().process_frame
		check(patch._drawn_stage == Restoration.stage(SITE), "the patch draws it (%s)" % stage_id)
		check(Restoration.is_complete(SITE) == (stage_id == "thriving"), "complete only when thriving (%s)" % stage_id)
		# save, scramble, load
		var told := Restoration.told.duplicate()
		check(SaveManager.save_game(), "saved at %s" % stage_id)
		Restoration.start_new_game()
		check(Restoration.stage(SITE) == Restoration.Stage.DAMAGED, "a new game's meadow is damaged again")
		check(SaveManager.load_game(), "loaded at %s" % stage_id)
		check(Restoration.stage_id(SITE) == stage_id and int(Restoration.finished.get(SITE, -1)) == started and Restoration.told == told,
			"the save keeps the meadow at %s" % stage_id)
		check(Stewardship.is_done("cathedral_plug_1") and QuestLog.active.has("enid_meadow_remembers"), "and the work and the quest (%s)" % stage_id)
	region.queue_free()
	await get_tree().process_frame


## Enid's quest waits on the seasons, then on the moonwort.
func _play_the_wait() -> void:
	var quest := QuestLog.get_quest("enid_meadow_remembers")
	set_day(GameClock.Season.SUMMER, 20, 3)
	Restoration.age_to(SITE, "wetting")
	var lines := QuestLog.talk_to("enid_michael")
	check(QuestLog.active["enid_meadow_remembers"] == 0 and said(lines, "snowmelt"), "before the sedge, Enid says when to look")
	check(QuestLog.objective_text(quest).contains("now: holding water"), "the quest list says how it looks now")
	check(QuestTarget.for_quest(quest).get("region", "") == REGION and QuestTarget.for_quest(quest).get("where", "") == "step", "the map points at the meadow")
	set_day(GameClock.Season.SUMMER, 20, 4)
	Restoration.age_to(SITE, "sedges")
	lines = QuestLog.talk_to("enid_michael")
	check(QuestLog.active["enid_meadow_remembers"] == 1, "sedge: Enid writes it down")
	set_day(GameClock.Season.SUMMER, 26, 4)
	Restoration.age_to(SITE, "wildflowers")
	lines = QuestLog.talk_to("enid_michael")
	check(QuestLog.active["enid_meadow_remembers"] == 2, "flowers: and that")
	set_day(GameClock.Season.FALL, 8, 4)
	Restoration.age_to(SITE, "thriving")
	lines = QuestLog.talk_to("enid_michael")
	check(QuestLog.active["enid_meadow_remembers"] == 3, "thriving: and then the moonwort")
	lines = QuestLog.talk_to("enid_michael")
	check(QuestLog.active.has("enid_meadow_remembers") and said(lines, "knees"), "no drawing yet: she says where to look")
	Herbarium.press(PLANT, REGION)
	lines = QuestLog.talk_to("enid_michael")
	check(QuestLog.is_completed("enid_meadow_remembers"), "the moonwort drawn, the record's done")
	check(Camp.has("photo_plates"), "the photo point plates go in the cabin")
	check(RegisterPages.written().any(func(p: Dictionary) -> bool: return str(p.text).contains("upswept moonwort")), "Enid's page is in the Register")


## The region as the player finds it, and what a thriving meadow gives back.
func _check_region() -> void:
	# a fresh meadow: nothing grows back yet
	new_game(GameClock.Season.SUMMER, 10)
	check(Restoration.wildlife_odds(REGION) == 1.0 and Restoration.extra_forage(REGION).is_empty(), "a damaged meadow gives nothing extra")
	var region: Region = load("res://scenes/regions/%s.tscn" % REGION).instantiate()
	add_child(region)
	StoryContent.attach(region)
	await get_tree().physics_frame
	var forage := ForageSpawner.new()
	forage.ground = region.get_node("Ground")
	region.entities.add_child(forage)
	var plants := PlantSpawner.attach(region)
	check(plants != null, "Cathedral Lakes grows plants")
	await plants.grow()
	check(not plants.growing().has(PLANT), "no moonwort in a damaged meadow")
	var spot := region.entities.get_node_or_null(WorkSpot.node_name("cathedral_plug_1")) as WorkSpot
	check(spot != null and spot.state() == "", "the work spots wait for the quest")
	# brought all the way back
	Restoration.age_to(SITE, "thriving")
	await plants.refresh()
	check(plants.growing().has(PLANT), "the moonwort comes back once the meadow thrives, the same season")
	var near := false
	for child: PlantSpecimen in plants.get_children():
		if child.plant_id == PLANT:
			near = Restoration.get_site(SITE).rect.grow(200).has_point(child.position)
	check(near, "it grows in the meadow")
	check(Restoration.wildlife_odds(REGION) > 1.0, "a thriving meadow draws more deer")
	check(not Restoration.extra_forage(REGION).is_empty(), "and grows more to gather")
	await forage.respawn()
	var inside := 0
	for child in forage.get_children():
		if child is Node2D and Restoration.get_site(SITE).rect.has_point(region.to_local((child as Node2D).global_position)):
			inside += 1
	check(inside >= int(Restoration.get_site(SITE).forage), "there's more to gather in the meadow (%d)" % inside)
	GameClock.season = GameClock.Season.WINTER
	await plants.grow()
	check(not plants.growing().has(PLANT), "and not under the snow")
	region.queue_free()
