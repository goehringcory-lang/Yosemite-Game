extends Node
## Headless test of the slackline's edge moments (SlacklineEdges) and how the
## screen uses them: the step-up ends standing on the line, the save only
## shows near the edge, a thrown fall and a step-off both land on the dirt
## and settle, the line springs back, the far tree's finish holds the results
## card, and a key press skips it.
## Run: godot --headless --path . res://tests/slackline_edges_test.tscn

const E := preload("res://scripts/slackline/slackline_edges.gd")
const DT := 1.0 / 60.0

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.save_path = "user://slackline_edges_test_save.json"
	SaveManager.delete_save()
	Inventory.start_new_game()
	QuestLog.start_new_game()
	Perks.start_new_game()
	test_poses()
	await test_screen()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_poses() -> void:
	var start := E.mount(0.0)
	var end := E.mount(E.MOUNT_TIME)
	check(start.offset.y >= E.STEP_UP - 0.01 and is_zero_approx(start.weight), "the mount starts on the ground beside the tree")
	check(is_zero_approx(end.offset.y) and is_equal_approx(end.weight, 1.0), "and ends with your weight on the line")
	check(absf(float(end.pose.drop)) < 2.5 and absf(float(end.pose.sway)) < 0.5, "settled, not still wobbling (drop %.1f, sway %.1f)" % [end.pose.drop, end.pose.sway])
	check(float(E.mount(1.0).pose.drop) > 5.0, "knees bent while finding balance")
	check(is_zero_approx(E.save_layer(0.2, 0.0, 1.0).w), "no windmilling when steady")
	var save := E.save_layer(0.9, 0.5, 1.0)
	check(float(save.w) > 0.8, "windmilling right at the edge (%.2f)" % save.w)
	check((save.pose.foot_r as Vector2).x < 0.0, "the free leg kicks out against a lean to the right")
	check(float(E.save_layer(-0.9, -0.5, 1.0).pose.foot_r.x) > 0.0, "and against a lean to the left")
	check(is_zero_approx(E.catch_layer(E.CATCH_TIME + 0.1).w) and E.catch_layer(0.25).w > 0.5, "a close call's flourish comes and goes")
	for stepped in [false, true]:
		var ctx := {"side": 1, "speed": 0.8, "height": 60.0, "stepped": stepped}
		var f := E.fall(0.0, ctx)
		var land := float(f.land)
		var down := E.fall(land, ctx)
		var settled := E.fall(float(f.done), ctx)
		check(absf(down.offset.y - 60.0) < 0.5, "%s: feet reach the dirt at the landing" % ("stepped" if stepped else "thrown"))
		check(settled.offset.x > 0.0 and is_zero_approx(settled.angle), "%s: off to the side it went, standing upright after" % ("stepped" if stepped else "thrown"))
		check(absf(float(settled.pose.drop)) < 1.0, "%s: up off the knees at the end" % ("stepped" if stepped else "thrown"))
	var thrown_land := float(E.fall(0.0, {"stepped": false, "height": 60.0}).land)
	var step_land := float(E.fall(0.0, {"stepped": true, "height": 60.0}).land)
	check(step_land > thrown_land, "stepping off takes a moment to set up; being thrown doesn't")
	check(is_equal_approx(E.snap(0.0), 1.0) and E.snap(0.07) < 0.0 and absf(E.snap(1.5)) < 0.01, "the line springs back past level and rings down")
	var fin := E.finish(E.SLAP_TIME)
	check(fin.pose.has("hand_r") and float(fin.pose.hand_r.x) > 9.0, "the hand reaches the far tree's bark")
	check(float(E.finish(1.8).pose.arm_l) > 2.5 and float(E.finish(1.8).pose.arm_r) > 2.5, "arms up after the turn")


func test_screen() -> void:
	var screen: SlacklineMinigame = load("res://scripts/slackline/slackline_minigame.gd").new()
	screen.setup(3)
	get_tree().root.add_child(screen)
	await get_tree().process_frame
	screen.begin("short")
	for i in int(SlacklineMinigame.READY_TIME / DT) + 2:
		screen._process(DT)
	check(screen._phase == SlacklineMinigame.Phase.WALK, "the step-up leads into the walk")
	# thrown off: the card waits while you fall and land
	screen.state.progress = 0.5
	for i in 30:
		screen._process(DT)
	screen.state.lean = 0.99
	screen.state.lean_speed = 2.0
	screen._process(DT)
	check(screen._phase == SlacklineMinigame.Phase.FALL and not screen._fall_ctx.stepped, "thrown off the line")
	var left_dip := screen._rig.dip_at(0.5)
	for i in 60:
		screen._process(DT)
	check(left_dip > screen._rig.dip_at(0.5) + 1.0, "the line remembers the dip you left in it, then springs back")
	check(screen._landed, "feet on the dirt within a second")
	for i in 60:
		screen._process(DT)
	check(screen._phase == SlacklineMinigame.Phase.RESULT, "then the results card")
	# walking it to the end: the card waits for the slap and the turn
	screen.begin("short")
	screen.go()
	screen.state.progress = 0.999
	screen._push = 0.0
	for i in 5:
		screen._process(DT)
		if screen._phase == SlacklineMinigame.Phase.RESULT:
			break
	check(screen._phase == SlacklineMinigame.Phase.RESULT and screen.state.status == SlacklineState.Status.WALKED, "reaching the tree scores at once")
	check(screen._card_age() < 0.0, "but the card waits for the finish")
	for i in int(E.SLAP_TIME / DT) + 3:
		screen._process(DT)
	check(screen._slapped, "a slap on the bark")
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	screen._input(ev)
	check(screen._card_age() >= 0.0 and screen._phase == SlacklineMinigame.Phase.RESULT, "a key skips straight to the card")
	screen.leave()
	await get_tree().process_frame
