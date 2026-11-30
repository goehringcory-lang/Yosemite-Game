extends Node
## Screenshots of the High Sierra Camps' festivals (Festivals.CAMP_FESTIVALS,
## CampFestivalSite): Megatron going up at Glen Aulin and finished on the
## night, Sunrise Prom with the dance choice, the Merced Lake Beach Party and
## Space Camp at Vogelsang, and the journal's camps calendar.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/camp_festivals_shot.tscn
## SHOT_ONLY=<festival id> takes just that one.


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _snap(dir: String, shot_name: String, frames := 20) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/festival_%s.png" % [dir, shot_name])


## Goes to [param id]'s camp on [param day] of its season at [param hour],
## and stands you [param from] the middle of its dressing.
func _go(world: Node, id: String, hour: float, from: Vector2, day := -1) -> CampFestivalSite:
	var festival := Festivals.get_festival(id)
	GameClock.year = 1
	GameClock.season = festival.season
	GameClock.day = festival.day if day < 0 else day
	GameClock.minutes = int(hour * 60.0)
	await world.go_to_region(HighSierraCamps.region_of(festival.camp), HighSierraCamps.marker(festival.camp, "camp"))
	GameClock.paused = true
	GameClock.minutes = int(hour * 60.0)
	GameClock._elapsed = 0.0
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	for i in 30:
		await get_tree().physics_frame
	var field: CampFestivalField = null
	for child in world.get_children():
		if child is CampFestivalField:
			field = child
	field.refresh()
	var site := field.site
	if site:
		world.player.global_position = site.global_position + from
		world.player.facing = Vector2i.UP
		world._camera().reset_smoothing()
	else:
		push_warning("%s isn't set up" % id)
	world.hud.message_label.modulate.a = 0.0
	return site


func _box() -> DialogueBox:
	for child in get_tree().root.get_children():
		if child is DialogueBox and not child.is_queued_for_deletion():
			return child
	return null


func _ready() -> void:
	SaveManager.save_path = "user://camp_festivals_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	var only := _env("SHOT_ONLY", "")
	Park.unlock_hub("tuolumne_meadows")

	if only in ["", "megatron"]:
		await _go(world, "megatron", 13.0, Vector2(0, 90), 5)
		await _snap(dir, "megatron_building", 30)
		Festivals.attended["megatron"] = 1
		await _go(world, "megatron", 19.6, Vector2(0, 96))
		await _snap(dir, "megatron_night", 40)
		Festivals.attended.erase("megatron")
	if only in ["", "sunrise_prom"]:
		await _go(world, "sunrise_prom", 20.4, Vector2(0, 104))
		await _snap(dir, "sunrise_prom", 40)
		# the dance: who will you ask?
		Inventory.add(Festivals.CORSAGE, 1)
		var box := DialogueBox.open(world.player)
		world.player.can_act = false
		Festivals.camp_talk(box, "hsc_sunrise_manager")
		for i in 300:
			await get_tree().process_frame
			if not box._options.is_empty():
				break
			box.reveal_all()
			if i % 12 == 11:
				box.press()
		await _snap(dir, "prom_dance", 6)
		box.press(false)
		for i in 120:
			await get_tree().process_frame
			box.reveal_all()
			if i % 12 == 11:
				box.press()
		box.close()
		world.player.can_act = true
	if only in ["", "beach_party"]:
		await _go(world, "beach_party", 17.5, Vector2(0, 92))
		await _snap(dir, "beach_party", 40)
	if only in ["", "space_camp"]:
		await _go(world, "space_camp", 20.6, Vector2(0, 104))
		await _snap(dir, "space_camp", 40)
	if only in ["", "journal"]:
		GameClock.season = 1
		GameClock.day = 10
		var journal: Journal = get_tree().get_first_node_in_group("journal")
		journal.open(Journal.Tab.JOURNAL)
		for i in 30:
			await get_tree().process_frame
		for label in journal._body.get_children():
			if label is Label and label.text == "High Sierra Camps calendar":
				journal.scroll_by(int(label.position.y) - 8)
		await _snap(dir, "journal", 10)
	SaveManager.delete_save()
	get_tree().quit()
