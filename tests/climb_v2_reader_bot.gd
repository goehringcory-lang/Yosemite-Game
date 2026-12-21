class_name ClimbV2ReaderBot
extends ClimbV2LeaderBot
## Reads the wall as a careful player can: tries every hip position on every
## hold in reach and takes the one whose ghost looks best (SWEEP_BOT=reader).


func _init(d: ClimbDirector) -> void:
	super(d)

func _choose_move(phase: BodyAimPhase) -> Array:
	var s := director.session
	# Easy ground is climbed as the leader climbs it; only a chancy move
	# is worth trying every hip position on.
	var plain := super(phase)
	if not plain.is_empty() and bool(plain[3]):
		var m0 := director.preview(plain[0], plain[1])
		if m0.risk <= 0.12 and m0.security >= BodyTuning.SECURE_FROM and not s.sys.effort.will_fail(m0):
			return plain
	var high := s.pose.high_point()
	var goal: Vector2 = s.wall.top
	var own: V2Limb = s.pose.limb(s.pose.next_hand)
	var best := []
	var best_score := -INF
	for hid in phase.aim_set:
		if own.kind == &"hold" and own.id == hid:
			continue
		var h := s.wall.hold(hid)
		if h == null:
			continue
		for ix in range(-2, 3):
			for iy in range(-3, 3):
				var shift := Vector2(ix, iy) * BodyTuning.HIP_STEP
				var m := director.preview(hid, shift)
				if not m.valid:
					continue
				var progress := (s.pose.hip.distance_to(goal) - m.hip.distance_to(goal)) * 2.4 + (h.pos.y - high) * 0.4
				var score := progress + m.security * 0.7 - m.strain * 0.6 - m.risk * 3.0 - maxf(0.0, m.risk - 0.15) * 12.0
				if m.in_sequence:
					score += 1.2
				score -= 0.4 * float(_misses(m)) + 0.02 * float(absi(ix) + absi(iy))
				if s.sys.effort.will_fail(m):
					score -= 4.0
				var seen := 0
				for phid in _prev_hold_ids:
					if phid == hid:
						seen += 1
				score -= 1.2 * float(seen) + 1.5 * float(_visits.get(hid, 0))
				if score > best_score:
					best_score = score
					best = [hid, shift, score, m.in_sequence]
	return best
