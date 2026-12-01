extends Node
## Renders the whole homestead (camp, cabin, gear tent, yard) or the cabin
## room at a stage of the story, for checking where homestead things stand.
## Needs a window.
## Environment:
##   SHOT_STAGE  "start" (a new game), "middle" (through the Nose) or "end"
##               (every quest, with gear). Default "end".
##   SHOT_RECT   "x,y,w,h" of the homestead to shoot (default the yard)
##   SHOT_ROOM   "1" to shoot the cabin room instead
##   SHOT_NEW    "1" to leave everything unseen, so the twinkles show
##   SHOT_DIR    folder for the PNG (default user://)
## Run: xvfb-run godot --path . res://tools/shots/homestead_shot.tscn

func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var stage := OS.get_environment("SHOT_STAGE") if OS.get_environment("SHOT_STAGE") != "" else "end"
	var parts := (OS.get_environment("SHOT_RECT") if OS.get_environment("SHOT_RECT") != "" else "80,40,1120,520").split(",")
	var rect := Rect2(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3]))
	NewGame.reset()
	GameClock.minutes = 10 * 60
	if stage != "start":
		QuestLog.completed.assign(preload("res://tools/shots/camp_shot.gd").MIDDLE)
		Gear.add("rope")
		Gear.add("cam", 6)
		Gear.add("quickdraw", 5)
	if stage == "end":
		for quest: QuestData in QuestLog.QUESTS:
			if not quest.id in QuestLog.completed:
				QuestLog.completed.append(quest.id)
		Gear.add("ice_axe")
		Gear.add("crampons")
	if OS.get_environment("SHOT_NEW") != "1":
		Camp.unseen.clear()
	Camp.changed.emit()
	var room := OS.get_environment("SHOT_ROOM") == "1"
	var region: Region = load("res://scenes/regions/%s.tscn" % (Cabin.ROOM_REGION if room else Camp.REGION)).instantiate()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960, 464) if room else Vector2i(rect.size)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	viewport.add_child(region)
	StoryContent.attach(region)
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.position = Vector2(-96, -40) if room else rect.position
	viewport.add_child(camera)
	for i in 12:
		await get_tree().process_frame
	viewport.get_texture().get_image().save_png("%s/homestead_%s_%s.png" % [dir, stage, "room" if room else "yard"])
	get_tree().quit()
