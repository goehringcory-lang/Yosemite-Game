extends Node
## Counts the people out and about at each High Sierra Camp across dates
## and hours, the way a player meets it:
##   godot --headless --path . res://tools/people/camp_census.tscn
## CAMP_DATES="1:20,2:5" (season:day) and CAMP_HOURS="7,12,18" narrow it.

var DATES := [[0, 20], [1, 3], [1, 7], [1, 20], [2, 5], [2, 15]]
var HOURS := [7, 10, 13, 16, 19, 22]


func _ready() -> void:
	SaveManager.save_path = "user://camp_census_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	if OS.get_environment("CAMP_DATES") != "":
		DATES = []
		for d in OS.get_environment("CAMP_DATES").split(","):
			DATES.append([int(d.get_slice(":", 0)), int(d.get_slice(":", 1))])
	if OS.get_environment("CAMP_HOURS") != "":
		HOURS = Array(OS.get_environment("CAMP_HOURS").split(",")).map(func(h): return int(h))
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	for camp in HighSierraCamps.all():
		var region_id: String = HighSierraCamps.region_of(camp)
		for date in DATES:
			var counts := []
			for hour in HOURS:
				GameClock.season = date[0]
				GameClock.day = date[1]
				GameClock.paused = true
				GameClock.minutes = hour * 60
				GameClock.time_changed.emit(hour, 0)
				if world.region == null or world.region.name != region_id:
					await world.go_to_region(region_id)
				GameClock.paused = true
				GameClock.minutes = hour * 60
				GameClock.time_changed.emit(hour, 0)
				for i in 70:
					await get_tree().process_frame
				counts.append(_count(world, camp))
			print("CAMP %s %s:%d %s" % [camp, GameClock.SEASON_NAMES[date[0]], date[1], " | ".join(counts)])
	get_tree().quit()


func _count(world: Node, camp: String) -> String:
	var n := 0
	var names := []
	for node in world.region.find_children("*", "", true, false):
		if not (node is NPC or node is HappeningFigure):
			continue
		if not (node as CanvasItem).is_visible_in_tree():
			continue
		n += 1
		var nm: String = node.character.id if node is NPC and node.character else str(node.name)
		names.append(nm.substr(0, 18))
	return "%d" % n if OS.get_environment("CAMP_NAMES") == "" else "%d[%s]" % [n, ",".join(names)]
