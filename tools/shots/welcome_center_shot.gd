extends Node
## Takes pictures of the Valley Welcome Center: the room with Ranger Rosa
## Delgado at the desk, talking with her, and the map screen (HikePlanner).
## Needs a window (not --headless). Environment:
##   SHOT_ONLY   comma-separated (default all): room, menu, questions, board, picks,
##               or planner:HIKE_ID (close up), park:HIKE_ID (the whole park)
##   SHOT_SEASON 0 spring .. 3 winter (default 1)
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_TEXT   the Text size setting (0, 1 or 2)
## Run: SHOT_DIR=/tmp/shots xvfb-run -a godot --path . --resolution 960x540
##        res://tools/shots/welcome_center_shot.tscn

const ALL := "room,menu,questions,board,picks,planner:nevada_fall,planner:half_dome,park:cathedral_lakes"

var _world: Node


func _ready() -> void:
	SaveManager.save_path = "user://welcome_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	Settings.prompts = Settings.Prompts.KEYBOARD
	if OS.get_environment("SHOT_TEXT") != "":
		Settings.text_size = int(OS.get_environment("SHOT_TEXT"))
	_world = load("res://scenes/world/world.tscn").instantiate()
	add_child(_world)
	await _frames(3)
	GameClock.paused = true
	GameClock.season = int(OS.get_environment("SHOT_SEASON")) if OS.get_environment("SHOT_SEASON") != "" else 1
	GameClock.day = 10
	GameClock.minutes = 11 * 60
	await _world.go_to_region("welcome_center", "door")
	await _frames(40)
	var player: Player = _world.player
	player.global_position = _world.region.to_global(Vector2(480, 216))
	player.set("facing", Vector2i.UP)
	await _frames(20)
	var only := OS.get_environment("SHOT_ONLY")
	for shot in (only if only != "" else ALL).split(","):
		await _take(shot, player)
	SaveManager.delete_save()
	get_tree().quit()


func _take(shot: String, player: Player) -> void:
	var ranger: WelcomeRanger = _world.region.entities.get_node("RangerRosa")
	match shot.get_slice(":", 0):
		"room":
			await _save(shot)
		"menu", "questions":
			var box := DialogueBox.open(player)
			if shot == "menu":
				ranger._desk(box, player)
			else:
				ranger._questions(box, WelcomeDesk.subjects()[3])
			await _frames(5)
			box.reveal_all()
			await _frames(5)
			await _save(shot)
			box.queue_free()
			player.can_act = true
		"board":
			_world.region.entities.get_node("ConditionsBoard").interact(player)
			await _frames(30)
			await _save(shot)
			get_tree().call_group("hud", "hide_info")
			await _frames(20)
		"picks":
			var picks := HikePlanner.open(player, WelcomeDesk.suggest("half", "views"))
			await get_tree().create_timer(1.2).timeout
			await _save(shot)
			picks.close()
			await _frames(3)
		_:
			var h := WelcomeDesk.hike(shot.get_slice(":", 1))
			var view := HikePlanner.open(player)
			for i in view._tabs.size():
				if view._tabs[i][0] == h.area:
					view.tab = i
			view.whole_park = shot.begins_with("park")
			view._select(view.listed().find(h))
			await get_tree().create_timer(1.2).timeout
			await _save(shot.replace(":", "_"))
			view.close()
			await _frames(3)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(shot: String) -> void:
	await RenderingServer.frame_post_draw
	var dir := OS.get_environment("SHOT_DIR")
	get_viewport().get_texture().get_image().save_png((dir if dir != "" else "user://").path_join("welcome_%s.png" % shot))
	print("shot ", shot)
