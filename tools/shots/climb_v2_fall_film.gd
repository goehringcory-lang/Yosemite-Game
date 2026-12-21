extends Node
## Films one fall on a real route (climbing v2), start to finish: the bot
## climbs with nothing drawn until it is well above its last piece, then comes
## off for FILM_CAUSE. Numbered frames of the whole screen go to FILM_OUT.
## Needs a window:
##   FILM_OUT=/tmp/f xvfb-run -a godot --path . --fixed-fps 30 res://tools/shots/climb_v2_fall_film.tscn
##   FILM_ROUTE  route (nutcracker)       FILM_SEED    wall seed (1)
##   FILM_CAUSE  feet, pump, hold ... (feet), or "slip" for a slip you catch
##   FILM_ABOVE  metres above the last piece before coming off (2.5)
##   FILM_RIP    how many poor cams to rip on the way (0)
##   FILM_FRAMES frames (150)   FILM_HOUR  hour of the day (10)
##   FILM_THEN   "pull" pulls back up the rope at frame 95, "back" gets back on

func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _ready() -> void:
	ClimbSystems.pins.clear()
	var out := _env("FILM_OUT", "user://fall_film")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	ClimbLookLive.force_hour = float(_env("FILM_HOUR", "10"))
	var route := load("res://data/routes/%s.tres" % _env("FILM_ROUTE", "nutcracker")) as RouteData
	ClimbV2LeaderBot.kit_up(route)
	Settings.tips = false
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(route, int(_env("FILM_SEED", "1")), ClimbV2LeaderBot.day_for(route))
	screen.auto_close = false
	add_child(screen)
	(screen.look as ClimbLookLive).sound.mute = true
	var d := screen.director
	var s := screen.session
	var bot := ClimbV2LeaderBot.new(d)
	var above := float(_env("FILM_ABOVE", "2.5"))
	while not d.done and bot.steps < 400:
		bot.step()
		if s.phase == &"climb" and s.pose.hip.y > 8.0:
			break
	bot.protect = false
	while not d.done and bot.steps < 440 and not (s.phase == &"climb" and ClimbFear.above_gear(s, s.pose.tie_in()) >= above):
		bot.step()
	s.effort.pump = 0.55
	var tie := s.pose.tie_in()
	for i in int(_env("FILM_RIP", "0")):
		var p := V2Piece.new()
		p.id = "rip_%d" % i
		p.gear_id = "cam_1" if i == 0 else "cam_2"
		p.kind = &"cam"
		p.pos = tie - Vector2(-0.15, 0.35 + 0.8 * i)
		p.quality = 0.05
		p.tags.append("tipped" if i == 0 else "shallow")
		p.clipped = true
		s.pieces[p.id] = p
		s.rope.clipped.append(p.id)
	for i in 100:
		await get_tree().process_frame
	(screen.look as ClimbLookLive).backdrop.finish_painting()
	var cause := _env("FILM_CAUSE", "feet")
	var frames := int(_env("FILM_FRAMES", "150"))
	for i in frames:
		if i == 12:
			if cause == "slip":
				s.note(&"falls").edge = true
				s.bus.send(&"near_slip", [_env("FILM_SLIP", "feet"), s.pose.other_hand()])
				s.bus.send(&"partner_said", [(PartnerLines.LINES as Dictionary).get(&"slip", [""])[0]])
			else:
				d.take_fall(cause)
		if i == 95 and _env("FILM_THEN", "") == "pull":
			d.handle_verb(&"rope", true)
		if i == 95 and _env("FILM_THEN", "") == "back":
			d.handle_verb(&"commit", true)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [out, i], 0.92)
		await get_tree().process_frame
	print("filmed: phase %s, %s" % [s.phase, JSON.stringify(s.note(&"falls").get("last_fall", {}))])
	get_tree().quit()
