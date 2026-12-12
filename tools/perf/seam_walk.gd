extends Node
## Walks the player across a chain of seams (see Seam) at real speed, the way
## a player crosses the park on foot, and records every frame: how long it
## took, where its time went, and what the world was doing (laying the next
## area out, crossing into it), so the hitches walking from area to area
## can be found and charted.
##
## Each hop starts PERF_RUN px back from the seam (so the area past it is
## set up and laid out the way it is when you walk up to it) and walks
## straight at it, on through the edge and PERF_HOLD seconds past it. The
## player walks through trees and rocks (collisions off) so a hop is always
## the same straight walk; doors and exits still see them.
## Environment:
##   PERF_ROUTE   comma-separated region ids walked in order; a "/" starts a
##                new chain (a cut there, not measured). Default: DEFAULT_ROUTE
##   PERF_RUN     px back from each seam to start walking (default 1400)
##   PERF_HOLD    seconds to keep walking past each seam (default 1.2)
##   PERF_CSV     optional path for the per-frame CSV
##   PERF_SLOW_MS frames longer than this are listed (default 33)
##   PERF_HOUR    clock hour (default 11)
## Run: xvfb-run godot --path . res://tools/perf/seam_walk.tscn (frames with
## drawing), or --headless (the game's own work only).

const DEFAULT_ROUTE := "tunnel_view,bridalveil_fall,four_mile_trailhead,yosemite_village,housekeeping_camp,curry_village,upper_pines,happy_isles,tenaya_creek,mirror_lake,tenaya_canyon,crows_camp" \
		+ "/yosemite_village,leidig_meadow,el_capitan_meadow,big_oak_flat_junction" \
		+ "/badger_pass,bridalveil_creek,glacier_point,illilouette" \
		+ "/yosemite_falls_trail,yosemite_point,north_dome" \
		+ "/tioga_pass,tuolumne_meadows,lyell_canyon,donohue_pass" \
		+ "/tuolumne_meadows,tenaya_lake,may_lake" \
		+ "/tuolumne_meadows,glen_aulin,grand_canyon_tuolumne"

var _world: Node
var _player: Player
var _last := 0
## One row per frame: ms, hop, phase, script ms, physics ms, draw ms,
## render cpu, render gpu, events bitmask.
var rows: Array[PackedFloat64Array] = []
var hops: Array[String] = []
var _hop := -1
var _phase := 0
enum { SETUP, WALK, CROSSED }
const PHASES := ["setup", "walk", "crossed"]
## events seen this frame
var _events := 0
const EV_LAID := 1
const EV_CROSSED := 2
const EV_CHANGED := 4
var _process_start := 0
var _physics_start := 0
## Where a frame's time went outside the scripts: from the end of the last
## frame's processing to this one's first physics tick (deleting, deferred
## calls, drawing), and from its last physics tick to its processing.
var _end_proc := 0
var _phys_end := 0
var _phys_first := 0
var _tail_us := 0
## When the deferred calls queued before the frame's processing ended were
## done, and how many nodes there were then.
var _deferred_at := 0
var _nodes_end := 0
var _script_us := 0.0
var _physics_us := 0.0
var _pre_draw := 0
var _draw_us := 0.0
var _crossed_at := -1
var _slow_ms := 33.0


## With PERF_SEGMENTS, a probe after each of World's children and each
## autoload notes the time as processing reaches it, so a slow frame can say
## which of them took the time.
class _Probe extends Node:
	var profile: Node
	var index := 0
	func _process(_delta: float) -> void:
		profile._stamps[index] = Time.get_ticks_usec()
	func _physics_process(_delta: float) -> void:
		profile._stamps[index + 1] = Time.get_ticks_usec()

var _probes: Array[Node] = []
var _probe_names: Array[String] = []
var _stamps: Array[int] = []


func _add_probes(inside: Node = null) -> void:
	var after: Array[Node] = []
	if inside:
		if inside.has_meta("probed"):
			return
		inside.set_meta("probed", true)
		for child in inside.get_children():
			after.append(child)
			# one level further down (Entities' people, a region's helpers)
			after.append_array(child.get_children())
	else:
		for child in get_tree().root.get_children():
			if child != self:
				after.append(child)
		after.append_array(_world.get_children())
	_stamps.resize(_stamps.size() + after.size() * 2 + 2)
	for node in after:
		if node is _Probe or node.has_meta("probe"):
			continue
		var probe := _Probe.new()
		probe.profile = self
		probe.index = _probes.size() * 2
		probe.name = "Probe_" + node.name
		probe.set_meta("probe", true)
		node.get_parent().add_child(probe)
		node.get_parent().move_child(probe, node.get_index() + 1)
		_probes.append(probe)
		_probe_names.append(("%s/" % node.get_parent().name if inside else "") + String(node.name))


## The slowest stretches of the last frame's processing, by what ran just
## before each probe.
func _segments() -> String:
	var parts := []
	for kind in 2:
		var prev := 0
		for i in _probes.size():
			var at := _stamps[i * 2 + kind]
			if prev != 0 and at > prev and at - prev > 1500:
				parts.append("%s%s %.1f" % ["p:" if kind == 1 else "", _probe_names[i], (at - prev) / 1000.0])
			if at != 0:
				prev = at
	return " ".join(parts)


class _End extends Node:
	var profile: Node
	func _ready() -> void:
		process_priority = 1 << 30
		process_physics_priority = 1 << 30
	func _process(_delta: float) -> void:
		profile._script_us = Time.get_ticks_usec() - profile._process_start
		profile._end_proc = Time.get_ticks_usec()
		profile._deferred_at = 0
		profile._nodes_end = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		profile._stamp_deferred.call_deferred()
	func _physics_process(_delta: float) -> void:
		profile._physics_us += Time.get_ticks_usec() - profile._physics_start
		profile._phys_end = Time.get_ticks_usec()


func _stamp_deferred() -> void:
	_deferred_at = Time.get_ticks_usec()


func _physics_process(_delta: float) -> void:
	_physics_start = Time.get_ticks_usec()
	if _phys_first == 0:
		_phys_first = _physics_start
		_tail_us = _physics_start - _end_proc


func _ready() -> void:
	process_priority = -(1 << 30)
	# first each physics tick, to time the tail of the frame before
	process_physics_priority = -(1 << 30)
	var end := _End.new()
	end.profile = self
	add_child(end)
	RenderingServer.frame_pre_draw.connect(func() -> void: _pre_draw = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _draw_us = Time.get_ticks_usec() - _pre_draw)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_slow_ms = float(_env("PERF_SLOW_MS", "33"))
	seed(7)
	SaveManager.save_path = "user://seam_walk_save.json"
	SaveManager.delete_save()
	_world = load("res://scenes/world/world.tscn").instantiate()
	add_child(_world)
	_player = _world.player
	Park.open_world = true
	for i in 5:
		await get_tree().process_frame
	if _env("PERF_SEGMENTS", "") != "":
		_add_probes()
		_world.region_changed.connect(func(r: Region) -> void: _add_probes(r))
		_world.stream.region_streamed_in.connect(func(r: Region) -> void: _add_probes.call_deferred(r))
	_world.stream.region_streamed_in.connect(func(_r: Region) -> void: _events |= EV_LAID)
	_world.seam_crossed.connect(func(_s: Vector2) -> void: _events |= EV_CROSSED)
	_world.region_changed.connect(func(_r: Region) -> void: _events |= EV_CHANGED)
	var run := float(_env("PERF_RUN", "1400"))
	var hold := float(_env("PERF_HOLD", "1.2"))
	for chain in _env("PERF_ROUTE", DEFAULT_ROUTE).split("/", false):
		var ids := chain.split(",", false)
		await _start_in(ids[0])
		for k in range(1, ids.size()):
			await _walk_hop(ids[k - 1], ids[k], run, hold)
	_hop = -1
	_summary()
	var csv := _env("PERF_CSV", "")
	if csv != "":
		var f := FileAccess.open(csv, FileAccess.WRITE)
		f.store_line("frame,ms,hop,phase,script_ms,physics_ms,draw_ms,render_cpu,render_gpu,events,pipelines,texture_mb")
		for i in rows.size():
			var r := rows[i]
			f.store_line("%d,%.2f,%d,%d,%.2f,%.2f,%.2f,%.2f,%.2f,%d,%d,%.1f" % [i, r[0], int(r[1]), int(r[2]), r[3], r[4], r[5], r[6], r[7], int(r[8]), int(r[9]), r[10]])
		var h := FileAccess.open(csv.get_basename() + "_hops.txt", FileAccess.WRITE)
		for name in hops:
			h.store_line(name)
	get_tree().quit()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	_process_start = now
	if _hop >= 0:
		var ms := (now - _last) / 1000.0
		var vp := get_viewport().get_viewport_rid()
		rows.append(PackedFloat64Array([ms, _hop, _phase, _script_us / 1000.0, _physics_us / 1000.0, _draw_us / 1000.0,
				RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(vp), _events,
				_pipelines(), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0]))
		if ms > _slow_ms and _phase != SETUP:
			print("SLOW %6.1f ms  hop %s %s  (scripts %.1f physics %.1f draw %.1f) events %d" % [ms, hops[_hop], PHASES[_phase],
					_script_us / 1000.0, _physics_us / 1000.0, _draw_us / 1000.0, _events])
			if not _probes.is_empty():
				print("     ", _segments())
			print("     outside scripts: last frame's tail %.1f (deferred calls before ours %.1f; nodes %d -> %d), physics to process %.1f" % [_tail_us / 1000.0,
					(_deferred_at - _end_proc) / 1000.0, _nodes_end, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
					(_process_start - _phys_end) / 1000.0 if _phys_end > _phys_first else 0.0])
	_events = 0
	if not _probes.is_empty():
		_stamps.fill(0)
	_physics_us = 0.0
	_phys_first = 0
	_last = now


## Pipelines (shader variants) the renderer has compiled so far, of every kind.
static func _pipelines() -> int:
	var n := 0
	for m in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
			Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += int(Performance.get_monitor(m))
	return n


func _release_all() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)


## Starts a chain in region [param id] by a fade, like a trip there.
func _start_in(id: String) -> void:
	_release_all()
	_hop = -1
	_player.collision_mask = 0
	GameClock.minutes = int(_env("PERF_HOUR", "11")) * 60
	await _world.go_to_region(id, _first_spawn(id))
	await _frames(120)


func _first_spawn(id: String) -> String:
	var r: Region = _world._get_region(id) if _world._regions.has(id) else null
	if r == null:
		return "arrival"
	for spawn_name in ["arrival", "south_entry", "door"]:
		if r.get_spawn(spawn_name):
			return spawn_name
	return ""


## Walks from region [param from] over the seam into [param to].
func _walk_hop(from: String, to: String, run: float, hold: float) -> void:
	var r: Region = _world.region
	if r.region_id != from:
		print("SKIP %s -> %s: in %s" % [from, to, r.region_id])
		return
	var exit: RegionExit = null
	for e: RegionExit in _world._seam_exits(r):
		if e.target_region == to:
			exit = e
			break
	if exit == null:
		print("SKIP %s -> %s: no seam" % [from, to])
		return
	hops.append("%s>%s" % [from, to])
	_hop = hops.size() - 1
	_phase = SETUP
	var bounds := r.get_bounds()
	var at := r.to_local(exit.global_position)
	var side := Seam._side_of(bounds, at, Seam.EXIT_SLACK)
	var start := at - Vector2(side) * run
	start = start.clamp(bounds.position + Vector2(48, 48), bounds.end - Vector2(48, 48))
	# keep the hop's walk straight across the edge
	if side.x != 0:
		start.y = clampf(at.y, bounds.position.y + 48, bounds.end.y - 48)
	else:
		start.x = clampf(at.x, bounds.position.x + 48, bounds.end.x - 48)
	_player.global_position = r.to_global(start)
	_world._arrived_at = Vector2.INF
	_world._settle_view()
	await _frames(45)
	_phase = WALK
	var action: String = {Vector2i.LEFT: "move_left", Vector2i.RIGHT: "move_right", Vector2i.UP: "move_up", Vector2i.DOWN: "move_down"}[side]
	Input.action_press(action)
	var started := Time.get_ticks_msec()
	while _world.region.region_id == from and Time.get_ticks_msec() - started < (run / 100.0 + 8.0) * 1000.0:
		await get_tree().process_frame
	_phase = CROSSED
	var past := Time.get_ticks_msec()
	while Time.get_ticks_msec() - past < hold * 1000.0:
		await get_tree().process_frame
	Input.action_release(action)
	_phase = SETUP
	if _world.region.region_id != to:
		print("MISS %s -> %s: ended in %s" % [from, to, _world.region.region_id])
	# let a cut's fade (if any) finish
	for i in 240:
		if not _world._busy:
			break
		await get_tree().process_frame


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _summary() -> void:
	var all: Array[float] = []
	for r in rows:
		if int(r[2]) != SETUP:
			all.append(r[0])
	all.sort()
	var median := all[all.size() / 2] if not all.is_empty() else 0.0
	print("\nSEAM WALK  %d frames walking, median %.1f ms, p99 %.1f ms, worst %.1f ms" % [all.size(), median,
			all[int(all.size() * 0.99)] if not all.is_empty() else 0.0, all[-1] if not all.is_empty() else 0.0])
	for h in hops.size():
		var worst := 0.0
		var worst_cross := 0.0
		var hitches := 0
		for r in rows:
			if int(r[1]) != h or int(r[2]) == SETUP:
				continue
			if int(r[2]) == WALK:
				worst = maxf(worst, r[0])
			else:
				worst_cross = maxf(worst_cross, r[0])
			if r[0] > maxf(median * 2.0, _slow_ms):
				hitches += 1
		print("HOP %-44s worst walking %6.1f  worst crossing %6.1f  hitches %d" % [hops[h], worst, worst_cross, hitches])


func _env(key: String, fallback: String) -> String:
	var v := OS.get_environment(key)
	return v if v != "" else fallback
