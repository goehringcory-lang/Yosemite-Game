class_name TripSounds
extends RefCounted
## The sounds of setting off and arriving on a timed trip (World._trip), so a
## drive, a shuttle ride or a long walk sounds like one as the screen fades,
## instead of passing in silence: a car door and its engine, the shuttle's
## air doors and bell, a few boot steps. Built by
## tools/audio/build_trip_sounds.gd; on foot it uses the footstep takes.

## Each trip kind (World.trip_kind): the sound as you set off, and as you arrive.
const SET_OFF := {"drive": "trip_car_off", "shuttle": "trip_shuttle_off"}
const ARRIVE := {"drive": "trip_car_in", "shuttle": "trip_shuttle_in"}
## On foot: steps a fraction of a second apart, walking off (quieter each
## step) and walking up (louder each step).
const STEP := "step_dirt"
const STEP_GAP := 0.2
const STEPS_OFF := 3
const STEPS_IN := 2
const STEP_DB := -4.0
const STEP_FALL_DB := 4.0


static func set_off(kind: String) -> void:
	if SET_OFF.has(kind):
		Sound.play(SET_OFF[kind], -2.0, 0.03)
	elif kind == "foot":
		_steps(STEPS_OFF, -STEP_FALL_DB)


static func arrive(kind: String) -> void:
	if ARRIVE.has(kind):
		Sound.play(ARRIVE[kind], -2.0, 0.03)
	elif kind == "foot":
		_steps(STEPS_IN, STEP_FALL_DB)


## [param count] footsteps, each [param step_db] louder than the last.
static func _steps(count: int, step_db: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var start := STEP_DB - (step_db * (count - 1) if step_db > 0.0 else 0.0)
	for i in count:
		var db := start + step_db * i
		if i == 0:
			Sound.play(STEP, db)
		elif tree:
			tree.create_timer(STEP_GAP * i, true, false, true).timeout.connect(Sound.play.bind(STEP, db))
