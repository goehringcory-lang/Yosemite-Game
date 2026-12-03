extends Node
## Screenshots of every seam out of the Valley floor's areas, in the game's
## own World (the areas laid round, the woods behind), from a few steps
## inside each edge: for checking that the Valley joins up as one map.
## Needs a window (not --headless):
##   SHOT_DIR=/tmp/shots xvfb-run -a godot --path . res://tools/shots/valley_seams_shot.tscn
## SHOT_ONLY=curry_village,housekeeping_camp limits it to those areas (any
## area with seams, not only the Valley's, e.g. badger_pass);
## SHOT_ALONG=-600,0,600 also stands that far along the edge from each exit.

const AREAS := ["big_oak_flat_junction", "tunnel_view", "bridalveil_fall", "el_capitan_meadow", "leidig_meadow",
	"four_mile_trailhead", "yosemite_village", "southside_woods", "ahwahnee_meadow", "housekeeping_camp",
	"curry_village", "the_ahwahnee", "ahwahnee_trail", "lamon_homestead", "upper_pines", "happy_isles",
	"tenaya_creek", "mirror_lake", "tenaya_canyon", "crows_camp"]
## How far inside the edge to stand (px).
const INSIDE := 220.0


func _snap(path: String, frames := 30) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)


func _ready() -> void:
	SaveManager.save_path = "user://valley_seams_shot_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	Park.open_world = true
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var only := OS.get_environment("SHOT_ONLY").split(",", false)
	var along: Array[float] = [0.0]
	if OS.get_environment("SHOT_ALONG") != "":
		along.assign(Array(OS.get_environment("SHOT_ALONG").split(",", false)).map(func(v: String) -> float: return float(v)))
	var areas: Array = AREAS if only.is_empty() else Array(only)
	for id: String in areas:
		if not ResourceLoader.exists("res://scenes/regions/%s.tscn" % id):
			continue
		GameClock.season = GameClock.Season.SUMMER
		GameClock.minutes = 12 * 60
		await world.go_to_region(id, "arrival")
		GameClock.paused = true
		var r: Region = world.region
		var bounds := r.get_bounds()
		for exit: RegionExit in world._seam_exits(r):
			for shift: float in along:
				if world.region != r:
					await world.go_to_region(id, "arrival")
					r = world.region
				var at := r.to_local(exit.global_position)
				var side := Seam._side_of(bounds, at, Seam.EXIT_SLACK)
				var slide := Vector2(absf(side.y), absf(side.x)) * shift
				var stand := (at - Vector2(side) * INSIDE + slide).clamp(bounds.position + Vector2(40, 40), bounds.end - Vector2(40, 40))
				world.player.global_position = r.to_global(stand)
				world._settle_view()
				for i in 90:
					await get_tree().physics_frame
				world._settle_view()
				await _snap("%s/seam_%s__%s_%d.png" % [dir, id, exit.name, int(shift)], 30)
				var laid: Array = world.laid_neighbors().map(func(n: Region) -> String: return n.region_id)
				print("%s/%s -> %s: seam %s, laid %s" % [id, exit.name, exit.target_region,
					world.seam.neighbor.region_id if world.seam else "-", laid])
	SaveManager.delete_save()
	get_tree().quit()
