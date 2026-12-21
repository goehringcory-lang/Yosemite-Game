class_name BoulderGround
extends Node2D
## What's under a boulder problem: the crash pads and the spotter, standing
## with their hands up and following you across the face. Lives in the world
## node under the climber (1 unit = 1 pixel, wall metres through
## ClimberView.px). It reads the session and never changes it.

## The spotter stands this far to the side of the start, metres.
const SPOT_DX := 1.15
## How far they'll step to stay under you.
const FOLLOW_M := 0.9
## Hips of a standing spotter above the ground.
const HIP_UP := 0.86
const PAD := Color("2f5d8a")
const PAD_2 := Color("8a3a32")
const STRAP := Color("1b1b22")

var session: ClimbSession
var painter := ClimberPainter.new()
var rig := ClimberRig.new()
var _bake := SubViewport.new()
var _canvas := ClimberArt._Canvas.new()
var _sprite := Sprite2D.new()
var _x := 0.0
var _placed := false
var _density := 0


func bind(p_session: ClimbSession) -> void:
	session = p_session


func _ready() -> void:
	painter.style = spotter_style(session.route)
	painter.roped = false
	painter.rack = {"cams": [], "draws": 0, "nuts": 0, "slings": 0}
	for l in V2Pose.LIMBS:
		painter.kinds[l] = &"hold" if l in [&"lf", &"rf"] else &"free"
		painter.holds[l] = &""
	_bake.transparent_bg = true
	_bake.disable_3d = true
	_bake.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_bake.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_bake)
	_canvas.painter = painter
	_canvas.rig = rig
	_bake.add_child(_canvas)
	_sprite.name = "Spotter"
	_sprite.centered = false
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.texture = _bake.get_texture()
	add_child(_sprite)


## The route's belayer (Chongo at Camp 4) in the climber painter's ramps.
static func spotter_style(route: RouteData) -> ClimberStyle:
	var s := ClimberStyle.make()
	var look := ClimbProfiles.belayer_look(route)
	s.skin = ClimberStyle.skin_ramp(Color(str(look.get("skin", "d8a070"))))
	s.hair = ClimberStyle.hair_ramp(Color(str(look.get("hair", "4a3020"))))
	s.hair_style = "long" if bool(look.get("long", false)) else "short"
	s.beard = "long" if str(look.get("beard", "")) != "" else "none"
	s.glasses = false
	s.hat_kind = "headband" if str(look.get("hat", "")) != "" else "none"
	s.hat_shape = s.hat_kind
	if str(look.get("hat", "")) != "":
		s.hat = ClimberStyle.ramp(Color(str(look.hat)))
	s.top_style = "shirt"
	s.top_cut = "shirt"
	s.shirt = ClimberStyle.ramp(Color(str(look.get("top", "7a4a5a"))))
	s.shirt2 = s.shirt
	s.bottom_style = "pants"
	s.neckwear = PackedColorArray()
	s.patch = PackedColorArray()
	s.pants = ClimberStyle.ramp(Color(str(look.get("bottom", "5a5a48"))))
	s.shoe = ClimberStyle.ramp(Color("5a4434"))
	return s


func _process(delta: float) -> void:
	if session == null or session.wall == null or session.pose == null:
		return
	var ground := session.wall.start.y
	var climber := session.pose.hip
	var home := session.wall.start.x + SPOT_DX
	var want := clampf(climber.x + SPOT_DX * 0.9, home - FOLLOW_M, home + FOLLOW_M)
	# Up on top there's nothing to spot: hands down, watching.
	var spotting := session.phase != &"result" and session.phase != &"fall"
	if not _placed:
		_x = want
		_placed = true
	_x = move_toward(_x, want, delta * 0.8)
	var t := Time.get_ticks_msec() / 1000.0
	rig.hip = Vector2(_x, ground + HIP_UP)
	rig.breath = 0.5 - 0.5 * cos(t * 2.0)
	var shoulder := rig.hip + Vector2(0, ClimbV2.TORSO_M)
	var toward := (climber + Vector2(0.12, 0.05) - shoulder).normalized()
	for hand: StringName in [&"lh", &"rh"]:
		var side: float = ClimberRig.SIDE[hand]
		var at := shoulder + Vector2(side * ClimberRig.SHOULDER_HALF, 0)
		var up := at + toward * 0.56 + Vector2(side * 0.06, 0.0)
		var down := at + Vector2(side * 0.1, -0.66)
		var goal := up if spotting else down
		rig.ends[hand] = (rig.ends[hand] as Vector2).lerp(goal, minf(1.0, delta * 8.0)) if _density > 0 else goal
	rig.ends[&"lf"] = Vector2(_x - 0.26, ground + 0.04)
	rig.ends[&"rf"] = Vector2(_x + 0.28, ground + 0.02)
	rig.look = climber
	var pose := V2Pose.new()
	pose.hip = rig.hip
	for l in V2Pose.LIMBS:
		rig.bend[l] = rig.bend_wanted(l, pose.tags)
	rig.solve()
	_resize()
	var q := ClimberView.px(rig.hip) * _density
	var anchor := (ClimberArt.BAKE_M * ClimberArt.BAKE_HIP * ClimbV2.PX_PER_M * _density).floor()
	painter.origin = anchor + (q - q.floor())
	painter.hip = rig.hip
	_sprite.position = (q.floor() - anchor) / _density
	_canvas.queue_redraw()
	queue_redraw()


## Bakes at the climber's density for this zoom, so both are the same pixels.
func _resize() -> void:
	var zoom := absf(get_global_transform_with_canvas().get_scale().x) if is_inside_tree() else 1.0
	var want := clampi(roundi(2.0 * (zoom if zoom > 0.0 else 1.0)), 1, ClimberArt.MAX_DENSITY)
	if want == _density:
		return
	_density = want
	var k := ClimbV2.PX_PER_M * _density
	_bake.size = Vector2i(ceili(ClimberArt.BAKE_M.x * k), ceili(ClimberArt.BAKE_M.y * k))
	painter.k = k
	painter.ol = maxf(1.0, _density * 0.5)
	_sprite.scale = Vector2.ONE / _density


func _draw() -> void:
	if session == null or session.wall == null:
		return
	var s := session.wall.start
	_pad(Vector2(s.x - 0.55, s.y), 1.3, PAD_2)
	_pad(Vector2(s.x + 0.45, s.y - 0.06), 1.45, PAD)


## One crash pad, [param wide] metres, its top face just under [param at].
func _pad(at: Vector2, wide: float, color: Color) -> void:
	var p := ClimberView.px(at).round()
	var w := roundf(wide * ClimbV2.PX_PER_M)
	var box := Rect2(p.x - w * 0.5, p.y - 3, w, 15)
	draw_rect(box.grow(1), STRAP)
	draw_rect(box, color.darkened(0.3))
	draw_rect(Rect2(box.position, Vector2(box.size.x, 7)), color)
	draw_rect(Rect2(box.position, Vector2(box.size.x, 2)), color.lightened(0.3))
	for f in [0.22, 0.74]:
		draw_rect(Rect2(box.position.x + roundf(w * f), box.position.y, 3, box.size.y), STRAP)
