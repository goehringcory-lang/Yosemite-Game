class_name VolleyballRally
extends RefCounted
## The rules of a pickup volleyball game, two a side, seen from the side:
## you and a partner on the left, two of the camp crew on the right. The
## screen (VolleyballScreen) draws it and turns keys into [method move] and
## [method press]; tests play it the same way.
##
## Each side gets three touches the beach way: a dig to the partner, a set,
## and the attack. You cover the front of your side and your partner the
## deep balls (behind [constant PARTNER_LINE]). A ball you dig, your partner
## sets for you to spike; a ball your partner digs comes to you to set, and
## your partner spikes. Press when the ball reaches you: the closer to the
## sweet spot (waist high for a dig or a set, the top of the set for a
## spike), the better the touch. A spike that's perfect is hard to dig; a
## soft one comes right back. The crew dig, set and attack on their own,
## and now and then put one into the net.
##
## Rally scoring: every rally wins a point, and whoever wins it serves.
## First to [member target] (by two, at most [constant CAP]) wins.
##
## Coordinates are the screen's (480 by 270), y down, the sand at GROUND_Y.

signal point_scored(team: int)
signal touched(who: int, kind: String, quality: String)
signal game_over(won: bool)

const GROUND_Y := 232.0
const LEFT_X := 56.0
const NET_X := 240.0
const RIGHT_X := 424.0
## The top of the net, about a tall camper and a half above the sand.
const NET_TOP := 176.0
const GRAVITY := 300.0
## Where a dig or a set is played: about waist high.
const CONTACT_Y := 206.0
## Where a set peaks for the hitter, and how high a spike is struck.
const SET_PEAK_Y := 136.0
## Your side's back court, your partner's to cover.
const PARTNER_LINE := 148.0
## Where each player stands to start a rally: you, partner, crew front, crew back.
const HOMES := [190.0, 110.0, 290.0, 372.0]
## How fast people move, pixels a second.
const YOU_SPEED := 150.0
const AI_SPEED := 135.0
## How far from you, side to side, the ball can be and still be played.
const REACH := 20.0
## How far above and below the sweet spot, and how long after a miss you
## can't swing again.
const WINDOW_Y := 18.0
const WHIFF_LOCK := 0.35
## How likely the crew are to dig your attack, by its quality ("free" is a
## ball sent over on the first or second touch).
const CREW_DIG := {"perfect": 0.5, "good": 0.78, "ok": 0.92, "free": 0.97, "serve": 0.94}
## How likely your partner is to dig the crew's attack, and to put a spike away.
const PARTNER_DIG := 0.78
const PARTNER_KILL := 0.45
## How often a crew attack goes into the net.
const CREW_NET := 0.08
const CAP := 11
## Seconds you can hold the ball before you serve anyway.
const SERVE_WAIT := 6.0
## Seconds between a point and the next serve.
const BETWEEN := 1.4

enum Phase { SERVE, FLIGHT, POINT, OVER }

var phase := Phase.SERVE
var target := 7
## Points: [yours, crew's]. Who serves next: 0 you, 1 the crew.
var score := [0, 0]
var serving := 1
## Each player's x, and where they're heading (AI) or the stick (you).
var xs: Array[float] = []
var _goal: Array[float] = []
var _dir := 0.0
## Jump height above the sand, per player (a spike or a block).
var lift: Array[float] = [0.0, 0.0, 0.0, 0.0]
## What each player is doing, for the drawing: "ready", "dig", "set", "spike", "serve", "cheer".
var pose: Array[String] = ["ready", "ready", "ready", "ready"]
var pose_age: Array[float] = [9.0, 9.0, 9.0, 9.0]
var ball := Vector2.ZERO
var vel := Vector2.ZERO
var ball_live := false
## Who should play the ball next (-1 nobody: it's going down), what touch it
## is ("dig", "set", "spike"), and the quality of the last attack over.
var next_player := -1
var next_kind := ""
var incoming := "serve"
## The team that touched the ball last, and the last touch's quality.
var last_team := -1
var last_quality := ""
## Rallies played, and how many touches you made and how many were perfect.
var rallies := 0
var your_touches := 0
var your_perfect := 0
var last_winner := -1

var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _whiff := 0.0
var _net_hit := false


func _init(seed := -1, to := 7) -> void:
	if seed >= 0:
		_rng.seed = seed
	else:
		_rng.randomize()
	target = to
	for h: float in HOMES:
		xs.append(h)
		_goal.append(h)
	_set_up_serve()


## Your stick: -1 left, 0 still, 1 right.
func move(dir: float) -> void:
	_dir = clampf(dir, -1.0, 1.0)


## True while it's your serve and the ball is in your hands.
func your_serve() -> bool:
	return phase == Phase.SERVE and serving == 0 and _wait <= 0.0


## How a press right now would go: "perfect", "good", "ok", or "" (no
## touch: out of reach, or not yours).
func press_quality() -> String:
	if your_serve():
		return "perfect"
	if phase != Phase.FLIGHT or next_player != 0 or _whiff > 0.0:
		return ""
	var sweet := SET_PEAK_Y if next_kind == "spike" else CONTACT_Y
	var dx := absf(ball.x - xs[0]) / (REACH * _room())
	var dy := absf(ball.y - sweet) / (WINDOW_Y * _room())
	if dx > 1.0 or dy > 1.0:
		return ""
	var off := maxf(dx, dy)
	if off <= 0.4:
		return "perfect"
	return "good" if off <= 0.75 else "ok"


## Swing (the interact key): serves, digs, sets or spikes when the ball is in
## reach; otherwise a whiff that locks you out for a moment.
func press() -> void:
	if your_serve():
		_serve(0)
		return
	if phase != Phase.FLIGHT:
		return
	var q := press_quality()
	if q == "":
		if next_player == 0 and _whiff <= 0.0:
			_whiff = WHIFF_LOCK
			_pose(0, "dig")
		return
	your_touches += 1
	if q == "perfect":
		your_perfect += 1
	_touch(0, q)


## Moves the game on by [param delta] seconds.
func step(delta: float) -> void:
	for i in 4:
		pose_age[i] += delta
		lift[i] = maxf(0.0, lift[i] - delta * 60.0)
	_whiff = maxf(0.0, _whiff - delta)
	match phase:
		Phase.SERVE:
			_walk(delta)
			_wait -= delta
			if serving == 1 and _wait <= 0.0:
				_serve(1)
			elif serving == 0 and _wait <= -SERVE_WAIT:
				_serve(0)
			elif serving == 0:
				ball = Vector2(xs[0] + 6, GROUND_Y - 34)
		Phase.FLIGHT:
			_walk(delta)
			_fly(delta)
		Phase.POINT:
			_walk(delta)
			if ball_live:
				_fly(delta)
			_wait -= delta
			if _wait <= 0.0:
				if score[0] >= target or score[1] >= target:
					if absf(score[0] - score[1]) >= 2 or maxi(score[0], score[1]) >= CAP:
						phase = Phase.OVER
						game_over.emit(score[0] > score[1])
						return
				_set_up_serve()


## Where the ball will be, side to side, when it next comes down through
## height [param y] (or INF if it won't).
func predict_x(y: float) -> float:
	var t := _time_to(y)
	return INF if t < 0.0 else ball.x + vel.x * t


## True when the game is won or lost.
func is_over() -> bool:
	return phase == Phase.OVER


func won() -> bool:
	return phase == Phase.OVER and score[0] > score[1]


# ------------------------------------------------------------------ the play

func _room() -> float:
	return Settings.room()


func _pace() -> float:
	return Settings.pace()


func _set_up_serve() -> void:
	phase = Phase.SERVE
	ball_live = false
	next_player = -1
	_net_hit = false
	for i in 4:
		_goal[i] = HOMES[i]
		pose[i] = "ready"
	if serving == 0:
		_goal[0] = LEFT_X + 10.0
		_goal[1] = 150.0
		_wait = 0.4
	else:
		_goal[3] = RIGHT_X - 10.0
		_goal[2] = 300.0
		_wait = 1.2
		xs[3] = _goal[3]
		ball = Vector2(xs[3] - 6, GROUND_Y - 34)


func _serve(team: int) -> void:
	var server := 0 if team == 0 else 3
	phase = Phase.FLIGHT
	ball_live = true
	_pose(server, "serve")
	last_team = team
	rallies += 1
	if team == 0:
		ball = Vector2(xs[0] + 6, GROUND_Y - 40)
		_send_over(0, _rng.randf_range(300, 400), 1.25, "serve")
	else:
		ball = Vector2(xs[3] - 6, GROUND_Y - 40)
		_send_over(1, _rng.randf_range(LEFT_X + 30, NET_X - 30), 1.45, "serve")


## Sends the ball from where it is over the net to x [param to] at contact
## height, taking [param flight] seconds (stretched so it clears the net).
func _send_over(team: int, to: float, flight: float, quality: String) -> void:
	incoming = quality
	var aim := Vector2(to, CONTACT_Y)
	var t := flight / _pace()
	for _i in 8:
		var v := _launch(ball, aim, t)
		var tn := (NET_X - ball.x) / v.x if absf(v.x) > 0.01 else -1.0
		if tn < 0.0 or ball.y + v.y * tn + 0.5 * GRAVITY * tn * tn < NET_TOP - 8.0:
			break
		t *= 1.15
	vel = _launch(ball, aim, t)
	_receiver(1 - team, to)


## Who on [param team] plays a ball coming down at [param x].
func _receiver(team: int, x: float) -> void:
	if team == 0:
		next_player = 1 if x < PARTNER_LINE else 0
	else:
		next_player = 2 if absf(x - xs[2]) <= absf(x - xs[3]) else 3
	next_kind = "dig"
	if next_player != 0:
		_goal[next_player] = clampf(x, LEFT_X if team == 0 else NET_X + 12, NET_X - 12 if team == 0 else RIGHT_X)


func _launch(from: Vector2, to: Vector2, t: float) -> Vector2:
	var d := to - from
	return Vector2(d.x / t, (d.y - 0.5 * GRAVITY * t * t) / t)


## Seconds until the ball next comes down through height [param y], or -1.
func _time_to(y: float) -> float:
	# y(t) = ball.y + vel.y t + G t^2 / 2 = y, the later root
	var a := 0.5 * GRAVITY
	var b := vel.y
	var c := ball.y - y
	var disc := b * b - 4.0 * a * c
	if disc < 0.0:
		return -1.0
	var t := (-b + sqrt(disc)) / (2.0 * a)
	return t if t >= 0.0 else -1.0


func _walk(delta: float) -> void:
	var lo := [LEFT_X - 16.0, LEFT_X - 16.0, NET_X + 10.0, NET_X + 10.0]
	var hi := [NET_X - 10.0, NET_X - 10.0, RIGHT_X + 16.0, RIGHT_X + 16.0]
	if phase == Phase.SERVE and serving == 0:
		xs[0] = move_toward(xs[0], _goal[0], YOU_SPEED * 2.0 * delta)
	else:
		xs[0] = clampf(xs[0] + _dir * YOU_SPEED * _pace() * delta, lo[0], hi[0])
	for i in range(1, 4):
		xs[i] = clampf(move_toward(xs[i], _goal[i], AI_SPEED * _pace() * delta), lo[i], hi[i])


func _fly(delta: float) -> void:
	var dt := delta * _pace()
	var was := ball
	vel.y += GRAVITY * dt
	ball += vel * dt
	# the net: a ball crossing below its top drops back on the hitter's side
	if not _net_hit and (was.x - NET_X) * (ball.x - NET_X) < 0.0 and ball.y > NET_TOP:
		_net_hit = true
		ball.x = NET_X + (-3.0 if was.x < NET_X else 3.0)
		vel.x = -vel.x * 0.15
		vel.y = maxf(vel.y, 0.0)
		next_player = -1
	if phase == Phase.FLIGHT and next_player >= 1 and vel.y > 0.0:
		_ai_contact()
	if ball.y >= GROUND_Y:
		ball.y = GROUND_Y
		if phase == Phase.FLIGHT:
			_ground()
		vel = Vector2(vel.x * 0.3, -absf(vel.y) * 0.25)
		if absf(vel.y) < 20.0:
			ball_live = false


## An AI player reaches the ball: a dig, a set, or a spike (struck at the
## top of the set, so it's met higher up).
func _ai_contact() -> void:
	var i := next_player
	var height := SET_PEAK_Y + 14.0 if next_kind == "spike" else CONTACT_Y
	if ball.y < height:
		return
	if absf(ball.x - xs[i]) > REACH * 1.2:
		return # not there in time: it goes down
	var team := 0 if i < 2 else 1
	if next_kind == "dig":
		var chance: float = PARTNER_DIG if team == 0 else float(CREW_DIG.get(incoming, 0.85))
		if _rng.randf() > chance:
			# shanked off the arms, out of play
			_pose(i, "dig")
			last_team = team
			# team 0 shanks it off to the left, the crew off to the right
			vel = Vector2((-1.0 if team == 0 else 1.0) * _rng.randf_range(110, 170), -_rng.randf_range(120, 200))
			next_player = -1
			touched.emit(i, "dig", "shank")
			return
	_touch(i, "good")


## Player [param i] plays the ball with [param quality].
func _touch(i: int, quality: String) -> void:
	var team := 0 if i < 2 else 1
	last_team = team
	last_quality = quality
	var kind := next_kind
	touched.emit(i, kind, quality)
	var mate: int = (1 - i) if team == 0 else (5 - i)
	var dir := 1.0 if team == 0 else -1.0
	match kind:
		"dig":
			_pose(i, "dig")
			# up to the partner, near the net
			var to := NET_X - dir * 40.0
			if team == 0 and quality == "ok":
				to = NET_X - dir * _rng.randf_range(55, 80)
			ball.y = minf(ball.y, CONTACT_Y)
			_goal[mate] = to
			if mate == 0:
				vel = _launch(ball, Vector2(clampf(xs[0] + (to - xs[0]) * 0.35, LEFT_X, NET_X - 16), CONTACT_Y), 1.15 / _pace())
			else:
				vel = _launch(ball, Vector2(to, CONTACT_Y), 1.05 / _pace())
			next_player = mate
			next_kind = "set"
		"set":
			_pose(i, "set")
			if i != 0:
				_goal[i] = HOMES[i]
			# up high for the hitter: you take it where you stand
			var hitter := mate
			var spot := NET_X - dir * 30.0
			if hitter == 0:
				spot = clampf(xs[0], NET_X - 70.0, NET_X - 16.0)
			_goal[hitter] = spot
			ball.y = minf(ball.y, CONTACT_Y)
			var peak := SET_PEAK_Y - (6.0 if quality == "perfect" else 0.0)
			var rise := ball.y - peak
			var up := sqrt(2.0 * GRAVITY * maxf(rise, 4.0))
			var t_up := up / GRAVITY
			# reach the peak above the spot, then fall on into the hit
			vel = Vector2((spot - ball.x) / (t_up + 0.12), -up)
			next_player = hitter
			next_kind = "spike"
		"spike":
			_pose(i, "spike")
			lift[i] = 14.0
			if i != 0:
				_goal[i] = HOMES[i]
			_attack(team, quality)


func _attack(team: int, quality: String) -> void:
	ball.y = minf(ball.y, SET_PEAK_Y + 14.0)
	if team == 1 and _rng.randf() < CREW_NET:
		vel = _launch(ball, Vector2(NET_X - 2.0, NET_TOP + 24.0), 0.45 / _pace())
		next_player = -1
		incoming = "free"
		return
	var flight := {"perfect": 0.55, "good": 0.75, "ok": 1.05}.get(quality, 0.9) as float
	var to: float
	if team == 0:
		var q := quality
		if quality == "good" and _rng.randf() < PARTNER_KILL * 0.3:
			q = "perfect"
		# aim at the gap between the crew
		var gap := (xs[2] + xs[3]) / 2.0
		to = clampf(gap + _rng.randf_range(-40, 40) if q != "perfect" else (RIGHT_X - 24.0 if absf(xs[3] - (RIGHT_X - 24.0)) > 60.0 else NET_X + 40.0), NET_X + 24, RIGHT_X - 12)
		_send_over(0, to, flight, q)
	else:
		# away from you: deep past your partner's reach, or in front of you
		if _rng.randf() < 0.5:
			to = _rng.randf_range(LEFT_X + 10, PARTNER_LINE - 10)
			_send_over(1, to, 0.8, "good")
		else:
			var far := xs[0] - 70.0 if xs[0] > (PARTNER_LINE + NET_X) / 2.0 else xs[0] + 50.0
			to = clampf(far + _rng.randf_range(-15, 15), PARTNER_LINE + 4, NET_X - 14)
			_send_over(1, to, 0.85, "good")


func _ground() -> void:
	var side := 0 if ball.x < NET_X else 1
	var out := ball.x < LEFT_X - 8.0 or ball.x > RIGHT_X + 8.0
	var loser := last_team if out else side
	_point(1 - loser)


func _point(team: int) -> void:
	score[team] += 1
	serving = team
	last_winner = team
	phase = Phase.POINT
	next_player = -1
	_wait = BETWEEN
	for i in 4:
		if (i < 2) == (team == 0):
			_pose(i, "cheer")
	point_scored.emit(team)


func _pose(i: int, what: String) -> void:
	pose[i] = what
	pose_age[i] = 0.0
