extends Node
## Walks the player into the world from many spots, in eight directions, and
## counts where walking feels sticky: ticks spent pressed against something
## that a few pixels to one side would have let you past (a corner snag),
## ticks stuck outright, and how often your facing flips while you hold one
## way. Prints one line per region and a total, so two versions of the
## movement code can be compared.
## Environment:
##   MOVE_REGIONS  comma-separated region ids (default: a mix of Valley,
##                 village, high country and indoor areas)
##   MOVE_SPOTS    start spots per region (default 40)
##   MOVE_TICKS    physics ticks to hold each direction (default 50)
##   MOVE_RUN      1 to hold run as well
##   MOVE_SEED     random seed (default 7), so runs pick the same spots
##   MOVE_LOG      1 to print each snag (region, start, way, where)
## Run: godot --headless --path . res://tools/perf/move_probe.tscn

const DEFAULT_REGIONS := "upper_pines,curry_village,yosemite_village,the_ahwahnee,ahwahnee_lobby,tuolumne_meadows,happy_isles,glacier_point,crane_flat,may_lake"
const DIRS := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP,
		Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
## How far to one side a blocked step may be slid and still count as a snag:
## the corner was this close to letting you by.
const SNAG_SIDE := 10.0

var _world: Node
var _player: Player


func _env(key: String, fallback: String) -> String:
	var v := OS.get_environment(key)
	return v if v != "" else fallback


func _ready() -> void:
	seed(int(_env("MOVE_SEED", "7")))
	SaveManager.save_path = "user://move_probe_save.json"
	SaveManager.delete_save()
	_world = load("res://scenes/world/world.tscn").instantiate()
	add_child(_world)
	await get_tree().process_frame
	await get_tree().process_frame
	_player = _world.player
	var spots := int(_env("MOVE_SPOTS", "40"))
	var ticks := int(_env("MOVE_TICKS", "50"))
	var run := _env("MOVE_RUN", "0") == "1"
	var totals := {"snag": 0, "stuck": 0, "flips": 0, "ticks": 0, "dist": 0.0}
	for id in _env("MOVE_REGIONS", DEFAULT_REGIONS).split(",", false):
		if not ResourceLoader.exists(_world.region_scene_path(id)):
			print("MOVE skip ", id)
			continue
		var r := await _probe_region(id, spots, ticks, run)
		for k in totals:
			totals[k] += r[k]
		print("MOVE %-22s snag %5d  stuck %5d  flips %4d  ticks %6d  px/tick %.2f" % [id, r.snag, r.stuck, r.flips, r.ticks, r.dist / maxf(r.ticks, 1.0)])
	print("MOVE %-22s snag %5d  stuck %5d  flips %4d  ticks %6d  px/tick %.2f" % ["TOTAL", totals.snag, totals.stuck, totals.flips, totals.ticks, totals.dist / maxf(totals.ticks, 1.0)])
	get_tree().quit()


func _probe_region(id: String, spots: int, ticks: int, run: bool) -> Dictionary:
	var out := {"snag": 0, "stuck": 0, "flips": 0, "ticks": 0, "dist": 0.0}
	await _world.go_to_region(id, "arrival")
	for i in 10:
		await get_tree().physics_frame
	var bounds: Rect2 = _world.region.get_bounds()
	var tried := 0
	var done := 0
	while done < spots and tried < spots * 40:
		tried += 1
		var at := Vector2(randf_range(bounds.position.x + 48, bounds.end.x - 48), randf_range(bounds.position.y + 48, bounds.end.y - 48))
		if not _free_at(at):
			continue
		done += 1
		for dir: Vector2 in DIRS:
			var region_before: Node = _world.region
			_player.global_position = at
			_player.velocity = Vector2.ZERO
			await get_tree().physics_frame
			_press(dir, run)
			var last_facing: Vector2i = _player.facing
			var settled := false
			for t in ticks:
				var before := _player.global_position
				await get_tree().physics_frame
				if _world.region != region_before:
					break
				var moved := _player.global_position - before
				out.ticks += 1
				out.dist += moved.length()
				# past the first few ticks (getting going), how far along the
				# held way you got this tick
				if t < 8:
					continue
				var want := _player.SPEED / 60.0 * (1.75 if run else 1.0)
				var along := moved.dot(dir.normalized())
				if along < want * 0.25:
					out.stuck += 1
					if _snag(dir):
						out.snag += 1
						if _env("MOVE_LOG", "") == "1":
							print("MOVE snag %s start %s way %s at %s" % [id, at, dir, _player.global_position])
				if settled and _player.facing != last_facing:
					out.flips += 1
				settled = true
				last_facing = _player.facing
			_release()
			if _world.region != region_before:
				await _world.go_to_region(id, "arrival")
				for k in 5:
					await get_tree().physics_frame
	return out


func _press(dir: Vector2, run: bool) -> void:
	if dir.x > 0.0: Input.action_press("move_right")
	if dir.x < 0.0: Input.action_press("move_left")
	if dir.y > 0.0: Input.action_press("move_down")
	if dir.y < 0.0: Input.action_press("move_up")
	if run: Input.action_press("run")


func _release() -> void:
	for a in ["move_right", "move_left", "move_down", "move_up", "run"]:
		Input.action_release(a)


## Whether the player could stand here (nothing solid under their feet).
func _free_at(at: Vector2) -> bool:
	var xf := Transform2D(0.0, at)
	return not _player.test_move(xf, Vector2.ZERO) and not _player.test_move(xf, Vector2(0, 2))


## Whether a step the held way is blocked here but would be free with the
## player a few pixels to one side: the corner almost let you by.
func _snag(dir: Vector2) -> bool:
	var step := dir.normalized() * 3.0
	var here := _player.global_transform
	if not _player.test_move(here, step):
		return false
	var side := Vector2(-dir.y, dir.x).normalized()
	if dir.x != 0.0 and dir.y != 0.0:
		return false # a diagonal already slides
	for s in [-1.0, 1.0]:
		var off := 2.0
		while off <= SNAG_SIDE:
			var xf := here.translated(side * s * off)
			if not _player.test_move(here, side * s * off) and not _player.test_move(xf, step * 4.0):
				return true
			off += 2.0
	return false
