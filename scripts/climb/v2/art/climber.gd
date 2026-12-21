class_name ClimberArt
extends ClimberView
## The v2 climber (thread 9): a hi-res, full-body climber seen from behind,
## animated between the poses the body system commits, with the rope from the
## belay through every clipped piece, the ghost of the move you aim at, and
## falls that drop, catch, bounce and swing.
##
## How it's drawn: the skeleton (ClimberRig) is solved every frame from the
## animated contacts (ClimberMotion) and painted with hard-edged polygons
## (ClimberPainter) into a SubViewport at a fixed density, two texels per
## world pixel at normal zoom: one window pixel each, like the old full-density
## climber. That texture is shown with nearest filtering, snapped to its texel
## grid, so the climber stays crisp pixel art however the camera moves; when
## the camera zooms in a long way the bake density steps up in whole numbers.
## The same bake, darkened and offset, is the contact shadow on the rock.
##
## It reads the session and the bus and never changes either (CONTRACTS.md);
## nothing waits on it. Plugged in by path: ClimbSystems makes it from
## scripts/climb/v2/art/climber.gd.

## Bake canvas size, metres round the hips.
const BAKE_M := Vector2(2.8, 3.0)
## Where the hips sit in the bake, as a share of its size from the top left.
const BAKE_HIP := Vector2(0.5, 0.55)
## Contact shadow: offset from the climber (world px, away from the sun) and tint.
const SHADOW_OFFSET := Vector2(2.5, 3.5)
const SHADOW_TINT := Color(0.05, 0.05, 0.12, 0.32)
const MAX_DENSITY := 4
## Seconds an arm takes to drop, shake out, chalk and come back.
const SHAKE_TIME := 2.2

var motion := ClimberMotion.new()
var rig := ClimberRig.new()
var painter := ClimberPainter.new()
## Texels per world pixel now.
var density := 2

var _bake: SubViewport
var _canvas: _Canvas
var _sprite := Sprite2D.new()
var _shadow := Sprite2D.new()
var _ghost_bake: SubViewport
var _ghost_canvas: _Canvas
var _ghost_sprite := Sprite2D.new()
var _ghost_rig: ClimberRig
var _ghost_painter := ClimberPainter.new()
var _ghost_move: V2Move
## The previewed move's strain signs from effort (tremble, fail...), its
## crux tells (hip_x-1, foot_2, hand_rh...) and the ghost limbs marked wrong.
var _ghost_signs := {}
var _ghost_tells := PackedStringArray()
var _ghost_warn := {}
## lh/rh -> how far down its ice axe each hand is now (ClimberRig.tool).
var _tool := {&"lh": 0.0, &"rh": 0.0}
var _tool_fresh := true
var _fx := _Fx.new()
var _pose_key := 0
var _last_move: V2Move
var _held_item := ""
var _active_fall: V2Fall
## Pieces about to rip in the fall being drawn: {at, pos, id}. The rope still
## runs through them until then.
var _rips: Array[Dictionary] = []
## Ripped, on their way down the rope to you (seconds it takes).
var _flying: Array[Dictionary] = []
const FLY_S := 0.55
var _light_tint := Color.WHITE
var _shadow_offset := SHADOW_OFFSET
var _rack_cache := {"cams": [], "draws": 0, "nuts": 0, "slings": 0}
var _rack_dirty := true
var _breath_fx_t := 0.0
var _sweat_fx_t := 0.0
var _sweat_side := 1.0
## The rope's whip after a catch (1 at rest; springs back after going taut).
var _rope_k := 1.0
var _rope_v := 0.0
var _caught_seen := -1.0
## Your partner at the belay (this node steps and lights them).
var partner := ClimbPartnerView.new()
## True to keep the style set on [member painter] (the look sheet) instead of
## following the player's look.
var style_locked := false


## A canvas inside a bake: paints the rig it's given.
class _Canvas extends Node2D:
	var painter: ClimberPainter
	var rig: ClimberRig

	func _draw() -> void:
		if painter and rig and not rig.joint.is_empty():
			painter.paint(self, rig)


## Chalk puffs, grit, dust, breath and sweat, in world pixels, in front of the climber.
class _Fx extends Node2D:
	var puffs: Array[Dictionary] = []
	var time := 0.0

	func add(pos: Vector2, kind: String, size: float, dir := 1.0) -> void:
		puffs.append({"pos": pos, "kind": kind, "size": size, "dir": dir, "t0": time})
		if puffs.size() > 48:
			puffs.pop_front()

	func _life(kind: String) -> float:
		match kind:
			"dust":
				return 1.2
			"breath":
				return 1.0
			"sweat":
				return 0.65
		return 0.7

	func step(delta: float) -> void:
		time += delta
		var keep: Array[Dictionary] = []
		for p in puffs:
			if time - float(p.t0) < _life(str(p.kind)):
				keep.append(p)
		puffs = keep
		queue_redraw()

	func _draw() -> void:
		for p in puffs:
			var age := time - float(p.t0)
			var pos: Vector2 = p.pos
			var size: float = p.size
			var dir: float = float(p.get("dir", 1.0))
			match str(p.kind):
				"chalk":
					var s := age / 0.7
					for i in 5:
						var a := float(i) * 1.26 + size
						var off := Vector2(cos(a), sin(a) - 0.6) * (2.0 + 7.0 * s) * size
						draw_circle(pos + off + Vector2(0, -3.0 * s), (1.0 + 2.2 * s) * size, Color(0.96, 0.94, 0.88, 0.55 * (1.0 - s)))
				"ice":
					# Chips off the pick, white and blue, tumbling down the wall.
					var s := age / 0.7
					for i in 6:
						var out := Vector2((float(i) - 2.5) * (3.0 + 9.0 * s), -5.0 * s * float(1 + i % 2) + age * age * 110.0) * size
						draw_rect(Rect2((pos + out).round(), Vector2(1.5, 1.0) if i % 2 == 0 else Vector2(1.0, 1.0)), Color(Color("f5fbff") if i % 3 else Color("8cb0dc"), 1.0 - s))
				"grit":
					for i in 3:
						var x := (float(i) - 1.0) * 2.0
						draw_rect(Rect2(pos + Vector2(x, 2.0 + age * age * 90.0 * (1.0 + 0.3 * i)), Vector2(1, 1)), Color(0.35, 0.32, 0.3, 1.0 - age / 0.7))
				"dust":
					var s := age / 1.2
					for i in 7:
						var a := float(i) * 0.9
						draw_circle(pos + Vector2(cos(a) * (4.0 + 14.0 * s), sin(a) * 3.0 + 10.0 * s), 1.5 + 4.0 * s, Color(0.78, 0.74, 0.66, 0.4 * (1.0 - s)))
						draw_rect(Rect2(pos + Vector2((float(i) - 3.0) * 3.0, age * age * 200.0 + float(i)), Vector2(1, 1)), Color(0.3, 0.28, 0.27, 1.0 - s))
				"breath":
					var s := age / 1.0
					var drift := Vector2(dir * (3.0 + 10.0 * s), -2.0 - 7.0 * s)
					draw_circle(pos + drift, (1.4 + 3.2 * s) * size, Color(0.92, 0.96, 1.0, 0.34 * (1.0 - s)))
					draw_circle(pos + drift * 0.65 + Vector2(0, -1.0), (1.0 + 2.0 * s) * size, Color(0.95, 0.98, 1.0, 0.24 * (1.0 - s)))
				"sweat":
					var s := age / 0.65
					var drop := pos + Vector2(dir * 3.5 * s, 1.5 + age * age * 115.0)
					draw_circle(drop, 1.2 * size, Color(0.72, 0.88, 1.0, 0.75 * (1.0 - s)))


func bind(p_session: ClimbSession) -> void:
	session = p_session
	partner.bind(session)
	var bus := session.bus
	bus.pitch_started.connect(_on_pitch_started)
	bus.new_try.connect(_on_new_try)
	painter.roped = not _boulder()
	_ghost_painter.roped = painter.roped
	bus.move_committed.connect(_on_move_committed)
	bus.aim_changed.connect(_on_aim_changed)
	bus.hip_changed.connect(_on_hip_changed)
	bus.hand_swapped.connect(_on_hand_swapped)
	bus.effort_changed.connect(_on_effort_changed)
	bus.rested.connect(_on_rested)
	bus.food_eaten.connect(_on_food_eaten)
	bus.rope_pulled.connect(_on_rope_pulled)
	bus.clipped.connect(_on_clipped)
	bus.unclipped.connect(_on_unclipped)
	bus.piece_offered.connect(_on_piece_offered)
	bus.piece_placed.connect(_on_piece_placed)
	bus.piece_cancelled.connect(_on_piece_cancelled)
	bus.piece_popped.connect(_on_piece_popped)
	bus.piece_cleaned.connect(_on_piece_cleaned)
	bus.fall_started.connect(_on_fall_started)
	bus.near_slip.connect(motion.near_slip)
	bus.pulled_up.connect(_on_pulled_up)
	bus.phase_changed.connect(_on_phase_changed)
	bus.crux_sent.connect(_on_crux_sent)
	if bus.has_signal(&"special_step"):
		bus.special_step.connect(_on_special_step)


func _ready() -> void:
	if not style_locked or painter.style == null:
		painter.style = ClimberStyle.current()
	_ghost_painter.style = painter.style
	_ghost_painter.ghost = true
	partner.name = "Partner"
	add_child(partner)
	_bake = _make_bake()
	_canvas = _Canvas.new()
	_canvas.painter = painter
	_canvas.rig = rig
	_bake.add_child(_canvas)
	_ghost_bake = _make_bake()
	_ghost_bake.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_ghost_canvas = _Canvas.new()
	_ghost_canvas.painter = _ghost_painter
	_ghost_bake.add_child(_ghost_canvas)
	for s: Sprite2D in [_shadow, _ghost_sprite, _sprite]:
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(s)
	_sprite.name = "Body"
	_shadow.name = "Shadow"
	_ghost_sprite.name = "Ghost"
	_sprite.texture = _bake.get_texture()
	_shadow.texture = _bake.get_texture()
	_shadow.modulate = SHADOW_TINT
	_ghost_sprite.texture = _ghost_bake.get_texture()
	_ghost_sprite.material = _ghost_material()
	_ghost_sprite.visible = false
	_fx.name = "Fx"
	add_child(_fx)
	_resize_bakes()
	if session and session.pose:
		motion.snap(session.pose)
		_pose_key = _key(session.pose)


func _make_bake() -> SubViewport:
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	return vp


func _resize_bakes() -> void:
	var k := ClimbV2.PX_PER_M * density
	var size := Vector2i(ceili(BAKE_M.x * k), ceili(BAKE_M.y * k))
	for vp: SubViewport in [_bake, _ghost_bake]:
		if vp and vp.size != size:
			vp.size = size
	painter.k = k
	_ghost_painter.k = k
	painter.ol = maxf(1.0, density * 0.5)
	_ghost_painter.ol = painter.ol
	for s: Sprite2D in [_sprite, _shadow, _ghost_sprite]:
		s.scale = Vector2.ONE / density


## The bake's anchor: the texel the hips land on.
func _anchor() -> Vector2:
	return (BAKE_M * BAKE_HIP * ClimbV2.PX_PER_M * density).floor()


func _ghost_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.95, 0.92, 0.82, 0.6);
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// A checker of every other window pixel: reads as see-through pixel art.
	vec2 g = floor(FRAGCOORD.xy);
	float keep = mod(g.x + g.y, 2.0);
	float edge = step(c.r, 0.5);
	// Red fill marks a limb the crux says is wrong.
	float wrong = step(0.5, c.r) * step(c.g, 0.5);
	vec3 col = mix(tint.rgb, tint.rgb * 0.35, edge);
	col = mix(col, vec3(1.0, 0.25, 0.2), wrong);
	COLOR = vec4(col, c.a * max(tint.a, wrong * 0.8) * max(keep, max(edge, wrong)));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat


# ---------------------------------------------------------------- the contract

func show_pose(pose: V2Pose) -> void:
	if pose == null:
		return
	var key := _key(pose)
	if key != _pose_key:
		_pose_key = key
		motion.grips = _grips(pose)
		motion.retarget(pose, null)


## What each hand of [param pose] holds, for how the hand comes in to it.
func _grips(pose: V2Pose) -> Dictionary:
	var out := {}
	for hand: StringName in ClimberMotion.HANDS:
		var limb: V2Limb = pose.limb(hand)
		var h := session.wall.hold(limb.id) if session and session.wall and limb.kind == &"hold" else null
		if h:
			out[hand] = {"kind": h.kind, "pull": h.pull}
	return out


func show_ghost(move: V2Move) -> void:
	_ghost_move = move if move and move.to else null
	if _ghost_move:
		_ghost_signs = {}
		if session and session.sys and session.sys.effort and session.sys.effort.session and session.sys.effort.has_method("ghost_signs"):
			_ghost_signs = session.sys.effort.ghost_signs(_ghost_move)
		_ghost_tells = crux_tells(_ghost_move)
		_ghost_warn = {}
		for tell: String in _ghost_tells:
			if tell.begins_with("hand_"):
				var wrong_hand: StringName = _ghost_move.hand
				if wrong_hand == &"":
					var want := tell.trim_prefix("hand_")
					wrong_hand = &"lh" if want == "rh" else &"rh"
				_ghost_warn[wrong_hand] = true
		_ghost_rig = ghost_rig(_ghost_move, motion.time)
		if _ghost_canvas and _ghost_painter and _ghost_sprite:
			_ghost_canvas.rig = _ghost_rig
			_place(_ghost_sprite, _ghost_rig.hip)
			_ghost_painter.hip = _ghost_rig.hip
			_ghost_painter.kinds = _kinds_of(_ghost_move.to)
			_ghost_painter.holds = _holds_of(_ghost_move.to)
			_ghost_painter.warn = _ghost_warn
			var mat := _ghost_sprite.material as ShaderMaterial
			var strain := clampf(maxf(_ghost_move.strain, float(_ghost_signs.get("tremble", 0.0))), 0.0, 1.0)
			var tint := Color(0.95, 0.92, 0.82, 0.62).lerp(Color(1.0, 0.62, 0.25, 0.7), strain)
			if not _ghost_move.valid or float(_ghost_signs.get("fail", 0.0)) > 0.5:
				tint = Color(1.0, 0.32, 0.28, 0.6)
			if mat:
				mat.set_shader_parameter("tint", tint)
			var show := not motion.falling()
			_ghost_sprite.visible = show
			if _ghost_bake:
				_ghost_bake.render_target_update_mode = SubViewport.UPDATE_ONCE if show else SubViewport.UPDATE_DISABLED
			if show:
				_ghost_canvas.queue_redraw()
	else:
		_ghost_rig = null
		if _ghost_sprite:
			_ghost_sprite.visible = false
		if _ghost_bake:
			_ghost_bake.render_target_update_mode = SubViewport.UPDATE_DISABLED


func show_fall(fall: V2Fall) -> void:
	_start_fall(fall)


## The effort system draws its strain signs on the climber through us, so
## its stand-in overlay stands down (PR #206's handshake).
func draws_effort_signs() -> bool:
	return true


## The effort system's strain signs (session.notes.effort.signs), or {}.
func effort_signs() -> Dictionary:
	if session == null:
		return {}
	var n: Variant = session.notes.get(&"effort", session.notes.get("effort", null))
	if n is Dictionary:
		var signs: Variant = (n as Dictionary).get("signs", null)
		if signs is Dictionary:
			return signs
	return {}


## What a crux says is wrong with [param move] before you commit it, from
## its "crux_miss:<tell>" tags: hip_x-1 / hip_x1 (hips square, the body would
## barn-door the opposite way), hip_y-1 (hips too high), hip_y1 (should stand
## up), foot_1 / foot_2 (a non-hold foot would skate), hand_lh / hand_rh (the
## hold wants that hand, so the moving hand is crossed).
static func crux_tells(move: V2Move) -> PackedStringArray:
	var out := PackedStringArray()
	for tag in move.tags:
		if tag.begins_with("crux_miss:"):
			for part in tag.trim_prefix("crux_miss:").split(",", false):
				out.append(part.strip_edges())
	return out


## The ghost's skeleton at [param time]: the previewed pose, acting out what
## a crux says is wrong with it (shown on the body, not as a meter).
func ghost_rig(move: V2Move, time: float) -> ClimberRig:
	var r := ClimberRig.new()
	var pose := move.to
	r.hip = pose.hip
	r.ends = ClimberRig.settle_free(pose, ClimberMotion._pose_ends(pose))
	r.twist = float(pose.facing)
	r.tool = _tools_for(pose)
	for l in V2Pose.LIMBS:
		r.bend[l] = r.bend_wanted(l, pose.tags)
	r.look = pose.hip + Vector2(0, 1.6)
	for tell in _ghost_tells:
		match tell:
			"hip_x-1", "hip_x1":
				# The barn door: hip_x1 wants hips leaned right, so square you swing open left (-1).
				var dir := -1.0 if tell == "hip_x1" else 1.0
				var open := (0.5 + 0.5 * sin(time * 5.0)) * 0.14
				r.hip += Vector2(dir * open, -open * 0.3)
				r.twist = dir
				for f: StringName in [&"lf", &"rf"]:
					r.ends[f] = (r.ends[f] as Vector2) + Vector2(dir * open * 1.6, open * 0.4)
			"hip_y-1":
				r.hip += Vector2(0, 0.05 + 0.02 * sin(time * 4.0))
			"hip_y1":
				r.hip += Vector2(0, -0.07 + 0.02 * sin(time * 4.0))
			"foot_1", "foot_2":
				var skated := false
				for f: StringName in [&"lf", &"rf"]:
					var l: V2Limb = pose.limb(f)
					if l.kind != &"hold":
						var phase := 0.0 if f == &"lf" else 0.35
						var slip := fmod(time * 2.0 + phase, 1.0)
						r.ends[f] = (r.ends[f] as Vector2) + Vector2(sin(time * 40.0 + phase * 10.0) * 0.03 - 0.02 * slip, -0.04 * slip)
						skated = true
				if not skated:
					var slip := fmod(time * 2.0, 1.0)
					r.ends[&"lf"] = (r.ends[&"lf"] as Vector2) + Vector2(sin(time * 40.0) * 0.03 - 0.02 * slip, -0.04 * slip)
	# Runout fear at the ghost's end: its knees jackhammer (sewing-machine leg).
	var shake := clampf(float(_ghost_signs.get("leg_shake", 0.0)), 0.0, 1.0)
	if shake > 0.0:
		for f: StringName in [&"lf", &"rf"]:
			if pose.limb(f).on_rock():
				var seed := 0.0 if f == &"lf" else 1.9
				r.joint_push[f] = Vector2(0.25 * sin(time * 51.0 + seed), sin(time * 57.0 + seed * 2.0)) * 0.03 * shake
	r.solve()
	return r


## Matches the wall's light (night, a headlamp, raking sun) if the look can tell us.
## Modulates only the body sprite (and rope), keeping the ghost and FX crisp at night.
func _light() -> void:
	var look: Node = get_parent().get_node_or_null("Look") if get_parent() else null
	if look and look.has_method("light_at"):
		var c: Variant = look.light_at(rig.hip + Vector2(0, 0.5))
		if c is Color:
			_light_tint = c
			_sprite.modulate = c
	else:
		_light_tint = Color.WHITE
		_sprite.modulate = Color.WHITE
	if look and look.has_method("hour"):
		var h := float(look.call("hour"))
		# The sun as it falls on them: none in the shade or under cloud.
		var sun: Dictionary = look.call("sun_now") if look.has_method("sun_now") else ClimbLookLive.sun_at(h)
		var strength := float(sun.get("strength", 0.0))
		if strength > 0.0:
			var travel: Vector2 = sun.get("travel", Vector2(0.6, 0.8))
			painter.light_dir = (-travel).normalized()
			_shadow_offset = travel.normalized() * SHADOW_OFFSET.length()
			_shadow.modulate = Color(SHADOW_TINT.r, SHADOW_TINT.g, SHADOW_TINT.b, SHADOW_TINT.a * lerpf(0.65, 1.0, strength))
		else:
			painter.light_dir = ClimberPainter.LIGHT_DIR
			_shadow_offset = SHADOW_OFFSET
			_shadow.modulate = Color(SHADOW_TINT.r, SHADOW_TINT.g, SHADOW_TINT.b, SHADOW_TINT.a * 0.5)
	else:
		painter.light_dir = ClimberPainter.LIGHT_DIR
		_shadow_offset = SHADOW_OFFSET
		_shadow.modulate = SHADOW_TINT


# ---------------------------------------------------------------- frames

func _process(delta: float) -> void:
	if session == null or session.pose == null:
		return
	# The session is the truth: any pose change (a hand off to clip, a hip
	# shift, a settle) the screen didn't pass on is picked up here.
	show_pose(session.pose)
	_step(delta)


## One frame of animation and drawing (tests call it directly).
func _step(delta: float) -> void:
	var want := clampi(roundi(2.0 * _zoom()), 1, MAX_DENSITY)
	if want != density:
		density = want
		_resize_bakes()
	if session.effort:
		motion.pump = session.effort.pump
		motion.gas = session.effort.gas / maxf(session.effort.gas_cap, 0.01)
	motion.signs = effort_signs()
	motion.update_bends(session.pose.tags, delta)
	motion.step(delta)
	_step_tools(delta)
	motion.apply(rig)
	_light()
	_paint_extras()
	_place(_sprite, rig.hip)
	_place(_shadow, rig.hip)
	_shadow.position += _shadow_offset
	var look: Node = get_parent().get_node_or_null("Look") if get_parent() else null
	partner.step(delta, density, look.light_at if look and look.has_method("light_at") else Callable(), painter.light_dir, _shadow_offset, _shadow.modulate)
	_canvas.queue_redraw()
	if _ghost_move and _ghost_rig:
		var show := not motion.falling()
		_ghost_sprite.visible = show
		if show:
			_ghost_rig = ghost_rig(_ghost_move, motion.time)
			_ghost_canvas.rig = _ghost_rig
			var tremble := clampf(maxf(_ghost_move.strain, float(_ghost_signs.get("tremble", 0.0))), 0.0, 1.0)
			var shake := Vector2(sin(motion.time * 83.0), cos(motion.time * 71.0)) * 1.3 * tremble
			_place(_ghost_sprite, _ghost_rig.hip)
			_ghost_sprite.position += shake
			_ghost_painter.hip = _ghost_rig.hip
			_ghost_painter.kinds = _kinds_of(_ghost_move.to)
			_ghost_painter.holds = _holds_of(_ghost_move.to)
			_ghost_painter.warn = _ghost_warn
			if _ghost_bake:
				_ghost_bake.render_target_update_mode = SubViewport.UPDATE_ONCE
			_ghost_canvas.queue_redraw()
		elif _ghost_bake:
			_ghost_bake.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif _ghost_bake:
		_ghost_bake.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for r: Dictionary in _rips.duplicate():
		if motion.time >= float(r.at):
			_rips.erase(r)
			r["side"] = 1.0 if _flying.size() % 2 == 0 else -1.0
			_flying.append(r)
			_fx.add(px(r.pos), "dust", 1.4)
	if not _flying.is_empty():
		_flying = _flying.filter(func(r: Dictionary) -> bool: return motion.time - float(r.at) < FLY_S)
	for f: Dictionary in motion.fx:
		_fx.add(px(f.pos), "ice" if painter.ice and f.kind == "chalk" else str(f.kind), float(f.size))
		if f.has("limb") and f.kind == "chalk":
			motion.chalk[f.limb] = maxf(float(motion.chalk.get(f.limb, 0.7)) - 0.12, 0.0)
	motion.fx.clear()
	_step_strain_fx(delta)
	_fx.step(delta)
	if motion.caught_at != _caught_seen and motion.caught_at >= 0.0:
		_caught_seen = motion.caught_at
		_rope_k = 0.0
		_rope_v = -3.0
	var sdt := minf(delta, 0.05)
	_rope_v += ((1.0 - _rope_k) * 300.0 - _rope_v * 6.0) * sdt
	_rope_k += _rope_v * sdt
	queue_redraw()


func _step_strain_fx(delta: float) -> void:
	if motion.falling() or delta <= 0.0:
		return
	var signs := motion.signs
	var cold := session.mods.cold if session and session.mods else 0.0
	var breath_lvl := maxf(float(signs.get("breath", maxf(motion.pump, 1.0 - motion.gas))), cold * 0.85)
	if breath_lvl > 0.45:
		_breath_fx_t += delta * lerpf(0.45, 1.35, clampf((breath_lvl - 0.45) / 0.55, 0.0, 1.0))
		if _breath_fx_t >= 1.0:
			_breath_fx_t -= 1.0
			var dir := -1.0 if rig.head_yaw < -0.15 else 1.0
			_fx.add(px(rig.head + Vector2(dir * 0.07, -0.02)), "breath", lerpf(0.75, 1.15, clampf(breath_lvl, 0.0, 1.0)), dir)
	var sweat_lvl := float(signs.get("sweat", clampf(motion.pump - 0.55, 0.0, 0.45) * 2.0))
	if sweat_lvl > 0.45:
		_sweat_fx_t += delta * lerpf(0.5, 1.4, clampf((sweat_lvl - 0.45) / 0.55, 0.0, 1.0))
		if _sweat_fx_t >= 1.0:
			_sweat_fx_t -= 1.0
			_sweat_side = -_sweat_side
			_fx.add(px(rig.head + Vector2(_sweat_side * 0.09, -0.01)), "sweat", 1.0, _sweat_side)


func _zoom() -> float:
	var x := get_global_transform_with_canvas().get_scale().x if is_inside_tree() else 1.0
	return absf(x) if x != 0.0 else 1.0


## Places a bake's sprite so its hips land on [param hip], the bake's texels
## lined up with the world's 1/density grid (no shimmer as it moves).
func _place(sprite: Sprite2D, at_hip: Vector2) -> void:
	var q := px(at_hip) * density
	var base := q.floor()
	var anchor := _anchor()
	if sprite == _sprite:
		painter.origin = anchor + (q - base)
		painter.hip = at_hip
	elif sprite == _ghost_sprite:
		_ghost_painter.origin = anchor + (q - base)
	sprite.position = (base - anchor) / density


func _paint_extras() -> void:
	var pose := session.pose
	painter.kinds = _kinds_of(motion.target if motion.target else pose)
	painter.holds = _holds_of(motion.target if motion.target else pose)
	painter.chalk = motion.chalk
	painter.swing = motion.swing()
	var signs := motion.signs
	painter.sweat = float(signs.get("sweat", clampf(1.0 - motion.gas, 0.0, 1.0) * 0.8 + clampf(motion.pump - 0.6, 0.0, 0.4)))
	var band := str(signs.get("band", ""))
	painter.flush = {"fresh": 0.0, "working": 0.25, "pumped": 0.7, "boxed": 1.0}.get(band, clampf((motion.pump - 0.4) / 0.6, 0.0, 1.0))
	if _rack_dirty:
		_rack_cache = _rack()
		_rack_dirty = false
	painter.rack = _rack_cache
	painter.held_piece = _item_color(_held_item) if _held_item != "" else Color(0, 0, 0, 0)
	if painter.style.version != PlayerLook.version and not style_locked:
		painter.style = ClimberStyle.current()
		_ghost_painter.style = painter.style


func _kinds_of(pose: V2Pose) -> Dictionary:
	var out := {}
	for l in V2Pose.LIMBS:
		out[l] = (pose.limb(l) as V2Limb).kind
	return out


func _holds_of(pose: V2Pose) -> Dictionary:
	var out := {}
	for l in V2Pose.LIMBS:
		var limb: V2Limb = pose.limb(l)
		var h := session.wall.hold(limb.id) if session.wall and limb.kind == &"hold" else null
		out[l] = h.kind if h else &""
	return out


## True on snow and ice: gloves, axes, boots and crampons.
func _on_ice() -> bool:
	return session != null and session.wall != null and session.wall.style in [&"snow", &"ice"]


## How far down its axe each hand of [param pose] is: a tool's length where
## the hand's hold takes a pick (the wall tags those "axe"), else nothing.
func _tools_for(pose: V2Pose) -> Dictionary:
	var out := {&"lh": 0.0, &"rh": 0.0}
	if not _on_ice() or pose == null:
		return out
	for l: StringName in out:
		var limb: V2Limb = pose.limb(l)
		var h := session.wall.hold(limb.id) if limb.kind == &"hold" else null
		if h and h.has_tag("axe"):
			out[l] = ClimberPainter.TOOL_M
	return out


## Eases each hand onto its axe and off it.
func _step_tools(delta: float) -> void:
	painter.ice = _on_ice()
	_ghost_painter.ice = painter.ice
	var want := _tools_for(motion.target if motion.target else session.pose)
	for l: StringName in want:
		_tool[l] = want[l] if _tool_fresh else move_toward(_tool[l], want[l], delta * ClimberPainter.TOOL_M / 0.2)
	_tool_fresh = false
	rig.tool = _tool


func _rack() -> Dictionary:
	var out := {"cams": [], "draws": 0, "nuts": 0, "slings": 0}
	if session.rack == null:
		return out
	for it: Dictionary in session.rack.items:
		var n := int(it.get("count", 0))
		match str(it.get("kind", "")):
			"cam":
				for i in n:
					(out.cams as Array).append(_item_color(str(it.id)))
			"draw":
				out.draws += n
			"nut", "offset":
				out.nuts += n
			"sling":
				out.slings += n
	return out


## A rack item's color: its own, else the Camalot color for its width.
func _item_color(item_id: String) -> Color:
	var it: Dictionary = session.rack.item(item_id) if session.rack else {}
	var c: Variant = it.get("color", null)
	if c is Color:
		return c
	if c is String and str(c) != "":
		return Color(str(c))
	const CAMALOT := ["3a6fc0", "8d8f94", "6f5aa6", "4f9a3a", "c8382e", "dcaa2c", "2f6cc0", "a0a2a8"]
	return Color(CAMALOT[clampi(int(it.get("width_min", 4)), 0, 7)])


static func _key(pose: V2Pose) -> int:
	var h := hash(pose.hip)
	h = h * 31 + pose.facing
	h = h * 31 + hash(pose.next_hand)
	h = h * 31 + hash(pose.tags)
	for l in V2Pose.LIMBS:
		var limb: V2Limb = pose.limb(l)
		h = h * 31 + hash(limb.kind)
		h = h * 31 + hash(limb.pos)
		h = h * 31 + hash(limb.id)
	return h


# ---------------------------------------------------------------- rope and shadow

func _draw() -> void:
	if session == null or session.wall == null or rig.tip.is_empty():
		return
	_draw_rope()
	_draw_ripping()


## Pieces in a fall that are about to go, then flying out and down the rope to
## the knot.
func _draw_ripping() -> void:
	var tie := px(rig.hip + Vector2(0, 0.1))
	for r in _rips:
		_draw_piece(px(r.pos), _item_color(str(r.gear)))
	for r in _flying:
		var s := clampf((motion.time - float(r.at)) / FLY_S, 0.0, 1.0)
		var from := px(r.pos)
		var out := Vector2(sin(s * PI) * 16.0 * float(r.side), -10.0 * sin(minf(s * 2.0, 1.0) * PI))
		_draw_piece(from.lerp(tie, s * s) + out, _item_color(str(r.gear)))


func _draw_piece(at: Vector2, color: Color) -> void:
	draw_line(at, at + Vector2(0, 7), Color(0.1, 0.1, 0.13), 3.0)
	draw_line(at, at + Vector2(0, 7), Color(0.72, 0.74, 0.78), 1.0)
	draw_circle(at, 3.6, Color(0.1, 0.1, 0.13))
	draw_circle(at, 2.6, color)


## The rope from the belay, through every clipped piece's draw, to the knot at
## the harness; while pulling rope to clip, through the pulling hand with the
## bight hanging below it. Sag comes from the slack out (V2Rope.slack_m); after
## a catch it snaps taut and whips back.
func _draw_rope() -> void:
	# Swing special draws its own pendulum rope from the pivot in CruxOverlay.
	if _boulder():
		return
	if session.phase == &"special":
		var sp: Variant = session.notes.get(&"cruxes", {}).get("special", {})
		if sp is Dictionary and str((sp as Dictionary).get("kind", "")) == "swing":
			return
	var hanging := session.pose != null and session.pose.tags.has("hang")
	var pts: Array[Vector2] = [session.wall.start]
	var extra: Array[float] = []
	var fed := partner.rope_from()
	if not fed.is_empty():
		# Off your partner's belt and through the hand that feeds it.
		pts = fed
		if fed.size() > 1:
			extra.append(0.004)
	var first := extra.size()
	for id in session.rope.clipped:
		var p := session.piece(id)
		if p == null or p.popped:
			continue
		pts.append(p.pos - Vector2(0, p.sling_m))
		extra.append(0.004 if hanging else (0.025 if extra.size() == first else 0.012))
	var air := motion.in_the_air()
	for i in range(_rips.size() - 1, -1, -1):
		pts.append(_rips[i].pos)
		extra.append(0.012)
	var tie := rig.hip + Vector2(0, 0.1)
	var rope_hand := _rope_hand()
	var slack := maxf(session.rope.slack_m, 0.0)
	if rope_hand != &"":
		pts.append(rig.tip[rope_hand])
		extra.append(0.03)
		pts.append(tie)
		extra.append(maxf(slack, 0.12))
	else:
		pts.append(tie)
		extra.append(0.25 if air else (0.004 if hanging else slack + 0.06))
	var line := PackedVector2Array()
	for i in pts.size() - 1:
		var seg := _sag(pts[i], pts[i + 1], extra[i] * maxf(_rope_k, 0.0), i == pts.size() - 2)
		if i > 0:
			seg.remove_at(0)
		line.append_array(seg)
	var c := painter.style.rope if painter.style else ClimberStyle.ramp(ClimbSprites.ROPE_C)
	draw_polyline(line, c[ClimberStyle.OUTLINE] * _light_tint, 2.2)
	draw_polyline(line, c[ClimberStyle.BASE] * _light_tint, 1.2)


func _rope_hand() -> StringName:
	for hand: StringName in [&"lh", &"rh"]:
		if motion.kinds.get(hand, &"") == &"rope":
			return hand
	return &""


## A rope segment from [param a] to [param b] (metres) with [param extra]
## metres more rope than the straight line, hanging under gravity (a parabola
## close enough to a catenary), as world pixels.
func _sag(a: Vector2, b: Vector2, extra: float, last: bool) -> PackedVector2Array:
	var d := b - a
	var length := d.length()
	var out := PackedVector2Array()
	var n := clampi(int(length / 0.12), 2, 48)
	var depth := sqrt(3.0 * maxf(length, 0.05) * maxf(extra, 0.0) / 8.0)
	depth = minf(depth, 4.0)
	var dir := d / length if length > 0.001 else Vector2.DOWN
	var perp := Vector2(1, 0) if absf(dir.y) > 0.7 else Vector2(-dir.y, dir.x)
	var side := absf(dir.y) * 0.55
	var sway := sin(motion.time * 1.1 + a.x) * 0.012 * (1.0 if last else 0.4)
	for i in n + 1:
		var t := float(i) / n
		var bow := 4.0 * t * (1.0 - t)
		var p := a.lerp(b, t) + Vector2(0, -depth * bow) + perp * (depth * side + sway) * bow
		out.append(px(p))
	return out


func _boulder() -> bool:
	return session != null and session.route != null and session.route.boulder


# ---------------------------------------------------------------- events

## Up off the pad and back on the starting holds.
func _on_new_try(_tries_left: int) -> void:
	_active_fall = null
	_pose_key = _key(session.pose)
	motion.snap(session.pose)

func _on_pitch_started(_pitch: int) -> void:
	_tool_fresh = true
	_active_fall = null
	_rips.clear()
	_flying.clear()
	_held_item = ""
	_rack_dirty = true
	if session.pose:
		motion.snap(session.pose)
		_pose_key = _key(session.pose)


func _on_move_committed(move: V2Move) -> void:
	_last_move = move
	_pose_key = _key(session.pose)
	motion.grips = _grips(session.pose)
	motion.retarget(session.pose, move)
	if move.hold_id != "":
		var h := session.wall.hold(move.hold_id)
		if h:
			motion.look_goal = h.pos + Vector2(0, 0.6)


func _on_aim_changed(hold_id: String) -> void:
	var h := session.wall.hold(hold_id) if hold_id != "" and session.wall else null
	motion.look_goal = h.pos if h else motion.hip + Vector2(0, 1.6)


func _on_hip_changed(hip: Vector2) -> void:
	motion.lean_goal = ((hip - session.pose.hip) * 0.35).limit_length(0.12)


func _on_hand_swapped(hand: StringName) -> void:
	var l: V2Limb = session.pose.limb(hand)
	motion.look_goal = l.pos + Vector2(0, 0.5)


func _on_effort_changed(effort: V2Effort) -> void:
	motion.pump = effort.pump
	motion.gas = effort.gas / maxf(effort.gas_cap, 0.01)


## Shaking out: the free arm drops and flicks with chalk puffs; the head drops too.
func _on_rested(kind: StringName) -> void:
	if kind == &"belay":
		return
	# The effort system says which arm it's shaking out; else the free one.
	var n: Variant = session.notes.get(&"effort", session.notes.get("effort", null))
	var hand: StringName = StringName(str((n as Dictionary).get("arm", ""))) if n is Dictionary else &""
	if not hand in [&"lh", &"rh"]:
		hand = _free_hand()
	if hand == &"":
		hand = &"rh"
	var side := -1.0 if hand == &"lh" else 1.0
	# Off the hold and down, a few loose flicks that die away, a dip in the
	# chalk behind the back, and up again, hung off the other straight arm.
	var pts: Array = [Vector2(side * 0.36, 0.45), Vector2(side * 0.35, -0.1)]
	var times: Array = [0.0, 0.2]
	for i in 6:
		var fling := 0.05 * (1.0 - i / 7.0)
		pts.append(Vector2(side * (0.34 + (fling if i % 2 == 0 else -fling)), -0.12 + (0.02 if i % 2 == 0 else -0.02)))
		times.append(0.26 + i * 0.055)
	pts.append_array([Vector2(side * 0.12, 0.0), Vector2(side * 0.1, -0.03), Vector2(side * 0.13, 0.02), Vector2(side * 0.34, 0.45)])
	times.append_array([0.65, 0.71, 0.77, 1.0])
	motion.gesture(hand, pts, SHAKE_TIME, &"hip", 0.0, times)
	motion.settle_back(Vector2(-side * 0.05, -0.05), SHAKE_TIME)
	motion.look_goal = motion.hip + Vector2(side * 0.3, -1.0)
	motion.chalk[hand] = 1.0
	motion.puff("chalk", 0.8, Vector2(side * 0.36, -0.18), 0.24 * SHAKE_TIME)
	motion.puff("chalk", 0.6, Vector2(side * 0.4, -0.2), 0.42 * SHAKE_TIME)
	motion.puff("chalk", 1.0, Vector2(side * 0.16, -0.02), 0.72 * SHAKE_TIME)


func _on_food_eaten(_food_id: String, _gas: float) -> void:
	var hand := _free_hand()
	if hand == &"":
		return
	var side := -1.0 if hand == &"lh" else 1.0
	# Into the pack pocket at the hip, up to the mouth, a few chews, back.
	motion.gesture(hand, [Vector2(side * 0.16, 0.02), Vector2(side * 0.08, 0.66), Vector2(side * 0.07, 0.64),
		Vector2(side * 0.08, 0.66), Vector2(side * 0.07, 0.64)], 1.1)


## One arm-length of rope: the hand drops to the knot, grabs and pulls up.
func _on_rope_pulled(_arms: int, _needed: int) -> void:
	var hand := _rope_hand()
	if hand == &"":
		hand = _free_hand()
	if hand == &"":
		return
	var side := -1.0 if hand == &"lh" else 1.0
	motion.gesture(hand, [Vector2(side * 0.05, 0.16), Vector2(side * 0.03, 0.12),
		Vector2(side * 0.13, 0.7), Vector2(side * 0.14, 1.1)], 0.46, &"hip", 0.0, [0.0, 0.3, 0.68, 1.0])
	motion.exertion = minf(motion.exertion + 0.08, 1.0)


func _on_clipped(_piece_id: String, _back: bool) -> void:
	_rack_dirty = true
	var hand := _rope_hand()
	if hand != &"":
		# The wrist flick that snaps the gate shut.
		motion.gesture(hand, [Vector2.ZERO, Vector2(0.03, 0.03), Vector2(-0.01, -0.01), Vector2.ZERO], 0.16, &"base")


func _on_unclipped(_piece_id: String) -> void:
	_rack_dirty = true


func _on_piece_offered(item_id: String, _reading: Dictionary) -> void:
	_held_item = item_id
	_rack_dirty = true
	for hand: StringName in [&"lh", &"rh"]:
		if motion.kinds.get(hand, &"") == &"gear":
			# Feeding the piece into the crack: in, wiggle, settle.
			motion.gesture(hand, [Vector2.ZERO, Vector2(0, 0.04), Vector2(0.015, 0.02), Vector2(-0.015, 0.03), Vector2.ZERO], 0.5, &"base")


func _on_piece_placed(_piece_id: String) -> void:
	_held_item = ""
	_rack_dirty = true
	for hand: StringName in [&"lh", &"rh"]:
		if motion.kinds.get(hand, &"") == &"gear":
			# Two sharp tugs to set it.
			motion.gesture(hand, [Vector2.ZERO, Vector2(0, -0.05), Vector2.ZERO, Vector2(0, -0.05), Vector2.ZERO], 0.4, &"base")


func _on_piece_cancelled(_item_id: String) -> void:
	_held_item = ""
	_rack_dirty = true


## Dust where a piece rips, when the rope reaches it.
func _on_piece_popped(piece_id: String) -> void:
	var p := session.piece(piece_id) if session else null
	if p == null:
		return
	var i := _active_fall.popped.find(piece_id) if _active_fall else -1
	var times := FallClock.pop_times(_active_fall) if i >= 0 else ([] as Array[float])
	if i >= 0 and i < times.size():
		_rips.append({"at": motion.time + times[i], "pos": p.pos, "gear": p.gear_id})
	else:
		_fx.add(px(p.pos), "dust", 0.9)


## Up the rope: the pose is already there, so the drawing climbs to it.
func _on_pulled_up(_piece_id: String) -> void:
	_pose_key = _key(session.pose)
	motion.haul_to(session.pose)


## Getting back on ends a fall still swinging.
func _on_phase_changed(from: StringName, to: StringName) -> void:
	if from == &"fall" and to != &"fall":
		motion.cut_fall()
		_pose_key = 0


func _on_piece_cleaned(_piece_id: String, _grade: String) -> void:
	_rack_dirty = true


func _on_special_step(kind: StringName, data: Dictionary) -> void:
	match kind:
		&"nail":
			if str(data.get("stage", "tap")) == "tap":
				var hand := _free_hand()
				if hand == &"":
					hand = &"rh"
				var side := -1.0 if hand == &"lh" else 1.0
				motion.gesture(hand, [Vector2(side * 0.18, 0.54), Vector2(side * 0.3, 0.68),
					Vector2(side * 0.08, 0.56), Vector2(side * 0.18, 0.54)], 0.24)
				motion.exertion = minf(motion.exertion + 0.08, 1.0)
				_fx.add(px(rig.hip + Vector2(side * 0.08, 0.58)), "grit", 0.6)
		&"haul":
			var hand := _free_hand()
			if hand == &"":
				hand = &"rh"
			var side := -1.0 if hand == &"lh" else 1.0
			motion.gesture(hand, [Vector2(side * 0.14, 0.85), Vector2(side * 0.12, 0.32),
				Vector2(side * 0.14, 0.62)], 0.36)
			motion.exertion = minf(motion.exertion + 0.18, 1.0)


func _on_fall_started(fall: V2Fall) -> void:
	_start_fall(fall)


func _start_fall(fall: V2Fall) -> void:
	if fall == null or fall == _active_fall:
		return
	_active_fall = fall
	var catcher := session.piece(fall.caught_by) if fall.caught_by != "" else null
	var at := catcher.pos if catcher else session.wall.start
	motion.start_fall(fall, at)
	_ghost_sprite.visible = false
	if _ghost_bake:
		_ghost_bake.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _on_crux_sent(_zone_id: String, clean: bool) -> void:
	# A long breath out, and a look up the pitch.
	motion.exertion = 1.0 if clean else 0.7
	motion.look_goal = motion.hip + Vector2(0, 2.5)


func _free_hand() -> StringName:
	if session.sys and session.sys.body and session.sys.body.session:
		var h: StringName = session.sys.body.free_hand()
		if h != &"":
			return h
	return session.pose.other_hand() if session.pose else &""
