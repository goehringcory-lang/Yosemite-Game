extends Node
## Watches everyone walking in an area for the things that look wrong:
## teleport jumps, facing that flips back and forth, walking while stuck,
## standing on blocked ground, and two people walking through each other.
##   PROBE_ONLY=yosemite_village,curry_village PROBE_HOURS=8,13,17 \
##     godot --headless --path . res://tools/people/walk_probe.tscn
## Prints one PROBE line per area and one OFFENDER line per person flagged.

const TICKS := 1800
const JUMP := 5.0
const STUCK_TICKS := 90

var _log := {}


func _ready() -> void:
	SaveManager.save_path = "user://walk_probe_save.json"
	SaveManager.delete_save()
	Settings.tips = false
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 10
	Engine.time_scale = 4.0
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	var regions: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/regions.json"))["regions"]
	var only := OS.get_environment("PROBE_ONLY")
	var hours := PackedStringArray((OS.get_environment("PROBE_HOURS") if OS.get_environment("PROBE_HOURS") != "" else "9,14,18").split(","))
	for entry in regions:
		var id: String = entry["id"]
		if entry.get("indoors", false) or (only != "" and not id in only.split(",")):
			continue
		for h in hours:
			GameClock.paused = true
			GameClock.minutes = int(h) * 60
			GameClock.time_changed.emit(int(h), 0)
			if world.region == null or world.region.name != id:
				await world.go_to_region(id)
			GameClock.minutes = int(h) * 60
			GameClock.time_changed.emit(int(h), 0)
			for i in 30:
				await get_tree().physics_frame
			GameClock.paused = false
			await _watch(world, id, int(h))
	get_tree().quit()


func _watch(world: Node, id: String, hour: int) -> void:
	_log.clear()
	var jumps := 0
	var flips := 0
	var stuck := 0
	var pushing := 0
	var blocked := 0
	var overlaps := 0
	var walk_ticks := 0
	var bad := {}
	var region: Region = world.region
	var grid := WalkGrid.of(region)
	for t in TICKS:
		await get_tree().physics_frame
		if world.region != region:
			break
		var people: Array = []
		for node in region.find_children("*", "NPC", true, false):
			var n: NPC = node
			if n.is_visible_in_tree() and n.character:
				people.append(n)
		for n: NPC in people:
			var key := str(n.get_instance_id())
			var rec: Dictionary = _log.get(key, {})
			var pos := n.global_position
			var name_ := "%s/%s" % [n.character.id, n.get_class() if n.get_script() == null else n.get_script().get_global_name()]
			if rec.is_empty():
				rec = {"pos": pos, "facing": n.facing, "flip_t": [], "still": 0, "t": t}
				_log[key] = rec
				continue
			var d: float = pos.distance_to(rec.pos)
			var walking: bool = n._walking
			var dd: float = absf(d - rec.get("d", d))
			rec.d = d
			if (d > 12.0 or dd > JUMP) and t - rec.t == 1:
				jumps += 1
				bad[name_] = bad.get(name_, "") + " jump%.0f@%d[route=%d stuck=%.1f vis=%s]" % [d, t, n._route.size(), n._stuck_time, str(n.is_here())]
			if walking:
				walk_ticks += 1
				if n.facing != rec.facing:
					rec.flip_t.append(t)
					rec.flip_t = rec.flip_t.filter(func(x): return t - x < 60)
					if rec.flip_t.size() >= 4:
						flips += 1
						bad[name_] = bad.get(name_, "") + " flips@%d" % t
						rec.flip_t = []
				if d < n.velocity.length() / 60.0 * 0.4 and d >= 0.15:
					rec.push = rec.get("push", 0) + 1
					if rec.push == 30:
						pushing += 1
						bad[name_] = bad.get(name_, "") + " pushing@%d(%.0f,%.0f)" % [t, pos.x, pos.y]
				else:
					rec.push = 0
				if d < 0.15:
					rec.still += 1
					if rec.still == STUCK_TICKS:
						stuck += 1
						bad[name_] = bad.get(name_, "") + " stuck@%d" % t
				else:
					rec.still = 0
				var q := PhysicsPointQueryParameters2D.new()
				q.position = pos
				q.collision_mask = 1
				q.exclude = [n.get_rid()]
				var hit := false
				for r in region.get_world_2d().direct_space_state.intersect_point(q, 4):
					if r.collider is TileMapLayer or r.collider is StaticBody2D:
						hit = true
				if hit:
					blocked += 1
					bad[name_] = bad.get(name_, "") + " blocked@%d(%.0f,%.0f)" % [t, pos.x, pos.y]
				for other: NPC in people:
					if other != n and other.get_instance_id() < n.get_instance_id() and other._walking == false and pos.distance_to(other.global_position) < 6.0:
						overlaps += 1
						bad[name_] = bad.get(name_, "") + " through:%s@%d[route=%d]" % [other.character.id, t, n._route.size()]
			else:
				rec.still = 0
			rec.pos = pos
			rec.facing = n.facing
			rec.t = t
	print("PROBE %s h%d people=%d walk_ticks=%d jumps=%d flips=%d stuck=%d pushing=%d blocked=%d through=%d" % [id, hour, _log.size(), walk_ticks, jumps, flips, stuck, pushing, blocked, overlaps])
	for k in bad:
		print("OFFENDER %s h%d %s %s" % [id, hour, k, str(bad[k]).left(160)])
