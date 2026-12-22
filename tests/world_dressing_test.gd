extends Node
## Headless test that the world as it's played, not a scene opened by itself,
## has everything on it: World sets areas up a piece at a time from its own
## list, which once left the scenery (boulders, snags, springs) out of all 42
## areas that have it. Also: night glows stand with the building they light,
## nothing to gather grows on top of a plant for the press book, the flags'
## frames line up, and trails don't let you out in a fire.
## Run: godot --headless --path . res://tests/world_dressing_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://world_dressing_test_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	Park.open_world = true
	for part in Region.DRESSING_PARTS:
		check(part in world.SET_UP_PIECES, "World sets up every area's \"%s\"" % part)
	for id in ["vogelsang", "tioga_pass", "may_lake"]:
		await world.go_to_region(id, "arrival", 0)
		check(world.region.entities.has_node("Scenery"), "%s has its scenery in the game" % id)
	await world.go_to_region("ostrander_lake", "trail", 0)
	await get_tree().physics_frame
	var fire: Node2D = world.region.find_child("SurveyFire", true, false)
	check(fire != null and world.player.global_position.distance_to(fire.global_position) > 40.0, "the trail to Ostrander Lake doesn't end in the Survey's fire")
	await test_nothing_on_top(world)
	await test_glows(world)
	test_flags()
	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_nothing_on_top(world: Node) -> void:
	GameClock.season = GameClock.Season.SUMMER
	for id in ["happy_isles", "taft_point"]:
		await world.go_to_region(id, "arrival", 0)
		var plants := PlantSpawner.attach(world.region)
		await plants.grow()
		var cells := {}
		for plant: PlantSpecimen in plants.get_children():
			cells[plant.cell] = plant.plant_id
		var shared := []
		var grown := 0
		for i in 12:
			await world.forage.respawn()
			for f in world.forage.get_children():
				if f is Forageable:
					grown += 1
					if cells.has(f.cell):
						shared.append([f.item.id, cells[f.cell]])
		check(grown > 0 and not cells.is_empty() and shared.is_empty(), "%s: %d things to gather, none on top of a plant %s" % [id, grown, shared])


func test_glows(world: Node) -> void:
	for id in ["yosemite_village", "bridalveil_creek", "crane_flat"]:
		await world.go_to_region(id, "arrival", 0)
		GameClock.minutes = 22 * 60
		GameClock.time_changed.emit(22, 0)
		for i in 12:
			await get_tree().process_frame
		var over := []
		var lit := 0
		for node in world.region.find_children("*", "Sprite2D", true, false):
			var script: Script = node.get_script()
			if node.name != "Glow" and script and script.resource_path.ends_with("night_glow.gd"):
				lit += 1
				if not world.region.entities.is_ancestor_of(node) or node.z_index != 0:
					over.append(str(node.name))
		check(lit > 0 and over.is_empty(), "%s: all %d night glows stand with what they light %s" % [id, lit, over])
		GameClock.minutes = 12 * 60


func test_flags() -> void:
	var image: Image = (load("res://assets/sprites/curry/flagpole.png") as Texture2D).get_image()
	if image.is_compressed():
		image.decompress()
	var wide := image.get_width() / 3
	var poles := []
	for frame in 3:
		var left := wide
		for x in wide:
			for y in 5:
				if image.get_pixel(frame * wide + x, y).a > 0.5:
					left = mini(left, x)
		poles.append(left)
	check(poles[0] == poles[1] and poles[1] == poles[2], "a flag's pole stands still while the flag waves %s" % [poles])
