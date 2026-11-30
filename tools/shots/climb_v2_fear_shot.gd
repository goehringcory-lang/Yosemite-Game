extends Node
## Pictures of runout fear (climbing v2, ClimbFear): a real route with every
## real system, a leader who never places gear. Saves the climber calm low
## on the pitch, then scared well past the gear they skipped (legs going,
## the partner calling for a piece), full size and close up, plus FRAMES
## numbered close-up frames of the sewing-machine leg for a clip.
## Needs a window (not --headless):
##   xvfb-run -a godot --path . --fixed-fps 30 res://tools/shots/climb_v2_fear_shot.tscn
## SHOT_DIR (default user://) is where the PNGs go; SHOT_ROUTE (nutcracker)
## and FRAMES (0) choose the route and the clip length.

const Integ := preload("res://tests/climb_v2_integration_test.gd")


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	ClimbSystems.pins.clear()
	var mods := V2Modifiers.new()
	mods.story = true
	mods.assists = PackedStringArray(["auto_gear"])
	var helper := Integ.new()
	var rack: V2Rack = helper._full_rack()
	helper.free()
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(load("res://data/routes/%s.tres" % _env("SHOT_ROUTE", "nutcracker")), 7, mods, rack)
	add_child(screen)
	await get_tree().process_frame
	var bot = Integ.LiveBot.new(screen.director)
	bot.protect = false
	var s := screen.session
	while s.pose.hip.y < 2.2 and bot.steps < 80:
		bot.step()
	await _shot(screen, "fear_1_calm")
	print("calm: fear %.2f pump %.2f" % [s.sys.effort.fear(), s.effort.pump])
	while (s.sys.effort.fear() < 0.9 or s.phase != &"climb") and bot.steps < 300:
		bot.step()
	if s.phase == &"climb":
		screen.director.current.refresh()
	await _shot(screen, "fear_2_scared", 90)
	print("scared: fear %.2f pump %.2f skipped %.1f m" % [s.sys.effort.fear(), s.effort.pump, ClimbFear.skipped(s, s.pose.tie_in())])
	var frames := int(_env("FRAMES", "0"))
	for i in frames:
		await get_tree().process_frame
		_save(screen, "fear_clip_%03d" % i, true)
	get_tree().quit()


func _shot(screen: ClimbScreenV2, name: String, frames := 60) -> void:
	for i in frames:
		await get_tree().process_frame
	_save(screen, name, false)
	_save(screen, name + "_closeup", true)
	print("saved ", name)


func _save(screen: ClimbScreenV2, name: String, close: bool) -> void:
	var img := get_viewport().get_texture().get_image()
	var dir := _env("SHOT_DIR", "user://")
	if not close:
		img.save_png(dir.path_join(name + ".png"))
		return
	var k := Vector2(img.get_size()) / get_viewport().get_visible_rect().size
	var at := screen.climber.get_global_transform() * ClimberView.px(screen.session.pose.hip) * k
	var r := Rect2i(Vector2i(at) - Vector2i(Vector2(110, 100) * k), Vector2i(Vector2(220, 165) * k)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var crop := img.get_region(r)
	crop.resize(r.size.x * 2, r.size.y * 2, Image.INTERPOLATE_NEAREST)
	crop.save_png(dir.path_join(name + ".png"))
