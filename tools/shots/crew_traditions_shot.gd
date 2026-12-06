extends Node
## Screenshots of the High Sierra Camp crews' traditions (CrewTraditions):
## the after-party at Merced Lake, the Fletcher Creek Classic's field and a
## point of it, the sack-lunch table and the line, the closing string at
## Glen Aulin and loading it, Pip setting off from Sunrise, and Lupe ready
## to run at Vogelsang. Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/crew_traditions_shot.tscn
## SHOT_ONLY=classic,pack (names, comma separated) takes just those.

func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


var _dir := ""
var _only: PackedStringArray = []


func _wants(shot_name: String) -> bool:
	return _only.is_empty() or _only.has(shot_name)


func _snap(shot_name: String, frames := 30) -> void:
	for i in frames:
		await get_tree().process_frame
		for child in get_tree().root.get_children():
			if child is DialogueBox:
				child.reveal_all()
	get_viewport().get_texture().get_image().save_png("%s/crew_%s.png" % [_dir, shot_name])
	print("shot ", shot_name)


func _set_time(season: int, day: int, minutes: int) -> void:
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = minutes
	GameClock._elapsed = 0.0
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)


func _field(world: Node) -> CrewTraditionsField:
	for child in world.get_children():
		if child is CrewTraditionsField:
			return child
	return null


func _site(world: Node) -> CrewTraditionSite:
	var field := _field(world)
	for i in 60:
		await get_tree().physics_frame
		if field:
			field.refresh()
			if field.site and is_instance_valid(field.site) and field.site.is_inside_tree():
				return field.site
	return null


## Goes to [param camp] on [param season] [param day] at [param minutes],
## stands the player [param below] the tradition's site, and snaps it.
func _at(world: Node, camp: String, season: int, day: int, minutes: int, shot_name: String, below := Vector2(0, 120)) -> CrewTraditionSite:
	_set_time(season, day, minutes)
	await world.go_to_region(HighSierraCamps.region_of(camp), HighSierraCamps.marker(camp, "dining_tent"))
	GameClock.paused = true
	_set_time(season, day, minutes)
	var site := await _site(world)
	if site == null:
		print("no site for ", shot_name)
		return null
	var player: Player = world.player
	player.global_position = site.global_position + below
	player.facing = Vector2i.UP
	world._camera().reset_smoothing()
	await _snap(shot_name, 60)
	return site


func _clear_boxes() -> void:
	for child in get_tree().root.get_children():
		if child is DialogueBox:
			child.queue_free()


func _ready() -> void:
	SaveManager.save_path = "user://crew_traditions_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	_dir = _env("SHOT_DIR", "user://")
	var only := _env("SHOT_ONLY", "")
	if only != "":
		_only = only.split(",")
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.year = 1
	var beach := Festivals.get_festival("beach_party")
	var megatron := Festivals.get_festival("megatron")
	var prom := Festivals.get_festival("sunrise_prom")
	var space := Festivals.get_festival("space_camp")
	if _wants("after_party"):
		var site := await _at(world, "merced_lake", beach.season, beach.day, 22 * 60 + 30, "after_party", Vector2(0, 130))
		if site and not site.hands.is_empty():
			var player: Player = world.player
			player.global_position = site.hands[3].global_position + Vector2(0, 28)
			world._camera().reset_smoothing()
			site.hands[3].interact(player)
			await _snap("after_party_talk", 60)
			_clear_boxes()
			player.can_act = true
	if _wants("classic"):
		await _at(world, "merced_lake", beach.season, beach.day, 13 * 60 + 30, "classic_field", Vector2(0, 120))
		var screen: UltimateScreen = load("res://scripts/traditions/ultimate_screen.gd").new()
		screen.setup("merced_lake", 5)
		get_tree().root.add_child(screen)
		await get_tree().process_frame
		# a few seconds of play, the bot at the stick
		for i in 150:
			var input := screen.game.bot_input()
			screen.game.stick = input.stick
			if input.press:
				screen.game.press()
			screen.game.step(1.0 / 30.0)
		screen.set_process(false)
		await _snap("classic_game", 10)
		screen.queue_free()
	if _wants("sandwiches"):
		await _at(world, "merced_lake", beach.season, beach.day + 1, 5 * 60 + 40, "sandwich_table", Vector2(0, 70))
		var screen: SandwichScreen = load("res://scripts/traditions/sandwich_screen.gd").new()
		screen.setup(5 * 60 + 40, 7 * 60 + 30, 4)
		get_tree().root.add_child(screen)
		await get_tree().process_frame
		var line := screen.line
		for k in 30:
			var want := SandwichLine.bin_index(line.wants_next())
			line.move(signi(want - line.cursor))
			if line.cursor == want and k < 26:
				line.press()
		line.step(22.0)
		screen.set_process(false)
		screen._canvas.queue_redraw()
		await _snap("sandwich_line", 10)
		screen.queue_free()
	if _wants("pack"):
		await _at(world, "glen_aulin", megatron.season, megatron.day + 1, 7 * 60 + 30, "pack_string", Vector2(0, 120))
		var screen: PackScreen = load("res://scripts/traditions/pack_screen.gd").new()
		screen.setup(3)
		get_tree().root.add_child(screen)
		await get_tree().process_frame
		var load_ := screen.packing
		for k in 9:
			load_.cursor = load_.home_side() if k != 7 else 6
			load_.press()
		load_.cursor = 5
		screen._canvas.queue_redraw()
		await _snap("pack_load", 10)
		screen.queue_free()
	if _wants("walks"):
		await _at(world, "sunrise", prom.season, prom.day + 1, 7 * 60, "pip_back_way", Vector2(0, 60))
		await _at(world, "vogelsang", space.season, space.day + 1, 2 * 60 + 30, "lupe_breakfast_run", Vector2(0, 60))
	SaveManager.delete_save()
	get_tree().quit()
