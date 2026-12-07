extends Node
## A contact sheet of the static slackline tricks: each trick at its start,
## going in, held, and coming out, cropped round the slackliner and scaled up.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/slackline_tricks_shot.tscn
## Writes slackline_tricks.png (one row per trick) and slackline_trick_<id>.png.

const BEATS := [0.0, 0.12, 0.5, 0.92]
const CROP := Vector2i(72, 64)
const SCALE := 3


func _ready() -> void:
	SaveManager.save_path = "user://slackline_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	Inventory.start_new_game()
	QuestLog.start_new_game()
	Perks.start_new_game()
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var screen: SlacklineMinigame = load("res://scripts/slackline/slackline_minigame.gd").new()
	screen.setup(5)
	get_tree().root.add_child.call_deferred(screen)
	await get_tree().process_frame
	await get_tree().process_frame
	screen.begin("camp4")
	screen.go()
	# a line that doesn't tip, so nobody falls off while we pose
	var still := screen.state.line.duplicate()
	still.tip = 0.0
	still.buck_kick = Vector2.ZERO
	screen.state.line = still
	for i in 60:
		screen.state.lean = 0.0
		screen.state.lean_speed = 0.0
		await get_tree().process_frame
	var sheet := Image.create(CROP.x * SCALE * BEATS.size(), CROP.y * SCALE * SlacklineState.TRICKS.size(), false, Image.FORMAT_RGBA8)
	var row := 0
	for t: Dictionary in SlacklineState.TRICKS:
		var strip := Image.create(CROP.x * SCALE * BEATS.size(), CROP.y * SCALE, false, Image.FORMAT_RGBA8)
		for b in BEATS.size():
			screen.state.progress = 0.5
			screen.state.trick = t
			screen.state.trick_age = float(t.time) * BEATS[b]
			for f in 3:
				screen.state.lean = 0.0
				screen.state.lean_speed = 0.0
				screen.state.trick_age = float(t.time) * BEATS[b]
				screen.state._trick_rest = 5.0
				await get_tree().process_frame
			var img := get_viewport().get_texture().get_image()
			if row == 0 and b == 2:
				img.save_png("%s/slackline_full.png" % dir)
			var feet := screen.feet()
			var from := Vector2i(int(feet.x) - CROP.x / 2, int(feet.y) - CROP.y + 14)
			var crop := img.get_region(Rect2i(from * int(img.get_width() / 480.0), CROP * int(img.get_width() / 480.0)))
			crop.resize(CROP.x * SCALE, CROP.y * SCALE, Image.INTERPOLATE_NEAREST)
			strip.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), Vector2i(b * CROP.x * SCALE, 0))
		strip.save_png("%s/slackline_trick_%s.png" % [dir, t.id])
		sheet.blit_rect(strip, Rect2i(Vector2i.ZERO, strip.get_size()), Vector2i(0, row * CROP.y * SCALE))
		row += 1
	sheet.save_png("%s/slackline_tricks.png" % dir)
	SaveManager.delete_save()
	get_tree().quit()
