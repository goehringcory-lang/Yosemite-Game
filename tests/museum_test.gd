extends Node
## Checks the Yosemite Museum's exhibits (Museum, MuseumDisplay, MuseumView):
## every one in data/park/museum.json stands in the room as a display of its
## own, the view moves in on it and back with all of it in sight, the hands-on
## ones do their thing, held exhibits stay covered and off
## the Museum card, the card fills and gives its pin once, it's all saved,
## and the words fit their caption at every Text size.
## Run: godot --headless --path . res://tests/museum_test.tscn
## Exit code is the number of failed checks.

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://museum_test_save.json"
	SaveManager.delete_save()
	Engine.time_scale = 10.0
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await _frames(3)
	Museum.start_new_game()
	await world.go_to_region(Museum.REGION, "door")
	var signs := {}
	for plate: InfoSign in world.region.find_children("*", "InfoSign", true, false):
		signs[plate.title] = plate
	_check_data(signs)
	await _check_held(signs)
	await _check_open(signs)
	await _check_card(signs)
	_check_save()
	await _check_words()
	SaveManager.delete_save()
	print("museum test: %d failed" % failures)
	get_tree().quit(failures)


func _check_data(signs: Dictionary) -> void:
	var missing := PackedStringArray()
	var loose := PackedStringArray()
	for e: Dictionary in Museum.exhibits():
		if not signs.has(e.sign):
			missing.append(e.id)
		elif not signs[e.sign].read_instead.is_valid():
			loose.append(e.id)
	check(missing.is_empty(), "every exhibit stands in the room %s" % ", ".join(missing))
	check(loose.is_empty(), "every exhibit opens %s" % ", ".join(loose))
	check(signs.has(Museum.DESK), "the stamp desk is by the door")
	for gallery: Dictionary in Museum.galleries():
		check(Museum.countable(gallery.id).size() >= 2, "%s has exhibits to stamp" % gallery.name)
	# a display each, with nothing missing from what it shows
	var bare := PackedStringArray()
	var gone := PackedStringArray()
	var astray := PackedStringArray()
	for e: Dictionary in Museum.exhibits():
		if e.get("kind", "panel") == "sign" or not signs.has(e.sign):
			continue
		var display := signs[e.sign].get_node_or_null("Display") as MuseumDisplay
		if Museum.is_held(e):
			check(display == null, "%s: nothing moves under the cloth" % e.sign)
			continue
		var own: String = signs[e.sign].get_node("Sprite").texture.resource_path
		if display == null or not own.ends_with("exhibit_%s.png" % e.id):
			bare.append(e.id)
			continue
		for i in e.pages.size():
			display.page = i
			var spot := display.spot(e.pages[i])
			if not Rect2(Vector2.ZERO, display.size).has_point(spot.at):
				astray.append("%s %d" % [e.id, i + 1])
		display.page = -1
		var shows: Array = (MuseumDisplay.TURNS.get(e.id, [[]])[0] as Array).duplicate()
		for states: Array in MuseumDisplay.PAGES.get(e.id, []):
			shows.append_array(states)
		if e.id == "stereo":
			for i in 4:
				shows.append("stereo_%d_one" % i)
		for state: String in shows:
			if state != "" and not ResourceLoader.exists(MuseumDisplay.ART % state):
				gone.append(state)
			elif state != "" and (load(MuseumDisplay.ART % state) as Texture2D).get_size() != display.size:
				gone.append(state + " (another size)")
	check(bare.is_empty(), "every exhibit has a display of its own %s" % ", ".join(bare))
	check(gone.is_empty(), "every picture is there %s" % ", ".join(gone))
	check(astray.is_empty(), "the lamp falls on the display %s" % ", ".join(astray))


## A held exhibit shows only its cover; one shown before review says so.
func _check_held(signs: Dictionary) -> void:
	var held := Museum.exhibits().filter(func(e: Dictionary) -> bool: return Museum.is_held(e))
	for e: Dictionary in held:
		var plate: InfoSign = signs[e.sign]
		check(plate.text == Museum.cover().text, "%s: its sign carries the cover's words" % e.sign)
		check(plate.prompt_instead.call() == "Look: Covered panel", "%s: covered" % e.sign)
		plate.interact(world.player)
		await _frames(3)
		check(_view() == null and not Museum.seen.has(e.id), "%s: doesn't open, and doesn't count" % e.sign)
		check(not e in Museum.countable(), "%s: not on the card" % e.sign)
	for e: Dictionary in Museum.exhibits():
		if e.get("review", "") == "tribal" and not e.get("reviewed", false) and not Museum.is_held(e):
			check(e.has("shown_by"), "%s: shown before tribal review, and the data says who chose to" % e.sign)


func _check_open(signs: Dictionary) -> void:
	for e: Dictionary in Museum.countable():
		(signs[e.sign] as InfoSign).interact(world.player)
		await _frames(2)
		check(Museum.seen.has(e.id), "%s: read" % e.sign)
		var view := _view()
		if e.get("kind", "panel") == "sign":
			check(view == null, "%s: a plain sign" % e.sign)
			continue
		if view == null:
			check(false, "%s: opens" % e.sign)
			continue
		check(not world.player.can_act and GameClock.paused, "%s: you stand still at it" % e.sign)
		var display := view._display
		check(display != null and display.page == 0 and get_viewport().get_camera_2d() == view._camera, "%s: the view moves in on it" % e.sign)
		# all of it (but its foot) over the caption
		var zoom: float = MuseumView.CLOSE if display.size.y <= UiScale.SCREEN.y - view._panel.size.y else MuseumView.CLOSE_TALL
		var top := view._camera_to.y - UiScale.SCREEN.y / zoom
		var foot := top + (UiScale.SCREEN.y - view._panel.size.y) * 2.0 / zoom
		check(display.global_position.y >= top - 4.0 and display.global_position.y + display.size.y <= foot + 12.0, "%s: and all of it shows over its caption" % e.sign)
		match view.kind():
			"firefall":
				await _press("interact")
				check(display._fall >= 0.0, "the button lets the fire fall")
			"rock":
				await _press("interact")
				check(display._near_to == 1.0, "a lens goes over the rock")
			"stereo":
				await _press("interact")
				check(display.state() == "stereo_0_one", "you look into the stereoscope")
				await _press("ui_right")
				check(view.page == 1 and display.state() == "stereo_1", "and change the card")
			"quiz":
				check(not view._text.text.contains(view.this_page().text), "the answer is under the flap")
				await _press("ui_right")
				await _press("interact")
				check(view.answers.get(0, "") == "myth", "the second answer is Myth")
				check(view._text.text == view.this_page().text and display.lifted.has(0), "the flap lifts on the answer")
			"glacier", "rings":
				var before := view.this_page()
				await _press("ui_right")
				check(view.page == 1 and view.this_page() != before and display.page == 1, "%s: moves through time" % e.sign)
			"panel":
				await _press("interact")
				check(view.page == mini(1, view.pages().size() - 1), "%s: turns the page" % e.sign)
		view.close()
		while is_instance_valid(view):
			await get_tree().process_frame
		await get_tree().process_frame
		check(world.player.can_act and not GameClock.paused and display.page == -1
			and get_viewport().get_camera_2d() == world.player.get_node("Camera"), "%s: and step back" % e.sign)


func _check_card(signs: Dictionary) -> void:
	check(Museum.is_complete(), "every stamp is on the card")
	var had := Inventory.count("museum_pin")
	var desk: InfoSign = signs[Museum.DESK]
	for i in 2:
		desk.interact(world.player)
		await _frames(2)
		check(_view() != null and _view().kind() == "card", "the desk shows the card")
		check(Inventory.count("museum_pin") == had + 1, "one pin for a full card")
		var view := _view()
		view.close()
		while is_instance_valid(view):
			await get_tree().process_frame
	check(Wardrobe.WEARABLES.has("museum_pin") and ItemDB.get_item("museum_pin") != null, "a pin you can wear")


func _check_save() -> void:
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Museum.save_data()))
	Museum.start_new_game()
	check(Museum.seen.is_empty() and not Museum.rewarded, "a new game has an empty card")
	Museum.load_data(saved)
	check(Museum.is_complete() and Museum.rewarded, "a saved card keeps its stamps")


## Every page's words end above the prompts, at each Text size, and leave
## most of the screen to the display.
func _check_words() -> void:
	var over := PackedStringArray()
	for step in [Settings.TextSize.NORMAL, Settings.TextSize.LARGE, Settings.TextSize.LARGEST]:
		Settings.text_size = step
		var size_ := UiText.scale()
		for e: Dictionary in Museum.exhibits():
			if e.get("kind", "panel") == "sign":
				continue
			var view := MuseumView.open(world.player, e)
			for page in view.pages().size():
				view.show_page(page)
				if view.kind() == "quiz":
					view.answers = {page: "fact"}
					view._words()
				var words := view._text.get_rect()
				words.size.y = view._text.get_combined_minimum_size().y
				if words.end.y > view._panel.size.y - 18.0 or view._panel.size.y > 140.0:
					over.append("%s %d (%.0f at %.2f)" % [e.id, page + 1, words.end.y, size_])
			view.free()
			await get_tree().process_frame
	Settings.text_size = Settings.TextSize.NORMAL
	check(over.is_empty(), "the words fit the caption %s" % ", ".join(over))




func _view() -> MuseumView:
	for view: MuseumView in get_tree().get_nodes_in_group("museum_view"):
		if view.is_open():
			return view
	return null


func _press(action: String) -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
