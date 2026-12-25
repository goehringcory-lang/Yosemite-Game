extends Node
## Writes res://data/park/map_markers.json: where the park map's places are
## (MapMarkers, scripts/ui/map_markers.gd). It loads every area with its
## story overlay and lists, at the real spot on the Earth:
##
## - "climb": every route start (ClimbStart), by route id;
## - "shop": every counter (a Vendor, or someone with a shop), by shop id,
##   and the raft rental (RaftStand), which only stands in its "season";
## - "shuttle": every Valley shuttle stop (ShuttleStop), by its name;
## - "bikes": every hub of the Bike Share (BikeRack), by its rack's id;
## - "person": everyone who stands in an area (NPC), by character id, so a
##   quest giver's "!" goes where they stand.
##
## Indoors (a store, a lodge) a place stands at its building's spot from
## data/park/regions.json, and "parent" names the outdoor area its door is in,
## so it's known once you've walked past the door. Vistas, trailheads and the
## High Sierra Camps keep their own lists (vistas.json, trailheads.json,
## high_sierra_camps/). Run it again after moving or adding any of these:
##
##   godot --headless --path . res://tools/map/place_map_markers.tscn

const DATA := "res://data/park/map_markers.json"
const REGIONS := "res://data/park/regions.json"


func _ready() -> void:
	var regions := {}
	var listed = JSON.parse_string(FileAccess.get_file_as_string(REGIONS))
	for entry: Dictionary in listed.regions:
		regions[str(entry.id)] = entry
	var ids := PackedStringArray()
	for file in DirAccess.get_files_at("res://scenes/regions/"):
		if file.ends_with(".tscn"):
			ids.append(file.get_basename())
	ids.sort()
	var out: Array = []
	var seen := {}
	for id in ids:
		# a secret place (Crow's Camp) is never on the map, nor anyone in it
		if id in Wayfinding.SECRET:
			continue
		var region: Region = (load("res://scenes/regions/%s.tscn" % id) as PackedScene).instantiate()
		add_child(region)
		StoryContent.attach(region)
		await get_tree().process_frame
		var info: Dictionary = regions.get(id, {})
		var indoors := bool(info.get("indoors", false))
		var parent := _outdoor_parent(id, regions) if indoors else ""
		for node in _all(region):
			var entry := {}
			if node is ClimbStart and node.route:
				var route: RouteData = node.route
				entry = {"kind": "climb", "id": route.id, "name": route.display_name}
			elif (node is Vendor or node is NPC) and node.shop:
				entry = {"kind": "shop", "id": node.shop.resource_path.get_file().get_basename(), "name": _shop_name(region, node, indoors)}
			elif node is RaftStand:
				entry = RaftStand.ON_THE_MAP.duplicate()
			elif node is ShuttleStop and node.stop_name != "":
				entry = {"kind": "shuttle", "id": node.stop_name.to_snake_case(), "name": node.stop_name}
			elif node is BikeRack and node.hub:
				entry = {"kind": "bikes", "id": node.id, "name": "Bike Share, " + str(node.entry.name)}
			if node is NPC and node.character:
				_add(out, seen, region, node, {"kind": "person", "id": node.character.id, "name": node.character.display_name, "stays": node.stays}, indoors, info, parent)
			if not entry.is_empty():
				_add(out, seen, region, node, entry, indoors, info, parent)
		region.free()
	out.sort_custom(func(a, b): return "%s/%s/%s" % [a.kind, a.id, a.region] < "%s/%s/%s" % [b.kind, b.id, b.region])
	var lines: PackedStringArray = []
	for entry: Dictionary in out:
		lines.append("\t\t" + JSON.stringify(entry))
	var note := "Written by tools/map/place_map_markers.tscn. Run it again after moving or adding a climb start, counter, shuttle stop, Bike Share hub or person."
	var file := FileAccess.open(DATA, FileAccess.WRITE)
	file.store_string("{\n\t\"_note\": %s,\n\t\"markers\": [\n%s\n\t]\n}\n" % [JSON.stringify(note), ",\n".join(lines)])
	file.close()
	var counts := {}
	for entry: Dictionary in out:
		counts[entry.kind] = int(counts.get(entry.kind, 0)) + 1
	print("wrote %s: %s" % [DATA, counts])
	get_tree().quit()


func _add(out: Array, seen: Dictionary, region: Region, node: Node2D, entry: Dictionary, indoors: bool, info: Dictionary, parent: String) -> void:
	var key := "%s/%s/%s" % [entry.kind, entry.id, region.region_id]
	if seen.has(key):
		return
	seen[key] = true
	var lonlat := Vector2.INF
	if indoors:
		var pair: Array = info.get("lonlat", [])
		if pair.size() == 2:
			lonlat = Vector2(pair[0], pair[1])
	else:
		lonlat = Wayfinding.lonlat_of(region, region.to_local(node.global_position))
	if lonlat == Vector2.INF:
		return
	entry.region = region.region_id
	entry.lonlat = [snappedf(lonlat.x, 0.00001), snappedf(lonlat.y, 0.00001)]
	if parent != "":
		entry.parent = parent
	out.append(entry)


## A counter's name on the map: the building it's in, or the place it stands.
func _shop_name(region: Region, node: Node2D, indoors: bool) -> String:
	if indoors:
		return region.display_name
	var place := region.place_at(region.to_local(node.global_position))
	return place.display_name if place else region.display_name


## The outdoor area an indoor one's doors lead out to (through other rooms if
## need be), or "".
func _outdoor_parent(id: String, regions: Dictionary) -> String:
	var queue := [id]
	var seen := {id: true}
	while not queue.is_empty():
		var at: String = queue.pop_front()
		for next: String in regions.get(at, {}).get("exits", []):
			if seen.has(next) or not regions.has(next):
				continue
			seen[next] = true
			if not bool(regions[next].get("indoors", false)):
				return next
			queue.append(next)
	return ""


func _all(root: Node) -> Array[Node]:
	var out: Array[Node] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		out.append(node)
		for child in node.get_children():
			stack.append(child)
	return out
