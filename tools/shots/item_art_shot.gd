extends Node
## Pictures of the item art where the player sees it: the Backpack on its cream
## paper, the gear tab, pickup cards, and things lying on the ground.
##   SHOT_DIR  folder for the PNGs (default user://)
## Run: SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/item_art_shot.tscn


func _ready() -> void:
	SaveManager.save_path = "user://item_art_shot_save.json"
	SaveManager.delete_save()
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	NewGame.reset()
	GameClock.minutes = 11 * 60
	GameClock.paused = true
	await world.go_to_region("yosemite_village", "sar_site")
	for i in 20:
		await get_tree().process_frame
	for id: String in ["wild_strawberry", "blue_elderberries", "morel_mushroom", "brook_trout", "sack_lunch", "lamon_apple", "trail_mix", "chocolate_bar", "king_cobra", "rounds_page_sunrise", "rusty_piton", "enamel_cup", "faded_letter", "golden_spatula"]:
		Inventory.add(id, 2)
	for gear: GearData in Gear.GEAR:
		Gear.owned[gear.id] = 1
	for node: Node in get_tree().get_nodes_in_group("first_day"):
		node.set("visible", false)
	await _wait(20)
	await _snap(dir, "toasts")
	await _wait(400)
	var player: Player = world.player
	var region: Node = world.get_node_or_null("Region")
	var ids := ["wild_strawberry", "morel_mushroom", "sierra_onion", "thimbleberry", "black_oak_acorn"]
	for i in ids.size():
		var s := Sprite2D.new()
		s.texture = ItemArt.world(ItemDB.get_item(ids[i]).icon)
		s.position = player.global_position + Vector2(-80 + i * 40, 36)
		world.add_child(s)
	await _wait(5)
	await _snap(dir, "ground")
	var journal := get_tree().get_first_node_in_group("journal")
	journal.open(journal.Tab.BACKPACK)
	await _wait(15)
	await _snap(dir, "backpack")
	# further down the pack: food, dishes and story things
	for i in 4:
		journal._cursor = mini(20 + i * 18, journal._slots.size() - 1)
		journal._refresh_cursor()
		await _wait(12)
		await _snap(dir, "backpack_%d" % i)
	journal.close()
	GearTentView.open(player)
	await _wait(90)
	await _snap(dir, "gear_tent")
	SaveManager.delete_save()
	get_tree().quit()


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _snap(dir: String, shot_name: String) -> void:
	await _wait(3)
	get_viewport().get_texture().get_image().save_png("%s/items_%s.png" % [dir, shot_name])
