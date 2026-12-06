class_name UltimateGame
extends RefCounted
## The rules of the Fletcher Creek Classic (UltimateScreen draws them): four
## a side on the sand flat at Merced Lake, seen from the sideline. Team 0 is
## yours (player 0 is you) and attacks to the right; team 1 attacks to the
## left. Whoever holds the disc can't run with it (they pivot) and has a
## stall count to throw; a throw flies to a teammate's lead, and a defender
## near its path can knock it down; a catch in the end zone you attack is a
## point. First to [constant TO_SCORE].
##
## Positions are in field pixels: x along the field (FIELD_L..FIELD_R), y
## across it, 0 at the far sideline to DEPTH at the near one.

signal point_scored(team: int)
signal turnover(by: int, how: String)
signal caught(who: int)
signal game_over(won: bool)

const FIELD_L := 20.0
const FIELD_R := 460.0
const END_W := 52.0
const DEPTH := 70.0
const TO_SCORE := 5
const PLAYERS := 8
const YOU := 0
## Pixels a second: you, a cutter, a defender.
const YOU_SPEED := 66.0
const CUT_SPEED := 60.0
const MARK_SPEED := 55.0
const DISC_SPEED := 190.0
## Seconds you may hold it; how long the AI holds before looking.
const STALL := 7.0
const LOOK_AFTER := 0.9
## A defender this near the disc's path gets a hand on it, this often.
const BLOCK_R := 9.0
## (the other side, who play together every week, a little more often)
const BLOCK_CHANCE := [0.24, 0.3]
## Your layout: how far you can dive for it, how often it's yours.
const LAYOUT_R := 18.0
const LAYOUT_CHANCE := 0.7
const LAYOUT_TIME := 0.6
## How near the receiver must be where it comes down to catch it.
const CATCH_R := 14.0
const CATCH_CHANCE := 0.94
const POINT_PAUSE := 1.6

var pos: Array[Vector2] = []
var vel: Array[Vector2] = []
var score := [0, 0]
## Which team has the disc, who's holding it (-1 while it flies), how long
## they've held it.
var offense := 0
var holder := -1
var held_for := 0.0
## The disc: where it is, and its flight (from, to, receiver, time, length).
var disc := Vector2.ZERO
var flying := false
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var receiver := -1
var flight_t := 0.0
var flight_len := 0.0
var _tried: Dictionary = {}
## Where each AI player is cutting to, and when they pick again.
var _cut: Array[Vector2] = []
var _cut_left: Array[float] = []
## Your own: the direction held (for moving and aiming) and a dive.
var stick := Vector2.ZERO
var aim := -1
var diving := 0.0
var pause := 0.0
var points_played := 0
var last_scorer := -1
var _rng := RandomNumberGenerator.new()


func _init(seed := -1) -> void:
	if seed >= 0:
		_rng.seed = seed
	else:
		_rng.randomize()
	for i in PLAYERS:
		pos.append(Vector2.ZERO)
		vel.append(Vector2.ZERO)
		_cut.append(Vector2.ZERO)
		_cut_left.append(0.0)
	_line_up(0)


static func team_of(i: int) -> int:
	return 0 if i < 4 else 1


## +1 for the team attacking right (yours), -1 for theirs.
static func dir_of(team: int) -> float:
	return 1.0 if team == 0 else -1.0


func is_over() -> bool:
	return score[0] >= TO_SCORE or score[1] >= TO_SCORE


func won() -> bool:
	return score[0] > score[1]


## Lines both teams up after a point: [param team] has the disc at its own
## end, the other team spread back to defend.
func _line_up(team: int) -> void:
	offense = team
	flying = false
	receiver = -1
	diving = 0.0
	var own_end := FIELD_L + END_W if team == 0 else FIELD_R - END_W
	var d := dir_of(team)
	for k in 4:
		var o := k + (0 if team == 0 else 4)
		var x := own_end + d * (8.0 + k * 22.0)
		pos[o] = Vector2(x, 10.0 + k * 17.0)
		var e := k + (4 if team == 0 else 0)
		pos[e] = Vector2(x + d * 34.0, 12.0 + k * 16.0)
		vel[o] = Vector2.ZERO
		vel[e] = Vector2.ZERO
	# on your team a teammate takes the disc in, so you can cut for it
	holder = 1 if team == 0 else 4
	held_for = 0.0
	disc = pos[holder]
	for i in PLAYERS:
		_cut_left[i] = 0.0


func step(delta: float) -> void:
	if is_over():
		return
	if pause > 0.0:
		pause -= delta
		if pause <= 0.0:
			_line_up(1 - last_scorer)
		return
	diving = maxf(diving - delta, 0.0)
	_move_people(delta)
	if flying:
		_fly(delta)
	elif holder >= 0:
		held_for += delta
		disc = pos[holder]
		if held_for >= STALL:
			_turn(holder, "stall")
		elif holder != YOU and held_for >= LOOK_AFTER:
			_ai_throw()


func _move_people(delta: float) -> void:
	for i in PLAYERS:
		var want := pos[i]
		var speed := CUT_SPEED
		if i == holder:
			vel[i] = Vector2.ZERO
			continue
		if i == YOU:
			if diving > 0.0:
				vel[i] = vel[i] * 0.85
				pos[i] = _clamp(pos[i] + vel[i] * delta)
				continue
			vel[i] = stick.limit_length(1.0) * YOU_SPEED
			pos[i] = _clamp(pos[i] + vel[i] * delta)
			continue
		if flying and i == receiver:
			want = _to
			speed = CUT_SPEED * 1.15
		elif team_of(i) == offense:
			_cut_left[i] -= delta
			if _cut_left[i] <= 0.0:
				_pick_cut(i)
			want = _cut[i]
		else:
			want = _mark_spot(i)
			speed = MARK_SPEED
			if flying and _nearest(team_of(i), _to) == i:
				want = _to
				speed = MARK_SPEED * 1.1
		var to := want - pos[i]
		vel[i] = to.normalized() * speed if to.length() > 2.0 else Vector2.ZERO
		pos[i] = _clamp(pos[i] + vel[i] * delta)


## A cutter picks somewhere to get open: downfield of the disc, across the
## field, inside the lines.
func _pick_cut(i: int) -> void:
	var d := dir_of(team_of(i))
	var ahead := _rng.randf_range(30.0, 150.0)
	_cut[i] = _clamp(Vector2(disc.x + d * ahead, _rng.randf_range(4.0, DEPTH - 4.0)))
	_cut_left[i] = _rng.randf_range(1.0, 2.0)


## Where defender [param i] stands: on the one they mark (the same place
## on the other team's line), a step goal-side; the holder's mark closer.
func _mark_spot(i: int) -> Vector2:
	var mark := (i + 4) % PLAYERS
	if mark == YOU and team_of(i) == 1:
		# the one who'd mark you trails a step behind you, so you can get free
		return pos[mark] + (pos[mark] - disc).normalized() * 12.0
	var goal_side := Vector2(dir_of(offense) * 10.0, 0.0)
	if mark == holder:
		return pos[mark] + Vector2(dir_of(offense) * 7.0, 4.0)
	return pos[mark] + goal_side


func _clamp(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, FIELD_L, FIELD_R), clampf(p.y, 0.0, DEPTH))


## How open [param i] is: how far the nearest defender is.
func openness(i: int) -> float:
	var best := 999.0
	for j in PLAYERS:
		if team_of(j) != team_of(i):
			best = minf(best, pos[j].distance_to(pos[i]))
	return best


func _nearest(team: int, at: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in PLAYERS:
		if team_of(i) == team and i != holder:
			var d := pos[i].distance_squared_to(at)
			if d < best_d:
				best = i
				best_d = d
	return best


## The AI holder looks off: the most open teammate, best if downfield; on
## your team, you whenever you're open.
func _ai_throw() -> void:
	var best := -1
	var best_score := -INF
	var d := dir_of(offense)
	for i in PLAYERS:
		if team_of(i) != offense or i == holder:
			continue
		var open := openness(i)
		var gain := (pos[i].x - pos[holder].x) * d
		var s := open + gain * 0.25
		if i == YOU and open > 16.0:
			s += 40.0
		if s > best_score:
			best_score = s
			best = i
	if best < 0:
		return
	if openness(best) < 18.0 and held_for < STALL - 1.5:
		return
	throw_to(best)


## The players you could throw to, for aiming: your teammates.
func teammates() -> Array[int]:
	var out: Array[int] = []
	for i in range(1, 4):
		out.append(i)
	return out


## The teammate you'd throw to with the stick held this way (or the most
## open, with it let go).
func aim_target() -> int:
	if holder != YOU:
		return -1
	var best := -1
	var best_score := -INF
	for i in teammates():
		var to := (pos[i] - pos[YOU]).normalized()
		var s := openness(i) * 0.05
		if stick.length() > 0.2:
			s += to.dot(stick.normalized()) * 10.0
		else:
			s += (pos[i].x - pos[YOU].x) * 0.01
		if s > best_score:
			best_score = s
			best = i
	return best


## Your button: throw (holding), lay out for it (on defence, while it
## flies near), or nothing.
func press() -> void:
	if is_over() or pause > 0.0:
		return
	if holder == YOU:
		var target := aim_target()
		if target >= 0:
			throw_to(target)
		return
	if flying and offense != 0 and diving <= 0.0:
		diving = LAYOUT_TIME
		var toward := (disc - pos[YOU])
		vel[YOU] = toward.normalized() * YOU_SPEED * 1.6
		var reach := disc.distance_to(pos[YOU])
		# not off the thrower's hand: once it's away and before it's caught
		var t := flight_t / flight_len
		if t > 0.25 and t < 0.92 and reach < LAYOUT_R and _rng.randf() < LAYOUT_CHANCE * (1.0 - 0.5 * reach / LAYOUT_R):
			_block(YOU, "layout")


func throw_to(i: int) -> void:
	var from := pos[holder]
	var dist := from.distance_to(pos[i])
	var lead := vel[i] * (dist / DISC_SPEED) * 0.8
	_from = from
	_to = _clamp(pos[i] + lead)
	flight_len = maxf(_from.distance_to(_to) / DISC_SPEED, 0.25)
	flight_t = 0.0
	receiver = i
	flying = true
	holder = -1
	held_for = 0.0
	_tried = {}
	disc = _from


func _fly(delta: float) -> void:
	flight_t += delta
	var t := clampf(flight_t / flight_len, 0.0, 1.0)
	disc = _from.lerp(_to, t)
	# a defender near the disc's path may get a hand to it (once a throw)
	for i in PLAYERS:
		if team_of(i) == offense or i == YOU or _tried.has(i):
			continue
		if pos[i].distance_to(disc) < BLOCK_R and t > 0.3 and t < 0.9:
			_tried[i] = true
			if _rng.randf() < BLOCK_CHANCE[team_of(i)]:
				_block(i, "block")
				return
	if t < 1.0:
		return
	flying = false
	if pos[receiver].distance_to(_to) < CATCH_R and _rng.randf() < CATCH_CHANCE:
		_catch(receiver)
	else:
		_turn(-1, "drop")


func _catch(i: int) -> void:
	holder = i
	held_for = 0.0
	disc = pos[i]
	caught.emit(i)
	var x := pos[i].x
	if (offense == 0 and x >= FIELD_R - END_W) or (offense == 1 and x <= FIELD_L + END_W):
		_score(offense)


func _block(by: int, how: String) -> void:
	flying = false
	disc = pos[by] if how == "layout" else disc
	_change(how, by)


## The disc goes over to the other team where it is: on a stall, a drop, or
## a block.
func _turn(_by: int, how: String) -> void:
	flying = false
	_change(how, -1)


func _change(how: String, by: int) -> void:
	offense = 1 - offense
	var pick := _nearest(offense, disc)
	if by >= 0 and team_of(by) == offense:
		pick = by
	holder = pick
	held_for = 0.0
	pos[pick] = _clamp(disc)
	disc = pos[pick]
	turnover.emit(by, how)
	# caught it in the end zone they attack? that's a point too
	var x := pos[pick].x
	if (offense == 0 and x >= FIELD_R - END_W) or (offense == 1 and x <= FIELD_L + END_W):
		# a turnover in the end zone is walked up to the line, not scored
		pos[pick].x = FIELD_R - END_W - 2.0 if offense == 0 else FIELD_L + END_W + 2.0
		disc = pos[pick]


func _score(team: int) -> void:
	score[team] += 1
	points_played += 1
	last_scorer = team
	point_scored.emit(team)
	holder = -1
	if is_over():
		game_over.emit(won())
		return
	pause = POINT_PAUSE


## For the test's bot: a decent player 0. Cuts for the end zone when your
## team has it, throws at once when holding, chases the disc on defence and
## dives when it's near.
func bot_input() -> Dictionary:
	var out := {"stick": Vector2.ZERO, "press": false}
	if holder == YOU:
		out.press = held_for > 0.3
		return out
	if offense == 0:
		var goal := Vector2(FIELD_R - END_W * 0.5, DEPTH * 0.5 + sin(points_played + pos[YOU].x * 0.02) * 24.0)
		if flying and receiver == YOU:
			goal = _to
		out.stick = (goal - pos[YOU]).normalized()
		return out
	# mark your player: in the lane between them and the disc
	var lane := pos[4].lerp(disc, 0.3)
	if flying:
		lane = disc
	out.stick = (lane - pos[YOU]).normalized() if lane.distance_to(pos[YOU]) > 3.0 else Vector2.ZERO
	out.press = flying and pos[YOU].distance_to(disc) < LAYOUT_R * 0.8
	return out
