class_name BodyOverlay
extends Control
## The body's HUD on the v2 climbing screen (thread 3): light marks on the
## rock, no meters. It reads the session and the aim phase and never changes
## them.
##   - a faint ring on every hold the next hand could use, with a tick for
##     the way it pulls; the aimed hold's ring is bright and coloured by the
##     move: calm (white), strained (amber), breaking (orange), can't (red).
##     Each colour has a shape of its own too, so the ring reads without
##     colour: whole, in four parts, in eight parts, whole with a cross;
##   - a small L or R by the hand that moves next;
##   - a word or two for the body position ("flag", "drop knee") beside the
##     aimed hold, or why it can't go;
##   - while the hips are shifted or the body button is held: the hips' path
##     from neutral and a plumb line from the centre of mass, solid when the
##     feet and hand hold it, broken when it would barn-door.
## Colours follow the shared strain tiers (BodyTuning.STRAIN_*), the same
## ones art trembles by, so the ring and the ghost agree.

const CALM := ClimbInk.RING_SOLID
const STRAINED := ClimbInk.RING_STRAINED
const BREAKING := ClimbInk.RING_BREAKING
const CANT := ClimbInk.RING_CANT
const REACH_NOW := Color(1, 1, 1, 0.75)
const REACH_SHIFT := Color(1, 1, 1, 0.45)
const REACH_FAR := Color(1, 1, 1, 0.22)

var body: ClimbBody
var _t := 0.0
var _world: Node2D
var _tier_key := ""
var _tiers := {}
## A press that went nowhere: the ring shakes its head for this long.
const REFUSE_S := 0.28
## The words stay up long enough to read.
const REFUSE_WORDS_S := 1.1
var _refused := 0.0
var _refused_words := 0.0
var _refused_why := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var n: Node = get_parent()
	while n and _world == null:
		var w: Variant = n.get("world") if "world" in n else null
		if w is Node2D:
			_world = w
		n = n.get_parent()
	if body and body.session:
		body.session.bus.move_refused.connect(func(_id: String, why: String) -> void:
			_refused = REFUSE_S
			_refused_words = REFUSE_WORDS_S
			_refused_why = why)
		body.session.bus.aim_changed.connect(func(_id: String) -> void: _refused_words = 0.0)


func _process(delta: float) -> void:
	_t += delta
	_refused = maxf(0.0, _refused - delta)
	_refused_words = maxf(0.0, _refused_words - delta)
	queue_redraw()


## A wall position on this overlay.
func to_overlay(wall_pos: Vector2) -> Vector2:
	var p := ClimberView.px(wall_pos)
	if _world:
		p = _world.get_transform() * p
	return p - global_position


func _zoom() -> float:
	return _world.scale.x if _world else 1.0


## The ring colour for a previewed move (synced with EffortV2 and CruxesV2).
static func tone(move: V2Move, session: ClimbSession = null) -> Color:
	if move == null or not move.valid:
		return CANT
	if session and session.sys and session.sys.effort and session.sys.effort.has_method("will_fail") \
			and bool(session.sys.effort.call("will_fail", move)):
		return CANT
	# The chance of coming off counts too, whatever it comes from: a fall must
	# never come out of a calm white ring.
	var edge := session != null and session.sys != null and session.sys.falls is ClimbFalls and (session.sys.falls as ClimbFalls).on_edge()
	if move.strain >= BodyTuning.STRAIN_BREAKING or move.risk >= FallsTuning.SHOW_BIG_RISK or (edge and move.risk > 0.0):
		return BREAKING
	if move.risk >= FallsTuning.SHOW_RISK:
		return STRAINED
	if move.strain >= BodyTuning.STRAIN_CALM or move.has_tag("barndoor") or move.security < BodyTuning.SECURE_FROM \
			or RockFeel.warns(move):
		return STRAINED
	if move.crux_id != "" and not move.in_sequence:
		return STRAINED
	return CALM


func _update_tiers(s: ClimbSession, phase: BodyAimPhase) -> void:
	var lh: V2Limb = s.pose.limb(&"lh")
	var rh: V2Limb = s.pose.limb(&"rh")
	var key := "%s|%s|%s|%s|%s|%d" % [s.pose.next_hand, lh.id, rh.id, s.pose.hip, phase.hip_shift, phase.aim_set.size()]
	if key == _tier_key:
		return
	_tier_key = key
	_tiers.clear()
	# "Goes with a shift" is the answer to the hips puzzle: only with the
	# Simple moves assist, or once a mentor has taught you to read beta.
	var shift_tier := phase.guided() or s.mods.knows("beta")
	for hid in phase.aim_set:
		var m := body.preview(hid, phase.hip_shift)
		if m and m.valid:
			_tiers[hid] = 2
		elif shift_tier and body.suggest_shift(hid)[1] != null:
			_tiers[hid] = 1
		else:
			_tiers[hid] = 0


func _draw() -> void:
	if body == null or body.session == null or body.session.wall == null:
		return
	var s := body.session
	var phase := body.aim_phase()
	if phase == null or s.phase != &"climb" or phase.director == null:
		return
	var z := _zoom()
	var font := get_theme_default_font()
	var vp := size if size.x > 0.0 and size.y > 0.0 else Vector2(960, 540)
	_update_tiers(s, phase)
	# Every hold the next hand could use, visually tiered by reachability.
	for hid in phase.aim_set:
		if hid == phase.aimed:
			continue
		var h := s.wall.hold(hid)
		if h == null:
			continue
		var at := to_overlay(h.pos)
		var tier := int(_tiers.get(hid, 0))
		if tier == 2:
			draw_arc(at, 8.5 * z, 0.0, TAU, 22, Color(ClimbInk.EDGE, 0.4), 3.2, true)
			draw_arc(at, 8.5 * z, 0.0, TAU, 22, REACH_NOW, 1.4, true)
			_pull_tick(at, h, REACH_NOW, z)
		elif tier == 1:
			_dashed_ring(at, 6.5 * z, REACH_SHIFT, 1.1)
			_pull_tick(at, h, REACH_SHIFT, z)
		else:
			draw_arc(at, 5.5 * z, 0.0, TAU, 16, REACH_FAR, 1.0, true)
	# The aimed hold.
	var words: Array = []
	var move := phase.move
	var aimed := s.wall.hold(phase.aimed)
	if aimed:
		var at := to_overlay(aimed.pos)
		var col := tone(move, s)
		var pulse := 1.0 + 0.08 * sin(_t * 4.0)
		at.x += _shake()
		aim_ring(self, at, 12.0 * maxf(z, 0.75) * pulse, col)
		_pull_tick(at, aimed, col, z)
		var label := ""
		var sub := ""
		if move and not move.valid:
			label = "can't"
			sub = move.reason
			if phase.fix != "":
				sub += ": try " + phase.fix
		elif move:
			label = ", ".join(ClimbBody.technique_words(move).slice(0, 2))
			sub = RockFeel.words(move)
			if sub == "":
				sub = "too pumped" if col == CANT else ClimbBody.footing_word(move)
			var going := (s.sys.falls as ClimbFalls).warning_word(move) if s.sys.falls is ClimbFalls else ""
			if going != "" and RockFeel.words(move) == "":
				sub = going if sub == "" else "%s, %s" % [sub, going]
		if (label != "" or sub != "") and font:
			words = [at, label, sub, col]
	# The hand that moves next: symmetric badge centered cleanly across camera zooms.
	var hand: V2Limb = s.pose.limb(s.pose.next_hand)
	var hand_side := -1.0 if s.pose.next_hand == &"lh" else 1.0
	var badge_r := roundf(UiText.px(9.0))
	var badge_off := badge_r * 0.6 + 8.0 * clampf(z, 0.85, 1.35)
	var center := to_overlay(hand.pos) + Vector2(hand_side * badge_off, -badge_off)
	center.x = clampf(center.x, 12.0 + badge_r, maxf(12.0 + badge_r, vp.x - 12.0 - badge_r))
	center.y = clampf(center.y, 48.0 + badge_r, maxf(48.0 + badge_r, vp.y - 40.0 - badge_r))
	if phase.aimed == "":
		center.x += _shake()
		if _refused_words > 0.0 and font:
			words = [center, "", _refused_why, STRAINED]
	draw_circle(center, badge_r + 1.5, ClimbInk.OUTLINE, true, -1.0, true)
	draw_circle(center, badge_r, UiInk.TAB, true, -1.0, true)
	var letter := "L" if s.pose.next_hand == &"lh" else "R"
	if font:
		var tw := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, ClimbInk.BODY).x
		draw_string(font, center + Vector2(-tw * 0.5, font.get_ascent(ClimbInk.BODY) * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, ClimbInk.BODY, ClimbInk.TEXT)
	if not words.is_empty():
		var badge := Rect2(center, Vector2.ZERO).grow(badge_r + 3.0)
		_draw_tag(font, words[0], 18.0 * clampf(z, 0.9, 1.4), words[1], words[2], words[3], vp, badge)
	# The hips, lattice preview, and plumb line.
	if phase.body_held or phase.hip_shift != Vector2.ZERO:
		var base := body.base_hip()
		var hip := base + phase.hip_shift
		if phase.body_held:
			for cell in ClimbBody.lattice():
				if cell == phase.hip_shift:
					continue
				var cp := to_overlay(base + cell)
				var is_zero := cell == Vector2.ZERO
				draw_circle(cp, 2.2 if is_zero else 1.6, Color(1, 1, 1, 0.5 if is_zero else 0.25))
		draw_line(to_overlay(base), to_overlay(hip), Color(1, 1, 1, 0.5), 1.0, true)
		draw_circle(to_overlay(base), 2.5, Color(1, 1, 1, 0.5))
		var hip_px := to_overlay(hip)
		draw_circle(hip_px, 4.0, tone(move, s))
		if not phase.body_held and phase.hip_shift != Vector2.ZERO:
			var tag := "hips shifted"
			var tw := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, ClimbInk.SMALL).x if font else 64.0
			var tx := clampf(hip_px.x + 8.0, 12.0, maxf(12.0, vp.x - 12.0 - tw))
			var ty := clampf(hip_px.y + 4.0, 48.0, maxf(48.0, vp.y - 40.0))
			_text(font, Vector2(tx, ty), tag, CALM, ClimbInk.SMALL)
		var is_reposition := move != null and move.has_tag("reposition")
		var lean := (aimed.pos.x - hip.x) * BodyTuning.REACH_LEAN if (aimed and not is_reposition) else 0.0
		var com := hip + Vector2(lean, ClimbV2.TORSO_M * 0.3)
		var foot_y := hip.y - ClimbV2.LEG_M
		var barn := move != null and move.has_tag("barndoor")
		var a := to_overlay(com)
		var b := to_overlay(Vector2(com.x, foot_y))
		if barn:
			var n := 6
			for i in n:
				if i % 2 == 0:
					draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), STRAINED, 1.0, true)
		else:
			draw_line(a, b, Color(1, 1, 1, 0.35), 1.0, true)


## The aimed hold's ring, with a dark edge so it reads on pale granite. Its
## shape says the same as its colour: whole for a solid move, in four parts
## for a strained one, in eight for one that's breaking, crossed for can't.
static func aim_ring(on: CanvasItem, at: Vector2, radius: float, col: Color) -> void:
	var parts := 1
	if col == STRAINED:
		parts = 4
	elif col == BREAKING:
		parts = 8
	for pass_i in 2:
		var ink := ClimbInk.EDGE if pass_i == 0 else col
		var width := 5.5 if pass_i == 0 else 2.8
		if parts == 1:
			on.draw_arc(at, radius, 0.0, TAU, 36, ink, width, true)
		else:
			var span := TAU / parts
			var gap := 0.34 if parts == 4 else 0.24
			for i in parts:
				var from := i * span + gap * 0.5
				on.draw_arc(at, radius, from, from + span - gap, 10, ink, width, true)
		if col == CANT:
			var d := radius * 0.5
			on.draw_line(at + Vector2(-d, -d), at + Vector2(d, d), ink, width, true)
			on.draw_line(at + Vector2(-d, d), at + Vector2(d, -d), ink, width, true)


## A paper tag beside the aimed hold: the body position in ink and, under it,
## what's wrong. A stripe down its near side repeats the ring's colour.
func _draw_tag(font: Font, at: Vector2, off: float, label: String, sub: String, col: Color, vp: Vector2, badge: Rect2) -> void:
	var lines: Array = []
	if label != "":
		lines.append([label, ClimbInk.BODY, ClimbInk.TEXT])
	if sub != "":
		lines.append([sub, ClimbInk.SMALL, ClimbInk.BAD if col == CANT else (ClimbInk.WARN if label != "" or col != CALM else ClimbInk.DIM)])
	var wide := 0.0
	var tall := 0.0
	for l: Array in lines:
		wide = maxf(wide, font.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[1]).x)
		tall += font.get_height(l[1])
	var box := Vector2(wide + 19.0, tall + 6.0).ceil()
	var pos := tag_at(at, off, box, vp, badge)
	var left := pos.x + box.x * 0.5 < at.x
	ClimbInk.draw_card(self, Rect2(pos, box))
	var stripe := Rect2(pos + Vector2(box.x - 8.0 if left else 4.0, 4.0), Vector2(4.0, box.y - 8.0))
	draw_rect(stripe, ClimbInk.OUTLINE)
	draw_rect(stripe.grow(-1.0), col)
	var y := pos.y + 3.0
	for l: Array in lines:
		draw_string(font, Vector2(pos.x + (7.0 if left else 12.0), y + font.get_ascent(l[1])), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, l[1], l[2])
		y += font.get_height(l[1])


## Where the paper tag of a hold at [param at] goes: beside the ring, on the
## right unless the screen ends there or the hand badge is in the way.
static func tag_at(at: Vector2, off: float, box: Vector2, vp: Vector2, badge: Rect2) -> Vector2:
	var y := clampf(at.y - box.y * 0.5, 50.0, maxf(50.0, vp.y - 36.0 - box.y))
	var last := maxf(10.0, vp.x - 10.0 - box.x)
	var right := at.x + off
	var left := at.x - off - box.x
	for x: float in [right, left, maxf(right, badge.end.x), minf(left, badge.position.x - box.x)]:
		if x >= 10.0 and x <= last and not Rect2(Vector2(x, y), box).intersects(badge):
			return Vector2(x, y).round()
	return Vector2(clampf(right, 10.0, last), y).round()


## Side to side, dying away, while a refusal shows (pixels).
func _shake() -> float:
	var left := _refused / REFUSE_S
	return sin(left * TAU * 2.5) * 5.0 * left


func _dashed_ring(at: Vector2, r: float, col: Color, width: float) -> void:
	var segs := 8
	var span := TAU / float(segs)
	for i in segs:
		draw_arc(at, r, i * span, i * span + span * 0.55, 4, col, width, true)


func _pull_tick(at: Vector2, h: V2Hold, col: Color, z: float) -> void:
	var p := h.pull.normalized() if h.pull.length() > 0.01 else Vector2.DOWN
	var d := Vector2(p.x, -p.y)
	draw_line(at + d * 3.5 * z, at + d * 9.5 * z, Color(ClimbInk.EDGE, ClimbInk.EDGE.a * col.a), 3.6, true)
	draw_line(at + d * 4.0 * z, at + d * 9.0 * z, col, 1.8, true)


func _text(font: Font, at: Vector2, text: String, col: Color, size: int) -> void:
	if font == null:
		return
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(0.08, 0.09, 0.12, 0.8))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
