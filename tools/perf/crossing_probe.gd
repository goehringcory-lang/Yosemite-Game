extends Node
## Walks the player over every walking way out of every outdoor area, both
## ways, holding the direction keys as a player would, and logs each frame:
## where the player and the view are in one unbroken set of coordinates
## (seam crossings shift everything, so the shifts are added back), whether
## the player moved, and how the crossing went (walked over a seam, or cut
## to the next place). Prints one CROSS line per way and a summary.
##
## What counts as a jump:
## - seam: the view or the drawn player moving further in a frame than
##   walking could carry it (STEP_SLACK), or the player standing still at
##   the edge while the key is held (a wait for the next place to load).
## - cut (not a seam): arriving on an edge other than the one facing the
##   way they left, facing away from the way they walked, stuck where they
##   landed, or sent straight back.
##
## Headless, at a 60 Hz screen's pace (the window is set to 960x540 so the
## camera's limits act as in play):
##   godot --headless --path . res://tools/perf/crossing_probe.tscn
## CROSS_ONLY=<region id> (comma list) limits it to ways out of those areas;
## CROSS_SHARD=<i>/<n> runs every n-th way from i (for parallel runs);
## CROSS_EXIT=<exit name> (comma list) to those exits;
## CROSS_CSV=<path> writes every frame of every way.
## To watch: VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot
## --path . --write-movie out.avi --fixed-fps 60 res://tools/perf/crossing_probe.tscn

## Frames walked before giving up on reaching the way.
const MAX_FRAMES := 1500
## Frames walked on after arriving.
const AFTER := 240
## How far in from the way the walk starts.
const START_IN := 1000.0
## More than walking speed this many times over in one frame is a jump.
const STEP_SLACK := 2.5
## A frame's view step this much over the steps around it is a kick.
const KICK := 3.0
## Frames standing still at an edge with the key held that count as a stall.
const STALL_FRAMES := 6

var _acc := Vector2.ZERO
var _crossed := 0
## How much of each laid-out area shows (its fade), by id, as of the last _laid.
var _alpha := {}
var _changed := 0
var _csv: FileAccess = null
## How big a kick counts as a jump, and how far past a walking step a
## frame's step may go (KICK, STEP_SLACK by default). Tests on shared
## machines loosen them: there an uneven frame or the view catching up
## after a limit opens moves a few px more, while the jumps they guard
## against are 20 px and more.
var kick_limit := KICK
var step_slack := STEP_SLACK
## Runs last each frame, after the cameras have moved.
var _late := Late.new()


class Late extends Node:
	signal ticked
	## How long the frame just read took.
	var delta := 0.0

	func _init() -> void:
		process_priority = 1 << 20
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(frame_delta: float) -> void:
		delta = frame_delta
		ticked.emit()


func _env(key: String, fallback: String) -> String:
	return OS.get_environment(key) if OS.get_environment(key) != "" else fallback


## Every walking exit to another area in every outdoor area:
## [{from, exit, to, spawn}].
func ways_out(only_list: Array = [], exit_list: Array = []) -> Array:
	var ways := []
	var dir := DirAccess.open("res://scenes/regions")
	var files := Array(dir.get_files()).filter(func(f: String) -> bool: return f.ends_with(".tscn"))
	files.sort()
	var only := _env("CROSS_ONLY", "")
	var only_ids := only.split(",", false) if only != "" else PackedStringArray()
	if not only_list.is_empty():
		only_ids = PackedStringArray(only_list)
	for file in files:
		var from: String = file.get_basename()
		if not only_ids.is_empty() and not from in only_ids:
			continue
		var scene: PackedScene = load("res://scenes/regions/" + file)
		var made := scene.instantiate()
		if made is Region and not made.indoors:
			for node in made.find_children("*", "RegionExit", true, false):
				var exit := node as RegionExit
				if exit.target_region == "" or exit.open_hour != 0 or exit.close_hour != 24:
					continue
				# timed ways (trails that take clock time) fade: with
				# CROSS_TIMED=1 they are walked too, for where they land
				if exit.minutes > 0 and _env("CROSS_TIMED", "") == "":
					continue
				if not ResourceLoader.exists("res://scenes/regions/%s.tscn" % exit.target_region):
					continue
				var exit_only := _env("CROSS_EXIT", "")
				var exit_ids := exit_only.split(",", false) if exit_only != "" else PackedStringArray()
				if not exit_list.is_empty():
					exit_ids = PackedStringArray(exit_list)
				if not exit_ids.is_empty() and not exit.name in exit_ids:
					continue
				ways.append({"from": from, "exit": str(made.get_path_to(exit)), "to": exit.target_region, "spawn": exit.target_spawn, "minutes": exit.minutes})
		made.free()
	var shard := _env("CROSS_SHARD", "")
	if shard != "":
		var parts := shard.split("/")
		var i := int(parts[0])
		var n := int(parts[1])
		var kept := []
		for k in ways.size():
			if k % n == i:
				kept.append(ways[k])
		ways = kept
	return ways


func _press(dir: Vector2) -> void:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	if dir.x < -0.01:
		Input.action_press("move_left", absf(dir.x))
	elif dir.x > 0.01:
		Input.action_press("move_right", absf(dir.x))
	if dir.y < -0.01:
		Input.action_press("move_up", absf(dir.y))
	elif dir.y > 0.01:
		Input.action_press("move_down", absf(dir.y))


## Which edge of [param bounds] [param at] is nearest, as a unit step out.
static func _out_of(bounds: Rect2, at: Vector2) -> Vector2i:
	var gaps := [at.x - bounds.position.x, bounds.end.x - at.x, at.y - bounds.position.y, bounds.end.y - at.y]
	return [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN][gaps.find(gaps.min())]


## A free spot near [param want], searching outwards, or INF.
func _free_spot(world: Node, want: Vector2) -> Vector2:
	var player: CharacterBody2D = world.player
	for radius in range(0, 160, 8):
		for k in (1 if radius == 0 else 12):
			var spot := want + Vector2.from_angle(k * TAU / 12.0) * radius
			if not player.test_move(Transform2D(0.0, spot), Vector2.ZERO):
				return spot
	return Vector2.INF


## A spot near [param want] (on the line in from [param goal]) with a clear
## straight walk to [param goal], or INF: tries nearer and to either side.
func _clear_start(world: Node, goal: Vector2, want: Vector2) -> Vector2:
	var player: CharacterBody2D = world.player
	var back := want - goal
	var side := Vector2(-back.y, back.x).normalized()
	for frac in [1.0, 0.8, 0.6, 1.3, 0.45, 0.3, 0.2]:
		for lateral in [0.0, 24.0, -24.0, 48.0, -48.0, 80.0, -80.0]:
			var spot: Vector2 = goal + back * frac + side * lateral
			var aim: Vector2 = goal + side * lateral
			if player.test_move(Transform2D(0.0, spot), Vector2.ZERO):
				continue
			if not player.test_move(Transform2D(0.0, spot), aim - spot):
				return spot
	return Vector2.INF


## A winding walk to [param goal] when no straight one is clear: searches
## outwards from the goal over open ground (the player's own body) and
## returns the points to steer through, from about [param length] px of
## walking away in to the goal; empty if there is none.
func _route_from(world: Node, goal: Vector2, length: float) -> Array[Vector2]:
	var player: CharacterBody2D = world.player
	var cell := 24.0
	var key := func(v: Vector2) -> Vector2i: return Vector2i(roundi(v.x / cell), roundi(v.y / cell))
	var root: Vector2i = key.call(goal)
	var seen := {root: [goal, 0.0, root]}
	var front: Array[Vector2] = [goal]
	var best := goal
	var best_gap := INF
	var guard := 0
	while not front.is_empty() and guard < 60000:
		var at: Vector2 = front.pop_front()
		guard += 1
		var d: float = seen[key.call(at)][1] + 1.0
		var walked := d * cell
		if walked > length * 1.4:
			break
		if absf(walked - length) < best_gap:
			best_gap = absf(walked - length)
			best = at
		for step: Vector2 in [Vector2(cell, 0), Vector2(-cell, 0), Vector2(0, cell), Vector2(0, -cell)]:
			var next := at + step
			var k: Vector2i = key.call(next)
			if seen.has(k):
				continue
			if player.test_move(Transform2D(0.0, at), step):
				continue
			seen[k] = [next, d, key.call(at)]
			front.append(next)
	var route: Array[Vector2] = []
	var k: Vector2i = key.call(best)
	while k != root:
		route.append(seen[k][0])
		k = seen[k][2]
	route.append(goal)
	return route


func _walk(world: Node, way: Dictionary, wind := false) -> Dictionary:
	var result := {"kind": "none", "why": ""}
	# a timed way before this one may still be fading in
	for i in 600:
		if not world._busy:
			break
		await get_tree().process_frame
	for attempt in 3:
		await world.go_to_region(way.from, "arrival")
		for i in 5:
			await get_tree().process_frame
		if world.region.region_id == way.from:
			break
	var region: Region = world.region
	var exit := region.get_node_or_null(way.exit) as RegionExit
	if exit == null:
		result.why = "no exit"
		return result
	var bounds := region.get_bounds()
	var exit_at := region.to_local(exit.global_position)
	var gaps := [exit_at.x - bounds.position.x, bounds.end.x - exit_at.x, exit_at.y - bounds.position.y, bounds.end.y - exit_at.y]
	var on_edge: bool = gaps.min() <= Seam.EXIT_SLACK
	var out := Vector2(_out_of(bounds, exit_at))
	var start_in := float(_env("CROSS_START", str(START_IN)))
	var start := exit.global_position - out * start_in
	# inside the map, off its very edge
	var inner := bounds.grow(-96.0)
	start = region.to_global(region.to_local(start).clamp(inner.position, inner.end))
	if not on_edge:
		# a way inside the map (a trailhead, a gate): walk at it from below
		start = exit.global_position + Vector2(0, START_IN * 0.6)
	var spot := _clear_start(world, exit.global_position, start)
	var route: Array[Vector2] = []
	if spot == Vector2.INF and wind:
		# no straight walk is clear: wind round what is in the way
		route = _route_from(world, _free_spot(world, exit.global_position), START_IN * 0.7)
		if route.size() > 1:
			spot = route[0]
		else:
			route = []
	if spot == Vector2.INF:
		spot = _free_spot(world, start)
	if spot == Vector2.INF:
		result.why = "no free start"
		return result
	world.player.global_position = spot
	world._arrived_at = Vector2.INF
	world._update_seam(true)
	world._fit_camera()
	world._settle_view()
	# let a staged neighbor get set up, as it would while walking up
	for i in 40:
		await get_tree().process_frame
	world._settle_view()
	await get_tree().process_frame
	_acc = Vector2.ZERO
	_crossed = 0
	_changed = 0
	var camera: Camera2D = world._camera()
	var frames: Array = []
	var arrived_frame := -1
	var arrived_region := ""
	var arrived_at := Vector2.ZERO
	var walk_dir := out if on_edge else (exit.global_position - spot).normalized()
	var facing_wanted := Vector2i(roundi(walk_dir.x), 0) if absf(walk_dir.x) > absf(walk_dir.y) else Vector2i(0, roundi(walk_dir.y))
	var facing_after := Vector2i.ZERO
	var stall := 0
	var sidestep := 0
	var blocked := 0
	var side_sign := 1.0
	var worst_stall := 0
	var last_pos: Vector2 = world.player.global_position
	var last_view := camera.get_screen_center_position()
	var last_screen: Vector2 = world.player.get_global_transform_with_canvas().origin
	var biggest_view := 0.0
	var biggest_screen := 0.0
	var biggest_player := 0.0
	var winding := route.size() > 1
	var steps_limit := Player.SPEED / 60.0 * step_slack
	var view_steps: Array[float] = []
	# the areas laid out (this one and the one past a seam): where each
	# sits, in the walk's unbroken coordinates
	var laid := _laid(world)
	var last_alpha := _alpha.duplicate()
	var view_size: Vector2 = camera.get_viewport_rect().size / camera.zoom
	var popped: Array[String] = []
	var last_limits := _limits(camera)
	var start_region: String = region.region_id
	var drawn_from := Engine.get_frames_drawn()
	var last_ticks := Engine.get_physics_frames()
	var frame := 0
	while frame < MAX_FRAMES:
		var dir := walk_dir
		while route.size() > 1 and world.player.global_position.distance_to(route[0]) < 20.0:
			route.pop_front()
		if route.size() > 1 and arrived_frame < 0 and world.region.region_id == start_region:
			dir = (route[0] - world.player.global_position).normalized()
		elif not on_edge and arrived_frame < 0 and world.region.region_id == start_region:
			dir = (exit.global_position - world.player.global_position).normalized() if world.region.is_ancestor_of(exit) else walk_dir
		# held up by something in the way (a signpost, a rock): step
		# round it, as a player would
		if arrived_frame < 0 and blocked > 10 and sidestep == 0:
			sidestep = 30
			side_sign = -side_sign
		if sidestep > 0:
			sidestep -= 1
			dir = (dir + Vector2(-dir.y, dir.x) * side_sign * 1.5).normalized()
		_press(dir)
		# read once the frame's moves are all done, cameras too
		await _late.ticked
		frame += 1
		var ticks := Engine.get_physics_frames()
		# A slow frame (a busy machine, a load) takes longer than 1/60 s,
		# and the player (more physics ticks) and the easing camera (a
		# longer delta) rightly move that much further: measure each step
		# per 60th of a second, so only a real jump stands out.
		var per := maxf(1.0, maxf(float(ticks - last_ticks), _late.delta * 60.0))
		last_ticks = ticks
		var pos: Vector2 = world.player.global_position + _acc
		var view := camera.get_screen_center_position() + _acc
		var screen: Vector2 = world.player.get_global_transform_with_canvas().origin
		var moved := pos.distance_to(last_pos) / per
		var view_step := view.distance_to(last_view) / per
		var screen_step := screen.distance_to(last_screen) / per
		var busy: bool = world._busy
		view_steps.append(view_step if not busy else -1.0)
		var view_rect := Rect2(view - view_size / 2.0, view_size)
		var now_laid := _laid(world)
		var now_alpha := _alpha.duplicate()
		if not busy:
			for id in laid:
				if not now_laid.has(id) and laid[id].intersects(view_rect.grow(-110.0)) and last_alpha.get(id, 1.0) > 0.1:
					popped.append("%s vanished on screen (frame %d)" % [id, frame])
				elif now_laid.has(id) and now_laid[id].position.distance_to(laid[id].position) > 0.5 and now_laid[id].intersects(view_rect):
					popped.append("%s moved %.0f px on screen (frame %d)" % [id, now_laid[id].position.distance_to(laid[id].position), frame])
			for id in now_laid:
				if not laid.has(id) and now_laid[id].intersects(view_rect.grow(-110.0)) and _alpha.get(id, 1.0) > 0.1:
					popped.append("%s appeared on screen (frame %d)" % [id, frame])
			var limits := _limits(camera)
			if limits != last_limits:
				# the view was held by a limit that moved: it will slide
				var held := view_rect.grow(1.0)
				for side in 4:
					var was: float = last_limits[side]
					var to: float = limits[side]
					var edge := [view_rect.position.x, view_rect.end.x, view_rect.position.y, view_rect.end.y][side] as float
					var outward := -1.0 if side % 2 == 0 else 1.0
					# closing in on a view that is up against it: pushed
					if (to - was) * outward < -12.0 and (edge - was) * outward > -2.0:
						popped.append("view pushed by a limit that closed %.0f px (frame %d)" % [absf(to - was), frame])
			last_limits = limits
		laid = now_laid
		last_alpha = now_alpha
		if _env("CROSS_TRACE", "") != "" and arrived_frame < 0:
			var tgt: String = way.to
			print("TRACE f=%d edge_gap=%.0f view=%s ready=%s set_up=%s seam=%s loading=%s queue=%d" % [frame,
				Seam.edge_gap(world.region.get_bounds(), world.region.to_local(exit.global_position) if world.region.is_ancestor_of(exit) else Vector2.ZERO, world.region.to_local(world.player.global_position)),
				str(view.round()), world._region_ready(tgt), world._regions.has(tgt),
				world.seam.neighbor.region_id if world.seam else "-", world._preloading.get_file(), world._preload_queue.size()])
		if not busy and arrived_frame < 0:
			biggest_view = maxf(biggest_view, view_step)
			biggest_screen = maxf(biggest_screen, screen_step)
			biggest_player = maxf(biggest_player, moved)
			var near_edge := Seam.edge_gap(world.region.get_bounds(), world.region.to_local(exit.global_position), world.region.to_local(world.player.global_position)) < 24.0 if on_edge and world.region.is_ancestor_of(exit) else false
			blocked = blocked + 1 if moved < 0.05 and world.player.can_act else 0
			if moved < 0.05 and world.player.can_act and near_edge:
				stall += 1
				worst_stall = maxi(worst_stall, stall)
			else:
				stall = 0
		if _csv:
			_csv.store_line("%s,%s,%d,%d,%s,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%d,%d,%.2f,%.2f,%d,%d,%d,%d" % [way.from, way.exit, frame, ticks, world.region.region_id, pos.x, pos.y, view.x, view.y, screen.x, screen.y, int(busy), _crossed, camera.offset.x, camera.offset.y, camera.limit_left + roundi(_acc.x), camera.limit_right + roundi(_acc.x), camera.limit_top + roundi(_acc.y), camera.limit_bottom + roundi(_acc.y)])
		last_pos = pos
		last_view = view
		last_screen = screen
		if arrived_frame < 0 and world.region.region_id != start_region and not busy:
			arrived_frame = frame
			arrived_region = world.region.region_id
			arrived_at = world.region.to_local(world.player.global_position)
			facing_after = world.player.facing
			if _crossed == 0:
				# a cut: start measuring again on this side
				last_pos = pos
				last_view = view
				last_screen = screen
		if arrived_frame >= 0 and frame - arrived_frame >= AFTER:
			break
	_press(Vector2.ZERO)
	# which frames of a --write-movie recording this walk is
	print("CROSS_MOVIE %s/%s drawn %d-%d arrived %d" % [way.from, way.exit, drawn_from, Engine.get_frames_drawn(), drawn_from + arrived_frame])
	result.frames = frame
	result.stall = worst_stall
	result.view_step = biggest_view
	result.screen_step = biggest_screen
	result.player_step = biggest_player
	result.limit = steps_limit
	if arrived_frame < 0:
		result.kind = "never"
		result.why = "never left %s (stuck or blocked)" % start_region
		return result
	result.to = arrived_region
	result.kind = "seam" if _crossed > 0 else "cut"
	var problems: Array[String] = []
	if arrived_region != way.to:
		problems.append("went to %s, not %s" % [arrived_region, way.to])
	if result.kind == "seam":
		if biggest_view > steps_limit:
			problems.append("view jumped %.0f px" % biggest_view)
	# a frame where the view moves much more than the frames around it
	var kick := 0.0
	var kick_at := 0
	for i in view_steps.size():
		if view_steps[i] < 0.0 or i < 60:
			continue
		var around: Array[float] = []
		for j in range(maxi(0, i - 6), mini(view_steps.size(), i + 7)):
			if j != i and view_steps[j] >= 0.0:
				around.append(view_steps[j])
		if around.size() < 4:
			continue
		around.sort()
		var k := view_steps[i] - around[around.size() / 2]
		if k > kick:
			kick = k
			kick_at = i + 1
	result.kick = kick
	if kick > kick_limit:
		problems.append("view kicked %.1f px (frame %d)" % [kick, kick_at])
	for p in popped.slice(0, 4):
		problems.append(p)
	if result.kind == "seam":
		pass
		if biggest_player > steps_limit:
			problems.append("player jumped %.0f px" % biggest_player)
		if biggest_screen > steps_limit:
			problems.append("player on screen jumped %.0f px" % biggest_screen)
	# (a winding walk waits at corners, along the edge: not a load wait)
	if on_edge and worst_stall >= STALL_FRAMES and not winding:
		problems.append("stood still %d frames at the edge" % worst_stall)
	# after arriving: kept walking on?
	var after_moved: float = (world.player.global_position + _acc).distance_to(pos_after_arrival(world, arrived_at))
	if result.kind == "cut":
		var nb: Rect2 = world.region.get_bounds()
		var edge := _out_of(nb, arrived_at)
		var edge_gap: float = [arrived_at.x - nb.position.x, nb.end.x - arrived_at.x, arrived_at.y - nb.position.y, nb.end.y - arrived_at.y].min()
		result.landed_edge = edge
		result.edge_gap = edge_gap
		if on_edge and edge_gap < 400.0 and Vector2(edge) != -out:
			problems.append("left by the %s edge, came in on the %s edge" % [_edge_name(Vector2i(out)), _edge_name(edge)])
		if on_edge and facing_after != facing_wanted:
			problems.append("faced %s after walking %s" % [_edge_name(facing_after), _edge_name(facing_wanted)])
		if on_edge and int(way.get("minutes", 0)) == 0:
			problems.append("cut (not walked over) at an edge")
	if world.region.region_id != arrived_region:
		problems.append("sent on to %s" % world.region.region_id)
	if after_moved < 8.0 and world.region.region_id == arrived_region:
		problems.append("stuck after arriving")
	result.problems = problems
	return result


## The areas laid out now, by id, as rects in the walk's coordinates.
func _laid(world: Node) -> Dictionary:
	var out := {}
	var regions: Array = [world.region]
	# the seam's area and, in the Valley atlas, the areas laid round it
	for r: Region in world.laid_neighbors():
		if r.is_inside_tree():
			regions.append(r)
	# those fading out (one seam handing over to the next) are still there
	var fading: Dictionary = world.fading_neighbors()
	for r: Region in fading:
		if not r in regions:
			regions.append(r)
	_alpha.clear()
	for r in regions:
		var rect: Rect2 = r.get_bounds()
		rect.position += r.global_position + _acc
		out[r.region_id] = rect
		_alpha[r.region_id] = r.modulate.a
	return out


func _limits(camera: Camera2D) -> Array:
	return [camera.limit_left + _acc.x, camera.limit_right + _acc.x, camera.limit_top + _acc.y, camera.limit_bottom + _acc.y]


func pos_after_arrival(world: Node, arrived_at: Vector2) -> Vector2:
	return world.region.to_global(arrived_at) + _acc


static func _edge_name(v: Vector2i) -> String:
	match v:
		Vector2i.LEFT: return "west"
		Vector2i.RIGHT: return "east"
		Vector2i.UP: return "north"
		Vector2i.DOWN: return "south"
	return str(v)


## Hooks the probe onto [param world] (made and added already), for a test
## that walks a few ways with [method walk] (set [member standalone] false
## before adding the probe, so it doesn't run the whole park itself).
func attach(world: Node) -> void:
	if _late.get_parent() == null:
		add_child(_late)
	world.seam_crossed.connect(func(shift: Vector2) -> void:
		_acc -= shift
		_crossed += 1)
	world.region_changed.connect(func(_r: Region) -> void: _changed += 1)


## Walks [param way] (from [method ways_out]): {kind, problems, kick, ...}.
func walk(world: Node, way: Dictionary) -> Dictionary:
	var got := await _walk(world, way)
	if got.kind == "never":
		# held up by a wall on the straight way in: wind round it
		var again := await _walk(world, way, true)
		if again.kind != "never":
			got = again
	var problems: Array = got.get("problems", [got.why] if got.why != "" else [])
	if got.kind == "never":
		problems = [got.why]
	got.problems = problems
	return got


var standalone := true


func _ready() -> void:
	if not standalone:
		return
	SaveManager.save_path = "user://crossing_probe_%d_save.json" % OS.get_process_id()
	SaveManager.delete_save()
	Settings.tips = false
	Park.open_world = true
	get_window().size = Vector2i(960, 540)
	var csv_path := _env("CROSS_CSV", "")
	if csv_path != "":
		_csv = FileAccess.open(csv_path, FileAccess.WRITE)
		_csv.store_line("from,exit,frame,tick,region,x,y,view_x,view_y,screen_x,screen_y,busy,crossed,off_x,off_y,lim_l,lim_r,lim_t,lim_b")
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	attach(world)
	for i in 10:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = 1
	# headless frames come as fast as they can, so loads in the background
	# take far fewer frames than in play: hold it to a 60 Hz screen's pace
	# (run without --fixed-fps), so the next area loads as late as it would
	Engine.max_fps = 60
	var ways := ways_out()
	var limit := int(_env("CROSS_LIMIT", "0"))
	if limit > 0:
		ways.resize(mini(limit, ways.size()))
	print("CROSS ways=%d" % ways.size())
	var bad := 0
	for way in ways:
		GameClock.minutes = 11 * 60
		var got := await walk(world, way)
		var problems: Array = got.problems
		if not problems.is_empty():
			bad += 1
		print("CROSS %s %s/%s -> %s:%s %s view=%.1f kick=%.1f player=%.1f stall=%d | %s" % [
			"BAD " if not problems.is_empty() else "ok  ", way.from, way.exit, way.to, way.spawn, got.kind,
			got.get("view_step", 0.0), got.get("kick", 0.0), got.get("player_step", 0.0), got.get("stall", 0),
			"; ".join(problems)])
	print("CROSS SUMMARY %d ways, %d with problems" % [ways.size(), bad])
	if _csv:
		_csv.close()
	SaveManager.delete_save()
	get_tree().quit()
