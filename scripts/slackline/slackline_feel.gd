class_name SlacklineFeel
extends Node
## How the slackline screen feels, apart from how it looks: the camera that
## follows the walker and leans in on a hard hold, the sounds under load
## (webbing creak and hum, footfalls, breath, the ratchet, wind in the pines,
## a landing), gamepad rumble tied to the wobble, a hit-stop on a save or a
## landed trick, and the way the screen settles in and lets go.
##
## SlacklineMinigame owns one and hands it events; it never draws and never
## changes the rules. The picture it moves is the "world" Control the minigame
## paints (the backdrop, trees, line and people); the HUD stays still.
##
##   feel.on_begin()          # a walk starts: the ratchet
##   feel.on_event(e)         # each SlacklineState event
##   feel.on_step()           # a foot lands on the line
##   feel.update(delta)       # every frame; then feel.apply(world)
##   feel.time_scale()        # 1, or a hair of hit-stop to fold into dt

const SCREEN := Vector2(480, 270)
## Furthest the view leans in, and how far it eases back out in a gust.
const ZOOM_MAX := 1.16
const ZOOM_WALK := 1.04
const ZOOM_GUST := 0.05
## Seconds the screen takes to settle in when it opens, and how far in it
## starts.
const ARRIVE_TIME := 0.9
const ARRIVE_ZOOM := 0.18
## Lean where tension starts to build and where it is full.
const TENSION_FROM := 0.3
const TENSION_TO := 0.9
## Hit-stop: seconds, and the speed during it.
const STOP_SAVE := 0.14
const STOP_TRICK := 0.08
const STOP_SPEED := 0.3

var game: SlacklineMinigame
## The view now: zoom, and the world point sitting at the middle of the screen.
var zoom := 1.0 + ARRIVE_ZOOM
var focus := SCREEN / 2.0

var _zoom_v := 0.0
var _focus_v := Vector2.ZERO
var _age := 0.0
var _stop := 0.0
var _tension := 0.0
var _creak_wait := 0.6
var _breath_wait := 2.0
var _rumble_wait := 0.0
var _landed := false
var _hum: AudioStreamPlayer
var _pines: AudioStreamPlayer
var _hum_db := -60.0
var _pines_db := -60.0
var _gust := 0.0


## Starts the wind in the pines and the hum, on the root so they can fade out
## after the screen has gone.
func start(owner_game: SlacklineMinigame) -> void:
	game = owner_game
	_pines = _loop("slack_pines", -60.0)
	_hum = _loop("slack_hum", -60.0)
	_age = 0.0
	zoom = 1.0 + (ARRIVE_ZOOM if Settings.camera_moves else 0.0)
	game.tree_exiting.connect(release, CONNECT_ONE_SHOT)


func _loop(id: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = Sound.BUS_EFFECTS if id == "slack_hum" else Sound.BUS_AMBIENCE
	p.stream = Sound.loop_stream(id)
	p.volume_db = db
	game.get_tree().root.add_child.call_deferred(p)
	p.ready.connect(func() -> void: p.play(randf() * 2.0), CONNECT_ONE_SHOT)
	return p


## Fades the loops out and frees them (the screen is closing).
func release() -> void:
	for p in [_hum, _pines]:
		if p == null or not is_instance_valid(p):
			continue
		if not p.is_inside_tree():
			p.queue_free()
			continue
		var tween: Tween = p.create_tween()
		tween.tween_property(p, "volume_db", -60.0, 0.45)
		tween.tween_callback(p.queue_free)
	_hum = null
	_pines = null


# ------------------------------------------------------------------ events

func on_begin() -> void:
	Sound.play("slack_ratchet", -6.0, 0.03)
	_landed = false
	_creak_wait = 1.2
	_breath_wait = 2.5
	_stop = 0.0


## A foot lands on the webbing: a pat that gets duller where the line sags.
func on_step() -> void:
	var sag := game.state.sag()
	Sound.play("slack_step", -7.0 - 3.0 * sag, 0.08, 1.0 - 0.1 * sag)


func on_event(e: Dictionary) -> void:
	match str(e.kind):
		"close_call":
			_stop = maxf(_stop, STOP_SAVE)
			_kick(0.03)
			Sound.play("slack_save", -3.0, 0.04)
			Rumble.play("save")
		"trick":
			_stop = maxf(_stop, STOP_TRICK)
			_kick(0.025)
			Sound.play("slack_stick", -4.0, 0.05)
			Rumble.play("stuck")
		"buck":
			_kick(0.012 * float(e.kick))
			Sound.play("slack_creak", -8.0 + 4.0 * float(e.kick), 0.1)
		"gust":
			_gust = 1.0
		"fell":
			# the view lets go of the walker and pulls back as you drop
			_landed = false


## A little punch in the view (zoom out and back), if camera moves are on.
func _kick(amount: float) -> void:
	if Settings.camera_moves:
		_zoom_v += amount * 14.0


## 1, or a hair of hit-stop just after a save or a trick, to fold into the
## walk's step so the moment lands.
func time_scale() -> float:
	return STOP_SPEED if _stop > 0.0 and Settings.camera_moves else 1.0


## 0 (calm) to 1 (at the edge): how hard the line is working you.
func tension() -> float:
	return _tension


# ------------------------------------------------------------------ per frame

func update(delta: float) -> void:
	_age += delta
	_stop = maxf(0.0, _stop - delta)
	_gust = maxf(0.0, _gust - delta * 0.7)
	var walking := game._phase == SlacklineMinigame.Phase.WALK
	var lean := absf(game.state.lean) if walking else 0.0
	_tension = move_toward(_tension, clampf((lean - TENSION_FROM) / (TENSION_TO - TENSION_FROM), 0.0, 1.0), delta * 4.0)
	_camera(delta)
	_sound(delta, walking)
	_buzz(delta, walking)
	_landing()


func _camera(delta: float) -> void:
	var z := 1.0
	var f := SCREEN / 2.0
	var stiff := 90.0
	if Settings.camera_moves:
		match game._phase:
			SlacklineMinigame.Phase.READY:
				z = lerpf(1.0, ZOOM_WALK, clampf(game._phase_age / 0.6, 0.0, 1.0))
				f = _walker()
			SlacklineMinigame.Phase.WALK:
				z = ZOOM_WALK + (ZOOM_MAX - ZOOM_WALK) * _tension
				if not game.state.trick.is_empty():
					z += 0.03
				if game.state.gusting():
					z -= ZOOM_GUST
				f = _walker()
			SlacklineMinigame.Phase.FALL:
				stiff = 40.0
			_:
				stiff = 30.0
		# the screen settles in when it opens
		z += ARRIVE_ZOOM * pow(1.0 - smoothstep(0.0, ARRIVE_TIME, _age), 2.0)
	# critically damped springs: no overshoot but the kick
	var k := stiff
	var c := 2.0 * sqrt(k)
	_zoom_v += (k * (z - zoom) - c * _zoom_v) * delta
	zoom = clampf(zoom + _zoom_v * delta, 1.0, ZOOM_MAX + ARRIVE_ZOOM + 0.05)
	if not Settings.camera_moves:
		zoom = 1.0
		_zoom_v = 0.0
	_focus_v += (30.0 * (f - focus) - 2.0 * sqrt(30.0) * _focus_v) * delta
	focus += _focus_v * delta


## Where the camera likes the walker: the feet, with the body above the middle.
func _walker() -> Vector2:
	return game.feet() + Vector2(0, -34)


## Puts the view on [param world]: scale and position so [member focus] sits
## at the middle of the screen without ever showing past the picture.
func apply(world: Control) -> void:
	world.scale = Vector2(zoom, zoom)
	world.position = _origin()


func _origin() -> Vector2:
	var at := SCREEN / 2.0 - focus * zoom
	return at.clamp(SCREEN * (1.0 - zoom), Vector2.ZERO).round()


## Where a point in the painted scene lands on the screen now (for callouts
## that start over the walker).
func to_screen(point: Vector2) -> Vector2:
	return point * zoom + _origin()


# ------------------------------------------------------------------ sound

func _sound(delta: float, walking: bool) -> void:
	var load_amount := _tension
	if walking:
		load_amount = maxf(load_amount, 0.3 * sin(PI * game.state.progress))
	# the hum: faint with just you on it, singing at the edge
	var want := lerpf(-46.0, -9.0, load_amount) if walking else -60.0
	_hum_db = move_toward(_hum_db, want, 90.0 * delta)
	if _hum != null and is_instance_valid(_hum):
		_hum.volume_db = _hum_db
		_hum.pitch_scale = 0.9 + 0.35 * _tension
	# wind in the pines, up in a gust, a touch louder with nobody about
	var wind := -28.0 + 9.0 * clampf(_gust + (1.0 if game.state.gusting() else 0.0), 0.0, 1.0)
	if game.is_travel():
		wind += 3.0
	_pines_db = move_toward(_pines_db, wind, 30.0 * delta)
	if _pines != null and is_instance_valid(_pines):
		_pines.volume_db = _pines_db
	if not walking:
		return
	# the webbing creaks more the harder it works
	_creak_wait -= delta * (0.4 + 2.0 * _tension)
	if _creak_wait <= 0.0:
		_creak_wait = randf_range(1.4, 3.0)
		Sound.play("slack_creak", lerpf(-22.0, -9.0, _tension), 0.12, 0.95 + 0.2 * game.state.progress)
	# short quick breaths when you're nearly off
	if _tension > 0.65:
		_breath_wait -= delta
		if _breath_wait <= 0.0:
			_breath_wait = randf_range(2.2, 3.2)
			Sound.play("slack_breath", -4.0 + 4.0 * _tension, 0.05)


## Rumble that shivers faster and harder the more you're tipping.
func _buzz(delta: float, walking: bool) -> void:
	if not walking or _tension < 0.2:
		_rumble_wait = 0.0
		return
	_rumble_wait -= delta
	if _rumble_wait <= 0.0:
		_rumble_wait = lerpf(0.34, 0.12, _tension)
		Rumble.play("wobble", 0.5 + 0.8 * _tension)


## The thud when the walker reaches the dirt.
func _landing() -> void:
	if game._phase == SlacklineMinigame.Phase.FALL and game._fall_t >= 1.0 and not _landed:
		_landed = true
		Sound.play("slack_thud", -2.0, 0.05)
		Rumble.play("land")
		_zoom_v += 0.12
