class_name TradGearOverlay
extends Control
## The trad-gear view on the v2 climbing screen (thread 6): while the place
## phase is open, a close look into the crack (the wall's own granite at the
## crack's true width, the gear in it, never a hand) and your harness along
## the bottom. Nothing here grades a piece: no bar, number or colour code.
## You read the lobes and the nut the way you would on the rock, so every
## sit has its own look: lobes folded down the stem, biting on the middle of
## their curve, or stood open on their tips; a nut square in a pinch or
## cocked on a crystal.
## It only reads the session and the place phase; it never changes them.

const ROCK_SHADER := preload("res://scripts/climb/v2/gear/crack_view.gdshader")
const PANEL := Rect2(704, 64, 240, 300)
const LINES := 4
const VIEW_AT := Vector2(8, 8)
const VIEW := Vector2(224, 200)
## Inside the panel: pixels per mm across for a hand crack, and pixels per
## metre up the crack.
const PX_MM := 1.65
const PX_M := 300.0
## The harness strip: the gear's height in a slot, and pixels per mm of the gear hanging in it.
const STRIP_H := 40.0
## The strip keeps off the pump card at the bottom left.
const STRIP_LEFT := 216.0
const STRIP_PX_MM := 0.3
## Seconds: a piece goes in with its trigger pulled, then the lobes let go.
const IN_S := 0.16
const LET_GO_S := 0.1
const SLIDE_S := 0.42

const OLD_METAL := Color("6d6a5f")
const RUST := Color("8a4a2a")

var gear: TradGear
var _t := 0.0
## The cream card behind the view (a child, so the rock can sit between it and
## what this node draws).
var _card := Panel.new()
var _rock := ColorRect.new()
var _mat := ShaderMaterial.new()
var _ramp_key := ""
## What the view is easing toward: the crack's middle, the scale, the spot.
var _cx := 0.0
var _px_mm := PX_MM
var _spot := Vector2.ZERO
var _crack_id := "?"
## Half-widths of the crack down the view, pixels (as the shader draws them).
var _halves := PackedFloat32Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = get_viewport_rect().size if get_viewport() else Vector2(960, 540)
	_card.add_theme_stylebox_override("panel", ClimbInk.card(0.0, 0.0))
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.show_behind_parent = true
	add_child(_card)
	_mat.shader = ROCK_SHADER
	_rock.material = _mat
	_rock.size = VIEW
	_rock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rock.show_behind_parent = true
	add_child(_rock)
	_halves.resize(41)


func _process(delta: float) -> void:
	_t += delta
	var ph := _phase()
	visible = ph != null
	if ph == null:
		_crack_id = "?"
		return
	_ease_view(ph, delta)
	queue_redraw()


func _phase() -> TradGear.PlacePhase:
	if gear == null or gear.session == null or gear.session.phase != &"place":
		return null
	return gear.place_phase


# --------------------------------------------------------------- the view

## What the view looks at: {crack, at, piece (your own), booty}.
func _subject(ph: TradGear.PlacePhase) -> Dictionary:
	var s := gear.session
	var e := ph.current()
	var out := {"crack": s.wall.crack(ph.crack_id), "at": ph.at, "piece": null, "booty": {}}
	match str(e.get("type", "")):
		"booty":
			for b in gear.booty_in_reach():
				if b.id == e.id:
					out.booty = b
					out.at = V2Data.vec(b.pos)
					var c := s.wall.crack(str(b.get("crack", "")))
					out.crack = c if c else out.crack
		"own":
			var p := s.piece(str(e.id))
			out.piece = p
			if p:
				out.at = p.pos
				out.crack = s.wall.crack(p.crack_id)
		"pin":
			var p := s.piece(str(e.id))
			out.crack = null
			if p:
				out.at = p.pos
	return out


func _ease_view(ph: TradGear.PlacePhase, delta: float) -> void:
	var sub := _subject(ph)
	var crack: V2Crack = sub.crack
	var want := _layout(ph, crack, sub.at)
	var key := "%s:%s" % [crack.id if crack else "-", str(ph.current().get("type", ""))]
	if key != _crack_id:
		_crack_id = key
		_cx = want.cx
		_px_mm = want.px_mm
		_spot = sub.at
	else:
		var k := 1.0 - exp(-14.0 * delta)
		_cx = lerpf(_cx, want.cx, k)
		_px_mm = lerpf(_px_mm, want.px_mm, k)
		_spot = _spot.lerp(sub.at, k)
	var last := _halves.size() - 1
	for i in _halves.size():
		var half := 0.0
		if crack and crack.points.size() > 1:
			var wy := _spot.y + (VIEW.y * 0.5 - VIEW.y * i / last) / PX_M
			# A crack only runs where it runs: past its ends the rock closes.
			var past := maxf(crack.points[0].y - wy, wy - crack.points[crack.points.size() - 1].y)
			half = TradGear.mm(crack.width_near(Vector2(_spot.x, wy))) * _px_mm * 0.5 * clampf(1.0 - past / 0.03, 0.0, 1.0)
			# A flake gives a little as the lobes push.
			if crack.kind == &"flake" and ph.reading.get("kind", "") == "cam" and ph.reading.get("fits", false):
				half += 1.5 * smoothstep(IN_S, IN_S + LET_GO_S, ph.since)
		_halves[i] = half
	_light(crack)


## The scale and the crack's place in the view: middle once a piece is in it,
## moved over while one is held up beside it, so both fit at the same scale.
func _layout(ph: TradGear.PlacePhase, crack: V2Crack, at: Vector2) -> Dictionary:
	if crack == null:
		return {"cx": VIEW.x * 0.5, "px_mm": PX_MM}
	var crack_mm := TradGear.mm(crack.width_near(at))
	# Thin cracks a little closer, offwidths a little further back.
	var px_mm := PX_MM * pow(41.0 / maxf(crack_mm, 8.0), 0.35)
	var it := _item(ph)
	if it.is_empty():
		return {"cx": VIEW.x * 0.5, "px_mm": px_mm}
	var piece_mm := _piece_mm(it)
	px_mm = minf(px_mm, (VIEW.x - 40.0) / (crack_mm + piece_mm))
	if _offered(ph, it):
		return {"cx": VIEW.x * 0.5, "px_mm": px_mm}
	return {"cx": VIEW.x * 0.5 - (piece_mm * px_mm + 12.0) * 0.5, "px_mm": px_mm}


func _item(ph: TradGear.PlacePhase) -> Dictionary:
	var e := ph.current()
	return gear.session.rack.item(str(e.id)) if str(e.get("type", "")) == "item" else {}


func _offered(ph: TradGear.PlacePhase, it: Dictionary) -> bool:
	return not ph.reading.is_empty() and str(ph.reading.get("item", "")) == str(it.get("id", "?"))


## How wide a piece is in the hand, mm: a cam at rest, a nut's body.
static func _piece_mm(it: Dictionary) -> float:
	if str(it.kind) == "cam":
		var r := TradGear.cam_range(float(it.width_min))
		return lerpf(r.x, r.y, 0.8)
	return (TradGear.mm(float(it.width_min)) + TradGear.mm(float(it.width_max))) * 0.5


func _light(crack: V2Crack) -> void:
	var s := gear.session
	var director := gear.place_phase.director if gear.place_phase else null
	var hour := ClimbLookLive.force_hour if ClimbLookLive.force_hour >= 0.0 else (director.hour() if director else 10.0)
	var night := ClimbLookLive.night_at(hour)
	var rock := s.wall.rock if s.wall.rock != "" else str(ClimbProfiles.get_profile(s.route_id).get("rock", "apron"))
	var key := "%s:%d" % [rock, roundi(hour * 4.0)]
	if key != _ramp_key:
		_ramp_key = key
		# By night you see it by headlamp, which shows the rock as it is.
		var ramp: Array = ClimbRock.colors(rock, ClimbSky.palette(12.0 if night > 0.5 else hour)).ramp
		var tones := PackedVector3Array()
		for col: Color in ramp:
			tones.append(Vector3(col.r, col.g, col.b))
		_mat.set_shader_parameter("ramp", tones)
		_mat.set_shader_parameter("ramp_count", tones.size())
	_mat.set_shader_parameter("size", VIEW)
	_mat.set_shader_parameter("halves", _halves)
	_mat.set_shader_parameter("centre_x", _cx)
	_mat.set_shader_parameter("slide", -_spot.y * PX_M)
	_mat.set_shader_parameter("lip", 5.0 + 20.0 * (crack.flare if crack else 0.0))
	_mat.set_shader_parameter("sun", Vector2(0.6, 0.8) if night > 0.5 else ClimbLookLive.sun_at(hour).travel)
	_mat.set_shader_parameter("lamp", night)
	_mat.set_shader_parameter("murk", 1.0 if gear.place_phase and gear.place_phase.reading.get("murky", false) else 0.0)
	_mat.set_shader_parameter("seed", float(absi(hash(crack.id if crack else "-")) % 97) * 0.01)


# ----------------------------------------------------------------- drawing

func _draw() -> void:
	var ph := _phase()
	if ph == null or ph.director == null:
		return
	var s := gear.session
	var font := get_theme_default_font()
	if font == null:
		font = ThemeDB.fallback_font
	var shake := Vector2.ZERO
	if not ph.entries.is_empty() and gear.next_try_feel(ph.at) == "last":
		shake = (Vector2(sin(_t * 41.0), cos(_t * 37.0)) * 1.6).round()
	var row := UiText.px(17.0)
	var panel := Rect2(PANEL.position + shake, Vector2(PANEL.size.x, VIEW_AT.y + VIEW.y + 10.0 + row * (LINES + 1.2)))
	var view := Rect2(panel.position + VIEW_AT, VIEW)
	_rock.position = view.position
	_card.position = panel.position
	_card.size = panel.size
	draw_rect(view.grow(1), ClimbInk.OUTLINE, false, 2.0)
	var sub := _subject(ph)
	var e := ph.current()
	if sub.crack:
		_draw_pinches(view, sub.crack)
		_draw_stuck(view, ph, sub)
		_draw_set_gear(view, sub)
	match str(e.get("type", "")):
		"item":
			if sub.crack:
				_draw_item(view, ph)
		"pin":
			_draw_pin(view, s.piece(str(e.id)), ph)
	# What you see, in words.
	var title := _entry_title(e, ph)
	var tag := _entry_color(e)
	var line := panel.position + Vector2(10, VIEW_AT.y + VIEW.y + 5.0 + font.get_ascent(ClimbInk.BODY))
	draw_rect(Rect2(line + Vector2(0, -11), Vector2(6, 12)), ClimbInk.OUTLINE)
	draw_rect(Rect2(line + Vector2(1, -10), Vector2(4, 10)), tag)
	draw_string(font, line + Vector2(12, 0), title, HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 32, ClimbInk.BODY, ClimbInk.HEADING)
	var note := str(ph.reading.get("note", "")) if not ph.reading.is_empty() else _before_offer_line(e)
	draw_multiline_string(font, line + Vector2(0, row * 1.2), note, HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - 20, ClimbInk.SMALL, LINES, ClimbInk.TEXT)
	_draw_strip(ph, font)


func _entry_color(e: Dictionary) -> Color:
	match str(e.get("type", "")):
		"item":
			return GearArt.item_color(gear.session.rack.item(str(e.id)))
		"own":
			var p := gear.session.piece(str(e.id))
			return GearArt.item_color(gear.session.rack.item(p.gear_id)) if p else OLD_METAL
		"pin":
			return RUST
	return OLD_METAL


func _entry_title(e: Dictionary, ph: TradGear.PlacePhase = null) -> String:
	match str(e.get("type", "")):
		"pin":
			return "An old fixed pin"
		"booty":
			for b in gear.booty_in_reach():
				if b.id == e.id:
					return "Stuck: " + str(b.name)
			return "A stuck piece"
		"own":
			var p := gear.session.piece(str(e.id))
			return "Yours: " + (gear.piece_name(p) if p else "")
		"item":
			var it := gear.session.rack.item(str(e.id))
			return str(it.get("name", e.id))
	if ph and ph.reading.get("freed", false):
		return "Booty freed!"
	return ""


func _before_offer_line(e: Dictionary) -> String:
	match str(e.get("type", "")):
		"pin":
			return "Somebody hammered it in years ago. A tug tells you more."
		"booty":
			return "Somebody left this behind. Worth a try to work it free."
		"own":
			var p := gear.session.piece(str(e.id))
			var last := p != null and gear.session.rope.top_piece() == p.id
			return (str(gear.look_at(p).note) if p else "") + (" It's the top piece on your rope." if last else "")
		"item":
			return "Held up beside the crack. Offer it to see how it sits."
	return ""


func _px_y(view: Rect2, y: float) -> float:
	return view.position.y + view.size.y * 0.5 - (y - _spot.y) * PX_M


func _half_at(view: Rect2, y: float) -> float:
	var f := clampf((y - view.position.y) / view.size.y, 0.0, 1.0) * (_halves.size() - 1)
	var i := mini(int(f), _halves.size() - 2)
	return lerpf(_halves[i], _halves[i + 1], f - i)


## What a mentor taught you to spot: where the crack pinches.
func _draw_pinches(view: Rect2, crack: V2Crack) -> void:
	if not gear.session.mods.knows("constrictions"):
		return
	for i in crack.constrictions:
		if i >= crack.points.size():
			continue
		var py := _px_y(view, crack.points[i].y)
		if py <= view.position.y + 4 or py >= view.end.y - 4:
			continue
		var half := _half_at(view, py)
		var glint := Color(1, 1, 0.9, 0.45 + 0.45 * (0.5 + 0.5 * sin(_t * 3.0 + i)))
		var cx := view.position.x + _cx
		for side: float in [-1.0, 1.0]:
			draw_rect(Rect2(cx + side * (half + 3.0) - 3.0, py - 1, 6, 2), glint)


## Other people's gear, stuck in this crack.
func _draw_stuck(view: Rect2, ph: TradGear.PlacePhase, sub: Dictionary) -> void:
	for b in gear.booty_in_reach():
		if b.crack != sub.crack.id:
			continue
		var py := _px_y(view, V2Data.vec(b.pos).y)
		if py < view.position.y + 12 or py > view.end.y - 12:
			continue
		var chosen: bool = str((sub.booty as Dictionary).get("id", "")) == str(b.id)
		var wiggle := 0.0
		if chosen and ph.reading.get("booty", "") == b.id:
			wiggle = sin(ph.since * 22.0) * 0.12 * maxf(0.0, 1.0 - ph.since / 0.8)
		var half := maxf(6.0, _half_at(view, py))
		GearArt.cam(self, Vector2(view.position.x + _cx, py), half, half * 0.95, half * 1.6, Color("9a8e74") if chosen else OLD_METAL,
			{"tilt": wiggle, "stem": 48.0, "shade": 0.15 if chosen else 0.45})


## Your own pieces already in this crack; the one you're looking at is bright.
func _draw_set_gear(view: Rect2, sub: Dictionary) -> void:
	for p: V2Piece in gear.session.pieces.values():
		if p.popped or p.crack_id != sub.crack.id:
			continue
		var py := _px_y(view, p.pos.y)
		if py < view.position.y + 10 or py > view.end.y - 6:
			continue
		var it := gear.session.rack.item(p.gear_id)
		var shade := 0.0 if sub.piece == p else 0.4
		var tilt := 0.0
		if p.tags.has("tugged"):
			tilt = 0.4 * _tug_side(p)
		if p.kind == &"cam":
			var r := TradGear.cam_range(float(it.get("width_min", p.width))) * _px_mm * 0.5
			GearArt.cam(self, Vector2(view.position.x + _cx, py), _half_at(view, py), r.x, r.y, GearArt.item_color(it),
				{"tilt": tilt * 0.6, "stem": _stem_room(view, py), "shade": shade})
		elif p.kind == &"nut":
			var lift := 6.0 if p.tags.has("tugged") else 0.0
			var cock := 0.22 if p.tags.has("shallow") else 0.0
			GearArt.nut(self, Vector2(view.position.x + _cx, py - lift), _nut_px(view, it, py), GearArt.item_color(it),
				{"tilt": tilt * 0.5 + cock, "wire": minf(40.0, _stem_room(view, py)), "shade": shade, "offset": p.tags.has("offset")})


## Which way the rope drew a piece: toward where it runs next.
func _tug_side(p: V2Piece) -> float:
	return -1.0 if gear.session.pose.tie_in().x > p.pos.x else 1.0


## Stem length that keeps the thumb loop inside the view.
func _stem_room(view: Rect2, py: float) -> float:
	return clampf(view.end.y - py - 18.0, 8.0, 58.0)


func _nut_px(view: Rect2, it: Dictionary, y: float) -> float:
	return minf(_piece_mm(it) * _px_mm, maxf(6.0, _half_at(view, y) * 2.0 + 3.0))


# ----------------------------------------------------------- the piece itself

func _draw_item(view: Rect2, ph: TradGear.PlacePhase) -> void:
	var it := _item(ph)
	if it.is_empty():
		return
	var mid := Vector2(view.position.x + _cx, view.position.y + view.size.y * 0.5)
	var crack_half := _half_at(view, mid.y)
	var beside := Vector2(mid.x + maxf(crack_half, 4.0) + 12.0 + _piece_mm(it) * _px_mm * 0.5, mid.y)
	beside.y += sin(_t * 1.7) * 1.2
	if str(it.kind) == "cam":
		_draw_cam_try(view, ph, it, mid, beside, crack_half)
	else:
		_draw_nut_try(view, ph, it, mid, beside)


func _draw_cam_try(view: Rect2, ph: TradGear.PlacePhase, it: Dictionary, mid: Vector2, beside: Vector2, crack_half: float) -> void:
	var color := GearArt.item_color(it)
	var r := TradGear.cam_range(float(it.width_min)) * _px_mm * 0.5
	if not _offered(ph, it):
		GearArt.cam(self, beside, lerpf(r.x, r.y, 0.8), r.x, r.y, color)
		return
	var t := ph.since
	var state := str(ph.reading.get("state", ""))
	if state == "tight":
		# Trigger all the way back, and still it bumps on the lip.
		var bump := absf(sin(t * 9.0)) * 5.0 * maxf(0.0, 1.0 - t / 0.9)
		var at := Vector2(mid.x + crack_half + r.x * 0.55 + bump, mid.y)
		GearArt.cam(self, beside.lerp(at, minf(1.0, t / IN_S)), r.x, r.x, r.y, color, {"tilt": 0.12})
		return
	if t < IN_S:
		GearArt.cam(self, beside.lerp(mid, t / IN_S), r.x, r.x, r.y, color)
		return
	var go := clampf((t - IN_S) / LET_GO_S, 0.0, 1.0)
	if state == "out":
		# Wide open and touching nothing: it swings, then drops on its sling.
		var drop := clampf((t - IN_S - LET_GO_S) * 1.6, 0.0, 1.0)
		var at := mid + Vector2(-(crack_half - r.y) * 0.8 * drop, 34.0 * drop * drop)
		GearArt.cam(self, at, lerpf(r.x, r.y, go), r.x, r.y, color, {"tilt": 0.55 * drop + sin(t * 7.0) * 0.08 * (1.0 - drop), "stem": 44.0})
		return
	var tilt := 0.0
	if ph.reading.get("walks", false):
		tilt = sin(t * 11.0) * 0.16 * maxf(0.0, 1.0 - t / 1.8) + 0.07
	elif state == "tipped":
		# On its tips it never quite settles.
		tilt = sin(t * 5.0) * 0.05 + 0.04
	GearArt.cam(self, mid, lerpf(r.x, maxf(crack_half, r.x), go), r.x, r.y, color, {"tilt": tilt})
	if go >= 1.0:
		_grit(view, mid, crack_half, t - IN_S - LET_GO_S, 9 if state == "tipped" or ph.reading.get("walks", false) else 4)


func _draw_nut_try(view: Rect2, ph: TradGear.PlacePhase, it: Dictionary, mid: Vector2, beside: Vector2) -> void:
	var color := GearArt.item_color(it)
	var o := {"offset": str(it.kind) == "offset"}
	var w := _piece_mm(it) * _px_mm
	if not _offered(ph, it):
		GearArt.nut(self, beside, w, color, o)
		return
	var t := ph.since
	var state := str(ph.reading.get("state", ""))
	if state == "tight":
		var bump := absf(sin(t * 9.0)) * 5.0 * maxf(0.0, 1.0 - t / 0.9)
		o.tilt = -0.15
		GearArt.nut(self, beside.lerp(Vector2(mid.x + _half_at(view, mid.y) + w * 0.4 + bump, mid.y), minf(1.0, t / IN_S)), w, color, o)
		return
	if t < IN_S:
		GearArt.nut(self, beside.lerp(mid, t / IN_S), minf(w, _nut_px(view, it, mid.y)), color, o)
		return
	var stop := V2Data.vec(ph.reading.get("stop", [_spot.x, _spot.y]))
	var gone := state == "through" or state == "flare"
	var to_y := view.end.y + 60.0 if gone else _px_y(view, stop.y)
	var f := clampf((t - IN_S) / SLIDE_S, 0.0, 1.0)
	var y := lerpf(mid.y, to_y, f * f)
	if y > view.end.y - 4.0:
		if not gone:
			# It caught below the picture: only the top of the crack shows.
			draw_colored_polygon(PackedVector2Array([Vector2(mid.x - 5, view.end.y - 14), Vector2(mid.x + 5, view.end.y - 14), Vector2(mid.x, view.end.y - 6)]), color)
		else:
			# Fished back out, in your hand again.
			GearArt.nut(self, beside, w, color, {"offset": o.offset})
		return
	var after := t - IN_S - SLIDE_S
	if state == "shallow" and f >= 1.0:
		# Cocked on one corner; it rocks when you let go.
		o.tilt = 0.24 + sin(after * 12.0) * 0.12 * maxf(0.0, 1.0 - after)
	elif gone:
		o.tilt = sin(t * 18.0) * 0.12
	o.wire = minf(44.0, maxf(4.0, view.end.y - y - 24.0))
	GearArt.nut(self, Vector2(mid.x, y), _nut_px(view, it, y), color, o)
	if f >= 1.0:
		_grit(view, Vector2(mid.x, y), _half_at(view, y), after, 9 if state == "shallow" else 3)


## Crumbs knocked off the edges as a piece bites: more when it bites on less.
func _grit(view: Rect2, at: Vector2, half: float, age: float, n: int) -> void:
	if age < 0.0 or age > 0.7:
		return
	for i in n:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := at + Vector2(side * (half - 2.0 - (i * 7 % 5)) - side * age * (6 + i * 5 % 13), age * age * 340.0 + age * (i * 11 % 17))
		if view.grow(-3).has_point(p):
			draw_rect(Rect2(p.round(), Vector2(2, 2)), Color(0.86, 0.82, 0.74, 1.0 - age / 0.7))


func _draw_pin(view: Rect2, p: V2Piece, ph: TradGear.PlacePhase) -> void:
	var c := view.get_center()
	var rusty := p != null and p.tags.has("rusty")
	var steel := RUST if rusty else Color("8d929c")
	var give := 0.0
	if p and ph.reading.get("piece", "") == p.id:
		# The tug: a loose pin nods, a sound one doesn't.
		give = (0.2 if p.quality < 0.35 else (0.07 if p.quality < 0.6 else 0.0)) * sin(ph.since * 14.0) * maxf(0.0, 1.0 - ph.since / 0.9)
	if rusty:
		for i in 7:
			draw_rect(Rect2(c + Vector2(-6 + i * 4, 12), Vector2(2, 26 + (i * 13) % 31)), Color(0.5, 0.26, 0.14, 0.32))
	# The seam it was driven into, then the eye and the ring through it.
	draw_line(c + Vector2(-90, 6), c + Vector2(14, -1), Color("1c1a1e"), 4.0)
	draw_line(c + Vector2(14, -1), c + Vector2(80, -5), Color("2a262a"), 2.0)
	draw_set_transform(c, give, Vector2.ONE)
	draw_rect(Rect2(-30, -5, 44, 9), steel.darkened(0.35))
	draw_rect(Rect2(-30, -5, 44, 3), steel.lightened(0.2))
	draw_rect(Rect2(8, -13, 15, 28), steel.darkened(0.25))
	draw_rect(Rect2(8, -13, 12, 25), steel)
	draw_rect(Rect2(8, -13, 12, 2), steel.lightened(0.35))
	draw_circle(Vector2(14, 5), 4.0, Color("1c1a1e"))
	draw_arc(Vector2(15, 18), 12.0, 0.0, TAU, 20, steel.darkened(0.45), 5.0)
	draw_arc(Vector2(15, 18), 12.0, 0.0, TAU, 20, steel.lightened(0.1), 2.0)
	draw_set_transform(Vector2.ZERO)


# -------------------------------------------------------------- the harness

## The harness strip's height at the chosen Text size (the other corner cards
## keep clear of it).
static func strip_height() -> float:
	return STRIP_H + UiText.px(15.0) + 14.0


## Your rack as it hangs: every piece at its own size on its own sling, one
## behind another when you carry more than one. Then what's in the rock here.
func _draw_strip(ph: TradGear.PlacePhase, font: Font) -> void:
	var n := ph.entries.size()
	if n == 0:
		return
	var gap := 4.0 if n <= 16 else 3.0
	var room := maxf(64.0, size.x - STRIP_LEFT - 28.0)
	var slot_w := maxf(28.0, minf(62.0, floorf((room - gap * maxf(0, n - 1)) / float(n))))
	var inner := n * slot_w + maxf(0, n - 1) * gap
	var tall := strip_height() - 14.0
	var box := Rect2(roundf(maxf(STRIP_LEFT, (size.x - inner - 16.0) * 0.5)), size.y - ClimbInk.foot() - tall - 14.0, inner + 16.0, tall + 14.0)
	ClimbInk.draw_card(self, box)
	# The gear loop it all hangs from.
	draw_rect(Rect2(box.position + Vector2(5, 6), Vector2(box.size.x - 10, 3)), Color("8a5a34"))
	draw_rect(Rect2(box.position + Vector2(5, 6), Vector2(box.size.x - 10, 1)), Color("b98250"))
	for i in n:
		var e: Dictionary = ph.entries[i]
		var r := Rect2(box.position + Vector2(8 + i * (slot_w + gap), 7), Vector2(slot_w, tall))
		var chosen := i == ph.index
		if chosen:
			draw_rect(r, ClimbInk.ROW)
		var label := ""
		var count := 0
		var hook := r.position + Vector2(roundf(slot_w * 0.5), 2)
		if chosen:
			hook.y += roundf(1.0 + sin(_t * 4.0))
		match str(e.type):
			"item":
				var it := gear.session.rack.item(str(e.id))
				label = gear.size_label(str(e.id))
				count = int(it.get("count", 0))
				for k in range(mini(count, 3) - 1, -1, -1):
					_hang(hook + Vector2(k * 5 - (mini(count, 3) - 1) * 2.5, -k), it, 0.3 * k + (0.0 if chosen else 0.12))
			"own":
				var p := gear.session.piece(str(e.id))
				label = "take back"
				if p:
					_hang(hook, gear.session.rack.item(p.gear_id), 0.45)
			"pin":
				label = "old pin"
				draw_rect(Rect2(hook + Vector2(-8, 8), Vector2(12, 4)), RUST)
				draw_arc(hook + Vector2(6, 16), 5.0, 0, TAU, 12, RUST.lightened(0.15), 2.0)
			"booty":
				label = "stuck"
				GearArt.cam(self, hook + Vector2(0, 22), 7.0, 5.0, 9.0, OLD_METAL, {"plain": true, "tilt": PI, "stem": 13.0})
		draw_string(font, r.position + Vector2(1, tall - 4), label, HORIZONTAL_ALIGNMENT_CENTER, slot_w - 2, _fit(font, label, slot_w - 2), ClimbInk.TEXT if chosen else ClimbInk.DIM)
		if count > 1:
			draw_string(font, r.position + Vector2(2, 14), "x%d" % count, HORIZONTAL_ALIGNMENT_RIGHT, slot_w - 5, _fit(font, "x%d" % count, slot_w * 0.4), ClimbInk.TEXT)
		if chosen:
			draw_rect(r.grow(1), ClimbInk.OAK, false, 2.0)


## The biggest font size, up to SMALL, that [param text] fits [param width] in.
static func _fit(font: Font, text: String, width: float) -> int:
	var font_size := ClimbInk.SMALL
	while font_size > 9 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		font_size -= 1
	return font_size


## One piece of rack item [param it] hanging lobes-down from [param hook].
func _hang(hook: Vector2, it: Dictionary, shade: float) -> void:
	var color := GearArt.item_color(it)
	match str(it.get("kind", "")):
		"cam":
			var r := TradGear.cam_range(float(it.width_min)) * STRIP_PX_MM * 0.5
			GearArt.cam(self, hook + Vector2(0, 21), lerpf(r.x, r.y, 0.75), r.x, r.y, color, {"plain": true, "tilt": PI, "stem": 13.0, "shade": shade})
		"nut", "offset":
			GearArt.nut(self, hook + Vector2(0, 22), _piece_mm(it) * STRIP_PX_MM, color, {"plain": true, "tilt": PI, "wire": 13.0, "shade": shade, "offset": str(it.kind) == "offset"})
		_:
			GearArt.webbing(self, hook, hook + Vector2(0, 24), 3.0, Color("3a8ad0"))
