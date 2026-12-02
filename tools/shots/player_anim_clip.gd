extends Node
## A short clip of the player walking about, for checking the walking figure
## by eye: standing, a part-tilted stick, a walk into a run and a stop, the
## end of a diagonal, and pushing into a wall. Only presses the controls, so
## it runs on older versions too (for a before and after). Frames go to
## CLIP_OUT as PNGs, cropped round the player:
##   CLIP_OUT=/tmp/clip xvfb-run -a godot --path . --fixed-fps 30 res://tools/shots/player_anim_clip.tscn
##   ffmpeg -framerate 30 -i /tmp/clip/%04d.png -vf scale=iw*3:ih*3:flags=neighbor clip.mp4

const CROP := Vector2i(200, 140)

var _out := ""
var _n := 0
var _player: Player
var _world: Node


func _ready() -> void:
	SaveManager.save_path = "user://player_anim_clip_save.json"
	SaveManager.delete_save()
	_out = OS.get_environment("CLIP_OUT") if OS.get_environment("CLIP_OUT") != "" else "user://clip"
	DirAccess.make_dir_recursive_absolute(_out)
	_world = load("res://scenes/world/world.tscn").instantiate()
	add_child(_world)
	for i in 3:
		await get_tree().process_frame
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 10 * 60
	GameClock.paused = true
	_world._enter_region("yosemite_village", "arrival")
	for i in 6:
		await get_tree().process_frame
	_player = _world.player
	_player.collision_mask = 0
	_world._camera().reset_smoothing()
	for i in 20:
		await get_tree().process_frame
	await _hold({}, 45) # standing about
	await _hold({"move_right": 0.6}, 50) # a stick tilted part way
	await _hold({"move_right": 1.0}, 30)
	await _hold({"move_right": 1.0, "run": 1.0}, 40) # into a run
	await _hold({}, 30) # pulling up
	await _hold({"move_left": 1.0, "move_up": 1.0}, 30) # a diagonal
	await _hold({"move_up": 1.0}, 1) # let go of one key a tick early
	await _hold({}, 30)
	# pushing into a fence post
	var post := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(60, 8)
	shape.shape = rect
	post.add_child(shape)
	var look := ColorRect.new()
	look.color = Color("6a5038")
	look.size = Vector2(60, 8)
	look.position = Vector2(-30, -4)
	post.add_child(look)
	_world.region.add_child(post)
	post.global_position = _player.global_position + Vector2(0, 26)
	_player.collision_mask = 0xFFFFFFFF
	post.collision_layer = 0xFFFFFFFF
	await _hold({"move_down": 1.0}, 45)
	await _hold({}, 20)
	get_tree().quit()


func _hold(keys: Dictionary, frames: int) -> void:
	for action in ["move_left", "move_right", "move_up", "move_down", "run"]:
		if keys.has(action):
			Input.action_press(action, keys[action])
		else:
			Input.action_release(action)
	for i in frames:
		await get_tree().process_frame
		_snap()


func _snap() -> void:
	var image := get_viewport().get_texture().get_image()
	# the window draws the 960x540 view scaled up (stretch mode canvas_items)
	var k := float(image.get_width()) / get_viewport().get_visible_rect().size.x
	var crop := Vector2i(Vector2(CROP) * k)
	var at := Vector2i((_player.get_global_transform_with_canvas().origin + Vector2(0, -16)) * k) - crop / 2
	at = at.clamp(Vector2i.ZERO, image.get_size() - crop)
	image.get_region(Rect2i(at, crop)).save_png("%s/%04d.png" % [_out, _n])
	_n += 1
