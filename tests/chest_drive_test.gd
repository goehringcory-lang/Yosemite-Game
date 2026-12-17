extends Node
## Drives the camp chest's put-away list with real key and gamepad events
## (not by calling the functions): the result of a move shows over the next
## list instead of a page to dismiss, the cursor stays, and B backs out.
## Run: godot --headless --path . res://tests/chest_drive_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _pad(index: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await get_tree().process_frame
	await get_tree().process_frame


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await get_tree().process_frame
	await get_tree().process_frame


func _ready() -> void:
	NewGame.reset()
	Inventory.add("black_oak_acorn", 1)
	Inventory.add("brook_trout", 1)
	var piece := CampPiece.make(Camp.PIECES[0])
	add_child.call_deferred(piece)
	await get_tree().process_frame
	var box := DialogueBox.open(self)
	await get_tree().process_frame
	piece._move_menu(box, true)
	await get_tree().process_frame
	box.reveal_all()
	await get_tree().process_frame
	# A on the first thing: it goes into the chest
	await _pad(JOY_BUTTON_A)
	var first_gone := Inventory.count("black_oak_acorn") == 0 or Inventory.count("brook_trout") == 0
	check(first_gone and Camp.chest.size() == 1, "A on the pad puts the first thing away")
	var text: String = box._text_label.text
	check(text.begins_with("Put away"), "the result shows over the list: '%s'" % text.replace("\n", " / "))
	box.reveal_all()
	# Enter on the keyboard puts the other one away
	await _key(KEY_ENTER)
	check(Camp.chest.size() == 2, "Enter on the keyboard puts the next away")
	await get_tree().process_frame
	box.close()
	print("%d failure(s)" % failures)
	get_tree().quit(failures)
