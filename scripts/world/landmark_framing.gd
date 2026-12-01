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
## Added to the World by world.gd.

## The least the player stands above the bottom of the screen, in pixels.
const MARGIN := 84.0
## How quickly the tilt follows (per second): slow, like lifting your head.
const SPEED := 1.8
## Below a cliff wall's foot: full tilt within this many pixels...
const WALL_FULL := 220.0
## ...fading to none over this many more.
const WALL_FADE := 260.0
## A move of more than this many pixels in one frame is a jump (a spawn, a
## door), which frames the view at once instead of easing.
const JUMP := 48.0

## The camera's current tilt, in pixels (0 or less).
var tilt := 0.0
## How far the camera looks ahead of the player as they walk, in pixels, and
## how quickly it swings round (per second): slower than the walk, so a turn
## eases the view over rather than snapping it. Up and down the lead is
## shorter (the screen is shorter), and gives way to the tilt under a cliff.
const LEAD := Vector2(36, 20)
const LEAD_SPEED := 1.6
## The camera's current lead ahead of the player.
var lead := Vector2.ZERO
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
var _last_at := Vector2.INF
## The cliff feet of the region laid out across the seam, by region.
var _neighbor_walls := {}

## Near a seam the tilt blends between the two regions' over this many
## pixels either side of the middle of the overlap.
const SEAM_BLEND := 480.0


func _ready() -> void:
	name = "LandmarkFraming"
	process_priority = 10 # after SmoothMotion has placed the camera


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
	var target := target_tilt(camera, at)
	# Arriving somewhere (a new region, a spawn, a door) frames the view at
	# once, as the camera itself does; only walking eases the tilt.
	var jumped := arrived or _last_at.distance_to(at) > JUMP
	if jumped:
		tilt = target
	_last_at = at
	tilt = lerpf(tilt, target, 1.0 - exp(-SPEED * delta))
	if absf(tilt - target) < 0.05:
		tilt = target
	var want := lead_for(player, target)
	if jumped:
		lead = Vector2.ZERO
	lead = lead.lerp(want, 1.0 - exp(-LEAD_SPEED * delta))
	if lead.distance_to(want) < 0.05:
		lead = want
	if carry != Vector2.ZERO:
		# Camera2D closes its lag by speed * delta of it each frame.
		carry *= 1.0 - clampf(camera.position_smoothing_speed * delta, 0.0, 1.0)
		if carry.length() < 0.05:
			carry = Vector2.ZERO
	shake = _shake_step(delta)
	set_offset_on_pixel(camera, Vector2(carry.x + lead.x, tilt + carry.y + lead.y) + shake)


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
	var s := camera.zoom
	var window := viewport as Window
	if window == null or window.content_scale_mode != Window.CONTENT_SCALE_MODE_VIEWPORT:
		s *= viewport.get_screen_transform().get_scale()
	if s.x <= 0.0 or s.y <= 0.0:
		return
	# a window smaller than the game (or a headless run's tiny one): no finer
	# than the art's own pixels
	s = s.max(Vector2.ONE)
	var half := viewport.get_visible_rect().size / camera.zoom / 2.0
	var corner := camera.get_screen_center_position() - half
	camera.offset = want + ((corner * s).round() / s - corner)


## Where the camera leads to with [param player] walking as they are, under a
## tilt of [param target_tilt]: ahead of them, so you see where you're going.
## Standing still (or not free to move: a conversation, a screen), it
## settles back over them. Indoors the rooms are small, so it stays put.
func lead_for(player: Node2D, target_tilt: float) -> Vector2:
	var body := player as CharacterBody2D
	if body == null or not is_instance_valid(_region) or _region.get("indoors") == true:
		return Vector2.ZERO
	if "can_act" in player and not player.get("can_act"):
		return Vector2.ZERO
	# Only a walk leads: the way they mean to go (a nudge out of a wall after
	# a spawn is not a walk), and only while they really move (walking into
	# a wall is standing still).
	var heading := body.velocity
	if heading.length() < 1.0 or body.get_real_velocity().length() < 20.0:
		return Vector2.ZERO
	heading = heading.normalized()
	# Under a cliff the tilt keeps the player near the bottom of the screen;
	# leading up or down there would fight it.
	var free := 1.0 - clampf(absf(target_tilt) / 24.0, 0.0, 1.0)
	return Vector2(heading.x * LEAD.x, heading.y * LEAD.y * free).round()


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
	lead = Vector2.ZERO
	carry = Vector2.ZERO
	_still()
	camera.offset = Vector2(0.0, tilt)


## The player walked over a seam into [param region] and everything shifted
## by [param by] (see World._cross_seam): not an arrival, so the tilt keeps
## easing from where it was instead of jumping.
func crossed(region: Node, by: Vector2) -> void:
	_region = region
	_walls = _wall_feet(region)
	_still()
	if _last_at != Vector2.INF:
		_last_at += by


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
	var want_top := maxf(look.top, at.y - (height - margin))
	return minf(0.0, want_top - natural_top) * look.weight


func _view_in(region: Node, walls: Array[float], at: Vector2) -> Dictionary:
	var best := {"top": 0.0, "weight": 0.0, "margin": -1.0, "landmark": ""}
	for foot in walls:
		var below := at.y - foot
		var w := 1.0 - clampf((below - WALL_FULL) / WALL_FADE, 0.0, 1.0)
		if w > best.weight:
			best = {"top": 0.0, "weight": w, "margin": -1.0, "landmark": ""}
	for view in get_tree().get_nodes_in_group("landmark_views"):
		if not (view is LandmarkView) or not is_instance_valid(region) or not region.is_ancestor_of(view):
			continue
		# A view placed by hand wins over the wall rule where both hold fully.
		var w: float = view.weight_at((region as Node2D).to_global(at))
		if w > 0.0 and w >= best.weight:
			best = {"top": view.top, "weight": w, "margin": view.margin, "landmark": view.landmark}
	return best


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
