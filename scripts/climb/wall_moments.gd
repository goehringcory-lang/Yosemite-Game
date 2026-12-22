class_name WallMoments
extends RefCounted
## What the wall does while you climb it: stones come down, a gust tries to
## peel you off, a hold creaks under your hand, swifts burst out of a crack,
## or a treefrog is sitting in the jam you wanted.
##
## Each pitch gets one or two, planned as it starts ([method plan_pitch]) at
## rows you'll climb through, never on a crux, a stance or a boulder problem.
## Every one that can cost you something warns you first, and there is one
## answer to all of them: hold Down and tuck in against the rock. Climbing
## smartly out of the way is better still, and pays.
##
## - "rock": stones fall down your column. Be a column over when they land
##   (a small reward), or tucked in. Out in the open they hurt.
## - "gust": hold Down until it blows through. Hanging out in it is tiring.
## - "loose": the hold you grabbed is coming off (holds marked "loose" can be
##   read from below: they're cracked and dribble grit). Move on before it goes.
## - "swifts": white-throated swifts pour out of a crack beside you. Just that.
## - "frog", "lizard": somebody is sitting on a hold above. Climb by another
##   way and they stay to watch you; grab the hold and they're gone.
##
## No drawing and no input here: the screen feeds it time and whether you're
## tucked in ([method step]), and applies what comes back. [ClimbMomentsArt]
## draws it. Time only runs while you're free to answer, so placing gear or
## playing a crux never costs you a dodge.

## Seconds of warning, and how long each lasts after it.
const ROCK_WARN := 1.5
const ROCK_FALL := 0.45
const GUST_WARN := 1.2
const GUST_BLOW := 1.8
const LOOSE_SECONDS := 3.2
const SWIFTS_SECONDS := 2.4
## This far sideways of the stones (in columns) and they miss you.
const ROCK_CLEAR := 0.8
## What they take out of you: stamina and pump. A gust costs GUST_COST for
## each GUST_BEAT seconds you hang out in it.
const ROCK_COST := 9
const ROCK_PUMP := 1
const GUST_COST := 3
const GUST_BEAT := 0.6
const STARTLE_COST := 2
## Pump eased by dodging clean, and by leaving somebody their crack.
const DODGE_EASE := 1
const FRIEND_EASE := 1
## A pitch with this many rows or more gets a second moment.
const LONG_PITCH := 9
const FIRST_ROW := 2
## Rows between two moments on a pitch.
const GAP := 3
## Walls this high have swifts.
const SWIFT_WALL_FT := 350
## Pitch styles whose rock comes loose, and how many holds a pitch.
const LOOSE_STYLES := ["crack", "flake", "knobs", "chimney"]
const LOOSE_HOLDS := 2

## Row -> kind, for the moments still to come on this pitch.
var plan := {}
## The moment playing: {"kind", "t" (seconds in), "warn", "span" (seconds in
## all), and "col" for stones, "row" and "col" for who's sitting there}.
var active := {}
## What happened since the screen last looked: {"type", ...}.
var events: Array[Dictionary] = []
## How many you've got through unhurt this climb.
var handled := 0
var _last_kind := ""
var _braced := 0.0
var _exposed := 0.0


## Plans the pitch [param state] has just started, and marks its loose holds.
## [param season] is GameClock.Season and [param night] whether it's dark:
## frogs and lizards keep the hours they keep.
func plan_pitch(state: ClimbState, seed: int, season := 1, night := false) -> void:
	plan.clear()
	active = {}
	if state.route.boulder or state.is_snow():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + 104729 * (state.pitch + 1)
	_loosen(state, rng)
	var rows: Array[int] = []
	for r in range(FIRST_ROW, state.top_row - 1):
		if not r in state.crux_rows() and not r in state.spec.get("rest", []):
			rows.append(r)
	var want := 2 if state.top_row >= LONG_PITCH else 1
	for i in want:
		if rows.is_empty():
			return
		var kinds := kinds_for(state, season, night)
		if kinds.size() > 1:
			kinds.erase(_last_kind)
		var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
		var r: int = rows[rng.randi_range(0, rows.size() - 1)]
		plan[r] = kind
		_last_kind = kind
		rows.assign(rows.filter(func(other: int) -> bool: return absi(other - r) >= GAP))


## What can happen on this pitch. The first pitch of a climb and a top rope
## stay gentle: company, and at most a gust.
static func kinds_for(state: ClimbState, season := 1, night := false) -> Array[String]:
	var out: Array[String] = []
	var gentle := state.route.top_rope or (state.pitch == 0 and state.route.pitches.size() <= 2)
	if season != 3:
		if state.style() in ["crack", "flake", "chimney", "roof"]:
			out.append("frog")
		elif not night and not state.is_wet():
			out.append("lizard")
	if not night and state.route.total_height_ft() >= SWIFT_WALL_FT and season != 3:
		out.append("swifts")
	if state.style() != "chimney" and state.style() != "roof":
		out.append("gust")
		if state.is_windy():
			out.append("gust")
	if not gentle and state.style() != "roof":
		out.append("rock")
	return out


## Marks a couple of the pitch's holds loose, never the only way up from
## below, a crux, a stance, or a hold beside a bolt. Uses its own dice, so a
## seed's wall is the same wall.
func _loosen(state: ClimbState, rng: RandomNumberGenerator) -> void:
	if state.route.top_rope or not state.style() in LOOSE_STYLES or int(state.spec.get("diff", 1)) < 2:
		return
	var spots: Array[Vector2i] = []
	for r in range(2, state.top_row - 1):
		if r in state.crux_rows() or state.bolts.has(r):
			continue
		for c: int in state.holds.get(r, {}):
			var hold: Dictionary = state.holds[r][c]
			if hold.get("rest", false) or hold.get("fixed", false) or hold.has("booty") or int(state.line.get(r, -1)) == c:
				continue
			spots.append(Vector2i(c, r))
	for i in mini(LOOSE_HOLDS, spots.size()):
		var at: Vector2i = spots.pop_at(rng.randi_range(0, spots.size() - 1))
		state.holds[at.y][at.x]["loose"] = true


## You've moved onto a hold: starts what's waiting at this row, and sees
## whether you took a loose hold or somebody's seat.
func arrive(state: ClimbState) -> void:
	if state.status != ClimbState.Status.CLIMBING:
		active = {}
		return
	var kind: String = active.get("kind", "")
	if kind in ["frog", "lizard"] and state.row >= int(active.row):
		if state.row == int(active.row) and state.col == int(active.col):
			events.append({"type": "startled", "kind": kind, "row": active.row, "col": active.col})
			state.take_hit(STARTLE_COST, 0, "startled")
		else:
			handled += 1
			state.ease_pump(FRIEND_EASE)
			events.append({"type": "friend", "kind": kind, "row": active.row, "col": active.col})
		active = {}
	elif kind == "loose":
		active = {}
		handled += 1
		events.append({"type": "off_loose"})
	if state.hold_at(state.row, state.col).get("loose", false) and not is_danger():
		# Whatever else was going on, this is what matters now.
		active = {"kind": "loose", "t": 0.0, "warn": 0.0, "span": LOOSE_SECONDS, "row": state.row, "col": state.col}
		events.append({"type": "warn", "kind": "loose"})
		return
	if not active.is_empty():
		return
	for r: int in plan.keys():
		if r <= state.row:
			var next: String = plan[r]
			plan.erase(r)
			start(next, state)
			return


## Starts a moment now (the plan, tests and screenshots call it).
func start(kind: String, state: ClimbState) -> void:
	_braced = 0.0
	_exposed = 0.0
	match kind:
		"rock":
			active = {"kind": kind, "t": 0.0, "warn": ROCK_WARN * Settings.room(), "col": float(state.col)}
			active["span"] = float(active.warn) + ROCK_FALL
		"gust":
			active = {"kind": kind, "t": 0.0, "warn": GUST_WARN * Settings.room()}
			active["span"] = float(active.warn) + GUST_BLOW
		"swifts":
			active = {"kind": kind, "t": 0.0, "warn": 0.0, "span": SWIFTS_SECONDS}
		"frog", "lizard":
			var seat := _seat(state)
			if seat == Vector2i(-1, -1):
				return
			active = {"kind": kind, "t": 0.0, "warn": 0.0, "span": INF, "row": seat.y, "col": seat.x}
		"loose":
			active = {"kind": kind, "t": 0.0, "warn": 0.0, "span": LOOSE_SECONDS, "row": state.row, "col": state.col}
	events.append({"type": "warn", "kind": kind})


## A hold a couple of rows up for somebody to sit on, with another way past
## it: a crack if there is one, on the line you're likely to take.
func _seat(state: ClimbState) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_score := -1
	for r in [state.row + 2, state.row + 1, state.row + 3]:
		if r >= state.top_row or r in state.crux_rows() or state.holds.get(r, {}).size() < 2:
			continue
		for c: int in state.holds[r]:
			var hold: Dictionary = state.holds[r][c]
			if absi(c - state.col) > r - state.row or hold.has("booty") or hold.get("loose", false):
				continue
			var score := (2 if hold.get("crack", false) else 0) + (2 if int(state.line.get(r, -1)) == c else 0) + (1 if r == state.row + 2 else 0)
			if score > best_score:
				best_score = score
				best = Vector2i(c, r)
	return best


## True while something that can hurt you is on its way: Down tucks you in.
func is_danger() -> bool:
	return active.get("kind", "") in ["rock", "gust"]


## True while the gust itself is blowing.
func is_blowing() -> bool:
	return active.get("kind", "") == "gust" and float(active.t) >= float(active.warn)


## Runs the moment on. [param tucked] is Down held; [param col] is where the
## body is now, in columns (it may be between two). [param mild] is the Simple
## climbing assist: it all happens, and none of it costs you.
func step(delta: float, tucked: bool, col: float, state: ClimbState, mild := false) -> void:
	if active.is_empty():
		return
	active.t = float(active.t) + delta
	match String(active.kind):
		"rock":
			if float(active.t) >= float(active.span):
				var clear := absf(col - float(active.col)) >= ROCK_CLEAR
				active = {}
				if clear:
					handled += 1
					state.ease_pump(DODGE_EASE)
					events.append({"type": "dodged"})
				elif tucked or mild:
					handled += 1
					events.append({"type": "tucked", "kind": "rock"})
				else:
					events.append({"type": "hit", "kind": "rock"})
					state.take_hit(ROCK_COST, ROCK_PUMP, "rock")
		"gust":
			if is_blowing():
				if tucked or mild:
					_braced += delta
				else:
					_exposed += delta
					if _exposed >= GUST_BEAT:
						_exposed -= GUST_BEAT
						events.append({"type": "hit", "kind": "gust"})
						state.take_hit(GUST_COST, 0, "gust")
						if not state.pending.is_empty() or state.status != ClimbState.Status.CLIMBING:
							active = {}
							return
			if float(active.t) >= float(active.span):
				active = {}
				if _braced >= GUST_BLOW * 0.6:
					handled += 1
					events.append({"type": "tucked", "kind": "gust"})
		"loose":
			# you came off it some other way (a fall): it can't drop you twice
			if state.row != int(active.row) or state.col != int(active.col):
				active = {}
				return
			if float(active.t) >= float(active.span):
				var hold := state.hold_at(int(active.row), int(active.col))
				hold.erase("loose")
				hold["broken"] = true
				active = {}
				events.append({"type": "broke"})
				if mild:
					return
				state.peel("loose")
		"swifts":
			if float(active.t) >= float(active.span):
				active = {}


## Takes the events the screen hasn't seen yet.
func take_events() -> Array[Dictionary]:
	var out := events.duplicate()
	events.clear()
	return out
