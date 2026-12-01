extends Node
## Films the climbing screen being played: a scripted climber reaches and
## grabs hold by hold (through the same reach the keys drive), places gear
## or clips every few moves, passes or misses cruxes, and can be made to fall,
## so the motion of moves, falls, catches and sends can be watched frame by
## frame. Needs a window (not --headless). Use Godot's movie writer:
##   xvfb-run godot --path . --fixed-fps 30 --write-movie /tmp/f/frame.png \
##       res://tools/shots/climb_film.tscn
## then ffmpeg -framerate 30 -i /tmp/f/frame%08d.png out.mp4
## Environment:
##   FILM_ROUTE   route id (default nutcracker)
##   FILM_PITCH   pitch to start on (default 0)
##   FILM_HOUR    game hour (default 11)
##   FILM_MOVES   moves before it stops (default 14)
##   FILM_FALL    move number to fall on (a missed crux; default -1 = never)
##   FILM_GEAR    place or clip every this many moves (default 3)
##   FILM_TAIL    seconds to keep filming after the last move (default 2.5)
##   FILM_SEND    1 = jump to the last moves of the last pitch and top out


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


func _wait(seconds: float) -> void:
	var frames := maxi(int(round(seconds * 30.0)), 1)
	for i in frames:
		await get_tree().process_frame


func _ready() -> void:
	var route: RouteData = load("res://data/routes/%s.tres" % _env("FILM_ROUTE", "nutcracker"))
	Gear.owned = {"climbing_shoes": 1, "chalk_bag": 1, "harness": 1, "quickdraw": 8, "rope": 1, "cam": 8}
	for id: String in route.required_gear:
		Gear.owned[id] = maxi(int(Gear.owned.get(id, 0)), int(route.required_gear[id]))
	Inventory.items.clear()
	Inventory.add("trail_mix", 3)
	Inventory.add("acorn_cake", 4)
	GameClock.paused = true
	GameClock.minutes = int(_env("FILM_HOUR", "11")) * 60
	var game: ClimbMinigame = load("res://scenes/climb/climb_minigame.tscn").instantiate()
	game.setup(route, 4)
	var send := _env("FILM_SEND", "0") == "1"
	game.state.pitch = route.pitches.size() - 1 if send else int(_env("FILM_PITCH", "0"))
	game.state._start_pitch()
	add_child(game)
	await get_tree().process_frame
	game.skip_intro()
	game._scout_t = -1.0
	if send:
		# A few moves under the top.
		var st := game.state
		st.row = maxi(st.top_row - 4, 1)
		st.col = _nearest(st, st.row, st.col)
		game._shown = Vector2(st.col, st.row)
		game._view_row = st.row
	await _wait(1.0)
	var fall_at := int(_env("FILM_FALL", "-1"))
	var gear_every := int(_env("FILM_GEAR", "3"))
	var moves := int(_env("FILM_MOVES", "14"))
	for i in moves:
		var st := game.state
		if st.status != ClimbState.Status.CLIMBING:
			break
		if gear_every > 0 and i % gear_every == gear_every - 1:
			var before := Vector3i(st.col, st.row, st.pitch)
			if st.protect():
				game._act_t = 0.0
				game._act_kind = "protect"
				if st.pending.is_empty() and not st.protection.is_empty():
					st.protection.back()["quality"] = "good"
			game._after_action(before)
			await _resolve(game, false)
			await _wait(0.5)
		if i == fall_at:
			# Come off: the hands let go and the rope (or the pad) catches.
			var before := Vector3i(st.col, st.row, st.pitch)
			st._fall()
			game._after_action(before)
			await _wait(2.2)
			continue
		var dx := _cheapest(st)
		if game.start_reach(dx):
			var r := game.reaching
			await _wait(r.duration * r.center)
			game._grab()
		else:
			var before := Vector3i(st.col, st.row, st.pitch)
			st.move(dx)
			game._after_action(before)
		await _resolve(game, true)
		await _wait(0.35)
	await _wait(float(_env("FILM_TAIL", "2.5")))
	get_tree().quit()


## Passes any crux or placing check the move or the gear brought up.
func _resolve(game: ClimbMinigame, _move: bool) -> void:
	var guard := 0
	while game._phase == ClimbMinigame.Phase.CRUX and guard < 8:
		guard += 1
		await _wait(0.5)
		if game._phase != ClimbMinigame.Phase.CRUX:
			break
		if game._crux.has("check"):
			game.state.resolve_crux("good")
			if not game.state.protection.is_empty():
				game.state.protection.back()["quality"] = "good"
			game._phase = ClimbMinigame.Phase.CLIMB
			game._crux = {}
			game._after_action(Vector3i(-1, -1, game.state.pitch))
		elif game._crux.get("kind", "") == "pumped":
			game.eat_next()
			game._start_crux()
		else:
			game._resolve_crux("good")


func _nearest(st: ClimbState, r: int, c: int) -> int:
	for d in ClimbState.COLUMNS:
		for s in [c - d, c + d]:
			if not st.hold_at(r, s).is_empty():
				return s
	return c


func _cheapest(state: ClimbState) -> int:
	var best := 0
	var best_cost := 9999
	for dx in [-1, 0, 1]:
		var r := state.row + 1
		if state.hold_at(r, state.col + dx).is_empty():
			continue
		var cost := state.move_cost(r, state.col + dx)
		if state.bolts.has(r) and absi(int(state.bolts[r]) - (state.col + dx)) > 1:
			cost += 20
		if cost < best_cost:
			best = dx
			best_cost = cost
	return best
