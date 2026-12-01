extends Node
## Walks the player over a few seams between areas as a player would (the
## walk keys held from well back, at a 60 Hz screen's pace) and checks the
## view glides over without a jump: no frame where it moves much more than
## the frames around it, the next area laid out before the view reaches the
## edge (not popping in on screen, the player not held at the edge), and no
## camera limit letting go of or pushing the view. The walks are chosen for
## the ways crossings used to jump:
## - Yosemite Village west to Leidig Meadow: a big hub whose next area
##   loaded last, behind its doors and the hubs down the road.
## - Ahwahnee trail south to the homestead: the view held against the
##   map's side, where the lag carried over the crossing was mismeasured.
## - El Capitan Meadow over El Capitan Bridge to Bridalveil Fall: two
##   atlas maps stacked north and south, the river between them.
## - May Lake's road onto Tenaya Lake: the next map reaches further along
##   the edge, and opening the camera's limits slid the view sideways.
## - Tuolumne Meadows to Lyell Canyon: laid out with the view against the
##   map's edge, so the limit opened under it.
## - Tuolumne Meadows' east edge, two trails 480 px apart: Lyell Canyon
##   (laid across the whole edge) kept the Rafferty trail's way to
##   Vogelsang from being laid, the player stood at its exit, and when the
##   areas swapped they popped across the screen. Both ways, one seam taking
##   over from the other fading, not popping.
## - Crows Camp to Tenaya Canyon: the camera's limit opened with the aim
##   just short of it, so the view caught up in a burst.
## - The Ahwahnee to Stoneman Bridge: a walled start, walked round it.
## The whole park: tools/perf/crossing_probe.tscn (CROSS_SHARD=i/n to split).
## Run: godot --headless --path . res://tests/crossing_test.tscn
## Exit code is the number of failed checks.

const Probe := preload("res://tools/perf/crossing_probe.gd")
const WorldScript := preload("res://scripts/world/world.gd")

const WALKS := [
	["yosemite_village", "NorthsideWest"],
	["lamon_homestead", "ToCurryVillage"],
	["may_lake", "MayLakeRoad"],
	["el_capitan_meadow", "ToElCapBridge"],
	["tuolumne_meadows", "LyellCanyonTrail"],
	["tuolumne_meadows", "RaffertyCreekTrail"],
	["vogelsang", "ToTuolumne"],
	["crows_camp", "ToTenayaCanyon"],
	["the_ahwahnee", "ToStonemanBridge"],
]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://crossing_test_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	Park.open_world = true
	get_window().size = Vector2i(960, 540)
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	var probe: Node = Probe.new()
	probe.standalone = false
	# CI runners are shared and uneven: a frame or two runs long, and the
	# view catching up after a limit opens moves 5-8 px for a frame (seen
	# under load: tuolumne_meadows/LyellCanyonTrail, yosemite_village/
	# NorthsideWest). The jumps these walks guard against were 26-102 px.
	probe.kick_limit = 8.0
	probe.step_slack = 4.0
	add_child(probe)
	probe.attach(world)
	for i in 10:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = 1
	Engine.max_fps = 60
	_check_sticky_seam()
	await _check_preload_order(world)
	for pair in WALKS:
		var ways: Array = probe.ways_out([pair[0]], [pair[1]])
		check(ways.size() == 1, "%s has its way %s" % pair)
		if ways.is_empty():
			continue
		GameClock.minutes = 11 * 60
		var got: Dictionary = await probe.walk(world, ways[0])
		check(got.kind == "seam", "%s/%s walks over a seam into %s (%s)" % [pair[0], pair[1], ways[0].to, got.kind])
		check(got.problems.is_empty(), "%s/%s crosses without a jump (kick %.1f px%s)" % [pair[0], pair[1], got.get("kick", 0.0),
			"; " + "; ".join(got.problems) if not got.problems.is_empty() else ""])
	SaveManager.delete_save()
	get_tree().quit(failures)


## Arriving in a big hub, the areas over its edges load first, ahead of
## its doors and the hubs down the road.
func _check_preload_order(world: Node) -> void:
	await world.go_to_region("yosemite_village", "arrival")
	var targets: Array = world.region.get_meta("exit_targets", [])
	var seams: Array = world._seam_exits(world.region).map(func(e: RegionExit) -> String: return e.target_region)
	var first: Array = targets.slice(0, seams.size())
	check(not seams.is_empty() and first.all(func(id: String) -> bool: return id in seams),
		"Yosemite Village loads the areas over its edges first (%s)" % ", ".join(first))


## The seam laid out now is held against others, but never so well that
## one the player is standing at can't take over from it.
func _check_sticky_seam() -> void:
	check(WorldScript._sticky_gap(142.0) > 8.0, "a seam 142 px off still has others beat it (%.0f)" % WorldScript._sticky_gap(142.0))
	check(WorldScript._sticky_gap(5.0) <= 5.0, "a seam the player is at is not held nearer than it is (%.0f)" % WorldScript._sticky_gap(5.0))
	check(WorldScript._sticky_gap(400.0) == 240.0, "SEAM_SWAP is taken off a far seam (%.0f)" % WorldScript._sticky_gap(400.0))
	check(WorldScript._sticky_gap(WorldScript.SEAM_FAR) == INF, "a seam past SEAM_FAR is let go")
