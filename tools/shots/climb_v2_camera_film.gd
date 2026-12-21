extends Node
## Films the climbing camera on the real screen: the bot climbs at a human
## pace (looks, aims, moves) through one scene, and every frame's view goes
## into a CSV, so smoothness can be measured as well as watched.
##   FILM_SCENE   open (route card, reading the pitch, first moves)
##                look (holding the look key on the wall)
##                fall (a fall a few metres above the last piece)
##                belay (the top of a pitch, the belay, the next pitch)
##                summit (the last belay and the view from the top)
##                top (just the view from the top)
##   FILM_ROUTE   route id (nutcracker)       FILM_SEED  wall seed (1)
##   FILM_HOUR    light it at this hour (10)
##   FILM_MOVES   0 = Camera moves off (1)
##   FILM_STILLS  a folder: saves a still every FILM_EVERY frames (30)
##   FILM_TRACE   a CSV path for the view, frame by frame
## Run: xvfb-run godot --path . --fixed-fps 30 --write-movie out.avi \
##   res://tools/shots/climb_v2_camera_film.tscn

const THINK := 14
const AIMED := 12

var screen: ClimbScreenV2
var bot: ClimbV2LeaderBot
var _frame := 0
var _trace: FileAccess
var _stills := ""
var _every := 30


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	ClimbSystems.pins.clear()
	Settings.ensure_loaded()
	Settings.tips = false
	Settings.camera_moves = _env("FILM_MOVES", "1") == "1"
	_stills = _env("FILM_STILLS", "")
	_every = int(_env("FILM_EVERY", "30"))
	if _stills != "":
		DirAccess.make_dir_recursive_absolute(_stills)
	if _env("FILM_TRACE", "") != "":
		_trace = FileAccess.open(_env("FILM_TRACE", ""), FileAccess.WRITE)
		_trace.store_line("frame,phase,focus_x,focus_y,zoom,world_y,hip_y,climber_px")
	ClimbLookLive.force_hour = float(_env("FILM_HOUR", "10"))
	var route := load("res://data/routes/%s.tres" % _env("FILM_ROUTE", "nutcracker")) as RouteData
	ClimbV2LeaderBot.kit_up(route)
	screen = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(route, int(_env("FILM_SEED", "1")), ClimbV2LeaderBot.day_for(route, true))
	screen.auto_close = false
	screen.show_bookends = true
	add_child(screen)
	(screen.look as ClimbLookLive).sound.mute = true
	bot = ClimbV2LeaderBot.new(screen.director)
	match _env("FILM_SCENE", "open"):
		"open":
			await _wait(30)
			screen._start_from_route_card()
			await _wait(270)
			await _climb(8)
		"look":
			screen._start_from_route_card()
			_skip_to(4.0)
			await _wait(60)
			await _hold(KEY_F, 90)
			await _wait(60)
		"fall":
			screen._start_from_route_card()
			_skip_to(9.0)
			await _wait(45)
			await _climb(2)
			_run_it_out()
			await _wait(30)
			screen.director.take_fall()
			await _wait(130)
			screen.director.handle_verb(&"commit", true)
			await _wait(45)
		"belay":
			screen._start_from_route_card()
			_skip_to(screen.session.wall.top.y - 3.0)
			await _wait(30)
			await _climb(30, true)
			await _wait(170)
			screen.director.next_pitch()
			await _wait(240)
			screen.director.handle_verb(&"commit", true)
			await _wait(60)
		"summit":
			screen._start_from_route_card()
			screen.director._begin_pitch(screen.director.pitch_count() - 1)
			_skip_to(screen.session.wall.top.y - 2.0)
			await _wait(30)
			await _climb(30, true)
			await _wait(120)
			screen.director.finish(true)
			await _wait(210)
		"top":
			screen._start_from_route_card()
			screen.director.finish(true)
			await _wait(210)
	ClimbLookLive.force_hour = -1.0
	get_tree().quit()


## Climbs in one go to [param height] m up the pitch, with nothing filmed.
func _skip_to(height: float) -> void:
	for i in 900:
		if screen.session.phase == &"climb" and screen.session.pose.hip.y >= height or screen.session.phase in [&"belay", &"result"]:
			break
		bot.step()


## Unclips the top piece or two, so the fall has some air in it.
func _run_it_out() -> void:
	var s := screen.session
	while s.rope.clipped.size() > 1 and s.pose.hip.y - s.piece(s.rope.clipped[-1]).pos.y < 1.6:
		s.sys.rope.remove(s.rope.clipped[-1])


## [param n] bot steps at a person's pace.
func _climb(n: int, to_belay := false) -> void:
	for i in n:
		if to_belay and screen.session.phase == &"belay":
			return
		bot.step()
		await _wait(THINK + (AIMED if screen.session.phase == &"climb" else 0))


func _hold(key: Key, frames: int) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.physical_keycode = key
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _wait(frames if pressed else 1)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
		_frame += 1
		if _trace and screen and is_instance_valid(screen) and screen.session.wall:
			var cam := (screen.look as ClimbLookLive).camera
			var hip: Vector2 = (screen.climber as ClimberArt).motion.hip
			var at: Vector2 = screen.world.transform * ClimberView.px(hip)
			_trace.store_line("%d,%s,%.4f,%.4f,%.4f,%.2f,%.3f,%.1f" % [_frame, screen.session.phase, cam.focus.x, cam.focus.y, cam.zoom, screen.world.position.y, hip.y, at.y])
		if _stills != "" and _frame % _every == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%04d_%s.jpg" % [_stills, _frame, screen.session.phase], 0.85)
