extends Node
## Contact sheet of the v2 climbing walls: the painted, lit rock and the view
## past it, with nobody on it and no HUD, many routes in one run.
## Needs a window (xvfb-run, not --headless). Environment:
##   WALL_CASES  "route:pitch:height_m:hour:zoom[:wet[:sky]]" joined by commas
##               (default: a spread of routes, mid-pitch, 10 am). sky is clear,
##               wind, flash (a storm, lit by lightning), rain, snow, storm (breaking at the hour given) or building
##   WALL_COLS   shots across the sheet (default 3)
##   WALL_SCALE  size of each shot on the sheet, 1 = 1920x1080 (default 0.5)
##   WALL_OUT    the PNG (default user://climb_v2_walls.png)
## Run: xvfb-run godot --path . res://tools/shots/climb_v2_wall_shot.tscn

const DEFAULT := "nutcracker:0:5:10:1,the_nose:2:9:10:1,cathedral_peak:1:9:10:1,snake_dike:1:9:10:1,royal_arches:0:4:10:1,lyell_glacier:2:7:10:1"


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	var cases := _env("WALL_CASES", DEFAULT).split(",", false)
	var cols := int(_env("WALL_COLS", "3"))
	var scale := float(_env("WALL_SCALE", "0.5"))
	var cell := Vector2i(Vector2(1920, 1080) * scale)
	var sheet := Image.create_empty(cell.x * mini(cols, cases.size()), cell.y * ceili(float(cases.size()) / cols), false, Image.FORMAT_RGB8)
	for i in cases.size():
		var im := await _shoot(cases[i])
		im.convert(Image.FORMAT_RGB8)
		if scale != 1.0:
			im.resize(cell.x, cell.y, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i(i % cols, i / cols) * cell)
	var path := _env("WALL_OUT", "user://climb_v2_walls.png")
	sheet.save_png(path)
	print("saved ", ProjectSettings.globalize_path(path))
	ClimbLookLive.force_hour = -1.0
	ClimbLookLive.force_conditions = null
	get_tree().quit()


func _shoot(spec: String) -> Image:
	var f := spec.split(":")
	var route := load("res://data/routes/%s.tres" % f[0]) as RouteData
	ClimbLookLive.force_hour = float(f[3])
	var sky := f[6] if f.size() > 6 else "clear"
	var conditions := WallWeather.CALM.duplicate()
	conditions["storm_hour"] = -1.0
	var s_wind := 0.0 if sky in ["clear", "building"] else 0.35
	match sky:
		"rain":
			conditions["rain"] = 0.7
		"snow":
			conditions["snow"] = 0.8
		"wind":
			s_wind = 0.8
		"storm", "flash":
			conditions["storm_hour"] = float(f[3]) - 0.6
			conditions["lightning"] = true
		"building":
			conditions["storm_hour"] = float(f[3]) + 0.6
	ClimbLookLive.force_conditions = conditions
	var s := ClimbSession.new()
	s.route = route
	s.route_id = f[0]
	s.pitch = int(f[1])
	s.sys = ClimbSystemSet.new()
	s.mods = V2Modifiers.new()
	s.mods.wet = float(f[5]) if f.size() > 5 else 0.0
	s.mods.wind = s_wind
	var source := ClimbSystems.make(&"wall") as WallSource
	s.sys.wall = source
	s.wall = source.build_pitch(route, s.pitch, 1)
	s.pose.hip = Vector2(s.wall.start.x, float(f[2]))
	var view := SubViewport.new()
	view.size = Vector2i(1920, 1080)
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	view.canvas_transform = Transform2D().scaled(Vector2(2, 2))
	var world := Node2D.new()
	view.add_child(world)
	var look := ClimbLookLive.new()
	world.add_child(look)
	look.sound.mute = true
	look.bind(s, world, Vector2(960, 540))
	var t0 := Time.get_ticks_msec()
	look.show_wall(s.wall)
	print(spec, " painted in ", Time.get_ticks_msec() - t0, " ms ", s.wall.style, " ", s.wall.info.get("name", ""))
	look.camera.zoom = float(f[4])
	look.camera.focus = look.camera.clamp_focus(Vector2(s.wall.start.x + 1.0, float(f[2])), s.wall)
	t0 = Time.get_ticks_msec()
	look.backdrop.finish_painting()
	print("   the view behind it, ", Time.get_ticks_msec() - t0, " ms more")
	look._apply_camera()
	look.settle_light(0.8 if sky == "flash" else 0.0)
	# No fade from the last frame over the new wall (LookDissolve): the shot
	# is of the wall itself.
	for fade in get_tree().root.find_children("*", "TextureRect", true, false):
		if fade is LookDissolve:
			fade.free()
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := view.get_texture().get_image()
	view.queue_free()
	return im
