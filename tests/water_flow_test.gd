extends Node
## Headless test of running water (WaterFlow, WaterSurface): a stream runs
## away from its waterfall and keeps one way round a bend, a side stream
## runs into the river it joins, the water above a fall runs toward it; a river across the
## map runs west and one down the map runs down it; the Merced runs west
## below El Capitan and out of Merced Lake, Bridalveil Creek runs away from
## the fall, and a lake lies still; fish rise most at dawn and dusk;
## rings start, age and go, and the player wading a creek leaves them.
## Run: godot --headless --path . res://tests/water_flow_test.tscn
## Exit code is the number of failed checks. Uses its own settings and save.

const Terrain := preload("res://scripts/world/terrain.gd")
const TEST_PATH := "user://water_flow_test.cfg"

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	_test_directions()
	var basins: Dictionary = preload("res://scripts/world/seasonal_dressing.gd").BASINS
	for id: String in basins:
		check(ResourceLoader.exists("res://assets/sprites/valley/%s_wall.png" % id), "%s has a cliff reflection" % id)
	_test_rises()
	Settings.path = TEST_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	Settings.load_settings()
	Settings.reset_defaults()
	SaveManager.save_path = "user://water_flow_test_save.json"
	SaveManager.delete_save()
	world = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true
	GameClock.season = GameClock.Season.SPRING
	GameClock.day = 20
	GameClock.minutes = 12 * 60
	await _test_regions()
	await _test_rings()
	print("%d failure(s)" % failures)
	get_tree().quit(failures)


func _test_directions() -> void:
	# a river across the map: west
	var river := {}
	for x in 12:
		for y in 2:
			river[Vector2i(x, y)] = Terrain.RIVER
	var dirs := WaterFlow.directions(river, Vector2.ZERO)
	check((dirs[Vector2i(6, 0)] as Vector2).x < -0.9, "a river across the map runs west")
	# a creek down the map: down
	var creek := {}
	for y in 12:
		creek[Vector2i(3, y)] = Terrain.CREEK
	dirs = WaterFlow.directions(creek, Vector2.ZERO)
	check((dirs[Vector2i(3, 6)] as Vector2).y > 0.9, "a creek down the map runs down it")
	# an L: from a fall at the bottom right, west along the bottom, then up
	# the left side; one way all round the bend
	var bend := {}
	for x in 10:
		bend[Vector2i(x, 10)] = Terrain.CREEK
	for y in 10:
		bend[Vector2i(0, y)] = Terrain.CREEK
	bend[Vector2i(9, 10)] = Terrain.FALLS
	dirs = WaterFlow.directions(bend, Vector2.ZERO)
	check((dirs[Vector2i(6, 10)] as Vector2).x < -0.7, "the stream runs away from its fall")
	check((dirs[Vector2i(0, 3)] as Vector2).y < -0.7, "and keeps its way round the bend")
	# a region's own way wins
	dirs = WaterFlow.directions(river, Vector2(1, 0))
	check((dirs[Vector2i(6, 0)] as Vector2).x > 0.9, "a region can say which way is downstream")
	# a lone creek cell out in a lake is lake: it left a hole in the ice
	var pond := {}
	for x in range(1, 4):
		for y in range(1, 4):
			pond[Vector2i(x, y)] = true
	pond.erase(Vector2i(2, 2))
	check(WaterFlow._stray(Vector2i(2, 2), {Vector2i(2, 2): Terrain.CREEK}, pond), "a creek cell alone in a lake is the lake's")
	check(not WaterFlow._stray(Vector2i(2, 2), {Vector2i(2, 2): Terrain.CREEK, Vector2i(3, 3): Terrain.CREEK}, pond), "but a creek running into it is a creek")
	check(not WaterFlow._stray(Vector2i(2, 2), {Vector2i(2, 2): Terrain.CREEK}, {}), "and so is a spring with no lake about it")
	var rects := WaterFlow.rects(river)
	check(rects.size() == 2 and rects[0].size == Vector2(12 * 32, 32), "running cells join into rows of ground pixels")
	check(WaterFlow.rects(river, [Rect2(0, 0, 12 * 32, 32)]).size() == 1, "cells the painted water already covers are left out")
	# a side stream coming down into a river across the map runs into it
	var joined := river.duplicate()
	for y in range(-8, 0):
		joined[Vector2i(6, y)] = Terrain.CREEK
	dirs = WaterFlow.directions(joined, Vector2.ZERO)
	check((dirs[Vector2i(6, -6)] as Vector2).y > 0.7, "a side stream runs into the river it joins")
	check((dirs[Vector2i(2, 1)] as Vector2).x < -0.7, "and the river still runs west below it")
	# a fall partway down a long river: the water above runs toward it
	var with_fall := {}
	for x in 30:
		with_fall[Vector2i(x, 0)] = Terrain.RIVER
	with_fall[Vector2i(14, 0)] = Terrain.FALLS
	dirs = WaterFlow.directions(with_fall, Vector2.ZERO)
	check((dirs[Vector2i(22, 0)] as Vector2).x < -0.7 and (dirs[Vector2i(6, 0)] as Vector2).x < -0.7, "the water above a fall runs on toward it")


func _test_rises() -> void:
	var dawn := WaterSurface.rise_rate(7.0, 1, 0.0)
	var noon := WaterSurface.rise_rate(13.0, 1, 0.0)
	var dusk := WaterSurface.rise_rate(19.5, 1, 0.0)
	var night := WaterSurface.rise_rate(1.0, 1, 0.0)
	check(dawn > noon and dusk > noon and noon > night, "fish rise most at dawn and dusk, least at night")
	check(WaterSurface.rise_rate(19.5, 3, 0.0) < dusk * 0.5, "few rise in winter")
	check(WaterSurface.rise_rate(19.5, 1, 1.0) < dusk, "fewer rise in the rain")


func _surface() -> WaterSurface:
	return WaterSurface._current


func _flow_at(region_px: Vector2) -> Color:
	var surface := _surface()
	var tex: ImageTexture = surface._flow.tex
	var cell := Vector2i(region_px / WaterFlow.CELL)
	return tex.get_image().get_pixelv(cell)


func _test_regions() -> void:
	await world.go_to_region("el_capitan_meadow", "arrival")
	for i in 3:
		await get_tree().process_frame
	var surface := _surface()
	check(surface != null and surface._flow != null, "the Merced below El Capitan runs")
	if surface and surface._flow:
		var f := _flow_at(Vector2(1472, 1312))
		check(f.a > 0.9 and f.r < 0.3, "the Merced runs west (%s)" % f)
		check(bool(surface._mat.get_shader_parameter("has_flow")), "the shader is told the water runs")
	await world.go_to_region("bridalveil_fall", "arrival")
	for i in 3:
		await get_tree().process_frame
	surface = _surface()
	check(surface._flow != null, "Bridalveil Creek runs")
	if surface._flow:
		# north from the fall, up the map, to the Merced
		var f := _flow_at(Vector2(1104, 400))
		check(f.a > 0.75 and f.g < 0.4, "Bridalveil Creek runs north to the Merced (%s)" % f)
	await world.go_to_region("mirror_lake", "arrival")
	if LitSprites.active():
		var mat := world.region.get_node("GroundArt").material as ShaderMaterial
		var bounds: Vector4 = mat.get_shader_parameter("basin")
		check(bounds.z > 0.0 and mat.get_shader_parameter("lake_wall") is Texture2D, "Mirror Lake reflects its wall on High")
	for i in 3:
		await get_tree().process_frame
	surface = _surface()
	if surface._flow:
		var f := _flow_at(Vector2(1392, 752))
		check(f.a < 0.1, "Mirror Lake lies still")
	else:
		check(true, "Mirror Lake lies still")
	await world.go_to_region("merced_river", "arrival")
	for i in 3:
		await get_tree().process_frame
	check(_surface()._flow != null, "the Merced runs down its canyon")
	if _surface()._flow:
		var flow: Image = _surface()._flow.tex.get_image()
		var ground: TileMapLayer = world.forage.ground
		var river := 0
		var west := 0
		for cell in ground.get_used_cells():
			if cell.x >= 0 and cell.y >= 0 and ground.get_cell_source_id(cell) == ForageSpawner.SOURCE_TERRAIN and ground.get_cell_atlas_coords(cell).y == Terrain.RIVER:
				river += 1
				west += int(flow.get_pixelv(cell).r < 0.5)
		check(river > 50 and west > river * 0.8, "west, out of Merced Lake (%d of %d cells)" % [west, river])


func _test_rings() -> void:
	var surface := _surface()
	surface._rings.clear()
	WaterSurface.ripple(Vector2(10, 10), 0.4)
	check(surface._rings.size() == 1, "a ring starts on the water")
	for i in 12:
		WaterSurface.ripple(Vector2(10, 10), 0.4)
	check(surface._rings.size() == WaterSurface.MAX_RINGS, "only so many rings at once")
	surface._update_rings(5.0)
	check(surface._rings.is_empty(), "rings spread and go")
	check(surface._rings_shown == 0, "and the shader stops drawing them")
	# wading: stand the player in a creek cell of Bridalveil Creek
	await world.go_to_region("bridalveil_fall", "arrival")
	for i in 3:
		await get_tree().process_frame
	surface = _surface()
	var ground: TileMapLayer = world.forage.ground
	var spot := Vector2.INF
	for cell in ground.get_used_cells():
		if ground.get_cell_source_id(cell) == ForageSpawner.SOURCE_TERRAIN and ground.get_cell_atlas_coords(cell).y == Terrain.CREEK:
			spot = ground.to_global(ground.map_to_local(cell))
			break
	check(spot != Vector2.INF, "Bridalveil has a creek to wade")
	world.player.global_position = spot
	surface._rings.clear()
	surface._wade_wait = 0.0
	surface._wade(0.016)
	check(surface._rings.size() == 1, "wading a creek leaves a ring at the player's feet")
