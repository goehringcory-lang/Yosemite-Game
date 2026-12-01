class_name LakeIce
extends Node
## Frozen lakes you can use. Seasons.ice_cover says how much of a mountain
## lake is skinned over today (the picture is the water shader's); this turns
## that into what you can do on it:
##   under THIN       open water: cast a fly as usual,
##   THIN up to SOLID thin ice: too thick to cast through, too thin to trust
##                    your weight to (the shore stays a wall),
##   SOLID and up     the lake is a floor: you can walk out on it, and cut a
##                    hole to fish through (Fishing, IceHole).
## A lake's shore is the Blocker tiles over its Lake ground; solid ice lifts
## the ones that aren't on the map's own rim and puts them back at the thaw.
## Rivers and creeks keep running and never freeze.

const THIN := 0.3
const SOLID := 0.75
## Cells in from the edge of the ground that stay a wall whatever the ice.
const RIM := 3
## The Blocker source of the shared TileSet (tools/mapgen/art.gd).
const SOURCE_BLOCKER := 3
const TERRAIN := preload("res://scripts/world/terrain.gd")

var _world: Node
var _pending := false
var _timer := 0.0


func _ready() -> void:
	name = "LakeIce"
	_world = get_parent()
	GameClock.day_started.connect(func(_d: int, _s: int, _y: int) -> void: refresh())
	if _world.has_signal("region_changed"):
		_world.region_changed.connect(func(_r: Region) -> void: refresh())
	if _world.has_signal("seam_crossed"):
		_world.seam_crossed.connect(func(_shift: Vector2) -> void: refresh())


func _physics_process(delta: float) -> void:
	if not _pending:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = 0.5
		refresh()


## Sets the shore of the area you're in (and those laid out beside it) to
## today's ice. While you stand out on a lake that has thawed, its shore
## waits (the ice holds until you're off it).
func refresh() -> void:
	if _world == null or not "region" in _world or _world.region == null:
		return
	_pending = false
	var player: Node2D = _world.player if "player" in _world else null
	var regions: Array = [_world.region]
	if _world.has_method("laid_neighbors"):
		regions.append_array(_world.laid_neighbors())
	for r: Region in regions:
		if is_instance_valid(r) and not apply(r, player):
			_pending = true
	if not _pending:
		for hole in get_tree().get_nodes_in_group("ice_hole"):
			if hole.has_method("melt_if_gone"):
				hole.melt_if_gone()


## How iced over [param region]'s lakes are today (0 to 1). A region with a
## running river keeps its water open, as the water shader draws it.
static func cover(region: Region) -> float:
	if region == null or region.indoors:
		return 0.0
	var ground := WaterSurface._find_ground(region)
	if ground == null:
		return 0.0
	var grade := ground.material as ShaderMaterial
	var flow: Variant = grade.get_shader_parameter("flow") if grade else null
	if flow is Vector2 and flow != Vector2.ZERO:
		return 0.0
	return Seasons.ice_cover(-1, -1, region.region_id, region.hub_id)


## True when you can walk on [param region]'s lakes today.
static func solid(region: Region) -> bool:
	return cover(region) >= SOLID


## True if [param ground] has Lake terrain at [param at] (global).
static func is_lake(ground: TileMapLayer, at: Vector2) -> bool:
	var cell := ground.local_to_map(ground.to_local(at))
	return ground.get_cell_source_id(cell) == ForageSpawner.SOURCE_TERRAIN \
		and ground.get_cell_atlas_coords(cell).y == TERRAIN.LAKE


## Lifts or restores the shore tiles of [param r]'s lakes for today's ice.
## False if a thaw had to wait for [param player] to leave the ice.
static func apply(r: Region, player: Node2D = null) -> bool:
	var layer := _blocker(r)
	var ground := r.find_child("Ground", true, false) as TileMapLayer
	if layer == null or ground == null:
		return true
	var want := solid(r)
	var open: bool = r.get_meta("ice_open", false)
	if want == open:
		return true
	var cells := _shore(r, layer, ground)
	if want:
		for cell in cells:
			layer.erase_cell(cell)
	else:
		var feet := Vector2i(-99999, -99999)
		if player:
			feet = layer.local_to_map(layer.to_local(player.global_position))
		for cell in cells:
			if absi(cell.x - feet.x) <= 1 and absi(cell.y - feet.y) <= 1:
				return false
		for cell in cells:
			layer.set_cell(cell, SOURCE_BLOCKER, Vector2i.ZERO)
	r.set_meta("ice_open", want)
	return true


## The Blocker tiles over Lake ground, not counting the map's own rim.
static func _shore(r: Region, layer: TileMapLayer, ground: TileMapLayer) -> Array[Vector2i]:
	if r.has_meta("ice_shore"):
		return r.get_meta("ice_shore")
	var out: Array[Vector2i] = []
	var used := ground.get_used_rect().grow(-RIM)
	for cell in ground.get_used_cells():
		if not used.has_point(cell):
			continue
		if ground.get_cell_source_id(cell) != ForageSpawner.SOURCE_TERRAIN:
			continue
		if ground.get_cell_atlas_coords(cell).y != TERRAIN.LAKE:
			continue
		if layer.get_cell_source_id(cell) >= 0:
			out.append(cell)
	r.set_meta("ice_shore", out)
	return out


static func _blocker(r: Region) -> TileMapLayer:
	for path in ["Blocker", "Map/Blocker"]:
		var layer := r.get_node_or_null(path) as TileMapLayer
		if layer:
			return layer
	return null
