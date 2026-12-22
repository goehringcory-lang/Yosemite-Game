extends Node
## Paints pitches of rock with ClimbWall and saves them, to look at the stone
## by itself. WALLS="route:pitch[:hour],..."; SCENES=1 adds the ground and the
## top; SHOT_DIR is the folder.
## Run: WALLS=the_nose:2 godot --headless --path . res://tools/shots/climb_wall_sheet.tscn


func _ready() -> void:
	var dir := OS.get_environment("SHOT_DIR") if OS.get_environment("SHOT_DIR") != "" else "user://"
	var walls := OS.get_environment("WALLS") if OS.get_environment("WALLS") != "" else "the_nose:2"
	for item in walls.split(","):
		var part := item.split(":")
		var route: RouteData = load("res://data/routes/%s.tres" % part[0])
		var state := ClimbState.new(route, 9, 4, {"climbing_shoes": 1, "cam": 9, "quickdraw": 9})
		while state.pitch < int(part[1]):
			state.pitch += 1
			state._start_pitch()
		var pal := ClimbSky.palette(float(part[2]) if part.size() > 2 else 11.0)
		var profile := ClimbProfiles.get_profile(route.id)
		var before := Time.get_ticks_usec()
		var painter := ClimbWall.paint_roof if state.style() == "roof" else ClimbWall.paint
		var wall: Dictionary = painter.call(state, profile.get("rock", "apron"), pal, hash(route.id) + state.pitch * 97)
		print("%s pitch %d (%s): %d ms" % [part[0], state.pitch, state.style(), (Time.get_ticks_usec() - before) / 1000])
		if OS.get_environment("SCENES") != "" and wall.has("outline"):
			before = Time.get_ticks_usec()
			if state.pitch == 0:
				ClimbGround.paint_base(wall.image, profile.get("ground", ""), state, pal, wall.outline, hash(route.id))
			if state.pitch == route.pitches.size() - 1:
				ClimbGround.paint_finish(wall.image, profile.get("finish", ""), state, pal, wall.outline, wall.ramp, hash(route.id))
			print("  scenes: %d ms" % ((Time.get_ticks_usec() - before) / 1000))
		(wall.image as Image).save_png("%s/wall_%s_%s.png" % [dir, part[0], part[1]])
	get_tree().quit()
