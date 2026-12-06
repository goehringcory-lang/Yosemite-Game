extends Node
## A short clip of the player's headlamp as night falls, for checking it by
## eye: standing in the meadow at dusk, night coming on (now: the lamp put
## on and clicked), then a walk round a square so the beam turns. Only
## presses the controls and sets the clock, so it runs on older versions
## too (for a before and after). Frames go to CLIP_OUT as PNGs, cropped
## round the player:
##   CLIP_OUT=/tmp/clip xvfb-run -a godot --path . --fixed-fps 30 res://tools/shots/headlamp_clip.tscn
##   ffmpeg -framerate 30 -i /tmp/clip/%04d.png -vf scale=iw*2:ih*2:flags=neighbor clip.mp4
## CLIP_REGION and CLIP_SPAWN pick the place (el_capitan_meadow, meadow).

const CROP := Vector2i(360, 240)

var _out := ""
var _n := 0
var _player: Player
var _world: Node


func _ready() -> void:
	SaveManager.save_path = "user://headlamp_clip_save.json"
	SaveManager.delete_save()
	_out = OS.get_environment("CLIP_OUT") if OS.get_environment("CLIP_OUT") != "" else "user://clip"
	DirAccess.make_dir_recursive_absolute(_out)
	_world = load("res://scenes/world/world.tscn").instantiate()
	add_child(_world)
	for i in 3:
		await get_tree().process_frame
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 19 * 60
	GameClock.paused = true
	Gear.add("headlamp")
	var region := OS.get_environment("CLIP_REGION") if OS.get_environment("CLIP_REGION") != "" else "el_capitan_meadow"
	var spawn := OS.get_environment("CLIP_SPAWN") if OS.get_environment("CLIP_SPAWN") != "" else "meadow"
	_world._enter_region(region, spawn)
	for i in 6:
		await get_tree().process_frame
	_player = _world.player
	_player.collision_mask = 0
	_player.can_act = true
	_world._camera().reset_smoothing()
	for i in 30:
		await get_tree().process_frame
	await _hold({}, 20) # dusk
	GameClock.minutes = 22 * 60 # night comes on
	await _hold({}, 60)
	await _hold({"move_right": 1.0}, 45)
	await _hold({}, 15)
	await _hold({"move_down": 1.0}, 40)
	await _hold({}, 15)
	await _hold({"move_left": 1.0}, 45)
	await _hold({"move_up": 1.0, "move_left": 1.0}, 30)
	await _hold({}, 30)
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
