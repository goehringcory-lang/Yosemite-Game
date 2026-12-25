extends Node
## Checks the Yosemite Museum's exhibits (Museum, MuseumView): every one in
## data/park/museum.json stands in the room and opens, the hands-on ones do
## their thing, panels held for tribal review stay covered and off the
## Museum card, the card fills and gives its pin once, it's all saved, and
## the words fit their panel at every Text size.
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
	# what the pictures need
	var gone := PackedStringArray()
	for e: Dictionary in Museum.exhibits():
		for page: Dictionary in [e] + e.get("pages", []):
			var look: Variant = page.get("picture")
			if look is Dictionary:
				if look.has("view") and VistaPicture.facts(look.view).is_empty():
					gone.append("%s (%s)" % [e.id, look.view])
				if look.has("art") and not ResourceLoader.exists(MuseumView.ART % look.art):
					gone.append("%s (%s)" % [e.id, look.art])
				if look.has("id") and Portraits.for_id(look.id) == null:
					gone.append("%s (%s)" % [e.id, look.id])
			if page.has("stage") and not ResourceLoader.exists(MuseumView.ART % ("glacier_%d" % int(page.stage))):
				gone.append("%s stage %d" % [e.id, page.stage])
			if page.has("rock") and not ResourceLoader.exists(MuseumView.ART % ("rock_" + str(page.rock))):
				gone.append("%s %s" % [e.id, page.rock])
	check(gone.is_empty(), "every picture is there %s" % ", ".join(gone))


## A panel waiting on tribal review shows only its cover.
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
		check(not (e.get("review", "") == "tribal" and e.get("reviewed", false) == false and not Museum.is_held(e)), "%s: nothing unreviewed is uncovered" % e.sign)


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
		match view.kind():
			"firefall":
				await _press("interact")
				check(view._fall >= 0.0, "the button lets the fire fall")
			"rock":
				await _press("interact")
				check(view._near_to == 1.0, "a glass goes over the rock")
			"stereo":
				await _press("interact")
				check(view._looking, "you look into the stereoscope")
				await _press("ui_right")
				check(view.page == 1 and not view._looking, "and change the card")
			"quiz":
				check(not view._text.text.contains(view.this_page().text), "the answer is under the flap")
				await _press("ui_down")
				await _press("interact")
				check(view.answers.get(0, "") == "myth", "the second answer is Myth")
				check(view._text.text == view.this_page().text, "the flap lifts on the answer")
			"glacier", "rings":
				var before := view.this_page()
				await _press("ui_right")
				check(view.page == 1 and view.this_page() != before, "%s: moves through time" % e.sign)
			"panel":
				await _press("interact")
				check(view.page == mini(1, view.pages().size() - 1), "%s: turns the page" % e.sign)
		view.close()
		while is_instance_valid(view):
			await get_tree().process_frame
		check(world.player.can_act and not GameClock.paused, "%s: and step back" % e.sign)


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


## Every page's words end above the prompts, at each Text size.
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
					view.answers[page] = "fact"
					view._words()
				var words := view._text.get_rect()
				words.size.y = view._text.get_combined_minimum_size().y
				if words.end.y > MuseumView.PANEL.size.y - 22.0:
					over.append("%s %d (%.0f at %.2f)" % [e.id, page + 1, words.end.y, size_])
			view.free()
			await get_tree().process_frame
	Settings.text_size = Settings.TextSize.NORMAL
	check(over.is_empty(), "the words fit the panel %s" % ", ".join(over))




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
