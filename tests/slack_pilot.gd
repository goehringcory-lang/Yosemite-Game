class_name SlackPilot
extends RefCounted
## Somebody to walk a slackline in tests: watches a [SlacklineState], a beat
## late as people are, and presses left, right, up, down and E the way a
## player would. [member delay] 0 is a perfectly quick hand.

## Seconds between seeing the lean and pressing a key for it.
var delay := 0.22
## How far off a lean has to be heading before a key goes down.
var slack := 0.14
## Seconds ahead they judge a lean by, and how much they misjudge it.
var ahead := 0.3
var clumsy := 0.0
## Soft knees when the line swings this far.
var settle_at := 0.75
## Which chains to work through, in order; empty for a plain walk. How many
## poses deep to go in each before standing up.
var chains: Array[String] = []
var deep := 2
## Seconds of steadiness wanted before starting a trick.
var trick_flow := 0.0
var tally := {}

var _seen: Array[Vector3] = []
var _clock := 0.0
var _next := 0
var _err := 0.0
var _err_t := 0.0
var _rng := RandomNumberGenerator.new()
var _push := 0.0
var _down := false
var _wait := 0.0


func _init(seed := 1) -> void:
	_rng.seed = seed


## One frame for [param s], counting what happened in [member tally].
func step(s: SlacklineState, dt: float) -> void:
	step_quiet(s, dt)
	for e in s.take_events():
		tally[e.kind] = int(tally.get(e.kind, 0)) + 1


## One frame, leaving the events for somebody else to take.
func step_quiet(s: SlacklineState, dt: float) -> void:
	var d := decide(s, dt)
	match d.act:
		"further":
			s.push_on()
		"up":
			s.stand_up()
		"low", "stand", "turn":
			if s.start_trick(d.act):
				_next += 1
				_wait = 0.25
	s.step(dt, d.push, d.walk, d.down)


## What they'd do this frame: {"push" (-1, 0 or 1), "walk" (0 or 1), "down",
## "act" ("" for nothing, "further" or "up" in a pose, or the chain to start)}.
func decide(s: SlacklineState, dt: float) -> Dictionary:
	var act := ""
	_clock += dt
	_err_t -= dt
	if _err_t <= 0.0:
		_err_t = _rng.randf_range(0.3, 0.7)
		_err = _rng.randfn(0.0, clumsy)
	_seen.append(Vector3(_clock, s.lean, s.lean_speed))
	while _seen.size() > 1 and _seen[1].x <= _clock - delay:
		_seen.pop_front()
	var see := _seen[0]
	var h := see.y + see.z * (ahead) + _err
	if absf(h) > slack:
		_push = -signf(h)
	elif absf(h) < slack * 0.5 or signf(h) == signf(_push):
		_push = 0.0
	if not _down and absf(s.sway) > settle_at and not s.posing():
		_down = true
	elif _down and absf(s.sway) < settle_at * 0.4 and absf(s.sway_speed) < 1.5:
		_down = false
	var walk := 1.0
	if s.posing():
		walk = 0.0
		if s.stuck:
			_wait -= dt
			if _wait <= 0.0:
				if s.chain.size() < deep and not s.next_pose().is_empty() and absf(see.y) < 0.35:
					act = "further"
					_wait = 0.25
				else:
					act = "up"
	elif _next < chains.size() and s.can_trick() and not _down and s.steady_time >= trick_flow and absf(see.y) < 0.2:
		act = chains[_next]
	return {"push": _push, "walk": 0.0 if _down else walk, "down": _down, "act": act}


## Call when the pose [method decide] asked for was struck by other means.
func started() -> void:
	_next += 1
	_wait = 0.25


## Walks [param s] to an end (or [param limit] seconds of it).
func walk(s: SlacklineState, limit := 180.0, dt := 1.0 / 60.0) -> void:
	while s.status == SlacklineState.Status.WALKING and s.time < limit:
		step(s, dt)
