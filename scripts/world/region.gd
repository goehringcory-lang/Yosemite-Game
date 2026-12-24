class_name Region
extends Node2D
## A map the player can be in: a hub generated from real elevation and
## OpenStreetMap data, or a smaller hand-made area like the Lamon Homestead.
## World shows one region at a time and puts the player in its Entities node.
##
## Put hand-made additions (NPCs, stations) in Entities and named Marker2D
## spots in Markers. In hub regions the terrain lives in the Map child, an
## instance of scenes/regions/generated/<id>_map.tscn that tools/mapgen
## rewrites, so don't edit inside Map.

@export var region_id := ""
## The hub this region belongs to. For hubs this is their own id.
@export var hub_id := ""
@export var display_name := ""
## Where a hand-made region sits in the real park (longitude, latitude), for
## the park map. Generated hub maps know their own geography.
@export var geo_anchor := Vector2.ZERO
## Inside a building: the day and night tint doesn't apply.
@export var indoors := false
## A stretch of trail or road standing in for miles (a "corridor" between
## two areas, joined to them by seams): the clock minutes it takes to walk it
## end to end along its longer side, on top of the clock's usual pace. They
## pass as the player gets further along, not all at once (see WorldStream).
## 0 for ordinary areas.
@export var walk_minutes := 0

const SeasonalDressing = preload("res://scripts/world/seasonal_dressing.gd")
const WILD_DRESSING_DIR := "res://scenes/regions/dressing/wild/"
## The understory each area's height and ground grow: shrubs, ground covers,
## wildflowers, river-bank trees (tools/flora/plant.py).
const FLORA_DIR := "res://scenes/regions/dressing/flora/"
## The area's small landmarks (tools/art32/scenery/).
const SCENERY_DIR := "res://scenes/regions/dressing/scenery/"

## The Place nodes in this region, found once and kept until a Place enters or
## leaves (see Place). place_at() runs several times a second.
var _places: Array[Place] = []
var _places_valid := false
var _bounds := Rect2()
var _bounds_valid := false

@onready var map: RegionMap = get_node_or_null("Map")
@onready var entities: Node2D = $Entities


func _ready() -> void:
	_rest_ground()
	# World sets a region up a piece a frame (see World._set_up_step): it
	# adds these itself, one by one, through dress()
	if has_meta("dress_later"):
		return
	for part in DRESSING_PARTS:
		dress(part)


## The viewport World sets a region up in, a piece a frame (see
## World._staging_viewport), is in this group.
const STAGING_GROUP := "region_staging"


## Is [param node] in a region still being set up, out of sight in World's
## staging viewport? Things that look about the whole tree for people,
## signs or views leave those out: the region isn't anywhere yet.
static func staged(node: Node) -> bool:
	if not node.is_inside_tree():
		return false
	var viewport := node.get_viewport()
	return viewport != null and viewport.is_in_group(STAGING_GROUP)


## The pieces a region adds to itself as it's first set up, in order (see
## [method dress]).
const DRESSING_PARTS := ["wild", "flora", "scenery", "seasons", "falls"]


## Adds one piece of an outdoor region's own dressing: its ground clutter
## ("wild"), understory ("flora"), or the nodes that turn it and its
## falls with the seasons ("seasons", with the ground past its edges for them
## to turn too, and "falls"). Region does it all at once when it's ready, unless
## it has the "dress_later" meta, set by whoever sets it up a piece at a
## time, in [constant DRESSING_PARTS] order.
func dress(part: String) -> void:
	if indoors:
		return
	match part:
		"wild":
			_add_wild_dressing()
		"flora":
			_add_flora()
		"scenery":
			_add_scenery()
		"seasons":
			var art := get_node_or_null("GroundArt") as Sprite2D
			if art and not has_node("GroundApron"):
				add_child(GroundApron.new(art))
			add_child(SeasonalDressing.new())
		"falls":
			add_child(SeasonalFalls.new())


## The ground clutter laid out by tools/hubs/dress_wilds.gd (needles, cones,
## slabs, campers' gear), kept apart from the region scene so a rebuild never
## loses it. Added before SeasonalDressing looks for plants to dress.
func _add_wild_dressing() -> void:
	var path := WILD_DRESSING_DIR + region_id + ".tscn"
	if region_id == "" or entities.has_node("WildDressing") or not ResourceLoader.exists(path):
		return
	entities.add_child((load(path) as PackedScene).instantiate())


## The shrubs, flowers and river-bank trees planted by tools/flora/plant.py,
## kept apart from the region scene so a rebuild never loses them. Added
## before SeasonalDressing looks for plants to dress, so they follow the
## seasons; sorted in among everything else standing on the map.
func _add_flora() -> void:
	var path := FLORA_DIR + region_id + ".tscn"
	if region_id == "" or entities.has_node("Flora") or not ResourceLoader.exists(path):
		return
	entities.add_child((load(path) as PackedScene).instantiate())


## Erratics, snags, fallen giants and springs (data/park/scenery.json), sorted
## in among everything else standing on the map.
func _add_scenery() -> void:
	var path := SCENERY_DIR + region_id + ".tscn"
	if region_id == "" or entities.has_node("Scenery") or not ResourceLoader.exists(path):
		return
	entities.add_child((load(path) as PackedScene).instantiate())


func get_ground() -> TileMapLayer:
	return map.get_node("Ground") if map else get_node_or_null("Ground")


## Under a painted ground (GroundArt) the ground's tiles are never drawn: they
## tell what grows where, and can be read all the same with their layer off.
## Left on, the engine went over every one of them each time the area was put
## in the world or taken out of it (2 to 5 ms, as neighbours come and go
## while you walk). Only a hidden ground that blocks nothing: some of the
## homestead's does.
func _rest_ground() -> void:
	var ground := get_ground()
	if ground == null or ground.visible or ground.tile_set == null:
		return
	for tile: Array in _solid_tiles(ground.tile_set):
		if not ground.get_used_cells_by_id(tile[0], tile[1]).is_empty():
			return
	ground.enabled = false


## The tiles of [param tiles] that block: [source id, atlas coords] each.
static var _solid := {}
static func _solid_tiles(tiles: TileSet) -> Array:
	if _solid.has(tiles):
		return _solid[tiles]
	var found := []
	for i in tiles.get_source_count():
		var id := tiles.get_source_id(i)
		var atlas := tiles.get_source(id) as TileSetAtlasSource
		if atlas == null:
			continue
		for t in atlas.get_tiles_count():
			var at := atlas.get_tile_id(t)
			for a in atlas.get_alternative_tiles_count(at):
				var data := atlas.get_tile_data(at, atlas.get_alternative_tile_id(at, a))
				if range(tiles.get_physics_layers_count()).any(func(layer: int) -> bool: return data.get_collision_polygons_count(layer) > 0):
					found.append([id, at])
					break
	_solid[tiles] = found
	return found


## A named spot: a Marker2D in Markers (checked first, so hand-placed
## markers can override generated ones), in the generated Spawns, or one a
## story overlay added to Entities (the spots outside a building's door).
func get_spawn(spawn_name: String) -> Marker2D:
	for parent_path in ["Markers", "Map/Spawns", "Spawns", "Entities"]:
		var parent := get_node_or_null(parent_path)
		if parent and parent.has_node(spawn_name) and parent.get_node(spawn_name) is Marker2D:
			return parent.get_node(spawn_name) as Marker2D
	return null


## Every Place in the region. The array is shared: don't change it.
func get_places() -> Array[Place]:
	if not _places_valid:
		_places.clear()
		for node in find_children("*", "Marker2D", true, false):
			if node is Place:
				_places.append(node)
		_places_valid = true
	return _places


## Called by a Place entering or leaving the region, so get_places() looks again.
func places_changed() -> void:
	_places_valid = false


## The most specific named place around [param pos], or null.
func place_at(pos: Vector2) -> Place:
	var best: Place = null
	for place in get_places():
		if place.show_banner and place.radius > 0.0 and place.position.distance_to(pos) <= place.radius:
			if best == null or place.radius < best.radius:
				best = place
	return best


## Real-world longitude/latitude (x/y) of a position in this region.
func to_lonlat(pos: Vector2) -> Vector2:
	return map.position_to_lonlat(pos) if map else geo_anchor


## The playable area in pixels, from the ground layer.
func get_bounds() -> Rect2:
	if _bounds_valid:
		return _bounds
	var ground := get_ground()
	var used := ground.get_used_rect()
	var tile := Vector2(ground.tile_set.tile_size)
	var rect := Rect2(Vector2(used.position) * tile, Vector2(used.size) * tile)
	if used.size != Vector2i.ZERO:
		_bounds = rect
		_bounds_valid = true
	return rect
