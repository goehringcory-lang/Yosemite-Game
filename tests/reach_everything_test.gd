extends Node
## Checks that everything you can press in every region can be walked to:
## people, story things to pick up, signs, doors, work spots, registers. The
## player's body is walked over the region (on an 8 px grid, the way
## climb_access_test walks to the route signs) from every spawn it has, and
## each interactable's hitbox has to come within the reach of the interact
## button from somewhere walked.
## Something nobody can reach is a dead end at best and a stuck quest at
## worst (a quest person, or a pickup the quest asks for).
## Environment:
##   REACH_DUMP     a folder for a picture of each region's walk (debugging)
##   REACH_REGIONS  comma-separated region ids (default: every region scene)
## Run: godot --headless --path . res://tests/reach_everything_test.tscn
## Exit code is the number of failed checks.

const REGION_DIR := "res://scenes/regions/"
const STEP := 8.0

var body := Rect2()
var reach := 0.0
var reach_size := Vector2()
var failures := 0
## Plant id -> true once one of its specimens has been walked to.
var reachable_plants := {}
var plants_grown := 0
var plants_missed := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	_read_player()
	var regions: Array = []
	for file in DirAccess.get_files_at(REGION_DIR):
		if file.ends_with(".tscn"):
			regions.append(file.get_basename())
	if OS.get_environment("REACH_REGIONS") != "":
		regions = Array(OS.get_environment("REACH_REGIONS").split(","))
	# With the story played out, the cabin has its kitchen and the camp its
	# things. Hidden things (a pickup no quest has asked for yet, a work spot,
	# someone at their other home) are checked too: a quest sends you there.
	_finish_story()
	var total := 0
	for region_id: String in regions:
		var hub := Park.get_hub(region_id)
		var path: String = hub.scene_path() if hub else REGION_DIR + region_id + ".tscn"
		var region: Region = (load(path) as PackedScene).instantiate()
		add_child(region)
		StoryContent.attach(region)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var walked := _walk(region)
		var things := _things(region)
		var missed: Array[String] = []
		for thing: Dictionary in things:
			if not _can_use(thing.rect, walked):
				missed.append("%s %s at %s" % [thing.kind, thing.name, thing.node.global_position.round()])
		total += things.size()
		# where the travelers stand (the High Sierra Camps' managers hand out
		# the Guardian's Rounds pages there), from data/park/walks.json
		var away: Array[String] = []
		var spots: Dictionary = _walk_spots().get(region_id, {})
		for key: String in spots:
			var at := Vector2(spots[key][0], spots[key][1])
			if not _can_use(Rect2(at - Vector2(8, 24), Vector2(16, 28)), walked):
				away.append("%s at %s" % [key, at])
		if not spots.is_empty():
			check(away.is_empty(), "%s: every one of %d travelers' spots can be walked to%s" % [region_id, spots.size(), "" if away.is_empty() else " (not: " + "; ".join(away) + ")"])
		await _check_plants(region, walked)
		if OS.get_environment("REACH_DUMP") != "":
			_dump(region, walked, things, OS.get_environment("REACH_DUMP").path_join(region_id + ".png"))
		check(missed.is_empty(), "%s: every one of %d things can be walked to%s" % [region_id, things.size(), "" if missed.is_empty() else " (not: " + "; ".join(missed) + ")"])
		remove_child(region)
		region.free()
	var never: Array[String] = []
	for plant: Dictionary in Herbarium.PLANTS:
		if not reachable_plants.has(plant.id):
			never.append(plant.id)
	if OS.get_environment("REACH_REGIONS") == "":
		check(never.is_empty(), "every plant in the press book grows somewhere it can be walked to %s" % [never])
	print("plants: %d specimens out of reach of %d grown" % [plants_missed, plants_grown])
	print("checked %d things in %d regions" % [total, regions.size()])
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


## Plays the story out (every quest done, so the camp and cabin have all
## they're given), so the late game's people and things are where they end up.
func _finish_story() -> void:
	for quest: QuestData in QuestLog.QUESTS:
		if not QuestLog.is_completed(quest.id):
			QuestLog.completed.append(quest.id)
	QuestLog.final_entry = 0
	# and the meadows mended long enough ago to have come all the way back,
	# so a plant that grows only in one stands too (Restoration)
	for site: String in Restoration.SITES:
		Restoration.age_to(site, "thriving")


## Grows the press book's plants for each season (as World does) and notes
## which can be walked to.
func _check_plants(region: Region, walked: Dictionary) -> void:
	var plants := PlantSpawner.attach(region)
	if plants == null:
		return
	var season := GameClock.season
	for s in 4:
		GameClock.season = s
		await plants.grow()
		for specimen: PlantSpecimen in plants.get_children():
			if specimen.is_queued_for_deletion():
				continue
			plants_grown += 1
			var rect := Rect2(specimen.global_position - Vector2(8, 8), Vector2(16, 16))
			for area: Area2D in specimen.find_children("*", "Area2D", false, false):
				var shape := area.get_child(0) as CollisionShape2D
				if shape and shape.shape:
					rect = shape.global_transform * shape.shape.get_rect()
			if _can_use(rect, walked):
				reachable_plants[specimen.plant_id] = true
			else:
				plants_missed += 1
				if OS.get_environment("REACH_DUMP") != "": print("  out of reach: %s %s at %s" % [region.region_id, specimen.plant_id, specimen.global_position])
	GameClock.season = season


var _spots := {}
func _walk_spots() -> Dictionary:
	if _spots.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/walks.json"))
		_spots = data.get("spots", {}) if data is Dictionary else {}
	return _spots


func _read_player() -> void:
	var player: Player = load("res://scenes/player/player.tscn").instantiate()
	var collision := player.get_node("Collision") as CollisionShape2D
	var size: Vector2 = (collision.shape as RectangleShape2D).size
	body = Rect2(collision.position - size / 2.0, size)
	var area := player.get_node("InteractionArea") as Area2D
	reach = area.position.length()
	reach_size = ((area.get_node("Shape") as CollisionShape2D).shape as RectangleShape2D).size
	player.free()


## Every interactable in [param region]: an Area2D on the interact layer whose
## parent can be pressed, with its hitbox as a world rect.
func _things(region: Region) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for area: Area2D in region.find_children("*", "Area2D", true, false):
		if area.collision_layer & 4 == 0:
			continue
		var target := area.get_parent()
		if target == null or not target.has_method("interact") or not target is Node2D:
			continue
		var rect := Rect2()
		var first := true
		for shape_node: CollisionShape2D in area.find_children("*", "CollisionShape2D", false, false):
			if shape_node.shape == null:
				continue
			var r := shape_node.shape.get_rect()
			r = shape_node.global_transform * r
			rect = r if first else rect.merge(r)
			first = false
		if first:
			continue
		var kind: String = target.get_script().resource_path.get_file().get_basename() if target.get_script() else target.get_class()
		var label: String = target.name
		if target is NPC and target.character:
			label = target.character.id
		out.append({"node": target, "rect": rect, "kind": kind, "name": label})
	return out


## Everywhere the player's body fits that can be walked to from any of the
## region's spawns, as grid points STEP apart.
func _walk(region: Region) -> Dictionary:
	var space := region.get_world_2d().direct_space_state
	var shape := RectangleShape2D.new()
	shape.size = body.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	var bounds := region.get_bounds()
	var walked := {}
	var queue: Array[Vector2i] = []
	for parent_path in ["Markers", "Map/Spawns", "Spawns"]:
		var parent := region.get_node_or_null(parent_path)
		if parent == null:
			continue
		for spawn in parent.get_children():
			if spawn is Node2D:
				var cell := Vector2i(((spawn as Node2D).global_position / STEP).round())
				if not walked.has(cell):
					walked[cell] = true
					queue.append(cell)
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + step
			var pos := Vector2(next) * STEP
			if walked.has(next) or not bounds.grow(STEP * 2).has_point(pos):
				continue
			query.transform = Transform2D(0.0, pos + body.get_center())
			if space.intersect_shape(query, 1).is_empty():
				walked[next] = true
				queue.append(next)
	return walked


func _can_use(hitbox: Rect2, walked: Dictionary) -> bool:
	var around := Vector2i((hitbox.get_center() / STEP).round())
	var span := int(ceil(maxf(hitbox.size.x, hitbox.size.y) / STEP / 2.0)) + 5
	for dy in range(-span, span + 1):
		for dx in range(-span, span + 1):
			var at := around + Vector2i(dx, dy)
			if not walked.has(at):
				continue
			for facing in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				if Rect2(Vector2(at) * STEP + facing * reach - reach_size / 2.0, reach_size).intersects(hitbox):
					return true
	return false


## A picture of [param region]'s walked grid (green) and things (red if out of
## reach, blue if not), for looking into a failure (REACH_DUMP=<dir>).
func _dump(region: Region, walked: Dictionary, things: Array[Dictionary], path: String) -> void:
	var bounds := region.get_bounds()
	var w := int(bounds.size.x / 4.0) + 1
	var h := int(bounds.size.y / 4.0) + 1
	var image := Image.create(w, h, false, Image.FORMAT_RGB8)
	image.fill(Color(0.15, 0.15, 0.15))
	for cell: Vector2i in walked:
		var p := (Vector2(cell) * STEP - bounds.position) / 4.0
		image.fill_rect(Rect2i(Vector2i(p), Vector2i(2, 2)), Color(0.2, 0.7, 0.3))
	for thing: Dictionary in things:
		var r: Rect2 = thing.rect
		var color := Color.SKY_BLUE if _can_use(r, walked) else Color.RED
		image.fill_rect(Rect2i(Vector2i((r.position - bounds.position) / 4.0), Vector2i((r.size / 4.0).ceil()).max(Vector2i(2, 2))), color)
	image.save_png(path)
