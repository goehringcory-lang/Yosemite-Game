extends Node
## Saves a picture of the slackline screen's setting for each area: your own
## line rigged between two trees there, mid-walk. Needs a window (not
## --headless). Environment:
##   SHOT_REGIONS comma-separated area ids (default: a spread of terrains)
##   SHOT_HOURS   comma-separated game hours (default 12)
##   SHOT_SEASON  0-3, spring..winter (default current)
##   SHOT_CAMP    1 to shoot the Camp 4 lines instead (SHOT_LINE short|camp4|long)
##   SHOT_DIR     folder for the PNGs (default user://)
## Run: SHOT_REGIONS=mirror_lake,tuolumne_meadows godot --path . res://tools/shots/slackline_scenery_shot.tscn

const DT := 1.0 / 60.0
const DEFAULT_REGIONS := "yosemite_village,ahwahnee_meadow,mirror_lake,mariposa_grove,tuolumne_meadows,glacier_point,tenaya_lake,donohue_pass"


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	SaveManager.save_path = "user://slackline_scenery_save.json"
	Inventory.start_new_game()
	QuestLog.start_new_game()
	Perks.start_new_game()
	GameClock.paused = true
	QuestLog.unlocks.append(SlacklineMinigame.WON)
	if OS.get_environment("SHOT_SEASON") != "":
		GameClock.season = int(OS.get_environment("SHOT_SEASON"))
	for hour in _env("SHOT_HOURS", "12").split(","):
		GameClock.minutes = int(hour) * 60
		if _env("SHOT_CAMP", "0") == "1":
			await _shoot("", hour, true)
		else:
			for id in _env("SHOT_REGIONS", DEFAULT_REGIONS).split(","):
				await _shoot(id, hour, false)
	get_tree().quit()


func _shoot(id: String, hour: String, camp: bool) -> void:
	var game: SlacklineMinigame = load("res://scripts/slackline/slackline_minigame.gd").new()
	var line := {}
	if not camp:
		line = SlacklineState.travel_line(20, id)
		line["region"] = id
		line["hub"] = ""
		# the trees the line is strung between: the area's commonest, or SHOT_TREES ("lodgepole pine,giant sequoia")
		var names := {"ponderosa": "ponderosa pine", "oak": "black oak", "cedar": "incense cedar", "fir": "white fir", "jeffrey": "Jeffrey pine",
			"lodgepole": "lodgepole pine", "sequoia": "giant sequoia", "cottonwood": "black cottonwood", "aspen": "quaking aspen",
			"whitebark": "whitebark pine", "hemlock": "mountain hemlock", "juniper": "Sierra juniper", "graypine": "gray pine"}
		var trees: Dictionary = SlacklineScenery.profile_for(id).terrain.trees
		var top: String = trees.keys()[0]
		line["trees"] = [names[top], names[top]]
		if OS.get_environment("SHOT_TREES") != "":
			line["trees"] = OS.get_environment("SHOT_TREES").split(",")
	game.setup(5, line)
	add_child(game)
	await get_tree().process_frame
	if camp:
		game.begin(_env("SHOT_LINE", "camp4"))
	game.go()
	_walk_to(game, float(_env("SHOT_AT", "0.45")))
	# let the place come alive for a while: birds, hikers, someone stopping to watch
	for i in int(float(_env("SHOT_LIFE", "14")) / DT):
		game._life.update(DT)
	game._popups.clear()
	game.set_process(false)
	game._canvas.queue_redraw()
	await _frames(4)
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/slack_%s_%s.png" % [_env("SHOT_DIR", "user://"), id if id != "" else "camp4", hour])
	game.queue_free()
	await get_tree().process_frame


func _walk_to(game: SlacklineMinigame, to: float) -> void:
	var s := game.state
	for i in int(200.0 / DT):
		s.step(DT, clampf(-(s.lean * 2.5 + s.lean_speed * 0.8), -1.0, 1.0), 1.0)
		game._balance.step(DT, s, game._ahead())
		for e in s.take_events():
			game._on_event(e)
		if s.progress >= to or s.status != SlacklineState.Status.WALKING:
			break
	game._shown_score = s.score
	game._move(DT)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
