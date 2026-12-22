class_name RopeCard
extends Control
## The rope's HUD card (thread 5), bottom right of the climbing screen. While
## climbing: a small strip with the drag and how far you'd fall right now.
## While clipping: a picture of the clip (gate, sling, rope and the way you're
## headed), the pulls (pips) and pump they'll cost, whether it's a clean clip
## and how the rope will run through it. Reads
## the session; never changes it.

const PICTURE_W := 84.0
const PICTURE_H := 116.0
## Shaded granite behind the picture of the clip, so steel reads on it.
const PICTURE := Color("b9a88a")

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


func _text(at: Vector2, text: String, color := ClimbInk.TEXT, font_size := ClimbInk.SMALL, max_w := -1.0) -> void:
	draw_string(_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, max_w, font_size, color)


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


## The clip card's size at the chosen Text size.
static func clip_size() -> Vector2:
	return Vector2(PICTURE_W + 28.0 + UiText.px(232.0), UiText.px(19.0) * 6.0 + 14.0)


func _draw_clip(s: ClimbSession) -> void:
	var h := rope.hang()
	var p := s.piece(h.get("piece", ""))
	if p == null:
		return
	var box := clip_size()
	var rect := Rect2(size - box - Vector2(10, ClimbInk.foot()), box)
	ClimbInk.draw_card(self, rect)
	_draw_hang(s, p, h, Rect2(rect.position + Vector2(8, (box.y - PICTURE_H) * 0.5).floor(), Vector2(PICTURE_W, PICTURE_H)))
	var row := UiText.px(19.0)
	var o := rect.position + Vector2(PICTURE_W + 18, 6.0 + roundf((row - _font().get_height(ClimbInk.BODY)) * 0.5) + _font().get_ascent(ClimbInk.BODY))
	var down := Vector2(0, row)
	var w := box.x - PICTURE_W - 28.0
	var what := "Re-clipping" if h.fixing else "Clipping"
	_text(o, "%s %s" % [what, _name(p).to_lower()], ClimbInk.HEADING, ClimbInk.BODY, w)
	var on := "On a long sling" if h.long else ("On a quickdraw" if p.fixed else ("Straight into the sling" if p.kind == &"sling" else "On its own short sling"))
	_text(o + down, on, ClimbInk.DIM, ClimbInk.SMALL, w)
	# Pulls: one pip per arm-length, filled as you pull; and the pump they cost.
	var need := rope.arms_needed(s.rope.pulling_for)
	var at := o + down * 2.0
	_text(at, "Pulls", ClimbInk.DIM, ClimbInk.SMALL)
	at.x += _font().get_string_size("Pulls", HORIZONTAL_ALIGNMENT_LEFT, -1, ClimbInk.SMALL).x + 12.0
	for i in need:
		var c := at + Vector2(i * 15.0, -4.0)
		draw_circle(c, 5.5, ClimbInk.OUTLINE)
		draw_circle(c, 4.0, ClimbInk.ROPE if i < s.rope.arms_pulled else ClimbInk.WELL)
	var fc := rope.pump_forecast()
	var red := fc[1] >= 1.0
	at.x += need * 15.0 + 8.0
	_text(at, "Pump", ClimbInk.DIM, ClimbInk.SMALL)
	at.x += _font().get_string_size("Pump", HORIZONTAL_ALIGNMENT_LEFT, -1, ClimbInk.SMALL).x + 6.0
	_text(at, "%d→%d" % [roundi(fc[0] * 100), roundi(minf(fc[1], 1.0) * 100)], ClimbInk.BAD if red else ClimbInk.TEXT, ClimbInk.SMALL)
	# The clip itself, then how the rope will run once you climb on.
	var note := "Clean clip"
	var color := ClimbInk.GOOD
	if rope.too_high():
		note = "Out of reach on a short draw"
		color = ClimbInk.BAD
	elif red:
		note = "You'll pump out before it's clipped"
		color = ClimbInk.BAD
	elif rope.warns_back_clip():
		note = "Gate faces your line: back-clipped"
		color = ClimbInk.BAD
	elif rope.cross_body():
		note = "Cross-body clip: costs more pump"
		color = ClimbInk.WARN
	_text(o + down * 3.0, note, color, ClimbInk.SMALL, w)
	var run := run_line(p, rope.run_through(p, _sling_of(p, h)))
	_text(o + down * 4.0, run[0], ClimbInk.WARN if run[1] else ClimbInk.GOOD, ClimbInk.SMALL, w)
	var f := rope.fall_preview()
	_text(o + down * 5.0, "Blow it now: %.1f m fall" % f.drop_m, ClimbInk.TEXT, ClimbInk.SMALL, w)


func _sling_of(p: V2Piece, h: Dictionary) -> float:
	return ClimbRope.T.LONG_M if h.long else (ClimbRope.T.DRAW_M if p.fixed else ClimbRope.T.OWN_SLING_M)


## How the rope will run through [param p], in words, from
## [method ClimbRope.run_through]: [line, true if it's worth a longer sling].
static func run_line(p: V2Piece, run: Dictionary) -> Array:
	if TradGear.rope_moves(float(run.bend)):
		if not p.fixed and p.kind in [&"cam", &"nut"]:
			return ["Rope will pull this one sideways", true]
		return ["Rope bends hard here: more drag", true]
	return ["Rope runs straight through it", false]


## The clip as you'd see it: the piece, what hangs from it, the carabiner with
## its gate, the rope coming up to it with each pull, and the way you're
## headed above. A gate on the same side as the arrow is a back-clip.
func _draw_hang(s: ClimbSession, p: V2Piece, h: Dictionary, r: Rect2) -> void:
	draw_rect(r, ClimbInk.OUTLINE)
	draw_rect(r.grow(-1.0), PICTURE)
	var x := r.get_center().x
	var line := rope.line_dir(p)
	var top := Vector2(x, r.position.y + 26)
	# The line above.
	var to := top + Vector2(line * 30.0, -19.0)
	_dashes(top + Vector2(line * 7.0, -7.0), to, ClimbInk.DIM)
	var d := (to - top).normalized()
	draw_line(to, to - d.rotated(0.6) * 7.0, ClimbInk.DIM, 1.5)
	draw_line(to, to - d.rotated(-0.6) * 7.0, ClimbInk.DIM, 1.5)
	var item := s.rack.item(p.gear_id)
	var color := GearArt.item_color(item) if item.has("color") else Color("9aa0aa")
	match p.kind:
		&"cam":
			draw_rect(Rect2(top + Vector2(-2, -8), Vector2(5, 12)), color.darkened(0.2))
			draw_arc(top + Vector2(0, 9), 6.0, 0, TAU, 14, color, 3.0)
			top.y += 13
		&"nut":
			for side: float in [-2.0, 2.0]:
				draw_line(top + Vector2(side, -8), top + Vector2(side * 0.5, 12), GearArt.METAL, 1.0)
			draw_arc(top + Vector2(0, 11), 3.0, 0, TAU, 10, GearArt.METAL, 1.5)
			top.y += 13
		&"sling":
			draw_arc(top + Vector2(0, 2), 9.0, 0, TAU, 16, RopeView.SLING_COLOR, 3.0)
			top.y += 10
		&"pin":
			draw_rect(Rect2(top + Vector2(-9, -4), Vector2(14, 8)), Color("8a4a2a"))
			draw_arc(top + Vector2(5, 3), 5.0, 0, TAU, 12, Color("a8643c"), 2.0)
			top.y += 7
		_:
			draw_rect(Rect2(top + Vector2(-6, -8), Vector2(13, 17)), GearArt.METAL_LO)
			draw_rect(Rect2(top + Vector2(-6, -8), Vector2(13, 2)), GearArt.METAL_HI)
			draw_circle(top + Vector2(0, -2), 3.0, GearArt.METAL_DK)
			draw_circle(top + Vector2(0, 5), 2.5, Color("17161b"))
			top.y += 7
	# Short draw or long sling: the lengths tell them apart.
	var web := 28.0 if h.long else (12.0 if p.fixed else 4.0)
	if h.long or p.fixed:
		GearArt.webbing(self, top, top + Vector2(0, web), 3.0 if h.long else 5.0, RopeView.SLING_COLOR if h.long else RopeView.DRAW_COLOR)
	var gate := int(h.gate)
	var biner := top + Vector2(0, web)
	var seat := GearArt.carabiner(self, biner, 30.0, gate)
	# The rope: a bight pulled up from your knot, nearer with each pull.
	var need := maxi(1, int(h.need))
	var share := clampf(float(s.rope.arms_pulled) / need, 0.0, 1.0)
	var foot := Vector2(x + gate * 22.0, r.end.y - 1)
	var peak := (foot - Vector2(0, 20)).lerp(seat + Vector2(gate * 11.0, 2.0), share)
	var bight := PackedVector2Array([foot, peak + Vector2(0, 6), peak + Vector2(gate * 2.0, 1), peak + Vector2(gate * 5.0, 0),
		peak + Vector2(gate * 8.0, 2), peak + Vector2(gate * 9.0, 7), foot + Vector2(gate * 9.0, 0)])
	draw_polyline(bight, Color("4a1414"), 5.0)
	draw_polyline(bight, Color("cc4436"), 3.0)


func _dashes(a: Vector2, b: Vector2, color: Color) -> void:
	var n := int(a.distance_to(b) / 5.0)
	for i in range(0, n, 2):
		draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), color, 1.5)
