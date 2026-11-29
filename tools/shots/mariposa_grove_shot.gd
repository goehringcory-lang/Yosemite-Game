extends Node
## Pictures of the Mariposa Grove (the Welcome Plaza, the lower and upper
## groves, Wawona Point) on a summer day, without the player: the whole map
## shrunk, and close views. SHOT_REGION picks another region (wawona). Needs a window.
##   SHOT_DIR=/some/dir godot --path . res://tools/shots/mariposa_grove_shot.tscn
## Optional SHOT_RECTS "name:x,y,w,h;..." in world pixels; SHOT_HOUR (0-23).

const RECTS := "overview:0,0,4800,3520;plaza:0,2240,1700,1100;arrival:1500,2350,1500,900;grizzly:2700,1650,1300,900;upper:2700,150,1600,900;point:2000,0,1500,700"


func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var rects := OS.get_environment("SHOT_RECTS") if OS.get_environment("SHOT_RECTS") != "" else RECTS
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 20
	var hour := int(OS.get_environment("SHOT_HOUR")) if OS.get_environment("SHOT_HOUR") != "" else 11
	GameClock.minutes = hour * 60
	var region_id := OS.get_environment("SHOT_REGION") if OS.get_environment("SHOT_REGION") != "" else "mariposa_grove"
	var region: Region = load("res://scenes/regions/%s.tscn" % region_id).instantiate()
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
