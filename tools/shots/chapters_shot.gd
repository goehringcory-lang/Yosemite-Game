extends Node
## Saves a screenshot of each chapter's title card (scripts/story/chapters.gd)
## with its title up and its line typed out. Needs a window (not --headless).
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/chapters_shot.tscn
##   SHOT_ONLY=nose ...   (one chapter, by id)


func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var only := OS.get_environment("SHOT_ONLY")
	for i in range(1, Chapters.CHAPTERS.size()):
		var id: String = Chapters.CHAPTERS[i].id
		if only != "" and id != only:
			continue
		var vista := StoryVista.new()
		vista.setup(Chapters.card_spec(i), {})
		add_child(vista)
		await get_tree().create_timer(6.5).timeout
		get_viewport().get_texture().get_image().save_png("%s/chapter_%d_%s.png" % [dir, i + 1, id])
		vista.queue_free()
		await get_tree().process_frame
	get_tree().quit()
