extends Node
## Walks the player about inside one area, back and forth over the lines where
## the areas around it are laid out and taken away again (World._update_extras),
## the way a player paces about Yosemite Village, and lists every slow frame
## with what the world was doing in it.
##
## Environment:
##   PACE_REGION   region id (default yosemite_village)
##   PACE_ROUTE    a name in ROUTES, or points "x,y x,y ..." in the region's
##                 pixels, walked one after another (along x first, then y).
##                 "~n" repeats the two points before it n times over
##   PACE_SLOW_MS  frames longer than this are listed (default 16.7)
##   PACE_CSV      optional path for the per-frame CSV
##   PACE_FPS      cap real time at this many frames a second (Engine.max_fps)
##   PACE_HOUR     clock hour (default 11)
##   PACE_LAPS     walk the route this many times (default 1)
## Run (the game's own work only, as fast as it goes):
##   godot --headless --fixed-fps 60 --path . res://tools/perf/pace_walk.tscn

const ROUTES := {
	# all round the Village: by its south, east and west edges, twice or more
	# over each line where a neighbour comes and goes
	"yosemite_village": "3184,1392 3184,1580 3184,1240 ~3 3300,1240 2780,1240 ~3 2352,1130 1904,1360 1904,1580 1904,1240 ~2 1328,1488 784,1168 640,1168 1040,1168 ~3 656,700 1040,1168 1328,1580 2448,1800 3184,1580 3184,1392",
}
const ACTIONS := ["move_left", "move_right", "move_up", "move_down"]

var world: Node
var player: Player
var rows: Array[Dictionary] = []
## The first row of the lap being walked.
var _lap_from := 0
var _walking := false
var _last := 0
var _start_usec := 0
var _physics_usec := 0
var _physics_from := 0
var _process_usec := 0
var _process_from := 0
var _laid := ""
var _layouts := 0
var _slow := 16.7


## Last each frame, to time everything between.
class _End extends Node:
	var walk: Node
	func _ready() -> void:
		process_priority = 1 << 30
		process_physics_priority = 1 << 30
	func _process(_delta: float) -> void:
		walk._process_usec = Time.get_ticks_usec() - walk._process_from
	func _physics_process(_delta: float) -> void:
		walk._physics_usec += Time.get_ticks_usec() - walk._physics_from


func _ready() -> void:
	process_priority = -(1 << 30)
	process_physics_priority = -(1 << 30)
	var end := _End.new()
	end.walk = self
	add_child(end)
	seed(7)
	_slow = float(_env("PACE_SLOW_MS", "16.7"))
	if _env("PACE_FPS", "") != "":
		Engine.max_fps = int(_env("PACE_FPS", "60"))
	SaveManager.save_path = "user://pace_walk_save.json"
	SaveManager.delete_save()
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	player = world.player
	Park.open_world = true
	for i in 5:
		await get_tree().process_frame
	var id := _env("PACE_REGION", "yosemite_village")
	GameClock.minutes = int(_env("PACE_HOUR", "11")) * 60
	player.collision_mask = 0
	await world.go_to_region(id, "arrival")
	var points := _points(_env("PACE_ROUTE", id))
	if points.is_empty():
		push_error("no route for %s" % id)
		get_tree().quit(1)
		return
	player.global_position = points[0]
	world._arrived_at = Vector2.INF
	world._settle_view()
	# the background loads and the first set-ups done, as after a while there
	var since := Time.get_ticks_msec()
	for i in 1200:
		await get_tree().process_frame
		if i > 120 and world._preloading == "" and world._preload_queue.is_empty() and world._setting_up.is_empty():
			break
	print("PACE %s: %d points, settled in %.1f s, %d nodes" % [id, points.size(), (Time.get_ticks_msec() - since) / 1000.0,
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	for lap in int(_env("PACE_LAPS", "1")):
		_walking = true
		_last = 0
		for at in points:
			await _walk_to(at)
		_walking = false
		_report("lap %d" % (lap + 1))
	_write_csv()
	get_tree().quit()


func _points(route: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	for part in String(ROUTES.get(route, route)).split(" ", false):
		if part.begins_with("~"):
			var pair := out.slice(out.size() - 2)
			for i in int(part.substr(1)) - 1:
				out.append_array(pair)
		elif "," in part:
			out.append(Vector2(float(part.get_slice(",", 0)), float(part.get_slice(",", 1))))
	return out


## Runs along x to [param at], then along y.
func _walk_to(at: Vector2) -> void:
	for axis in 2:
		var started: float = signf(at[axis] - player.position[axis])
		if absf(at[axis] - player.position[axis]) < 4.0:
			continue
		var action: String = [["move_left", "move_right"], ["move_up", "move_down"]][axis][1 if started > 0.0 else 0]
		Input.action_press(action)
		if InputMap.has_action("run"):
			Input.action_press("run")
		for i in 3000:
			await get_tree().process_frame
			if (at[axis] - player.position[axis]) * started <= 0.0:
				break
		Input.action_release(action)
	if InputMap.has_action("run"):
		Input.action_release("run")


func _physics_process(_delta: float) -> void:
	_physics_from = Time.get_ticks_usec()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	_process_from = now
	if world == null or player == null or not is_instance_valid(world) or world.region == null:
		return
	var ids: Array = world.laid_neighbors().map(func(r: Region) -> String: return r.region_id)
	ids.sort()
	var laid := ",".join(ids)
	if _walking and _last != 0:
		var row := {"frame": Engine.get_process_frames() - 1, "ms": (now - _last) / 1000.0, "process": _process_usec / 1000.0, "physics": _physics_usec / 1000.0,
				"x": player.position.x, "y": player.position.y, "laid": laid, "changed": laid != _laid, "layouts": world.backdrop.layouts - _layouts,
				"laying": not world.backdrop._job.is_empty(), "nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "region": world.region.region_id}
		rows.append(row)
		if row.ms > _slow:
			print("SLOW frame %d %5.1f ms (process %.1f, physics %.1f) at %d,%d%s%s  [%s] nodes %d" % [row.frame, row.ms, row.process, row.physics, row.x, row.y,
					"  AREAS CHANGED" if row.changed else "", "  WOODS LAID" if row.layouts else ("  laying woods" if row.laying else ""), laid, row.nodes])
	_laid = laid
	_layouts = world.backdrop.layouts
	_physics_usec = 0
	_last = now


func _report(what: String) -> void:
	var all: Array[float] = []
	var changes := 0
	var layouts := 0
	for r in rows.slice(_lap_from):
		all.append(r.ms)
		changes += 1 if r.changed else 0
		layouts += r.layouts
	all.sort()
	var over := func(ms: float) -> int: return all.filter(func(v: float) -> bool: return v > ms).size()
	var mean := 0.0
	for v in all:
		mean += v
	mean /= maxf(all.size(), 1.0)
	print("PACE %s: %d frames, mean %.2f, p50 %.2f, p95 %.2f, p99 %.2f, worst %.1f ms; over 8.3 ms %d, over 16.7 ms %d, over 33 ms %d; areas changed %d times, woods laid out %d times" % [
			what, all.size(), mean, all[all.size() / 2], all[int(all.size() * 0.95)], all[int(all.size() * 0.99)], all[-1],
			over.call(8.3), over.call(16.7), over.call(33.3), changes, layouts])
	_lap_from = rows.size()


func _write_csv() -> void:
	var path := _env("PACE_CSV", "")
	if path == "":
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_line("frame,ms,process,physics,x,y,changed,layouts,laying,nodes,region,laid")
	for r in rows:
		f.store_line("%d,%.3f,%.3f,%.3f,%d,%d,%d,%d,%d,%d,%s,%s" % [r.frame, r.ms, r.process, r.physics, r.x, r.y, int(r.changed), r.layouts, int(r.laying), r.nodes, r.region, String(r.laid).replace(",", "+")])


func _env(key: String, fallback: String) -> String:
	var v := OS.get_environment(key)
	return v if v != "" else fallback
