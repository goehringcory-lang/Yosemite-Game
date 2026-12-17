class_name CruxOverlay
extends Control
## Thread 8's overlay on the v2 climbing screen. It only reads the session
## and listens to the bus. It draws, on the rock where they are:
##   - the tells on the ghost that say a crux move is wrong before you
##     commit: hips swinging out (a barn-door), a foot skating on a smear,
##     crossed wrists, a dyno's jump line (pose tells, not meters);
##   - a small card with a crux's name (and its beta, if a mentor taught you
##     to read it), and what you learned from the last crux move;
##   - the specials: the swing's rope, arc and the ghost of the next peak and
##     the kick-off spots; the pin scars, pins and the pin you're driving; the
##     haul line, bag and lips; the chimney or offwidth walls and your locks.

const INK := Color("f2e6c8")
const DIM := Color(0.95, 0.9, 0.78, 0.65)
const ACCENT := Color("e8c050")
const PANEL_BG := Color(0.07, 0.08, 0.1, 0.88)
const PILL_BG := Color(0.07, 0.08, 0.1, 0.78)
const EDGE := Color(0.95, 0.9, 0.78, 0.18)
const SELECT_BG := Color(0.95, 0.82, 0.48, 0.18)
const SHADOW := Color(0, 0, 0, 0.55)
const GHOST := Color(0.95, 0.92, 0.8, 0.55)
const WARN := Color("e8a050")
const SAY_SECONDS := 4.5
## Compact special choice card: x = 678..948, y = 64..340 (cleanly above RopeCard).
const CARD_X := 678.0
const CARD_Y := 64.0
const CARD_W := 270.0
const CARD_MAX_H := 276.0

var session: ClimbSession
var _move: V2Move
var _said := ""
var _said_t := 0.0
var _said_dirty := false
var _world: Node2D
var _cached_special: CruxSpecial
var _cached_kind := ""
var _cached_spot_id := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO and get_parent() is Control:
		size = (get_parent() as Control).size
	if session:
		session.bus.move_previewed.connect(func(m: V2Move) -> void: _move = m)
		session.bus.move_committed.connect(_on_move_committed)
		session.bus.phase_changed.connect(_on_phase_changed)
		session.bus.special_step.connect(_on_special_step)
		session.bus.special_finished.connect(_on_special_finished)


func _on_move_committed(_m: V2Move) -> void:
	_move = null
	_said_dirty = true


func _on_phase_changed(_from: StringName, to: StringName) -> void:
	_move = null
	if to != &"special":
		_clear_special_cache()


func _on_special_step(_kind: StringName, _data: Dictionary) -> void:
	_said_dirty = true


func _on_special_finished(_kind: StringName, _ok: bool) -> void:
	_said_dirty = true
	_clear_special_cache()


func _clear_special_cache() -> void:
	_cached_special = null
	_cached_kind = ""
	_cached_spot_id = ""


func _process(delta: float) -> void:
	if session == null:
		return
	var n: Dictionary = session.notes.get(&"cruxes", {})
	var said := str(n.get("said", ""))
	var sp: Dictionary = n.get("special", {})
	if not sp.is_empty() and session.phase == &"special":
		said = str(sp.get("say", ""))
	if said != _said or _said_dirty:
		_said = said
		_said_t = SAY_SECONDS if said != "" else 0.0
		_said_dirty = false
	_said_t = maxf(0.0, _said_t - delta)
	queue_redraw()


## Wall metres to this overlay's pixels, through the screen's camera.
func at(pos: Vector2) -> Vector2:
	if _world == null:
		var p := get_parent()
		while p and not ("world" in p):
			p = p.get_parent()
		if p:
			_world = p.get("world")
	var local := ClimberView.px(pos)
	if _world:
		return _world.get_transform() * local - global_position
	return size * 0.5 + local - ClimberView.px(session.pose.hip)


func metres() -> float:
	return ClimbV2.PX_PER_M * (_world.scale.x if _world else 1.0)


func _draw() -> void:
	if session == null or session.wall == null:
		return
	var n: Dictionary = session.notes.get(&"cruxes", {})
	var sp: Dictionary = n.get("special", {})
	var in_special := not sp.is_empty() and session.phase == &"special"
	if in_special:
		_draw_special(sp)
	elif session.phase == &"climb":
		_draw_tells()
		_draw_card(n)
	if _said_t > 0.0 and _said != "":
		var a := clampf(_said_t, 0.0, 1.0)
		_draw_said_pill(_said, a, in_special)


func _font() -> Font:
	var f := get_theme_default_font()
	return f if f else ThemeDB.fallback_font


func _text(pos: Vector2, s: String, col: Color, fsize := 13, centre := false) -> void:
	var font := _font()
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var p := pos - Vector2(w * 0.5 if centre else 0.0, 0)
	draw_string(font, p + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(SHADOW, col.a * SHADOW.a))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)


func _fit_text(s: String, max_w: float, fsize: int) -> String:
	var font := _font()
	if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x <= max_w:
		return s
	var trimmed := s
	while trimmed.length() > 3 and font.get_string_size(trimmed + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > max_w:
		trimmed = trimmed.left(trimmed.length() - 1)
	return trimmed + "…"


func _draw_pill(rect: Rect2, alpha := 1.0) -> void:
	draw_rect(rect, Color(PILL_BG, PILL_BG.a * alpha))
	draw_rect(rect, Color(EDGE, EDGE.a * alpha), false, 1.0)


func _pill_cx(w: float, avoid_card: bool) -> float:
	var cx := size.x * 0.5
	if avoid_card:
		var max_right := CARD_X - 12.0
		if cx + w * 0.5 > max_right:
			cx = maxf(w * 0.5 + 12.0, max_right - w * 0.5)
	return cx


func _draw_title_pill(title: String, beta: String, avoid_card := false) -> void:
	var font := _font()
	var max_w := (CARD_X - 36.0) if avoid_card else minf(size.x - 160.0, 580.0)
	var t_str := _fit_text(title, max_w - 24.0, 14)
	var b_str := _fit_text(beta, max_w - 24.0, 11) if beta != "" else ""
	var tw := font.get_string_size(t_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var bw := font.get_string_size(b_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x if b_str != "" else 0.0
	var pw := clampf(maxf(tw, bw) + 24.0, 120.0, max_w)
	var ph := 34.0 if b_str != "" else 24.0
	var cx := _pill_cx(pw, avoid_card)
	# Positioned at y = 46..80, cleanly below FallsOverlay._tag (y = 10..38) and top-left strip (y = 10..44).
	var rect := Rect2(cx - pw * 0.5, 46.0, pw, ph)
	_draw_pill(rect)
	if b_str != "":
		_text(Vector2(cx, 61.0), t_str, INK, 14, true)
		_text(Vector2(cx, 75.0), b_str, Color(INK, 0.78), 11, true)
	else:
		_text(Vector2(cx, 63.0), t_str, INK, 14, true)


func _draw_said_pill(text: String, alpha: float, avoid_card := false) -> void:
	var font := _font()
	var max_w := (CARD_X - 36.0) if avoid_card else minf(size.x - 160.0, 580.0)
	var s := _fit_text(text, max_w - 20.0, 13)
	var tw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var pw := clampf(tw + 20.0, 100.0, max_w)
	var cx := _pill_cx(pw, avoid_card)
	# Positioned at y = 84..106, directly below the title/beta pill.
	var rect := Rect2(cx - pw * 0.5, 84.0, pw, 22.0)
	_draw_pill(rect, alpha)
	_text(Vector2(cx, 99.0), s, Color(INK, alpha), 13, true)


# ------------------------------------------------------------ crux moves

func _draw_card(n: Dictionary) -> void:
	var hip := session.pose.hip
	for s: Dictionary in n.get("spots", []):
		if str(s.kind) in CruxReader.SPECIALS or n.has("sent:" + str(s.id)):
			continue
		var r := CruxReader.rect_of(s)
		if hip.y < r.position.y - 2.5 or hip.y > r.end.y:
			continue
		var beta := ""
		if str(s.get("beta", "")) != "" and (session.mods.knows("beta") or session.mods.knows("route:" + session.route_id)):
			beta = str(s.beta)
		_draw_title_pill(str(s.name), beta, false)
		return


## True once the real climber art (thread 9) is in: it acts the tells out
## on the ghost itself, so these marks would double up.
func _art_shows_tells() -> bool:
	var p := get_parent()
	while p and not ("climber" in p):
		p = p.get_parent()
	var c: Object = p.get("climber") if p else null
	var script: Script = c.get_script() if c else null
	return script != null and not script.resource_path.contains("/stubs/")


## The tells on the ghost for a crux move that's off: drawn at the ghost's
## hips, feet and hands, so you see it before you commit. When real climber
## art is active, limb tells stand down but the dyno jump arc still draws.
func _draw_tells() -> void:
	var m := _move
	if m == null or m.to == null or (m.crux_id == "" and not m.has_tag("dyno")):
		return
	var u := metres()
	if m.crux_id != "" and not _art_shows_tells():
		var hip := at(m.to.hip)
		for tag in m.tags:
			if tag.begins_with("crux_miss:hip_x"):
				# Barn-door: the hips swing out and away.
				var dir := -1.0 if tag.ends_with("x1") else 1.0
				draw_arc(hip + Vector2(dir * 0.1 * u, 0), 0.32 * u, PI * 0.5 - dir * 0.2, PI * 0.5 + dir * 1.1, 10, Color(WARN, 0.7), 2.0)
			elif tag == "crux_miss:hip_y-1":
				draw_line(hip + Vector2(-0.15 * u, -0.1 * u), hip + Vector2(0.15 * u, -0.1 * u), Color(WARN, 0.6), 2.0)
			elif tag == "crux_miss:hip_y1":
				draw_line(hip + Vector2(-0.15 * u, 0.12 * u), hip + Vector2(0.15 * u, 0.12 * u), Color(WARN, 0.6), 2.0)
			elif tag.begins_with("crux_miss:foot"):
				for f: StringName in [&"lf", &"rf"]:
					var l: V2Limb = m.to.limb(f)
					if l.kind != &"hold":
						var p := at(l.pos)
						for i in 3:
							draw_line(p + Vector2(-5 + i * 5, 2), p + Vector2(-8 + i * 5, 9), Color(WARN, 0.7), 1.5)
			elif tag.begins_with("crux_miss:hand"):
				var l: V2Limb = m.to.limb(m.hand)
				var p := at(l.pos)
				draw_line(p + Vector2(-5, -5), p + Vector2(5, 5), Color(WARN, 0.8), 2.0)
				draw_line(p + Vector2(-5, 5), p + Vector2(5, -5), Color(WARN, 0.8), 2.0)
	if m.has_tag("dyno"):
		var h := session.wall.hold(m.hold_id)
		if h:
			var a := at(m.from.limb(m.hand).pos if m.from else m.to.hip)
			var b := at(h.pos)
			var mid := (a + b) * 0.5 + Vector2(0, -0.4 * u)
			var prev := a
			for i in range(1, 11):
				var t := i / 10.0
				var q := a.lerp(mid, t).lerp(mid.lerp(b, t), t)
				if i % 2 == 0:
					draw_line(prev, q, GHOST, 1.5)
				prev = q


# ---------------------------------------------------------------- specials

func _special(sp: Dictionary) -> CruxSpecial:
	var kind_str := str(sp.get("kind", ""))
	var spot_dict: Dictionary = sp.get("spot", {})
	var spot_id := str(spot_dict.get("id", ""))
	if _cached_special != null and _cached_kind == kind_str and _cached_spot_id == spot_id:
		_cached_special.spot = spot_dict
		_cached_special.state = sp.get("state", {})
		return _cached_special
	var sys := session.sys.cruxes as CruxesV2
	if sys == null:
		return null
	_cached_special = sys.make_special(StringName(kind_str), spot_dict, sp.get("state", {}))
	_cached_kind = kind_str
	_cached_spot_id = spot_id
	return _cached_special


func _draw_special(sp: Dictionary) -> void:
	var special := _special(sp)
	if special == null:
		return
	var opts := special.options()
	var sel_idx := clampi(int(sp.get("sel", 0)), 0, maxi(0, opts.size() - 1))
	var chosen: Dictionary = opts[sel_idx] if not opts.is_empty() else {}
	var p := special.preview(chosen)
	match special.kind:
		&"swing":
			_draw_swing(special as SwingSpecial, chosen, p)
		&"nail":
			_draw_nail(special as NailSpecial, chosen)
		&"haul":
			_draw_haul(special as HaulSpecial)
		&"chimney", &"offwidth":
			_draw_worm(special as InchwormSpecial, chosen)
	_draw_title_pill(special.title(), "", true)
	_draw_special_card(special, opts, sel_idx, p)


func _special_status(s: CruxSpecial) -> String:
	var st := s.state
	match s.kind:
		&"swing":
			var sw := s as SwingSpecial
			if str(st.get("stage", "")) == "lower":
				return "Choose rope length to lower out"
			var extra := " · in reach!" if sw.in_reach(float(st.get("peak", 0.0))) else ""
			return "Rope %.0f m · Kicks %d%s" % [float(st.get("rope", 0.0)), int(st.get("kicks", 0)), extra]
		&"nail":
			var total := (st.get("scars", []) as Array).size()
			var idx := mini(int(st.get("scar", 0)) + 1, maxi(1, total))
			var pin: Dictionary = st.get("pin", {})
			if pin.is_empty():
				return "Scar %d / %d · Pick iron" % [idx, total]
			if bool(pin.get("stopped", false)):
				return "Scar %d / %d · Pin stopped" % [idx, total]
			if str(pin.get("fit", "")) == "snug" and float(pin.get("depth", 0.0)) >= CruxTuning.RING_DEPTH:
				return "Scar %d / %d · Ringing!" % [idx, total]
			return "Scar %d / %d · Taps %d/%d" % [idx, total, int(pin.get("taps", 0)), CruxTuning.MAX_TAPS]
		&"haul":
			var status := "Snagged!" if bool(st.get("stuck", false)) else "Haul line clear"
			return "Bag %.0f / %.0f m · %s" % [float(st.get("bag", 0.0)), float(st.get("height", 0.0)), status]
		&"chimney", &"offwidth":
			if str(st.get("stage", "")) == "side":
				var lean_word := "left" if float(st.get("lean", 0.0)) < 0.0 else "right"
				return "Wall leans %s · Pick side in" % lean_word
			var progress := maxf(0.0, float(st.get("upper", 0.0)) - float(st.get("bottom", 0.0)))
			var span := maxf(0.5, float(st.get("top", 1.0)) - float(st.get("bottom", 0.0)))
			return "Moving %s · %.1f / %.1f m" % [str(st.get("moving", "upper")), minf(progress, span), span]
	return ""


func _draw_special_card(special: CruxSpecial, opts: Array, sel_idx: int, preview_data: Dictionary) -> void:
	var font := _font()
	var x := CARD_X
	if size.x > 0.0 and x + CARD_W > size.x - 8.0:
		x = maxf(8.0, size.x - CARD_W - 12.0)
	var row_h := 22.0
	var max_visible := 7
	var visible_count := mini(opts.size(), max_visible)
	var say := str(preview_data.get("say", ""))
	var preview_h := 30.0 if say != "" else 0.0
	var header_h := 46.0
	var footer_h := 20.0
	var card_h := minf(CARD_MAX_H, header_h + visible_count * row_h + preview_h + footer_h + 10.0)
	var panel := Rect2(x, CARD_Y, CARD_W, card_h)
	draw_rect(panel.grow(2.0), Color(0, 0, 0, 0.35))
	draw_rect(panel, PANEL_BG)
	draw_rect(panel, EDGE, false, 1.0)
	var left := panel.position.x + 10.0
	var inner_w := CARD_W - 20.0
	# Header + concise status.
	draw_string(font, Vector2(left, panel.position.y + 19.0), _fit_text(special.title(), inner_w, 14), HORIZONTAL_ALIGNMENT_LEFT, inner_w, 14, INK)
	var status := _special_status(special)
	if status != "":
		draw_string(font, Vector2(left, panel.position.y + 35.0), _fit_text(status, inner_w, 11), HORIZONTAL_ALIGNMENT_LEFT, inner_w, 11, ACCENT if status.contains("!") else DIM)
	var y := panel.position.y + header_h - 4.0
	draw_line(Vector2(left, y), Vector2(panel.end.x - 10.0, y), EDGE, 1.0)
	y += 5.0
	# Visible slice of choices centered around sel_idx if > max_visible.
	var start_i := 0
	if opts.size() > max_visible:
		start_i = clampi(sel_idx - max_visible / 2, 0, opts.size() - max_visible)
	var end_i := mini(opts.size(), start_i + max_visible)
	for i in range(start_i, end_i):
		var o: Dictionary = opts[i]
		var is_sel := i == sel_idx
		var row_rect := Rect2(panel.position.x + 6.0, y, CARD_W - 12.0, row_h - 2.0)
		if is_sel:
			draw_rect(row_rect, SELECT_BG)
			draw_rect(Rect2(row_rect.position, Vector2(3.0, row_rect.size.y)), ACCENT)
		var label := _fit_text(str(o.get("label", "")), inner_w - 14.0, 12)
		var prefix := "▸ " if is_sel else "  "
		draw_string(font, Vector2(left + 2.0, y + 14.0), prefix + label, HORIZONTAL_ALIGNMENT_LEFT, inner_w, 12, INK if is_sel else Color(INK, 0.74))
		y += row_h
	# Preview line for the highlighted choice.
	if say != "":
		y += 2.0
		draw_line(Vector2(left, y), Vector2(panel.end.x - 10.0, y), EDGE, 1.0)
		draw_multiline_string(font, Vector2(left, y + 14.0), say, HORIZONTAL_ALIGNMENT_LEFT, inner_w, 11, 2, Color(INK, 0.85))
	# Compact controls footer inside card.
	var foot_y := panel.end.y - 7.0
	draw_string(font, Vector2(left, foot_y), Settings.key_text("↑↓ pick · Space do · V rest · E eat"), HORIZONTAL_ALIGNMENT_LEFT, inner_w, 10, DIM)


func _draw_swing(s: SwingSpecial, chosen: Dictionary, p: Dictionary) -> void:
	var st := s.state
	var pivot := V2Data.vec(st.pivot)
	var u := metres()
	draw_circle(at(pivot), 3.0, Color("bdb8ae"))
	for k: Dictionary in st.spots:
		var kp := at(V2Data.vec(k.pos))
		match str(k.footing):
			"wet":
				draw_line(kp + Vector2(0, -10), kp + Vector2(0, 12), Color(0.15, 0.2, 0.25, 0.7), 5.0)
			"polished":
				draw_line(kp + Vector2(-6, -3), kp + Vector2(6, 3), Color(1, 1, 1, 0.45), 2.0)
			"dirty":
				draw_circle(kp, 4.0, Color(0.35, 0.3, 0.2, 0.6))
			_:
				draw_line(kp + Vector2(-6, 0), kp + Vector2(6, 0), Color(0.95, 0.9, 0.8, 0.7), 2.0)
		if chosen.get("spot", "") == k.id:
			draw_arc(kp, 8.0, 0, TAU, 16, GHOST, 1.5)
	var target := Vector2(pivot.x + float(st.side) * float(st.d), float(V2Data.vec(st.target).y))
	draw_arc(at(target), 0.25 * u, 0, TAU, 16, Color(0.9, 0.8, 0.5, 0.35), 1.5)
	if st.stage == "lower":
		if p.has("land"):
			var land := V2Data.vec(p.land)
			_dashed(at(pivot), at(land), GHOST)
			draw_circle(at(land), 4.0, GHOST)
		return
	# The rope to you, the arc you swing on, and the ghost of the next peak.
	draw_line(at(pivot), at(session.pose.hip + Vector2(0, 0.1)), Color("c8382e"), 2.0)
	var r := float(st.rope) * u
	var c := at(pivot)
	draw_arc(c, r, PI * 0.5 - 1.1, PI * 0.5 + 1.1, 32, Color(1, 1, 1, 0.12), 1.0)
	if p.has("pos"):
		var g := at(V2Data.vec(p.pos))
		_dashed(c, g, GHOST)
		draw_circle(g, 6.0, Color(GHOST, 0.35))
		draw_arc(g, 6.0, 0, TAU, 16, GHOST, 1.5)


func _draw_nail(s: NailSpecial, chosen: Dictionary) -> void:
	var st := s.state
	var u := metres()
	for i in (st.scars as Array).size():
		var sc: Dictionary = st.scars[i]
		var p := at(V2Data.vec(sc.pos))
		# A scar's gap shows its width; its length, how deep it goes.
		var w := clampf(1.5 + (float(sc.width) + 3.0) * 0.9, 1.0, 6.0)
		var len := 0.12 * u + 0.1 * u * float(sc.depth)
		draw_line(p + Vector2(0, -len * 0.5), p + Vector2(0, len * 0.5), Color(0.1, 0.08, 0.07, 0.9), w)
		if i == int(st.scar):
			draw_arc(p, len * 0.7, 0, TAU, 20, Color(GHOST, 0.4), 1.0)
	for pl: Dictionary in st.placed:
		_pin(at(V2Data.vec(pl.pos)), 1.0, Color("bdb8ae"))
	var pin: Dictionary = st.pin
	if not pin.is_empty() and int(st.scar) < (st.scars as Array).size():
		_pin(at(V2Data.vec(s.scar().pos)), float(pin.depth), Color("d8d4ca"))
	elif str(chosen.get("id", "")) == "pin" and int(st.scar) < (st.scars as Array).size():
		_pin(at(V2Data.vec(s.scar().pos)), 0.0, GHOST)


func _pin(p: Vector2, depth: float, col: Color) -> void:
	var out := (1.0 - depth) * 10.0 + 3.0
	draw_line(p, p + Vector2(out, 0), col, 2.0)
	draw_arc(p + Vector2(out + 3, 0), 3.0, 0, TAU, 10, col, 1.5)


func _draw_haul(s: HaulSpecial) -> void:
	var st := s.state
	var w := session.wall
	var u := metres()
	var anchor := at(w.top + Vector2(0, 0.2))
	var bag := at(Vector2(w.top.x + 0.3, w.start.y + float(st.bag)))
	for l: Dictionary in st.lips:
		var ly := at(Vector2(w.top.x, w.start.y + float(l.y)))
		var half := (0.3 + 0.35 * float(l.size)) * u
		draw_line(ly + Vector2(-half, 0), ly + Vector2(half, 0), Color(0.85, 0.8, 0.7, 0.8), 3.0 if float(l.size) < 2.0 else 6.0)
	draw_line(anchor, bag, Color("e8c050"), 1.5)
	draw_rect(Rect2(bag - Vector2(0.14, 0.0) * u, Vector2(0.28, 0.45) * u), Color("6a4a2a"))
	draw_rect(Rect2(bag - Vector2(0.14, 0.0) * u, Vector2(0.28, 0.45) * u), Color(0, 0, 0, 0.6), false, 1.0)
	if bool(st.stuck):
		draw_arc(bag + Vector2(0, 0.22 * u), 0.35 * u, 0, TAU, 20, Color(WARN, 0.6), 1.5)


func _draw_worm(s: InchwormSpecial, chosen: Dictionary) -> void:
	var st := s.state
	var u := metres()
	var x := float(st.x)
	var bottom := float(st.bottom)
	var top := float(st.top)
	var span := maxf(0.5, top - bottom)
	var lean := float(st.get("lean", 0.0))
	var lean_at := func(yy: float) -> float:
		return lean * ((yy - bottom) / span) * 0.45
	var y := bottom - 0.5
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	while y <= top + 0.8:
		var half := clampf(s.width_at(y) * 0.045, 0.12, 0.7)
		var cx := x + float(lean_at.call(y))
		left.append(at(Vector2(cx - half, y)))
		right.append(at(Vector2(cx + half, y)))
		y += 0.1
	# Subtle recessed dark slot fill between the tilted walls.
	if left.size() >= 2:
		var poly := PackedVector2Array()
		poly.append_array(left)
		for i in range(right.size() - 1, -1, -1):
			poly.append(right[i])
		draw_colored_polygon(poly, Color(0.05, 0.04, 0.04, 0.32))
	draw_polyline(left, Color(0.12, 0.1, 0.09, 0.9), 3.0)
	draw_polyline(right, Color(0.12, 0.1, 0.09, 0.9), 3.0)
	# Subtle lean arrow & label so "Left side in" vs "Right side in" is readable.
	if lean != 0.0:
		var arrow_y := bottom + minf(0.75, span * 0.3)
		var base_p := at(Vector2(x + float(lean_at.call(arrow_y)), arrow_y))
		var tip_p := base_p + Vector2(lean * 26.0, -14.0)
		var col := Color(ACCENT, 0.9 if str(st.get("stage", "")) == "side" else 0.5)
		draw_line(base_p, tip_p, col, 2.0)
		var dir := (tip_p - base_p).normalized()
		var perp := Vector2(-dir.y, dir.x)
		draw_line(tip_p, tip_p - dir * 7.0 + perp * 4.5, col, 2.0)
		draw_line(tip_p, tip_p - dir * 7.0 - perp * 4.5, col, 2.0)
		var lean_label := "← leans left" if lean < 0.0 else "leans right →"
		_text(tip_p + Vector2(lean * 6.0, -6.0), lean_label, col, 11, true)
	for half_name: String in ["upper", "lower"]:
		var hy := float(st[half_name])
		draw_circle(at(Vector2(x + float(lean_at.call(hy)), hy)), 4.0, ACCENT if half_name == st.moving else Color("bdb8ae"))
	if str(chosen.get("id", "")) == "shuffle":
		var cy := float(chosen.y)
		draw_arc(at(Vector2(x + float(lean_at.call(cy)), cy)), 0.18 * u, 0, TAU, 16, GHOST, 1.5)


func _dashed(a: Vector2, b: Vector2, col: Color) -> void:
	var n := maxi(2, int(a.distance_to(b) / 8.0))
	for i in n:
		if i % 2 == 0:
			draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), col, 1.5)
