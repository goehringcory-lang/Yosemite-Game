extends Node
## Prints, for each area named in COMPASS_IDS (env, comma list) or all outdoor
## areas, every exit and door: where it sits on the map (screen bearing from
## the map's middle, read through the area's geography: north-up, or its
## GeoPins) against the real bearing from this area to
## the place it leads (the target spawn's real spot). Flags a gap over 60
## degrees.
##
##   COMPASS_IDS=glacier_point,taft_point godot --headless --path . res://tools/geo/compass_audit.tscn

const LIMIT := 60.0


func _ready() -> void:
	var ids := PackedStringArray()
	var env := OS.get_environment("COMPASS_IDS")
	if env != "":
		ids = env.split(",")
	else:
		for file in DirAccess.get_files_at("res://scenes/regions/"):
			if file.ends_with(".tscn"):
				ids.append(file.get_basename())
	var cache := {}
	for id in ids:
		var region := _load(id, cache)
		if region == null or region.indoors:
			continue
		var mid := region.get_bounds().get_center()
		var here := Wayfinding.lonlat_of(region, mid)
		print("== %s  size %s  mid %s" % [id, str(region.get_bounds().size), str(here)])
		var nodes: Array = region.find_children("*", "RegionExit", true, false)
		nodes.append_array(region.find_children("*", "RegionDoor", true, false))
		for node in nodes:
			var to: String = node.target_region
			var spawn: String = node.target_spawn
			if node is RegionExit and to == "" and node.stop_region != "":
				to = node.stop_region
				spawn = node.stop_spawn
			if to == "":
				print("   %-28s (no target: %s)" % [node.name, node.label])
				continue
			var target := _load(to, cache)
			if target == null or target.indoors:
				continue
			var there := Wayfinding.lonlat_of(target, target.get_bounds().get_center())
			var mark: Marker2D = target.get_spawn(spawn) if spawn != "" else null
			if mark:
				there = Wayfinding.lonlat_of(target, mark.position)
			var at: Vector2 = node.global_position
			# where the map draws the exit, as a real bearing (north-up unless
			# the area is pinned with GeoPins)
			var screen := _bearing(Wayfinding.meters_between(here, Wayfinding.lonlat_of(region, at)))
			var real := _bearing(Wayfinding.meters_between(here, there))
			var gap := absf(wrapf(screen - real, -180.0, 180.0))
			var meters := Wayfinding.meters_between(here, there).length()
			print("   %s %-28s -> %-22s drawn %4d  real %4d  gap %3d  %5.1f km  [%s]" % [
				"!!" if gap > LIMIT else "  ", node.name, to + "/" + spawn,
				int(screen), int(real), int(gap), meters / 1000.0, node.label])
	get_tree().quit()


## Compass bearing (0 north, 90 east) of a screen vector (y down).
func _bearing(v: Vector2) -> float:
	return fposmod(rad_to_deg(atan2(v.x, -v.y)), 360.0)


func _load(id: String, cache: Dictionary) -> Region:
	if cache.has(id):
		return cache[id]
	var path := "res://scenes/regions/%s.tscn" % id
	var region: Region = null
	if ResourceLoader.exists(path):
		region = (load(path) as PackedScene).instantiate()
		add_child(region)
		StoryContent.attach(region)
	cache[id] = region
	return region
