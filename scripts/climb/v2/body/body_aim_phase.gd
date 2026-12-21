class_name BodyAimPhase
extends ClimbPhase
## The "climb" phase of v2 (thread 3): aim the next hand, shape the body,
## commit. Nothing here runs on a clock; the wall waits for you.
##
##   - arrows aim among the holds the next hand could use (the overlay rings
##     them); the aim is kept per hand, so swapping back finds it again;
##   - holding the body button turns the arrows into the hips: each press
##     steps the hips 0.15 m on the lattice. The aim stays pinned (a hold that
##     a shift puts out of reach shows as "can't", it is never re-aimed), and
##     letting go of the button doesn't move it. A tap of the body button
##     with no arrow puts the hips back to neutral;
##   - swap gives the move to the other hand; the body only swaps by itself
##     when the next hand has nowhere to go (and says so on the bus);
##   - commit takes the previewed move through the director.
## Reading the wall is the skill (Cory, 2026-12-20): a new stance starts with
## nothing aimed, the hand isn't swapped for you and no hip fix is offered,
## so Space alone never climbs. The "Simple" Climbing moves assist
## ("simple_moves") gives back the old help: pre-aims the best hold, swaps
## the hand when it has nowhere to go and says which way to move the hips.
## The director answers rope, rack, rest, eat and cancel before this sees them.

const DIRS := {&"aim_up": Vector2(0, 1), &"aim_down": Vector2(0, -1), &"aim_left": Vector2(-1, 0), &"aim_right": Vector2(1, 0)}

var body: ClimbBody
var aimed := ""
var hip_shift := Vector2.ZERO
var body_held := false
## Ids the next hand can aim at this turn (valid or not).
var aim_set: Array[String] = []
var move: V2Move
## True when the body passed the move to the other hand itself this turn.
var auto_swapped := false
## The fix for a move that can't go ("hips up and left"), "" when none or
## hidden (hints off, or inside a crux).
var fix := ""
## Goes up with every new stance and every swap, so a stick or key held since
## the last one can be told from a fresh push (ClimbControls).
var turn := 0
## What you're climbing with ("keys", "mouse", "pad"), for the hint.
var device := "keys"

var _shifted_while_held := false
var _memory := {}
## The hips set up for each hand, so swapping back finds them too.
var _hip_memory := {}
var _turn_pose := {}
var _turn_pitch := -1


func enter(p_director: ClimbDirector, _args := {}) -> void:
	director = p_director
	name = &"climb"
	# Coming back from a card (clip, rack, a rest) with the body where it was
	# keeps the aim and the hips you set up; only a new stance starts a new
	# turn. A body button still held (pad B backed out of the card) stays held,
	# and letting it go then doesn't reset the hips.
	body_held = Input.is_action_pressed(ClimbInput.VERBS[&"body"])
	_shifted_while_held = body_held
	var s := director.session
	if s.pitch == _turn_pitch and not _turn_pose.is_empty() and s.pose.to_dict() == _turn_pose:
		_rebuild_set()
		if hip_shift != Vector2.ZERO:
			s.bus.send(&"hip_changed", [body.base_hip() + hip_shift])
		_pick_aim(aimed)
		return
	_new_turn()


## True when the "Simple" climbing-moves assist is on: the body picks.
func guided() -> bool:
	return director != null and director.session != null and director.session.mods.assisted("simple_moves")


func refresh() -> void:
	var now := director.session.pose.to_dict()
	if now != _turn_pose:
		_new_turn()
	else:
		_rebuild_set()
		_preview()


func handle(verb: StringName, pressed: bool) -> bool:
	var s := director.session
	if verb == &"body":
		if pressed:
			body_held = true
			_shifted_while_held = false
		elif body_held:
			body_held = false
			if not _shifted_while_held and hip_shift != Vector2.ZERO:
				set_hip_shift(Vector2.ZERO)
		return true
	if not pressed:
		return false
	if DIRS.has(verb):
		var dir: Vector2 = DIRS[verb]
		if body_held:
			_shifted_while_held = true
			set_hip_shift(hip_shift + dir * BodyTuning.HIP_STEP)
		else:
			aim_toward(dir)
		return true
	match verb:
		&"swap":
			_memory[String(s.pose.next_hand)] = aimed
			_hip_memory[String(s.pose.next_hand)] = hip_shift
			body.swap_hand()
			turn += 1
			auto_swapped = false
			_turn_pose = s.pose.to_dict()
			var back: Vector2 = _hip_memory.get(String(s.pose.next_hand), Vector2.ZERO)
			if hip_shift != Vector2.ZERO or back != Vector2.ZERO:
				hip_shift = back
				s.bus.send(&"hip_changed", [body.base_hip() + hip_shift])
			_rebuild_set()
			_pick_aim(String(_memory.get(String(s.pose.next_hand), "")))
			return true
		&"commit":
			# Priced fresh: a rest or food since the aim changes the cost.
			_preview()
			if move and move.valid:
				director.commit(move)
			else:
				refuse(move.reason if move else "pick a hold first")
			return true
	return false


## Says a press did nothing and why (the overlay, the sound and the rumble
## answer it). Costs nothing: you haven't left the hold.
func refuse(why: String) -> void:
	director.session.bus.send(&"move_refused", [aimed, why])


## Lets go of the aim: you've changed your mind.
func clear_aim() -> void:
	if aimed != "":
		_set_aim("")


## The hips are being placed by a stick or a drag: letting go of the body
## button keeps them, as it does after an arrow.
func keep_hips() -> void:
	_shifted_while_held = true


## True if the hips were moved since the body button went down.
func hips_moved() -> bool:
	return _shifted_while_held


## Moves the hips to [param shift] (snapped to the lattice); the aim stays.
func set_hip_shift(shift: Vector2) -> void:
	var snapped := ClimbBody.clamp_shift(shift)
	if snapped == hip_shift:
		return
	var was_zero := hip_shift == Vector2.ZERO
	hip_shift = snapped
	if was_zero != (hip_shift == Vector2.ZERO):
		_rebuild_set()
	director.session.bus.send(&"hip_changed", [body.base_hip() + hip_shift])
	_preview()


## Aims at [param hold_id] if the next hand can use it (mouse, bots, tests).
func aim_at(hold_id: String) -> bool:
	if not hold_id in aim_set:
		return false
	_set_aim(hold_id)
	return true


## Aims at the hold that lies best in [param dir] from the current aim:
## mostly angle, then distance, strictly forward in [param dir] so pressing
## Up at the topmost hold stays put instead of jumping backward. Steps from
## [param from_id] ("" = the hand) when given, else from the aimed hold.
func aim_toward(dir: Vector2, from_id: Variant = null) -> void:
	var s := director.session
	var start := aimed if from_id == null else String(from_id)
	var current := s.wall.hold(start)
	var from: Vector2 = current.pos if current else (s.pose.limb(s.pose.next_hand) as V2Limb).pos
	var best := ""
	var best_score := -INF
	for pass_min: float in [0.45, 0.01]:
		for hid in aim_set:
			if hid == start:
				continue
			var h := s.wall.hold(hid)
			var d := h.pos - from
			if d.length() < 0.01:
				continue
			var c := d.normalized().dot(dir)
			if c < pass_min:
				continue
			var score := c * 2.0 - d.length() * 0.6
			if score > best_score or (score == best_score and hid < best):
				best_score = score
				best = hid
		if best != "":
			break
	if best != "":
		_set_aim(best)


## The controls line for the device in your hands. The keyboard's names its
## default keys (Settings.key_text swaps in the player's own).
func controls_line() -> String:
	var pad := device == "pad"
	var mouse := device == "mouse"
	if body_held:
		return "Stick leans the hips · Release to keep" if pad else ("Drag shifts the hips · Release to keep" if mouse else "Arrows shift hips · Release to keep")
	if move == null:
		return "Left stick picks a hold · Right stick hips · LB swap" if pad else ("Point at a hold · Right-drag hips · Middle-click swap" if mouse else "Arrows pick a hold · Shift+Arrows hips · Z swap")
	if not move.valid:
		return "Right stick hips · LB swap" if pad else ("Right-drag hips · Middle-click swap" if mouse else "Shift+Arrows hips · Z swap")
	if hip_shift != Vector2.ZERO:
		return "X move · Tap B to square up · LB swap" if pad else ("Click to move · Right-click to square up · Middle-click swap" if mouse else "Space move · Tap Shift to square up · Z swap")
	return "Left stick aim · X move · Right stick hips · LB swap" if pad else ("Click to move · Right-drag hips · Middle-click swap" if mouse else "Arrows aim · Space move · Shift+Arrows hips · Z swap")


func hint() -> String:
	var parts := PackedStringArray()
	var hand := "Left" if director.session.pose.next_hand == &"lh" else "Right"
	var invalid := move != null and not move.valid and move.reason != ""
	if move == null:
		parts.append("%s hand next%s" % [hand, " (swapped)" if auto_swapped else ""])
		parts.append(controls_line())
		return " · ".join(parts)
	if invalid:
		var why := move.reason[0].to_upper() + move.reason.substr(1)
		parts.append(why + (" (%s)" % fix if fix != "" else ""))
	elif move:
		var words := ClimbBody.technique_words(move)
		if not words.is_empty():
			var w := words[0]
			parts.append(w[0].to_upper() + w.substr(1))
	parts.append("%s hand next%s" % [hand, " (swapped)" if auto_swapped else ""])
	parts.append(controls_line())
	return " · ".join(parts)


# ---------------------------------------------------------------- the turn

func _new_turn() -> void:
	var s := director.session
	hip_shift = Vector2.ZERO
	auto_swapped = false
	_turn_pose = s.pose.to_dict()
	turn += 1
	_memory.clear()
	_hip_memory.clear()
	_rebuild_set()
	if guided() and not _has_any_move():
		body.swap_hand()
		_rebuild_set()
		if _has_any_move():
			auto_swapped = true
		else:
			body.swap_hand()
			_rebuild_set()
	_turn_pose = s.pose.to_dict()
	_turn_pitch = s.pitch
	_pick_aim("")


func _rebuild_set() -> void:
	var s := director.session
	var own: V2Limb = s.pose.limb(s.pose.next_hand)
	var keep_own := hip_shift != Vector2.ZERO or (own.kind == &"hold" and aimed == own.id)
	aim_set.clear()
	var fallback_own := ""
	for h in body.reachable(s.pose.next_hand):
		if own.kind == &"hold" and h.id == own.id and not keep_own:
			fallback_own = h.id
			continue
		aim_set.append(h.id)
	if aim_set.is_empty() and fallback_own != "":
		aim_set.append(fallback_own)
	aim_set.sort()


## True if the next hand has a valid move to another hold at some hip shift.
func _has_any_move() -> bool:
	var s := director.session
	var own: V2Limb = s.pose.limb(s.pose.next_hand)
	var others: Array[String] = []
	for hid in aim_set:
		if own.kind != &"hold" or own.id != hid:
			others.append(hid)
	for hid in others:
		if body.preview(hid).valid:
			return true
	for hid in others:
		if body.suggest_shift(hid)[1] != null:
			return true
	return false


## Aims at [param prefer] if it's in the set; else, with the assist, the best
## next hold, and without it nothing (the player reads the wall).
func _pick_aim(prefer: String) -> void:
	if prefer != "" and prefer in aim_set:
		_set_aim(prefer)
		return
	_set_aim(best_aim() if guided() else "")


## The hold a climber would most likely want next (query): the most upward
## progress for the least strain at neutral hips, then any that a hip shift
## makes possible, then the nearest.
func best_aim() -> String:
	var s := director.session
	var high := s.pose.high_point()
	var base := body.base_hip()
	var own: V2Limb = s.pose.limb(s.pose.next_hand)
	var best := ""
	var best_score := -INF
	for neutral_only: bool in [true, false]:
		for hid in aim_set:
			if own.kind == &"hold" and own.id == hid:
				continue
			var m := body.preview(hid)
			if not m.valid:
				if neutral_only:
					continue
				if _in_crux(hid) or not ClimbBody.hip_hints:
					# No solving the puzzle for the player: plain height.
					var hh := s.wall.hold(hid)
					if hh.pos.y - high > best_score:
						best_score = hh.pos.y - high
						best = hid
					continue
				m = body.suggest_shift(hid)[1]
				if m == null:
					continue
			var h := s.wall.hold(hid)
			var score := (h.pos.y - high) + 0.6 * m.security - 0.6 * m.strain - 0.15 * absf(h.pos.x - base.x)
			if score > best_score or (score == best_score and hid < best):
				best_score = score
				best = hid
		if best != "":
			return best
	return aim_set[0] if not aim_set.is_empty() else ""


func _set_aim(hold_id: String) -> void:
	aimed = hold_id
	_memory[String(director.session.pose.next_hand)] = hold_id
	director.session.bus.send(&"aim_changed", [aimed])
	_preview()


func _preview() -> void:
	fix = ""
	if aimed == "":
		move = null
		director.session.bus.send(&"move_previewed", [move])
		return
	move = director.preview(aimed, hip_shift)
	if not move.valid and guided() and ClimbBody.hip_hints and not _in_crux(aimed):
		var best: Array = body.suggest_shift(aimed)
		if best[1] != null:
			fix = describe_shift(best[0] - hip_shift)
	director.session.bus.send(&"move_previewed", [move])


func _in_crux(hold_id: String) -> bool:
	var h := director.session.wall.hold(hold_id)
	return h != null and not director.session.wall.zones_at(h.pos, &"crux").is_empty()


## "hips up and left" for a shift.
static func describe_shift(d: Vector2) -> String:
	var words := PackedStringArray()
	if d.y > 0.01:
		words.append("up")
	elif d.y < -0.01:
		words.append("down")
	if d.x > 0.01:
		words.append("right")
	elif d.x < -0.01:
		words.append("left")
	if words.is_empty():
		return ""
	return "hips " + " and ".join(words)
