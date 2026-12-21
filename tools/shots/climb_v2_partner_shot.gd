extends Node
## Stills of the belay partner on the new climbing (v2): on belay at the
## foot, a catch, coming up to the belay, on belay a pitch up (ledge or
## slings), and at the top. Needs a window (xvfb-run, not --headless).
##   PARTNER_ROUTES  route ids, comma separated (default all the roped ones)
##   PARTNER_HOUR    light it at this hour (default 10)
##   PARTNER_OUT     folder for the stills (default user://climb_v2_partner)
## Run: xvfb-run godot --path . --fixed-fps 30 res://tools/shots/climb_v2_partner_shot.tscn

const ALL := "firefall_slab,swan_slab,glacier_point_apron,nutcracker,royal_arches,higher_cathedral_spire,cathedral_peak,snake_dike,steck_salathe,astroman,separate_reality,the_nose,lyell_glacier"

var _out := ""


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	ClimbSystems.pins.clear()
	_out = _env("PARTNER_OUT", "user://climb_v2_partner")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	ClimbLookLive.force_hour = float(_env("PARTNER_HOUR", "10"))
	for route_id in _env("PARTNER_ROUTES", ALL).split(","):
		await _shoot(route_id)
	ClimbLookLive.force_hour = -1.0
	get_tree().quit()


func _shoot(route_id: String) -> void:
	var route := load("res://data/routes/%s.tres" % route_id) as RouteData
	ClimbV2LeaderBot.kit_up(route)
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(route, 1)
	screen.auto_close = false
	add_child(screen)
	(screen.look as ClimbLookLive).sound.mute = true
	var d := screen.director
	await _frames(20)
	d.handle_verb(&"commit", true)
	await _frames(45)
	await _still(route_id + "_1_foot")
	var fall := V2Fall.new()
	fall.drop_m = 4.0
	d.session.bus.send(&"fall_caught", [fall])
	await _frames(int(LookCamera.fall_catch_delay(4.0) * 30.0) + 6)
	await _still(route_id + "_2_catch")
	d.hang_at(Vector2(d.session.wall.top.x, d.session.wall.top.y - 0.9))
	d.go(&"belay")
	await _frames(55)
	await _still(route_id + "_3_follow")
	await _frames(75)
	await _still(route_id + "_4_belay" if d.pitch_count() > 1 else route_id + "_6_top")
	if d.pitch_count() > 1:
		d.handle_verb(&"commit", true)
		await _frames(20)
		if d.session.phase == &"bivy":
			d.handle_verb(&"commit", true)
			await _frames(20)
		d.handle_verb(&"commit", true)
		await _frames(45)
		await _still(route_id + "_5_up")
		d._begin_pitch(d.pitch_count() - 1)
		d.handle_verb(&"commit", true)
		d.hang_at(Vector2(d.session.wall.top.x, d.session.wall.top.y - 0.9))
		d.go(&"belay")
		await _frames(130)
		await _still(route_id + "_6_top")
	screen.queue_free()
	await _frames(3)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _still(tag: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, tag])
	print("saved ", tag)
