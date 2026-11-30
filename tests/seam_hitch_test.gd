extends Node
## Walking from area to area must not stall a frame (the skips Cory saw in
## the video): walks over seams in the real World at real speed, there and
## back and there again, and checks the work the world does at each step.
##  - Crossing a seam the woods past the maps' edges (SeamBackdrop) move
##    over with the maps: none are worked out again (that took up to 100 ms
##    on the crossing frame, and stood different trees in the corners).
##  - Walking up to a seam the woods are worked out a few rows a frame.
##  - At most one region gives back its pictures a frame (freeing several
##    at once stalled the frame after a crossing).
##  - The crossing frame, and the frame a seam is laid out, take no more
##    than a budget measured against this computer's speed (a calibration
##    loop at the start, so a slow CI runner gets a bigger budget), the
##    fastest of the three crossings of each seam, as noise only adds time.
## Run: godot --headless --path . res://tests/seam_hitch_test.tscn
## Exit code is the number of failed checks.

## Seams walked: [from, to], each crossed there, back and there again.
const SEAMS := [["four_mile_trailhead", "yosemite_village"], ["yosemite_village", "housekeeping_camp"], ["tioga_pass", "tuolumne_meadows"]]
## How far back from the seam each walk starts (px), so the region past it
## is set up and laid out as the player walks up.
const RUN := 1200.0
## Seconds to walk on past the seam.
const HOLD := 0.6
## The crossing frame's budget, in calibration loops (and never under
## BUDGET_MIN_MS), and the budget of the frame the next area is laid out
## (which takes it into the world, so more). Before the fixes (2026-11-29)
## the fastest crossings took 70-110 ms here and laying out 58-84 ms, with
## the calibration loop ~2.2 ms; after them 18-22 ms and 13-35 ms.
const BUDGET_LOOPS := 10.0
const BUDGET_MIN_MS := 30.0
const LAY_BUDGET_LOOPS := 14.0
const LAY_BUDGET_MIN_MS := 45.0

var failures := 0
var world: Node
var player: Player
var _last := 0
var _frame_ms := 0.0
## What happened in the frame being timed now.
var _crossed := false
var _laid := false
var _releases := 0
## The worst frame each kind of step took this walk, ms.
var cross_ms := 0.0
var lay_ms := 0.0
var most_releases := 0
var _was_released := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	# first each frame: the time since the last frame began is the last
	# frame's
	process_priority = -(1 << 30)
	SaveManager.save_path = "user://seam_hitch_test_save.json"
	SaveManager.delete_save()
	var calib := _calibrate()
	var budget := maxf(BUDGET_MIN_MS, calib * BUDGET_LOOPS)
	var lay_budget := maxf(LAY_BUDGET_MIN_MS, calib * LAY_BUDGET_LOOPS)
	print("      calibration loop %.2f ms: budget %.1f ms a crossing, %.1f ms laying an area out" % [calib, budget, lay_budget])
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	player = world.player
	Park.open_world = true
	for i in 5:
		await get_tree().process_frame
	world.seam_crossed.connect(func(_s: Vector2) -> void: _crossed = true)
	world.stream.region_streamed_in.connect(func(r: Region) -> void:
		if r != world.region:
			_laid = true)
	for pair: Array in SEAMS:
		await _start_in(pair[0])
		var best_cross := INF
		var best_lay := INF
		var moved := true
		var sliced := true
		most_releases = 0
		var counts: Array[String] = []
		for leg in 3:
			var from: String = pair[0] if leg % 2 == 0 else pair[1]
			var to: String = pair[1] if leg % 2 == 0 else pair[0]
			cross_ms = 0.0
			lay_ms = 0.0
			var walked := await _walk(from, to)
			if not walked:
				check(false, "%s -> %s: walked over the seam" % [from, to])
				break
			# one layout at most each time the areas laid out round the
			# player's change on the way up to the seam (the seam's own, and
			# in the Valley those the atlas lays round it), and none on the
			# crossing
			moved = moved and world.backdrop.layouts - _walk_layouts <= maxi(1, _laid_count) and _crossing_layouts == 0
			counts.append("%d/%d for %d changes" % [world.backdrop.layouts - _walk_layouts, _crossing_layouts, _laid_count])
			sliced = sliced and (world.backdrop.layouts == _walk_layouts or _saw_sliced)
			best_cross = minf(best_cross, cross_ms)
			if lay_ms > 0.0:
				best_lay = minf(best_lay, lay_ms)
		var what := "%s <-> %s" % pair
		check(moved, "%s: crossing moves the woods over, and works none out again (layouts/at the crossing, each walk: %s)" % [what, ", ".join(counts)])
		check(sliced, "%s: walking up to the seam, its woods are worked out over a few frames" % what)
		check(most_releases <= 1, "%s: at most one region gives back its pictures a frame (%d)" % [what, most_releases])
		check(best_cross < budget, "%s: the crossing frame takes %.1f ms at best (budget %.1f)" % [what, best_cross, budget])
		if best_lay < INF:
			check(best_lay < lay_budget, "%s: the frame the next area is laid out takes %.1f ms at best (budget %.1f)" % [what, best_lay, lay_budget])
	_release_all()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


## How long a fixed lump of script work takes here, ms (the fastest of a
## few tries): the yardstick for the budgets.
func _calibrate() -> float:
	var best := INF
	for attempt in 5:
		var start := Time.get_ticks_usec()
		var points: Array[Vector2] = []
		var cells := {}
		for i in 2000:
			var at := Vector2(fmod(i * 7.31, 977.0), fmod(i * 3.17, 613.0))
			points.append(at)
			cells[Vector2i(at / 44.0)] = i
		points.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
		best = minf(best, (Time.get_ticks_usec() - start) / 1000.0)
	return best


var _crossing_layouts := 0
## How often the set of areas laid out beside the player's (the seam's, and
## those round it from the ValleyAtlas) changed since the walk began.
var _laid_count := 0
var _laid_ids := ""
var _walk_layouts := 0
var _saw_sliced := false
var _layouts_before_cross := 0


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if _last != 0:
		_frame_ms = (now - _last) / 1000.0
		# what the last frame did, now that its time is known
		if _crossed:
			cross_ms = maxf(cross_ms, _frame_ms)
			_crossing_layouts += world.backdrop.layouts - _layouts_before_cross
		if _laid:
			lay_ms = maxf(lay_ms, _frame_ms)
		var released := RegionTextures.releases - _was_released
		most_releases = maxi(most_releases, released)
	if is_instance_valid(world) and not world.backdrop._job.is_empty():
		_saw_sliced = true
	if is_instance_valid(world) and world.region:
		var ids: Array = world.laid_neighbors().map(func(r: Region) -> String: return r.region_id)
		ids.sort()
		var key: String = world.region.region_id + ":" + ",".join(ids)
		# (a change while in one area: not the walk's start, nor the
		# crossing, which hands the same areas round)
		if key != _laid_ids:
			if _laid_ids.get_slice(":", 0) == world.region.region_id:
				_laid_count += 1
			_laid_ids = key
	_crossed = false
	_laid = false
	_was_released = RegionTextures.releases
	if is_instance_valid(world):
		_layouts_before_cross = world.backdrop.layouts
	_last = now


func _release_all() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)


func _start_in(id: String) -> void:
	_release_all()
	player.collision_mask = 0
	GameClock.minutes = 11 * 60
	await world.go_to_region(id, "arrival")
	for i in 60:
		await get_tree().process_frame


## Walks from region [param from] at the seam into [param to] and on past
## it. False if it never got there.
func _walk(from: String, to: String) -> bool:
	var r: Region = world.region
	if r.region_id != from:
		return false
	var exit: RegionExit = null
	for e: RegionExit in world._seam_exits(r):
		if e.target_region == to:
			exit = e
	if exit == null:
		return false
	var bounds := r.get_bounds()
	var at := r.to_local(exit.global_position)
	var side := Seam._side_of(bounds, at, Seam.EXIT_SLACK)
	var start := (at - Vector2(side) * RUN).clamp(bounds.position + Vector2(48, 48), bounds.end - Vector2(48, 48))
	if side.x != 0:
		start.y = clampf(at.y, bounds.position.y + 48, bounds.end.y - 48)
	else:
		start.x = clampf(at.x, bounds.position.x + 48, bounds.end.x - 48)
	player.global_position = r.to_global(start)
	world._arrived_at = Vector2.INF
	world._settle_view()
	for i in 20:
		await get_tree().process_frame
	# (counted from here: the jump back to the start can take areas away
	# that come back on the walk)
	_walk_layouts = world.backdrop.layouts
	_laid_count = 0
	_laid_ids = ""
	_crossing_layouts = 0
	_saw_sliced = false
	cross_ms = 0.0
	lay_ms = 0.0
	var action: String = {Vector2i.LEFT: "move_left", Vector2i.RIGHT: "move_right", Vector2i.UP: "move_up", Vector2i.DOWN: "move_down"}[side]
	Input.action_press(action)
	var started := Time.get_ticks_msec()
	while world.region.region_id == from and Time.get_ticks_msec() - started < (RUN / 100.0 + 6.0) * 1000.0:
		await get_tree().process_frame
	var past := Time.get_ticks_msec()
	while Time.get_ticks_msec() - past < HOLD * 1000.0:
		await get_tree().process_frame
	Input.action_release(action)
	await get_tree().process_frame
	return world.region.region_id == to
