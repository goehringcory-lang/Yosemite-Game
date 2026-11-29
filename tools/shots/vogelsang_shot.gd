extends Node
## Pictures of Vogelsang (the High Sierra Camp, Fletcher Lake, Tuolumne
## Pass) on a summer day, without the player: the whole map shrunk, and
## close views of the camp, the lake and the pass. Needs a window.
##   SHOT_DIR=/some/dir godot --path . res://tools/shots/vogelsang_shot.tscn
## Optional SHOT_RECTS "name:x,y,w,h;..." in world pixels; SHOT_HOUR (0-23).

const RECTS := "overview:0,0,3200,3968;camp:1000,1450,1600,900;lake:1700,1300,1500,1100;pass:1500,600,1500,900;vogelsang_lake:900,2700,1500,1100"


func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var rects := OS.get_environment("SHOT_RECTS") if OS.get_environment("SHOT_RECTS") != "" else RECTS
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 20
	var hour := int(OS.get_environment("SHOT_HOUR")) if OS.get_environment("SHOT_HOUR") != "" else 11
	GameClock.minutes = hour * 60
	var region: Region = load("res://scenes/regions/vogelsang.tscn").instantiate()
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	viewport.add_child(region)
	StoryContent.attach(region)
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	viewport.add_child(camera)
	for spec in rects.split(";"):
		var parts := spec.split(":")
		var r := parts[1].split(",")
		viewport.size = Vector2i(int(r[2]), int(r[3]))
		camera.position = Vector2(float(r[0]), float(r[1]))
		for i in 8:
			await get_tree().process_frame
		viewport.get_texture().get_image().save_png("%s/%s.png" % [dir, parts[0]])
	get_tree().quit()
