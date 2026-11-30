extends Node
## Renders the gap in the talus behind the Ahwahnee (GuardianGap) stacked
## shut, and open once Clark sends you in, for checking the seal. Needs a
## window.
##   SHOT_DIR  folder for the PNGs (default user://)
## Writes cave_gap_sealed.png and cave_gap_open.png.
## Run: xvfb-run godot --path . res://tools/shots/cave_gap_shot.tscn


func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	NewGame.reset()
	GameClock.minutes = 11 * 60
	# the frost and the breath show at stage 2
	QuestLog.completed.append_array(["clark_register", "clark_grove_sprigs", "enid_full_press"])
	await _shoot("%s/cave_gap_sealed.png" % dir)
	QuestLog.active[QuestLog.FINALE_QUEST] = 0
	await _shoot("%s/cave_gap_open.png" % dir)
	get_tree().quit()


func _shoot(path: String) -> void:
	var region: Region = load("res://scenes/regions/the_ahwahnee.tscn").instantiate()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(320, 200)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	viewport.add_child(region)
	StoryContent.attach(region)
	var mouth: Node2D = region.find_child("GuardianCaveMouth", true, false)
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.position = mouth.global_position - Vector2(160, 130)
	viewport.add_child(camera)
	for i in 20:
		await get_tree().process_frame
	var image := viewport.get_texture().get_image()
	image.resize(image.get_width() * 3, image.get_height() * 3, Image.INTERPOLATE_NEAREST)
	image.save_png(path)
	viewport.queue_free()
