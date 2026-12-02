extends Node
## The rhythm of a day on foot (tools/pacing/walk_pace.py measures it all):
## - walking a long trail area (Region.walk_minutes) never spins the clock
##   more than MAX_SPIN times its usual pace, so a half-minute walk doesn't
##   swing the sun from morning to mid-afternoon;
## - a trail door's way down takes at least DOWN_SHARE of its way back up;
## - fast travel over seams costs about a run across each area, not less.

const REGION_DIR := "res://scenes/regions/"
## Clock speed while walking a long trail area, against its usual pace.
const MAX_SPIN := 4.6
const DOWN_SHARE := 0.6

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	var minute_seconds := GameClock.seconds_per_tick / GameClock.MINUTES_PER_TICK
	var doors := {} # "a>b" -> minutes
	var corridors := 0
	for file in DirAccess.get_files_at(REGION_DIR):
		file = file.trim_suffix(".remap")
		if not file.ends_with(".tscn"):
			continue
		var region := (load(REGION_DIR + file) as PackedScene).instantiate()
		if not region is Region or region.indoors:
			region.free()
			continue
		var id: String = region.region_id
		if region.walk_minutes > 0:
			corridors += 1
			var ground: TileMapLayer = region.get_node_or_null("Map/Ground")
			if ground == null:
				ground = region.get_node_or_null("Ground")
			var size := Vector2(ground.get_used_rect().size * ground.tile_set.tile_size)
			var seconds := maxf(size.x, size.y) / Player.SPEED
			var own := seconds / minute_seconds
			var spin: float = (own + region.walk_minutes) / own
			check(spin <= MAX_SPIN, "walking %s spins the clock %.1fx (%d s for %d min)" % [id, spin, roundi(seconds), roundi(own + region.walk_minutes)])
		for node in region.find_children("*", "RegionDoor", true, false):
			var door := node as RegionDoor
			if door.minutes > 0 and door.target_region != "":
				doors["%s>%s" % [id, door.target_region]] = maxi(door.minutes, int(doors.get("%s>%s" % [id, door.target_region], 0)))
		region.free()
	check(corridors >= 15, "found the long trail areas (%d)" % corridors)
	var pairs := 0
	for key: String in doors:
		var back := "%s>%s" % [key.get_slice(">", 1), key.get_slice(">", 0)]
		if not doors.has(back) or key > back:
			continue
		pairs += 1
		var low: int = mini(doors[key], doors[back])
		var high: int = maxi(doors[key], doors[back])
		check(low >= high * DOWN_SHARE, "%s: the way down is no dash (%d min one way, %d the other)" % [key.replace(">", " and "), doors[key], doors[back]])
	check(pairs >= 10, "found trail doors both ways (%d)" % pairs)
	check(TravelNet.WALK_MINUTES >= 10, "fast travel over a seam costs about a run across the area (%d min)" % TravelNet.WALK_MINUTES)
	print("FAILURES: %d" % failures)
	get_tree().quit(1 if failures > 0 else 0)
