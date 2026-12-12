extends Node
## Screenshots of quest guidance: the objective card under the clock with
## the pointer leading to a step that happens somewhere else ("objective"),
## a person giving the way in words ("directions"), and the park map with a
## followed side story's sky-blue flag ("map").
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_SCALE  integer upscale (default 2)
##   SHOT_ONLY   comma-separated shot names to take (default all)
## Run: SHOT_DIR=/tmp/shots godot --path . res://tools/shots/quest_guidance_shot.tscn

var _dir := "user://"
var _scale := 2
var _only: PackedStringArray = []


func _snap(shot_name: String) -> void:
	for i in 12:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	if _scale > 1:
		image.resize(image.get_width() * _scale, image.get_height() * _scale, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/quest_guidance_%s.png" % [_dir, shot_name])
	print("saved ", shot_name)


func _wants(shot_name: String) -> bool:
	return _only.is_empty() or _only.has(shot_name)


## Puts [param quest_id] on step [param index] with what it needs done, and
## follows it on the map.
func _follow(quest_id: String, index: int) -> QuestData:
	var quest := QuestLog.get_quest(quest_id)
	var done: Array[String] = []
	_needs(quest, done)
	for id: String in done:
		if not QuestLog.is_completed(id):
			QuestLog.completed.append(id)
	QuestLog.active[quest.id] = index
	var target := QuestTarget.for_quest(quest)
	MapFog.track({"kind": "quest", "id": quest.id, "label": quest.title, "lonlat": MapFog.region_lonlat(str(target.region)), "region": str(target.region)})
	QuestLog.changed.emit()
	return quest


func _needs(quest: QuestData, into: Array[String]) -> void:
	for id: String in quest.requires:
		if not id in into:
			_needs(QuestLog.get_quest(id), into)
			into.append(id)


func _ready() -> void:
	SaveManager.save_path = "user://quest_guidance_shot_save.json"
	SaveManager.delete_save()
	_dir = OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	_scale = int(OS.get_environment("SHOT_SCALE")) if OS.get_environment("SHOT_SCALE") != "" else 2
	if OS.get_environment("SHOT_ONLY") != "":
		_only = OS.get_environment("SHOT_ONLY").split(",")
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.minutes = 11 * 60
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 16
	GameClock.paused = true
	for node in world.find_children("*", "FirstDay", false, false):
		node.set("done", PackedStringArray(FirstDay.LESSONS))
	# no lesson tips: they'd take the corner the objective card sits in
	Lessons.learned = PackedStringArray(Lessons.LESSONS.keys())
	TravelNet.warm()
	TravelNet.settle(true)
	if _wants("objective"):
		# Wren's slackline gold, followed from Curry Village: the card names
		# the step, the pointer leads to the Camp 4 lines
		_follow("wren_slackline", 0)
		await world.go_to_region("curry_village", "arrival")
		for i in 6:
			await get_tree().physics_frame
		await get_tree().create_timer(1.5).timeout
		await _snap("objective")
	if _wants("directions"):
		# Ansel reminding you of the Diving Board, and the way there
		_follow("ansel_diving_board", 0)
		await world.go_to_region("yosemite_village", "arrival")
		for i in 6:
			await get_tree().physics_frame
		var quest := QuestLog.get_quest("ansel_diving_board")
		var said := Directions.after_talk("ansel_adams", "Ansel Adams", {quest.id: 0}, "yosemite_village")
		var box := DialogueBox.open(world.player)
		box.say(said)
		await get_tree().create_timer(1.5).timeout
		await _snap("directions")
		box.close()
		await get_tree().create_timer(0.3).timeout
	if _wants("map"):
		_follow("greg_beach_ball", 0)
		await world.go_to_region("curry_village", "arrival")
		for i in 4:
			await get_tree().process_frame
		world.open_map()
		var map: ParkMap = world.park_map
		map._tab = ParkMap.Tab.PARK
		map._refresh()
		await _snap("map")
		map.close()
	get_tree().quit()
