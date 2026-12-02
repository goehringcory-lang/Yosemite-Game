extends Node
## Lays out the little lines of cairns (FindCairn) that lead off a trail
## toward a hidden find nobody talks about (Finds) or a rock note
## (RockNotes): every entry with "ducks": true and no "cairns" yet.
##
##   godot --headless --path . res://tools/discovery/cairn_lines.tscn > /tmp/cairns.txt
##   python3 tools/discovery/merge_cairns.py /tmp/cairns.txt
##
## For each one it walks back from the thing along the way the player would
## come (the shortest walk from the nearest road or trail tile, or from the
## area's arrival on a map painted by hand) and stands cairns along it: the
## last one LAST_SHORT px short of the thing, so you still have to look, and
## the rest GAP px apart back toward the trail, at most MOST of them. None
## stand on a path tile, under a tree, or on top of something you use.
## Prints one "CAIRNS <id> x,y x,y ..." line per entry; merge_cairns.py
## writes them into the JSON files (Godot would turn every number into a
## float if it wrote them itself).

const WalkCheck := preload("res://scripts/story/find_walk.gd")
const Spots := preload("res://tools/discovery/find_spots.gd")
const LAST_SHORT := 104.0
const GAP := 200.0
const MOST := 3
## Keep cairns this far from anything you can use (they're interactable too).
const CLEAR := 40.0


func _ready() -> void:
	var finds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Finds.DATA))
	var rocks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RockNotes.DATA))
	var wanted: Array = []
	for entry: Dictionary in finds.finds + rocks.notes:
		if entry.get("ducks", false) and not entry.has("cairns") and entry.has("pos"):
			wanted.append(entry)
	var by_region := {}
	for entry: Dictionary in wanted:
		(by_region.get_or_add(entry.region, []) as Array).append(entry)
	var spots: Node = Spots.new()
	for region_id: String in by_region:
		var region: Region = (load("res://scenes/regions/%s.tscn" % region_id) as PackedScene).instantiate()
		add_child(region)
		StoryContent.attach(region)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var walker := WalkCheck.new()
		var start := WalkCheck.start_of(region)
		var walked := walker.walk(region, start.global_position)
		var ground := region.get_ground()
		var off := WalkCheck.path_distance(ground)
		var covers: Array = spots._covers(region)
		var busy: Array[Vector2] = []
		for node in region.find_children("*", "", true, false):
			if node is Node2D and node.has_method("interact"):
				busy.append(node.global_position)
		for entry: Dictionary in by_region[region_id]:
			var line := _line(entry, walked, ground, off, start.global_position, covers, busy, spots)
			var parts := PackedStringArray()
			for at: Vector2 in line:
				parts.append("%d,%d" % [int(at.x), int(at.y)])
				busy.append(at)
			print("CAIRNS %s %s" % [entry.id, " ".join(parts)])
		remove_child(region)
		region.free()
	spots.free()
	get_tree().quit()


## The cairns for one entry, nearest the trail first.
func _line(entry: Dictionary, walked: Dictionary, ground: TileMapLayer, off: Dictionary,
		arrival: Vector2, covers: Array, busy: Array[Vector2], spots: Node) -> Array[Vector2]:
	var target := Vector2(entry.pos[0], entry.pos[1])
	var goal := Vector2i((target / WalkCheck.STEP).round())
	if not walked.has(goal):
		for at: Vector2i in walked:
			if not walked.has(goal) or Vector2(at).distance_to(Vector2(goal)) < 3.0:
				goal = at
				break
	# how far every walkable point is from the thing, walking
	var dist := {goal: 0}
	var queue: Array[Vector2i] = [goal]
	var head := 0
	while head < queue.size():
		var at := queue[head]
		head += 1
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + step
			if walked.has(next) and not dist.has(next):
				dist[next] = int(dist[at]) + 1
				queue.append(next)
	# where you'd leave the trail: the nearest path tile you can walk on
	var from := Vector2i((arrival / WalkCheck.STEP).round())
	var best := INF
	for at: Vector2i in dist:
		var cell := ground.local_to_map(ground.to_local(Vector2(at) * WalkCheck.STEP))
		if int(off.get(cell, 99)) == 0 and dist[at] < best:
			best = dist[at]
			from = at
	if not dist.has(from):
		return []
	# the way in, from the trail to the thing
	var path: Array[Vector2] = []
	var at := from
	while at != goal:
		path.append(Vector2(at) * WalkCheck.STEP)
		var next := at
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if dist.has(at + step) and int(dist[at + step]) < int(dist[next]):
				next = at + step
		if next == at:
			break
		at = next
	path.append(target)
	# lengths along it, back from the thing
	var back: Array[float] = []
	back.resize(path.size())
	back[path.size() - 1] = 0.0
	for i in range(path.size() - 2, -1, -1):
		back[i] = back[i + 1] + path[i].distance_to(path[i + 1])
	var out: Array[Vector2] = []
	var want := LAST_SHORT
	for i in range(path.size() - 1, -1, -1):
		if out.size() >= MOST:
			break
		if back[i] < want:
			continue
		var pos := path[i]
		var cell := ground.local_to_map(ground.to_local(pos))
		if int(off.get(cell, 99)) < 1:
			break # back at the trail
		if spots._covered(covers, pos) or busy.any(func(b: Vector2) -> bool: return b.distance_to(pos) < CLEAR):
			continue
		out.push_front(pos)
		want = back[i] + GAP
	return out
