extends Node
## Pictures of Lyell Canyon or Donohue Pass (SHOT_REGION, default
## lyell_canyon) on a summer day, without the player: the whole map shrunk,
## and close views. Needs a window.
##   SHOT_DIR=/some/dir SHOT_REGION=donohue_pass godot --path . res://tools/shots/lyell_shot.tscn
## Optional SHOT_RECTS "name:x,y,w,h;..." in world pixels; SHOT_HOUR (0-23).

const RECTS := {
	"lyell_canyon": "overview:0,0,3200,5120;mouth:0,0,1800,1100;meadow:1500,2300,1800,1100;ireland:900,2400,1900,1100;head:1500,4180,1700,940",
	"donohue_pass": "overview:0,0,3520,3584;headwall:700,0,1700,1200;tarn:1100,1300,1800,1000;glacier:200,2500,2300,1084;pass:2300,1800,1220,1000",
}


func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var id := OS.get_environment("SHOT_REGION") if OS.get_environment("SHOT_REGION") != "" else "lyell_canyon"
	var rects: String = OS.get_environment("SHOT_RECTS") if OS.get_environment("SHOT_RECTS") != "" else RECTS[id]
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 20
	var hour := int(OS.get_environment("SHOT_HOUR")) if OS.get_environment("SHOT_HOUR") != "" else 11
	GameClock.minutes = hour * 60
	var region: Region = load("res://scenes/regions/%s.tscn" % id).instantiate()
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
		viewport.get_texture().get_image().save_png("%s/%s_%s.png" % [dir, id, parts[0]])
	get_tree().quit()
