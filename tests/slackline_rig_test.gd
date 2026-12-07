extends Node
## Headless test of the slackline's rigging (SlacklineRig): the line hangs in
## a V under the walker, a pluck sends a ripple along it that bounces and
## fades, the trees lean in under load, and nothing blows up.
## Run: godot --headless --path . res://tests/slackline_rig_test.tscn
## Exit code is the number of failed checks.

const DT := 1.0 / 60.0

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _settle(rig: SlacklineRig, sag: float, progress: float, dip: float, on_line: bool, seconds: float) -> void:
	for i in int(seconds / DT):
		rig.update(DT, sag, progress, dip, on_line, 0.0, sin(progress * PI) if on_line else 0.0)


func _ready() -> void:
	await get_tree().process_frame
	var rig := SlacklineRig.new()
	# hanging free: a smooth dip, deepest in the middle, none at the trees
	_settle(rig, 16.0, 0.0, 0.0, false, 3.0)
	check(rig.dip_at(0.0) == 0.0 and rig.dip_at(1.0) == 0.0, "the ends stay at the anchors")
	check(rig.dip_at(0.5) > 3.0 and rig.dip_at(0.5) < 8.0, "a free line sags a little in the middle (%.1f px)" % rig.dip_at(0.5))
	# the walker halfway: a V down to their feet
	_settle(rig, 16.0, 0.5, 19.0, true, 3.0)
	check(absf(rig.dip_at(0.5) - 19.0) < 2.0, "the line dips to the walker's feet (%.1f px)" % rig.dip_at(0.5))
	check(rig.dip_at(0.25) < rig.dip_at(0.5) and rig.dip_at(0.75) < rig.dip_at(0.5), "the V rises toward each tree")
	# a pluck runs along the line, moves it, and fades
	_settle(rig, 16.0, 0.5, 19.0, true, 8.0)
	var base := rig.dip_at(0.2)
	rig.pluck(0.5, 1.0)
	var moved := 0.0
	for i in 90:
		rig.update(DT, 16.0, 0.5, 19.0, true, 0.0, 1.0)
		moved = maxf(moved, absf(rig.dip_at(0.2) - base))
	check(moved > 0.3, "a ripple reaches the far part of the line (moved %.2f px)" % moved)
	_settle(rig, 16.0, 0.5, 19.0, true, 8.0)
	check(absf(rig.dip_at(0.2) - base) < 0.4, "the ripple dies away (%.2f px left)" % absf(rig.dip_at(0.2) - base))
	# letting go (a fall) springs the line back up to rest
	_settle(rig, 16.0, 0.5, 0.0, false, 6.0)
	check(rig.dip_at(0.5) < 8.0, "the line springs back when the walker is gone (%.1f px)" % rig.dip_at(0.5))
	# the trees lean in under load and let go again
	rig.anchor_h = 60.0
	var rest_lean := rig.anchor_dx(0)
	_settle(rig, 16.0, 0.5, 19.0, true, 2.0)
	var loaded := rig.anchor_dx(0)
	check(loaded >= rest_lean and rig.anchor_dx(1) >= 0.0, "the trees lean in toward the line under load (%d px)" % int(loaded))
	check(loaded < 6.0, "but only a little")
	# a long, rough run stays finite
	for i in 600:
		if i % 40 == 0:
			rig.pluck(randf(), 2.0)
		if i % 90 == 0:
			rig.sway(1.0)
		rig.update(DT, 26.0, randf(), 30.0, true, 1.0, 1.0)
	var ok := true
	for i in SlacklineRig.N:
		if not is_finite(rig.y[i]) or absf(rig.y[i]) > 200.0 or not is_finite(rig.s[i]):
			ok = false
	check(ok, "the line stays finite under heavy plucking")
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)
