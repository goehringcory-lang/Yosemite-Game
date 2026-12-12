extends Node
## Films the park map being moved around: the cursor easing up to speed and
## settling on a marker, the view following it, zoom gliding toward the
## cursor, a mouse-style drag with a flick, the triggers zooming out to the
## whole park and back in, and "find me" carrying the view home.
## Needs a window (not --headless); best with Godot's movie writer, at a fixed
## frame rate so every frame is kept:
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --fixed-fps 30 \
##     --write-movie /tmp/map_nav/frame.png res://tools/shots/map_nav_film.tscn
##   ffmpeg -framerate 30 -i /tmp/map_nav/frame%08d.png -vf scale=iw*2:ih*2:flags=neighbor \
##     -pix_fmt yuv420p map_navigation.mp4

var _map: ParkMap


func _wait(seconds: float) -> void:
	for i in roundi(seconds * 30.0):
		await get_tree().process_frame


func _hold(action: String, seconds: float) -> void:
	Input.action_press(action)
	await _wait(seconds)
	Input.action_release(action)


func _ready() -> void:
	SaveManager.save_path = "user://map_nav_film_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.minutes = 11 * 60
	GameClock.paused = true
	MapFog.start_new_game()
	# a good few weeks' wandering, so there's country to look at
	for lonlat: Vector2 in [Vector2(-119.59, 37.74), Vector2(-119.36, 37.87), Vector2(-119.47, 37.82), Vector2(-119.65, 37.66), Vector2(-119.79, 37.95), Vector2(-119.27, 37.80)]:
		MapFog.reveal(lonlat, 9000.0)
	await world.go_to_region("curry_village", "arrival")
	MapFog.add_stamp("fish", Vector2(-119.52, 37.745))
	MapFog.add_stamp("star", Vector2(-119.575, 37.742))
	MapFog.add_stamp("tent", Vector2(-119.36, 37.875))
	await _wait(0.5)
	world.open_map()
	_map = world.park_map
	_map._tab = ParkMap.Tab.PARK
	_map._refresh()
	await _wait(1.0)
	# the cursor eases up to speed, the view follows, then it settles on a stamp
	await _hold("move_left", 1.6)
	await _wait(0.6)
	await _hold("move_up", 0.5)
	await _wait(0.8)
	# [Shift] glides in toward the cursor
	_map._unhandled_input(_action("assist"))
	await _wait(1.0)
	# a mouse drag: the map follows the pointer, and a flick glides on
	for i in 18:
		_map._pan_by(Vector2(1.6, 0.5))
		await get_tree().process_frame
	_map._pan_goal = _map._clamp_pan(_map._pan_goal + Vector2(9, 3))
	await _wait(1.0)
	# the triggers (or the wheel) step out to the whole park...
	for i in 3:
		_map._zoom_step(-1)
		await _wait(0.45)
	await _wait(0.8)
	# ...and the wheel zooms in on a spot under the pointer: Tuolumne
	_map._zoom_to(3, ParkAtlas.geo_to_map(Vector2(-119.36, 37.875), ParkMap.PARK_MAP.get_size()))
	_map._cursor_at = ParkAtlas.geo_to_map(Vector2(-119.36, 37.875), ParkMap.PARK_MAP.get_size())
	await _wait(1.2)
	# the right stick pans east, then [F] finds you again
	for i in 30:
		_map._pan_by(Vector2(0.9, 0.2))
		await get_tree().process_frame
	await _wait(0.4)
	_map._unhandled_input(_action("camera"))
	await _wait(1.6)
	get_tree().quit()


func _action(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event
