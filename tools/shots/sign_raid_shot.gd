extends Node
## Pictures of the Sign Raid (SignRaid): the Vogelsang sign on its posts,
## the bare posts once it's lifted, and the board hung over the Glen Aulin
## dining tent. Needs a window.
##   SHOT_DIR=/some/dir godot --path . res://tools/shots/sign_raid_shot.tscn
## Optional SHOT_HOUR (0-23).

## name: region, state, rect (x, y, w, h) around the sign or dining tent.
const SHOTS := [
	["vogelsang_sign", "vogelsang", SignRaid.State.HOME, Rect2(1328, 1344, 480, 270)],
	["vogelsang_posts", "vogelsang", SignRaid.State.CARRIED, Rect2(1328, 1344, 480, 270)],
	["glen_aulin_hung", "glen_aulin", SignRaid.State.HUNG, Rect2(0, 0, 480, 270)],
]


func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 20
	var hour := int(OS.get_environment("SHOT_HOUR")) if OS.get_environment("SHOT_HOUR") != "" else 11
	GameClock.minutes = hour * 60
	var world_script := GDScript.new()
	world_script.source_code = "extends Node\nvar region: Node\nvar player: Node2D\n"
	world_script.reload()
	var world := Node.new()
	world.set_script(world_script)
	add_child(world)
	SignRaid.world_override = world
	for shot: Array in SHOTS:
		var region: Region = load("res://scenes/regions/%s.tscn" % shot[1]).instantiate()
		var viewport := SubViewport.new()
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(viewport)
		viewport.add_child(region)
		StoryContent.attach(region)
		world.region = region
		SignRaid.state = shot[2]
		SignRaid._dress(region, HighSierraCamps.camp_in(shot[1]))
		var rect: Rect2 = shot[3]
		if shot[1] == "glen_aulin":
			var tent := region.get_spawn(HighSierraCamps.marker("glen_aulin", "dining_tent"))
			rect.position = tent.global_position - rect.size / 2.0 + Vector2(0, -40)
		var camera := Camera2D.new()
		camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
		viewport.add_child(camera)
		viewport.size = Vector2i(rect.size)
		camera.position = rect.position
		for i in 10:
			await get_tree().process_frame
		var image := viewport.get_texture().get_image()
		image.resize(image.get_width() * 2, image.get_height() * 2, Image.INTERPOLATE_NEAREST)
		image.save_png("%s/%s.png" % [dir, shot[0]])
		viewport.queue_free()
		await get_tree().process_frame
	SignRaid.world_override = null
	get_tree().quit()
