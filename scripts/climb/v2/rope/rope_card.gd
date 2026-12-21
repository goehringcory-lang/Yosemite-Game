class_name RopeCard
extends Control
## The rope's HUD card (thread 5), bottom right of the climbing screen. While
## climbing: a small strip with the drag and how far you'd fall right now.
## While clipping: the piece, the pulls (pips), the gate against the line
## above, draw or sling, the pump the pulls will cost, and warnings. Reads
## the session; never changes it.

const W := 270.0
const INK := Color("f2e6c8")
const DIM := Color(0.95, 0.9, 0.78, 0.55)
const PANEL := Color(0.07, 0.09, 0.12, 0.82)
const EDGE := Color(0.95, 0.9, 0.78, 0.18)
const WARN := Color("ff8a5c")
const GOOD := Color("9fd88a")
const ROPE := Color("e8b04a")

var rope: ClimbRope


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var parent_size := get_parent_area_size() if get_parent() is Control else Vector2(960, 540)
	size = parent_size


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if rope == null or rope.session == null or rope.session.wall == null:
		return
	var s := rope.session
	if s.phase == &"clip" and s.rope.pulling_for != "":
		_draw_clip(s)
	elif s.phase == &"climb":
		_draw_strip(s)


## The game's own font (the project theme's), as the rest of the HUD uses.
func _font() -> Font:
	var f := get_theme_default_font()
	return f if f else ThemeDB.fallback_font


func _text(at: Vector2, text: String, color := INK, font_size := 13, max_w := -1.0) -> void:
	draw_string(_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, max_w, font_size, color)


func _panel(rect: Rect2) -> void:
	draw_rect(rect, PANEL)
	draw_rect(rect, EDGE, false, 1.0)


func _name(p: V2Piece) -> String:
	match p.kind:
		&"bolt":
			return "Bolt"
		&"pin":
			return "Old pin"
		&"anchor":
			return "Anchor"
		&"sling":
			return "Slung horn"
	var item := rope.session.rack.item(p.gear_id)
	return str(item.get("name", p.gear_id.capitalize()))


func _drag_bar(at: Vector2, drag: float) -> void:
	for i in 5:
		var on := drag > (i + 0.5) / 5.0
		var c := WARN if on and i >= 3 else (ROPE if on else EDGE)
		draw_rect(Rect2(at + Vector2(i * 9, 0), Vector2(7, 8)), c)


## The strip's size at the chosen Text size.
static func strip_size() -> Vector2:
	return Vector2(UiText.px(216.0), UiText.px(19.0) * 2.0 + 12.0)


## While climbing: how far you'd drop if you came off now, first and biggest,
## then what's holding you and how hard the rope drags.
func _draw_strip(s: ClimbSession) -> void:
	var box := strip_size()
	var rect := Rect2(size - box - Vector2(10, ClimbInk.foot()), box)
	ClimbInk.draw_card(self, rect)
	var row := UiText.px(19.0)
	var o := rect.position + Vector2(10, 6.0 + roundf((row - _font().get_height(ClimbInk.BODY)) * 0.5) + _font().get_ascent(ClimbInk.BODY))
	var wide := box.x - 20.0
	var below := o + Vector2(0, row)
	if rope.is_top_rope():
		_text(o, "On top-rope", ClimbInk.GOOD, ClimbInk.BODY, wide)
		_text(below, "Anchored above, tight belay", ClimbInk.DIM, ClimbInk.SMALL, wide)
		return
	var f := rope.fall_preview()
	var by := s.piece(f.caught_by)
	var warn: bool = not (f.rolls as PackedStringArray).is_empty()
	var fall := "Fall %.1f m" % f.drop_m
	_text(o, fall, ClimbInk.BAD if warn else ClimbInk.TEXT, ClimbInk.LEAD, wide)
	var used := _font().get_string_size(fall, HORIZONTAL_ALIGNMENT_LEFT, -1, ClimbInk.LEAD).x + 7.0
	var onto := "back-clipped!" if warn else ("onto " + _name(by).to_lower() if by else "onto the belay")
	_text(o + Vector2(used, 0), onto, ClimbInk.BAD if warn else ClimbInk.DIM, ClimbInk.SMALL, wide - used)
	_text(below, "%d clipped" % rope.chain().size(), ClimbInk.TEXT, ClimbInk.SMALL, wide)
	var pips := rect.end.x - 10.0 - 5 * 9.0
	var word := _font().get_string_size("drag", HORIZONTAL_ALIGNMENT_LEFT, -1, ClimbInk.SMALL).x
	_text(Vector2(pips - 6.0 - word, below.y), "drag", ClimbInk.DIM, ClimbInk.SMALL)
	for i in 5:
		var on := s.rope.drag > (i + 0.5) / 5.0
		var pip := Rect2(pips + i * 9.0, below.y - 9.0, 7, 9)
		draw_rect(pip, ClimbInk.OUTLINE)
		draw_rect(pip.grow(-1.0), (ClimbInk.PUMP_HIGH if i >= 3 else ClimbInk.ROPE) if on else ClimbInk.WELL)


func _draw_clip(s: ClimbSession) -> void:
	var h := rope.hang()
	var p := s.piece(h.get("piece", ""))
	if p == null:
		return
	var rect := Rect2(size.x - W - 12, size.y - 170, W, 138)
	_panel(rect)
	var o := rect.position + Vector2(10, 20)
	var what := "Re-clipping" if h.fixing else "Clipping"
	var on := "on a long sling" if h.long else ("on a quickdraw" if p.fixed else ("straight into the sling" if p.kind == &"sling" else "on its own sling"))
	_text(o, "%s %s" % [what, _name(p).to_lower()], INK, 14, W - 20)
	_text(o + Vector2(0, 17), on, DIM, 12, W - 20)
	# Pulls: one pip per arm-length, filled as you pull.
	var need := rope.arms_needed(s.rope.pulling_for)
	_text(o + Vector2(0, 40), "Pulls", DIM, 12)
	for i in need:
		var c := Vector2(o.x + 52 + i * 18, o.y + 36)
		if i < s.rope.arms_pulled:
			draw_circle(c, 5.5, ROPE)
		else:
			draw_arc(c, 5.5, 0, TAU, 16, ROPE, 1.5)
	# The gate against the line above.
	var gx := o.x + 150
	_text(Vector2(gx, o.y + 40), "Gate", DIM, 12)
	var gate_col := WARN if rope.warns_back_clip() else (ROPE if rope.cross_body() else INK)
	_arrow(Vector2(gx + 50, o.y + 36), int(h.gate), gate_col)
	var line := rope.line_dir(p)
	_text(o + Vector2(0, 62), "Line", DIM, 12)
	if line == 0:
		_text(o + Vector2(52, 62), "straight up", INK, 12)
	else:
		_arrow(Vector2(o.x + 62, o.y + 58), line, DIM)
	# Pump the pulls will cost.
	var fc := rope.pump_forecast()
	var red := fc[1] >= 1.0
	_text(Vector2(gx, o.y + 62), "Pump", DIM, 12)
	_text(Vector2(gx + 40, o.y + 62), "%d→%d" % [roundi(fc[0] * 100), roundi(minf(fc[1], 1.0) * 100)], WARN if red else INK, 12)
	var note := ""
	var color := GOOD
	if rope.too_high():
		note = "Out of reach on a short draw"
		color = WARN
	elif red:
		note = "You'll pump out before it's clipped"
		color = WARN
	elif rope.warns_back_clip():
		note = "Gate faces your line: back-clipped"
		color = WARN
	elif rope.cross_body():
		note = "Cross-body clip: costs more pump"
		color = ROPE
	else:
		note = "Clean clip"
	_text(o + Vector2(0, 86), note, color, 13, W - 20)
	var f := rope.fall_preview()
	_text(o + Vector2(0, 106), "Blow it now: %.1f m fall" % f.drop_m, DIM, 12, W - 20)


func _arrow(at: Vector2, dir: int, color: Color) -> void:
	var d := float(dir)
	draw_line(at - Vector2(9 * d, 0), at + Vector2(9 * d, 0), color, 2.0)
	draw_line(at + Vector2(9 * d, 0), at + Vector2(4 * d, -4), color, 2.0)
	draw_line(at + Vector2(9 * d, 0), at + Vector2(4 * d, 4), color, 2.0)
