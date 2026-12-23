class_name CameraBeat
extends CanvasLayer
## A small pause in the view, the way a film lingers on a big sight: thin
## bars ease in at the top and bottom of the screen, the HUD dims, and the
## view opens out a little further toward what there is to see (through
## [member weight], which [LandmarkFraming] reads). It holds a moment, then
## lets go. It never takes the controls: walking on ends it.
##
## It plays:
## - the first time you stop at one of the big lookouts (Vistas) you haven't
##   taken in yet, once a game session for each;
## - just after you sign a summit register (Challenges).
## Not indoors, not in a conversation or on a screen, not just after arriving
## or crossing into an area, and not when a story moment is waiting its turn.
## The Camera moves setting turns it off. It only plays in the real game
## (the World as the running scene, with a window), never in tests or the
## screenshot tours, unless [member force] is set.
##
## Added to LandmarkFraming.

## The bars' height at full, in art pixels: thin, a hint of a film.
const BAR := 24.0
## Seconds to ease in, to hold, and to ease out.
const IN_TIME := 0.5
const HOLD_TIME := 2.0
const OUT_TIME := 0.6
## Walking on after this long ends a beat early.
const GRACE := 0.3
## How long the player must have stood near a lookout before it plays.
const STAND := 0.4
## No beat this soon after arriving somewhere or crossing into an area.
const QUIET_AFTER_MOVE := 3.0
## How long a register signing waits for the player to be free.
const REGISTER_WAIT := 6.0
## How far the HUD dims at full.
const HUD_DIM := 0.35
## Lookouts with a moment of their own (Half Dome's summit plays its view).
const SKIP := ["half_dome"]

enum Phase { IDLE, IN, HOLD, OUT }

## How far in the beat is, 0 .. 1, eased.
var weight := 0.0
## Plays even headless or outside the World (tests).
var force := false
var phase := Phase.IDLE
## Lookout ids that have had their beat this session.
var beaten := {}

var _t := 0.0
var _since_move := QUIET_AFTER_MOVE
var _stood := 0.0
var _register_due := 0.0
var _hud_was := 1.0
var _top: ColorRect
var _bottom: ColorRect


func _ready() -> void:
	name = "CameraBeat"
	layer = HUD.LAYER + 1 # the bars come down over the date and the hints
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color(0.02, 0.02, 0.03)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.visible = false
		add_child(bar)
		if i == 0:
			_top = bar
		else:
			_bottom = bar
	var challenges := get_node_or_null("/root/Challenges")
	if challenges and challenges.has_signal("signed_one"):
		challenges.signed_one.connect(_on_signed)


func _on_signed(_register: Dictionary) -> void:
	_register_due = REGISTER_WAIT


## The player arrived somewhere or crossed into another area: no beat for a
## little while.
func moved() -> void:
	_since_move = 0.0
	_stood = 0.0


## Ends any beat at once (an arrival).
func cut() -> void:
	moved()
	if phase != Phase.IDLE:
		phase = Phase.IDLE
		weight = 0.0
		_show()
		_set_hud(_hud_was)


## Starts a beat now (if none is playing).
func play() -> void:
	if phase != Phase.IDLE:
		return
	phase = Phase.IN
	_t = 0.0
	var hud = _world().get("hud") if _world() else null
	_hud_was = hud.opacity if hud else 1.0


func _process(delta: float) -> void:
	_since_move += delta
	_register_due = maxf(0.0, _register_due - delta)
	var framing := get_parent()
	var world := _world()
	var player: Node2D = world.get("player") if world else null
	if framing == null or player == null:
		return
	var free := _free(world, player)
	var still := not (player is CharacterBody2D) or (player as CharacterBody2D).velocity.length() < 1.0
	_stood = _stood + delta if still and free else 0.0
	match phase:
		Phase.IDLE:
			if not _allowed(world, free):
				return
			if _register_due > 0.0:
				_register_due = 0.0
				play()
				return
			var vista: String = framing.get("near_vista")
			if vista == "" or vista in SKIP or beaten.has(vista) or float(framing.get("open_weight")) < 0.9 or _stood < STAND:
				return
			var vistas := get_node_or_null("/root/Vistas")
			if vistas and vistas.get("surveyed") is Dictionary and vistas.surveyed.has(vista):
				return
			beaten[vista] = true
			play()
		Phase.IN, Phase.HOLD:
			_t += delta
			var total := _t if phase == Phase.IN else IN_TIME + _t
			if not free or (total > GRACE and not still) or not Settings.camera_moves:
				_go_out()
			elif phase == Phase.IN:
				weight = smoothstep(0.0, 1.0, _t / IN_TIME)
				if _t >= IN_TIME:
					phase = Phase.HOLD
					_t = 0.0
					weight = 1.0
			elif _t >= HOLD_TIME:
				_go_out()
		Phase.OUT:
			weight = maxf(0.0, weight - delta / OUT_TIME)
			if weight <= 0.0:
				phase = Phase.IDLE
				_set_hud(_hud_was)
	if phase != Phase.IDLE:
		_set_hud(lerpf(_hud_was, minf(_hud_was, HUD_DIM), weight))
	_show()


func _go_out() -> void:
	phase = Phase.OUT
	_t = 0.0


## Lays the bars out for [member weight] (whole art pixels, eased).
func _show() -> void:
	var h := roundf(BAR * smoothstep(0.0, 1.0, weight))
	var size := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(960, 540)
	for bar in [_top, _bottom]:
		if bar == null:
			continue
		bar.visible = h > 0.0
		bar.size = Vector2(size.x, h)
	if _bottom:
		_bottom.position = Vector2(0.0, size.y - h)


func _set_hud(value: float) -> void:
	var world := _world()
	var hud = world.get("hud") if world else null
	if hud and "opacity" in hud:
		hud.opacity = value


func _world() -> Node:
	var framing := get_parent()
	return framing.get_parent() if framing else null


## Nothing else has the player: they can move, no conversation or screen is
## up, the game isn't paused and the World isn't mid-trip.
func _free(world: Node, player: Node) -> bool:
	if "can_act" in player and not player.get("can_act"):
		return false
	if get_tree().paused or world.get("_busy"):
		return false
	for box in get_tree().get_nodes_in_group("dialogue_box"):
		if not box.is_queued_for_deletion():
			return false
	return true


## Whether a beat may start now.
func _allowed(world: Node, free: bool) -> bool:
	if not free or not Settings.camera_moves or _since_move < QUIET_AFTER_MOVE:
		return false
	if not force and (DisplayServer.get_name() == "headless" or get_tree().current_scene != world):
		return false
	var region: Node = world.get("region")
	if region == null or region.get("indoors") == true:
		return false
	var moments := world.get_node_or_null("StoryMoments")
	if moments and not (moments.get("waiting") as PackedStringArray).is_empty():
		return false
	return true
