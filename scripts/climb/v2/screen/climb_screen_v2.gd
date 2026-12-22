class_name ClimbScreenV2
extends CanvasLayer
## The v2 climbing screen (thread 1 owns it): a thin layer over ClimbDirector.
## It builds the views (the look behind, the climber in front), mounts each
## system's overlay in a slot named after it, turns input into verbs and
## forwards bus events to the views. All rules live in the director and the
## systems; nothing here changes the session.
##
## Same signal as the old ClimbMinigame, so ClimbStart can use either.

signal finished(success: bool, minutes: int)

const SCREEN := Vector2(960, 540)
## Room kept from the screen's edges (ClimbInk.foot() is the key line's).
const MARGIN := 10.0
const ROUTE_STRIP_POS := Vector2(10, 10)
const ROUTE_STRIP_MAX_W := 400.0
const MOUSE_AIM_RADIUS_M := 0.40
## The key line and the action chips use the game's own key buttons, drawn
## this much bigger (three screen pixels to one at 1080p, so they stay crisp).
const KEY_SCALE := 1.5
const KEY_FONT := 10

var route: RouteData
var director := ClimbDirector.new()
## Aiming and hips on each device (ClimbControls), in the climb phase.
var controls := ClimbControls.new()
var session: ClimbSession
var result: V2Result
## Closes automatically on finish instead of holding on the result card
## (default in headless tests that don't dismiss the card interactively).
var auto_close := DisplayServer.get_name() == "headless"
## Shows the pre-climb route card and post-send summit vista (enabled by
## ClimbStart; left off by default so direct-setup tests start in read phase
## and finish directly on the result card).
var show_bookends := false

## The camera moves this (ClimbLook); it holds the look and the climber.
var world := Node2D.new()
var look: ClimbLook
var climber: ClimberView
var hud := Control.new()
var overlays := Control.new()
## The phase's hint as plain words; [member _key_line] draws it with buttons.
var _hint := Label.new()
var _key_line := ButtonHints.new()
var _key_card := PanelContainer.new()
var _vitals := ClimbVitals.new()
var _seed := 0
var _mods: V2Modifiers
var _rack: V2Rack

var _screen_size := SCREEN
var _pitch_count := 1
var _showing_route_card := false
var _showing_summit := false
var _showing_result := false
var _summit_age := 0.0
var _lesson_started := false
static var _pad_pattern: RegEx
## Seconds left in which a pressed Space is dropped: set when a read, belay or
## result comes up, so the Space that topped out (or a mashed one) can't skip
## the anchor, the next pitch's read or the result card unseen.
var _settle := 0.0
const SETTLE_S := 0.35
## After the rope catches, before Space gets back on the rock.
const FALL_LOOK_S := 0.35
## The climbing lesson offers a rest from this much pump, and gear once a
## fall would be this long.
const LESSON_PUMP := 0.35
const LESSON_DROP_M := 2.5
const SUMMIT_HOLD_S := 7.0
const SUMMIT_SKIP_S := 1.4
const SUMMIT_DISSOLVE_S := 1.0
## Width of the pitch card (the beta at the base of each pitch) and the
## night card, top right, clear of the route strip and the climber.
const NOTE_CARD_W := 340.0
## Why a climb ended short of the top, for the result card.
const REASONS := {
	&"spent": "Out of gas with nothing left to eat.",
	&"night": "Still on the wall at two in the morning.",
	&"lightning": "Chased off by lightning.",
	&"no_meal": "No real meal in the bag for a night on the wall.",
	&"retreat": "You backed off.",
	&"tries": "Out of tries for today.",
}
var _hud_dirty := true
var _last_minutes := -1

var _route_panel: PanelContainer
var _route_label: Label
var _pitch_label: Label
var _pitch_bar: Control
var _time_label: Label
var _chips_row: HBoxContainer
var _chip_clip: PanelContainer
var _chip_rack: PanelContainer
var _chip_rest: PanelContainer
var _chip_eat: PanelContainer
var _chip_labels := {}
var _footer_bar: Control
var _route_card: Control
var _summit_view: Control
## The painted view from this route's top, when it has one.
var _summit_picture: ClimbSummitView
var _result_card: Control
## The route's record before this climb (Achievements.sends), so the result
## card can call out a first send, a new medal, a best time (as v1 does).
var _record_before := {}
var _note_card: Control
## The last preview the controller gave a feel for.
var _felt_hold := ""
var _felt_hip := Vector2.INF
var _felt_tone := Color.WHITE
var _taken_strain := 0.0
## The valley under this screen, not drawn while it can't be seen.
var _under := CoveredWorld.new()


## [param seed] makes the walls the same every time; [param mods] and
## [param rack] default to the game's.
func setup(p_route: RouteData, seed := -1, mods: V2Modifiers = null, rack: V2Rack = null) -> void:
	route = p_route
	_seed = seed if seed >= 0 else randi()
	_mods = mods
	_rack = rack


func _ready() -> void:
	layer = 20
	# The wipe keeps this screen hidden until its cover is up: until then the
	# valley still shows.
	visibility_changed.connect(_cover_world)
	_cover_world()
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.ensure_loaded()
	ClimbInput.reset_motion()
	ClimbBody.hip_hints = Settings.tips
	session = director.setup(route, _seed, _mods, _rack)
	if route:
		_record_before = (Achievements.sends.get(route.id, {}) as Dictionary).duplicate()
	controls.bind(director, _screen_to_wall)
	_pitch_count = director.pitch_count()
	_screen_size = get_viewport().get_visible_rect().size if get_viewport() else SCREEN
	var back := ColorRect.new()
	back.color = Color("1a2230")
	back.size = _screen_size
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	world.name = "World"
	add_child(world)
	look = ClimbSystems.make(&"look")
	look.name = "Look"
	if "reduce_motion" in look:
		look.reduce_motion = not Settings.camera_moves
	if "screen_shake" in look:
		look.screen_shake = Settings.screen_shake
	look.bind(session, world, _screen_size)
	world.add_child(look)
	if route and route.boulder:
		var ground := BoulderGround.new()
		ground.name = "BoulderGround"
		ground.bind(session)
		world.add_child(ground)
	climber = ClimbSystems.make(&"climber")
	climber.name = "Climber"
	climber.bind(session)
	world.add_child(climber)
	hud.name = "Hud"
	hud.size = _screen_size
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	overlays.name = "Overlays"
	overlays.size = _screen_size
	overlays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(overlays)
	for system in session.sys.all():
		# A boulder has no rope: no rope card.
		if route and route.boulder and system.id() == &"rope":
			continue
		var node := system.make_overlay()
		if node:
			node.name = String(system.id())
			overlays.add_child(node)
	_build_route_strip()
	_build_footer()
	var bus := session.bus
	bus.pitch_started.connect(_on_pitch_started)
	bus.move_previewed.connect(climber.show_ghost)
	bus.move_previewed.connect(_feel_preview)
	bus.move_refused.connect(func(_id: String, _why: String) -> void: Rumble.play("refuse"))
	if "motion" in climber and climber.motion:
		climber.motion.latched.connect(_feel_latch)
	bus.aim_changed.connect(_on_aim_changed)
	bus.move_committed.connect(_on_move_committed)
	bus.fall_caught.connect(_on_fall_caught)
	bus.phase_changed.connect(_on_phase_changed)
	bus.clipped.connect(_on_clipped)
	bus.crux_sent.connect(_on_crux_sent)
	bus.pitch_finished.connect(_on_pitch_finished)
	bus.night_spent.connect(_show_bivy_card)
	bus.new_try.connect(func(_left: int) -> void: _mark_hud_dirty())
	bus.hand_swapped.connect(func(_h: StringName) -> void: _lesson_did("swap"))
	bus.hip_changed.connect(_on_hips_for_lesson)
	bus.piece_placed.connect(func(_id: String) -> void: _lesson_did("gear"))
	bus.rested.connect(_on_rest_for_lesson)
	for ev: StringName in [&"unclipped", &"piece_placed", &"piece_popped", &"piece_cleaned", &"piece_taken", &"rested", &"food_eaten", &"effort_changed", &"hip_changed"]:
		bus.connect(ev, _mark_hud_dirty)
	director.finished.connect(_on_finished)
	_draw_shaders_early()
	if show_bookends and not auto_close and route != null:
		_open_route_card()
	else:
		director.start()
	_refresh_hud()


## The graphics card gets each shader ready the first time it's drawn, which
## can hold up that frame: the rock's as the first pitch came up, the ghost's
## at the first hold you aimed at. So each is drawn once, a single pixel under
## the sky, while the route card is up.
func _draw_shaders_early() -> void:
	var seen: Array[Material] = []
	for node in world.find_children("*", "CanvasItem", true, false):
		var mat := (node as CanvasItem).material as ShaderMaterial
		if mat == null or mat in seen:
			continue
		seen.append(mat)
		var dot := ColorRect.new()
		dot.name = "ShaderDot"
		dot.material = mat
		dot.size = Vector2.ONE
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dot)
		move_child(dot, world.get_index())
		session.bus.phase_changed.connect(func(_from: StringName, _to: StringName) -> void: dot.queue_free(), CONNECT_ONE_SHOT)


func _cover_world() -> void:
	if visible:
		_under.cover(self)
	else:
		_under.uncover()


func _exit_tree() -> void:
	_under.uncover()
	if _lesson_started:
		Lessons.stop("climb_read")
		_lesson_started = false
	Rumble.stop()
	ClimbInput.reset_motion()


func _notification(what: int) -> void:
	# A key let go in another window never tells us: let go of it here.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		controls.release()


func _process(delta: float) -> void:
	_settle = maxf(0.0, _settle - delta)
	if _summit_picture:
		_summit_picture.step(delta)
	if _showing_summit:
		_summit_age += delta
		if _summit_view and is_instance_valid(_summit_view):
			_summit_view.queue_redraw()
		_update_footer()
		if _summit_age >= SUMMIT_HOLD_S:
			_open_result_from_summit()
		return
	if _showing_route_card:
		if _route_card and is_instance_valid(_route_card):
			# The postcard sits inside the card's rows, not directly under it.
			var art := _route_card.find_child("Postcard", true, false) as Control
			if art:
				art.queue_redraw()
		if look and "backdrop" in look and look.backdrop:
			look.backdrop.frame(delta, look.hour() if look.has_method("hour") else 12.0, 0.0)
		return
	controls.step(delta)
	if director.current:
		director.current.step(delta)
	_update_footer()
	if _lesson_started:
		_focus_lesson()
	if _hud_dirty or (session and session.minutes != _last_minutes):
		_refresh_hud()
	if look:
		look.frame(delta)


func _unhandled_input(event: InputEvent) -> void:
	Rumble.note(event)
	if _showing_route_card:
		if _settle > 0.0 and _is_settle_drop(event):
			_mark_input_handled()
			return
		if _is_confirm_event(event):
			_mark_input_handled()
			_start_from_route_card()
			return
		if _is_cancel_event(event):
			_mark_input_handled()
			_cancel_from_route_card()
			return
		if _is_modal_event(event):
			_mark_input_handled()
		return
	if _showing_summit:
		if _summit_age >= SUMMIT_SKIP_S and _is_result_dismiss(event):
			_mark_input_handled()
			_open_result_from_summit()
			return
		if _is_modal_event(event):
			_mark_input_handled()
		return
	if _settle > 0.0 and (_showing_result or (session and session.phase in [&"read", &"belay", &"result", &"fall"])) and _is_settle_drop(event):
		_mark_input_handled()
		return
	if _showing_result:
		if _is_result_dismiss(event):
			_mark_input_handled()
			_close_result()
			return
		if _is_modal_event(event):
			_mark_input_handled()
		return
	# While you look along the pitch the aim keys scan it (below), so they
	# don't reach the controls and aim.
	var scanning: bool = look != null and look.has_method("looking") and look.looking() and not event is InputEventMouse
	if not scanning and controls.handle(event):
		_mark_input_handled()
		return
	if event is InputEventMouseMotion:
		return
	if _handle_look(event):
		_mark_input_handled()
		return
	var used := false
	for pair: Array in ClimbInput.verbs_for(event, session.phase if session else &"climb"):
		var verb: StringName = pair[0]
		var pressed: bool = pair[1]
		if verb in [&"aim_up", &"aim_down"] and look and look.has_method("scan"):
			var looking: bool = look.looking()
			if looking or (session and session.phase == &"read") or not pressed:
				look.scan((1.0 if verb == &"aim_up" else -1.0) if pressed else 0.0)
				if looking or session.phase == &"read":
					used = true
					continue
		used = director.handle_verb(verb, pressed) or used
	if used or _is_modal_event(event):
		_mark_input_handled()


## Looking along the pitch from the wall, to plan or to see how far up you
## are: hold the camera key, or press the right stick in (the aim keys then scan).
## The pad's camera button clips the rope here, so it doesn't count.
func _handle_look(event: InputEvent) -> bool:
	if look == null or not look.has_method("look_toward"):
		return false
	if event is InputEventKey and event.is_action(&"camera"):
		if not (event as InputEventKey).echo:
			look.look_toward(1.0 if event.is_pressed() else 0.0)
		return true
	var button := event as InputEventJoypadButton
	if button and button.button_index == JOY_BUTTON_RIGHT_STICK:
		look.look_toward(1.0 if button.pressed else 0.0)
		return true
	return false


## A press that would confirm (Space, Enter, pad X/A) while the screen settles.
func _is_settle_drop(event: InputEvent) -> bool:
	if event is InputEventKey and (event as InputEventKey).echo:
		return true
	# Sticks never confirm, and verbs_for tracks their held state per event.
	if event is InputEventJoypadMotion or event is InputEventMouseMotion:
		return false
	return event.is_action_pressed(ClimbInput.VERBS[&"commit"]) or event.is_action_pressed(&"ui_accept")


func _is_modal_event(event: InputEvent) -> bool:
	return event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion


func _mark_input_handled() -> void:
	if get_viewport():
		get_viewport().set_input_as_handled()


func _is_result_dismiss(event: InputEvent) -> bool:
	return _is_confirm_event(event) or _is_cancel_event(event)


func _is_confirm_event(event: InputEvent) -> bool:
	if event is InputEventKey and (event as InputEventKey).echo:
		return false
	for pair: Array in ClimbInput.verbs_for(event):
		if pair[1] and pair[0] == &"commit":
			return true
	return event.is_action_pressed(&"ui_accept")


func _is_cancel_event(event: InputEvent) -> bool:
	if event is InputEventKey and (event as InputEventKey).echo:
		return false
	for pair: Array in ClimbInput.verbs_for(event):
		if pair[1] and pair[0] == &"cancel":
			return true
	return event.is_action_pressed(&"ui_cancel")


func _screen_to_wall(screen_pos: Vector2) -> Vector2:
	if look and look.has_method("to_wall"):
		return look.to_wall(screen_pos)
	if look and "camera" in look and look.camera and look.camera.has_method("to_wall"):
		return look.camera.to_wall(screen_pos)
	return Vector2(INF, INF)


# ---------------------------------------------------------------------- HUD

func _build_route_strip() -> void:
	_route_panel = PanelContainer.new()
	_route_panel.name = "RouteStrip"
	_route_panel.position = ROUTE_STRIP_POS
	_route_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_route_panel.add_theme_stylebox_override("panel", ClimbInk.card(10.0, 4.0))
	UiInk.on_paper(_route_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_route_panel.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(row)
	_route_label = ClimbInk.label("", ClimbInk.BODY, ClimbInk.HEADING)
	_route_label.clip_text = true
	row.add_child(_route_label)
	_pitch_label = ClimbInk.label("")
	row.add_child(_pitch_label)
	_time_label = ClimbInk.label("", ClimbInk.BODY, ClimbInk.DIM)
	row.add_child(_time_label)
	# How far up the pitch you are.
	_pitch_bar = Control.new()
	_pitch_bar.name = "PitchBar"
	_pitch_bar.custom_minimum_size = Vector2(0, 4)
	_pitch_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pitch_bar.draw.connect(_draw_pitch_bar)
	col.add_child(_pitch_bar)
	hud.add_child(_route_panel)
	_chips_row = HBoxContainer.new()
	_chips_row.name = "ActionChips"
	_chips_row.add_theme_constant_override("separation", 3)
	_chips_row.scale = Vector2(KEY_SCALE, KEY_SCALE)
	_chips_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip_clip = _make_chip("clip", "[R] Clip")
	_chip_rack = _make_chip("rack", "[T] Place gear")
	_chip_rest = _make_chip("rest", "[V] Rest")
	_chip_eat = _make_chip("eat", "[E] Eat")
	for chip: PanelContainer in [_chip_clip, _chip_rack, _chip_rest, _chip_eat]:
		_chips_row.add_child(chip)
	hud.add_child(_chips_row)
	_vitals.name = "Vitals"
	_vitals.session = session
	hud.add_child(_vitals)


func _draw_pitch_bar() -> void:
	if session == null or session.wall == null or session.pose == null:
		return
	var room := Rect2(Vector2.ZERO, _pitch_bar.size)
	_pitch_bar.draw_rect(room, ClimbInk.WELL)
	var tall := maxf(0.5, session.wall.top.y - session.wall.start.y)
	var share := clampf((session.pose.hip.y - session.wall.start.y) / tall, 0.0, 1.0)
	_pitch_bar.draw_rect(Rect2(Vector2.ZERO, Vector2(roundf(room.size.x * share), room.size.y)), ClimbInk.OAK)


func _make_chip(id: String, text: String) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.visible = false
	UiInk.on_paper(chip)
	chip.add_theme_stylebox_override("panel", ClimbInk.card(4.0, 2.0))
	var lbl := ButtonHints.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", KEY_FONT)
	lbl.add_theme_color_override("font_color", ClimbInk.TEXT)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(lbl)
	_chip_labels[id] = [lbl, text]
	return chip


## Says an action, and lights its chip (honey, not cream) when now is a good
## time for it.
func _set_chip(id: String, on: bool, urge: bool, text: String) -> void:
	var lbl: ButtonHints = _chip_labels[id][0]
	var chip := lbl.get_parent() as PanelContainer
	chip.visible = on
	if not on:
		return
	lbl.text = _keys(text)
	lbl.fit_now()
	if bool(chip.get_meta("urge", false)) != urge:
		chip.set_meta("urge", urge)
		chip.add_theme_stylebox_override("panel", ClimbInk.lit_card(4.0, 2.0) if urge else ClimbInk.card(4.0, 2.0))


func _build_footer() -> void:
	_footer_bar = Control.new()
	_footer_bar.name = "FooterBar"
	_footer_bar.size = _screen_size
	_footer_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.name = "Hint"
	_hint.visible = false
	_footer_bar.add_child(_hint)
	_key_card.name = "KeyLine"
	_key_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key_card.scale = Vector2(KEY_SCALE, KEY_SCALE)
	_key_card.add_theme_stylebox_override("panel", ClimbInk.card(6.0, 1.0))
	UiInk.on_paper(_key_card)
	_key_line.add_theme_font_size_override("font_size", KEY_FONT)
	_key_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_key_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key_card.add_child(_key_line)
	_footer_bar.add_child(_key_card)
	hud.add_child(_footer_bar)


## The hint in plain words, and the same line drawn with key buttons, centred
## along the foot of the screen and no wider than it needs to be.
func _say(keyboard: String, color := ClimbInk.TEXT, can_look := false) -> void:
	_hint.text = _keys(keyboard)
	var look_up := MenuInput.button(get_tree(), Settings.key_text("Hold [F] look up"), "Hold [R3] look up") if can_look else ""
	if can_look:
		_hint.text += " · " + look_up.replace("[", "").replace("]", "")
	var line := _keys(ClimbInk.bracket(_shown_part(keyboard)))
	# ButtonHints has a picture of the pad for these.
	line = line.replace("[Stick up/down]", "[D-pad U/D]").replace("[Stick left/right]", "[D-pad L/R]")
	if can_look:
		line += " · " + look_up
	_key_card.visible = line.strip_edges() != ""
	if _key_line.text != line:
		_key_line.text = line
		var most := (_screen_size.x - 2.0 * MARGIN) / KEY_SCALE - 12.0
		_key_line.autowrap_mode = TextServer.AUTOWRAP_OFF
		_key_line.custom_minimum_size = Vector2(0.0, ceilf(ButtonHints.CAP_HEIGHT * UiText.scale()) + 2.0)
		if _key_line.content_width() > most:
			_key_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_key_line.custom_minimum_size.x = most
			_key_line.size.x = most
		_key_line.fit_now()
		_key_card.reset_size()
	_key_line.add_theme_color_override("font_color", color)
	var room := _key_card.size * KEY_SCALE
	var y := _screen_size.y - 3.0 - room.y
	# Under the big card when one is open, where you are already looking.
	var over: Control = _route_card if _showing_route_card else (_result_card if _showing_result else null)
	if over and is_instance_valid(over):
		y = minf(y, over.position.y + over.size.y * over.scale.y + 8.0)
	_key_card.position = Vector2((_screen_size.x - room.x) * 0.5, y).round()


## While a hold is aimed at, its tag on the rock already says how it goes and
## the badge says which hand, so the key line keeps to the keys.
func _shown_part(hint: String) -> String:
	var aim := director.current as BodyAimPhase
	if session == null or session.phase != &"climb" or aim == null or aim.move == null or director.retreat_armed():
		return hint
	var keys := aim.controls_line()
	return keys if hint.ends_with(keys) else hint


func _update_footer() -> void:
	_vitals.off = _showing_route_card or _showing_summit or _showing_result
	if _showing_route_card:
		_say("[Space] Start climbing  ·  [Esc] Not yet")
	elif _showing_summit:
		_say("[Space/Esc] Carry on" if _summit_age >= SUMMIT_SKIP_S else "You topped out!")
	elif _showing_result:
		_say("[Space/Esc] Continue")
	elif director.retreat_armed():
		_say("Press Esc again to retreat: any other key cancels", ClimbInk.BAD)
	elif session.phase == &"fall" and _settle > FALL_LOOK_S:
		_say("")   # still falling: nothing to press yet
	elif director.current:
		# The phases write their hints with the default keys; a player who
		# has rebound one is shown the key that works (as every other hint).
		_say(director.current.hint(), ClimbInk.TEXT, session.phase == &"climb")


## A hint in the keys of whatever is in your hands. The systems write theirs
## for a keyboard; a gamepad gets its own buttons.
func _keys(keyboard: String) -> String:
	return MenuInput.button(get_tree(), keyboard, pad_text(keyboard, session.phase if session else &"climb"))


## [param keyboard] with each key named as the pad button that does it (see
## ClimbInput.verbs_for: B is the hips on the wall, where Start backs out, and
## B backs out of a card).
static func pad_text(keyboard: String, phase: StringName) -> String:
	if _pad_pattern == null:
		_pad_pattern = RegEx.create_from_string("Shift\\+Arrows|Left/Right|Up/Down|R/Space|Space/Esc|(?<![A-Za-z])(Arrows|Space|Shift|Esc|[EZRTV])(?![A-Za-z])")
	var cancel := "Start" if phase in [&"climb", &"read", &"fall", &"belay"] else "B"
	var names := {"Shift+Arrows": "B+Stick", "Left/Right": "Stick left/right", "Up/Down": "Stick up/down",
		"R/Space": "RB/X", "Space/Esc": "X/" + cancel, "Arrows": "Stick", "Space": "X", "Shift": "B",
		"Esc": cancel, "E": "A", "Z": "LB", "R": "RB", "T": "Back", "V": "Y"}
	var out := ""
	var at := 0
	for found in _pad_pattern.search_all(keyboard):
		out += keyboard.substr(at, found.get_start() - at) + str(names[found.get_string()])
		at = found.get_end()
	return out + keyboard.substr(at)


func _mark_hud_dirty(_a: Variant = null, _b: Variant = null) -> void:
	_hud_dirty = true


func _refresh_hud() -> void:
	_hud_dirty = false
	if session == null or _route_panel == null:
		return
	_last_minutes = session.minutes
	var title := route.display_name if route and route.display_name != "" else session.route_id.capitalize()
	if route and route.grade != "":
		title += " · " + route.grade
	_route_label.text = title
	_pitch_label.visible = _pitch_count > 1
	if _pitch_label.visible:
		_pitch_label.text = "P%d/%d" % [mini(session.pitch + 1, _pitch_count), _pitch_count]
	if director.is_boulder():
		_pitch_label.visible = true
		var on := session.result.falls + (0 if session.phase == &"fall" else 1)
		_pitch_label.text = "Try %d/%d" % [clampi(on, 1, ClimbDirector.BOULDER_TRIES), ClimbDirector.BOULDER_TRIES]
	_time_label.text = _format_minutes(session.minutes)
	# A long route name is cut before the strip reaches the middle of the wall.
	var font := _route_label.get_theme_font("font")
	var spare := ROUTE_STRIP_MAX_W - 40.0 - _time_label.get_minimum_size().x - (_pitch_label.get_minimum_size().x if _pitch_label.visible else 0.0)
	var natural_w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, ClimbInk.BODY).x if font else spare
	_route_label.custom_minimum_size.x = minf(ceilf(natural_w) + 1.0, maxf(80.0, spare))
	_route_panel.reset_size()
	_pitch_bar.queue_redraw()
	_route_panel.visible = not _showing_route_card and not _showing_summit and not _showing_result
	var show_chips := not director.done and not _showing_route_card and not _showing_summit and not _showing_result and session.phase == &"climb"
	_chips_row.visible = show_chips
	if show_chips:
		var can_clip := not session.sys.rope.clippable().is_empty()
		var can_sling := not can_clip and director.can_sling()
		var tired := session.effort.pump >= EffortTuning.WORKING
		_set_chip("clip", can_clip or can_sling, true, "[R] Sling horn" if can_sling else "[R] Clip")
		_set_chip("rack", session.sys.gear.can_rack(), false, "[T] Place gear")
		_set_chip("rest", director.can_rest(), tired, "[V] Rest")
		_set_chip("eat", session.sys.effort.best_food() != "", _vitals.gas_share() < EffortTuning.LOW_GAS, "[E] Eat")
	_place_corners()


## Keeps the corner cards in their corners as they change size: the pump and
## energy bottom left, the actions above the rope card bottom right.
func _place_corners() -> void:
	var foot := _screen_size.y - ClimbInk.foot()
	var card := ClimbVitals.card_size()
	# With big letters the card is wide enough to meet the harness strip.
	if session.phase == &"place" and UiText.big():
		foot -= TradGearOverlay.strip_height() + 4.0
	_vitals.position = Vector2(MARGIN, foot - card.y).round()
	_chips_row.reset_size()
	var room := _chips_row.get_combined_minimum_size() * KEY_SCALE
	var above := RopeCard.strip_size().y + 4.0 if not director.is_boulder() else 0.0
	_chips_row.position = Vector2(_screen_size.x - MARGIN - room.x, _screen_size.y - ClimbInk.foot() - above - room.y).round()


static func _format_minutes(minutes: int) -> String:
	return "%dh %02dm" % [minutes / 60, minutes % 60]


# --------------------------------------------------------------- Result Card

func _show_result_card(r: V2Result) -> void:
	if _result_card and is_instance_valid(_result_card):
		_result_card.queue_free()
	var card := PanelContainer.new()
	card.name = "ResultCard"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", ClimbInk.panel(24.0, 16.0))
	UiInk.on_paper(card)
	card.custom_minimum_size = Vector2(380, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(col)
	var boulder := director.is_boulder()
	var won := "SENT!" if boulder else "TOPPED OUT!"
	var headline := ClimbInk.label(won if r.success else "BACK ON THE GROUND", ClimbInk.TITLE, ClimbInk.HEADING if r.success else ClimbInk.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	col.add_child(headline)
	var route_name := route.display_name if route and route.display_name != "" else session.route_id.capitalize()
	var subtitle := route_name + ("  ·  " + route.grade if route and route.grade != "" else "")
	col.add_child(ClimbInk.label(subtitle, ClimbInk.LEAD, ClimbInk.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	if not r.success and REASONS.has(r.reason):
		col.add_child(ClimbInk.label(REASONS[r.reason], ClimbInk.BODY, ClimbInk.DIM, HORIZONTAL_ALIGNMENT_CENTER))
	if r.success:
		var medal := Achievements.medal_for(r)
		if medal > Achievements.NO_MEDAL:
			col.add_child(_medal_row(medal))
			var calls := record_calls(r, _record_before)
			if not calls.is_empty():
				col.add_child(ClimbInk.label("  ·  ".join(calls), ClimbInk.BODY, ClimbInk.GOOD, HORIZONTAL_ALIGNMENT_CENTER))
			if route:
				var next_tip := Achievements.next_medal_text(route, medal)
				if next_tip != "":
					col.add_child(ClimbInk.label(next_tip, ClimbInk.SMALL, ClimbInk.DIM, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(_divider())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var crux_total := r.perfect_cruxes + r.slipped_cruxes
	var crux_text := "%d / %d" % [r.perfect_cruxes, crux_total] if crux_total > 0 else "0"
	var clip_text := "%d (%d back)" % [r.clips, r.back_clips] if r.back_clips > 0 else "%d" % r.clips
	var rows := [
		["Time", _format_minutes(r.minutes)],
		["Tries", "%d" % mini(r.falls + (1 if r.success else 0), ClimbDirector.BOULDER_TRIES)],
		["Pitches", "%d / %d" % [r.pitches_done, _pitch_count]],
		["Nights on the wall", "%d" % r.nights.size()],
		["Moves", "%d" % r.moves],
		["Falls", "%d" % r.falls],
		["Aid moves", "%d" % r.aid_moves],
		["Clean cruxes", crux_text],
		["Clips", clip_text],
		["Food eaten", "%d" % r.food_eaten.size()],
	]
	for pair: Array in rows:
		if pair[0] == "Nights on the wall" and r.nights.is_empty():
			continue
		if pair[0] == "Tries" and not boulder:
			continue
		if boulder and pair[0] in ["Pitches", "Clips", "Aid moves", "Falls"]:
			continue
		var k := ClimbInk.label(pair[0], ClimbInk.BODY, ClimbInk.DIM)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := ClimbInk.label(pair[1], ClimbInk.BODY, ClimbInk.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		grid.add_child(k)
		grid.add_child(v)
	col.add_child(grid)
	hud.add_child(card)
	_centre(card)
	_result_card = card


# ---------------------------------------------------- Pitch and bivy cards

## What you'd be told at the base of a pitch: its name and the beta, and on
## the first pitch what the partner hands you for it.
func _show_pitch_card() -> void:
	if session == null or session.wall == null:
		return
	var info := session.wall.info
	var title := str(info.get("name", ""))
	var head := "Pitch %d of %d" % [session.pitch + 1, _pitch_count] if _pitch_count > 1 else "The pitch"
	if director.is_boulder():
		head = "The problem"
	if title != "":
		head += "  ·  " + title
	var lines: Array[String] = []
	if str(info.get("beta", "")) != "":
		lines.append(str(info.beta))
	if session.pitch == 0 and not director.lent.is_empty():
		var who := ClimbProfiles.belayer_look(route) if route else {}
		var says := PartnerVoices.in_voice("You'll want these up there.", str(who.get("id", "")))
		lines.append("%s clips %s to your harness: \"%s\"" % [who.name if str(who.get("name", "")) != "" else "Your partner", PartnerRack.words(director.lent), says])
	_show_note_card(head, lines)


func _show_bivy_card(night: Dictionary) -> void:
	if night.is_empty():
		return
	var lines: Array[String] = []
	var meal := str(night.get("meal", "supper"))
	lines.append("You eat %s, tie in short and sleep on %s." % [meal.to_lower(), "the ledge" if str(night.get("place", "")) != "hanging" else "the portaledge"])
	lines.append("A cold night: you wake stiff, a little short of full." if bool(night.get("cold", false)) else "You wake rested with the sun on the wall.")
	_show_note_card("Night %d on the wall" % int(night.get("night", 1)), lines)


func _show_note_card(head: String, lines: Array[String]) -> void:
	_hide_note_card()
	var card := PanelContainer.new()
	card.name = "NoteCard"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", ClimbInk.card(14.0, 10.0))
	UiInk.on_paper(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(col)
	col.add_child(ClimbInk.label(head, ClimbInk.LEAD, ClimbInk.HEADING))
	for line in lines:
		var lbl := ClimbInk.label(line)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size.x = NOTE_CARD_W - 28.0
		col.add_child(lbl)
	hud.add_child(card)
	card.size = Vector2(NOTE_CARD_W, 0)
	card.position = Vector2(_screen_size.x - NOTE_CARD_W - MARGIN, MARGIN).round()
	_note_card = card


func _hide_note_card() -> void:
	if _note_card and is_instance_valid(_note_card):
		_note_card.queue_free()
	_note_card = null


## What this send beat, against the route's record as it stood when the climb
## began ([param before] is its Achievements.sends entry, {} if never sent):
## "First send!", "New medal!", "New best time!", "Fewest falls yet!" (the
## same calls v1's result card makes).
static func record_calls(r: V2Result, before: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	if r == null or not r.success:
		return out
	if int(before.get("count", 0)) <= 0:
		out.append("First send!")
		return out
	if Achievements.medal_for(r) > int(before.get("medal", Achievements.BRONZE)):
		out.append("New medal!")
	if r.minutes > 0 and int(before.get("minutes", 0)) > 0 and r.minutes < int(before.minutes):
		out.append("New best time!")
	if int(before.get("falls", -1)) > 0 and r.falls < int(before.falls):
		out.append("Fewest falls yet!")
	return out


## The medal won, as a coloured star with a dark edge and its name in ink.
func _medal_row(medal: int) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var star := ClimbInk.label("★", ClimbInk.TITLE, Achievements.MEDAL_COLORS[medal])
	star.add_theme_constant_override("outline_size", 5)
	star.add_theme_color_override("font_outline_color", ClimbInk.OUTLINE)
	row.add_child(star)
	row.add_child(ClimbInk.label("%s Medal" % Achievements.MEDALS[medal], ClimbInk.LEAD))
	return row


## Sizes a big card to its words and puts it mid-screen with room under it for
## the key line. At the largest Text size a card too tall for the screen is
## shrunk just enough to fit.
func _centre(card: PanelContainer) -> void:
	var need := card.get_combined_minimum_size()
	card.size = need
	var room := _screen_size - Vector2(2.0 * MARGIN, 2.0 * MARGIN + ClimbInk.foot() + 8.0)
	var shrink := minf(1.0, minf(room.x / need.x, room.y / need.y))
	card.scale = Vector2(shrink, shrink)
	card.position = Vector2((_screen_size.x - need.x * shrink) * 0.5, MARGIN + (room.y - need.y * shrink) * 0.5).round()


func _divider() -> ColorRect:
	var sep := ColorRect.new()
	sep.color = ClimbInk.RULE
	sep.custom_minimum_size = Vector2(0, 1)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sep


func _close_result() -> void:
	if not _showing_result:
		return
	_showing_result = false
	finished.emit(result.success, result.minutes)
	queue_free()


# --------------------------------------------------- Route card & summit

func _open_route_card() -> void:
	_showing_route_card = true
	_settle = SETTLE_S
	overlays.visible = false
	_route_panel.visible = false
	_chips_row.visible = false
	var card := PanelContainer.new()
	card.name = "RouteCard"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", ClimbInk.panel(22.0, 18.0))
	UiInk.on_paper(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(col)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 16)
	col.add_child(head)
	# Postcard view painted by ClimbLandscape on LookBackdrop.
	var postcard := Control.new()
	postcard.name = "Postcard"
	postcard.custom_minimum_size = Vector2(256, 144)
	postcard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The mountain layers are painted taller than the 480x270 frame (they sink
	# as you climb), so without a clip they spill out under the card.
	postcard.clip_contents = true
	postcard.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	postcard.draw.connect(func() -> void:
		if look and "backdrop" in look and look.backdrop:
			look.backdrop.draw_into(postcard, Rect2(Vector2.ZERO, postcard.size), 0.15)
		postcard.draw_rect(Rect2(Vector2.ZERO, postcard.size), ClimbInk.OUTLINE, false, 2.0))
	head.add_child(postcard)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(info)
	var rname := route.display_name if route.display_name != "" else route.id.capitalize()
	info.add_child(ClimbInk.label(rname + ("  ·  " + route.grade if route.grade != "" else ""), ClimbInk.TITLE, ClimbInk.HEADING))
	var profile := ClimbProfiles.get_profile(route.id)
	var height_ft := route.height_ft if route.height_ft > 0 else int(profile.get("height", route.pitches.size() * 120))
	var facts := "%d %s  ·  %d ft" % [route.pitches.size(), "pitch" if route.pitches.size() == 1 else "pitches", height_ft]
	if route.nights > 0:
		facts += "  ·  %d %s" % [route.nights, "night" if route.nights == 1 else "nights"]
	facts += "  ·  " + ("Bolted" if route.protection == "bolts" else "Trad")
	if route.boulder:
		facts = "Boulder problem  ·  %d ft  ·  %d tries  ·  crash pad, no rope" % [height_ft, ClimbDirector.BOULDER_TRIES]
	info.add_child(ClimbInk.label(facts))
	info.add_child(_divider())
	# What you need for it, a row each, with a tick or a "!" by each one.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 3)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(grid)
	var belayer := ClimbProfiles.belayer_look(route)
	if str(belayer.get("name", "")) != "":
		_need_row(grid, "Spotter" if route.boulder else "Partner", str(belayer.name))
	var wx_parts := PackedStringArray()
	var wx_warn := false
	for pair: Array in WallWeather.forecast(route, WallWeather.today(route.id)):
		wx_parts.append(str(pair[0]))
		wx_warn = wx_warn or bool(pair[1])
	if not wx_parts.is_empty():
		_need_row(grid, "Rock", " · ".join(wx_parts), 0 if wx_warn else 1)
	var food_have := FoodDB.carried_energy()
	var food_need := ClimbProfiles.recommended_food(route)
	_need_row(grid, "Food", "%d energy (bring %d)" % [food_have, food_need], int(food_have >= food_need))
	if not route.required_gear.is_empty():
		var gear_parts := PackedStringArray()
		var all_there := true
		for gid: String in route.required_gear:
			var need := int(route.required_gear[gid])
			var have := Gear.have(gid, true)
			var g := Gear.get_gear(gid)
			all_there = all_there and have >= need
			gear_parts.append("%d/%d %s" % [have, need, g.display_name if g else gid.replace("_", " ")])
		_need_row(grid, "Gear", ", ".join(gear_parts), int(all_there))
	if int(_record_before.get("count", 0)) > 0:
		var best_medal := int(_record_before.get("medal", Achievements.BRONZE))
		var rec := "%s medal" % Achievements.MEDALS[best_medal]
		var next_tip := Achievements.next_medal_text(route, best_medal)
		if next_tip != "":
			rec += "  ·  " + next_tip
		_need_row(grid, "Best", rec)
	if route.description != "":
		col.add_child(_divider())
		var desc := ClimbInk.label(route.description, ClimbInk.BODY, ClimbInk.DIM)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size.x = 640.0
		col.add_child(desc)
	var plays := str(WallPlan.for_route(route).get("character", ""))
	if plays != "":
		var how := ClimbInk.label("How it climbs: " + plays, ClimbInk.BODY, ClimbInk.TEXT)
		how.name = "Character"
		how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		how.custom_minimum_size.x = 640.0
		col.add_child(how)
	hud.add_child(card)
	_centre(card)
	_route_card = card
	_sync_lesson_wait()
	_update_footer()


## One row of the route card: [param ok] is 1 for ready (a tick), 0 for short
## (a "!"), -1 for plain news.
func _need_row(grid: GridContainer, title: String, words: String, ok := -1) -> void:
	var name_label := ClimbInk.label(title, ClimbInk.BODY, ClimbInk.DIM)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	grid.add_child(name_label)
	var mark: String = ["!  ", "✓  "][ok] if ok >= 0 else ""
	var value := ClimbInk.label(mark + words, ClimbInk.BODY, [ClimbInk.BAD, ClimbInk.GOOD][ok] if ok >= 0 else ClimbInk.TEXT)
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value.custom_minimum_size.x = 310.0
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(value)


func _start_from_route_card() -> void:
	if not _showing_route_card:
		return
	_showing_route_card = false
	if _route_card and is_instance_valid(_route_card):
		_route_card.queue_free()
	_route_card = null
	overlays.visible = true
	director.start()
	_sync_lesson_wait()
	_refresh_hud()
	_update_footer()


func _cancel_from_route_card() -> void:
	if not _showing_route_card:
		return
	_showing_route_card = false
	if _route_card and is_instance_valid(_route_card):
		_route_card.queue_free()
	_route_card = null
	finished.emit(false, 0)
	queue_free()


func _open_summit_view(r: V2Result) -> void:
	_showing_summit = true
	_summit_age = 0.0
	_settle = SETTLE_S
	_hide_note_card()
	overlays.visible = false
	_route_panel.visible = false
	_chips_row.visible = false
	if look and "backdrop" in look and look.backdrop:
		look.backdrop.finish_painting()
	var view := Control.new()
	view.name = "SummitVista"
	view.size = _screen_size
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rname := route.display_name if route and route.display_name != "" else session.route_id.capitalize()
	var profile := ClimbProfiles.get_profile(route.id) if route else {}
	var height_ft := route.height_ft if route and route.height_ft > 0 else int(profile.get("height", _pitch_count * 120))
	view.draw.connect(func() -> void: _draw_summit_view(view, rname, height_ft, r))
	if ClimbSummitView.has_view(route):
		LookDissolve.over(hud, SUMMIT_DISSOLVE_S)
		_summit_picture = ClimbSummitView.new()
		_summit_picture.moving = Settings.camera_moves
		_summit_picture.setup(route, look.hour() if look.has_method("hour") else 12.0, GameClock.season, Weather.today())
		# Under the footer, and it stays up behind the result card.
		hud.add_child(_summit_picture)
		hud.move_child(_summit_picture, 0)
	hud.add_child(view)
	hud.move_child(view, 1 if _summit_picture else 0)
	_summit_view = view
	_sync_lesson_wait()
	_update_footer()


func _draw_summit_view(view: Control, rname: String, height_ft: int, r: V2Result) -> void:
	var fade := clampf(_summit_age / 0.55, 0.0, 1.0)
	if _summit_picture:
		_draw_summit_words(view, rname, height_ft, r, clampf((_summit_age - 1.0) / 0.7, 0.0, 1.0))
		return
	view.draw_rect(Rect2(Vector2.ZERO, view.size), Color("15141c"))
	if look and "backdrop" in look and look.backdrop:
		look.backdrop.draw_into(view, Rect2(Vector2.ZERO, view.size), 1.0)
	# Warm summit rim silhouettes (climber waving, partner seated beside the rope).
	var rim_y := view.size.y - 108.0
	var ridge := PackedVector2Array([
		Vector2(0, view.size.y),
		Vector2(0, rim_y + 26),
		Vector2(180, rim_y + 6),
		Vector2(360, rim_y - 10),
		Vector2(560, rim_y - 6),
		Vector2(760, rim_y + 12),
		Vector2(view.size.x, rim_y + 30),
		Vector2(view.size.x, view.size.y),
	])
	var ink := Color("1a1822")
	view.draw_colored_polygon(ridge, ink)
	# Waving climber silhouette
	var cx := 456.0
	var cy := rim_y - 10.0
	var wave := sin(_summit_age * 6.0) * 6.0
	view.draw_rect(Rect2(cx - 5, cy - 30, 10, 18), ink)
	view.draw_circle(Vector2(cx, cy - 36), 6.0, ink)
	view.draw_line(Vector2(cx - 4, cy - 12), Vector2(cx - 7, cy), ink, 3.0)
	view.draw_line(Vector2(cx + 4, cy - 12), Vector2(cx + 6, cy), ink, 3.0)
	view.draw_line(Vector2(cx - 5, cy - 26), Vector2(cx - 14, cy - 18), ink, 3.0)
	view.draw_line(Vector2(cx + 5, cy - 26), Vector2(cx + 15 + wave * 0.4, cy - 42 + absf(wave) * 0.3), ink, 3.0)
	# Your partner beside you, seated: their own shape (hat, beard, pack), all but dark.
	var mate := ClimbSprites.belayer(ClimbProfiles.belayer_look(route), "sit")
	view.draw_texture(mate, Vector2(476, rim_y - 8.0 - 46.0), Color(0.2, 0.18, 0.24))
	_draw_summit_words(view, rname, height_ft, r, fade)
	if fade < 1.0:
		view.draw_rect(Rect2(Vector2.ZERO, view.size), Color(0, 0, 0, 1.0 - fade))


## The summit's title: what you climbed, how high, how many nights.
func _draw_summit_words(view: Control, rname: String, height_ft: int, r: V2Result, a: float) -> void:
	var font := view.get_theme_default_font()
	if font:
		var tall := UiText.px(92.0)
		var box := Rect2(view.size.x * 0.5 - 220, 40, 440, tall)
		ClimbInk.draw_card(view, box, a)
		var line := tall / 92.0
		var say := func(y: float, words: String, font_size: int, ink: Color) -> void:
			view.draw_string(font, Vector2(box.position.x + 8.0, box.position.y + y * line), words, HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 16.0, font_size, Color(ink, a))
		say.call(31.0, "YOU TOPPED OUT", ClimbInk.TITLE, ClimbInk.HEADING)
		say.call(56.0, rname + (" · " + route.grade if route and route.grade != "" else ""), ClimbInk.LEAD, ClimbInk.TEXT)
		var meta := "%d ft · %d %s" % [height_ft, r.pitches_done, "pitch" if r.pitches_done == 1 else "pitches"]
		if not r.nights.is_empty():
			meta += " · %d %s on the wall" % [r.nights.size(), "night" if r.nights.size() == 1 else "nights"]
		say.call(78.0, meta, ClimbInk.BODY, ClimbInk.DIM)


func _open_result_from_summit() -> void:
	if not _showing_summit:
		return
	_showing_summit = false
	if _summit_view and is_instance_valid(_summit_view):
		_summit_view.queue_free()
	_summit_view = null
	_showing_result = true
	_settle = SETTLE_S
	_show_result_card(result)
	_update_footer()


func _lesson_did(step_id: String) -> void:
	if _lesson_started:
		Lessons.did("climb_read", step_id)


func _sync_lesson_wait() -> void:
	if not _lesson_started or session == null:
		return
	Lessons.wait(_showing_route_card or _showing_summit or _showing_result or session.phase != &"climb")


## The body button actually moved the hips (not the body settling them).
func _on_hips_for_lesson(_hip: Vector2) -> void:
	var aim := director.current as BodyAimPhase
	if aim and aim.hips_moved() and aim.hip_shift != Vector2.ZERO:
		_lesson_did("hips")


## A shake-out you asked for (the belay rests you by itself).
func _on_rest_for_lesson(kind: StringName) -> void:
	if kind != &"belay":
		_lesson_did("rest")


## Puts the lesson step that fits what is on the rock right now on the card.
func _focus_lesson() -> void:
	if session.phase == &"climb":
		Lessons.focus("climb_read", lesson_step())


## The step to teach now ("" for none): the rope first, then a rest, then
## whatever the aimed hold's ring is saying. Steps already done are passed
## over, so the card goes quiet as you learn.
func lesson_step() -> String:
	var aim := director.current as BodyAimPhase
	if aim == null or session == null or session.phase != &"climb":
		return ""
	var rope: ClimbRope = session.sys.rope
	var want := PackedStringArray()
	if not rope.clippable().is_empty():
		want.append("clip")
	if session.effort.pump >= LESSON_PUMP and director.can_rest():
		want.append("rest")
	if session.sys.gear.can_rack() and rope.fall_preview().drop_m >= LESSON_DROP_M:
		want.append("gear")
	var move := aim.move
	if move == null:
		want.append("take" if aim.guided() else "pick")
	elif not move.valid:
		want.append("swap")
	elif BodyOverlay.tone(move, session) != BodyOverlay.CALM and not aim.guided():
		want.append("hips")
	else:
		want.append("take")
	for step_id in want:
		if not Lessons.has_done("climb_read", step_id):
			return step_id
	return ""


# ------------------------------------------------------------------ Events

func _on_pitch_started(_pitch: int) -> void:
	look.show_wall(session.wall)
	climber.show_pose(session.pose)
	_hud_dirty = true


func _on_aim_changed(hold_id: String) -> void:
	if hold_id == "":
		climber.show_ghost(null)
	else:
		_lesson_did("pick")


## What the ring says, in the hands: see Rumble.CUES.
func _feel_preview(move: V2Move) -> void:
	if move == null:
		_felt_hold = ""
		return
	var tone := BodyOverlay.tone(move, session)
	var hip := move.to.hip if move.to else Vector2.INF
	var moved_aim := move.hold_id != _felt_hold
	if moved_aim or hip != _felt_hip:
		if tone == BodyOverlay.CALM and not moved_aim and _felt_tone != BodyOverlay.CALM:
			Rumble.play("solid")
		elif tone == BodyOverlay.BREAKING:
			Rumble.play("barely")
		else:
			Rumble.play("aim")
	_felt_hold = move.hold_id
	_felt_hip = hip
	_felt_tone = tone


## The hand lands: harder for a big or a strained move.
func _feel_latch(big: bool) -> void:
	Rumble.play("latch", 1.6 if big else 0.7 + _taken_strain)


func _on_move_committed(move: V2Move) -> void:
	_taken_strain = clampf(move.strain, 0.0, 0.8)
	climber.show_pose(session.pose)
	_lesson_did("take")
	_hud_dirty = true


func _on_fall_caught(fall: V2Fall) -> void:
	climber.show_ghost(null)
	climber.show_fall(fall)
	# While the fall plays this only says how you hang at the end of it.
	climber.show_pose(session.pose)
	# The fall plays out before Space can end it: a mashed press used to put
	# you back on the rock before you'd seen what happened. (FallsOverlay
	# shakes the pad, piece by piece and at the catch.)
	_settle = FallClock.catch_time(fall.drop_m) + FALL_LOOK_S
	_hud_dirty = true


func _on_phase_changed(_from: StringName, to: StringName) -> void:
	if to in [&"read", &"belay", &"result", &"bivy"]:
		_settle = SETTLE_S
	# The climbing lesson teaches the rope and gear too, so it waits for a
	# roped route.
	if to == &"climb" and not _lesson_started and not auto_close and not director.is_boulder():
		_lesson_started = true
		Lessons.begin("climb_read")
	_sync_lesson_wait()
	# The ghost belongs to aiming. Left up, the last move's ghost hung at the
	# old anchor through the belay and into the next pitch's read.
	if to != &"climb":
		climber.show_ghost(null)
	if to == &"read":
		_show_pitch_card()
	elif to != &"bivy":
		_hide_note_card()
	# Not into a fall: the pose is already where it ends, and showing it now
	# jumped the climber there before the drop could play (fall_started does).
	if to != &"fall":
		climber.show_pose(session.pose)
	_hud_dirty = true


func _on_clipped(_piece_id: String, _back_clipped: bool) -> void:
	Rumble.play("clip", 0.9)
	# Not the stick-clip a story route starts with: only a clip you made.
	if session.phase == &"clip":
		_lesson_did("clip")
	_hud_dirty = true


func _on_crux_sent(_zone_id: String, clean: bool) -> void:
	Rumble.play("crux" if clean else "miss", 0.9)
	_hud_dirty = true


func _on_pitch_finished(_pitch: int) -> void:
	Rumble.play("top", 0.65)
	_hud_dirty = true


func _on_finished(r: V2Result) -> void:
	result = r
	_hud_dirty = true
	if _lesson_started:
		Lessons.stop("climb_read")
		_lesson_started = false
	Rumble.play("top" if r.success else "miss", 0.9)
	if auto_close:
		finished.emit(r.success, r.minutes)
		queue_free()
		return
	# A boulder is stood on, not summited: straight to the card.
	if r.success and show_bookends and not director.is_boulder():
		_open_summit_view(r)
		return
	_showing_result = true
	_hide_note_card()
	_settle = SETTLE_S
	_chips_row.visible = false
	_show_result_card(r)
	_update_footer()
