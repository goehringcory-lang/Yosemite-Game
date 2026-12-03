extends "res://tools/shots/travelers_shot.gd"
## Screenshots of Brian and Jenn Shoor, who run the May Lake High Sierra Camp
## (CampCrews.CREW_LINES): Brian in the dining tent before dinner and Jenn at
## the kitchen in the afternoon, each saying one of their own lines.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/shoor_shot.tscn

const BRIAN := "hsc_may_lake_manager"
const JEN := "hsc_may_lake_cook"


func _talk(world: Node, dir: String, id: String, shot_name: String) -> void:
	var walker := _walker(world, id)
	if walker == null:
		push_warning("%s not here" % id)
		return
	# stand just above them, so they show above the dialogue box
	_frame(world, [id], Vector2(0, -36))
	world.player.facing = Vector2i.DOWN
	await get_tree().process_frame
	# pick a seed whose line is one of their own, so the shot shows it
	var own: Array = CampCrews.CREW_LINES[id]
	for s in 500:
		walker._rng.seed = s
		walker._said = ""
		if walker.line_now() in own:
			walker._rng.seed = s
			walker._said = ""
			break
	walker.interact(world.player)
	for i in 120:
		await get_tree().process_frame
		for child in get_tree().root.get_children():
			if child is DialogueBox:
				child.reveal_all()
	Engine.time_scale = 1.0
	for i in 4:
		await get_tree().process_frame
	var xf := get_viewport().get_canvas_transform()
	print("  screen: player %s, %s %s" % [xf * world.player.global_position, id, xf * walker.global_position])
	get_viewport().get_texture().get_image().save_png("%s/shoor_%s.png" % [dir, shot_name])
	Engine.time_scale = 4.0
	for child in get_tree().root.get_children():
		if child is DialogueBox:
			child.close()
	for i in 10:
		await get_tree().process_frame


## Like _go, but at May Lake on a late-summer day.
func _go_late(world: Node, spawn: String, minutes: float) -> void:
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 22
	GameClock.minutes = floori(minutes)
	Weather.today()
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.2}
	await world.go_to_region("may_lake", spawn)
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.2}
	GameClock.paused = true
	GameClock.day = 22
	GameClock.minutes = floori(minutes)
	GameClock._elapsed = 0.0
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	Travelers.forget()
	for i in 30:
		await get_tree().physics_frame


func _ready() -> void:
	SaveManager.save_path = "user://shoor_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	Engine.time_scale = 4.0
	# the ladle shot's been offered already, so they say their own words
	QuestLog.mark_event("hsc_ladle_may_lake")
	await _go_late(world, HighSierraCamps.marker("may_lake", "camp"), 13 * 60 + 40)
	await _talk(world, dir, BRIAN, "brian")
	await _go_late(world, HighSierraCamps.marker("may_lake", "kitchen"), 13 * 60 + 15)
	await _talk(world, dir, JEN, "jen")
	SaveManager.delete_save()
	get_tree().quit()
