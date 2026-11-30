extends Node
## Screenshots of the trail tales and trail meetings (TrailTales): Marian
## camped in Lyell Canyon waiting for you, tent pitched and stove going;
## Sparrow at the top of Donohue Pass; a packer on the trail at Glen Aulin
## passing on word of a tale; and the Journal's "On the trail" and the
## Logbook's "Trail stories".
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/trail_tales_shot.tscn


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _snap(dir: String, shot_name: String, frames := 20) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/trail_%s.png" % [dir, shot_name])


func _box() -> DialogueBox:
	for child in get_tree().root.get_children():
		if child is DialogueBox and not child.is_queued_for_deletion():
			return child
	return null


## Goes to [param region_id] in summer at [param hour] and stands you
## [param from] whoever [param key] is.
func _go(world: Node, region_id: String, key: String, hour: float, from: Vector2, meet := {}) -> TrailFigure:
	GameClock.year = 1
	GameClock.season = 1
	GameClock.day = 20
	await world.go_to_region(region_id, "arrival")
	GameClock.paused = true
	GameClock.minutes = int(hour * 60.0)
	GameClock._elapsed = 0.0
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	TrailTales.day_of = Friendship.today()
	TrailTales.out_today = meet
	TrailTales.changed.emit()
	for i in 10:
		await get_tree().physics_frame
	var figure: TrailFigure = null
	for node in world.region.entities.get_children():
		if node is TrailFigure and node.key == key:
			figure = node
	if figure:
		world.player.global_position = figure.global_position + from
		world.player.facing = Vector2i.UP
		world._camera().reset_smoothing()
	else:
		push_warning("%s is not out" % key)
	world.hud.message_label.modulate.a = 0.0
	return figure


## Talks to [param figure] until the line starting [param text] shows.
func _talk_to(world: Node, figure: TrailFigure, text: String) -> void:
	figure.interact(world.player)
	for i in 300:
		await get_tree().process_frame
		var box := _box()
		if box == null:
			continue
		box.reveal_all()
		if box._text_label and box._text_label.text.begins_with(text):
			return
		if i % 8 == 7:
			box.press()


func _close_box(world: Node) -> void:
	var box := _box()
	if box:
		box.close()
	world.player.can_act = true
	for i in 3:
		await get_tree().process_frame


func _ready() -> void:
	SaveManager.save_path = "user://trail_tales_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := _env("SHOT_DIR", "user://")
	for hub in ["glacier_point", "tuolumne_meadows", "wawona", "el_portal"]:
		Park.unlock_hub(hub)
	var today := 28 + 20

	# Lyell Canyon: Marian, camped by the river, waiting four days.
	TrailTales.tales = {"tin_box": {"ch": 1, "since": today - 5, "lead": "I'll walk down to Lyell Canyon and camp by the river a night or two."}}
	var marian := await _go(world, "lyell_canyon", "tale:tin_box", 10.0, Vector2(30, 70))
	await _snap(dir, "camped", 30)
	if marian:
		await _talk_to(world, marian, "There you are")
		await _snap(dir, "late", 6)
		await _close_box(world)

	# Donohue Pass at dawn: Sparrow, taped up, ready to go over.
	TrailTales.tales = {"one_more_pass": {"ch": 2, "since": today - 1, "lead": "Donohue Pass, early."}}
	var sparrow := await _go(world, "donohue_pass", "tale:one_more_pass", 6.5, Vector2(0, 40))
	if sparrow:
		await _talk_to(world, sparrow, "Cold!")
		await _snap(dir, "sparrow", 6)
		await _close_box(world)

	# Glen Aulin: a packer with word of the woman with the tin box.
	TrailTales.tales = {}
	TrailTales.heard = {}
	var lou := await _go(world, "glen_aulin", "meet:packer_string", 11.0, Vector2(0, 30), {"glen_aulin": "packer_string"})
	if lou:
		var tip := TrailTales.tip_for("packer_string", "glen_aulin")
		await _talk_to(world, lou, tip.left(20))
		await _snap(dir, "packer", 6)
		await _close_box(world)

	# The Journal and the Logbook.
	TrailTales.tales = {
		"tin_box": {"ch": 2, "since": today, "lead": "I'll go up over the top tomorrow, early, before the clouds build. To Donohue Pass. I'd like it if somebody was there."},
		"first_season": {"ch": 3, "since": today - 9, "lead": "I'll be back next summer."},
		"evies_letter": {"ch": 1, "since": today - 1, "lead": "Ask for Dusty at Merced Lake. He runs the mule string and he's been at this longer than anybody."}}
	TrailTales.heard = {"then_and_now": today}
	TrailTales.met = {"packer_string": 1, "ranger_permit_check": 2, "birder_nutcracker": 1, "pct_northbound": 1}
	Achievements.pending_toasts().clear()
	Perks.pending_toasts().clear()
	var journal: Journal = get_tree().get_first_node_in_group("journal")
	journal.open(Journal.Tab.JOURNAL)
	for i in 30:
		await get_tree().process_frame
	for label in journal._body.get_children():
		if label is Label and label.text == "On the trail":
			journal.scroll_by(int(label.position.y) - 8)
	await _snap(dir, "journal", 10)
	journal.show_tab(Journal.Tab.LOGBOOK)
	for i in 10:
		await get_tree().process_frame
	for label in journal._body.get_children():
		if label is Label and label.text.begins_with("Trail stories:"):
			journal.scroll_by(int(label.position.y) - 8)
	await _snap(dir, "logbook", 10)
	SaveManager.delete_save()
	get_tree().quit()
