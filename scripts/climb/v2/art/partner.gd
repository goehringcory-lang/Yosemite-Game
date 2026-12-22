class_name ClimbPartnerView
extends Node2D
## Your belay partner on the wall: the person the route card names, drawn
## with the climber's own rig and painter so the two of you belong to one
## picture. They stand at the foot of the climb (or on the ledge, or hang in
## the slings where there isn't one), look up at you, pay out rope as you
## move, get pulled off their feet when they catch you, climb up to join you
## at each belay, and throw their arms up at the last one.
##
## A child of [ClimberArt], under the climber and over the rope, which it
## gives a place to run from ([method rope_from]). It reads the session and
## the bus and never changes either; nothing waits on it.

const L = preload("res://scripts/climb/v2/art/climber_style.gd")
## How far beside the rope's start they belay, metres (more if you start
## the pitch leaning their way).
const BESIDE := 0.95
## Hip height standing (above the feet) and hanging (above the stance).
const STAND := ClimbV2.LEG_M + 0.045
const HANG := 0.8
## Bake canvas, metres, and where the hips sit in it (from the top left).
const BAKE_M := Vector2(2.0, 2.8)
const BAKE_HIP := Vector2(0.5, 0.58)
## Following: how far below the belay they come into it, and seconds to climb up.
const FOLLOW_M := 2.4
const FOLLOW_TIME := 3.2
## A catch lifts them this much, plus this much a metre of fall, up to a limit.
const LIFT := 0.1
const LIFT_PER_M := 0.05
const LIFT_MAX := 0.5
## Seconds a pay-out of rope and a cheer last.
const PAY_TIME := 0.6
const CHEER_TIME := 6.0
## Window pixels past the screen's edge that still count as in view.
const SPARE := 200.0
const STEEL := Color("c4c2bc")
const STEEL_DARK := Color("6e6c68")
const SLING := Color("6f5aa6")

var session: ClimbSession
## Who it is (ClimbProfiles.belayer_look); empty on a route with no partner.
var look := {}
var rig := ClimberRig.new()
var painter := ClimberPainter.new()
var time := 0.0
## &"belay", &"follow" (climbing up to you) or &"cheer".
var mode := &"belay"

var _bake: SubViewport
var _canvas: _Canvas
var _sprite := Sprite2D.new()
var _shadow := Sprite2D.new()
var _density := 2
## How the stance they belay from is made: ground, ledge, tree, top or hanging.
var _stance := "ground"
var _side := 1.0
var _beside := BESIDE
var _mode_t := 0.0
var _pay_t := 9.0
var _pay_hand := 0
var _catch_wait := -1.0
var _catch_t := 9.0
var _catch_m := 0.0
var _hands := {}


class _Canvas extends Node2D:
	var painter: ClimberPainter
	var rig: ClimberRig

	func _draw() -> void:
		if painter and rig and not rig.tip.is_empty():
			painter.paint(self, rig)


func bind(p_session: ClimbSession) -> void:
	session = p_session
	var route := session.route
	look = ClimbProfiles.belayer_look(route) if route and not route.boulder else {}
	if str(look.get("id", "")) == "":
		look = {}
		return
	painter.style = ClimberStyle.for_person(look)
	painter.rack = {"cams": [], "draws": 0, "nuts": 0, "slings": 1}
	painter.chalk = {&"lh": 0.0, &"rh": 0.0}
	var bus := session.bus
	bus.pitch_started.connect(func(_p: int) -> void: _settle_in())
	bus.phase_changed.connect(_on_phase_changed)
	bus.move_committed.connect(func(_m: V2Move) -> void: _pay_out())
	bus.rope_pulled.connect(func(_a: Variant = null, _b: Variant = null) -> void: _pay_out())
	bus.fall_caught.connect(func(f: V2Fall) -> void:
		_catch_wait = LookCamera.fall_catch_delay(f.drop_m)
		_catch_m = minf(LIFT_MAX, LIFT + LIFT_PER_M * maxf(f.drop_m, 0.0)))


func _ready() -> void:
	visible = not look.is_empty()
	if look.is_empty():
		return
	_bake = SubViewport.new()
	_bake.transparent_bg = true
	_bake.disable_3d = true
	_bake.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_bake.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_bake)
	_canvas = _Canvas.new()
	_canvas.painter = painter
	_canvas.rig = rig
	_bake.add_child(_canvas)
	for s: Sprite2D in [_shadow, _sprite]:
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.texture = _bake.get_texture()
		add_child(s)
	_shadow.modulate = ClimberArt.SHADOW_TINT
	_resize(_density)
	_settle_in()


## True if there's a partner to see on this route.
func present() -> bool:
	return not look.is_empty()


## Where the rope leaves them, wall metres: from the device at the hips, up
## through the hand that feeds it; just their knot once they're following
## you up. [] with no partner.
func rope_from() -> Array[Vector2]:
	if look.is_empty() or rig.tip.is_empty():
		return []
	if mode != &"belay":
		return [rig.hip + Vector2(0, 0.08)]
	return [rig.hip + Vector2(0, 0.08), rig.tip[&"lh" if _side > 0.0 else &"rh"]]


## The spot they belay from this pitch: their feet standing, or the point
## under them hanging.
func stance() -> Vector2:
	return session.wall.start + Vector2(_beside * _side, 0.0)


func hanging() -> bool:
	return _stance == "hanging"


## At a new pitch they're already on belay, on whichever side the climbing
## doesn't go.
func _settle_in() -> void:
	if session == null or session.wall == null:
		return
	mode = &"belay"
	_mode_t = 0.0
	_catch_t = 9.0
	_catch_wait = -1.0
	_pay_t = 9.0
	if session.pitch == 0:
		_stance = "ground"
	elif _stance == "ground":
		_stance = "ledge"
	_side = -1.0 if session.wall.top.x > session.wall.start.x + 1.5 else 1.0
	_beside = BESIDE
	if session.pose:
		_beside = maxf(BESIDE, (session.pose.hip.x - session.wall.start.x) * _side + BESIDE)
	_hands.clear()


func _on_phase_changed(from: StringName, to: StringName) -> void:
	if to == &"belay":
		mode = &"follow"
		_mode_t = 0.0
		_hands.clear()
		for p in session.wall.fixed:
			if p.kind == &"anchor" and not p.tags.is_empty():
				_stance = str(p.tags[0])
	elif from == &"belay" and to != &"result" and mode != &"belay":
		mode = &"belay"
		_hands.clear()


func _pay_out() -> void:
	if _pay_t > PAY_TIME * 0.6:
		_pay_hand += 1
	_pay_t = 0.0


## One frame, driven by the climber's view: [param zoom_density] texels a
## world pixel, [param light] the wall's light on them, from [param light_dir].
func step(delta: float, zoom_density: int, light_from: Callable, light_dir: Vector2, shadow: Vector2, shadow_tint: Color) -> void:
	if look.is_empty() or _bake == null or session.wall == null:
		return
	time += delta
	_mode_t += delta
	_pay_t += delta
	_catch_t += delta
	if _catch_wait >= 0.0:
		_catch_wait -= delta
		if _catch_wait < 0.0:
			_catch_t = 0.0
	if mode == &"follow" and _mode_t > FOLLOW_TIME and _last_pitch():
		mode = &"cheer"
		_mode_t = 0.0
	if zoom_density != _density:
		_resize(zoom_density)
	_pose(delta)
	painter.light_dir = light_dir
	var tint: Variant = light_from.call(rig.hip + Vector2(0, 0.5)) if light_from.is_valid() else Color.WHITE
	_sprite.modulate = tint if tint is Color else Color.WHITE
	modulate = Color.WHITE
	_place()
	_shadow.position = _sprite.position + shadow
	_shadow.modulate = shadow_tint
	# A few metres up they're below the view, and needn't be painted.
	var seen := in_view()
	_bake.render_target_update_mode = SubViewport.UPDATE_ALWAYS if seen else SubViewport.UPDATE_DISABLED
	if seen:
		_canvas.queue_redraw()
	queue_redraw()


## True if any of their picture is on the screen, or nearly: the camera moves
## after this is asked, so there's room to spare round the edge.
func in_view() -> bool:
	var picture := Rect2(Vector2.ZERO, Vector2(_bake.size)).merge(Rect2((_shadow.position - _sprite.position) * _density, _bake.size))
	var on_screen := _sprite.get_global_transform_with_canvas() * picture
	return on_screen.intersects(get_viewport_rect().grow(SPARE))


func _last_pitch() -> bool:
	return session.sys != null and session.sys.wall != null and session.pitch + 1 >= session.sys.wall.pitch_count(session.route)


# ----------------------------------------------------------------- the body

func _pose(delta: float) -> void:
	painter.kinds = {&"lh": &"rope", &"rh": &"rope", &"lf": &"free", &"rf": &"free"}
	painter.holds = {}
	rig.breath = 0.5 - 0.5 * cos(time * 1.7)
	match mode:
		&"follow":
			_climb_pose(delta)
		&"cheer":
			_cheer_pose()
		_:
			_belay_pose(delta)
	for l in V2Pose.LIMBS:
		rig.bend[l] = rig.bend_wanted(l, PackedStringArray())
	rig.solve()


## Belaying: the feeding hand up on the rope, the brake hand low at the hip,
## eyes on you. A catch lifts them toward the first piece and lets them down.
func _belay_pose(delta: float) -> void:
	var at := stance()
	var lift := 0.0
	if _catch_t < 1.6:
		# Up fast, down slowly.
		lift = _catch_m * (_catch_t / 0.14 if _catch_t < 0.14 else pow(1.0 - (_catch_t - 0.14) / 1.46, 2.0))
	var sway := sin(time * 0.6) * 0.012
	var hip := at + Vector2(sway, (HANG if hanging() else STAND) + lift)
	if not hanging():
		hip.y -= 0.012 * (0.5 - 0.5 * cos(time * 1.2))
	rig.hip = hip
	rig.twist = -0.22 * _side
	if hanging():
		rig.ends[&"lf"] = at + Vector2(-0.24, 0.06 + lift * 0.3)
		rig.ends[&"rf"] = at + Vector2(0.2, 0.14 + lift * 0.3)
	else:
		rig.ends[&"lf"] = at + Vector2(-0.17, lift * 0.8)
		rig.ends[&"rf"] = at + Vector2(0.17, 0.02 + lift * 0.95)
	painter.kinds[&"lf"] = &"smear"
	painter.kinds[&"rf"] = &"smear"
	var guide: StringName = &"lh" if _side > 0.0 else &"rh"
	var brake: StringName = &"rh" if _side > 0.0 else &"lh"
	# Out arm's length toward the rope, so the hands show past the body.
	var guide_at := Vector2(-0.33 * _side, 0.66)
	var brake_at := Vector2(0.3 * _side, 0.0)
	if _pay_t < PAY_TIME:
		# An arm's length of rope: the guide hand goes up with it, the brake
		# hand feeds in, and both slide back.
		var k := sin(PI * _pay_t / PAY_TIME)
		guide_at += Vector2(-0.02 * _side, 0.2 * k)
		brake_at += Vector2(-0.14 * _side * k, 0.1 * k)
	if _catch_t < 1.2 or session.phase == &"fall":
		# Locked off.
		guide_at += Vector2(0.06 * _side, 0.08)
		brake_at += Vector2(0.05 * _side, -0.12)
	_hand_to(guide, hip + guide_at, delta, 14.0)
	_hand_to(brake, hip + brake_at, delta, 14.0)
	var you := session.pose.hip + Vector2(0, 0.6) if session.pose else hip + Vector2(0, 3)
	rig.look = hip + Vector2(0, 0.6) + (you - hip - Vector2(0, 0.6)).limit_length(1.6)


## Coming up the pitch on the rope: hands and feet take a hold, stay on it
## and move past each other, until they're at the anchor beside you.
func _climb_pose(delta: float) -> void:
	var k := clampf(_mode_t / FOLLOW_TIME, 0.0, 1.0)
	var end := session.pose.hip if session.pose else session.wall.top
	# Beside you, but never off the painted rock.
	var hip := Vector2(end.x + BESIDE * _side, end.y - FOLLOW_M * pow(1.0 - k, 1.4))
	rig.hip = hip
	rig.twist = 0.0
	for l: StringName in V2Pose.LIMBS:
		var side: float = ClimberRig.SIDE[l]
		var hand := l == &"lh" or l == &"rh"
		var reach := 0.62 if hand else 0.42
		var phase := 0.0 if (side > 0.0) == hand else 0.5
		var base := hip.y + (0.85 if hand else -0.78)
		var step := (floorf(base / reach + phase) - phase) * reach
		if k >= 1.0:
			step = hip.y + (0.62 if side > 0.0 else 0.72) if hand else hip.y - (0.76 if side > 0.0 else 0.68)
		var wiggle := 0.05 * sin(step * 7.0 + side)
		_hand_to(l, Vector2(hip.x + side * (0.24 if hand else 0.18) + wiggle, step), delta, 9.0)
		painter.kinds[l] = &"hold" if hand else &"smear"
	rig.look = hip + Vector2(-0.5 * _side, 1.2 if k < 1.0 else 0.6)


## The top: both arms up, a hop or two, then a rest beside you.
func _cheer_pose() -> void:
	var end := session.pose.hip if session.pose else session.wall.top
	var on := clampf(_mode_t / 0.3, 0.0, 1.0) * (1.0 - smoothstep(CHEER_TIME - 1.0, CHEER_TIME, _mode_t))
	var bob := absf(sin(_mode_t * 5.0)) * 0.05 * on
	var hip := Vector2(end.x + BESIDE * _side, end.y + bob)
	rig.hip = hip
	rig.twist = 0.0
	for l: StringName in [&"lh", &"rh"]:
		var side: float = ClimberRig.SIDE[l]
		var wave := 0.05 * sin(_mode_t * 9.0 + side)
		var up := hip + Vector2(side * (0.42 + wave), 1.05)
		var down := hip + Vector2(side * 0.24, 0.67)
		rig.ends[l] = down.lerp(up, on)
		painter.kinds[l] = &"free"
	for l: StringName in [&"lf", &"rf"]:
		var side: float = ClimberRig.SIDE[l]
		rig.ends[l] = Vector2(hip.x + side * 0.18, end.y - 0.72)
		painter.kinds[l] = &"smear"
	rig.look = hip + Vector2(-0.6 * _side, 1.5)


## Eases limb [param l] to [param target] (straight there the first time).
func _hand_to(l: StringName, target: Vector2, delta: float, rate: float) -> void:
	var now: Vector2 = _hands.get(l, target)
	now = now.lerp(target, 1.0 - exp(-rate * delta))
	_hands[l] = now
	rig.ends[l] = now


# -------------------------------------------------------------- the picture

func _resize(d: int) -> void:
	_density = d
	var k := ClimbV2.PX_PER_M * d
	_bake.size = Vector2i(ceili(BAKE_M.x * k), ceili(BAKE_M.y * k))
	painter.k = k
	painter.ol = maxf(1.0, d * 0.5)
	for s: Sprite2D in [_sprite, _shadow]:
		s.scale = Vector2.ONE / d


## Puts the bake so its hips land on theirs, on the texel grid (as
## ClimberArt places the climber).
func _place() -> void:
	var anchor := (BAKE_M * BAKE_HIP * ClimbV2.PX_PER_M * _density).floor()
	var q := ClimberView.px(rig.hip) * _density
	var base := q.floor()
	painter.origin = anchor + (q - base)
	painter.hip = rig.hip
	_sprite.position = (base - anchor) / _density


## Behind them: the ledge they stand on above the ground, their anchor and
## its sling, and the spare rope running from the brake hand to its pile.
func _draw() -> void:
	if look.is_empty() or session == null or session.wall == null or rig.tip.is_empty():
		return
	var tint := _sprite.modulate
	var c := painter.style.rope
	if mode != &"belay":
		return
	var at := stance()
	if session.pitch > 0:
		if not hanging():
			_ledge(at, tint)
		var a := ClimberView.px(at + Vector2(0.02, 1.95)).round()
		var belt := ClimberView.px(rig.hip + Vector2(0, 0.08))
		for dx: int in [-7, 7]:
			draw_line(a + Vector2(dx, 0), a + Vector2(0, 12), SLING.darkened(0.2) * tint, 2.0)
			draw_rect(Rect2(a + Vector2(dx - 2, -3), Vector2(5, 7)), STEEL_DARK * tint)
			draw_rect(Rect2(a + Vector2(dx - 1, -2), Vector2(3, 5)), STEEL * tint)
		draw_line(a + Vector2(0, 12), belt, SLING * tint, 2.0)
	# The brake strand, and the rope stacked at their feet (or looped over the sling).
	var brake: Vector2 = rig.tip[&"rh" if _side > 0.0 else &"lh"]
	var from := ClimberView.px(brake)
	var pile := ClimberView.px(at + Vector2(0.42 * _side, 0.0 if not hanging() else -0.35))
	var mid := from.lerp(pile, 0.55) + Vector2(5.0 * _side, 6.0)
	var strand := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		strand.append(from.lerp(mid, t).lerp(mid.lerp(pile, t), t))
	draw_polyline(strand, c[L.OUTLINE] * tint, 2.2)
	draw_polyline(strand, c[L.BASE] * tint, 1.2)
	for i in 4:
		var r := Vector2(13.0 - i * 2.0, 4.0 - i * 0.5) if not hanging() else Vector2(5.0, 15.0 - i * 2.0)
		var o := pile + (Vector2(i % 2 * 2 - 1, -i * 1.5) if not hanging() else Vector2(i * 1.5 - 2.0, -4.0 + i))
		var ring := PackedVector2Array()
		for j in 15:
			ring.append(o + Vector2(cos(TAU * j / 14.0) * r.x, sin(TAU * j / 14.0) * r.y))
		draw_polyline(ring, c[L.OUTLINE] * tint, 2.4)
		draw_polyline(ring, c[L.BASE] * tint, 1.2)


## A little shelf in the rock under their feet, with its shadow and grass.
func _ledge(at: Vector2, tint: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([session.route_id, session.pitch, "partner"])
	var p := ClimberView.px(at + Vector2(-0.62, 0.0)).round()
	var w := 1.45 * ClimbV2.PX_PER_M
	draw_rect(Rect2(p + Vector2(3, 3), Vector2(w - 8, 4)), Color(0.08, 0.08, 0.16, 0.45))
	draw_rect(Rect2(p + Vector2(0, -1), Vector2(w, 3)), Color(1.0, 0.95, 0.85, 0.5) * tint)
	var x := 2.0
	while x < w - 2.0:
		var g := p + Vector2(x, -1)
		draw_line(g, g + Vector2(rng.randf_range(-2, 2), -rng.randi_range(2, 5)), (Color("5a7a3a") if rng.randf() < 0.6 else Color("7a9a4a")) * tint, 1.0)
		x += rng.randf_range(4.0, 14.0)
