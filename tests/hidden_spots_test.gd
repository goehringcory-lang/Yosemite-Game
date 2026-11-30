extends Node
## Headless test that nothing you can walk up and use is hidden behind
## scenery: in every outdoor area, with its story laid over it (climb starts,
## doors, signs, finds, rock notes, sketch spots, vistas, caches, people),
## no tree, shrub, flower or rock standing in front of a spot covers more
## than HiddenSpots.COVERED of it (tests/hidden_spots.gd).
## Fix what it finds with tools/flora/clear_spots.tscn + clear_spots.py.
## Run: godot --headless --path . res://tests/hidden_spots_test.tscn
## Exit code is the number of failed checks.

const REGIONS_DIR := "res://scenes/regions/"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	test_finds_cover()
	var areas := 0
	var spots := 0
	for file in DirAccess.get_files_at(REGIONS_DIR):
		if not file.ends_with(".tscn"):
			continue
		var region: Region = (load(REGIONS_DIR + file) as PackedScene).instantiate()
		if region.indoors:
			region.free()
			continue
		add_child(region)
		StoryContent.attach(region)
		await get_tree().process_frame
		areas += 1
		spots += HiddenSpots.spots(region).size()
		for h: Dictionary in HiddenSpots.hidden(region):
			var spot: Node2D = h["spot"]
			var by: Array = (h["by"] as Array).map(func(s: Sprite2D) -> String:
				return "%s (%s)" % [HiddenSpots.sort_item(s, region).name, s.texture.resource_path.get_file()])
			check(false, "%s: %s (%s) at %s is %d%% hidden behind %s" % [region.region_id, spot.name,
				Player.prompt_for(spot), h["foot"], int(h["cover"] * 100), ", ".join(by)])
		region.queue_free()
		await get_tree().process_frame
	check(areas > 50, "looked at %d outdoor areas" % areas)
	check(spots > 500, "and %d things to use in them, none hidden" % spots)
	get_tree().quit(failures)


## The check itself: a bush stood just in front of a climb start hides it;
## behind it, or off to the side, it doesn't.
func test_finds_cover() -> void:
	var region := Node2D.new()
	region.y_sort_enabled = true
	var climb: ClimbStart = (load("res://scenes/climb/climb_start.tscn") as PackedScene).instantiate()
	climb.route = load("res://data/routes/glacier_point_apron.tres")
	climb.position = Vector2(200, 200)
	region.add_child(climb)
	var fern := Sprite2D.new()
	fern.texture = load("res://assets/sprites/ahwahnee/plant_fern_b.png")
	fern.offset = Vector2(0, -26)
	region.add_child(fern)
	fern.position = Vector2(221, 217)
	check(HiddenSpots.hidden(region).size() == 1, "a fern just in front of a climb start hides it")
	fern.position = Vector2(221, 190)
	check(HiddenSpots.hidden(region).is_empty(), "the same fern just behind it doesn't")
	fern.position = Vector2(300, 217)
	check(HiddenSpots.hidden(region).is_empty(), "nor one off to the side")
	region.free()
