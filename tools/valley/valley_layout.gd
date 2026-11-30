extends Node
## Lays every outdoor Valley floor area out the way World does at its seams
## (Seam.make), walking the seam graph out from Yosemite Village, and writes
## where each lands to user://valley_layout.json (with the seams, and any
## seam whose two ends disagree: a loop that doesn't close).
##
##   godot --headless --path . res://tools/valley/valley_layout.tscn

const START := "yosemite_village"


func _ready() -> void:
	var regions := {}
	var placed := {START: Vector2.ZERO}
	var queue: Array[String] = [START]
	var seams: Array = []
	while not queue.is_empty():
		var id: String = queue.pop_front()
		var r := _region(regions, id)
		for exit in Seam.candidates(r):
			var t := exit.target_region
			if not ResourceLoader.exists("res://scenes/regions/%s.tscn" % t):
				continue
			var n := _region(regions, t)
			if n.indoors or n.hub_id != r.hub_id:
				continue
			var s := Seam.make(r, exit, n)
			if s == null:
				continue
			var at: Vector2 = placed[id] + s.offset
			seams.append({"from": id, "exit": String(exit.name), "to": t, "side": [s.side.x, s.side.y], "at": [at.x, at.y]})
			if not placed.has(t):
				placed[t] = at
				queue.append(t)
	var out := {}
	for id in placed:
		var b: Rect2 = regions[id].get_bounds()
		out[id] = {"pos": [placed[id].x, placed[id].y], "bounds": [b.position.x, b.position.y, b.size.x, b.size.y]}
	var f := FileAccess.open("user://valley_layout.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"regions": out, "seams": seams}, "\t"))
	f.close()
	print(ProjectSettings.globalize_path("user://valley_layout.json"))
	get_tree().quit()


func _region(cache: Dictionary, id: String) -> Region:
	if not cache.has(id):
		var r: Region = (load("res://scenes/regions/%s.tscn" % id) as PackedScene).instantiate()
		add_child(r)
		StoryContent.attach(r)
		cache[id] = r
	return cache[id]
