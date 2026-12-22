class_name ClimbLiveBot
extends RefCounted
## Plays the climbing screen the way a person does: only with key events, in
## real time, a beat late and a little off. It reaches and lets go, plays
## every crux on the wall, tucks in from stones and gusts, throws now and
## then, and puts its feet back on when they cut loose. Placing gear, nailing
## and hauling have their own tests, so those are answered for it.
## Used by climb_live_test and tools/shots/climb_play_film.

## How far off its timing is (a standard deviation), in seconds.
var error := 0.045
## Seconds it looks before each move.
var beat := 0.28
## How often it throws when it could, 0..1, and whether it minds the wall.
var throws := 0.25
var careful := true
var rng := RandomNumberGenerator.new()
## What it met, for the report: "timing" -> 3 and so on.
var met := {}
var results := {}

var _wait := 0.6
var _held := {}
var _aim := {}
var _last := ""
var _since_gear := 0


func _init(seed := 1) -> void:
	rng.seed = seed


func step(game: ClimbMinigame, delta: float) -> void:
	_wait -= delta
	match game._phase:
		ClimbMinigame.Phase.CRUX:
			_crux(game, delta)
		ClimbMinigame.Phase.CLIMB:
			_last = ""
			_climb(game)
		ClimbMinigame.Phase.NIGHT:
			_let_all_go(game)
			game._night_age = 2.0
			tap(game, "interact")


func tap(game: ClimbMinigame, action: String) -> void:
	press(game, action)
	release(game, action)


func press(game: ClimbMinigame, action: String) -> void:
	_held[action] = true
	Input.action_press(action)
	game._input(_event(action, true))


func release(game: ClimbMinigame, action: String) -> void:
	_held.erase(action)
	Input.action_release(action)
	game._input(_event(action, false))


func _event(action: String, down: bool) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = down
	return ev


## Holds just [param actions].
func hold(game: ClimbMinigame, actions: Array) -> void:
	for a: String in _held.keys():
		if not a in actions:
			release(game, a)
	for a: String in actions:
		if not _held.has(a):
			press(game, a)


func _let_all_go(game: ClimbMinigame) -> void:
	hold(game, [])


func _off() -> float:
	return rng.randfn(0.0, error)


# ---------------------------------------------------------------- climbing

func _climb(game: ClimbMinigame) -> void:
	var s := game.state
	if s.status != ClimbState.Status.CLIMBING:
		_let_all_go(game)
		return
	if game.reaching:
		if not _aim.has("reach"):
			_aim = {"reach": game.reaching.duration * game.reaching.center + _off()}
		if game.reaching.held >= float(_aim.reach):
			_aim = {}
			_let_all_go(game)
			_wait = beat
		return
	_aim = {}
	if careful and game.moments.is_danger():
		if game._move_t >= 1.0 and float(game.moments.active.t) > 0.35:
			hold(game, ["move_down"])
		return
	_let_all_go(game)
	if _wait > 0.0 or game._move_t < 1.0:
		return
	_wait = beat
	if s.is_pumped() or (s.stamina < 45 and not s.is_at_belay() and s.can_shake()) or (s.is_at_belay() and s.can_eat() and s.stamina < 70):
		tap(game, "interact")
		return
	_since_gear += 1
	if _since_gear >= 3 and s.can_place_cam():
		_since_gear = 0
		tap(game, "use_tool")
		return
	if s.can_clip():
		tap(game, "use_tool")
		return
	if s.stamina > 50 and rng.randf() < throws:
		for dx in [0, -1, 1]:
			if s.can_throw(dx) and not s.can_jug(dx) and not s.can_aid(dx):
				press(game, "assist")
				press(game, _arrow(dx))
				_held.erase("assist")
				Input.action_release("assist")
				return
	var best := 99
	var best_cost := 999
	for dx in [0, -1, 1]:
		var hold_ := s.hold_at(s.row + 1, s.col + dx)
		if hold_.is_empty():
			continue
		var cost := s.move_cost(s.row + 1, s.col + dx) + (30 if careful and hold_.get("loose", false) else 0)
		# Keep a way on from there.
		if s.row + 2 < s.top_row and not [-1, 0, 1].any(func(d: int) -> bool: return not s.hold_at(s.row + 2, s.col + dx + d).is_empty()):
			cost += 100
		if cost < best_cost:
			best = dx
			best_cost = cost
	if best != 99:
		press(game, _arrow(best))


func _arrow(dx: int) -> String:
	return {-1: "move_left", 0: "move_up", 1: "move_right"}[dx]


# ---------------------------------------------------------------- the cruxes

func _crux(game: ClimbMinigame, delta: float) -> void:
	var c := game._crux
	var kind := String(c.get("kind", ""))
	if kind != _last:
		_last = kind
		_aim = {}
		_wait = 0.2
		met[kind] = int(met.get(kind, 0)) + 1
		if kind != "throw":
			_let_all_go(game)
	if game._crux_grace > 0.0:
		return
	match kind:
		"pumped":
			if _wait <= 0.0:
				tap(game, "interact")
				_wait = 0.4
		"timing":
			if not _aim.has("at"):
				_aim = {"at": float(c.center) + _off() * float(c.speed), "passes": 1 + rng.randi() % 2}
			if c.passes >= _aim.passes and absf(float(c.pos) - float(_aim.at)) <= float(c.speed) * delta:
				tap(game, "use_tool")
				_aim = {}
		"dyno":
			if not c.holding:
				_aim = {"at": float(c.center) + _off() * float(c.speed)}
				press(game, "use_tool")
			elif float(c.charge) >= float(_aim.get("at", c.center)):
				release(game, "use_tool")
		"rhythm":
			if _wait <= 0.0:
				_wait = 0.19 + absf(_off())
				tap(game, "move_left" if c.left_next else "move_right")
		"mash":
			if _wait <= 0.0:
				_wait = 0.15 + absf(_off())
				tap(game, "move_up")
		_:
			_check(game, c.check)


func _check(game: ClimbMinigame, check: ClimbCheck) -> void:
	if check is ThrowCheck:
		if not _aim.has("at"):
			_aim = {"at": check.center + _off()}
		if check.charge >= float(_aim.at):
			_let_all_go(game)
	elif check is SaveCheck:
		if _wait <= 0.0:
			_wait = 0.38 + absf(_off())
			tap(game, {"left": "move_left", "right": "move_right", "up": "move_up"}[check.next()])
	elif check is SwingCheck:
		if check.angle >= check.green_from() + check.window * 0.2 and absf(check.speed) < 0.15:
			tap(game, "use_tool")
		elif check.amplitude() < SwingCheck.TARGET + 0.02:
			hold(game, ["move_right" if check.speed >= 0.0 else "move_left"])
		else:
			_let_all_go(game)
	elif check is LaybackCheck:
		if check.tension < (check.band_from() + check.band_to()) * 0.5:
			hold(game, ["use_tool"])
		else:
			_let_all_go(game)
			if _wait <= 0.0 and check.in_band():
				_wait = 0.2
				tap(game, "move_up")
	elif check is ClipCheck:
		if check.pos >= ClipCheck.CENTER + _aim.get_or_add("off", _off()) * 0.5:
			tap(game, "use_tool")
	elif check is BootyCheck:
		if absf(check.pos - check.center) < check.window * 0.3:
			tap(game, "use_tool")
	elif _wait <= -0.5:
		# Gear, pitons and the haul: answered for it.
		if check is PlaceCheck:
			game.state.resolve_crux("good")
			if not game.state.protection.is_empty():
				game.state.protection.back()["quality"] = "good"
			game._phase = ClimbMinigame.Phase.CLIMB
			game._crux = {}
			game._after_action(Vector3i(-1, -1, game.state.pitch))
		else:
			game._resolve_crux("good")
