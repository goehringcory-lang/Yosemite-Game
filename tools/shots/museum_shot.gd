extends Node
## Photographs the Yosemite Museum: its galleries, and its displays up close
## (MuseumView), each on the pages and in the states worth a look, into SHOT_DIR. Only SHOT_ONLY's
## exhibits (ids, comma separated) when it's set.
##
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/museum_shot.tscn

var _dir := ""


func _ready() -> void:
	SaveManager.save_path = "user://museum_shot_save.json"
	SaveManager.delete_save()
	_dir = OS.get_environment("SHOT_DIR")
	var only := OS.get_environment("SHOT_ONLY").split(",", false)
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(2)
	await world.go_to_region(Museum.REGION, "door")
	GameClock.minutes = 12 * 60
	if only.is_empty() or "room" in only: # each gallery, from its middle
		for spot: Array in [["people", Vector2(300, 480)], ["story", Vector2(1024, 480)], ["story_front", Vector2(1024, 700)], ["land", Vector2(1780, 480)]]:
			world.player.position = spot[1]
			await _wait(2.0)
			await _save("room_" + spot[0])
	var plates := {}
	for plate: InfoSign in world.region.find_children("*", "InfoSign", true, false):
		plates[plate.title] = plate
	for exhibit: Dictionary in Museum.exhibits():
		if exhibit.get("kind", "panel") == "sign" or (not only.is_empty() and not exhibit.id in only):
			continue
		if Museum.is_held(exhibit):
			continue
		var plate: InfoSign = plates[exhibit.sign]
		world.player.position = plate.position + Vector2(0, 26)
		var view := MuseumView.open(world.player, exhibit, plate.get_node("Display"))
		await _wait(0.9)
		for page in view.pages().size():
			view.show_page(page)
			await _wait(4.0 if exhibit.id in ["hetch_hetchy", "rockfall"] else (2.2 if view.kind() == "rings" else 1.0))
			var tag := "%s_%d" % [exhibit.id, page + 1]
			await _save(tag)
			if view.kind() == "quiz":
				view._choice = page % 3
			if view.use():
				await _wait(3.5 if view.kind() == "firefall" else 0.8)
				await _save(tag + "_used")
		await _shut(view)
		Museum.mark_seen(exhibit.id)
		if exhibit.id == "roads" and only.is_empty(): # a card partly filled
			Museum._open_card(null)
			await _wait(0.7)
			await _save("card_part")
			await _shut(get_tree().get_first_node_in_group("museum_view"))
	if only.is_empty() or "card" in only:
		for exhibit: Dictionary in Museum.countable():
			Museum.mark_seen(exhibit.id)
		Museum._open_card(null)
		await _wait(0.7)
		await _save("card_full")
	get_tree().quit()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shut(view: MuseumView) -> void:
	view.close()
	while is_instance_valid(view):
		await get_tree().process_frame


func _save(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, tag])
	print("shot ", tag)
