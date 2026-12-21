class_name FallsOverlay
extends Control
## The partner on screen (thread 7): their face and words in a speech pill at
## the bottom left, a card after a fall that stays while you hang (how far, why
## you came off, what to try, what the gear did), a mark on the rock at your
## high point, the dark edges of a close call, and the belay card
## at the anchor (each piece cleaned and the
## partner's word for it). Never a quality bar: grades are the partner's
## verdict after the fact. Reads the session and listens to the bus; it
## never changes anything.

## Grade word -> colour on the belay card.
const GRADE_COLORS := {
	"bomber": ClimbInk.GOOD, "held": ClimbInk.GOOD, "good": ClimbInk.GOOD,
	"walked": ClimbInk.WARN, "tipped": ClimbInk.WARN, "marginal": ClimbInk.WARN,
	"prayer": ClimbInk.BAD, "popped": ClimbInk.BAD, "stuck": ClimbInk.BLUE,
}
const GRADE_WORDS := {
	"bomber": "bomber", "held": "held a fall", "good": "good", "walked": "walked",
	"tipped": "tipped out", "marginal": "marginal", "prayer": "a prayer",
	"popped": "popped", "stuck": "stuck",
}
## Seconds a line stays up: a floor plus a little per character.
const LINE_MIN := 2.4
const LINE_PER_CHAR := 0.045
const QUEUE_MAX := 5
## The widest a line gets before it wraps, pixels: with the face beside it
## the pill ends short of the climber, who stands about 350 across.
const LINE_WIDTH := 260.0
## The partner's face on the pill, pixels, and how often it changes shape
## while they talk (their mouth moves for the first part of a line).
const FACE := 40.0
const TALK_STEP := 0.13
const TALK_SHARE := 0.45
## Maximum rows rendered in the belay card before summarizing overflow.
const MAX_CARD_ROWS := 14
## The fall card: its text's width, and how long it stays once you climb on.
const FALL_CARD_W := 252.0
const FALL_CARD_AFTER := 0.4
const HIGH_MARK := Color("f0c060")

var session: ClimbSession
## Lines waiting to be said (the first is showing).
var queue: Array[String] = []

var _bubble := PanelContainer.new()
var _face := TextureRect.new()
var _face_back := TextureRect.new()
var _mood := "neutral"
var _line_time := 0.0
var _who := Label.new()
var _line := Label.new()
var _tag := PanelContainer.new()
var _tag_label := Label.new()
var _why := Label.new()
var _try := Label.new()
var _gear := Label.new()
var _edge := FallEdge.new()
var _world: Node2D
## Seconds until the rope catches the fall being shown: the partner and the
## card wait for it, and the pads thump on the way.
var _until_catch := 0.0
var _fall_time := 0.0
var _fall_shown: V2Fall
var _pop_at: Array[float] = []
var _card := PanelContainer.new()
var _card_rows := VBoxContainer.new()
var _card_title := Label.new()
var _card_foot := Label.new()
var _line_left := 0.0
var _tag_left := 0.0


func bind(p_session: ClimbSession) -> void:
	session = p_session
	var bus := session.bus
	bus.partner_said.connect(_on_partner_said)
	bus.fall_started.connect(_on_fall_started)
	bus.fall_caught.connect(_on_fall_caught)
	bus.phase_changed.connect(_on_phase_changed)
	bus.near_slip.connect(_on_near_slip)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var size_now := get_viewport().get_visible_rect().size if get_viewport() else Vector2(960, 540)
	size = size_now
	_edge.name = "Edge"
	_edge.session = session
	_edge.size = size
	_edge.still = not Settings.wind
	add_child(_edge)
	var n: Node = get_parent()
	while n and _world == null:
		var w: Variant = n.get("world") if "world" in n else null
		if w is Node2D:
			_world = w
		n = n.get_parent()
	# The speech pill, anchored bottom-left growing upward above the gauges.
	_bubble.add_theme_stylebox_override("panel", ClimbInk.card(9.0, 6.0))
	UiInk.on_paper(_bubble)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_who.add_theme_color_override("font_color", ClimbInk.HEADING)
	_who.add_theme_font_size_override("font_size", ClimbInk.BODY)
	_who.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_line.add_theme_color_override("font_color", ClimbInk.TEXT)
	_line.add_theme_font_size_override("font_size", ClimbInk.BODY)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(LINE_WIDTH, 0)
	for r: TextureRect in [_face_back, _face]:
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face_back.custom_minimum_size = Vector2(FACE, FACE)
	_face_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face_back.add_child(_face)
	_face_back.visible = false
	row.add_child(_face_back)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(_who)
	words.add_child(_line)
	row.add_child(words)
	_bubble.add_child(row)
	_bubble.modulate.a = 0.0
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bubble)
	_place_bubble()
	# The fall card, top right, where the pitch card goes, clear of the climber.
	_tag.add_theme_stylebox_override("panel", ClimbInk.card(14.0, 10.0))
	UiInk.on_paper(_tag)
	_tag_label.add_theme_color_override("font_color", ClimbInk.DIM)
	_tag_label.add_theme_font_size_override("font_size", ClimbInk.SMALL)
	_why.add_theme_color_override("font_color", ClimbInk.HEADING)
	_why.add_theme_font_size_override("font_size", ClimbInk.LEAD)
	_try.add_theme_color_override("font_color", ClimbInk.TEXT)
	_try.add_theme_font_size_override("font_size", ClimbInk.BODY)
	_gear.add_theme_color_override("font_color", ClimbInk.DIM)
	_gear.add_theme_font_size_override("font_size", ClimbInk.SMALL)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 3)
	for l: Label in [_why, _try, _tag_label, _gear]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = FALL_CARD_W
		lines.add_child(l)
	_tag.add_child(lines)
	_tag.modulate.a = 0.0
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tag)
	# The belay card, right side.
	_card.add_theme_stylebox_override("panel", ClimbInk.card(14.0, 10.0))
	UiInk.on_paper(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	_card_rows.add_theme_constant_override("separation", 2)
	_card_title.add_theme_color_override("font_color", ClimbInk.HEADING)
	_card_title.add_theme_font_size_override("font_size", ClimbInk.LEAD)
	_card_foot.add_theme_color_override("font_color", ClimbInk.DIM)
	_card_foot.add_theme_font_size_override("font_size", ClimbInk.SMALL)
	col.add_child(_card_title)
	col.add_child(_card_rows)
	col.add_child(_card_foot)
	_card.add_child(col)
	_card.custom_minimum_size = Vector2(240, 0)
	_card.visible = false
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)


func _process(delta: float) -> void:
	# Presentation only: fades and line timing.
	_step_fall(delta)
	_edge.step(delta)
	queue_redraw()
	if _until_catch > 0.0:
		return
	if not queue.is_empty():
		_line_left -= delta
		_show_face()
		_bubble.modulate.a = minf(1.0, _bubble.modulate.a + delta * 6.0)
		_place_bubble()
		if _line_left <= 0.0:
			queue.pop_front()
			_show_next()
	else:
		_bubble.modulate.a = maxf(0.0, _bubble.modulate.a - delta * 3.0)
	if _tag_left > 0.0:
		if session == null or session.phase != &"fall":
			_tag_left -= delta
		_tag.modulate.a = minf(1.0, _tag.modulate.a + delta * 6.0)
	else:
		_tag.modulate.a = maxf(0.0, _tag.modulate.a - delta * 2.0)


## The fall as it plays: the pad kicks as each piece rips and thumps at the
## catch; air rushes past between leaving the rock and the rope.
func _step_fall(delta: float) -> void:
	if _fall_shown == null:
		_edge.rush = move_toward(_edge.rush, 0.0, delta * 5.0)
		return
	_fall_time += delta
	while not _pop_at.is_empty() and _fall_time >= _pop_at[0]:
		_pop_at.pop_front()
		Rumble.play("buck", 1.6)
	_until_catch = maxf(0.0, _until_catch - delta)
	var drop := _fall_shown.drop_m
	var air := clampf((_fall_time - FallClock.peel(drop)) / FallClock.air(drop), 0.0, 1.0)
	_edge.rush = air * smoothstep(1.5, 6.0, drop)
	if _until_catch <= 0.0:
		Rumble.play("fall", clampf(0.6 + drop * 0.12, 0.6, 1.0))
		_fall_shown = null


## Your high point on this pitch, a chalk mark to climb past.
func _draw() -> void:
	if session == null or _world == null or session.wall == null or not session.phase in [&"climb", &"fall", &"clip", &"place"]:
		return
	var high: Dictionary = session.note(&"falls").get("high", {})
	if high.is_empty() or _until_catch > 0.0:
		return
	var at := _world.get_transform() * ClimberView.px(Vector2(float(high.x), float(high.y))) - global_position
	if at.y < 44.0 or at.y > size.y - 40.0:
		return
	var z := _world.scale.x
	for i in 5:
		var x := at.x + (float(i) - 2.0) * 11.0 * z
		draw_line(Vector2(x - 3.5 * z, at.y - 15.0 * z), Vector2(x + 3.5 * z, at.y - 15.0 * z), HIGH_MARK, 2.0)
	var font := get_theme_default_font()
	var text_at := Vector2(at.x - 27.0 * z, at.y - 20.0 * z)
	draw_string_outline(font, text_at, "high point", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(0.08, 0.09, 0.12, 0.85))
	draw_string(font, text_at, "high point", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, HIGH_MARK)


## The words sit just above the pump and energy card, which has the corner.
func _bubble_bottom() -> float:
	var h := size.y if size.y > 0.0 else 540.0
	var foot := h - ClimbInk.foot()
	var placing := session != null and session.phase == &"place"
	if placing and UiText.big():
		foot -= TradGearOverlay.strip_height() + 4.0
	if session and not session.phase in ClimbVitals.PHASES:
		return foot
	var above := ClimbVitals.card_size().y
	# A long rack's strip reaches under the words, and may stand taller.
	if placing and not UiText.big():
		above = maxf(above, TradGearOverlay.strip_height())
	return foot - above - 4.0


func _place_bubble() -> void:
	var bh := maxf(_bubble.size.y, _bubble.get_combined_minimum_size().y)
	_bubble.position = Vector2(10.0, _bubble_bottom() - bh)


## The name shown on the pill.
func partner_label() -> String:
	var who := str(session.note(&"falls").get("partner", "")) if session else ""
	return who if who != "" else "Partner"


## A slip can't wait its turn: what the partner was saying stops here (their
## line about the slip comes right after this).
func _on_near_slip(_cause: String, _hand: StringName) -> void:
	Rumble.play("wobble", 1.2)
	queue.clear()
	_edge.jolt()


## The partner's face in the line's mood, or null if they have none.
func _portrait(frame := PortraitPainter.STILL) -> Texture2D:
	return Portraits.for_id(str(session.note(&"falls").get("partner_id", "")), _mood, frame) if session else null


## Mouth moving as the line starts, then still.
func _show_face() -> void:
	if not _face_back.visible:
		return
	var age := _line_time - _line_left
	var talking := age < _line_time * TALK_SHARE and int(age / TALK_STEP) % 2 == 0
	_face.texture = _portrait(PortraitPainter.TALK if talking else PortraitPainter.STILL)


func _on_partner_said(line: String) -> void:
	if line == "":
		return
	if queue.size() >= QUEUE_MAX:
		queue.remove_at(1)
	queue.append(line)
	if queue.size() == 1:
		_show_next()


func _show_next() -> void:
	if queue.is_empty():
		return
	_who.text = partner_label()
	_mood = Portraits.mood_for(queue[0])
	_face_back.visible = _portrait() != null
	if _face_back.visible:
		_face_back.texture = Portraits.backdrop("", 40)
	_line.text = queue[0]
	var font := _line.get_theme_font("font")
	var font_size := _line.get_theme_font_size("font_size")
	_line.custom_minimum_size.x = minf(LINE_WIDTH, font.get_string_size(queue[0], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 2.0) if font else LINE_WIDTH
	_line_left = LINE_MIN + LINE_PER_CHAR * queue[0].length()
	_line_time = _line_left
	_show_face()
	_bubble.reset_size()
	_place_bubble()


## "Fell 4.2 m · #1 popped · caught by a bolt".
static func fall_text(f: Dictionary, names := {}) -> String:
	# A slip onto a tight top-rope isn't a fall of "0.0 m".
	var drop := float(f.get("drop_m", 0.0))
	var parts: Array[String] = ["Fell %.1f m" % drop if drop >= 0.05 else "Came off"]
	for piece_id: String in f.get("popped", []):
		var nm: String = names.get(piece_id, "a piece")
		nm = nm.left(1).to_upper() + nm.substr(1)
		parts.append(("%s unclipped" if (f.get("unclipped", []) as Array).has(piece_id) else "%s popped") % nm)
	match str(f.get("lands_on", "")):
		"pad":
			parts.append("onto the pad")
		"ledge":
			parts.append("hit a ledge")
		"ground":
			parts.append("on the ground")
		_:
			var kind := str(f.get("caught_kind", "belay"))
			parts.append("caught on the belay" if kind == "belay" else "caught by the %s" % kind)
	return "  ·  ".join(parts)


## A fall cuts off whatever the partner was saying: the catch comes first.
func _on_fall_started(fall: V2Fall) -> void:
	_fall_shown = fall
	_fall_time = 0.0
	_until_catch = FallClock.catch_time(fall.drop_m)
	_pop_at = FallClock.pop_times(fall)
	_tag_left = 0.0
	_tag.modulate.a = 0.0
	queue.clear()
	_bubble.modulate.a = 0.0


func _on_fall_caught(_fall: V2Fall) -> void:
	var f: Dictionary = session.note(&"falls").get("last_fall", {})
	var names := {}
	for piece_id: String in f.get("popped", []):
		names[piece_id] = session.sys.falls.piece_name(session.piece(piece_id)) if session.sys.falls is ClimbFalls else piece_id
	# What ripped gets a line of its own below, with why.
	var short := f.duplicate()
	short["popped"] = []
	_tag_label.text = fall_text(short if f.has("gear") else f, names)
	var why := FallReasons.why(str(f.get("cause", "")))
	_why.text = str(why[0])
	_try.text = str(why[1])
	if bool(f.get("warned", false)):
		_try.text = "You'd already slipped once. " + _try.text
	_gear.text = "\n".join(FallReasons.gear_lines(f))
	_gear.visible = _gear.text != ""
	_tag.reset_size()
	_tag.position = Vector2(size.x - _tag.size.x - 12.0, 44.0)
	_tag_left = FALL_CARD_AFTER


func _on_phase_changed(from: StringName, to: StringName) -> void:
	# The fall tag is about the fall just taken: it doesn't sit over the
	# belay's report or the result card.
	if to in [&"belay", &"result", &"read", &"bivy"]:
		_tag_left = 0.0
		_tag.modulate.a = 0.0
	if from == &"belay" and to != &"belay":
		queue.clear()
		_bubble.modulate.a = 0.0
	if to == &"belay":
		# The belay phase cleans after this event goes out: fill next frame.
		# Its lines come next, so older chatter makes way.
		queue.clear()
		_card.visible = true
		_fill_card.call_deferred()
	else:
		_card.visible = false
	_place_bubble()


func _fill_card() -> void:
	for c in _card_rows.get_children():
		_card_rows.remove_child(c)
		c.queue_free()
	var report: Array = session.note(&"falls").get("report", [])
	_card_title.text = "Pitch %d cleaned" % (session.pitch + 1)
	var minutes := 0
	for r: Dictionary in report:
		minutes += int(r.get("minutes", 0))
	if report.is_empty():
		var none := Label.new()
		none.text = "Nothing to clean: all fixed gear."
		none.add_theme_color_override("font_color", ClimbInk.DIM)
		none.add_theme_font_size_override("font_size", ClimbInk.BODY)
		_card_rows.add_child(none)
	var overflow := report.size() > MAX_CARD_ROWS
	var show_count := MAX_CARD_ROWS - 1 if overflow else report.size()
	for i in show_count:
		var r: Dictionary = report[i]
		var row := HBoxContainer.new()
		var nm := Label.new()
		nm.text = str(r.get("name", "?"))
		nm.add_theme_color_override("font_color", ClimbInk.TEXT)
		nm.add_theme_font_size_override("font_size", ClimbInk.BODY)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var grade := Label.new()
		var g := str(r.get("grade", ""))
		grade.text = GRADE_WORDS.get(g, g)
		grade.add_theme_color_override("font_color", GRADE_COLORS.get(g, ClimbInk.TEXT))
		grade.add_theme_font_size_override("font_size", ClimbInk.BODY)
		row.add_child(nm)
		row.add_child(grade)
		_card_rows.add_child(row)
	if overflow:
		var more := Label.new()
		more.text = "+%d more pieces" % (report.size() - show_count)
		more.add_theme_color_override("font_color", ClimbInk.DIM)
		more.add_theme_font_size_override("font_size", ClimbInk.SMALL)
		_card_rows.add_child(more)
	_card_foot.text = "%d min to follow and clean" % minutes if minutes > 0 else "Rest up, eat, then climb on"
	_card.reset_size()
	var card_h := maxf(_card.size.y, _card.get_combined_minimum_size().y)
	var max_bottom := (size.y if size.y > 0.0 else 540.0) - 36.0
	var card_y := minf(70.0, maxf(46.0, max_bottom - card_h))
	_card.position = Vector2(size.x - _card.size.x - 16, card_y)
