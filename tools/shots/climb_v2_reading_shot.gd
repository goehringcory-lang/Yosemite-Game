extends Node
## Films reading the wall on the new climbing (v2): a stance starts with
## nothing aimed, Space alone does nothing, the arrows try holds (white ring
## = solid, amber = strained or "insecure", red = can't), a hip shift turns an
## insecure hold solid, and Space takes it. READ_GUIDED=1 plays the same
## start with the "Simple" climbing-moves assist (the old pre-aimed climb).
##   READ_ROUTE (nutcracker)  READ_SEED (1)  READ_OUT (user://climb_v2_reading)
##   READ_MOVES  moves to read and climb (4)
## Run: xvfb-run godot --path . --fixed-fps 30 res://tools/shots/climb_v2_reading_shot.tscn
##   (add --write-movie out.avi to film it)

var _out := ""
var _n := 0
var screen: ClimbScreenV2


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	ClimbSystems.pins.clear()
	var route := load("res://data/routes/%s.tres" % _env("READ_ROUTE", "nutcracker")) as RouteData
	_out = _env("READ_OUT", "user://climb_v2_reading")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ClimbLookLive.force_hour = 10.0
	ClimbV2LeaderBot.kit_up(route)
	var mods := V2Modifiers.from_world(route)
	mods.wet = 0.0
	if _env("READ_GUIDED", "0") == "1":
		mods.assists.append("simple_moves")
	screen = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(route, int(_env("READ_SEED", "1")), mods)
	screen.auto_close = false
	add_child(screen)
	if screen.look is ClimbLookLive:
		(screen.look as ClimbLookLive).sound.mute = true
	await _wait(40)
	screen.director.handle_verb(&"commit", true) # past the route card
	await _wait(40)
	await _still("start")
	for i in int(_env("READ_MOVES", "4")):
		await _read_and_climb(i)
	ClimbLookLive.force_hour = -1.0
	get_tree().quit()


## Tries every hold in reach with the arrows' aim, lingering on each, then
## the best stance found (a hip shift if that makes it solid) and climbs.
func _read_and_climb(i: int) -> void:
	var d := screen.director
	var phase := d.current as BodyAimPhase
	if phase == null:
		d.handle_verb(&"commit", true)
		await _wait(30)
		return
	if phase.guided():
		await _wait(30)
		await _still("m%d_guided" % i)
		d.handle_verb(&"commit", true)
		await _wait(30)
		return
	d.handle_verb(&"commit", true) # Space with nothing aimed: nothing
	await _wait(20)
	var s := d.session
	var high := s.pose.high_point()
	var tries: Array = []
	for hid in phase.aim_set:
		var h := s.wall.hold(hid)
		if h.pos.y > high - 0.3:
			tries.append(hid)
	tries.sort_custom(func(a: String, b: String) -> bool: return s.wall.hold(a).pos.x < s.wall.hold(b).pos.x)
	var best := ""
	var best_shift := Vector2.ZERO
	var best_score := -INF
	var shown := {}
	for hid: String in tries.slice(0, 6):
		phase.aim_at(hid)
		await _wait(14)
		var m := phase.move
		var tag := "cant" if not m.valid else ("insecure" if ClimbBody.footing_word(m) != "" else ("strained" if BodyOverlay.tone(m, s) != BodyOverlay.CALM else "solid"))
		if not shown.has(tag):
			shown[tag] = true
			await _still("m%d_%s" % [i, tag])
		for cell in ClimbBody.lattice():
			var pm := d.preview(hid, cell)
			if not pm.valid:
				continue
			var score := pm.security - pm.strain + 0.3 * (s.wall.hold(hid).pos.y - high) - 0.2 * cell.length()
			if score > best_score:
				best_score = score
				best = hid
				best_shift = cell
	if best == "":
		d.handle_verb(&"swap", true)
		await _wait(20)
		return
	phase.aim_at(best)
	await _wait(14)
	if best_shift != Vector2.ZERO:
		d.handle_verb(&"body", true)
		var steps := Vector2i(roundi(best_shift.x / BodyTuning.HIP_STEP), roundi(best_shift.y / BodyTuning.HIP_STEP))
		for k in absi(steps.x):
			d.handle_verb(&"aim_right" if steps.x > 0 else &"aim_left", true)
			await _wait(8)
		for k in absi(steps.y):
			d.handle_verb(&"aim_up" if steps.y > 0 else &"aim_down", true)
			await _wait(8)
		d.handle_verb(&"body", false)
		await _wait(10)
		await _still("m%d_hips" % i)
	d.handle_verb(&"commit", true)
	await _wait(36)


func _wait(frames: int) -> void:
	for k in frames:
		await get_tree().process_frame


func _still(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var path := "%s/%02d_%s.png" % [_out, _n, tag]
	_n += 1
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))
