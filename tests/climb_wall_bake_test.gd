extends Node
## Headless test that every pitch of every climb has its Blender wall
## (tools/blender/), lit from both sides and the size of the pitch's picture.
## A pitch whose number of rows changes needs baking again: without a bake that
## fits, ClimbWall falls back to its old painted face and nothing else fails.
## Run: godot --headless --path . res://tests/climb_wall_bake_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	for file in ResourceLoader.list_directory("res://data/routes"):
		var route: RouteData = load("res://data/routes/" + file)
		var state := ClimbState.new(route, 9, 4, {"climbing_shoes": 1, "cam": 9, "quickdraw": 9})
		var wrong: Array[String] = []
		for p in route.pitches.size():
			if p > 0:
				state.pitch = p
				state._start_pitch()
			for from_right in [false, true]:
				var problem := _problem(state, from_right)
				if problem != "":
					wrong.append(problem)
		check(wrong.is_empty(), "%s: every pitch has its wall %s" % [route.id, ", ".join(wrong)])
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


func _problem(state: ClimbState, from_right: bool) -> String:
	var path := ClimbWall.baked_path(state, from_right)
	if not ResourceLoader.exists(path):
		return path + " is missing"
	var im := (load(path) as Texture2D).get_image()
	if im.get_size() != ClimbWall.picture_size(state):
		return "%s is %s, not %s" % [path, im.get_size(), ClimbWall.picture_size(state)]
	if im.get_format() != Image.FORMAT_L8:
		return path + " is not plain grey"
	var data := im.get_data()
	for i in range(0, data.size(), 97):
		if data[i] < 1 or data[i] > ClimbWall.WARM + ClimbWall.STEPS:
			return "%s has tone %d" % [path, data[i]]
	return ""
