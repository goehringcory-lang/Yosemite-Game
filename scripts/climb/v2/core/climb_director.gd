class_name ClimbDirector
extends RefCounted
## The v2 climb's coordinator (thread 1): runs the move pipeline, owns the
## phase table, the clock and the result, and applies cross-system effects in
## one place. It has no drawing, so tests and bots run a climb headless; the
## screen (ClimbScreenV2) is a thin layer of views and input over it.
##
## Rules it keeps: a system's fields are changed only by that system's own
## mutators, and mutators that touch more than one system are called here.

signal finished(result: V2Result)

## Phase -> the system that supplies it (its phases()). "director" phases
## are built in.
const PHASES := {
	&"read": &"director", &"climb": &"body", &"clip": &"rope", &"place": &"gear",
	&"fall": &"falls", &"belay": &"falls", &"special": &"cruxes", &"result": &"director",
	&"bivy": &"director",
}
## A night on the wall needs a real meal of at least this much energy (the
## same as the old climbing), and you wake at this time.
const BIVY_MEAL_ENERGY := ClimbState.BIVY_MEAL_ENERGY
const WAKE_MINUTES := ClimbState.WAKE_MINUTES
## What the partner says as each ending comes (the result card says the rest).
const ENDINGS := {
	&"spent": "You're empty and there's nothing left to eat. I'm lowering you.",
	&"night": "It's two in the morning. We're rapping off by headlamp.",
	&"lightning": "That was close! Lightning on the ridge. We're going down, now.",
	&"no_meal": "Night's coming and there's no real meal in the bag. We rap off hungry.",
	&"tries": "That's your skin and your arms for today. The problem will be here tomorrow.",
}
## Goes at a boulder problem in one session (the same as the old climbing).
const BOULDER_TRIES := ClimbState.BOULDER_TRIES
const PAD_NIGHT_LINE := "It's two in the morning. Grab the pad, we're done."
## A fall from a hand this far up the boulder (hips, metres) is a high one.
const PAD_HIGH_M := 3.0
## Minutes the partner takes to lower you back to the rock after a fall into space.
const LOWER_MINUTES := 2
## Gas (share of the cap) at which the partner warns you're nearly empty,
## and the share it must climb back over before the warning can come again.
const EMPTY_WARN := 0.12
const EMPTY_REARM := 0.35
const EMPTY_LINE_FOOD := "You're running on empty. Eat something before the next move."
const EMPTY_LINE_NONE := "You're running on empty and the food's gone. Hang on the rope and rest, or we go down."
const EMPTY_LINE_PAD := "You're running on empty and the food's gone. Make this one count."
const STORM_WARNING := "Thunder over the peaks. About an hour until the lightning: top out or get down."
## Verbs the director answers itself in these phases, before the phase sees them.
const CLIMB_VERBS := [&"rope", &"rack", &"rest", &"eat", &"cancel"]

var session: ClimbSession
var current: ClimbPhase
var done := false

var _phases := {}
var _retreat_armed := false
## True when the modifiers came from the game (not handed in by a test), so
## the weather in them is re-read as the day goes on.
var _world_mods := false
## What the partner lent you at the base (rack items): sizes the route's
## cracks take that you don't own. See PartnerRack.
var lent: Array[Dictionary] = []
## Today's weather on this wall (WallWeather), {} without the game clock.
var _conditions := {}
var _empty_warned := false
var _storm_warned := false


## Starts a climb of [param route]. [param mods] and [param rack] default to
## the game's (Gear, Settings, Perks); tests pass their own.
func setup(route: RouteData, seed := 0, mods: V2Modifiers = null, rack: V2Rack = null) -> ClimbSession:
	session = ClimbSession.new()
	session.route = route
	session.route_id = route.id if route else ""
	session.seed = seed
	session.result.route = route
	_world_mods = mods == null
	session.mods = mods if mods else V2Modifiers.from_world(route)
	var clock := _clock()
	if clock:
		session.start_minutes = int(clock.minutes)
		if _world_mods and route:
			_conditions = WallWeather.today(route.id)
	# A boulder problem has no rope: nothing on the harness to place or clip.
	session.rack = rack if rack else (V2Rack.new() if is_boulder() else V2Rack.from_gear())
	lent.clear()
	if rack == null and not is_boulder():
		lent = PartnerRack.lend(route, session.rack)
	ClimbSystems.build(session)
	_phases = {&"read": ReadPhase.new(), &"result": ResultPhase.new(), &"bivy": BivyPhase.new()}
	for system in session.sys.all():
		var given: Dictionary = system.phases()
		for phase: StringName in given:
			if PHASES.get(phase) == system.id():
				_phases[phase] = given[phase]
			else:
				push_warning("ClimbDirector: %s can't supply phase %s" % [system.id(), phase])
	session.bus.clipped.connect(_on_clipped)
	session.bus.piece_cleaned.connect(_on_piece_cleaned)
	session.bus.crux_sent.connect(_on_crux_sent)
	return session


## Begins the first pitch.
func start() -> void:
	session.bus.send(&"climb_started", [session.route_id])
	_begin_pitch(0)


## True on a boulder problem: no rope, falls onto the pad, a few tries.
func is_boulder() -> bool:
	return session != null and session.route != null and session.route.boulder


## Tries left, counting the one you're on (or about to make).
func tries_left() -> int:
	return maxi(BOULDER_TRIES - session.result.falls, 0)


func pitch_count() -> int:
	return session.sys.wall.pitch_count(session.route)


func _begin_pitch(index: int) -> void:
	session.pitch = index
	session.pieces.clear()
	if index > 0:
		_refresh_weather()
	session.wall = session.sys.wall.build_pitch(session.route, index, session.seed)
	session.sys.rope.reset_for_pitch()
	session.pose = session.sys.body.start_pose(session.wall)
	for system in session.sys.all():
		system.pitch_started()
	session.bus.send(&"pitch_started", [index])
	go(&"read")


## Changes phase. [param args] go to the new phase's enter().
func go(phase: StringName, args := {}) -> void:
	if not _phases.has(phase):
		push_warning("ClimbDirector: no phase %s (is %s's system missing it?)" % [phase, PHASES.get(phase, "?")])
		phase = &"climb" if _phases.has(&"climb") else &"read"
	var from := session.phase
	if current:
		current.exit()
	current = _phases[phase]
	current.name = phase
	session.phase = phase
	_retreat_armed = false
	session.bus.send(&"phase_changed", [from, phase])
	current.enter(self, args)


## True while a single Esc has armed retreat (waiting for a second Esc).
func retreat_armed() -> bool:
	return _retreat_armed


## A verb (ClimbInput) from the player or a bot. True if something used it.
func handle_verb(verb: StringName, pressed: bool) -> bool:
	if done or current == null:
		return false
	if pressed and verb != &"cancel":
		_retreat_armed = false
	if session.phase == &"climb" and verb in CLIMB_VERBS:
		var did := _climb_verb(verb, pressed)
		_check_endings()
		return did
	var used: bool
	if session.phase == &"belay" and verb == &"eat":
		used = pressed and eat()
	else:
		used = current.handle(verb, pressed)
	_check_endings()
	return used


func _climb_verb(verb: StringName, pressed: bool) -> bool:
	if not pressed:
		return false
	match verb:
		&"rope":
			var pieces: Array[V2Piece] = session.sys.rope.clippable()
			var piece_id := pieces[0].id if not pieces.is_empty() else ""
			if piece_id == "":
				# Nothing to clip: a horn in reach takes a sling off the rack.
				var slung := sling_horn()
				if slung == null:
					return false
				piece_id = slung.id
			go(&"clip", {"piece_id": piece_id})
			if session.phase == &"clip":
				current.handle(&"rope", true)
			return true
		&"rack":
			if not session.sys.gear.can_rack():
				return false
			go(&"place")
			return true
		&"rest":
			return can_rest() and rest()
		&"eat":
			return eat()
		&"cancel":
			if _retreat_armed:
				retreat()
			else:
				_retreat_armed = true
			return true
	return false


# ---------------------------------------------------------------- the pipeline

## The move of the next hand to [param hold_id], fully worked out but not
## taken: body.preview -> cruxes.constrain -> effort.price -> falls.risk.
## Pure (changes nothing, draws nothing).
func preview(hold_id: String, hip_shift := Vector2.ZERO) -> V2Move:
	var s := session.sys
	var move := s.body.preview(hold_id, hip_shift)
	if move.valid:
		s.cruxes.constrain(move)
	s.effort.price(move)
	s.falls.risk(move)
	return move


## Takes [param move] (from [method preview]). Returns false if it can't be
## taken. Spends its cost, moves the body, tells cruxes, then rolls for a
## fall once; topping out opens the belay.
func commit(move: V2Move) -> bool:
	if done or move == null or not move.valid or session.phase != &"climb":
		return false
	var s := session.sys
	var fell: bool = bool(s.falls.call("falls_now", move, false)) if s.falls.has_method("after_move") else s.falls.falls_now(move)
	spend(move.cost)
	session.result.moves += 1
	if fell:
		take_fall()
		return true
	s.body.commit(move)
	s.cruxes.committed(move)
	if s.falls.has_method("after_move"):
		s.falls.call("after_move", move)
	if s.body.at_top():
		_top_out()
		return true
	var hold := session.wall.hold(move.hold_id)
	var special: StringName = s.cruxes.special_at(hold.pos) if hold else &""
	if special != &"" and _phases.has(&"special"):
		go(&"special", {"kind": special})
		return true
	current.refresh()
	return true


## Spends [param cost]: pump and gas through effort, minutes on the clock.
func spend(cost: V2Cost) -> void:
	if cost == null:
		return
	session.sys.effort.apply(cost)
	session.minutes += cost.minutes


## Comes off: rope works out the fall, falls decides it, popped pieces are
## unclipped, the body hangs where it settles and the fall is paid for.
func take_fall(cause := "") -> V2Fall:
	var s := session.sys
	s.body.return_hand()
	if is_boulder():
		return _fall_on_pad(cause)
	if session.rope.pulling_for != "":
		s.rope.cancel_clip()
	var fall := s.rope.fall_geometry(session.pose.tie_in())
	if cause != "" and s.falls.has_method("note_cause"):
		s.falls.note_cause(cause)
	fall = s.falls.resolve(fall)
	for piece_id in fall.popped:
		s.rope.remove(piece_id)
	s.body.settle(fall.settle_pos)
	_back_to_rock()
	spend(fall.cost)
	session.result.falls += 1
	go(&"fall", {"fall": fall})
	return fall


## Off a boulder problem: no rope to catch you, you come down on the pad.
func _fall_on_pad(cause := "") -> V2Fall:
	var s := session.sys
	if cause != "" and s.falls.has_method("note_cause"):
		s.falls.note_cause(cause)
	var from := session.pose.tie_in()
	var fall: V2Fall
	if s.falls.has_method("land_on_pad"):
		fall = s.falls.call("land_on_pad", from)
	else:
		fall = V2Fall.new()
		fall.from_pos = from
		fall.lands_on = &"pad"
		fall.settle_pos = Vector2(from.x, session.wall.start.y + 0.5)
		fall.cost = s.effort.price_action(&"fall")
	s.body.settle(fall.settle_pos)
	spend(fall.cost)
	session.result.falls += 1
	go(&"fall", {"fall": fall})
	return fall


## Up off the pad for another go: back to the starting holds with a little
## less in the arms for each fall. The cruxes start over, so the send's
## clean-crux count is the sending go's alone.
func new_try() -> void:
	if done or tries_left() <= 0:
		return
	var high := session.sys.falls.has_method("fell_high") and bool(session.sys.falls.call("fell_high"))
	session.result.perfect_cruxes = 0
	session.result.slipped_cruxes = 0
	session.pose = session.sys.body.start_pose(session.wall)
	session.sys.cruxes.pitch_started()
	if session.sys.effort.has_method("landed_on_pad"):
		session.sys.effort.call("landed_on_pad", session.result.falls, high)
	session.bus.send(&"new_try", [tries_left()])
	go(&"climb")


## A fall past a roof or a traverse can leave you hanging in space with no
## hold in reach. The partner lowers you to the nearest rock (never up), so
## there is always a way to climb on.
func _back_to_rock() -> void:
	var body := session.sys.body
	if session.wall == null or not body.has_method("reachable"):
		return
	if not body.reachable(&"lh").is_empty() or not body.reachable(&"rh").is_empty():
		return
	var hip := session.pose.hip
	var best: V2Hold = null
	var best_d := INF
	for h in session.wall.holds:
		if h.pos.y > hip.y + ClimbV2.ARM_M:
			continue
		var d := h.pos.distance_to(hip)
		if d < best_d:
			best_d = d
			best = h
	if best == null:
		return
	var tags := session.pose.tags.duplicate()
	body.settle(Vector2(best.pos.x, maxf(session.wall.start.y + 0.3, best.pos.y - ClimbV2.TORSO_M)))
	body.tag_pose(tags)
	session.minutes += LOWER_MINUTES


## Puts the climber hanging at [param pos] (the King Swing landing at the far
## crack, standing in aiders, an inchworm up a chimney), with [param tags]
## added to the pose.
func hang_at(pos: Vector2, tags := PackedStringArray()) -> void:
	session.sys.body.settle(pos)
	if not tags.is_empty():
		session.sys.body.tag_pose(tags)


## Counts [param n] aid moves (pulling on gear): they cost the medal.
func count_aid(n := 1) -> void:
	session.result.aid_moves += n


## Shakes out if the pose allows it ([param kind] "" = body's rest_kind;
## the belay passes "belay").
func rest(kind: StringName = &"") -> bool:
	if kind == &"":
		kind = session.sys.body.rest_kind()
	if kind == &"":
		return false
	spend(session.sys.effort.rest(kind))
	if current:
		current.refresh()
	return true


## True if a shake-out of [param kind] ("" = body's rest_kind) would do any
## good: a rest that wins nothing back would only cost a minute and gas. A
## stance or a hang still clears deep pump; the belay always rests.
func can_rest(kind: StringName = &"") -> bool:
	if kind == &"":
		kind = session.sys.body.rest_kind()
	if kind == &"":
		return false
	if kind == &"belay" or not session.sys.effort.has_method("rest_gain"):
		return true
	if float(session.sys.effort.call("rest_gain", kind)) > 0.0:
		return true
	if kind in [&"stance", &"hang"] and session.sys.effort.has_method("deep"):
		return float(session.sys.effort.call("deep")) > 0.0
	return false


## Eats [param food_id] ("" = effort's best pick).
func eat(food_id := "") -> bool:
	if food_id == "":
		food_id = session.sys.effort.best_food()
	if food_id == "" or not session.sys.effort.eat(food_id):
		return false
	spend(session.sys.effort.price_action(&"eat"))
	session.result.food_eaten.append(food_id)
	if current:
		current.refresh()
	return true


## True if the rope button would drop a sling over a horn (nothing nearer to
## clip, a sling on the harness, a horn in reach).
func can_sling() -> bool:
	var gear := session.sys.gear
	return gear.has_method("can_sling") and bool(gear.call("can_sling")) and session.sys.rope.clippable().is_empty()


## Drops a sling over the nearest horn and pays for it. Null if it can't.
func sling_horn() -> V2Piece:
	if not can_sling():
		return null
	var piece: V2Piece = session.sys.gear.call("sling_horn")
	if piece:
		spend(session.sys.effort.price_action(&"place"))
	return piece


## Lends the free hand to a task (rope, gear) at [param at].
func use_hand(task: StringName, at: Vector2) -> void:
	var hand := session.sys.body.free_hand()
	if hand != &"":
		session.sys.body.use_hand(hand, task, at)


func return_hand() -> void:
	session.sys.body.return_hand()


func _top_out() -> void:
	var anchor := session.wall.anchor()
	if anchor and not anchor.clipped:
		anchor.clipped = true
		session.rope.clipped.append(anchor.id)
		session.bus.send(&"clipped", [anchor.id, false])
	session.result.pitches_done += 1
	session.bus.send(&"pitch_finished", [session.pitch])
	if is_boulder():
		# Stood up on top: there's no anchor to build and nothing to clean.
		finish(true)
		return
	var special := session.sys.cruxes.belay_special()
	if special != &"" and _phases.has(&"special"):
		go(&"special", {"kind": special, "belay": true})
	else:
		go(&"belay")


## From the belay: the next pitch (after the night, where the route sleeps
## on this ledge), or the top.
func next_pitch() -> void:
	if session.pitch + 1 >= pitch_count():
		finish(true)
	elif session.phase != &"bivy" and night_here():
		go(&"bivy")
	else:
		_begin_pitch(session.pitch + 1)


func retreat() -> void:
	finish(false)


## Ends the climb short of the top for [param reason] (see V2Result.reason);
## the partner says why.
func end(reason: StringName) -> void:
	if done:
		return
	session.result.reason = reason
<<<<<<< HEAD
	if reason == &"night" and is_boulder():
		session.bus.send(&"partner_said", [PAD_NIGHT_LINE])
	elif ENDINGS.has(reason):
		session.bus.send(&"partner_said", [ENDINGS[reason]])
=======
	if ENDINGS.has(reason):
		_partner_says(ENDINGS[reason])
>>>>>>> origin/claude/project-thread-6iskv4
	finish(false)


func finish(success: bool) -> void:
	if done:
		return
	done = true
	var r := session.result
	r.success = success
	r.minutes = session.minutes
	if r.reason == &"":
		r.reason = &"top" if success else &"retreat"
	go(&"result")
	session.bus.send(&"climb_finished", [r])
	finished.emit(r)
	_close()


# ------------------------------------------------------- the day and the night

## The wall's clock as GameClock counts it (6 AM = 360, 2 AM = 1560), with the
## nights already slept taken off, so every morning on the wall is 6:30 again.
func day_minutes() -> int:
	return session.start_minutes + session.minutes - 24 * 60 * session.result.nights_spent


## The hour of the day on the wall, 0-24.
func hour() -> float:
	return fposmod(float(session.start_minutes + session.minutes) / 60.0, 24.0)


## True if this route's weather is the high country's (afternoon storms).
func is_alpine() -> bool:
	return session.route != null and ClimbProfiles.get_profile(session.route.id).get("weather", "valley") == "alpine"


## Ends the climb when the day does: out of gas on the rope with nothing to
## eat, the 2 AM curfew, lightning in the high country. Run after each verb,
## never inside a move, so an ending can't cut a fall or a clip in half.
func _check_endings() -> void:
	if done or session == null or session.phase in [&"result", &"bivy"]:
		return
	if session.phase == &"fall" and session.effort.gas <= 0.001 and session.sys.effort.best_food() == "" and not _any_food():
		end(&"spent")
		return
	if day_minutes() >= GameClock.PASS_OUT_HOUR * 60:
		end(&"night")
		return
	_warn_if_empty()
	if _conditions.get("lightning", false) and is_alpine():
		var storm := float(_conditions.get("storm_hour", -1.0))
		var now := float(day_minutes()) / 60.0
		if storm >= 0.0 and now >= storm + ClimbState.LIGHTNING_AFTER:
			end(&"lightning")
		elif storm >= 0.0 and now >= storm and not _storm_warned:
			_storm_warned = true
			_refresh_weather()
			_partner_says(STORM_WARNING)


## The partner says so, once, when the tank is nearly dry (nothing on the
## climber's body is loud enough about it): eat if there's food, else rest
## on the rope or go down. Said again only after a refill.
func _warn_if_empty() -> void:
	var share := session.effort.gas / maxf(session.effort.gas_cap, 0.01)
	if share > EMPTY_REARM:
		_empty_warned = false
	elif share <= EMPTY_WARN and not _empty_warned and session.phase in [&"climb", &"fall", &"belay"]:
		_empty_warned = true
<<<<<<< HEAD
		var none := EMPTY_LINE_PAD if is_boulder() else EMPTY_LINE_NONE
		session.bus.send(&"partner_said", [EMPTY_LINE_FOOD if _any_food() else none])
=======
		_partner_says(EMPTY_LINE_FOOD if _any_food() else EMPTY_LINE_NONE)


## A line of the director's, the way this partner would say it.
func _partner_says(line: String) -> void:
	session.bus.send(&"partner_said", [PartnerVoices.in_voice(line, str(session.note(&"falls").get("partner_id", "")))])
>>>>>>> origin/claude/project-thread-6iskv4


## True if anything edible is left in the pack (even if not from this stance).
func _any_food() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var db := tree.root.get_node_or_null("/root/FoodDB") if tree else null
	return db != null and not (db.edible_in_inventory() as Array).is_empty()


## Re-reads the weather part of the modifiers for the hour it is now (rock
## dries through the morning, the sun comes round, storms build). Only when
## the modifiers came from the game.
func _refresh_weather() -> void:
	if not _world_mods or session.route == null or _clock() == null:
		return
	var fresh := V2Modifiers.from_world(session.route, session.minutes - 24 * 60 * session.result.nights_spent)
	for key in ["wet", "sun", "cold", "wind"]:
		session.mods.set(key, fresh.get(key))


func _clock() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("/root/GameClock") if tree else null


## True if the night falls at the belay you just reached: the route sleeps on
## the wall, there are nights left, and this pitch's plan marks a bivy (or,
## with none marked, the pitches share out evenly, as the old climbing did).
func night_here() -> bool:
	var route := session.route
	if route == null or route.nights <= 0 or session.result.nights_spent >= route.nights:
		return false
	if session.wall and session.wall.info.has("bivy"):
		return true
	for i in pitch_count():
		if WallPlan.pitch(route, i).has("bivy"):
			return false
	var per_day := ceili(pitch_count() / float(route.nights + 1))
	return (session.pitch + 1) % per_day == 0


## Minutes from now until 6:30 the next morning (this morning in the small hours).
func minutes_until_morning() -> int:
	var now := posmod(session.start_minutes + session.minutes, 24 * 60)
	return WAKE_MINUTES - now if now < WAKE_MINUTES else 24 * 60 + WAKE_MINUTES - now


## Spends the night at this belay: eats the smallest real meal in the pack
## (a warming one first on a cold hanging night), sleeps, and wakes at 6:30
## with the tank and the arms back. Returns the night ({night, place, meal,
## cold}), or {} when there's no real meal: the climb ends hungry.
func bivy() -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	var db := tree.root.get_node_or_null("/root/FoodDB") if tree else null
	var inv := tree.root.get_node_or_null("/root/Inventory") if tree else null
	var gear := tree.root.get_node_or_null("/root/Gear") if tree else null
	var place := str(session.wall.info.get("bivy", "ledge")) if session.wall else "ledge"
	var ledge := gear != null and int(gear.carried("portaledge")) > 0
	var puffy := gear != null and int(gear.carried("puffy_jacket")) > 0
	var cold_spot := place != "ledge" and not ledge
	var meal_id := ""
	if db and inv:
		for food: String in db.edible_in_inventory():
			var energy := int(db.energy(food))
			if energy < BIVY_MEAL_ENERGY:
				continue
			var warm := cold_spot and _warms(food)
			var best_warm := cold_spot and meal_id != "" and _warms(meal_id)
			if meal_id == "" or (warm and not best_warm) or (warm == best_warm and energy < int(db.energy(meal_id))):
				meal_id = food
	if meal_id == "":
		return {}
	inv.remove(meal_id, 1)
	var cold := cold_spot and not (puffy or _warms(meal_id))
	session.result.food_eaten.append(meal_id)
	session.result.nights_spent += 1
	if session.sys.effort.has_method("sleep"):
		session.sys.effort.call("sleep", cold)
	session.minutes += minutes_until_morning()
	var item: Variant = ItemDB.get_item(meal_id) if tree and tree.root.has_node("/root/ItemDB") else null
	var night := {"night": session.result.nights_spent, "place": place, "cold": cold,
		"meal": str(item.display_name) if item else meal_id.capitalize(),
		"name": str(session.wall.info.get("name", "")) if session.wall else ""}
	session.result.nights.append(night)
	session.bus.send(&"night_spent", [night])
	return night


func _warms(item_id: String) -> bool:
	return Cooking.is_meal(item_id) and Cooking.meal_effect(item_id).effect == "warming"


## Breaks the session <-> systems <-> phases reference loops so a finished
## climb is freed. The session's data, bus and result stay readable.
func _close() -> void:
	for system in session.sys.all():
		system.session = null
	for phase: ClimbPhase in _phases.values():
		phase.director = null
	_phases.clear()
	current = null


func _on_clipped(_piece_id: String, back_clipped: bool) -> void:
	session.result.clips += 1
	if back_clipped:
		session.result.back_clips += 1


func _on_piece_cleaned(piece_id: String, grade: String) -> void:
	var p := session.piece(piece_id)
	session.result.placements.append({"gear_id": p.gear_id if p else "", "quality": p.quality if p else 0.0, "grade": grade})


func _on_crux_sent(_zone_id: String, clean: bool) -> void:
	if clean:
		session.result.perfect_cruxes += 1
	else:
		session.result.slipped_cruxes += 1


## Before the first move: look up the pitch. Commit starts climbing; Esc arms
## retreat (Esc again backs out of the climb).
class ReadPhase extends ClimbPhase:
	func handle(verb: StringName, pressed: bool) -> bool:
		if not pressed:
			return false
		if verb == &"commit":
			director.go(&"climb")
			return true
		if verb == &"cancel":
			if director._retreat_armed:
				director.retreat()
			else:
				director._retreat_armed = true
			return true
		return false

	func hint() -> String:
		return "Up/Down scan pitch · Space to climb · Esc to back out"


## A night on the wall, between two pitches: you eat, sleep and wake at 6:30.
## Commit starts the next pitch. With no real meal in the bag the climb ends.
class BivyPhase extends ClimbPhase:
	var night := {}

	func enter(p_director: ClimbDirector, _args := {}) -> void:
		director = p_director
		name = &"bivy"
		night = director.bivy()
		if night.is_empty():
			director.end(&"no_meal")

	func handle(verb: StringName, pressed: bool) -> bool:
		if pressed and verb == &"commit" and not night.is_empty():
			director.next_pitch()
			return true
		return false

	func hint() -> String:
		return "Morning on the wall · Space: next pitch"


class ResultPhase extends ClimbPhase:
	func hint() -> String:
		return "Topped out!" if director.session.result.success else "Back on the ground"
