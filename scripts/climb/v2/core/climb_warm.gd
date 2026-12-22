class_name ClimbWarm
extends RefCounted
## Gets the climbing screen ready while you walk about near a route, so the
## game doesn't stop for a moment when you start up it. The first climb after
## starting the game had to load the climbing systems (their scripts and
## sounds, about a sixth of a second), and every climb had to look over each
## pitch of its route for what your partner should lend (PartnerRack.widths,
## up to as long again on the Nose). Both now happen on a worker thread when
## a ClimbStart comes into the park. Climb before it's done and the climb just
## waits for the rest, as it always did.

const SCREEN := "res://scenes/climb/climb_screen_v2.tscn"

## Tests and headless runs leave it off (nothing shows, so nothing hitches).
static var on := DisplayServer.get_name() != "headless"
## What was loaded, kept so it stays loaded.
static var _kept: Array[Resource] = []
static var _tasks: Array[int] = []
static var _done := {}


## Gets ready for a climb of [param route].
static func warm(route: RouteData) -> void:
	if not on or route == null or _done.has(route.id):
		return
	_done[route.id] = true
	# A task nobody has waited for crashes the game as it closes.
	var root := (Engine.get_main_loop() as SceneTree).root
	if not root.tree_exiting.is_connected(_close):
		root.tree_exiting.connect(_close)
	var first := _kept.is_empty() and _tasks.is_empty()
	_tasks = _tasks.filter(func(id: int) -> bool:
		if not WorkerThreadPool.is_task_completed(id):
			return true
		WorkerThreadPool.wait_for_task_completion(id)
		return false)
	var paths: Array[String] = []
	if first:
		paths.append(SCREEN)
		for name: StringName in ClimbSystems.SYSTEMS.keys() + ClimbSystems.VIEWS.keys():
			paths.append(ClimbSystems.path_for(name))
	_tasks.append(WorkerThreadPool.add_task(func() -> void:
		var loaded: Array[Resource] = []
		for path in paths:
			loaded.append(load(path))
		if not loaded.is_empty():
			_kept = loaded
		PartnerRack.widths(route), false, "getting a climb ready"))


## The game is closing: waits for the tasks and lets go of what they loaded.
static func _close() -> void:
	finish()
	_kept.clear()


## Waits for whatever is under way (tests, and the game closing).
static func finish() -> void:
	for id in _tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	_tasks.clear()
