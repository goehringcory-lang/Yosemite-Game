class_name LookFixtures
extends Node2D
## Things on the rock that aren't rock (thread 10), drawn over the lit wall
## and under the climber: the ground at the foot of the first pitch (LookGround), grass
## on ledges, the bolts, old pins and anchors (with a quickdraw hanging once
## you clip one), the cams, nuts and slings you place, and a faint chalk
## tick on the holds within reach. Lives in the world node (1 unit = 1 pixel,
## wall metres through ClimberView.px). Redrawn only when something changes.

const T := preload("res://scripts/climb/v2/look/look_tuning.gd")
## Camalot colours by size (0 = #0.3 .. 7 = #4), as the real ones are.
const CAM_COLORS := ["3a6fd0", "9a9aa4", "8a52c0", "4aa04a", "d03a32", "e8c832", "3a6fd0", "9a9aa4"]
const STEEL := Color("c4c2bc")
const STEEL_DARK := Color("6e6c68")
const RUST := Color("8a4a2a")
const DRAW_SLING := Color("e86a2a")
const ALPINE_SLING := Color("3a8ad0")
const ALPINE_SLING_DARK := Color("245d8f")
const CHALK := Color(0.97, 0.95, 0.9, 0.55)
const ICE_TICK := Color(0.16, 0.3, 0.55, 0.6)

var session: ClimbSession
## The aimed hold's id ("" none): no tick on it (the ghost shows it).
var aim_id := ""
## Night lamp centre and radius (wall metres); ticks show only in the lamp.
var lamp := Vector2.ZERO
var night := 0.0

## How far the grass leans in the wind, in whole pixels at its tips.
var _lean := 0

var _ground_of: V2Wall
var _ground_tex: ImageTexture
var _ground_at := Vector2.ZERO


## Leans the grass with the wind ([param gust], -1..1), a pixel at a time.
func sway(gust: float) -> void:
	var lean := roundi(gust * 7.0)
	if lean != _lean:
		_lean = lean
		queue_redraw()


func _px(p: Vector2) -> Vector2:
	return ClimberView.px(p).round()


func _draw() -> void:
	if session == null or session.wall == null:
		return
	var w := session.wall
	if w.pitch == 0:
		_ground(w)
	for z in w.zones:
		if z.kind in [&"ledge", &"bivy"]:
			if not LookWallPaint.is_ice(w):
				_grass(z.rect.position.x, z.rect.end.x, LookWallPaint.ledge_y(z), hash(z.id))
	_ticks(w)
	for p in w.fixed:
		_fixed(p)
	for p: V2Piece in session.pieces.values():
		if not p.popped:
			_placed(p)


## The ground under the first pitch (LookGround), painted the first time it's
## needed.
func _ground(w: V2Wall) -> void:
	if _ground_of != w:
		_ground_of = w
		var kind := str(ClimbProfiles.get_profile(w.route_id).get("ground", "")) if w.route_id != "" else ""
		var g := LookGround.paint(w, LookWallPaint.area(w), w.size.x + T.MARGIN_RIGHT, kind, session.route != null and session.route.boulder)
		_ground_tex = ImageTexture.create_from_image(g.image)
		_ground_at = _px(g.at)
	draw_texture(_ground_tex, _ground_at)


## Tufts in the cracks of a ledge, a few close together and then bare rock.
func _grass(x0: float, x1: float, y: float, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var x := x0 + rng.randf_range(0.05, 0.4)
	while x < x1 - 0.05:
		var p := _px(Vector2(x, y))
		for i in rng.randi_range(4, 8):
			var tall := rng.randf_range(3.0, 9.0)
			var foot := p + Vector2(rng.randf_range(-3, 3), 0)
			var col: Color = [Color("4c6b32"), Color("6b8a3e"), Color("93a552")][rng.randi_range(0, 2)]
			draw_line(foot, foot + Vector2(rng.randf_range(-3, 3) + _lean * tall / 9.0, -tall), col, 1.0)
		x += rng.randf_range(0.25, 1.1)


## A faint chalk tick on each hand hold within reach, oriented along the hold's
## pull; none on the aimed one, and at night only in the lamp.
func _ticks(w: V2Wall) -> void:
	var hip := session.pose.hip
	var icy := LookWallPaint.is_ice(w)
	var held := {}
	for l: StringName in V2Pose.LIMBS:
		held[session.pose.limb(l).id] = true
	for h in w.holds_within(hip + Vector2(0, 0.6), T.TICK_RANGE):
		if h.id == aim_id or held.has(h.id) or h.has_tag("hidden"):
			continue
		if night > 0.5 and h.pos.distance_to(lamp) > T.LAMP_RADIUS:
			continue
		var p := _px(h.pos)
		if h.kind == &"jam":
			if h.hand:
				var jam_col := Color(CHALK.r, CHALK.g, CHALK.b, CHALK.a * 0.7)
				draw_line(p + Vector2(-4, -3), p + Vector2(-4, 3), jam_col, 1.0)
				draw_line(p + Vector2(4, -3), p + Vector2(4, 3), jam_col, 1.0)
			continue
		var pull := h.pull.normalized() if h.pull.length() > 0.01 else Vector2(0, -1)
		var up := Vector2(-pull.x, pull.y)
		var along := Vector2(up.y, -up.x)
		var len := 3.0 + h.size * 4.0
		var at := p + up * 6.0
		# Two short dabs above the hold, a thumb's width apart; on snow, where
		# chalk wouldn't show, in the blue of its shade.
		var col := CHALK if not icy else ICE_TICK
		draw_line(at - along * len, at - along * 1.5, col, 1.0)
		draw_line(at + along * 1.5, at + along * len, col, 1.0)


func _fixed(p: V2Piece) -> void:
	var at := _px(p.pos)
	var attach := at + Vector2(0, 1)
	match p.kind:
		&"anchor":
			for dx in [-8, 8]:
				_hanger(at + Vector2(dx, -6))
			# Chains meeting at the master ring just above the rope biner.
			for k in 3:
				draw_rect(Rect2(at + Vector2(-8 + k * 3, -3 + k * 2), Vector2(2, 2)), STEEL_DARK)
				draw_rect(Rect2(at + Vector2(6 - k * 3, -3 + k * 2), Vector2(2, 2)), STEEL_DARK)
			draw_arc(at + Vector2(0, 3), 2.5, 0, TAU, 10, STEEL, 1.5)
			attach = at + Vector2(0, 3)
		&"pin":
			draw_line(at + Vector2(-5, 1), at + Vector2(1, 0), RUST, 2.0)
			draw_arc(at + Vector2(3, 1), 2.0, 0, TAU, 8, RUST.darkened(0.2), 1.0)
			attach = at + Vector2(0, 2)
		_:
			_hanger(at)
	_maybe_draw_hanging(p, attach, false)


func _hanger(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(-2, -3), Vector2(5, 7)), STEEL_DARK)
	draw_rect(Rect2(at + Vector2(-1, -2), Vector2(3, 5)), STEEL)
	draw_rect(Rect2(at + Vector2(0, 0), Vector2(1, 2)), STEEL_DARK)


## Where the rope runs through a clipped piece: sling_m below it, the spot
## thread 9's climber draws the rope through.
func _rope_px(p: V2Piece, sling_override := -1.0) -> Vector2:
	var sling := sling_override if sling_override >= 0.0 else p.sling_m
	return _px(p.pos - Vector2(0, sling))


func _maybe_draw_hanging(p: V2Piece, attach: Vector2, placed: bool) -> void:
	var pulling := session.rope != null and session.rope.pulling_for == p.id
	if not p.clipped and not pulling:
		return
	var sling_m := p.sling_m
	var back := p.back_clipped
	if pulling and not p.clipped:
		var hang: Variant = session.notes.get(&"rope", {}).get("hang", {})
		var is_long := bool((hang as Dictionary).get("long", false)) if hang is Dictionary else false
		sling_m = 0.6 if is_long else (0.15 if placed else 0.12)
	var rope := _rope_px(p, sling_m)
	_draw_hanging(attach, rope, back, sling_m, placed and sling_m <= 0.3)


## A quickdraw or alpine sling hanging from [param at] with the lower rope
## carabiner centred directly on [param rope]. Uses blue alpine sling styling
## when [param sling_m] > 0.3, and skips the quickdraw dogbone when a placed
## piece uses its own sling.
func _draw_hanging(at: Vector2, rope: Vector2, back: bool, sling_m := 0.12, own_sling := false) -> void:
	var bottom := Vector2(at.x, rope.y)
	var span := bottom.y - at.y
	if sling_m > 0.3:
		# Blue alpine runner: top biner, twin narrow dyneema strands, lower biner on rope.
		draw_arc(at, 1.5, 0, TAU, 8, STEEL, 1.0)
		if span > 3.0:
			draw_line(at + Vector2(-1, 1), bottom + Vector2(-1, -2), ALPINE_SLING_DARK, 1.0)
			draw_line(at + Vector2(1, 1), bottom + Vector2(1, -2), ALPINE_SLING, 1.0)
	elif own_sling:
		# Placed cam/nut's own sling: connect straight to the rope biner without an orange draw.
		if span > 2.5:
			draw_line(at, bottom + Vector2(0, -2), STEEL_DARK, 1.0)
	else:
		# Standard quickdraw: top biner, orange dogbone, lower biner on rope.
		draw_arc(at, 1.5, 0, TAU, 8, STEEL, 1.0)
		if span > 3.5:
			draw_rect(Rect2(at + Vector2(-1, 1), Vector2(3, maxf(span - 3.0, 1.0))), DRAW_SLING)
	draw_arc(bottom, 2.5, 0, TAU, 8, STEEL, 1.0)
	draw_line(bottom + Vector2(2 if not back else -2, -2), bottom + Vector2(2 if not back else -2, 2), STEEL_DARK, 1.0)


func _placed(p: V2Piece) -> void:
	var at := _px(p.pos)
	var attach := at + Vector2(0, 7)
	match p.kind:
		&"cam":
			var col := Color(CAM_COLORS[clampi(roundi(p.width), 0, 7)])
			# Lobes in the crack, the stem and trigger out of it, a sling.
			draw_rect(Rect2(at + Vector2(-3, -2), Vector2(7, 4)), col.darkened(0.15))
			draw_rect(Rect2(at + Vector2(-2, -1), Vector2(5, 2)), col)
			draw_line(at + Vector2(0, 2), at + Vector2(0, 6), STEEL_DARK, 1.0)
			draw_line(at + Vector2(-2, 4), at + Vector2(2, 4), STEEL, 1.0)
			draw_rect(Rect2(at + Vector2(-1, 6), Vector2(3, 3)), col.lightened(0.2))
			attach = at + Vector2(0, 8)
		&"nut":
			draw_colored_polygon(PackedVector2Array([at + Vector2(-3, -3), at + Vector2(3, -3), at + Vector2(2, 2), at + Vector2(-2, 2)]), Color("c8a040"))
			draw_line(at + Vector2(-1, 2), at + Vector2(-1, 8), STEEL, 1.0)
			draw_line(at + Vector2(1, 2), at + Vector2(1, 8), STEEL, 1.0)
			attach = at + Vector2(0, 8)
		&"sling":
			draw_arc(at + Vector2(0, 4), 5.0, 0, TAU, 12, ALPINE_SLING, 2.0)
			attach = at + Vector2(0, 8)
		_:
			_hanger(at)
			attach = at + Vector2(0, 1)
	_maybe_draw_hanging(p, attach, true)
