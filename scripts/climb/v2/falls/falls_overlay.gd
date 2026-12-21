class_name FallsOverlay
extends Control
## The partner on screen (thread 7): their face and words in a speech pill at the
## bottom left, a short tag after a fall (how far, what popped, what caught
## you), and the belay card at the anchor (each piece cleaned and the
## partner's word for it). Never a quality bar: grades are the partner's
## verdict after the fact. Reads the session and listens to the bus; it
## never changes anything.

const TEXT := Color("f2e6c8")
const NAME := Color("f0c060")
const DIM := Color("b8ab90")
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


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var size_now := get_viewport().get_visible_rect().size if get_viewport() else Vector2(960, 540)
	size = size_now
	# The speech pill, anchored bottom-left growing upward (x = 12..330).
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
	# The fall tag, top middle (y = 10..38, cleanly above CruxOverlay at y = 46+).
	_tag.add_theme_stylebox_override("panel", MenuInput.nine_slice("res://assets/ui/dark/tag.png", 4.0, 10.0, 4.0))
	_tag_label.add_theme_color_override("font_color", TEXT)
	_tag.add_child(_tag_label)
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
		_tag_left -= delta
		_tag.modulate.a = minf(1.0, _tag.modulate.a + delta * 6.0)
	else:
		_tag.modulate.a = maxf(0.0, _tag.modulate.a - delta * 2.0)


## The words sit just above the pump and energy card, which has the corner.
func _bubble_bottom() -> float:
	var h := size.y if size.y > 0.0 else 540.0
	var foot := h - ClimbInk.foot()
	if session and session.phase == &"place" and UiText.big():
		foot -= 68.0
	if session and not session.phase in ClimbVitals.PHASES:
		return foot
	return foot - ClimbVitals.card_size().y - 4.0


func _place_bubble() -> void:
	var bh := maxf(_bubble.size.y, _bubble.get_combined_minimum_size().y)
	_bubble.position = Vector2(10.0, _bubble_bottom() - bh)


## The name shown on the pill.
func partner_label() -> String:
	var who := str(session.note(&"falls").get("partner", "")) if session else ""
	return who if who != "" else "Partner"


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
func _on_fall_started(_fall: V2Fall) -> void:
	queue.clear()
	_bubble.modulate.a = 0.0


func _on_fall_caught(_fall: V2Fall) -> void:
	var f: Dictionary = session.note(&"falls").get("last_fall", {})
	var names := {}
	for piece_id: String in f.get("popped", []):
		names[piece_id] = session.sys.falls.piece_name(session.piece(piece_id)) if session.sys.falls is ClimbFalls else piece_id
	_tag_label.text = fall_text(f, names)
	_tag.reset_size()
	_tag.position = Vector2((size.x - _tag.size.x) * 0.5, 10)
	_tag_left = 3.5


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
