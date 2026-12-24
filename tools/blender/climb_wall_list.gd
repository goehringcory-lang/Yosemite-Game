extends Node
## Writes what tools/blender/bake_all.py needs to know about every pitch: its
## picture's size, its rock and what it is like to climb. WALL_LIST is the
## file (default user://climb_walls.json).
## Run: WALL_LIST=/tmp/walls.json godot --headless --path . res://tools/blender/climb_wall_list.tscn


func _ready() -> void:
	var out := []
	for file in ResourceLoader.list_directory("res://data/routes"):
		var route: RouteData = load("res://data/routes/" + file)
		var rock: String = ClimbProfiles.get_profile(route.id).get("rock", "apron")
		var state := ClimbState.new(route, 9, 4, {"climbing_shoes": 1, "cam": 9, "quickdraw": 9})
		for p in route.pitches.size():
			if p > 0:
				state.pitch = p
				state._start_pitch()
			var size := ClimbWall.picture_size(state)
			out.append({"route": route.id, "pitch": p, "rock": rock, "style": state.style(), "top": state.top_row,
				"deco": state.spec.get("deco", []), "w": size.x, "h": size.y, "boulder": route.boulder,
				"tones": ClimbWall.FACES[rock].tones, "warm": ClimbWall.FACES[rock].warm})
	var path := OS.get_environment("WALL_LIST") if OS.get_environment("WALL_LIST") != "" else "user://climb_walls.json"
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(out, "\t"))
	print("listed %d pitches in %s" % [out.size(), path])
	get_tree().quit()
