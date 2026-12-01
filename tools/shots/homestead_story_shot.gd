extends Node
## Photographs the homestead story in play: Lamon's note the first time you
## step into the cabin, a quest's homestead cards with the new kitchen
## garden twinkling in the yard, the cabin flagged on the map, and the
## homestead page of the journal. Needs a window (not --headless).
## Run: SHOT_DIR=/tmp/shots xvfb-run godot --path . res://tools/shots/homestead_story_shot.tscn


func _ready() -> void:
	SaveManager.save_path = "user://homestead_story_shot_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	GameClock.minutes = 10 * 60
	GameClock.season = GameClock.Season.SUMMER
	GameClock.paused = true
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	# day one: into the empty cabin, where Lamon's note is waiting
	await world.go_to_region(Cabin.ROOM_REGION, "door")
	await get_tree().create_timer(CabinPiece.NOTE_DELAY + 1.5).timeout
	await _shoot(world, world.player.global_position, dir, "homestead_1_note")
	world.hud.hide_info()
	# a season on: a few quests done, the latest brings a garden
	await world.go_to_region(Camp.REGION, "")
	for id: String in ["clark_register", "shop_guidebook", "lamon_orchard", "degnan_bread", "enid_press", "partner_apron", "leonard_belay"]:
		QuestLog.completed.append(id)
	Camp.residency_news()
	Camp.unseen.clear()
	Gear.add("rope")
	Gear.add("cam", 3)
	var quest := QuestLog.get_quest("enid_cooks_meadow")
	QuestLog.completed.append(quest.id)
	QuestLog.quest_completed.emit(quest)
	QuestLog.changed.emit()
	var garden := world.region.entities.get_node(CampPiece.node_name("kitchen_garden")) as Node2D
	var said := QuestLog._give_rewards(quest)
	await _frames(30)
	world.hud.show_message(said)
	await _shoot(world, garden.global_position + Vector2(-150, 30), dir, "homestead_2_new_garden")
	# the map flags the homestead while something there is new
	var map: Node = get_tree().get_first_node_in_group("park_map")
	map.open(world.region, world.player.global_position, false)
	await _frames(20)
	get_viewport().get_texture().get_image().save_png("%s/homestead_3_map.png" % dir)
	map.close()
	await _frames(5)
	# the journal's homestead page
	var journal: Journal = get_tree().get_first_node_in_group("journal")
	journal.open(Journal.Tab.JOURNAL)
	await _frames(10)
	var scroll := journal.find_children("*", "ScrollContainer", true, false)
	for s in scroll:
		(s as ScrollContainer).scroll_vertical = int(OS.get_environment("SHOT_SCROLL")) if OS.get_environment("SHOT_SCROLL") != "" else 0
	await _frames(10)
	get_viewport().get_texture().get_image().save_png("%s/homestead_4_journal.png" % dir)
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shoot(world: Node, at: Vector2, dir: String, shot_name: String) -> void:
	world.player.global_position = at
	world.player.get_node("Camera").reset_smoothing()
	await _frames(24)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, shot_name])
