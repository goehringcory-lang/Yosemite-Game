extends Node
## Checks every way between areas (RegionExit, RegionDoor) without playing:
## that the spawn it lands on exists, and that it sits by the way back, so
## you come out where you'd expect to (beside the gate or trail you just came
## through, not across the map). Prints one LINK line per way that looks
## wrong and a summary.
##   godot --headless --path . res://tools/seams/link_audit.tscn

## A spawn further than this from every way back to where you came from.
const FAR := 480.0


func _ways_in(r: Node) -> Array:
	var ways := []
	for node in r.find_children("*", "", true, false):
		if (node is RegionExit or node is RegionDoor) and node.target_region != "":
			ways.append(node)
	return ways


func _ready() -> void:
	var dir := DirAccess.open("res://scenes/regions")
	var files := Array(dir.get_files()).filter(func(f: String) -> bool: return f.ends_with(".tscn"))
	files.sort()
	var regions := {}
	for file in files:
		var r: Node = (load("res://scenes/regions/" + file) as PackedScene).instantiate()
		# with its story overlay (doors, their spawns), as World sets it up
		add_child(r)
		if r is Region:
			StoryContent.attach(r)
		remove_child(r)
		regions[file.get_basename()] = r
	var bad := 0
	var total := 0
	for id in regions:
		var r: Node = regions[id]
		if not r is Region:
			continue
		for way in _ways_in(r):
			if not regions.has(way.target_region):
				continue
			total += 1
			var there: Region = regions[way.target_region]
			var spawn_name: String = way.target_spawn if way.target_spawn != "" else "arrival"
			var spawn := there.get_spawn(spawn_name)
			var kind := "exit" if way is RegionExit else "door"
			var what := "%s %s/%s -> %s:%s (%d min)" % [kind, id, way.name, way.target_region, spawn_name, way.minutes]
			if spawn == null:
				bad += 1
				print("LINK BAD %s: no such spawn" % what)
				continue
			var nearest := INF
			for back in _ways_in(there):
				if back.target_region == id:
					nearest = minf(nearest, (back.global_position - spawn.global_position).length())
			if nearest == INF:
				print("LINK note %s: no way back to %s" % [what, id])
			elif nearest > FAR:
				bad += 1
				print("LINK BAD %s: lands %.0f px from the way back" % [what, nearest])
	print("LINK SUMMARY %d ways, %d look wrong" % [total, bad])
	for id in regions:
		regions[id].free()
	get_tree().quit()
