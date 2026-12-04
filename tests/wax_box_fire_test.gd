extends Node
## Wax boxes on the High Sierra Camps' fires (WaxBoxFire): each camp with a
## fire ring gets one and Vogelsang (above the wood-fire line) none; the fire
## is going only at night while the camp is open; the cook's three empties a
## night each send up a flare that grows, throws a fireball, and settles;
## rain keeps them under the tarp; and Merced Lake's cooking ring still cooks.
## Run: godot --headless --path . res://tests/wax_box_fire_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _set_time(hour: int, minute := 0) -> void:
	GameClock.minutes = hour * 60 + minute


func _ready() -> void:
	await get_tree().process_frame
	GameClock.paused = true
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 16
	test_timing()
	for region_id: String in ["glen_aulin", "may_lake", "sunrise_camp", "merced_lake"]:
		await test_camp(region_id)
	await test_vogelsang()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_timing() -> void:
	var peak := WaxBoxFire.flame_scale(WaxBoxFire.fireball_at())
	check(peak.y >= 4.0 and peak.x >= 2.0, "at its peak the fire is over four times as tall (%s)" % peak)
	var dip := WaxBoxFire.flame_scale(WaxBoxFire.TOSS + WaxBoxFire.SMOULDER * 0.5)
	check(dip.y < 1.0, "the box smothers it a moment first")
	check(WaxBoxFire.flame_scale(WaxBoxFire.duration() + 1.0) == Vector2.ONE, "then it settles back to its old size")
	check(WaxBoxFire.flame_scale(WaxBoxFire.duration() - 0.5).y < 1.0, "burning low a while after")


func test_camp(region_id: String) -> void:
	var region: Region = load("res://scenes/regions/%s.tscn" % region_id).instantiate()
	add_child(region)
	await get_tree().process_frame
	var fires := WaxBoxFire.attach(region)
	check(fires.size() == 1, "%s: a wax box fire at the camp's ring" % region_id)
	check(WaxBoxFire.attach(region).is_empty(), "%s: attaching again adds no second one" % region_id)
	if fires.is_empty():
		region.queue_free()
		return
	var fire: WaxBoxFire = fires[0]
	await get_tree().process_frame
	_set_time(13)
	check(not fire.is_lit() and not fire.can_toss(), "%s: no fire at midday" % region_id)
	_set_time(21, 30)
	check(fire.is_lit(), "%s: the fire is going at 9:30 PM" % region_id)
	_set_time(0, 30)
	check(fire.is_lit(), "%s: and at half past midnight" % region_id)
	_set_time(21, 30)
	GameClock.season = GameClock.Season.WINTER
	check(not fire.is_lit(), "%s: not in winter, with the camp closed" % region_id)
	GameClock.season = GameClock.Season.SUMMER
	check(fire.boxes_left() == WaxBoxFire.BOXES_PER_NIGHT, "%s: three empties tonight" % region_id)
	var before := WaxBoxFire.flares
	check(fire.toss(), "%s: toss one on" % region_id)
	check(not fire.can_toss(), "%s: not another while it's burning up" % region_id)
	Engine.time_scale = 8.0
	var biggest := 0.0
	var waited := 0.0
	while fire.is_flaring() and waited < 60.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		biggest = maxf(biggest, WaxBoxFire.flame_scale(fire._t).y)
	Engine.time_scale = 1.0
	check(not fire.is_flaring(), "%s: the flare burns down" % region_id)
	check(biggest >= 4.0, "%s: it got really big (x%.1f)" % [region_id, biggest])
	check(WaxBoxFire.flares == before + 1, "%s: a fireball went up" % region_id)
	check(fire.boxes_left() == WaxBoxFire.BOXES_PER_NIGHT - 1, "%s: one box fewer" % region_id)
	# the rest of tonight's, straight through
	for i in WaxBoxFire.BOXES_PER_NIGHT - 1:
		fire._t = -1.0
		fire.toss()
	fire._t = -1.0
	check(fire.boxes_left() == 0 and not fire.can_toss() and "last" in fire.refusal(), "%s: then that's the last of tonight's" % region_id)
	GameClock.day += 1
	check(fire.can_toss(), "%s: more after the next night's supper" % region_id)
	if region_id == "merced_lake":
		var ring := fire.get_parent()
		check(ring is Station and ring.has_method("interact"), "Merced Lake's ring still cooks")
		check(fire.interact_priority > 0, "the fire's menu comes first while it's going")
	region.queue_free()
	await get_tree().process_frame


func test_vogelsang() -> void:
	var region: Region = load("res://scenes/regions/vogelsang.tscn").instantiate()
	add_child(region)
	await get_tree().process_frame
	check(WaxBoxFire.attach(region).is_empty(), "no fire at Vogelsang, above the park's 9,600 ft line for wood fires")
	check(Climate.elevation("vogelsang") > 9600, "Vogelsang is above 9,600 ft")
	region.queue_free()
	await get_tree().process_frame
