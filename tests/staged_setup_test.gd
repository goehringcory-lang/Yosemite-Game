extends Node
## Checks that an area is set up for its first visit a piece a frame while
## you walk (World._set_up_step, SET_UP_PIECES), not in one long frame: it
## waits in World's staging viewport meanwhile, where the player can't bump
## into it, it isn't drawn and nothing in it moves; things that look about
## the whole tree for people or signs leave it out (Region.staged), and
## nothing in it is saved before its saved state is given back (it would
## save over that). Then that it comes out set up as it always was, and
## that the forage and walk maps of an area laid beside you are worked out
## ahead of time (ForageSpawner.warm, WalkGrid.warm), the same as at once, and
## that its forage waits for the next visit if you leave before it's up.
## Run: godot --headless --path . res://tests/staged_setup_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://staged_setup_test_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	await _check_pieces(world)
	await _check_warm(world)
	SaveManager.delete_save()
	get_tree().quit(failures)


func _check_pieces(world: Node) -> void:
	var id := "glen_aulin"
	check(not world._regions.has(id) and not world._setting_up.has(id), "%s isn't set up yet" % id)
	# step 0: made, not in the tree
	world._set_up_step(id, false)
	var made: Region = world._setting_up.get(id)
	check(made != null and not made.is_inside_tree(), "the first step makes it, out of the tree")
	# step 1, a piece a call: in the staging viewport
	world._set_up_step(id, false)
	check(made.is_inside_tree() and Region.staged(made), "the next piece puts it in the staging viewport")
	check(not Region.staged(world.player), "the player isn't staged")
	check(made.get_world_2d() != world.get_world_2d(), "a staged area has physics of its own (the player can't bump into it)")
	check(made.global_position == Vector2.ZERO, "it sits at the origin, as an area being set up always did")
	check(made.get_node_or_null("Entities/Flora") == null, "its own dressing comes later, a piece at a time")
	check(not made.can_process(), "nothing in it moves while it waits")
	# saving now leaves out what's in it (it has no saved state yet)
	var persist: Array[Node] = SaveManager._persist_nodes()
	check(not persist.any(func(n: Node) -> bool: return made.is_ancestor_of(n)), "nothing in it is saved before its saved state is given back")
	var calls := 2
	while not world._regions.has(id) and calls < 200:
		if made.is_inside_tree():
			for node in get_tree().get_nodes_in_group("talkers"):
				if made.is_ancestor_of(node) and not Region.staged(node):
					check(false, "a person in the staged area counts as staged (%s)" % node.name)
					break
		world._set_up_step(id, false)
		calls += 1
	check(world._regions.has(id), "set up after %d calls" % calls)
	check(calls >= 2 + world.SET_UP_PIECES.size(), "a piece a call, not all at once (%d pieces)" % world.SET_UP_PIECES.size())
	check(not made.is_inside_tree() and made.get_parent() == null, "it leaves the staging viewport when done")
	check(not made.has_meta("dress_later") and not made.has_meta("restored"), "no set-up marks left on it")
	check(made.get_node_or_null("SunShadows") != null, "it has its shadows")
	check(made.has_meta("story_attached"), "it has its story")
	var seasons := 0
	for child in made.get_children():
		if child.get_script() == Region.SeasonalDressing:
			seasons += 1
	check(seasons == 1, "it has its seasons, once (%d)" % seasons)
	# the same area set up all at once (behind a fade) matches
	var whole: Region = load(world.region_scene_path(id)).instantiate()
	add_child(whole)
	StoryContent.attach(whole)
	var counted := func(r: Node, kind: String) -> int: return r.find_children("*", kind, true, false).size()
	check(counted.call(made, "Sprite2D") >= counted.call(whole, "Sprite2D"), "as many pictures as set up at once (%d, %d)" % [counted.call(made, "Sprite2D"), counted.call(whole, "Sprite2D")])
	whole.free()


func _check_warm(world: Node) -> void:
	await world.go_to_region("tuolumne_meadows", "arrival")
	var r: Region = world._get_region("glen_aulin")
	if r.get_parent() == null:
		world.add_child(r)
	r.position = Vector2(4000, 0)
	var spawner: ForageSpawner = null
	for child in r.entities.get_children():
		if child is ForageSpawner:
			spawner = child
	check(spawner != null, "glen_aulin has a forage spawner")
	if spawner == null:
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	spawner._habitats = {}
	var at_once: Dictionary = spawner._find_habitats().duplicate(true)
	spawner._habitats = {}
	spawner.warm(500)
	var frames := 0
	while spawner._habitats.is_empty() and frames < 600:
		await get_tree().process_frame
		frames += 1
	check(frames > 1, "the forage map is worked out over frames (%d)" % frames)
	check(spawner._habitats == at_once, "the same forage map as worked out at once")
	r.remove_meta("walk_grid")
	var grid_now := WalkGrid.of(r)
	r.remove_meta("walk_grid")
	WalkGrid.warm(r, 500)
	frames = 0
	while not r.has_meta("walk_grid") and frames < 600:
		await get_tree().process_frame
		frames += 1
	check(frames > 1, "the walk map is worked out over frames (%d)" % frames)
	var grid: WalkGrid = r.get_meta("walk_grid")
	var same := true
	var size: Vector2i = grid_now._astar.region.size
	for y in size.y:
		for x in size.x:
			if grid._astar.is_point_solid(Vector2i(x, y)) != grid_now._astar.is_point_solid(Vector2i(x, y)):
				same = false
	check(same, "the same walk map as built at once")
	# Walked into, an area's forage is up a few frames on. Left again before
	# that, it waits for the next visit.
	spawner.spawned_day = -1
	var gave_up := [false]
	var walk_in := func() -> void:
		await spawner.refresh(true)
		gave_up[0] = true
	walk_in.call()
	await get_tree().physics_frame
	world.remove_child(r)
	for i in ForageSpawner.WALKED_IN + 1:
		await get_tree().physics_frame
	check(gave_up[0] and spawner.spawned_day == -1, "left again before its forage is up, an area gives it up")
	world.add_child(r)
	await spawner.refresh(true)
	check(spawner.spawned_day != -1 and spawner.get_child_count() > 0, "and has it on the next visit (%d)" % spawner.get_child_count())
	world.remove_child(r)
