extends Node
## Times the v2 climbing screen the way a player meets it: opened over the
## real world from a route's area, climbed by the careful bot, on to the next
## pitch. Prints the usual frame, the worst frames and what was going on in
## them, so a change to the wall, the light, the climber or the camera can be
## checked against the numbers from before it. Environment:
##   CLIMB_ROUTE    route id (default nutcracker)
##   CLIMB_REGION   area to open it over (default el_capitan_meadow; "" = no world)
##   CLIMB_GRAPHICS high or low (default high). Low also needs the engine
##                  started with --rendering-method gl_compatibility
##   CLIMB_PITCHES  pitches to visit (default 3)
##   CLIMB_STEPS    bot steps on each pitch before it is skipped to the top (12)
##   CLIMB_STILL    frames timed standing still on each pitch (default 40)
##   CLIMB_HOUR     game hour (default 10)
##   CLIMB_OFF      comma-separated node names under the screen (Wall, Backdrop,
##                  Climber...) to hide, to see what each one costs
##   CLIMB_WIDE     1 = time the still frames zoomed out, as when reading
##   CLIMB_SHORT    share of the waiting frames to run, for a slow machine (1)
##   CLIMB_SHOT     optional path for a picture of the last pitch
## Run: xvfb-run -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080
##      res://tools/perf/climb_profile.tscn
## With --headless it times the scripts and painting alone (no drawing).

var _screen: ClimbScreenV2
var _tag := "load"
var _last := 0
var _process_start := 0
var _rows: Array[Dictionary] = []


## Runs after every other node's callbacks, to time them.
class _End extends Node:
	var profile: Node
	func _ready() -> void:
		process_priority = 1 << 30
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _process(_delta: float) -> void:
		profile._sample()


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.has_environment(key) else fallback


func _ready() -> void:
	process_priority = -(1 << 30)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var end := _End.new()
	end.profile = self
	add_child(end)
	seed(7)
	ClimbWarm.on = true
	Settings.ensure_loaded()
	Settings.graphics = Settings.Graphics.LOW if _env("CLIMB_GRAPHICS", "high") == "low" else Settings.Graphics.HIGH
	Settings.apply_graphics(get_window())
	get_window().size = Vector2i(1920, 1080)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var route := load("res://data/routes/%s.tres" % _env("CLIMB_ROUTE", "nutcracker")) as RouteData
	SaveManager.save_path = "user://climb_profile_save.json"
	SaveManager.delete_save()
	var region := _env("CLIMB_REGION", "el_capitan_meadow")
	if region != "":
		var world: Node = load("res://scenes/world/world.tscn").instantiate()
		add_child(world)
		await _frames(2)
		await world.go_to_region(region, "arrival")
		await _frames(60)
	GameClock.minutes = int(float(_env("CLIMB_HOUR", "10")) * 60)
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)
	GameClock.paused = true
	ClimbV2LeaderBot.kit_up(route)
	_tag = "in the area"
	await _frames(20)
	_tag = "opening"
	var t0 := Time.get_ticks_usec()
	_screen = (load("res://scenes/climb/climb_screen_v2.tscn") as PackedScene).instantiate()
	_screen.show_bookends = true
	_screen.auto_close = false
	_screen.setup(route, 1)
	get_tree().root.add_child(_screen)
	ScreenWipe.attach(_screen)
	print("CLIMB opening the screen: %.0f ms in one go" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var look := _screen.look as ClimbLookLive
	look.sound.mute = true
	await _frames(45)
	_tag = "route card"
	await _frames(20)
	_tag = "pitch 1 comes up"
	t0 = Time.get_ticks_usec()
	_screen._start_from_route_card()
	print("CLIMB pitch 1 comes up: %.0f ms in one go" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await _frames(20)
	for off in _env("CLIMB_OFF", "").split(",", false):
		for node in _screen.find_children(off, "", true, false):
			node.set("visible", false)
			print("CLIMB off ", _screen.get_path_to(node))
	var director := _screen.director
	var pitches := mini(int(_env("CLIMB_PITCHES", "3")), director.pitch_count())
	for p in pitches:
		_tag = "pitch %d still" % (p + 1)
		if _env("CLIMB_WIDE", "") == "":
			if director.session.phase == &"read":
				director.go(&"climb")
			await _frames(45, "settling")
		await _frames(int(_env("CLIMB_STILL", "40")))
		if director.session.phase == &"read":
			director.go(&"climb")
		print("CLIMB pitch %d: view hidden behind the rock as far as x = %d" % [p + 1, int(look.backdrop.hidden_to)])
		_tag = "pitch %d climbing" % (p + 1)
		var bot := ClimbV2LeaderBot.new(director)
		for step in int(_env("CLIMB_STEPS", "12")):
			if director.done or director.session.pitch != p:
				break
			bot.step()
			await _frames(6)
		if p + 1 < pitches and not director.done and director.session.pitch == p:
			_tag = "belay %d" % (p + 1)
			director.session.bus.send(&"pitch_finished", [p])
			director.go(&"belay")
			# About as long as a mashed Space takes to get off the belay.
			await _frames(45)
			_tag = "pitch %d comes up" % (p + 2)
			t0 = Time.get_ticks_usec()
			director.next_pitch()
			print("CLIMB pitch %d comes up: %.0f ms in one go" % [p + 2, (Time.get_ticks_usec() - t0) / 1000.0])
			await _frames(20)
	if _env("CLIMB_SHOT", "") != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_env("CLIMB_SHOT", ""))
	_tag = "closing"
	_screen.queue_free()
	await _frames(30)
	_report()
	get_tree().quit()


func _frames(count: int, tag := "") -> void:
	var was := _tag
	if tag != "":
		_tag = tag
	for i in maxi(2, int(count * float(_env("CLIMB_SHORT", "1")))):
		await get_tree().process_frame
	_tag = was


func _process(_delta: float) -> void:
	_process_start = Time.get_ticks_usec()


func _sample() -> void:
	var now := Time.get_ticks_usec()
	var vp := get_viewport().get_viewport_rid()
	if _last > 0:
		_rows.append({"tag": _tag, "ms": (now - _last) / 1000.0, "scripts": (now - _process_start) / 1000.0,
			"gpu": RenderingServer.viewport_get_measured_render_time_gpu(vp),
			"draws": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)})
	_last = now


func _report() -> void:
	print("CLIMB %s, %s, %s" % [_env("CLIMB_ROUTE", "nutcracker"), RenderingServer.get_current_rendering_method(), get_window().size if DisplayServer.get_name() != "headless" else "headless"])
	print("CLIMB %-20s %6s %8s %8s %8s %8s %8s" % ["", "frames", "typical", "worst", "scripts", "gpu", "draws"])
	var order: Array[String] = []
	for r in _rows:
		if r.tag != "load" and r.tag != "settling" and not order.has(r.tag):
			order.append(r.tag)
	for tag in order:
		var rows := _rows.filter(func(r: Dictionary) -> bool: return r.tag == tag)
		print("CLIMB %-20s %6d %8.1f %8.1f %8.2f %8.1f %8d" % [tag, rows.size(), _mid(rows, "ms"), rows.map(func(r: Dictionary) -> float: return r.ms).max(), _mid(rows, "scripts"), _mid(rows, "gpu"), int(_mid(rows, "draws"))])


func _mid(rows: Array, key: String) -> float:
	var values := rows.map(func(r: Dictionary) -> float: return r[key])
	values.sort()
	return values[values.size() / 2]
