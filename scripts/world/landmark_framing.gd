class_name LandmarkFraming
extends Node
## Looks up at the landmarks. The camera follows the player with them in the
## middle of the screen, which on a 540-pixel screen cuts El Capitan, the
## Three Brothers or Yosemite Falls off at the knees: the wall paintings are
## taller than half a screen. So when the player walks toward the foot of a
## region's cliff wall, or into a [LandmarkView], the camera tilts slowly up
## (through [member Camera2D.offset], which nothing else uses) until the top
## of the screen reaches the rim, keeping the player at least [constant MARGIN]
## pixels above the bottom of the screen. Walk away and it eases back.
##
## The wall rule: a region's cliff wall is a Sprite2D child named "...Wall"
## drawn from the region's top-left corner (El Capitan Meadow's ElCapitanWall,
## Leidig Meadow's ThreeBrothersWall...). Within [constant WALL_FULL] pixels of
## its foot the tilt is full, fading out over the next [constant WALL_FADE].
##
## The peak rule: the mountains and domes that stand free on the high-country
## maps ([constant PEAKS]) are as tall as the screen, so standing at the foot
## of one the view looks up it too, until its summit is in the picture.
##
## It also does the rest of the camera's framing, all through the same
## offset (see [method base_offset]):
## - the lead: as you walk the view slides ahead the way you're going, more
##   when you run, so you see what's coming rather than what's behind;
## - the open view: near one of the big lookouts (Vistas) the view opens out
##   toward what there is to see, with you lower in the frame;
## - the talk framing: in a conversation outdoors the view eases to between
##   you and whoever you're talking to;
## - and the beats (CameraBeat): the first time you come up to a lookout, or
##   sign a summit register, the view pauses a moment with thin bars.
## Each eases on a critically damped spring ([method damp]), which starts and
## stops gently: no lurch when you turn round. The Camera moves setting turns
## all of these off; the look up at the cliffs stays.
##
## Added to the World by world.gd.

## The least the player stands above the bottom of the screen, in pixels.
const MARGIN := 84.0
## How quickly the tilt follows (per second): slow, like lifting your head.
const SPEED := 1.8
## Below a cliff wall's foot: full tilt within this many pixels...
const WALL_FULL := 220.0
## ...fading to none over this many more.
const WALL_FADE := 260.0
## The freestanding peaks and domes the view looks up at, by their picture's
## folder and name under assets/sprites/.
const PEAKS := [
	"lyell/mount_lyell", "lyell/mount_maclure", "lyell/donohue_peak", "lyell/amelia_earhart_peak",
	"lyell/kuna_crest", "lyell/mammoth_peak",
	"tioga/mount_dana", "tioga/mount_gibbs", "tioga/mount_lewis", "tioga/mammoth_peak", "tioga/gaylor_peak",
	"long_meadow/columbia_finger", "long_meadow/echo_peaks", "long_meadow/matthes_crest", "long_meadow/tresidder_peak",
	"echo_creek/clark_range", "echo_creek/sugarloaf_dome",
	"vogelsang/vogelsang_peak", "vogelsang/fletcher_peak", "fletcher_creek/fletcher_dome",
	"mcgee_lake/mount_hoffmann", "mcgee_lake/tuolumne_peak", "mcgee_lake/polly_dome", "mcgee_lake/mcgee_dome",
	"merced_river/moraine_dome",
	"tuolumne/lembert_dome", "tuolumne/pothole_dome", "tuolumne/fairview_dome", "tuolumne/cathedral_peak",
]
## Below a peak's foot: full tilt within this many pixels, fading to none
## over [constant PEAK_FADE] more; and past its two sides over
## [constant PEAK_SIDE], and up beside it over the same.
const PEAK_FULL := 120.0
const PEAK_FADE := 240.0
const PEAK_SIDE := 120.0
## A move of more than this many pixels in one frame is a jump (a spawn, a
## door), which frames the view at once instead of easing.
const JUMP := 48.0

## The camera's current tilt, in pixels (0 or less).
var tilt := 0.0
## How far past the player the view leads as they walk, in pixels, on top of
## making up the camera's own lag (which would otherwise leave the player
## ahead of the middle of the screen, a running player most of all): at a
## walk, and at a run. Up and down it is shorter (the screen is shorter), and
## gives way to the tilt under a cliff. The lead never goes further than
## [constant LEAD_MAX].
const AHEAD_WALK := Vector2(30, 14)
const AHEAD_RUN := Vector2(42, 20)
const LEAD_MAX := Vector2(96, 72)
## Faster than any run, on a bike, it looks further ahead still: this far past
## the lag at [constant FAST] pixels a second, and no further than
## [constant LEAD_MAX_FAST] in all.
const AHEAD_FAST := Vector2(104, 84)
const LEAD_MAX_FAST := Vector2(184, 152)
const FAST := 400.0
## The lead's spring: how long it takes to swing round (seconds) while
## walking, and to settle back over the player after they stop.
const LEAD_TIME := 0.5
const LEAD_BACK_TIME := 0.6
## The "ahead" part only comes in once the player has kept on one way (within
## [constant STEADY_ANGLE] radians) for this long, and the lead stays put for
## [constant LEAD_HOLD] seconds after they stop, so tapping about or a
## stumble doesn't pump the view back and forth.
const STEADY_AFTER := 0.35
const STEADY_ANGLE := PI / 4.0
const STEADY_RAMP := 0.8
const LEAD_HOLD := 0.25
## The camera's current lead ahead of the player.
var lead := Vector2.ZERO
var _lead_vel := Vector2.ZERO
var _heading := Vector2.ZERO
var _steady := 0.0
var _stopped := 0.0
var _lead_want := Vector2.ZERO
## The open view at a lookout: the most it turns the view, across and up or
## down, in pixels; how near the lookout's spot it holds fully, and over how
## much further it fades; and its spring's time, slow, like stepping back.
const OPEN_MAX := Vector2(80, 64)
const OPEN_NEAR := 96.0
const OPEN_FADE := 160.0
const OPEN_TIME := 0.9
## The open view now, and how near a lookout the player is (0 .. 1).
var open := Vector2.ZERO
var open_weight := 0.0
var _open_vel := Vector2.ZERO
## The nearest lookout's vista id, for the beats.
var near_vista := ""
## Talking outdoors, the view eases toward the person talked to: this share
## of the way, at most [constant TALK_MAX] pixels, if they are within
## [constant TALK_NEAR].
const TALK_SHARE := 0.5
const TALK_MAX := 48.0
const TALK_NEAR := 160.0
const TALK_TIME := 0.7
## Seconds the view takes to settle on a staged drift.
const STAGE_TIME := 0.9
var talk := Vector2.ZERO
var _talk_vel := Vector2.ZERO
## Where a staged scene (HeartStage) has the view drift to, from the player,
## and where it is now.
var stage_want := Vector2.ZERO
var stage := Vector2.ZERO
var _stage_vel := Vector2.ZERO
## While a dialogue box is up, the tilt keeps the player this many pixels
## above the box's top edge (rather than [constant MARGIN] above the bottom
## of the screen), so under a cliff (May Lake's camp under Mount Hoffmann)
## the box doesn't cover you and whoever you're talking to. -1 when there's
## no box. Set each frame from the box.
const TALK_HEAD := 56.0
var _talk_margin := -1.0
## Everything in the offset but the carry and the shake, as set this frame.
var _base := Vector2.ZERO
## Frames the springs hold still for (see crossed()).
var _hold_frames := 0
## The lookouts' spots by region id: [{"id", "at", "look"}].
var _spots := {}
## A pause at a lookout or a summit register (see CameraBeat).
var beat: CameraBeat
## Added to the camera's offset on top of the tilt: the camera's lag carried
## over a seam between regions (World._cross_seam). It closes just as the
## camera's own lag would have, so the view eases on without a lurch.
var carry := Vector2.ZERO
## A small shake of the view on top of everything else (see [method kick]):
## how strong it is now, in art pixels, how long it has left, and how long
## it lasts in all. A decaying wobble, not random jitter, so it reads as a
## thump through the ground rather than a glitch.
var shake := Vector2.ZERO
var _shake_px := 0.0
var _shake_left := 0.0
var _shake_time := 0.0
## The strongest shake allowed, in art pixels: a nudge, never a jolt.
const SHAKE_MAX := 2.0
## How many times a second the shake wobbles.
const SHAKE_HZ := 18.0

var _region: Node = null
var _walls: Array[float] = []
## The pictures of the peaks standing in a region, in its own pixels, by the
## region's instance id (see [method peaks_in]).
var _peaks := {}
var _last_at := Vector2.INF
## The cliff feet of the region laid out across the seam, by region.
var _neighbor_walls := {}

## Near a seam the tilt blends between the two regions' over this many
## pixels either side of the middle of the overlap.
const SEAM_BLEND := 480.0


func _ready() -> void:
	name = "LandmarkFraming"
	process_priority = 10 # after SmoothMotion has placed the camera
	beat = CameraBeat.new()
	add_child(beat)


func _process(delta: float) -> void:
	var world := get_parent()
	var player: Node2D = world.get("player")
	var region: Node = world.get("region")
	if player == null or not is_instance_valid(region):
		return
	var camera := player.get_node_or_null("Camera") as Camera2D
	if camera == null:
		return
	var at := player.global_position
	var arrived := region != _region
	if arrived:
		_region = region
		_walls = _wall_feet(region)
	_talk_margin = _box_margin(camera)
	var target := target_tilt(camera, at)
	# Arriving somewhere (a new region, a spawn, a door) frames the view at
	# once, as the camera itself does; only walking eases the tilt.
	# (a slow frame lets a walk cover more than JUMP: allow for that)
	var walked := (player as CharacterBody2D).velocity.length() * delta * 1.5 if player is CharacterBody2D else 0.0
	var jumped := arrived or _last_at.distance_to(at) > JUMP + walked
	if jumped:
		tilt = target
	_last_at = at
	tilt = lerpf(tilt, target, 1.0 - exp(-SPEED * delta))
	if absf(tilt - target) < 0.05:
		tilt = target
	var room := _room(camera)
	var moves := Settings.camera_moves
	var open_want := _open_for(player, camera) if moves else Vector2.ZERO
	open_want = open_want.clamp(room[0], room[1])
	var want := lead_for(player, target, delta) * (1.0 - 0.5 * open_weight) if moves else Vector2.ZERO
	want = want.clamp(room[0], room[1])
	var talk_want := talk_for(player) if moves else Vector2.ZERO
	if jumped:
		_still_framing(open_want)
	# The frame a seam is crossed the view is handed over (World
	# ._hand_camera_over); the framing holds still that frame, so the two
	# don't stack up into a step.
	var step := delta
	if _hold_frames > 0:
		_hold_frames -= 1
		step = 0.0
	var back := want.length_squared() < lead.length_squared()
	var stepped := damp(lead, want, _lead_vel, LEAD_BACK_TIME if back else LEAD_TIME, step)
	lead = stepped[0]
	_lead_vel = stepped[1]
	if lead.distance_to(want) < 0.05 and _lead_vel.length() < 0.5:
		lead = want
		_lead_vel = Vector2.ZERO
	stepped = damp(open, open_want, _open_vel, OPEN_TIME, step)
	open = stepped[0]
	_open_vel = stepped[1]
	# The camera keeps moving on after the targets were set (its own lag),
	# so hold both inside the room left as well: the view stops at the edge
	# of the map as the camera itself would.
	var held := _hold_in(lead, _lead_vel, room)
	lead = held[0]
	_lead_vel = held[1]
	held = _hold_in(open, _open_vel, room)
	open = held[0]
	_open_vel = held[1]
	stepped = damp(talk, talk_want, _talk_vel, TALK_TIME, step)
	talk = stepped[0]
	_talk_vel = stepped[1]
	var drift := stage_want.clamp(room[0], room[1]) if moves else Vector2.ZERO
	stepped = damp(stage, drift, _stage_vel, STAGE_TIME, step)
	stage = stepped[0]
	_stage_vel = stepped[1]
	if carry != Vector2.ZERO:
		# Camera2D closes its lag by speed * delta of it each frame.
		carry *= 1.0 - clampf(camera.position_smoothing_speed * delta, 0.0, 1.0)
		if carry.length() < 0.05:
			carry = Vector2.ZERO
	shake = _shake_step(delta)
	_base = base_offset()
	set_offset_on_pixel(camera, _base + carry + shake)


## The camera's offset from the player, all but the lag carried over a seam
## and the shake: the tilt or the open view up or down (whichever turns the
## view further), the open view across, the lead and the talk framing.
## World._hand_camera_over starts the view afresh from it after a crossing,
## so everything in the framing has to be in it (anything missing would be
## taken for lag, then eased away while it is added back: a lurch).
func base_offset() -> Vector2:
	var y := tilt if absf(tilt) >= absf(open.y) else open.y
	return Vector2(open.x, y) + lead + talk + stage


## Puts the lead, open view and talk framing straight where they belong
## ([param open_want] for the open view), with no swing (an arrival, a jump).
func _still_framing(open_want: Vector2) -> void:
	lead = Vector2.ZERO
	_lead_vel = Vector2.ZERO
	_steady = 0.0
	_stopped = LEAD_HOLD
	_heading = Vector2.ZERO
	_lead_want = Vector2.ZERO
	open = open_want
	_open_vel = Vector2.ZERO
	talk = Vector2.ZERO
	_talk_vel = Vector2.ZERO


## A frame longer than this is a hitch (see [method damp]), in seconds.
const HITCH := 0.05


## Steps [param current] toward [param target] as a critically damped spring
## taking about [param smooth_time] seconds, from [param velocity] (pixels a
## second): it sets off gently and comes to rest without overshooting.
## Returns [new value, new velocity].
static func damp(current: Vector2, target: Vector2, velocity: Vector2, smooth_time: float, delta: float) -> Array:
	# A hitch (a long frame: an area loading) holds it where it is: the
	# view already moves a long way in one go then, and shouldn't swing on
	# as well.
	if delta <= 0.0 or delta > HITCH:
		return [current, velocity]
	var omega := 2.0 / maxf(smooth_time, 0.0001)
	var x := omega * delta
	var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change := current - target
	var temp := (velocity + change * omega) * delta
	var new_velocity := (velocity - temp * omega) * e
	return [target + (change + temp) * e, new_velocity]


## [param v] (moving at [param velocity]) held inside [param room] (see
## [method _room]); where it is held, it stops. Returns [value, velocity].
static func _hold_in(v: Vector2, velocity: Vector2, room: Array) -> Array:
	var held := v.clamp(room[0], room[1])
	if held.x != v.x:
		velocity.x = 0.0
	if held.y != v.y:
		velocity.y = 0.0
	return [held, velocity]


## How far the view's middle can move from where the camera has it (before
## the offset) without its edge passing one of the camera's limits: [the
## most it can move left/up (0 or less), right/down (0 or more)]. The lead
## and the open view stay inside, so they never show past the edge of the
## map (the offset isn't held in by the limits).
func _room(camera: Camera2D) -> Array:
	var half := camera.get_viewport_rect().size / camera.zoom / 2.0
	var middle := camera.get_screen_center_position() - camera.offset
	var lo := Vector2(camera.limit_left + half.x - middle.x, camera.limit_top + half.y - middle.y)
	var hi := Vector2(camera.limit_right - half.x - middle.x, camera.limit_bottom - half.y - middle.y)
	return [lo.min(Vector2.ZERO), hi.max(Vector2.ZERO)]


## Holds the lead and the open view inside the room [param camera] has now
## (as _process does each frame), so a caller working out where the view
## sits can do it first. True if either moved.
func hold_in_room(camera: Camera2D) -> bool:
	var room := _room(camera)
	var before := base_offset()
	var held := _hold_in(lead, _lead_vel, room)
	lead = held[0]
	_lead_vel = held[1]
	held = _hold_in(open, _open_vel, room)
	open = held[0]
	_open_vel = held[1]
	return base_offset().distance_to(before) > 0.01


## Shakes the view by up to [param px] art pixels for [param seconds],
## easing away (for a thunderclap, a wax box going up, a big fish landed).
## The Screen shake setting turns it off. A stronger kick replaces a weaker
## one still running; a weaker one is ignored.
func kick(px: float, seconds := 0.25) -> void:
	Settings.ensure_loaded()
	if not Settings.screen_shake or seconds <= 0.0:
		return
	px = minf(px, SHAKE_MAX)
	if _shake_left > 0.0 and _shake_px * (_shake_left / _shake_time) >= px:
		return
	_shake_px = px
	_shake_time = seconds
	_shake_left = seconds


## Shakes the World's view (see [method kick]) from anywhere in the tree;
## does nothing outside the World (a test, the title screen).
static func kick_view(from: Node, px: float, seconds := 0.25) -> void:
	if from == null or not from.is_inside_tree():
		return
	var world := from.get_tree().get_first_node_in_group("world")
	var framing := world.get("framing") as LandmarkFraming if world else null
	if framing:
		framing.kick(px, seconds)


func _shake_step(delta: float) -> Vector2:
	if _shake_left <= 0.0:
		return Vector2.ZERO
	_shake_left = maxf(0.0, _shake_left - delta)
	if _shake_left <= 0.0 or not Settings.screen_shake:
		_shake_left = 0.0
		return Vector2.ZERO
	var t := _shake_time - _shake_left
	var fade := _shake_left / _shake_time
	var amp := _shake_px * fade * fade
	# mostly up and down, like a thump through the ground; whole art pixels
	return Vector2(sin(t * TAU * SHAKE_HZ * 0.7) * amp * 0.5, sin(t * TAU * SHAKE_HZ) * amp).round()


## Stops any shake at once (an arrival, a seam crossing).
func _still() -> void:
	_shake_left = 0.0
	shake = Vector2.ZERO


## How many screen pixels one world pixel covers in [param viewport] under a
## camera [param zoom]: the window's stretch on High (2 at 1920x1080, 2.67 on
## a 1440p screen filled), just the zoom on Low, where the game is drawn at
## 960x540 and scaled up afterwards. Never under 1 (a window smaller than the
## game, or a headless run's tiny one): no finer than the art's own pixels.
## ZERO when there's no picture to measure.
static func screen_scale(viewport: Viewport, zoom := Vector2.ONE) -> Vector2:
	if viewport == null:
		return Vector2.ZERO
	var s := zoom
	var window := viewport as Window
	if window == null or window.content_scale_mode != Window.CONTENT_SCALE_MODE_VIEWPORT:
		s *= viewport.get_screen_transform().get_scale()
	if s.x <= 0.0 or s.y <= 0.0:
		return Vector2.ZERO
	return s.max(Vector2.ONE)


## Sets [param camera]'s offset to [param want], nudged by under a screen
## pixel so the view's top-left corner lands on a whole screen pixel. The
## view glides in screen pixels (half an art pixel on a 1920x1080 screen),
## and with the view on the screen's grid every art pixel still covers whole
## screen pixels, so the art stays crisp. On Low the game is drawn at
## 960x540 and scaled up, so there the grid is the art's own pixels.
static func set_offset_on_pixel(camera: Camera2D, want: Vector2) -> void:
	# The first offset set in a frame moves the camera's smoothing on, so set
	# it, see where the view is, then nudge (setting it again is only added).
	camera.offset = want
	var viewport := camera.get_viewport()
	var s := screen_scale(viewport, camera.zoom)
	if s == Vector2.ZERO:
		return
	var half := viewport.get_visible_rect().size / camera.zoom / 2.0
	var corner := camera.get_screen_center_position() - half
	camera.offset = want + ((corner * s).round() / s - corner)


## Where the camera leads to with [param player] walking as they are, under a
## tilt of [param target_tilt]: ahead of them, so you see where you're going,
## further at a run. Standing still (or not free to move: a conversation, a
## screen), it settles back over them. Indoors the rooms are small, so it
## stays put. [param delta] moves on its timers (0 just asks).
func lead_for(player: Node2D, target_tilt: float, delta := 0.0) -> Vector2:
	var body := player as CharacterBody2D
	if body == null or not is_instance_valid(_region) or _region.get("indoors") == true:
		_steady = 0.0
		_lead_want = Vector2.ZERO
		return Vector2.ZERO
	if "can_act" in player and not player.get("can_act"):
		_steady = 0.0
		_lead_want = Vector2.ZERO
		return Vector2.ZERO
	# Only a walk leads: the way they mean to go (a nudge out of a wall after
	# a spawn is not a walk), and only while they really move (walking into
	# a wall is standing still).
	var heading := body.velocity
	if heading.length() < 1.0 or body.get_real_velocity().length() < 20.0:
		# held a moment, so a stumble or tapping about doesn't pump the view
		_stopped += delta
		_steady = 0.0
		if _stopped >= LEAD_HOLD:
			_lead_want = Vector2.ZERO
		return _lead_want
	_stopped = 0.0
	var speed := heading.length()
	heading = heading.normalized()
	if _heading != Vector2.ZERO and absf(_heading.angle_to(heading)) <= STEADY_ANGLE:
		_steady += delta
	else:
		_steady = 0.0
		_heading = heading
	# Under a cliff the tilt keeps the player near the bottom of the screen;
	# leading up or down there would fight it.
	var free := 1.0 - clampf(absf(target_tilt) / 24.0, 0.0, 1.0)
	# the camera's own lag at this speed (Camera2D closes speed * delta of
	# the gap each frame), made up...
	var smoothing := 6.0
	var camera := player.get_node_or_null("Camera") as Camera2D
	if camera and camera.position_smoothing_enabled:
		smoothing = maxf(camera.position_smoothing_speed, 1.0)
	var want := heading * (speed / smoothing)
	var run_speed := Player.SPEED * Player.RUN_BOOST
	var fast := clampf((speed - run_speed) / (FAST - run_speed), 0.0, 1.0) if "ride" in player and player.ride else 0.0
	# ...and, once they keep on one way, a little further: more at a run
	# (coming in over [constant STEADY_RAMP] seconds, so it doesn't kick)
	if _steady >= STEADY_AFTER:
		var run := clampf((speed - Player.SPEED) / (Player.SPEED * (Player.RUN_BOOST - 1.0)), 0.0, 1.0)
		var ramp := smoothstep(0.0, 1.0, (_steady - STEADY_AFTER) / STEADY_RAMP)
		want += heading * AHEAD_WALK.lerp(AHEAD_RUN, run).lerp(AHEAD_FAST, fast) * ramp
	want.y *= free
	var most := LEAD_MAX.lerp(LEAD_MAX_FAST, fast)
	_lead_want = want.clamp(-most, most).round()
	return _lead_want


## Where the open view at a lookout turns the view, with [param player]
## where they are: toward the lookout's view ("look" in vistas.json, up the
## screen if it has none), fully near its spot, fading further off; more
## during a beat. Sets [member open_weight] and [member near_vista].
func _open_for(player: Node2D, camera: Camera2D) -> Vector2:
	open_weight = 0.0
	near_vista = ""
	var at := player.global_position
	var look := Vector2.ZERO
	if not is_instance_valid(_region) or _region.get("indoors") == true:
		return Vector2.ZERO
	for region in _regions_about():
		for spot: Dictionary in _spots_in(region):
			var d := at.distance_to((region as Node2D).to_global(spot.at))
			var w := 1.0 - clampf((d - OPEN_NEAR) / OPEN_FADE, 0.0, 1.0)
			if w > open_weight:
				open_weight = w
				near_vista = spot.id
				look = spot.look
	var boost := beat.weight if beat else 0.0
	if open_weight <= 0.0:
		# a beat away from any lookout (a register): a gentle look up
		return Vector2(0.0, -OPEN_MAX.y * 0.75 * boost).round()
	return (look * OPEN_MAX * open_weight * (1.0 + 0.5 * boost)).round()


## The region the player is in, the one laid out across the seam, and those
## laid out around it (the Valley's one map), so the open view is the same
## whichever of them the player counts as in.
func _regions_about() -> Array:
	var out := [_region]
	var world := get_parent()
	var seam: Seam = world.get("seam") if world else null
	if seam and is_instance_valid(seam.neighbor) and seam.neighbor.is_inside_tree():
		out.append(seam.neighbor)
	var extras = world.get("_extras") if world else null
	if extras is Dictionary:
		for r in extras.values():
			if is_instance_valid(r) and r.is_inside_tree() and r not in out:
				out.append(r)
	return out


## The lookouts' spots in [param region] (see Vistas), in its own pixels.
func _spots_in(region: Node) -> Array:
	var id: String = str(region.get("region_id")) if region.get("region_id") != null else ""
	if _spots.has(id):
		return _spots[id]
	var list := []
	var vistas := get_node_or_null("/root/Vistas")
	if vistas and id != "":
		for v: Dictionary in vistas.all():
			if v.get("region", "") != id or not v.has("pos"):
				continue
			var look: Array = v.get("look", [0, -1])
			list.append({"id": v.id, "at": Vector2(v.pos[0], v.pos[1]),
				"look": Vector2(float(look[0]), float(look[1])).normalized()})
	_spots[id] = list
	return list


## Talking to someone outdoors: the view eases toward them, so both of you
## are in the picture above the conversation box.
func talk_for(player: Node2D) -> Vector2:
	if stage_want != Vector2.ZERO or not ("can_act" in player) or player.get("can_act") or not is_instance_valid(_region) or _region.get("indoors") == true:
		return Vector2.ZERO
	if not player.has_method("get_target"):
		return Vector2.ZERO
	var talking := false
	for box in get_tree().get_nodes_in_group("dialogue_box"):
		if not box.is_queued_for_deletion():
			talking = true
			break
	if not talking:
		return Vector2.ZERO
	var other := player.call("get_target") as Node2D
	if other == null or not other.is_in_group("talkers"):
		return Vector2.ZERO
	var gap := other.global_position - player.global_position
	if gap.length() > TALK_NEAR:
		return Vector2.ZERO
	return (gap * TALK_SHARE).limit_length(TALK_MAX).round()


## The player has just arrived in [param region] (a door, a trip, a night's
## sleep, a loaded game): frames the view for where they stand at once, with
## no lead or carried lag from the place they left, and sets the camera's
## offset to it. The camera's limits must be the new region's already.
func settle(region: Node, player: Node2D, camera: Camera2D) -> void:
	_region = region
	_walls = _wall_feet(region)
	var at := player.global_position
	_last_at = at
	tilt = target_tilt(camera, at)
	carry = Vector2.ZERO
	_still()
	camera.offset = Vector2.ZERO
	var open_want := Vector2.ZERO
	if Settings.camera_moves and camera.is_inside_tree():
		open_want = _open_for(player, camera).clamp(_room(camera)[0], _room(camera)[1])
	_still_framing(open_want)
	if beat:
		beat.cut()
	_base = base_offset()
	camera.offset = _base


## The player walked over a seam into [param region] and everything shifted
## by [param by] (see World._cross_seam): not an arrival, so the tilt keeps
## easing from where it was instead of jumping.
func crossed(region: Node, by: Vector2) -> void:
	_region = region
	_walls = _wall_feet(region)
	_still()
	# (the lead, the open view and the talk framing carry on as they were:
	# the open view is worked out from where the lookouts are on screen, so
	# it is the same from either side)
	if _last_at != Vector2.INF:
		_last_at += by
	_hold_frames = 1
	if beat:
		beat.moved()


## The tilt the camera is easing toward with the player at [param at].
## Near a seam (see Seam) it is a blend of this region's tilt and the next
## one's, half and half in the middle of the overlap, so walking over into a
## region under a cliff wall starts the tilt early and gently instead of
## all at once on the far side.
func target_tilt(camera: Camera2D, at: Vector2) -> float:
	var mine := _tilt_in(_region, _walls, camera, at, 0.0)
	var seam: Seam = get_parent().get("seam") if get_parent() else null
	if seam == null or not is_instance_valid(seam.neighbor) or not seam.neighbor.is_inside_tree():
		return mine
	# how far the player is from the middle of the overlap, into this region
	var middle := seam.point - Vector2(seam.side) * seam._overlap() * 0.5
	var into := Vector2(-seam.side).dot(at - middle)
	var theirs_weight := clampf(0.5 - into / (2.0 * SEAM_BLEND), 0.0, 1.0)
	if theirs_weight <= 0.0:
		return mine
	if not _neighbor_walls.has(seam.neighbor):
		_neighbor_walls = {seam.neighbor: _wall_feet(seam.neighbor)}
	var walls: Array[float] = _neighbor_walls[seam.neighbor]
	var theirs := _tilt_in(seam.neighbor, walls, camera, seam.neighbor.to_local(at), seam.neighbor.position.y)
	return lerpf(mine, theirs, theirs_weight)


## The tilt in [param region] (whose cliff feet are [param walls]) with the
## player at [param at] in its own pixels; it sits [param shift] pixels down
## from the camera's coordinates.
func _tilt_in(region: Node, walls: Array[float], camera: Camera2D, at: Vector2, shift: float) -> float:
	var look := _view_in(region, walls, at)
	if look.weight <= 0.0:
		return 0.0
	var height := camera.get_viewport_rect().size.y / camera.zoom.y
	# Where the camera's top would be with no tilt, from the player and the
	# camera's limits (not the smoothed camera, so it is the same every frame
	# the player stands still, however fast the frames come).
	var natural_top := clampf(at.y - height / 2.0, camera.limit_top - shift, camera.limit_bottom - shift - height)
	var margin: float = look.margin if look.margin >= 0.0 else MARGIN
	margin = maxf(margin, _talk_margin)
	var want_top := maxf(look.top, at.y - (height - margin))
	return minf(0.0, want_top - natural_top) * look.weight


## How far above the bottom of the screen the player should stand while a
## dialogue box is up (the box's height plus [constant TALK_HEAD]), or -1.
func _box_margin(camera: Camera2D) -> float:
	for box in get_tree().get_nodes_in_group("dialogue_box"):
		if box.is_queued_for_deletion() or not box.has_method("top"):
			continue
		var top: float = box.top()
		var height := camera.get_viewport_rect().size.y
		if top <= 0.0 or top >= height:
			continue
		return (height - top) / camera.zoom.y + TALK_HEAD
	return -1.0


func _view_in(region: Node, walls: Array[float], at: Vector2) -> Dictionary:
	var best := {"top": 0.0, "weight": 0.0, "margin": -1.0, "landmark": ""}
	for foot in walls:
		var below := at.y - foot
		var w := 1.0 - clampf((below - WALL_FULL) / WALL_FADE, 0.0, 1.0)
		if w > best.weight:
			best = {"top": 0.0, "weight": w, "margin": -1.0, "landmark": ""}
	for peak: Rect2 in peaks_in(region):
		var w := peak_weight(peak, at)
		if w > best.weight:
			best = {"top": peak.position.y, "weight": w, "margin": -1.0, "landmark": ""}
	for view in get_tree().get_nodes_in_group("landmark_views"):
		if not (view is LandmarkView) or not is_instance_valid(region) or not region.is_ancestor_of(view):
			continue
		# A view placed by hand wins over the wall rule where both hold fully.
		var w: float = view.weight_at((region as Node2D).to_global(at))
		if w > 0.0 and w >= best.weight:
			best = {"top": view.top, "weight": w, "margin": view.margin, "landmark": view.landmark}
	return best


## How far the view looks up at a peak whose picture covers [param peak],
## for a player at [param at] (0 .. 1).
static func peak_weight(peak: Rect2, at: Vector2) -> float:
	var below := at.y - peak.end.y
	var down := 1.0 - clampf((below - PEAK_FULL) / PEAK_FADE, 0.0, 1.0)
	var up := 1.0 - clampf(-below / PEAK_SIDE, 0.0, 1.0)
	var aside := maxf(peak.position.x - at.x, at.x - peak.end.x)
	var across := 1.0 - clampf(aside / PEAK_SIDE, 0.0, 1.0)
	return smoothstep(0.0, 1.0, minf(down, up) * across)


## The peaks (see [constant PEAKS]) standing in [param region], as the
## rectangles their pictures cover in its own pixels.
## Worked out once (World asks for them as it sets the area up), and kept.
func peaks_in(region: Node) -> Array:
	if not is_instance_valid(region):
		return []
	var id := region.get_instance_id()
	if _peaks.has(id):
		return _peaks[id]
	for old: int in _peaks.keys():
		if not is_instance_id_valid(old):
			_peaks.erase(old)
	var found := []
	var entities := region.get_node_or_null("Entities")
	for body in entities.get_children() if entities else []:
		var sprite := body.get_node_or_null("Sprite") as Sprite2D
		if sprite == null or sprite.texture == null:
			continue
		var path := SeamBackdrop.art_path(sprite.texture)  # (it may be under snow)
		if path.trim_prefix("res://assets/sprites/").get_basename() in PEAKS:
			var rect := sprite.get_rect()
			var at: Vector2 = (body as Node2D).position + sprite.position
			found.append(Rect2(at + rect.position * sprite.scale, rect.size * sprite.scale))
	_peaks[id] = found
	return found


## The feet (bottom edges, in region pixels) of the cliff walls painted
## across the top of [param region].
static func _wall_feet(region: Node) -> Array[float]:
	var feet: Array[float] = []
	for child in region.get_children():
		var sprite := child as Sprite2D
		if sprite == null or sprite.texture == null or sprite.centered:
			continue
		if not String(sprite.name).ends_with("Wall") or sprite.position.y > 0.5:
			continue
		feet.append(sprite.position.y + sprite.texture.get_height() * sprite.scale.y)
	return feet
