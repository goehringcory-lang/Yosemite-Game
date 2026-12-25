extends Node
## Plays every route on the real climbing screen, frame by frame, the way a
## player would (a bot presses the keys' actions through the screen's own
## handlers, resolves crux checks and nights), and checks it tops out, draws
## every phase without errors, and reports once.
## Run (it needs a window): xvfb-run -a godot --path . res://tests/climb_screen_test.tscn

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	await test_controls()
	await test_reach_on_screen()
	await test_checks_on_screen()
	await test_weather_on_screen()
	test_country()
	await test_light()
	await test_presentation()
	for r in Guidebook.routes():
		await play_route(r)
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


## Reading the wall: the line up each pitch (chalk and the topo sketch),
## looking up the pitch with Down, the first pitch's look on its own, the
## wind rising with height, the rope's bounce, and the view from the top.
func test_presentation() -> void:
	var nose: RouteData = load("res://data/routes/the_nose.tres")
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "quickdraw": 6, "rope": 1, "cam": 10, "aiders": 2, "ascenders": 2, "haul_bag": 1, "portaledge": 1}
	GameClock.paused = true
	GameClock.minutes = 8 * 60
	var game: ClimbMinigame = load("res://scenes/climb/climb_minigame.tscn").instantiate()
	game.setup(nose, 6)
	game.state.conditions = WallWeather.CALM.duplicate()
	add_child(game)
	await get_tree().process_frame
	var line_ok := game.state.line.size() == game.state.top_row - 1
	for r: int in game.state.line:
		line_ok = line_ok and not game.state.hold_at(r, game.state.line[r]).is_empty()
	check(line_ok, "every row of the pitch has its line, on a real hold")
	game.skip_intro()
	check(game._scout_t == 0.0, "the first pitch looks up its line on its own")
	await get_tree().create_timer(1.8).timeout
	check(game._look > 0.0 and game._view_row > game._shown.y + 0.5, "...and the view rises up the pitch (%.2f)" % game._look)
	var before := Vector3i(game.state.col, game.state.row, game.state.pitch)
	game._move_t = 1.0
	var ev := InputEventAction.new()
	ev.action = "move_up"
	ev.pressed = true
	game._climb_input(ev)
	check(game._scout_t < 0.0, "climbing on stops the look")
	await get_tree().create_timer(1.2).timeout
	check(game._look == 0.0, "...and the view comes back to you")
	Input.action_press("move_down")
	await get_tree().create_timer(1.2).timeout
	check(game.reading_line() and game._look > 0.9, "holding Down looks up the pitch")
	Input.action_release("move_down")
	var low := game.exposure()
	game.state.pitch = 6
	game.state._start_pitch()
	game._new_pitch()
	check(game.exposure() > low and game.exposure() <= 1.0, "high on the wall it's more exposed (%.2f > %.2f)" % [game.exposure(), low])
	var mode := Sound.ambience()
	Sound.set_ambience("climb")
	var sound_targets := Sound.bed_targets()
	Sound.set_ambience(mode)
	check(sound_targets.amb_wind > 0.7, "...and the wind is up (%.2f)" % sound_targets.amb_wind)
	game._mark_height(6)
	check(game._height_mark.ends_with("ft up"), "a belay past a 500 ft mark calls it out (%s)" % game._height_mark)
	game.state.events.append({"type": "fall"})
	game._events()
	check(game._fell and game._twang < 1.0, "a fall starts in the air: the rope isn't tight yet")
	game._fell = false
	game._catch(3.0)
	check(game._twang == 1.0 and game._hitstop > 0.0 and game._shake >= 5.0, "the catch sets the rope bouncing, with a beat held and a jolt")
	game.state.status = ClimbState.Status.TOPPED_OUT
	game.state.events.append({"type": "topout"})
	game._events()
	check(game._summit_age == 0.0 and game._phase == ClimbMinigame.Phase.CLIMB, "topping out opens the view from the top")
	for i in 30:
		await get_tree().process_frame
	press(game, "interact")
	check(game._phase != ClimbMinigame.Phase.RESULT, "a key too soon doesn't skip the view")
	game._summit_age = ClimbMinigame.SUMMIT_SKIP
	await get_tree().process_frame
	check(game._summit_view.visible and game._summit_view._people, "it opens on the two of you, on the rock of the real top")
	press(game, "interact")
	for i in 3:
		await get_tree().process_frame
	check(game._phase == ClimbMinigame.Phase.RESULT, "...a key after it brings the result card")
	game.queue_free()
	await get_tree().process_frame


## Every climb looks out on the country that really stands beside it
## (tools/vistas/bake.py wall), painted a pixel to a screen pixel, with how far
## away each thing is, so it moves as it should while you climb.
func test_country() -> void:
	for file in DirAccess.get_files_at("res://data/routes"):
		if not file.ends_with(".tres"):
			continue
		var id := "wall_" + file.get_basename()
		var facts := VistaPicture.facts(id)
		check(facts.has("climb_m") and facts.has("level") and int(facts.size[0]) == ClimbVista.SCREEN.x, "%s has its real view" % file.get_basename())
		var reach: Texture2D = load("%s%s/reach.webp" % [VistaPicture.DIR, id])
		check(reach != null and Vector2i(reach.get_size()) == Vector2i(int(facts.size[0]), int(facts.size[1])), "...and knows how far away it all is")
	# What the shader sees from lower down: the nearest thing that reaches up to
	# the line of sight. Half Dome, from Washington Column, stands higher over
	# the foot of the route than over its top.
	var facts := VistaPicture.facts("wall_astroman")
	var dome := skyline(facts, 720, 0.0)
	check(skyline(facts, 720, float(facts.climb_m)) > dome + 1.5, "Half Dome stands over you at the foot of Astroman")
	# The search for it skips blocks of rows that stand too low: none may stand
	# higher than the picture says it does (reach.webp's third channel).
	check(crests_hold(facts, "wall_astroman"), "no block of the view stands higher than its crest")
	# The campfires of a night on the Nose are down on the Valley's floor.
	var pic := VistaPicture.new()
	pic.show_view("wall_the_nose")
	var fires := pic.lights_on(ClimbMinigame.VALLEY_FLOOR_M, 300.0, 16)
	check(fires.size() >= 4 and Array(fires).all(func(at: Vector2) -> bool: return at.y > VistaPicture.horizon_of(pic.meta)), "campfires burn on the Valley floor, all below you (%d)" % fires.size())
	pic.free()
	# A climb without a real view still paints one: the floor's far edge keeps
	# to the foot of the near ridge as it all sinks.
	var painted := ClimbVista.build(ClimbProfiles.get_profile("the_nose").duplicate(true), ClimbVista.palette(ClimbSky.palette(12.0), GameClock.season), 5)
	var ground: Dictionary = painted.layers.back()
	var ridge: Dictionary = painted.layers[2]
	check(is_equal_approx(ClimbVista.layer_y(ground, 1.0) - ClimbVista.layer_y(ground, 0.0), ClimbVista.layer_y(ridge, 1.0) - ClimbVista.layer_y(ridge, 0.0)), "the floor's far edge sinks with the near ridge")
	check(is_equal_approx(ClimbVista.layer_y(ground, 0.0) + float(ground.edge), ClimbLandscape.FLOOR_TOP), "the floor starts at the far walls' feet")
	for layer: Dictionary in painted.layers:
		check(layer.image.get_width() == ClimbVista.SCREEN.x, "each layer of the view holds a pixel for every screen pixel")


## How high (degrees) the land stands in column [param x] of a climb's view
## with the eye lowered [param metres].
func skyline(facts: Dictionary, x: int, metres: float) -> float:
	var reach: Image = (load("%swall_astroman/reach.webp" % VistaPicture.DIR) as Texture2D).get_image()
	if reach.is_compressed():
		reach.decompress()
	var best := -90.0
	for row in reach.get_height():
		var far := VistaPicture._far(reach, x, row)
		if far < 100000.0:
			best = maxf(best, rad_to_deg(atan(tan(deg_to_rad(VistaPicture.up_of(facts, (row + 0.5) / VistaPicture.TEXELS))) + metres / far)))
	return best


## True when every block of 8 rows in a few columns of the view stands no
## higher, from partway up, than the shader's bound for it (crest in
## vista_picture.gdshader).
func crests_hold(facts: Dictionary, id: String) -> bool:
	var reach: Image = (load("%s%s/reach.webp" % [VistaPicture.DIR, id]) as Texture2D).get_image()
	if reach.is_compressed():
		reach.decompress()
	for x: int in [520, 700, 811, 950]:
		for top in range(0, reach.get_height() - 8, 8):
			var foot := reach.get_pixel(x, top).b8
			var edge := tan(deg_to_rad(VistaPicture.up_of(facts, top / VistaPicture.TEXELS)))
			for share: float in [0.3, 0.7, 1.0]:
				var bound := lerpf(edge, 1e6 if foot == 255 else tan(deg_to_rad(foot * 0.3 - 30.0)), share)
				for row in range(top, top + 8):
					var slope := tan(deg_to_rad(VistaPicture.up_of(facts, (row + 0.5) / VistaPicture.TEXELS)))
					if slope + share * float(facts.climb_m) / VistaPicture._far(reach, x, row) > bound + 0.0001:
						return false
	return true


## On High graphics real light falls on the wall: the sun by day, the
## headlamp after dark. On both settings the wall is painted in its granite's
## own ramp and has its own shader, which moves the stone along that ramp.
func test_light() -> void:
	var route: RouteData = load("res://data/routes/the_nose.tres")
	var game: ClimbMinigame = load("res://scenes/climb/climb_minigame.tscn").instantiate()
	game.setup(route, 6)
	game.state.conditions = WallWeather.CALM.duplicate()
	add_child(game)
	await get_tree().process_frame
	check(game._wall_view != null and game._wall_view.material is ShaderMaterial, "the wall has its own shader")
	# The valley falls away as you climb: the pines you start among sink out
	# of sight, and the real country beside the wall drops as your eye rises.
	var trees: Dictionary = game._layers.back()
	check(trees.get("foreground", false), "the pines at the foot of the wall are their own layer")
	check(ClimbVista.layer_y(trees, 1.0) > 150.0, "high up, the pines are out of sight below")
	check(game._country != null and game._country_view.get_index() < game._wall_view.get_index(), "the real view stands behind the wall")
	var low := game._country_at()
	game.state.pitch = 8
	var high := game._country_at()
	check(low.x > 850.0 and high.x < 150.0, "from the foot of the Nose to its top the eye rises with you (%.0f m below it, then %.0f)" % [low.x, high.x])
	check(high.y < low.y - 60.0, "...and the level line climbs the screen as the Valley opens out below")
	game.state.pitch = 0
	# Light by the hour: a warm rim from the east in the morning, your
	# shadow thrown west; none of either at night.
	var sun := game._sun_on_you()
	check(sun.has("rim") and sun.has("shadow"), "the light on you is worked out")
	check(ClimbSky.stars(ClimbSky.palette(6.0)) < 0.1, "six in the morning is dawn, not a starry night")
	# The day sky keeps its blues: the top band is the sky's own colour, not
	# the palette's purple.
	var bands := ClimbVista.band_colors(ClimbSky.palette(12.0))
	check(bands.size() == ClimbVista.BANDS and bands[0].b > bands[0].r + 0.3, "the midday sky's top band is blue")
	check(int(game._wall_view.material.get_shader_parameter("ramp_count")) == ClimbRock.RAMP_STEPS, "the wall's shader knows the granite ramp")
	# The finished wall keeps to its granite's ramp and that ramp stained
	# peach, with a little lichen and chalk: a few flat tones, no grain.
	var pal := ClimbSky.palette(12.0)
	var wall := ClimbWall.paint(game.state, "elcap", pal, 5)
	var ramp: PackedColorArray = wall.ramp
	var q: Image = wall.image
	var seen := {}
	var on_ramp := 0
	var stone := 0
	var tones := {}
	for col in ramp:
		tones[col.to_rgba32() | 0xff] = true
	for y in range(0, q.get_height(), 3):
		for x in range(0, q.get_width(), 3):
			var c := q.get_pixel(x, y)
			if c.a < 0.9:
				continue
			stone += 1
			seen[c.to_rgba32()] = true
			if tones.has(Color(c.r, c.g, c.b).to_rgba32() | 0xff):
				on_ramp += 1
	check(stone > 0 and on_ramp > stone * 0.4, "much of the wall is on its granite ramp (%d of %d)" % [on_ramp, stone])
	check(seen.size() <= 60, "the whole wall is painted in a few flat tones (%d)" % seen.size())
	if not LitSprites.active():
		check(game._light == null, "on Low there is no real light on the wall")
		game.queue_free()
		return
	check(game._wall_view != null and game._wall_view.material is ShaderMaterial, "the wall is drawn with real light")
	check(game._wall_view.light_mask == LitSprites.LIT_LAYER, "only the wall is on the light layer")
	game._start_minutes = 8 * 60
	game._paint_scenery()
	await get_tree().process_frame
	check(game._light.sun_on and not game._light.headlamp.enabled, "the morning sun lights the wall, the headlamp is off")
	check(game._light.sun_travel.x < 0.0, "the morning sun comes from the east (the right)")
	game._start_minutes = 23 * 60
	game._paint_scenery()
	await get_tree().process_frame
	check(game._light.headlamp.enabled and not game._light.sun_on, "after dark the headlamp lights the wall")
	check(game._light.headlamp.position.distance_to(game._torso()) < 30.0, "the headlamp is on the climber")
	check(game._light.headlamp.range_layer_min == game.layer and game._light.headlamp.range_layer_max == game.layer, "the headlamp reaches the climbing screen's canvas layer")
	game.queue_free()
	await get_tree().process_frame


## The keys do what they say: arrows climb, Space protects, Shift + arrow jugs
## a fixed rope, E chalks, and Esc asks before retreating.
func test_controls() -> void:
	var nose: RouteData = load("res://data/routes/the_nose.tres")
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "quickdraw": 6, "rope": 1, "cam": 10, "aiders": 2, "ascenders": 2, "haul_bag": 1, "portaledge": 1}
	Inventory.items.clear()
	Inventory.add("acorn_cake", 4)
	GameClock.paused = true
	var game: ClimbMinigame = load("res://scenes/climb/climb_minigame.tscn").instantiate()
	game.setup(nose, 6)
	game.state.conditions = WallWeather.CALM.duplicate()
	add_child(game)
	await get_tree().process_frame
	check(game._phase == ClimbMinigame.Phase.INTRO, "the route card comes first")
	press(game, "move_up")
	check(game.state.row == 0, "nothing moves while the card is up")
	press(game, "interact")
	check(game._phase == ClimbMinigame.Phase.CLIMB, "E starts the climb")
	press(game, "interact")
	check(Inventory.count("acorn_cake") == 4 and game.state.stamina == ClimbState.MAX_STAMINA, "a second tap of E doesn't eat at full stamina")
	game._move_t = 1.0
	Input.action_press("assist")
	var before := game.state.jug_moves
	for a in ["move_up", "move_left", "move_right"]:
		game._move_t = 1.0
		press(game, a)
		if game.state.jug_moves > before:
			break
	Input.action_release("assist")
	check(game.state.jug_moves == before + 1, "Shift + an arrow jugs the Nose's fixed rope")
	game._move_t = 1.0
	var row := game.state.row
	var moved := false
	for a in ["move_up", "move_left", "move_right"]:
		game._move_t = 1.0
		press(game, a)
		moved = moved or game.state.row > row
		if moved:
			break
	check(moved, "an arrow climbs")
	game._move_t = 1.0
	press(game, "interact")
	check(game.state.chalked_this_pitch, "E chalks up on the wall")
	press(game, "ui_cancel")
	check(game._phase == ClimbMinigame.Phase.PAUSE, "Esc asks before retreating")
	press(game, "ui_cancel")
	check(game._phase == ClimbMinigame.Phase.CLIMB and game.state.status == ClimbState.Status.CLIMBING, "Esc again keeps climbing")
	var finished := [false]
	game.finished.connect(func(_ok, _minutes): finished[0] = true)
	press(game, "ui_cancel")
	press(game, "interact")
	check(game.state.status == ClimbState.Status.RETREATED, "Esc, then E, retreats")
	# The result card can't be skipped: not while the retreat plays, and not in its first half second.
	press(game, "interact")
	press(game, "ui_cancel")
	check(not finished[0] and game._phase != ClimbMinigame.Phase.RESULT, "taps during the retreat don't skip the result card")
	game._result_delay = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	check(game._phase == ClimbMinigame.Phase.RESULT, "the result card comes up")
	press(game, "interact")
	check(not finished[0], "a tap right as the result card comes up doesn't dismiss it")
	game._result_age = 1.0
	press(game, "use_tool")
	check(finished[0], "Space leaves the result card")
	game.queue_free()
	await get_tree().process_frame
	await test_screen_details()


## Smaller screen behavior: Space on the route card, the crux meter's grace,
## the late-start card, and the toolbar next to the hints.
func test_screen_details() -> void:
	var firefall: RouteData = load("res://data/routes/firefall_slab.tres")
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "quickdraw": 6, "rope": 1}
	Inventory.items.clear()
	GameClock.paused = true
	GameClock.minutes = 8 * 60
	var game: ClimbMinigame = load("res://scenes/climb/climb_minigame.tscn").instantiate()
	game.setup(firefall, 3)
	game.state.conditions = WallWeather.CALM.duplicate()
	add_child(game)
	await get_tree().process_frame
	press(game, "use_tool")
	check(game._phase == ClimbMinigame.Phase.CLIMB, "Space starts the climb from the route card")
	# A second Up right after stepping onto a crux doesn't spend the check.
	game.state.pending = {"kind": "timing", "name": "The bulge", "window": 0.3, "row": 3, "cell": Vector2i(2, 3)}
	game._start_crux()
	press(game, "move_up")
	check(game._phase == ClimbMinigame.Phase.CRUX and game.state.slipped_cruxes == 0, "the crux meter ignores a double-tap at first")
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	press(game, "move_up")
	# It missed, with no food to try again on: you're off, but for one hand.
	check(game.state.slipped_cruxes == 1 and game.state.pending.get("kind", "") == "save", "...and answers after the grace")
	game._resolve_crux("slip")
	check(game._phase == ClimbMinigame.Phase.CLIMB and game.state.falls == 1, "let the hold go as well and you fall")
	# Miss the green with food in the pack: the meter waits until you eat.
	Inventory.add("dried_apples", 1)
	game.state.pending = {"kind": "timing", "name": "The bulge", "window": 0.3, "row": 3, "cell": Vector2i(2, 3)}
	game._start_crux()
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	game._crux.pos = 0.0
	game._crux.center = 0.6
	press(game, "use_tool")
	check(game._phase == ClimbMinigame.Phase.CRUX and game._crux.kind == "pumped" and game.state.slipped_cruxes == 2, "a miss with food in the pack leaves you pumped")
	check(game.flow == 0, "a miss ends the flow")
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	press(game, "use_tool")
	check(game._crux.kind == "pumped" and Inventory.count("dried_apples") == 1, "Space doesn't eat by accident")
	press(game, "interact")
	check(game._crux.kind == "timing" and Inventory.count("dried_apples") == 0, "E eats and brings the meter back")
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	game._crux.pos = game._crux.center
	press(game, "use_tool")
	check(game._phase == ClimbMinigame.Phase.CLIMB and game.state.perfect_cruxes == 1, "stop in the green and you climb on")
	# A chicken wing dyno: hold to sink onto the wing, let go in the green.
	game.state.pending = {"kind": "dyno", "name": "Chicken wing dyno", "window": 0.3, "row": 3, "cell": Vector2i(2, 3)}
	game._start_crux()
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	press(game, "use_tool")
	game._update_crux(0.05)
	check(game._crux.holding and game._crux.charge > 0.0, "holding Space sinks onto the chicken wing")
	game._crux.charge = game._crux.center
	release(game, "use_tool")
	check(game._phase == ClimbMinigame.Phase.CLIMB and game.state.perfect_cruxes == 2, "let go in the green and you lunge to the slot")
	check(game.flow == 2 and game.best_flow == 2 and game._hitstop > 0.0, "two perfects in a row are a flow of 2, and the moment holds")
	# Hold on too long and the wing slips out.
	Inventory.add("dried_apples", 1)
	game.state.pending = {"kind": "dyno", "name": "Chicken wing dyno", "window": 0.3, "row": 3, "cell": Vector2i(2, 3)}
	game._start_crux()
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	press(game, "move_up")
	game._update_crux(2.0)
	check(game._crux.kind == "pumped" and game.state.slipped_cruxes == 3, "sink too far on the wing and you miss the dyno")
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	press(game, "interact")
	check(game._crux.kind == "dyno" and not game._crux.holding, "eating brings the dyno back")
	# Hold to tap (Settings): a crux of quick taps answers to one long press.
	Settings.ensure_loaded()
	game.state.pending = {"kind": "mash", "name": "The offwidth", "need": 6, "row": 3, "cell": Vector2i(2, 3)}
	game._start_crux()
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	Input.action_press("move_up")
	game._update_crux(1.0)
	check(game._crux.kind == "mash" and game._crux.done == 0, "holding Up does nothing with Hold to tap off")
	Settings.hold_taps = true
	game._update_crux(0.25)
	check(game._crux.done == 1, "with it on, the held key taps by itself")
	Input.action_release("move_up")
	game._crux.done = 0
	game._crux.hold = 0.0
	game.hold_crux(0.5, true)
	check(game._crux.done == 2, "with it on, holding Up taps four times a second")
	game.hold_crux(0.2, false)
	game.hold_crux(0.2, true)
	check(game._crux.done == 2, "letting go starts the count again")
	game.hold_crux(1.0, true)
	check(game._phase == ClimbMinigame.Phase.CLIMB, "...and a long hold finishes the crux")
	game.state.pending = {"kind": "rhythm", "name": "The layback", "row": 3, "cell": Vector2i(2, 3)}
	game._start_crux()
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	var before_left: float = game._crux.time_left
	press(game, "move_right")
	check(game._crux.done == 1 and is_equal_approx(game._crux.time_left, before_left), "with it on, the wrong side still counts on a left-right crux")
	game.hold_crux(2.0, true)
	check(game._phase == ClimbMinigame.Phase.CLIMB, "...and holding a side finishes it")
	Settings.hold_taps = false
	game.state.pending = {}
	game._phase = ClimbMinigame.Phase.CLIMB
	game._crux = {}
	Inventory.items.clear()
	game.queue_free()
	await get_tree().process_frame
	# Starting a day climb at 11:30 PM isn't allowed from the route card either.
	GameClock.minutes = 23 * 60 + 30
	game = load("res://scenes/climb/climb_minigame.tscn").instantiate()
	game.setup(firefall, 3)
	game.state.conditions = WallWeather.CALM.duplicate()
	add_child(game)
	await get_tree().process_frame
	press(game, "interact")
	check(game._phase == ClimbMinigame.Phase.INTRO, "a climb that would run past 2 AM doesn't start")
	game.queue_free()
	await get_tree().process_frame
	GameClock.minutes = 8 * 60


## A wet, windy, hot day and a high-country storm all draw, and the
## lightning ends the climb with the result card.
func test_weather_on_screen() -> void:
	var peak: RouteData = load("res://data/routes/cathedral_peak.tres")
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "quickdraw": 6, "rope": 1, "cam": 6}
	Inventory.items.clear()
	GameClock.paused = true
	GameClock.minutes = 14 * 60 + 40
	var game: ClimbMinigame = load("res://scenes/climb/climb_minigame.tscn").instantiate()
	game.setup(peak, 4)
	game.state.conditions = WallWeather.CALM.duplicate()
	game.state.conditions.merge({"storm_hour": 14.5, "lightning": true, "wind": true, "dry_hour": 24.0}, true)
	add_child(game)
	await get_tree().process_frame
	var foot := game._wall_tex.get_image()
	check(game._wall_tex.get_size() == Vector2(ClimbMinigame.SCREEN.x, ClimbLayout.wall_height(game.state.top_row)), "the 32px wall reports the menu-grid size, with the ground at its foot right across the screen (%s)" % game._wall_tex.get_size())
	check(foot.get_width() == int(ClimbMinigame.SCREEN.x) * 2, "...and holds twice the pixels")
	check(foot.get_pixel(foot.get_width() - 20, foot.get_height() - 20).a == 1.0 and foot.get_pixel(foot.get_width() - 20, 40).a == 0.0, "...ground at the bottom right, the open view above it")
	press(game, "interact")
	check(game.state.is_stormy() and game.state.is_windy() and game._wetness() == 1.0, "a stormy, windy day on the peak")
	for i in 20:
		await get_tree().process_frame
	game.state.minutes += 60
	var before := Vector3i(game.state.col, game.state.row, game.state.pitch)
	game.state.interactive = false
	game.state.move(0 if not game.state.hold_at(1, game.state.col).is_empty() else (-1 if not game.state.hold_at(1, game.state.col - 1).is_empty() else 1))
	game._after_action(before)
	check(game.state.status == ClimbState.Status.RETREATED, "the lightning sends you down on the screen")
	for i in 10:
		await get_tree().process_frame
	game._result_delay = 0.0
	for i in 3:
		await get_tree().process_frame
	check(game._phase == ClimbMinigame.Phase.RESULT, "...and the result card comes up")
	game.queue_free()
	await get_tree().process_frame
	# A hot summer afternoon on the Apron, with yesterday's rain still drying.
	var apron: RouteData = load("res://data/routes/glacier_point_apron.tres")
	GameClock.minutes = 13 * 60
	game = load("res://scenes/climb/climb_minigame.tscn").instantiate()
	game.setup(apron, 4)
	game.state.conditions = WallWeather.CALM.duplicate()
	game.state.conditions.merge({"hot": true, "dry_hour": 13.5}, true)
	add_child(game)
	await get_tree().process_frame
	press(game, "interact")
	check(game.state.is_hot() and game.state.is_wet() and game._wetness() > 0.0 and game._wetness() < 1.0, "a drying, hot face draws")
	for i in 20:
		await get_tree().process_frame
	game.queue_free()
	await get_tree().process_frame
	GameClock.minutes = 8 * 60


func play_route(r: RouteData) -> void:
	var kit := {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "quickdraw": 5, "rope": 1}
	for id: String in r.required_gear:
		kit[id] = maxi(int(kit.get(id, 0)), int(r.required_gear[id]))
	Gear.owned = kit
	Inventory.items.clear()
	Inventory.add("acorn_cake", 8)
	GameClock.paused = true
	GameClock.minutes = 8 * 60
	var game: ClimbMinigame = load("res://scenes/climb/climb_minigame.tscn").instantiate()
	game.setup(r, 2)
	game.state.conditions = WallWeather.CALM.duplicate()
	add_child(game)
	var done := [false, false, 0]
	game.finished.connect(func(ok, minutes): done[0] = true; done[1] = ok; done[2] = minutes)
	await get_tree().process_frame
	await get_tree().process_frame
	# The route card, then the climb.
	press(game, "interact")
	var bot := ClimbBot.new()
	var steps := 0
	var phases := {}
	var kinds := {}
	while not done[0] and steps < 4000:
		steps += 1
		phases[game._phase] = true
		if game._phase == ClimbMinigame.Phase.CRUX:
			kinds[game._crux.get("kind", "")] = true
		match game._phase:
			ClimbMinigame.Phase.CRUX:
				game._resolve_crux("perfect" if steps % 3 == 0 else "good")
			ClimbMinigame.Phase.NIGHT:
				game._night_age = 2.0
				press(game, "interact")
			ClimbMinigame.Phase.RESULT:
				game._result_age = 1.0
				press(game, "interact")
			ClimbMinigame.Phase.CLIMB:
				if game.state.status == ClimbState.Status.CLIMBING and game._move_t >= 0.6:
					var before := Vector3i(game.state.col, game.state.row, game.state.pitch)
					bot_step(game, bot)
					game._after_action(before)
				elif game.state.status != ClimbState.Status.CLIMBING:
					game._result_delay = 0.0
					await get_tree().process_frame
			ClimbMinigame.Phase.INTRO, ClimbMinigame.Phase.PAUSE:
				press(game, "interact")
		await get_tree().process_frame
	check(done[0] and done[1], "%s: topped out on the real screen (%d steps)" % [r.id, steps])
	check(done[2] > 0, "%s: the climb reports its time (%d min)" % [r.id, done[2]])
	check(phases.has(ClimbMinigame.Phase.RESULT), "%s: the result card showed" % r.id)
	if r.nights > 0:
		check(phases.has(ClimbMinigame.Phase.NIGHT), "%s: the nights on the wall played" % r.id)
		check(kinds.has("haul"), "%s: the bag was hauled at the belays" % r.id)
	if r.id == "the_nose":
		check(kinds.has("swing") and kinds.has("layback"), "%s: the King Swing and the flakes' laybacks played (%s)" % [r.id, kinds.keys()])
	if is_instance_valid(game):
		game.queue_free()
	await get_tree().process_frame


## Hold an arrow to reach, let go to grab: the screen makes the move with
## how the grab landed, keeps the hand sequence and the flow, and the
## Climbing moves assist turns it into two taps or a plain press.
func test_reach_on_screen() -> void:
	Settings.climb_moves = Settings.ClimbMoves.REACH
	var game := _nose_screen(4)
	await get_tree().process_frame
	var s := game.state
	# Find a move onto a hold that takes a reach.
	var dx := 99
	for d in [-1, 1, 0]:
		if not s.hold_at(s.row + 1, s.col + d).is_empty() and s.technique_at(s.row + 1, s.col + d) != "step":
			dx = d
			break
	if dx == 99:
		check(false, "the Nose's first move takes a reach")
		game.queue_free()
		return
	var action: String = {-1: "move_left", 0: "move_up", 1: "move_right"}[dx]
	var row := s.row
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	game._input(ev)
	check(game.reaching != null and s.row == row, "holding an arrow reaches; nothing moves yet")
	check(game.reach_hand() == ClimbState.hand_for(dx), "the reaching hand is the arrow's side (%s)" % game.reach_hand())
	# Let go in the sweet spot.
	var r := game.reaching
	r.held = r.duration * r.center
	check(is_equal_approx(game.reach_progress(), r.center), "the poses can read how far the hand has gone")
	release(game, action)
	check(game.reaching == null and s.row == row + 1, "letting go grabs, and the move is made")
	check(game.last_grab == "perfect" and s.precise_moves == 1, "let go as the ring closes: a precise move")
	check(game.move_flow == 1, "a clean move starts a flow")
	# Let go at once (not on a jug) and the hand comes back.
	game._move_t = 1.0
	for d in [-1, 1, 0]:
		var t := s.technique_at(s.row + 1, s.col + d)
		if t != "step" and t != "jug" and s.pending.is_empty():
			row = s.row
			var st := s.stamina
			game.start_reach(d)
			game._grab()
			check(game.reaching == null and s.row == row and s.stamina == st, "let go at once and the hand comes back, free")
			game.start_reach(d)
			ev = InputEventAction.new()
			ev.action = "move_down"
			ev.pressed = true
			game._input(ev)
			check(game.reaching == null and s.row == row, "Down brings a reaching hand back")
			break
	# Hold on too long and the hand slaps on by itself.
	game._move_t = 1.0
	var d2 := 99
	for d in [-1, 1, 0]:
		if not s.hold_at(s.row + 1, s.col + d).is_empty() and s.technique_at(s.row + 1, s.col + d) != "step":
			d2 = d
			break
	if d2 != 99 and s.pending.is_empty():
		var a2: String = {-1: "move_left", 0: "move_up", 1: "move_right"}[d2]
		row = s.row
		ev = InputEventAction.new()
		ev.action = a2
		ev.pressed = true
		game._input(ev)
		for i in 120:
			game._process(1.0 / 60.0)
			if game.reaching == null:
				break
		check(game.reaching == null and s.row == row + 1 and game.last_grab == "sloppy", "hang on too long and you slap on (sloppy)")
		check(game.move_flow == 0, "a sloppy grab ends the flow")
	# Five clean moves in a row ease the pump.
	game.move_flow = ClimbMinigame.FLOW_EASE - 1
	s.pump = 3
	s.stamina = ClimbState.MAX_STAMINA
	game._move_t = 1.0
	var d3 := 99
	for d in [0, -1, 1]:
		if not s.hold_at(s.row + 1, s.col + d).is_empty() and s.technique_at(s.row + 1, s.col + d) != "step" and s.sequence_for(d) != "bump":
			d3 = d
			break
	if d3 != 99 and s.pending.is_empty():
		var change := s.pump_change(s.hold_at(s.row + 1, s.col + d3))
		game.start_reach(d3)
		game.reaching.held = game.reaching.duration * game.reaching.center
		game._grab()
		check(game.move_flow == ClimbMinigame.FLOW_EASE and s.pump <= clampi(3 + change, 0, ClimbState.PUMP_MAX) - 1, "five clean moves in a row ease the pump")
		check(is_equal_approx(s.flow_window, ClimbMinigame.FLOW_CRUX_WINDOW), "...and widen the next crux's green")
	# Tap twice: the first tap reaches, the second grabs.
	Settings.climb_moves = Settings.ClimbMoves.TWO_TAPS
	s.pending = {}
	game._phase = ClimbMinigame.Phase.CLIMB
	game._move_t = 1.0
	var d4 := 99
	for d in [0, -1, 1]:
		if not s.hold_at(s.row + 1, s.col + d).is_empty() and s.technique_at(s.row + 1, s.col + d) != "step":
			d4 = d
			break
	if d4 != 99:
		var a4: String = {-1: "move_left", 0: "move_up", 1: "move_right"}[d4]
		row = s.row
		ev = InputEventAction.new()
		ev.action = a4
		ev.pressed = true
		game._input(ev)
		release(game, a4)
		check(game.reaching != null and s.row == row, "Tap twice: letting go doesn't grab")
		game.reaching.held = game.reaching.duration * game.reaching.center
		game._input(ev)
		check(game.reaching == null and s.row == row + 1, "...the second tap does")
	# Simple: a press moves straight onto the hold, as before.
	Settings.climb_moves = Settings.ClimbMoves.SIMPLE
	s.pending = {}
	game._phase = ClimbMinigame.Phase.CLIMB
	game._move_t = 1.0
	row = s.row
	var precise := s.precise_moves + s.sloppy_moves
	for d in ["move_up", "move_left", "move_right"]:
		ev = InputEventAction.new()
		ev.action = d
		ev.pressed = true
		game._input(ev)
		if s.row > row:
			break
	check(game.reaching == null and s.row == row + 1 and s.precise_moves + s.sloppy_moves == precise, "Simple: a press moves, every grab good")
	Settings.climb_moves = Settings.ClimbMoves.REACH
	game.queue_free()
	await get_tree().process_frame


## A new screen on the Nose with the big-wall rack, past the route card.
func _nose_screen(seed := 6) -> ClimbMinigame:
	var nose: RouteData = load("res://data/routes/the_nose.tres")
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "quickdraw": 6, "rope": 1, "cam": 10, "aiders": 2, "ascenders": 2, "haul_bag": 1, "portaledge": 1}
	Inventory.items.clear()
	Inventory.add("acorn_cake", 4)
	Inventory.add("trail_mix", 4)
	GameClock.paused = true
	GameClock.minutes = 8 * 60
	var game: ClimbMinigame = load("res://scenes/climb/climb_minigame.tscn").instantiate()
	game.setup(nose, seed)
	game.state.conditions = WallWeather.CALM.duplicate()
	add_child(game)
	game.skip_intro()
	return game


## Climbs the screen's state until [param predicate] holds, answering cruxes.
func _climb_until(game: ClimbMinigame, predicate: Callable) -> bool:
	var s := game.state
	for i in 300:
		if predicate.call(s):
			return true
		if not s.pending.is_empty():
			s.resolve_crux("good")
			continue
		s.stamina = ClimbState.MAX_STAMINA
		for d in [0, -1, 1]:
			if not s.hold_at(s.row + 1, s.col + d).is_empty():
				s.move(d)
				break
	return false


## Runs [param frames] of a ClimbCheck on the screen, holding what
## [param pilot] says (and letting it press keys through the screen).
## The screen's own _process is held off meanwhile: it would step the check
## too, by the real frame time and with no keys held, so on a slow machine
## the check would run down its clock between the pilot's steps.
func _drive(game: ClimbMinigame, pilot: Callable, frames := 1200) -> void:
	var was := game.is_processing()
	game.set_process(false)
	for i in frames:
		if game._phase != ClimbMinigame.Phase.CRUX or not game._crux.has("check"):
			break
		var held: Dictionary = pilot.call(game._crux.check)
		game.step_check(1.0 / 60.0, held)
		if i % 20 == 0:
			await get_tree().process_frame
	game.set_process(was)


## The swing, the layback, the piton and the haul on the real screen: they
## start, take the keys, draw, and hand their result back to the climb.
func test_checks_on_screen() -> void:
	# The King Swing: the panel's up, the climber's out on the rope, Space grabs.
	var game := _nose_screen()
	await get_tree().process_frame
	game.state.pending = {"kind": "swing", "name": "King Swing", "window": 0.25, "row": 3, "cell": Vector2i(2, 3), "index": 1, "count": 1}
	game._start_crux()
	check(game._crux.get("check") is SwingCheck, "the King Swing is played by its own rules on the screen")
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	var hanging := game._torso()
	for i in 40:
		game.step_check(1.0 / 60.0, {"right": true})
	await get_tree().process_frame
	check(game._torso().x > hanging.x + 4.0, "the climber swings out across the wall (%.0f to %.0f)" % [hanging.x, game._torso().x])
	await _drive(game, func(sw: SwingCheck) -> Dictionary:
		if sw.angle >= sw.green_from() + sw.window * 0.2 and absf(sw.speed) < 0.15:
			press(game, "use_tool")
			return {}
		if sw.amplitude() < SwingCheck.TARGET + 0.02:
			return {"right": sw.speed >= 0.0, "left": sw.speed < 0.0}
		return {})
	check(game._phase == ClimbMinigame.Phase.CLIMB and game.state.pending.is_empty() and game._crux_result in ["perfect", "good"],
		"Space at the top of the swing grabs the crack (%s)" % game._crux_result)
	# A grab that's short says so, and you eat before the next try.
	game.state.pending = {"kind": "swing", "name": "King Swing", "window": 0.25, "row": 3, "cell": Vector2i(2, 3), "index": 1, "count": 1}
	game._start_crux()
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	press(game, "use_tool")
	await get_tree().process_frame
	check(game._crux.get("kind", "") == "pumped" and game._crux_result == "slip_short", "a grab too soon misses, and says why (%s)" % game._crux_result)
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	press(game, "interact")
	check(game._crux.get("check") is SwingCheck and game._crux.check.angle == 0.0, "after eating, the swing starts again from hanging")
	game.queue_free()
	await get_tree().process_frame

	# A layback: Space pulls, Up steps.
	game = _nose_screen()
	await get_tree().process_frame
	game.state.pending = {"kind": "layback", "name": "The layback", "window": 0.22, "row": 3, "cell": Vector2i(2, 3), "index": 1, "count": 2}
	game._start_crux()
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	check(game._crux.get("check") is LaybackCheck, "a layback is played by its own rules")
	var steps0 := game._step
	await _drive(game, func(l: LaybackCheck) -> Dictionary:
		if l.tension >= (l.band_from() + l.band_to()) / 2.0:
			press(game, "move_up")
			return {}
		return {"pull": true})
	check(game._phase == ClimbMinigame.Phase.CLIMB and game._crux_result == "perfect" and game._step >= steps0 + LaybackCheck.NEED,
		"pulling into the green and stepping walks up the flake (%s)" % game._crux_result)
	# With Hold to tap, holding Up steps whenever the tension's right.
	Settings.hold_taps = true
	game.state.pending = {"kind": "layback", "name": "The layback", "window": 0.22, "row": 3, "cell": Vector2i(2, 3), "index": 1, "count": 2}
	game._start_crux()
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	var feather := [true]
	await _drive(game, func(l: LaybackCheck) -> Dictionary:
		# pull up into the green, then ease off a little, and keep holding Up
		if l.tension > l.band_to() - 0.02:
			feather[0] = false
		elif l.tension < l.band_from() + 0.04:
			feather[0] = true
		return {"pull": feather[0], "up": true})
	check(game._phase == ClimbMinigame.Phase.CLIMB and game._crux_result in ["perfect", "good"], "with Hold to tap, holding Up steps in the green (%s)" % game._crux_result)
	Settings.hold_taps = false
	game.queue_free()
	await get_tree().process_frame

	# An aid move on the Great Roof: Shift + an arrow nails a pin first.
	game = _nose_screen(7)
	await get_tree().process_frame
	game.state.pitch = 6
	game.state._start_pitch()
	game._new_pitch()
	var aid_dx := [99]
	var found := _climb_until(game, func(s: ClimbState) -> bool:
		for d in [0, -1, 1]:
			if s.can_aid(d):
				aid_dx[0] = d
				return s.pending.is_empty()
		return false)
	check(found, "there's a move to aid on the Great Roof")
	game._move_t = 1.0
	var row := game.state.row
	Input.action_press("assist")
	press(game, {-1: "move_left", 0: "move_up", 1: "move_right"}[aid_dx[0]])
	Input.action_release("assist")
	check(game._phase == ClimbMinigame.Phase.CRUX and game._crux.get("check") is NailCheck and game.state.row == row, "Shift + an arrow on a hard move means nailing a pin first")
	await get_tree().process_frame
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	await _drive(game, func(n: NailCheck) -> Dictionary:
		var need := n.center() - n.depth
		if absf(need) <= n.window * 0.1:
			press(game, "move_up")
		elif need >= NailCheck.drive(1.0):
			if n.swing >= 0.97:
				press(game, "use_tool")
		elif need >= NailCheck.drive(0.0):
			if absf(n.swing - (need - NailCheck.DRIVE_MIN) / (NailCheck.DRIVE_MAX - NailCheck.DRIVE_MIN)) <= 0.02:
				press(game, "use_tool")
		else:
			press(game, "move_up")
		return {})
	check(game._phase == ClimbMinigame.Phase.CLIMB and game.state.row == row + 1 and game.state.aid_moves == 1 and game._crux_result in ["nail_perfect", "nail_good"],
		"Space drives it, Up steps onto it, and the move goes (%s)" % game._crux_result)
	check(game.state.protection.back().hw == "pin", "the nailed pin is on the rope")
	await get_tree().process_frame
	game.queue_free()
	await get_tree().process_frame

	# The haul at the top of the first pitch: hold Space, let go, wiggle a snag.
	game = _nose_screen(3)
	await get_tree().process_frame
	_climb_until(game, func(s: ClimbState) -> bool: return s.row == s.top_row - 1 and s.pending.is_empty())
	var before := Vector3i(game.state.col, game.state.row, game.state.pitch)
	for d in [0, -1, 1]:
		if not game.state.hold_at(game.state.row + 1, game.state.col + d).is_empty():
			game.state.move(d)
			break
	game._after_action(before)
	check(game._phase == ClimbMinigame.Phase.CRUX and game._crux.get("check") is HaulCheck and game.state.pitch == 0, "at the belay the bag waits to be hauled")
	game._update_crux(ClimbMinigame.CRUX_GRACE + 0.05)
	Settings.hold_taps = true
	await _drive(game, func(h: HaulCheck) -> Dictionary:
		if h.snag >= 0:
			return {"left": true}
		if h.stroke >= 1.0 or (h.stroke > 0.0 and not h._was_pulling):
			return {}
		return {"pull": true})
	Settings.hold_taps = false
	check(game.state.pitch == 1 and game.state.pending.is_empty() and game._crux_result.begins_with("haul_"), "the bag comes up, Hold to tap wiggles it free, and the next pitch starts (%s)" % game._crux_result)
	await get_tree().process_frame
	game.queue_free()
	await get_tree().process_frame


## A tap of a key: an arrow that starts a reach lets go straight away (a tap
## grabs a jug cleanly, and slaps onto anything else, but still moves).
func press(game: ClimbMinigame, action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	game._input(ev)
	if game.reaching and action.begins_with("move_"):
		# let go as the ring closes (a release at once would bring the hand back)
		game.reaching.held = game.reaching.duration * game.reaching.center
		release(game, action)


func release(game: ClimbMinigame, action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = false
	game._input(ev)


## One decision, using the rules directly (like the bot in climb_bot.gd).
func bot_step(game: ClimbMinigame, bot: ClimbBot) -> void:
	bot.step(game.state)