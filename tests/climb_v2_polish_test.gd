extends Node
## Headless test of the Climbing v2 polish pass that followed the playable
## routes work (every system real):
##   - the footer hint names the key the player has bound;
##   - the result card calls out a first send, a new medal, a best time and
##     fewest falls, against the record as it stood (as v1's card does);
##   - the ghost of an aimed move is put away outside the climb phase;
##   - the HUD's cards draw in the game's font, not the engine's;
##   - the partner doesn't ask for gear on the unprotected glacier, and names
##     fixed pieces the way a sentence wants them ("the old pin"); the fall
##     tag says "Came off" on a tight top-rope and leaves when the belay or
##     the result comes up; snow and ice aren't "wet rock"; the too-high clip
##     hint offers a long sling only when there is one;
##   - ClimbStart's handoff of a v2 send: the record and medal, a night as a
##     new day, the way to the top (v2 only for the test: ClimbV2.force).
## Run: godot --headless --path . res://tests/climb_v2_polish_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	ClimbV2.force = null
	GameClock.paused = true
	var saved_minutes := GameClock.minutes
	GameClock.minutes = 9 * 60
	var saved_items: Dictionary = Inventory.items.duplicate(true)
	var saved_gear: Dictionary = Gear.owned.duplicate(true)
	test_record_calls()
	test_partner_words()
	await test_screen()
	await test_handoff()
	Inventory.items = saved_items
	Gear.owned = saved_gear
	GameClock.minutes = saved_minutes
	ClimbV2.force = null
	ClimbSystems.pins.clear()
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


func _route(id: String) -> RouteData:
	return load("res://data/routes/%s.tres" % id) as RouteData


# ----------------------------------------------------------- record call-outs

func test_record_calls() -> void:
	var r := V2Result.new()
	r.route = _route("nutcracker")
	r.success = true
	r.minutes = 200
	r.falls = 0
	check(Array(ClimbScreenV2.record_calls(r, {})) == ["First send!"], "a first send says so")
	var calls := Array(ClimbScreenV2.record_calls(r, {"count": 2, "medal": Achievements.BRONZE, "minutes": 260, "falls": 3}))
	check(calls == ["New medal!", "New best time!", "Fewest falls yet!"], "a better repeat calls out the medal, the time and the falls (%s)" % str(calls))
	check(ClimbScreenV2.record_calls(r, {"count": 2, "medal": Achievements.GOLD, "minutes": 150, "falls": 0}).is_empty(), "a repeat that beats nothing says nothing")
	r.falls = 2
	check(Array(ClimbScreenV2.record_calls(r, {"count": 1, "medal": Achievements.BRONZE, "minutes": 150, "falls": 2})).is_empty(), "the same falls again is not fewer")
	r.success = false
	check(ClimbScreenV2.record_calls(r, {}).is_empty(), "a retreat says nothing")


# ------------------------------------------------------------- the partner

func test_partner_words() -> void:
	Gear.owned = {"harness": 1, "rope": 1, "ice_axe": 1, "crampons": 1}
	var ice := ClimbDirector.new()
	ice.setup(_route("lyell_glacier"), 7)
	ice.start()
	ice.handle_verb(&"commit", true)
	ice.hang_at(Vector2(ice.session.wall.start.x, 8.0))
	var falls := ice.session.sys.falls as ClimbFalls
	check(bool(ice.session.wall.info.get("unprotected", false)), "the Lyell Glacier's pitches expect no protection")
	check(falls.geo_danger() == &"", "so there is no deck or runout warning 8 m up it (%s)" % falls.geo_danger())
	var pin := V2Piece.new()
	pin.kind = &"pin"
	pin.fixed = true
	var bolt := V2Piece.new()
	bolt.kind = &"bolt"
	bolt.fixed = true
	check(falls.piece_name(pin) == "old pin" and falls.piece_name(bolt) == "bolt", "fixed pieces are named for the middle of a sentence (%s, %s)" % [falls.piece_name(pin), falls.piece_name(bolt)])
	var text := FallsOverlay.fall_text({"drop_m": 4.0, "popped": ["pin0"], "caught_kind": "bolt"}, {"pin0": falls.piece_name(pin)})
	check(text == "Fell 4.0 m  ·  Old pin popped  ·  caught by the bolt", "and the fall tag starts each part with a capital (%s)" % text)
	# Snow and ice aren't "wet rock".
	var kick: V2Hold = null
	for h in ice.session.wall.holds:
		if h.hand and h.has_tag("axe"):
			kick = h
			break
	var step := V2Move.new()
	step.valid = true
	step.hold_id = kick.id if kick else ""
	step.security = 0.4
	step.cost = V2Cost.new()
	ice.session.mods.wet = 0.8
	check(kick != null and not falls.causes(step).has(&"wet"), "a rainy day adds no wet-rock risk to an axe placement on the glacier")
	ice.session.mods.wet = 0.0
	check(ClimbRope.ClipPhase.too_high_hint(true).contains("long sling") and not ClimbRope.ClipPhase.too_high_hint(false).contains("sling"), "the too-high clip hint only offers a long sling when there is one")
	check(FallsOverlay.fall_text({"drop_m": 0.0, "popped": [], "caught_kind": "anchor"}) == "Came off  ·  caught by the anchor", "a slip onto a tight top-rope isn't a fall of 0.0 m (%s)" % FallsOverlay.fall_text({"drop_m": 0.0, "popped": [], "caught_kind": "anchor"}))
	ice.retreat()
	# A slope with ground under it still warns.
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "rope": 1, "cam": 4, "quickdraw": 2}
	var rock := ClimbDirector.new()
	rock.setup(_route("nutcracker"), 7)
	rock.start()
	rock.handle_verb(&"commit", true)
	rock.hang_at(Vector2(rock.session.wall.start.x, 6.0))
	check((rock.session.sys.falls as ClimbFalls).geo_danger() == &"deck", "6 m up Nutcracker with nothing in is still a deck warning")
	rock.retreat()


# ------------------------------------------------------------------ screen

func test_screen() -> void:
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "rope": 1, "cam": 4, "quickdraw": 2}
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(_route("nutcracker"), 7)
	screen.auto_close = false
	add_child(screen)
	await get_tree().process_frame
	await get_tree().process_frame
	screen.director.handle_verb(&"commit", true)
	await get_tree().process_frame
	await get_tree().process_frame
	check(screen.session.phase == &"climb", "the climb is under way")
	# The ghost of an aimed move goes when you stop aiming.
	screen.director.handle_verb(&"aim_up", true)
	check(_ghost_of(screen.climber) != null, "aiming shows a ghost of the move")
	screen.director.go(&"belay")
	check(_ghost_of(screen.climber) == null, "and it is put away at the belay")
	screen.director.go(&"climb")
	await get_tree().process_frame
	await get_tree().process_frame
	# Hints name the key that works.
	var plain := screen.director.current.hint()
	check(screen._hint.text.begins_with(plain) and plain.contains("Z swap"), "the footer shows the phase's hint (%s)" % screen._hint.text)
	var saved_keys: Dictionary = Settings.keys.duplicate()
	check(Settings.set_key("climb_swap", KEY_K), "swap can be rebound to K")
	await get_tree().process_frame
	await get_tree().process_frame
	check(screen._hint.text.contains("K swap") and not screen._hint.text.contains("Z swap"), "and then the footer says K (%s)" % screen._hint.text)
	Settings.keys = saved_keys
	Settings.apply_keys()
	# The cards draw in the game's font.
	var theme_font := screen.hud.get_theme_default_font()
	var rope_card: RopeCard = _find(screen, func(n: Node) -> bool: return n is RopeCard)
	check(rope_card != null and theme_font != null and rope_card._font() == theme_font and theme_font != ThemeDB.fallback_font, "the rope card draws in the game's font, not the engine's")
	# The fall tag doesn't sit over the belay's report or the result card.
	var overlay: FallsOverlay = _find(screen, func(n: Node) -> bool: return n is FallsOverlay)
	screen.director.take_fall("pump")
	await get_tree().process_frame
	check(overlay != null and overlay._tag_left > 0.0, "a fall puts up its tag")
	screen.director.go(&"belay")
	check(overlay != null and overlay._tag_left == 0.0 and overlay._tag.modulate.a == 0.0, "and the belay takes it down")
	screen.director.go(&"climb")
	# The result card's call-out.
	var r := V2Result.new()
	r.route = _route("nutcracker")
	r.success = true
	r.minutes = 200
	screen._record_before = {}
	screen.result = r
	screen._show_result_card(r)
	var texts: Array = []
	_labels(screen._result_card, texts)
	check(texts.has("First send!"), "the result card of a first send says \"First send!\"")
	screen._record_before = {"count": 1, "medal": Achievements.GOLD, "minutes": 100, "falls": 0}
	screen._show_result_card(r)
	await get_tree().process_frame
	texts.clear()
	_labels(screen._result_card, texts)
	check(not texts.has("First send!") and not texts.any(func(t: String) -> bool: return t.contains("New ")), "and a repeat that beats nothing has no call-out")
	screen.director.retreat()
	screen.queue_free()
	await get_tree().process_frame
	# Bookends (route card and summit vista) when opened through ClimbStart.
	var book := ClimbScreenV2.new()
	book.auto_close = false
	book.show_bookends = true
	book.setup(_route("nutcracker"), 7)
	get_tree().root.add_child(book)
	await get_tree().process_frame
	check(book._showing_route_card and book._route_card != null, "show_bookends opens the pre-climb route card")
	book._start_from_route_card()
	await get_tree().process_frame
	check(not book._showing_route_card and book.session.phase == &"read", "confirming the route card starts pitch 1 in read phase")
	book.director.finish(true)
	await get_tree().process_frame
	check(book._showing_summit and book._summit_view != null, "topping out with show_bookends opens the summit vista")
	book._open_result_from_summit()
	await get_tree().process_frame
	check(book._showing_result and book._result_card != null, "advancing from the summit vista opens the result card")
	await _check_lesson()
	book.queue_free()
	await get_tree().process_frame


## The first climb's lesson says what fits the rock, and only your own clip,
## hips and rest tick it off.
func _check_lesson() -> void:
	var tips := Settings.tips
	Settings.tips = true
	Lessons.start_new_game()
	var mods := V2Modifiers.new()
	mods.story = true
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(load("res://data/routes/firefall_slab.tres") as RouteData, 1, mods)
	screen.auto_close = false
	get_tree().root.add_child(screen)
	await get_tree().process_frame
	screen.director.handle_verb(&"commit", true)
	await get_tree().process_frame
	await get_tree().process_frame
	check(Lessons.current() == "climb_read", "the first climb starts the climbing lesson")
	check(not Lessons.has_done("climb_read", "clip"), "the stick-clip at the foot of the route doesn't count as your clip")
	var aim := screen.director.current as BodyAimPhase
	var first := screen.lesson_step()
	check(first in ["clip", "pick"], "with nothing aimed it asks for a clip or a hold (got %s)" % first)
	Lessons.did("climb_read", "clip")
	check(screen.lesson_step() == "pick", "then to try a hold (got %s)" % screen.lesson_step())
	screen.director.handle_verb(&"aim_up", true)
	await get_tree().process_frame
	check(Lessons.has_done("climb_read", "pick"), "aiming one ticks it off")
	check(screen.lesson_step() in ["take", "hips", "swap"], "then it reads the ring (got %s)" % screen.lesson_step())
	screen.director.handle_verb(&"body", true)
	screen.director.handle_verb(&"aim_down", true)
	screen.director.handle_verb(&"body", false)
	check(Lessons.has_done("climb_read", "hips"), "moving the hips ticks that off")
	Lessons.stop("climb_read")
	check(not Lessons.knows("climb_read") and Lessons.tries.is_empty(), "an unfinished climb is not counted against you")
	Lessons.begin("climb_read")
	check(Lessons.has_done("climb_read", "hips") and aim != null, "what you did stays done next climb")
	var saved: Dictionary = Lessons.save_data()
	Lessons.start_new_game()
	Lessons.load_data(saved)
	check(Lessons.has_done("climb_read", "pick"), "and is kept in the save")
	Lessons.start_new_game()
	Settings.tips = tips
	check(ClimbScreenV2.pad_text("Arrows aim · Space move · Shift+Arrows hips · Z swap", &"climb") == "Stick aim · X move · B+Stick hips · LB swap", "a pad reads its own buttons")
	check(ClimbScreenV2.pad_text("Esc: back", &"place") == "B: back", "B backs out of a card")
	screen.queue_free()
	await get_tree().process_frame


## The move the climber view is showing a ghost of, or null.
func _ghost_of(view: ClimberView) -> V2Move:
	return view.get("_ghost_move") as V2Move if "_ghost_move" in view else null


func _find(node: Node, want: Callable) -> Node:
	if want.call(node):
		return node
	for c in node.get_children():
		var found := _find(c, want)
		if found:
			return found
	return null


func _labels(node: Node, out: Array) -> void:
	if node is Label and not node.is_queued_for_deletion():
		out.append((node as Label).text)
	for c in node.get_children():
		if not c.is_queued_for_deletion():
			_labels(c, out)


# ----------------------------------------------------------------- handoff

## A v2 send through the sign at the foot of the route, as a player would get
## it with the switch on: the screen comes up, and when it finishes the send
## is recorded with its medal, a night on the wall is a new day, the clock
## runs again and the player stands at the top.
func test_handoff() -> void:
	SaveManager.save_path = "user://climb_v2_polish_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	world._enter_region("curry_village", "apron_trailhead")
	await get_tree().process_frame
	var start: ClimbStart = world.find_child("GlacierPointApron", true, false)
	check(start != null, "the Apron's sign is in Curry Village")
	if start == null:
		world.queue_free()
		return
	var route := start.route
	check(not ClimbStart.uses_v2(route), "by default the sign starts the original climbing screen")
	ClimbV2.force = true
	QuestLog.record_climb(route.id) # no tick report to wait on
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "rope": 1, "cam": 2}
	var sends_before := int(Achievements.sends.get(route.id, {}).get("count", 0))
	var day := GameClock.day
	GameClock.paused = false
	GameClock.minutes = 9 * 60
	var done := [false, false]
	var run := func() -> void:
		done[1] = await start.climb(world.player)
		done[0] = true
	run.call()
	await get_tree().process_frame
	var screen: ClimbScreenV2 = null
	for child in get_tree().root.get_children():
		if child is ClimbScreenV2:
			screen = child
	check(screen != null and GameClock.paused and not world.player.can_act, "the v2 screen is up, the clock waits and the player can't walk off")
	if screen == null:
		ClimbV2.force = null
		world.queue_free()
		return
	check(screen.session.rack.count("cam_075") >= 1 and screen.session.rack.count("cam_1") >= 1, "with the cams in the pack on the harness")
	screen.session.result.nights_spent = 1
	screen.session.result.pitches_done = screen.director.pitch_count()
	screen.session.minutes = 24 * 60 + 120
	screen.director.finish(true)
	for i in 8:
		await get_tree().process_frame
	ClimbV2.force = null
	check(done[0] and done[1], "the climb returns a send")
	var entry: Dictionary = Achievements.sends.get(route.id, {})
	check(int(entry.get("count", 0)) == sends_before + 1 and int(entry.get("medal", 0)) == Achievements.GOLD, "Achievements has the send and its medal (%s)" % str(entry))
	check(GameClock.day == day + 1 and GameClock.minutes == 11 * 60, "the night on the wall is a new day, and the last day's two hours are on the clock (day %d, %d:%02d)" % [GameClock.day, GameClock.minutes / 60, GameClock.minutes % 60])
	check(not GameClock.paused and world.player.can_act, "the clock runs again and the player can act")
	var waited := 0.0
	while route.destination() != "" and world.region.region_id != route.destination() and waited < 6.0:
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	check(route.destination() == "" or world.region.region_id == route.destination(), "and the player is taken to the top (%s)" % world.region.region_id)
	GameClock.paused = true
	world.queue_free()
	await get_tree().process_frame
	SaveManager.delete_save()
