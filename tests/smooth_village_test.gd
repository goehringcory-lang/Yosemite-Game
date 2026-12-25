extends Node
## Walking about Yosemite Village must not stutter. The areas round it come and
## go as you pace, and people, shadows and trees all have work to do: this
## checks that it's spread out, and comes out as it would all at once.
##  - The woods past the maps' edges are laid out once for each set of areas,
##    a slice a frame, and brought back after that (SeamBackdrop), the same
##    woods as laid out afresh.
##  - Areas go in and out one a frame, never with another's set-up step.
##  - The work that can wait shares a few milliseconds a frame (SpareTime).
##  - Still shadows are painted again a slice a frame, the last ones showing
##    until then; at once when the clock jumps. A tree that turns with the
##    season keeps its place among them (SunShadows).
##  - Trees are looked over once a day, not every hour (SeasonalDressing).
##  - Ground tiles nobody sees, under a painted ground, are at rest (Region).
##  - One person sets off a frame (NPC), and music is read ahead (Sound).
##  - Where people can walk in an area, where its forage grows and which way
##    its water runs are worked out while it's only in sight, with its walls,
##    which are off until you can walk into it (World._warm_up).
## Run: godot --headless --path . res://tests/smooth_village_test.tscn
## Exit code is the number of failed checks.

## Between these, down the Village's west end, Leidig Meadow stays beside it
## while the areas to the south come into view and go again.
const NEAR := Vector2(620, 1700)
const AWAY := Vector2(620, 900)
const LAPS := 3
## Pixels a frame: a good deal quicker than anyone runs.
const STRIDE := 10.0

var failures := 0
var world: Node
var player: Player


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://smooth_village_test_save.json"
	SaveManager.delete_save()
	await _check_share()
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	player = world.player
	Park.open_world = true
	await _frames(5)
	GameClock.minutes = 11 * 60
	await world.go_to_region("yosemite_village", "arrival")
	await _frames(5)
	_check_ground()
	await _check_people()
	await _check_pace()
	await _check_ahead()
	GameClock.paused = true
	await _check_shadows()
	await _check_turning()
	_check_music()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## The slices of one frame add up to no more than SpareTime.A_FRAME (but for
## the little each gets whatever is left), and there are next to none in one
## that has heavy work in it.
func _check_share() -> void:
	await _frames(2)
	check(_is_slice(2500) and _is_slice(SpareTime.A_FRAME - 2500), "the first two slices of a frame have all its spare time")
	check(_is_slice(SpareTime.LEAST) and _is_slice(SpareTime.LEAST), "and the rest a little each, so they get on")
	await _frames(1)
	check(_is_slice(SpareTime.LEAST, true), "what can wait longest has what those left the frame before: next to nothing")
	await _frames(2)
	check(_is_slice(2500, true), "and all it wants when they have stopped")
	await _frames(1)
	SpareTime.none(1)
	check(SpareTime.busy() and _is_slice(SpareTime.LEAST), "a frame with heavy work in it has none to spare")
	await _frames(1)
	check(SpareTime.busy(), "nor has the next")
	await _frames(1)
	check(not SpareTime.busy(), "and the one after has")
	SpareTime.unlimited = true
	var soonest := mini(SpareTime.until(2500), SpareTime.until(2500, true))
	check(soonest - Time.get_ticks_usec() > 3600 * 1000000, "for pictures that must match on every computer, each job has all day")
	SpareTime.unlimited = false


## Is the slice handed out now to one that wants 2500 usec [param usec] long?
## (It counts from some moment while it's asked for.)
func _is_slice(usec: int, after := false) -> bool:
	var asked := Time.get_ticks_usec()
	var from := SpareTime.until(2500, after) - usec
	return from >= asked and from <= Time.get_ticks_usec()


## Goes to [param to] (region pixels) in a straight line, whatever is in the way.
## [param each] is called after every frame.
func _go(to: Vector2, each := Callable()) -> void:
	var at: Vector2 = world.region.to_local(player.global_position)
	while at != to:
		at = at.move_toward(to, STRIDE)
		player.global_position = world.region.to_global(at)
		await get_tree().process_frame
		if each.is_valid():
			each.call()


func _check_pace() -> void:
	player.collision_mask = 0
	player.can_act = false
	player.global_position = world.region.to_global(NEAR)
	world._settle_view()
	# (the areas there are read and set up the first time by)
	await _until(func() -> bool: return world._setting_up.is_empty() and world.laid_neighbors().size() == 3, 6000)
	await _go(AWAY)
	await _frames(60)
	var woods: SeamBackdrop = world.backdrop
	woods._kept.clear()
	var seen := {"laid": world.laid_neighbors(), "most": 0, "moves": 0, "with_step": 0, "layouts": woods.layouts, "at_once": 0, "slices": 0, "most_slices": 0}
	var look := func() -> void:
		var now: Array = world.laid_neighbors()
		var moved: int = now.filter(func(r: Region) -> bool: return not r in seen.laid).size() + seen.laid.filter(func(r: Region) -> bool: return not r in now).size()
		seen.laid = now
		seen.most = maxi(seen.most, moved)
		seen.moves += moved
		if moved > 0 and world._stepped_frame == world._areas_frame:
			seen.with_step += 1
		if woods.layouts != seen.layouts:
			seen.layouts = woods.layouts
			seen.slices = 0
			seen.at_once += 1 if woods._job.is_empty() else 0
		seen.slices += 0 if woods._job.is_empty() else 1
		seen.most_slices = maxi(seen.most_slices, seen.slices)
	var laps := []
	for lap in LAPS:
		var before := woods.layouts
		for to: Vector2 in [NEAR, AWAY]:
			await _go(to, look)
			for i in 40:
				await get_tree().process_frame
				look.call()
		laps.append(woods.layouts - before)
	check(seen.moves >= LAPS * 2, "areas come and go as you pace the Village's west end (%d times)" % seen.moves)
	check(seen.most == 1, "one a frame at most (%d)" % seen.most)
	check(seen.with_step == 0, "and none in a frame with a set-up step in it")
	check(laps[0] > 0 and seen.at_once == 0 and seen.most_slices >= 3, "new woods past the edges are laid out a slice a frame (%d frames)" % seen.most_slices)
	check(laps[1] == 0 and laps[2] == 0, "and pacing on lays none out again (%s a lap)" % [laps])
	check(woods._kept.size() >= 1 and woods._kept.size() <= SeamBackdrop.KEPT, "the last sets are kept (%d)" % woods._kept.size())
	# those brought back are the woods these maps have (those that weren't done
	# when the next area came are gone on with where they were)
	var fresh := SeamBackdrop.new()
	add_child(fresh)
	var same := 0
	var sets: Array = [woods._asked] + woods._kept.map(func(one: Dictionary) -> Array: return one._asked)
	var before := woods.layouts
	for a: Array in sets:
		for one: SeamBackdrop in [woods, fresh]:
			one.cover(a[0], a[1], a[2], a[3], false, a[4], a[5], a[6], a[7])
		var parts := ["_under", "_fringe", "_on_bands", "_bands", "_rims", "_shade_rects", "_area"]
		same += 1 if parts.all(func(part: String) -> bool: return fresh.get(part) == woods.get(part)) else 0
	check(same == sets.size() and woods.layouts == before, "and they're the same as laid out afresh, tree for tree (%d of %d sets)" % [same, sets.size()])
	fresh.queue_free()


## The areas in sight past the seam's, whose walls are off.
func _check_ahead() -> void:
	await _go(NEAR)
	await _until(func() -> bool: return world._extras.size() >= 2, 1000)
	for r: Region in world._extras.values():
		var walls: TileMapLayer = r.get_node("Blocker") if r.has_node("Blocker") else r.get_node("Map/Blocker")
		var forage: ForageSpawner = r.entities.get_children().filter(func(child: Node) -> bool: return child is ForageSpawner).front()
		await _until(func() -> bool: return r.has_meta("walk_grid") and (forage == null or not forage._habitats.is_empty()), 2000)
		check(not walls.collision_enabled and r.has_meta("flow_map"), "%s, only in sight, has what it needs worked out" % r.region_id)
		var ground := r.get_bounds()
		var grid := WalkGrid.of(r)
		var open := 0
		var tiles := 0
		for tile in walls.get_used_cells():
			var middle := walls.map_to_local(tile)
			if ground.has_point(middle):
				tiles += 1
				open += 1 if grid.is_open(r.to_global(middle)) else 0
		check(tiles > 20 and open == 0, "its people know its walls are there (%d of %d open)" % [open, tiles])
		if forage:
			var grows := 0
			var walled := 0
			for cells: Array in forage._habitats.values():
				grows += cells.size()
				walled += cells.filter(func(cell: Vector2i) -> bool: return walls.get_cell_source_id(cell) != -1).size()
			# and as it is with the walls up, for ground they close off
			world._set_solid(r, true)
			for i in 3:
				await get_tree().physics_frame
			var with_walls := ForageSpawner.HabitatScan.new(forage)
			with_walls.step(-1)
			world._set_solid(r, false)
			check(grows > 100 and walled == 0 and forage._habitats == with_walls.result, "and its forage grows where you can get to it (%d spots)" % grows)
	await _go(AWAY)


func _until(done: Callable, most: int) -> void:
	for i in most:
		if done.call():
			return
		await get_tree().process_frame
	check(false, "waited %d frames" % most)


func _check_ground() -> void:
	var ground: TileMapLayer = world.region.get_ground()
	check(not ground.visible and not ground.enabled, "the Village's ground tiles, never seen under its painting, are at rest")
	check(ground.get_used_cells().size() > 1000, "but there to be asked what the ground is (%d)" % ground.get_used_cells().size())
	var walls: TileMapLayer = world.region.get_node("Blocker") if world.region.has_node("Blocker") else world.region.get_node("Map/Blocker")
	check(walls.enabled and walls.collision_enabled, "and its walls stand")
	# the homestead's ground has tiles that stop you: they still do
	var homestead: Region = world._get_region("lamon_homestead")
	check(homestead.get_ground().enabled, "a hidden ground with walls in it stays on")


func _check_people() -> void:
	var village: Region = world.region
	var people: Array = village.find_children("*", "NPC", true, false)
	var someone: NPC = people[0]
	var other: NPC = people[1]
	await _until(func() -> bool: return not WalkGrid.warming(village), 2000)
	check(village.has_meta("walk_grid"), "you've arrived, and it's worked out where people can walk")
	# as when that has just begun
	village.remove_meta("walk_grid")
	WalkGrid.warm(village)
	NPC._set_off_frame = -1
	check(WalkGrid.warming(village) and not someone._may_set_off(), "a slice a frame, and nobody sets off till it is")
	await _until(func() -> bool: return not WalkGrid.warming(village), 2000)
	NPC._set_off_frame = -1
	check(someone._may_set_off() and not other._may_set_off(), "then one person sets off a frame, and the next waits")


func _check_shadows() -> void:
	player.global_position = world.region.to_global(Vector2(1800, 1200))
	world._settle_view()
	await _frames(150)
	var shadows := world.region.get_node("SunShadows") as SunShadows
	await _until(func() -> bool: return shadows._bake_job.is_empty() and shadows._scan_job.is_empty() and not shadows._dirty, 2000)
	check(shadows._still.size() > 300, "most of what casts a shadow stands still (%d, and %d move)" % [shadows._still.size(), shadows._movers.size()])
	# one of them changes: the last ones show until they're painted again
	var shown := shadows._cast_item
	shadows._changed()
	SpareTime.none(3)
	await _frames(2)
	check(shadows._cast_item == shown and not shadows._bake_job.is_empty(), "painted again a slice a frame, the last ones showing meanwhile")
	await _until(func() -> bool: return shadows._bake_job.is_empty(), 1000)
	check(shadows._cast_item != shown and shown.is_valid(), "till they take their place")
	# something that came to rest is gone before they're painted with it
	var gone := Sprite2D.new()
	shadows._resting.append(gone)
	shadows._changed()
	SpareTime.none(3)
	await _frames(2)
	gone.free()
	await _until(func() -> bool: return shadows._bake_job.is_empty(), 1000)
	check(shadows._resting.is_empty(), "with what has come to rest, or is gone by then")
	# the clock put on: what shows would be wrong
	shown = shadows._cast_item
	GameClock.minutes = 16 * 60
	SpareTime.none(3)
	await _frames(2)
	check(shadows._cast_item != shown and shadows._painted_lean.distance_to(shadows._lean) < SunShadows.LEAN_JUMP, "but at once when the clock jumps")
	GameClock.minutes = 11 * 60
	await _frames(2)


## The trees turn with the season (their pictures change), and the hours go by.
func _check_turning() -> void:
	var shadows := world.region.get_node("SunShadows") as SunShadows
	var dressing: Node = null
	for child in world.region.get_children():
		if child.get_script() == preload("res://scripts/world/seasonal_dressing.gd"):
			dressing = child
	check(dressing != null, "the Village dresses for the seasons")
	var moving := shadows._movers.size()
	var before: Array = dressing._sprites.map(func(s: Sprite2D) -> Texture2D: return s.texture)
	var was_season: int = GameClock.season
	GameClock.season = GameClock.Season.FALL
	await _frames(3)
	var now: Array = dressing._sprites.map(func(s: Sprite2D) -> Texture2D: return s.texture)
	var turned := 0
	for i in now.size():
		turned += 1 if now[i] != before[i] else 0
	check(turned > 30, "in the fall trees turn (%d)" % turned)
	shadows._entities_dirty = true
	shadows._scan_in = 0.0
	await _frames(5)
	await _until(func() -> bool: return shadows._scan_job.is_empty(), 2000)
	check(shadows._movers.size() <= moving + 20, "and still cast the shadow of a thing that stands still (%d move, %d did)" % [shadows._movers.size(), moving])
	# an hour on, nobody goes through them: a picture swapped for another stays
	var one: Sprite2D = dressing._sprites[0]
	var own := one.texture
	var odd := PlaceholderTexture2D.new()
	one.texture = odd
	GameClock.minutes += 60
	await _frames(3)
	check(one.texture == odd, "they're not gone through again every hour")
	GameClock.day += 1
	await _frames(3)
	check(one.texture == own, "but they are every day")
	GameClock.day -= 1
	GameClock.season = was_season
	await _frames(3)


func _check_music() -> void:
	var id := "music_night"
	Sound._streams.erase(id)
	Sound._read_ahead(id)
	check(Sound._reading.has(id), "the next piece of music is read in the background")
	check(Sound._stream(id) != null and not Sound._reading.has(id), "and there when it's wanted")
