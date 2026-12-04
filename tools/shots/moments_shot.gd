extends Node
## Saves a screenshot of each story moment (scripts/story/story_moments.gd)
## partway through, words typed out. Needs a window (not --headless).
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/moments_shot.tscn
##   SHOT_ONLY=harding_summit ...   (one moment)


func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var only := OS.get_environment("SHOT_ONLY")
	for quest_id: String in StoryMoments.MOMENTS:
		if only != "" and quest_id != only:
			continue
		var vista := StoryVista.new()
		vista.setup(StoryMoments.MOMENTS[quest_id], StoryMoments.words_for(quest_id))
		add_child(vista)
		await get_tree().create_timer(5.0).timeout
		var image := get_viewport().get_texture().get_image()
		image.save_png("%s/moment_%s.png" % [dir, quest_id])
		vista.queue_free()
		await get_tree().process_frame
	# and the other story views: the opening's Tunnel View, Half Dome's top
	var others := {"opening_tunnel_view": Opening.TUNNEL_VIEW, "half_dome_summit": Backcountry.SUMMIT_VIEW,
		"diving_board": Backcountry.DIVING_BOARD_VIEW, "cloud_sea": Backcountry.CLOUD_SEA_VIEW}
	for key: String in others:
		if only != "" and key != only:
			continue
		var spec: Dictionary = (others[key] as Dictionary).duplicate(true)
		spec["picture_only"] = true
		spec["rise"] = 2.0
		var vista := StoryVista.new()
		vista.setup(spec, {})
		add_child(vista)
		await get_tree().create_timer(4.0).timeout
		get_viewport().get_texture().get_image().save_png("%s/view_%s.png" % [dir, key])
		vista.queue_free()
		await get_tree().process_frame
	get_tree().quit()
