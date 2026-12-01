extends Node
## Frozen lakes: thin ice stops a cast but not a step, solid ice is a floor
## (the shore's Blocker lifts, comes back at the thaw), and out on it with a
## rod you can chop a hole and fish it.
## Run: godot --headless --path . res://tests/lake_ice_test.tscn
## Exit code is the number of failed checks. Uses its own save file.

const LAKE := "may_lake"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.save_path = "user://lake_ice_test_save.json"
	SaveManager.delete_save()
	var world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	GameClock.paused = true
	Gear.start_new_game()
	Gear.add(Fishing.ROD)
	GameClock.year = 2
	# summer: open water
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 10
	world._enter_region(LAKE, "")
	var region: Region = world.region
	var blocker: TileMapLayer = region.get_node("Blocker")
	var closed := blocker.get_used_cells().size()
	var shore := LakeIce._shore(region, blocker, region.get_ground())
	check(shore.size() > 20, "May Lake has a shore of Blocker tiles over its water (%d)" % shore.size())
	check(LakeIce.cover(region) == 0.0 and not LakeIce.solid(region), "no ice in summer")
	# deep winter: solid
	GameClock.season = GameClock.Season.WINTER
	GameClock.day = 14
	check(LakeIce.solid(region), "May Lake is solid in deep winter")
	world.get_node_or_null("LakeIce").refresh()
	check(blocker.get_used_cells().size() == closed - shore.size(), "solid ice lifts the shore tiles")
	for cell in shore:
		if blocker.get_cell_source_id(cell) != -1:
			check(false, "a shore tile is still a wall")
			break
	# walking: a body can cross where the wall was
	var cell: Vector2i = shore[shore.size() / 2]
	var at := blocker.to_global(blocker.map_to_local(cell))
	check(not _blocked(world, at), "you can stand where the shore was")
	# fishing on it
	var player: Player = world.player
	player.global_position = at
	check(LakeIce.is_lake(region.get_ground(), at), "that spot is lake")
	check(Fishing.mode(player) == Fishing.MODE_ICE, "on solid ice with a rod, you can chop a hole")
	player.fishing.get_prompt()
	var hole := IceHole.new()
	region.add_child(hole)
	hole.global_position = at
	check(IceHole.near(get_tree(), at) == hole, "a hole you cut is found again")
	check(player.fishing.get_prompt() == "Fish the ice hole", "and the prompt says to fish it (%s)" % player.fishing.get_prompt())
	var rod := Fishing.new()
	add_child(rod)
	var caught := rod.pick("tuolumne_meadows", GameClock.season, {}, Fishing.ICE)
	check(caught.get("id", "") == "brook_trout" and int(caught.get("length", 0)) > 0, "brook trout winter under the ice")
	check(rod.pick("tuolumne_meadows", GameClock.season, {}).is_empty(), "and open water in winter has nothing to cast for")
	check(rod.pick("yosemite_valley", GameClock.season, {}, Fishing.ICE).is_empty(), "no fish under ice in the Valley")
	var game := FishingMinigame.new()
	add_child(game)
	game.set_process(false)
	game.start_ice(caught)
	check(game.ice and game.phase == FishingMinigame.Phase.WAIT and game.back_cast == "", "a line down a hole skips the cast and waits")
	var waited := 0.0
	while game.phase == FishingMinigame.Phase.WAIT and waited < 30.0:
		game.step(0.1, false)
		waited += 0.1
	check(game.phase == FishingMinigame.Phase.REEL or game.outcome == "no_rise", "then a fish takes it, or none does")
	game.free()
	rod.free()
	# a hole freezes over with the thaw
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 10
	player.global_position = at
	world.get_node("LakeIce").refresh()
	check(blocker.get_used_cells().size() == closed - shore.size(), "standing on the ice, the thaw waits")
	player.global_position = at + Vector2(4000, 4000)
	world.get_node("LakeIce").refresh()
	check(blocker.get_used_cells().size() == closed, "once you're off it, the shore is a wall again")
	check(not is_instance_valid(hole) or hole.is_queued_for_deletion(), "and the hole is gone")
	# thin ice
	GameClock.season = 2
	GameClock.day = 24
	var thin := LakeIce.cover(region)
	check(thin >= LakeIce.THIN and thin < LakeIce.SOLID, "late fall skins the lake over without bearing you (%.2f)" % thin)
	player.global_position = at
	player.facing = Vector2i.DOWN
	world.get_node("LakeIce").refresh()
	check(blocker.get_used_cells().size() == closed, "thin ice keeps the shore a wall")
	check(Fishing.ice_test_message(thin).contains("thin") and Fishing.ice_test_message(1.0).contains("solid"), "the shore tells you what the ice will do")
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


## True if a player-sized body at [param at] would be stopped by a wall.
func _blocked(world: Node, at: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = 1
	return not world.get_world_2d().direct_space_state.intersect_point(query).is_empty()
