extends Node
## Counts the people about in every outdoor area at a few hours of a summer
## day, to find places that feel empty of life:
##   godot --headless --path . res://tools/people/people_census.tscn
## Prints one line per area: id, then the count of people at each hour.

const HOURS := [8, 12, 19]


func _ready() -> void:
	SaveManager.save_path = "user://people_census_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var regions: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/regions.json"))["regions"]
	var only := OS.get_environment("CENSUS_ONLY")
	for entry in regions:
		var id: String = entry["id"]
		if entry.get("indoors", false) or (only != "" and not id in only.split(",")):
			continue
		var counts := []
		for hour in HOURS:
			GameClock.season = GameClock.Season.SUMMER
			GameClock.minutes = hour * 60
			GameClock.paused = true
			GameClock.time_changed.emit(hour, 0)
			if world.region == null or world.region.name != id:
				await world.go_to_region(id)
			GameClock.paused = true
			GameClock.minutes = hour * 60
			GameClock.time_changed.emit(hour, 0)
			for i in 8:
				await get_tree().physics_frame
			counts.append(_count(world))
		print("CENSUS %s %s %s" % [id, entry.get("hub", ""), " ".join(counts.map(func(c): return str(c)))])
	get_tree().quit()


func _count(world: Node) -> String:
	var n := 0
	var names := []
	for node in world.region.find_children("*", "", true, false):
		var person := node is NPC or node is HappeningFigure
		if not person:
			continue
		if not (node as CanvasItem).is_visible_in_tree():
			continue
		n += 1
		if node is NPC and node.character:
			names.append(node.character.id)
	return str(n)
