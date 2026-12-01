extends Node
## Photographs every page of the Journal partway through a game: a few
## quests done, plants pressed, animals logged, routes sent, fish landed,
## a vista and some landmarks. One picture per tab (and per chapter where a
## tab has chapters), plus SHOT_PAGES screenfuls further down each.
## Needs a window (not --headless). Environment:
##   SHOT_DIR    folder for the PNGs (default user://)
##   SHOT_PAGES  extra screenfuls to scroll and shoot on each page (default 0)
##   SHOT_PAD    1 to show gamepad prompts
## Run: SHOT_DIR=/tmp/shots xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . res://tools/shots/journal_shot.tscn


func _ready() -> void:
	SaveManager.save_path = "user://journal_shot_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(2)
	GameClock.minutes = 11 * 60
	GameClock.season = GameClock.Season.SUMMER
	GameClock.paused = true
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var pages := int(OS.get_environment("SHOT_PAGES"))
	if OS.get_environment("SHOT_PAD") == "1":
		Settings.prompts = Settings.Prompts.GAMEPAD
	await world.go_to_region("curry_village", "arrival")
	await _frames(12)
	_progress()
	await _frames(4)
	world.hud.message_label.modulate.a = 0.0
	var journal: Journal = get_tree().get_first_node_in_group("journal")
	for tab in Journal.Tab.size():
		journal.open(tab as Journal.Tab)
		for chapter in maxi(1, journal.chapter_count()):
			journal.show_chapter(chapter)
			await _frames(10)
			var shot := "journal_%d_%s" % [tab, Journal.TAB_NAMES[tab].to_snake_case()]
			if journal.chapter_count() > 1:
				shot += "_%d_%s" % [chapter, journal.chapter_name(chapter).to_snake_case()]
			_save(dir, shot)
			for page in pages:
				journal.scroll_by(int(journal._scroll.size.y) - Journal.SCROLL_STEP)
				await _frames(6)
				_save(dir, "%s_p%d" % [shot, page + 1])
	journal.close()
	get_tree().quit()


## A believable middle of the game: a season or so in.
func _progress() -> void:
	for id: String in ["clark_register", "shop_guidebook", "lamon_orchard", "degnan_bread", "enid_press", "partner_apron", "leonard_belay", "enid_cooks_meadow"]:
		if QuestLog.get_quest(id) != null and not QuestLog.is_completed(id):
			QuestLog.completed.append(id)
	Backcountry.mark(Guidebook.ABILITY)
	QuestLog.unlocks.append(Herbarium.ABILITY)
	for id: String in ["swan_slab", "firefall_slab", "glacier_point_apron"]:
		var route: RouteData = load("res://data/routes/%s.tres" % id)
		var state := ClimbState.new(route, 8)
		state.falls = 1
		state.minutes = 120
		Achievements.sent(route, state)
		QuestLog.record_climb(id)
	var rod: Fishing = Fishing.new()
	add_child(rod)
	for spec: Array in [["rainbow_trout", 11, false], ["brown_trout", 19, true]]:
		var one := Fishing.get_fish(spec[0]).duplicate()
		one["length"] = spec[1]
		one["trophy"] = spec[2]
		rod.land(one)
	rod.free()
	for id in ["stellers_jay", "robin", "quail", "mule_deer", "mountain_chickadee", "western_gray_squirrel"]:
		if not FieldLog.get_animal(id).is_empty():
			FieldLog.spot(id, true)
	var plants := 0
	for plant: Dictionary in Herbarium.PLANTS:
		if plants >= 9:
			break
		if plant.get("rarity", 0) == 0:
			Herbarium.pressed[plant.id] = {"where": "Cook's Meadow", "date": ""}
			plants += 1
	var landmarks := 0
	for landmark: Dictionary in Landmarks.all():
		if landmarks < 6:
			Landmarks.sighted[landmark.id] = "Tunnel View"
		landmarks += 1
	Camp.unseen.clear()
	Achievements.pending_toasts().clear()
	Perks.pending_toasts().clear()
	QuestLog.changed.emit()


func _save(dir: String, shot_name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, shot_name])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
