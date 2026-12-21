class_name LookSound
extends RefCounted
## The climb's sounds (thread 10), all worked out from bus events: the rock
## under each hand by the kind of hold, the rope coming up hand over hand,
## clips, cams and nuts, a piece popping, the air of a fall and the rope's
## catch, chalk on a rest, food, cruxes, the top. Breathing comes in as the
## forearms pump and quickens with them. The wind and the valley's beds are
## Sound's "climb" mode, which reads ClimbLookLive.exposure().
##
## Mix rules: the same sound never plays twice inside SOUND_GAP, a sound
## with takes never repeats its last take, pitches wander a little, and a
## fall ducks the breathing for a moment. [member played] keeps what played
## (for tests); [member mute] stops the actual playing (headless tests).

const T := preload("res://scripts/climb/v2/look/look_tuning.gd")
## Sounds with numbered takes (name_1 ...).
const TAKES := {"climb_move": 3, "climb2_breath": 3}
## Hold kind -> [sound, pitch, dB]: small edges tick higher, slopers lower,
## jugs and horns get a slap, jams a scrunch.
const TOUCH := {
	&"jug": ["climb2_slap", 1.0, -2.0], &"horn": ["climb2_slap", 0.95, -3.0],
	&"edge": ["climb_move", 1.05, 0.0], &"crimp": ["climb_move", 1.18, -2.0],
	&"sloper": ["climb_move", 0.85, -1.0], &"pinch": ["climb_move", 0.95, -1.0],
	&"pocket": ["climb_move", 1.1, -2.0], &"jam": ["climb2_jam", 1.0, 0.0],
	&"stance": ["climb_move", 0.8, 0.0],
}

var played: Array[String] = []
var mute := false
## When true (set by ClimbLookLive), fall pop/catch/impact sounds are delayed
## to land with the climber's drop duration.
var sync_fall_timing := false
## 0..1, how pumped (from effort_changed).
var pump := 0.0

var _last_at := {}
var _last_take := {}
var _time := 0.0
var _breath_wait := 1.0
var _duck := 0.0
var _gust_wait := 6.0
var _pitch_ready := true
var _fall_delay := 0.0
var _fall_pops := 0
var _pop_times: Array[float] = []
var _session: ClimbSession
var _beat_wait := 0.0
var _scheduled: Array[Dictionary] = []


## Starts listening to [param bus].
func listen(bus: ClimbEvents, session: ClimbSession) -> void:
	_session = session
	bus.near_slip.connect(func(_cause: String, _hand: StringName) -> void:
		_play_or_schedule(ClimberMotion.SLIP_AFTER if sync_fall_timing else 0.0, "climb2_skate", 0.0, 1.1))
	bus.pulled_up.connect(func(_id: String) -> void:
		for i in 4:
			_play_or_schedule(0.08 + 0.3 * i, "climb2_rope_pull", -3.0, 0.92 + 0.05 * i))
	bus.climb_started.connect(func(_route_id: String) -> void:
		_pitch_ready = false
		_scheduled.clear())
	bus.pitch_started.connect(func(_p: int) -> void:
		_pitch_ready = true
		_scheduled.clear())
	bus.move_committed.connect(func(m: V2Move) -> void: _touch(session, m))
	bus.move_refused.connect(func(_id: String, _why: String) -> void: play("climb_move", -9.0, 0.6))
	bus.rope_pulled.connect(func(arms: int, needed: int) -> void:
		play("climb2_rope_pull", -2.0, 0.9 + 0.2 * clampf(float(arms) / maxf(needed, 1), 0.0, 1.0)))
	bus.clipped.connect(func(_id: String, back: bool) -> void:
		if _pitch_ready:
			play("climb_clip", -3.0 if back else 0.0, 0.85 if back else 1.0))
	bus.unclipped.connect(func(_id: String) -> void:
		play("climb_clip", -5.0, 1.25))
	bus.piece_offered.connect(func(_item: String, reading: Dictionary) -> void: _offered(reading))
	bus.piece_placed.connect(func(id: String) -> void: _placed(session, id))
	bus.piece_cancelled.connect(func(_item: String) -> void:
		play("climb2_cam_trigger", -8.0, 0.8))
	# The rope dragging a piece round in the crack, and working one back out.
	bus.piece_tugged.connect(func(_id: String) -> void:
		play("climb2_nut", -7.0, 0.7))
	bus.piece_taken.connect(func(_id: String, _item: String) -> void:
		play("climb2_cam_trigger", -3.0, 0.9))
	bus.piece_popped.connect(func(_id: String) -> void:
		if sync_fall_timing and _fall_delay > 0.0:
			var at := _pop_times[_fall_pops] if _fall_pops < _pop_times.size() else _fall_delay * 0.7
			_fall_pops += 1
			_schedule(at, "climb2_pop", 0.0, 1.0)
		else:
			play("climb2_pop"))
	bus.fall_started.connect(func(f: V2Fall) -> void:
		# The shoe or the hand going, then the air once you leave the rock.
		if sync_fall_timing and f != null:
			play("climb2_skate", -2.0)
			_schedule(FallClock.peel(f.drop_m), "climb2_whoosh", clampf(-7.0 + 1.5 * f.drop_m, -7.0, 0.0), 1.0)
		else:
			play("climb2_whoosh")
		_pop_times = FallClock.pop_times(f)
		_fall_delay = LookCamera.fall_catch_delay(f.drop_m) if (sync_fall_timing and f != null) else 0.0
		_fall_pops = 0
		_duck = T.DUCK_TIME + _fall_delay)
	bus.fall_caught.connect(func(f: V2Fall) -> void:
		var delay := LookCamera.fall_catch_delay(f.drop_m) if sync_fall_timing else 0.0
		_fall_delay = 0.0
		# No rope on a boulder: just the thump into the pad.
		if f.lands_on != &"pad":
			_play_or_schedule(delay, "climb2_catch", 0.0, 1.0)
		if f.lands_on == &"ground":
			_play_or_schedule(delay, "climb_fall", 0.0, 0.95)
		elif f.lands_on == &"pad":
			_play_or_schedule(delay, "climb_fall", -6.0, 0.7)
		elif f.lands_on == &"ledge":
			_play_or_schedule(delay, "climb_fall", -2.0, 1.05)
		if f.drop_m > 4.0:
			_play_or_schedule(delay + (0.04 if delay > 0.0 else 0.0), "slack_twang", -6.0, 0.8))
	bus.rested.connect(func(kind: StringName) -> void:
		if kind != &"belay":
			play("climb_chalk"))
	bus.food_eaten.connect(func(_id: String, _gas: float) -> void: play("climb_eat"))
	bus.crux_entered.connect(func(_id: String) -> void: play("climb_crux", -8.0))
	bus.crux_sent.connect(func(_id: String, clean: bool) -> void:
		if clean:
			play("climb2_sent", -4.0)
		else:
			play("climb2_sent", -8.0, 0.85))
	bus.pitch_finished.connect(func(_p: int) -> void:
		_pitch_ready = false
		play("climb_clip", -2.0, 0.9))
	bus.climb_finished.connect(func(r: V2Result) -> void:
		if r.success:
			play("climb_topout"))
	bus.effort_changed.connect(func(e: V2Effort) -> void: pump = e.pump)
	# Big-wall specials (thread 8, contract v2): each step of nailing, a
	# pendulum, hauling or a chimney. Wired by name so this works before
	# and after that event exists.
	if bus.has_signal(&"special_step"):
		bus.connect(&"special_step", func(kind: StringName, data: Dictionary) -> void: special_step(kind, data))


func _schedule(delay: float, id: String, volume_db := 0.0, pitch := 1.0) -> void:
	_scheduled.append({"wait": delay, "id": id, "db": volume_db, "pitch": pitch})


func _play_or_schedule(delay: float, id: String, volume_db := 0.0, pitch := 1.0) -> void:
	if delay > 0.0:
		_schedule(delay, id, volume_db, pitch)
	else:
		play(id, volume_db, pitch)


## Plays [param id] (a take of it, if it has takes) unless it just played.
func play(id: String, volume_db := 0.0, pitch := 1.0) -> bool:
	if _time - float(_last_at.get(id, -99.0)) < T.SOUND_GAP:
		return false
	_last_at[id] = _time
	var name := id
	var takes: int = TAKES.get(id, 0)
	if takes > 0:
		var last: int = _last_take.get(id, 0)
		# Any take but the last one.
		var take := randi_range(1, takes - 1) if last > 0 else randi_range(1, takes)
		if last > 0 and take >= last:
			take += 1
		_last_take[id] = take
		name = "%s_%d" % [id, take]
	played.append(name)
	if not mute:
		var sound := _sound()
		if sound:
			sound.play(name, volume_db, 0.06, pitch)
	return true


## Each frame: scheduled fall cues, breathing with the pump, gusts with wind and height.
func step(delta: float, wind: float, exposure: float) -> void:
	_time += delta
	if not _scheduled.is_empty():
		var keep: Array[Dictionary] = []
		for item in _scheduled:
			item.wait = float(item.wait) - delta
			if float(item.wait) <= 0.0:
				play(str(item.id), float(item.db), float(item.pitch))
			else:
				keep.append(item)
		_scheduled = keep
	_duck = maxf(_duck - delta, 0.0)
	_heartbeat(delta)
	if pump >= T.BREATH_FROM:
		_breath_wait -= delta
		if _breath_wait <= 0.0:
			var hard := (pump - T.BREATH_FROM) / (1.0 - T.BREATH_FROM)
			play("climb2_breath", lerpf(-12.0, -3.0, hard) + (T.DUCK_DB if _duck > 0.0 else 0.0), lerpf(0.95, 1.1, hard))
			_breath_wait = lerpf(2.6, 1.0, hard) * randf_range(0.9, 1.1)
	else:
		_breath_wait = minf(_breath_wait, 0.6)
	var gusty := clampf(wind * 0.7 + exposure * 0.4, 0.0, 1.0)
	if gusty > 0.15:
		_gust_wait -= delta
		if _gust_wait <= 0.0:
			play("slack_gust", lerpf(-16.0, -6.0, gusty), randf_range(0.85, 1.1))
			_gust_wait = lerpf(18.0, 6.0, gusty) * randf_range(0.7, 1.3)


## Your heart in your ears when a fall is close (ClimbFalls.dread): quicker
## and louder the closer it is, and quiet the moment it isn't.
func _heartbeat(delta: float) -> void:
	var falls := _session.sys.falls as ClimbFalls if _session and _session.sys else null
	var dread := falls.dread() if falls else 0.0
	if dread < 0.25:
		_beat_wait = 0.0
		return
	_beat_wait -= delta
	if _beat_wait <= 0.0:
		play("climb2_heartbeat", lerpf(-14.0, -4.0, dread))
		_beat_wait = beat_seconds(dread)


## Seconds between heartbeats at [param dread] (the overlay's dark edge
## pulses on the same beat).
static func beat_seconds(dread: float) -> float:
	return lerpf(0.95, 0.5, clampf(dread, 0.0, 1.0))


## Nailing: the pin's ring is the whole feedback, so each tap's tone has
## its own pitch (rising as it drives, a clear ring when it's home, a dead
## clack in rotten rock, a ping off the top, a thunk when it bottoms out).
const NAIL_TONES := {
	"rising": [1.0, -3.0], "ring": [1.32, 0.0], "clack": [0.62, -2.0],
	"ping": [1.6, -4.0], "thunk": [0.5, -1.0],
}
var _nail_taps := 0


## One step of a big-wall special (thread 8's special_step).
func special_step(kind: StringName, data: Dictionary) -> void:
	match String(kind):
		"nail":
			var stage := str(data.get("stage", "tap"))
			if stage == "tap":
				var tone: Array = NAIL_TONES.get(str(data.get("tone", "rising")), NAIL_TONES.rising)
				_nail_taps = _nail_taps + 1 if str(data.get("tone", "")) == "rising" else 0
				var rise := minf(_nail_taps * 0.04, 0.24)
				# Hammer taps come fast: let them through the gap.
				_last_at.erase("climb_pin")
				play("climb_pin", tone[1], float(tone[0]) + rise)
			elif stage == "popped":
				play("climb2_pop")
		"swing":
			match str(data.get("stage", "")):
				"lowered":
					play("climb2_rope_pull", -4.0, 0.8)
				"swing":
					play("climb2_whoosh", -4.0, 0.9 + 0.2 * clampf(float(data.get("peak", 0.5)), 0.0, 1.0))
				"missed":
					play("climb2_catch", -4.0, 1.2)
				"grabbed":
					play("climb2_slap")
		"haul":
			match str(data.get("stage", data.get("event", ""))):
				"snag", "jammed":
					play("climb2_catch", -6.0, 1.4)
				"freed":
					play("climb2_rope_pull", -2.0, 0.85)
				"docked":
					play("climb_clip")
		"chimney", "offwidth":
			play("climb_move", -3.0 if bool(data.get("slipped", false)) else -6.0, 0.75 if bool(data.get("slipped", false)) else 0.9)


func _offered(reading: Dictionary) -> void:
	match str(reading.get("kind", "cam")):
		"nut", "offset":
			play("climb2_nut", -5.0, 1.08)
		"pin":
			play("climb_pin", -6.0, 0.95)
		"booty":
			play("climb2_nut", -4.0, 0.85)
		_:
			play("climb2_cam_trigger", -4.0)


func _touch(session: ClimbSession, m: V2Move) -> void:
	var hold := session.wall.hold(m.hold_id) if session.wall else null
	var kind: StringName = hold.kind if hold else &"edge"
	var touch: Array = TOUCH.get(kind, TOUCH[&"edge"])
	var pitch: float = touch[1]
	if hold and kind == &"jug" and hold.size < 0.45:
		touch = TOUCH[&"edge"]
		pitch = 0.95
	play(touch[0], touch[2], pitch)


func _placed(session: ClimbSession, id: String) -> void:
	var piece := session.piece(id)
	var kind: StringName = piece.kind if piece else &"cam"
	match kind:
		&"nut":
			play("climb2_nut")
		&"pin":
			play("climb_pin")
		&"sling":
			play("climb_chalk", -4.0, 0.7)
		_:
			play("climb_cam")


func _sound() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("/root/Sound") if tree else null
