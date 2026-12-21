extends Node
## Films how the v2 climber moves on a real route: plays it with the full-stack
## bot on the real screen and saves a crop round the climber every frame, one
## folder per kind of move (reach, highstep, layback, jam, stem, mantle, dyno,
## rest...), so the same moves can be laid side by side before and after a
## change to the animation. The bot and the wall are seeded, so two runs of
## the same rules climb the same moves.
##   FILM_ROUTE  route id (default nutcracker)    FILM_SEED   wall seed (1)
##   FILM_STEPS  bot steps before stopping (60)   FILM_PACE   frames per step (36)
##   FILM_FROM   first bot step to save (0)       FILM_KINDS  only these, "layback,jam"
##   FILM_SIZE   crop in window pixels (420x480)  FILM_OUT    folder (user://motion_film)
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 \
##        res://tools/shots/climb_v2_motion_film.tscn

## The kinds of move, first match names it.
const KINDS := ["dyno", "lunge", "mantle", "layback", "jam", "stem", "dropknee", "heelhook", "highstep", "flag", "cross", "match"]


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	ClimbSystems.pins.clear()
	var id := _env("FILM_ROUTE", "nutcracker")
	var route := load("res://data/routes/%s.tres" % id) as RouteData
	var out := _env("FILM_OUT", ProjectSettings.globalize_path("user://motion_film"))
	var parts := _env("FILM_SIZE", "420x480").split("x")
	var size := Vector2(float(parts[0]), float(parts[1]))
	var only := _env("FILM_KINDS", "").split(",", false)
	ClimbLookLive.force_hour = 10.0
	ClimbV2LeaderBot.kit_up(route)
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(route, int(_env("FILM_SEED", "1")))
	screen.auto_close = false
	add_child(screen)
	var look := screen.look as ClimbLookLive
	if look:
		look.sound.mute = true
	var bot := ClimbV2LeaderBot.new(screen.director)
	var doing: Array[String] = [""]
	screen.session.bus.move_committed.connect(func(m: V2Move) -> void:
		doing[0] = "reach"
		for kind: String in KINDS:
			if m.has_tag(kind) or kind == "jam" and m.to.tags.has("jam"):
				doing[0] = kind
				break)
	screen.session.bus.rested.connect(func(_kind: StringName) -> void: doing[0] = "rest")
	for i in 30:
		await get_tree().process_frame
	for step in int(_env("FILM_STEPS", "60")):
		if screen.director.done:
			break
		doing[0] = ""
		bot.step()
		var kind := doing[0] if doing[0] != "" else String(screen.session.phase)
		var save := step >= int(_env("FILM_FROM", "0")) and (only.is_empty() or kind in only)
		var dir := "%s/%03d_%s" % [out, step, kind]
		# Frames nobody keeps aren't drawn: the climb runs on much faster.
		RenderingServer.render_loop_enabled = save
		if save:
			DirAccess.make_dir_recursive_absolute(dir)
		for f in int(_env("FILM_PACE", "36")):
			await get_tree().process_frame
			if not save:
				continue
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var art := screen.climber as ClimberArt
			var at := art.get_global_transform_with_canvas() * ClimberView.px(art.rig.hip)
			at *= Vector2(img.get_size()) / get_viewport().get_visible_rect().size
			var rect := Rect2i(Vector2i(at - size * Vector2(0.5, 0.55)), Vector2i(size))
			var crop := Image.create(int(size.x), int(size.y), false, img.get_format())
			crop.blit_rect(img, rect, Vector2i.ZERO)
			crop.save_jpg("%s/f%03d.jpg" % [dir, f], 0.92)
	print("saved the climb to ", out)
	ClimbLookLive.force_hour = -1.0
	get_tree().quit()
