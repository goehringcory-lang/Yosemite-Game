extends Node
## Plays the meadow below Cathedral Lakes in the real World, the way a player
## does, and takes a picture at each step: Muir's quest taken, the damaged
## meadow with the work asked for, the work done spot by spot, a night out
## camped by the lakes and the water read at first light, then the meadow at
## each stage as the calendar moves on (with the upswept moonwort in it at
## the end), and the photo point read. Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/meadow_play_shot.tscn
## Writes meadow_play_<n>_<what>.png. Prints what happened at each step, so
## it doubles as a start-to-finish check: it quits with 1 if a step fails.

const SITE := "cathedral_meadow"
const REGION := "cathedral_lakes"
const QUESTS := ["muir_hoofed_locusts", "muir_sod_and_sedge", "enid_meadow_remembers"]

var world: Node
var dir := "user://"
var n := 0
var failed := false


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _snap(what: String, frames := 30) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/meadow_play_%d_%s.png" % [dir, n, what])
	print("saved %d %s" % [n, what])
	n += 1


func _say(ok: bool, what: String) -> void:
	print(("OK    " if ok else "WRONG ") + what)
	if not ok:
		failed = true


func _close_pages() -> void:
	for child in get_tree().root.find_children("*", "DaySummary", true, false):
		if child.is_open():
			child.press()
	for child in get_tree().root.get_children():
		if child is DialogueBox and not child.is_queued_for_deletion():
			child.reveal_all()
			child.press()


func _place(at: Vector2, facing := Vector2i.DOWN) -> void:
	world.player.global_position = world.region.to_global(at)
	world.player.facing = facing
	world.player.interaction_area.position = Vector2(facing) * 24.0
	world._settle_view()


func _set_day(season: int, day: int, year: int, hour := 11) -> void:
	GameClock.season = season
	GameClock.day = day
	GameClock.year = year
	GameClock.minutes = hour * 60
	GameClock.day_started.emit(day, season, year)
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)


## Walks up to every spot of [param task] in the region and does the work,
## the way the interact button does.
func _work(task: String) -> void:
	for spot: Dictionary in Stewardship.spots_for(task):
		var node := world.region.entities.get_node_or_null(WorkSpot.node_name(spot.id)) as WorkSpot
		if node == null:
			_say(false, "%s stands in the meadow" % spot.id)
			continue
		_place(spot.pos + Vector2(0, 26), Vector2i.UP)
		await get_tree().process_frame
		node.interact(world.player)
	_say(Stewardship.count(task) == Stewardship.spots_for(task).size(), "every %s spot worked" % task)


func _ready() -> void:
	dir = _env("SHOT_DIR", "user://")
	Settings.tips = false
	SaveManager.save_path = "user://meadow_play_shot_save.json"
	SaveManager.delete_save()
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var guide: FirstDay = world.get_node("FirstDay")
	for id: String in FirstDay.LESSONS:
		guide.mark(id)
	GameClock.paused = true
	# the story up to Cassiope, and everything else, done
	for quest: QuestData in QuestLog.QUESTS:
		if not quest.id in QUESTS:
			QuestLog.completed.append(quest.id)
	QuestLog.unlocks.append(Guidebook.ABILITY)
	QuestLog.unlocks.append(Herbarium.ABILITY)
	Gear.add(Backpacking.PACK)
	Gear.add(Backcountry.CANISTER)
	Inventory.add(Backcountry.PERMIT)
	Inventory.add("pilot_bread", 3)
	_set_day(GameClock.Season.SUMMER, 22, 2)

	QuestLog.talk_to("john_muir")
	QuestLog.talk_to("enid_michael")
	_say(Stewardship.is_wanted("meadow_gully"), "Muir's quest taken and Enid asked: the gully is wanted")
	await world.go_to_region(REGION, "meadow")
	_say(world.region.has_node(RestorationPatch.node_name(SITE)), "the meadow is dressed in the real World")
	_place(Vector2(1690, 1150), Vector2i.RIGHT)
	await _snap("damaged_with_the_work_asked")
	await _work("meadow_gully")
	await _work("meadow_rut")
	QuestLog.talk_to("john_muir")
	_say(QuestLog.is_completed("muir_hoofed_locusts") and Camp.has("lily_bed"), "Hoofed Locusts done, lilies for the yard")
	QuestLog.talk_to("john_muir")
	await _work("meadow_lodgepole")
	await _work("meadow_sedge")
	# a night out by the lakes, camped the way a player makes camp
	var well: Dictionary = Stewardship.get_spot("cathedral_well")
	var node := world.region.entities.get_node_or_null(WorkSpot.node_name("cathedral_well")) as WorkSpot
	_place(well.pos + Vector2(0, 26), Vector2i.UP)
	node.interact(world.player)
	_say(not Stewardship.is_done("cathedral_well"), "the pipe can't be read in the middle of the day")
	_place(Vector2(1610, 1110), Vector2i.DOWN)
	await _snap("camping_by_the_lakes")
	var camp_at: Vector2 = world.region.to_global(Vector2(1560, 1100))
	var sleeping := func() -> void:
		await world.camp_out(camp_at, [])
	sleeping.call()
	for i in 3000:
		await get_tree().process_frame
		_close_pages()
		if not world._busy and GameClock.day == 23:
			break
	_say(GameClock.day == 23 and Restoration.woke_out_today(REGION), "woke by the lakes the next morning (%s %d, %d:00)" % [GameClock.SEASON_NAMES[GameClock.season], GameClock.day, GameClock.hour])
	_place(well.pos + Vector2(0, 26), Vector2i.UP)
	node.interact(world.player)
	_say(Stewardship.is_done("cathedral_well"), "the water read at first light")
	await _snap("water_read_at_first_light")
	await _work("meadow_seed")
	await _work("meadow_trails")
	_say(Restoration.stage(SITE) == Restoration.Stage.WORKED, "the work done starts the clock")
	_place(Vector2(1690, 1150), Vector2i.RIGHT)
	await _snap("worked")
	QuestLog.talk_to("john_muir")
	_say(QuestLog.is_completed("muir_sod_and_sedge") and Camp.has("sedge_trough"), "Sod and Sedge done, a sedge nursery for the yard")
	QuestLog.talk_to("enid_michael")
	_say(QuestLog.active.has("enid_meadow_remembers"), "Enid keeps the record")

	# the seasons go by
	var visits := [["wetting", GameClock.Season.FALL, 8, 2], ["sedges", GameClock.Season.SUMMER, 21, 3],
		["wildflowers", GameClock.Season.SUMMER, 26, 3], ["thriving", GameClock.Season.FALL, 8, 3]]
	for visit: Array in visits:
		_set_day(visit[1], visit[2], visit[3])
		await world.go_to_region(REGION, "meadow")
		_place(Vector2(1690, 1150), Vector2i.RIGHT)
		_say(Restoration.stage_id(SITE) == visit[0], "on %s %d of year %d the meadow is %s" % [GameClock.SEASON_NAMES[visit[1]], visit[2], visit[3], visit[0]])
		await _snap(visit[0])
		QuestLog.talk_to("enid_michael")
	var plants := PlantSpawner.attach(world.region)
	await plants.refresh()
	var moonwort: PlantSpecimen = null
	for child: PlantSpecimen in plants.get_children():
		if child.plant_id == "upswept_moonwort":
			moonwort = child
	_say(moonwort != null, "the upswept moonwort is up in the thriving meadow")
	if moonwort:
		world.player.global_position = moonwort.global_position + Vector2(0, 22)
		world.player.facing = Vector2i.UP
		world.player.interaction_area.position = Vector2(Vector2i.UP) * 24.0
		world._settle_view()
		await _snap("the_moonwort", 20)
		moonwort.interact(world.player)
		for i in 60:
			await get_tree().process_frame
		_close_pages()
	_say(Herbarium.has("upswept_moonwort"), "and sketched into the press book")
	QuestLog.talk_to("enid_michael")
	_say(QuestLog.is_completed("enid_meadow_remembers") and Camp.has("photo_plates"), "What the Meadow Remembers done, the plates for the cabin")
	# the photo point, read
	var post := world.region.entities.get_node_or_null("PhotoPoint_" + SITE) as PhotoPoint
	_place(Restoration.get_site(SITE).layout.photo_point + Vector2(0, 24), Vector2i.UP)
	post.interact(world.player)
	await _snap("photo_point", 20)
	print("DONE" if not failed else "FAILED")
	get_tree().quit(1 if failed else 0)
