extends Node
## Headless test that the things in every outdoor area stand on their spots:
## no building, tent, sign, tree or rock is drawn floating above the line the
## map sorts it by, and no plant is drawn twice on one spot (tests/prop_feet.gd).
## May Lake's whole camp once hovered 14 to 52 px up (its builder's offsets
## were doubled when the scene moved to 32px art).
## List what it finds with tools/shots/prop_audit.tscn.
## Run: godot --headless --path . res://tests/prop_feet_test.tscn
## Exit code is the number of failed checks.

const REGIONS_DIR := "res://scenes/regions/"
## Doubled plants in areas another piece of work is rebuilding (the west end):
## left to it, and dropped from here once its scenes land.
const KNOWN_TWINS := ["el_capitan_meadow/PlantCattails218", "tunnel_view/PlantManzanita186"]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	var areas := 0
	var sprites := 0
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
		sprites += PropFeet.sorted_sprites(region).size()
		for f: Dictionary in PropFeet.floating(region):
			var s: Sprite2D = f["sprite"]
			check(false, "%s: %s (%s) is drawn %d px above where it stands" % [region.region_id,
				region.get_path_to(s), s.texture.resource_path.get_file(), int(f["gap"])])
		for pair: Array in PropFeet.twins(region):
			if "%s/%s" % [region.region_id, (pair[0] as Node).get_parent().name] in KNOWN_TWINS:
				continue
			check(false, "%s: %s and %s are the same plant drawn on one spot" % [region.region_id,
				region.get_path_to(pair[0]), region.get_path_to(pair[1])])
		region.queue_free()
		await get_tree().process_frame
	check(areas > 50, "looked at %d outdoor areas" % areas)
	check(sprites > 5000, "and %d pictures in them, all standing on their spots" % sprites)
	get_tree().quit(failures)
