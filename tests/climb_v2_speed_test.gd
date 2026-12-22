extends Node
## Headless test of what keeps the climbing screen quick, and that none of it
## changes what you see: the shader's shortcuts (the relief and swell
## pictures) are right about the rock, a pitch got ready ahead of time is the
## one that would have been painted on the spot, the valley under the screen
## stops and starts being drawn, the view behind the rock is only skipped
## where the rock hides it, and the partner's loan is worked out once.
## Run: godot --headless --path . res://tests/climb_v2_speed_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	test_shortcuts()
	test_ahead()
	test_loan()
	test_covered_world()
	await test_screen()
	print("\nOK: %d failure(s)" % failures)
	# Left for the game to wait for as it closes: it used to crash there, which
	# fails this test through its exit code.
	ClimbWarm.on = true
	ClimbWarm.warm(_route("the_nose"))
	get_tree().quit(failures)


func _route(id: String) -> RouteData:
	return load("res://data/routes/%s.tres" % id)


func test_shortcuts() -> void:
	for id: String in ["nutcracker", "lyell_glacier"]:
		var p := LookWallPaint.paint(RouteWall.build(_route(id), 1), 1)
		var height: Image = p.height
		var relief: Image = p.relief
		var w := height.get_width()
		var h := height.get_height()
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var reach := LookWallPaint.RELIEF_REACH
		var skipped := 0
		var wrong := 0
		for i in 4000:
			var at := Vector2i(rng.randi_range(0, w - 1), rng.randi_range(0, h - 1))
			if relief.get_pixelv(at / LookWallPaint.RELIEF_CELL).r > 0.5:
				continue
			skipped += 1
			for k in 24:
				var q := at + Vector2i(Vector2(rng.randf_range(0, reach), 0).rotated(rng.randf() * TAU).round())
				if Rect2i(0, 0, w, h).has_point(q) and height.get_pixelv(q).r8 != LookWallPaint.FLAT:
					wrong += 1
		check(wrong == 0, "%s: rock the shader takes as flat is flat all round" % id)
		check(skipped > 800, "%s: and there's plenty of it (%d%%)" % [id, skipped / 40])
		var forms: Image = p.forms
		var swell: Image = p.swell
		var fw := forms.get_width()
		var fh := forms.get_height()
		var off := 0.0
		for i in 400:
			var x := rng.randi_range(0, fw - 1)
			var y := rng.randi_range(0, fh - 1)
			var want := Vector2(forms.get_pixel(posmod(x - 1, fw), y).r - forms.get_pixel((x + 1) % fw, y).r,
				forms.get_pixel(x, (y + 1) % fh).r - forms.get_pixel(x, posmod(y - 1, fh)).r)
			var got := swell.get_pixel(x, y)
			off = maxf(off, want.distance_to(Vector2(got.r, got.g)))
		check(off < 0.001, "%s: the swells' slope is what its neighbours say (%.5f out)" % [id, off])


func test_ahead() -> void:
	var route := _route("nutcracker")
	var walls := RouteWall.new()
	var ahead := LookAhead.new()
	ahead.prepare(walls, route, 1, 7)
	ahead.finish()
	var wall := walls.build_pitch(route, 1, 7)
	check(walls.build_pitch(route, 1, 7) != wall, "a wall built ahead is handed out once")
	check(JSON.stringify(wall.to_dict()) == JSON.stringify(RouteWall.build(route, 1).to_dict()), "and is the wall it would have been")
	var paint := ahead.take(wall, 7)
	check(not paint.is_empty(), "its paint is ready")
	var fresh := LookWallPaint.paint(wall, 7)
	var same := not paint.is_empty()
	for name: String in fresh:
		if fresh[name] is Image and same:
			same = (paint[name] as Image).get_data() == (fresh[name] as Image).get_data() and paint.textures.has(name)
	check(same, "and is the paint it would have been, picture for picture")
	check(ahead.take(wall, 7).is_empty(), "it's handed out once")
	ahead.prepare(walls, route, 2, 7)
	check(ahead.take(wall, 7).is_empty(), "another pitch's paint is not given")
	var third := walls.build_pitch(route, 2, 7)
	check(ahead.take(third, 8).is_empty(), "nor another seed's")
	third.holds[0].pos.x += 0.5
	check(ahead.take(third, 7).is_empty(), "nor paint for a wall that has changed since")
	ahead.prepare(walls, route, walls.pitch_count(route), 7)
	check(ahead.take(third, 7).is_empty(), "nothing is made past the last pitch")
	ahead.finish()


func test_loan() -> void:
	for id: String in ["nutcracker", "the_nose"]:
		check(PartnerRack.widths(_route(id)) == PartnerRack._read_widths(_route(id)), "%s: the cracks remembered are the cracks there are" % id)
	ClimbWarm.on = true
	ClimbWarm.warm(_route("astroman"))
	ClimbWarm.finish()
	ClimbWarm.on = false
	check(PartnerRack._widths.has("astroman"), "walking up to a route looks over its cracks")


func test_covered_world() -> void:
	var world := Node2D.new()
	world.add_to_group("world")
	var under := CanvasLayer.new()
	under.layer = 2
	var label := Control.new()
	var hidden := Control.new()
	hidden.visible = false
	under.add_child(label)
	under.add_child(hidden)
	world.add_child(under)
	add_child(world)
	var screen := CanvasLayer.new()
	screen.layer = 20
	add_child(screen)
	var changed := [0]
	world.visibility_changed.connect(func() -> void: changed[0] += 1)
	label.visibility_changed.connect(func() -> void: changed[0] += 1)
	var cover := CoveredWorld.new()
	cover.cover(screen)
	check(CoveredWorld.active, "the world is covered")
	check(world.visible and label.visible and under.visible and not hidden.visible and changed[0] == 0, "and no node in it can tell")
	cover.uncover()
	check(not CoveredWorld.active and changed[0] == 0, "and uncovered again")
	cover.cover(screen)
	world.free()
	cover.uncover()
	check(not CoveredWorld.active, "a world that has gone meanwhile is no trouble")
	screen.free()


func test_screen() -> void:
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	var route := _route("nutcracker")
	ClimbV2LeaderBot.kit_up(route)
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(route, 1)
	screen.visible = false
	add_child(screen)
	check(not CoveredWorld.active, "the valley shows until the climbing screen does")
	screen.visible = true
	check(CoveredWorld.active, "and isn't drawn under it")
	var look := screen.look as ClimbLookLive
	look.sound.mute = true
	screen.director.go(&"climb")
	for i in 90:
		look.frame(1.0 / 30.0)
	var hidden := look.backdrop.hidden_to
	check(hidden > 200.0 and hidden < look.screen_size.x, "the view behind the rock is skipped (to x = %d)" % int(hidden))
	var at := look.to_wall(Vector2(hidden, 270.0))
	check(at.x < float(look.paint.arete), "and shows from before the arete")
	var partner := (screen.climber as ClimberArt).partner
	screen.climber._step(0.0)
	check(partner.in_view() and partner._bake.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "your partner is painted while you're near them")
	screen.world.position.y += 3000.0
	screen.climber._step(0.0)
	check(not partner.in_view() and partner._bake.render_target_update_mode == SubViewport.UPDATE_DISABLED, "and not once they're far below the view")
	look.wall_sprite.visible = false
	look.frame(0.0)
	check(look.backdrop.hidden_to == 0.0, "with no rock in front of it all of it is drawn")
	screen.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	check(not CoveredWorld.active, "closing the climb brings the valley back")
	world.queue_free()
