class_name ForageSpawner
extends Node2D
## Scatters wild forage around a region. What appears, and where, comes from
## each ItemData's forage season and habitat.
##
## Works on two kinds of map:
## - Hand-made areas (the Lamon Homestead), painted with the starter atlas:
##   forage lands on tiles with the "open_ground" flag.
## - Generated hubs: forage lands on walkable natural terrain, read from the
##   terrain type of each Ground tile (see scripts/world/terrain.gd). Black oaks
##   are the cells of the OakCanopy layer, and manzanita is a Flora tile.
##
## Forage refreshes once per game day. At home that happens when you sleep;
## in a hub, it happens the first time you arrive on a new day (refresh()).

const Terrain := preload("res://scripts/world/terrain.gd")
const FORAGEABLE := preload("res://scenes/objects/forageable.tscn")
## Starter-atlas tiles (source 0) used by the hand-made areas.
const MANZANITA_TILE := Vector2i(7, 0)
const WATER_TILE := Vector2i(3, 0)
## Generated tiles: source ids from tools/mapgen/art.gd.
const SOURCE_STARTER := 0
const SOURCE_TERRAIN := 1
const SOURCE_FLORA := 2
## Terrain where each habitat's forage can land.
const MEADOW_TERRAIN := [Terrain.MEADOW, Terrain.WET_MEADOW, Terrain.FOOTHILL]
const NATURAL_TERRAIN := [Terrain.FOREST, Terrain.MEADOW, Terrain.WET_MEADOW, Terrain.FOOTHILL,
	Terrain.FIR, Terrain.SUBALPINE, Terrain.SCRUB]
const WATER_TERRAIN := [Terrain.RIVER, Terrain.LAKE, Terrain.CREEK]
## Conifer shade, and the lodgepole and granite-sand country above it.
const FOREST_TERRAIN := [Terrain.FOREST, Terrain.FIR]
const HIGH_TERRAIN := [Terrain.SUBALPINE]
## How many tiles from a black oak's trunk its acorns (and morels) can land.
## Only the ground south of the trunk counts, so items aren't hidden behind the canopy.
const OAK_REACH := 2
## Tries per item to find a spot that isn't blocked by a tree, rock, or building.
const PLACE_TRIES := 12

## The region's ground layer.
@export var ground: TileMapLayer
## Generated hubs only: the Flora and OakCanopy layers of the Map.
@export var flora: TileMapLayer
@export var oak_canopy: TileMapLayer
## Multiplies each item's forage_per_day. Big hub maps need more than your camp.
@export var amount_scale := 1.0

## The game day this forage was spawned on (see _today()); -1 = never.
var spawned_day := -1

## Not 0 to place the day's forage the same way every time (it is seeded from
## this and the region's name instead of from the clock): the renderer tour
## sets it, so a berry that landed in one run's picture and not the next's
## doesn't read as a difference between renderers.
static var fixed_seed := 0

var _rng := RandomNumberGenerator.new()
## Bumped by clear(), so a respawn that's still waiting gives way to a newer
## respawn or a loaded save.
var _generation := 0
## Habitat -> cells, from _find_habitats(); empty until the first spawn.
var _habitats := {}
## The scan warm() is at, a slice a frame, or null.
var _scan: HabitatScan = null


func _ready() -> void:
	add_to_group("persist")
	_rng.randomize()


## Physics frames until the forage is up when you walk in from the area next
## door: that frame and the next have the whole area to change over, and the
## plants to grow.
const WALKED_IN := 4


## Respawns if the forage is from an earlier day. Call when the player arrives
## ([param walking] over a seam, not by a door).
func refresh(walking := false) -> void:
	if spawned_day != _today():
		await respawn(WALKED_IN if walking else 1)


## Clears yesterday's forage and spawns today's, [param wait] physics frames
## on. Await it before saving.
func respawn(wait := 1) -> void:
	clear()
	var generation := _generation
	for i in wait:
		await get_tree().physics_frame # let the physics space see every obstacle
		# Give way if a newer respawn or a loaded save took over, or the player
		# left before this finished (the next visit will spawn instead).
		if generation != _generation or not is_inside_tree():
			return
	spawned_day = _today()
	if fixed_seed != 0:
		var owner_region := get_parent()
		while owner_region and not owner_region is Region:
			owner_region = owner_region.get_parent()
		_rng.seed = hash("%d@%s" % [fixed_seed, (owner_region as Region).region_id if owner_region else ""])
	var habitats := _find_habitats()
	var taken := _keep_clear()
	_keep_off_plants(taken)
	for item in ItemDB.forage_items():
		if not item.is_forageable_in(GameClock.season):
			continue
		var cells: Array = habitats.get(item.habitat, [])
		if cells.is_empty():
			continue
		for i in item.forage_count(GameClock.season, amount_scale):
			for attempt in PLACE_TRIES:
				var cell: Vector2i = cells[_rng.randi_range(0, cells.size() - 1)]
				if not taken.has(cell) and _is_unblocked(cell):
					taken[cell] = true
					spawn(item.id, cell)
					break
	for i in int(Perks.bonus("enids_eye")) + int(Perks.bonus("botanists_glint")):
		_spawn_extra(habitats, taken)
	_spawn_restored(habitats, taken)
	_spawn_litter(habitats, taken)
	fade_in(self)


## Seconds things that grow take to show once they've been placed.
const FADE_IN := 0.35


## Eases [param spawner]'s things in, so ones placed where you can see them
## (the next area over, a new season) don't blink into being.
static func fade_in(spawner: CanvasItem) -> void:
	spawner.modulate.a = 0.0
	spawner.create_tween().tween_property(spawner, "modulate:a", 1.0, FADE_IN)


## Cells to leave empty: round each thing a quest sends you to pick up
## (StoryPickup), so no berry bush or flower is drawn over Greg's fly box.
## Pickups have no body for _is_unblocked to find.
func _keep_clear() -> Dictionary:
	var cells := {}
	var region := get_parent()
	while region and not region is Region:
		region = region.get_parent()
	if region == null:
		return cells
	for node in region.find_children("*", "StoryPickup", true, false):
		var pickup := node as StoryPickup
		if pickup and not pickup.taken:
			_mark_around(cells, world_to_cell(pickup.global_position))
	return cells


## Marks the ground under the press book's plants and the hidden finds, so a
## berry bush doesn't grow on top of a lily (two things to press E for on one
## spot, and only one of them seen).
func _keep_off_plants(taken: Dictionary) -> void:
	var region := get_parent()
	while region and not region is Region:
		region = region.get_parent()
	if region == null:
		return
	var plants := PlantSpawner.attach(region as Region)
	if plants:
		for cells: Array in plants.where().values():
			for cell: Vector2i in cells:
				taken[cell] = true
	for find in region.find_children("*", "FindSpot", true, false):
		taken[world_to_cell((find as Node2D).global_position)] = true


## Enid's Eye (a perk): one more find of something in season, on a free spot.
func _spawn_extra(habitats: Dictionary, taken: Dictionary) -> void:
	var choices: Array[ItemData] = []
	for item in ItemDB.forage_items():
		if item.is_forageable_in(GameClock.season) and not habitats.get(item.habitat, []).is_empty():
			choices.append(item)
	if choices.is_empty():
		return
	var item := choices[_rng.randi_range(0, choices.size() - 1)]
	var cells: Array = habitats[item.habitat]
	for attempt in PLACE_TRIES:
		var cell: Vector2i = cells[_rng.randi_range(0, cells.size() - 1)]
		if not taken.has(cell) and _is_unblocked(cell):
			taken[cell] = true
			spawn(item.id, cell)
			return


## A meadow brought back grows more to gather than it did (Restoration):
## more of what's in season, on its own ground.
func _spawn_restored(habitats: Dictionary, taken: Dictionary) -> void:
	var region := get_parent()
	while region and not region is Region:
		region = region.get_parent()
	if region == null:
		return
	var here := region as Region
	for extra: Dictionary in Restoration.extra_forage(here.region_id):
		var rect: Rect2 = extra.rect
		var choices: Array[ItemData] = []
		var cells_for := {}
		for item in ItemDB.forage_items():
			if not item.is_forageable_in(GameClock.season):
				continue
			var inside: Array = habitats.get(item.habitat, []).filter(func(cell: Vector2i) -> bool:
				return rect.has_point(here.to_local(ground.to_global(ground.map_to_local(cell)))))
			if not inside.is_empty():
				choices.append(item)
				cells_for[item.id] = inside
		if choices.is_empty():
			continue
		for i in int(extra.count):
			var item := choices[_rng.randi_range(0, choices.size() - 1)]
			var cells: Array = cells_for[item.id]
			for attempt in PLACE_TRIES:
				var cell: Vector2i = cells[_rng.randi_range(0, cells.size() - 1)]
				if not taken.has(cell) and _is_unblocked(cell):
					taken[cell] = true
					spawn(item.id, cell)
					break


## Facelift day (Festivals): litter in the meadows, woods and riverbanks.
func _spawn_litter(habitats: Dictionary, taken: Dictionary) -> void:
	var region := get_parent()
	while region and not region is Region:
		region = region.get_parent()
	var count := Festivals.litter_today(region.hub_id if region else "")
	if count == 0:
		return
	var cells: Array = []
	for habitat in [ItemData.Habitat.MEADOW, ItemData.Habitat.RIVERSIDE, ItemData.Habitat.FOREST, ItemData.Habitat.OAK_WOODLAND]:
		cells.append_array(habitats.get(habitat, []))
	if cells.is_empty():
		return
	for i in count:
		for attempt in PLACE_TRIES:
			var cell: Vector2i = cells[_rng.randi_range(0, cells.size() - 1)]
			if not taken.has(cell) and _is_unblocked(cell):
				taken[cell] = true
				spawn(Festivals.LITTER, cell)
				break


func spawn(item_id: String, cell: Vector2i) -> void:
	var item := ItemDB.get_item(item_id)
	if item == null:
		return
	var forageable: Forageable = FORAGEABLE.instantiate()
	forageable.item = item
	forageable.cell = cell
	forageable.position = to_local(ground.to_global(ground.map_to_local(cell)))
	add_child(forageable)


func clear() -> void:
	_generation += 1
	for child in get_children():
		remove_child(child)
		child.queue_free()


func world_to_cell(world_position: Vector2) -> Vector2i:
	return ground.local_to_map(ground.to_local(world_position))


## Habitat -> Array of open cells, for PlantSpawner, which shares this scan.
func habitats() -> Dictionary:
	return _find_habitats()


## True if nothing solid stands on [param cell] (see _is_unblocked).
func is_unblocked(cell: Vector2i) -> bool:
	return _is_unblocked(cell)


## Habitat -> Array of open cells. A cell can belong to several habitats.
## The map doesn't change during play, so this is worked out once per spawner
## (it reads every tile of a hub, which takes a noticeable moment) and kept.
## [method warm] works it out ahead of time, a slice a frame.
func _find_habitats() -> Dictionary:
	if _habitats.is_empty():
		var scan := _scan if _scan else HabitatScan.new(self)
		scan.step(-1)
		_habitats = scan.result
	return _habitats


## Works the habitats out ahead of the first spawn, a slice of
## [param budget_usec] a frame (as much of that as there is, see
## SpareTime), so walking into the region over a seam
## doesn't stall a frame on it (25-60 ms in a big hub). World starts it as
## the region is laid out beside the one you're in. Safe to call again; a
## spawn that wants them before it's done works the rest out at once.
func warm(budget_usec := 2500) -> void:
	if not _habitats.is_empty() or _scan or not is_inside_tree():
		return
	_scan = HabitatScan.new(self)
	while not _scan.step(SpareTime.until(budget_usec, true)):
		await get_tree().process_frame
		# worked out meanwhile, or the region went (the next lay starts over)
		if not _habitats.is_empty() or not is_inside_tree():
			_scan = null
			return
	_habitats = _scan.result
	_scan = null


## The habitat scan (see _find_habitats) as a job that can stop part way and
## pick up again: [method step] does what it can before a deadline.
class HabitatScan:
	var spawner: ForageSpawner
	## Habitat -> cells the player can reach, once done.
	var result := {}
	var _phase := 0
	var _i := 0
	var _found := {}
	# the scan of the ground and flora tiles
	var _under_oak := {}
	var _near_water := {}
	var _near_manzanita := {}
	var _near_starter_water := {}
	var _near_starter_manzanita := {}
	var _cells: Array[Vector2i] = []
	var _sources := PackedInt32Array()
	var _types := PackedInt32Array()
	var _flora_cells := {}
	# the walk out from the spawns (see ForageSpawner.reachable_cells)
	var _queue: Array[Vector2i] = []
	var _seen := {}
	## The region, and its walls and edge. They're solid like anything else, but
	## an area laid out round the one you're in has them off (World._set_solid),
	## and what this finds is kept for when you're there.
	var _region: Region
	var _walls: TileMapLayer

	func _init(owner_spawner: ForageSpawner) -> void:
		spawner = owner_spawner

	## Works on until done (true) or [param deadline] (ticks usec; -1 for
	## none) passes (false).
	func step(deadline: int) -> bool:
		while _phase < 6:
			if deadline >= 0 and Time.get_ticks_usec() >= deadline:
				return false
			match _phase:
				0:
					_start()
					_phase = 1
				1:
					_phase += 1 if _read_ground(deadline) else 0
				2:
					_read_flora()
					_phase = 3
					_i = 0
				3:
					_phase += 1 if _sort_cells(deadline) else 0
				4:
					_start_walk()
					_phase = 5
				5:
					if _walk(deadline):
						_finish()
						_phase = 6
		return true

	func _over(deadline: int, count: int) -> bool:
		return deadline >= 0 and count & 31 == 0 and Time.get_ticks_usec() >= deadline

	func _start() -> void:
		var oak_cells := {}
		for oak: Node2D in spawner.get_tree().get_nodes_in_group("black_oak"):
			if spawner.is_ancestor_of(oak) or spawner.get_parent().is_ancestor_of(oak):
				oak_cells[spawner.world_to_cell(oak.global_position)] = true
		if spawner.oak_canopy:
			for cell in spawner.oak_canopy.get_used_cells():
				oak_cells[cell] = true
		# Cells within reach of an oak, of water, and of manzanita, marked once
		# from each source cell instead of searched around every ground cell.
		for oak_cell: Vector2i in oak_cells:
			for dy in range(0, OAK_REACH + 1):
				for dx in range(-OAK_REACH, OAK_REACH + 1):
					_under_oak[oak_cell + Vector2i(dx, dy)] = true
		# Read each ground tile once; the second pass reuses these.
		_cells = spawner.ground.get_used_cells()
		_sources.resize(_cells.size())
		_types.resize(_cells.size())
		_i = 0

	func _read_ground(deadline: int) -> bool:
		var ground := spawner.ground
		while _i < _cells.size():
			if _over(deadline, _i):
				return false
			var cell := _cells[_i]
			var coords := ground.get_cell_atlas_coords(cell)
			var source := ground.get_cell_source_id(cell)
			_sources[_i] = source
			_types[_i] = coords.y
			if source == SOURCE_TERRAIN and coords.y in WATER_TERRAIN:
				ForageSpawner._mark_around(_near_water, cell)
			# Like _touches_tile(), these match the atlas coords from any source.
			if coords == WATER_TILE:
				ForageSpawner._mark_around(_near_starter_water, cell)
			elif coords == MANZANITA_TILE:
				ForageSpawner._mark_around(_near_starter_manzanita, cell)
			_i += 1
		return true

	func _read_flora() -> void:
		var flora := spawner.flora
		if flora:
			var manzanita := Terrain.frame_coords(Terrain.Flora.MANZANITA)
			for cell in flora.get_used_cells():
				_flora_cells[cell] = true
				if flora.get_cell_source_id(cell) == SOURCE_FLORA and flora.get_cell_atlas_coords(cell) == manzanita:
					ForageSpawner._mark_around(_near_manzanita, cell)

	func _sort_cells(deadline: int) -> bool:
		var ground := spawner.ground
		while _i < _cells.size():
			if _over(deadline, _i):
				return false
			var i := _i
			_i += 1
			var cell := _cells[i]
			var source := _sources[i]
			if source == SOURCE_TERRAIN:
				var type := _types[i]
				if type not in NATURAL_TERRAIN or _flora_cells.has(cell):
					continue
				if type in MEADOW_TERRAIN:
					spawner._add(_found, ItemData.Habitat.MEADOW, cell)
				if type == Terrain.SCRUB or _near_manzanita.has(cell):
					spawner._add(_found, ItemData.Habitat.CHAPARRAL, cell)
				if _near_water.has(cell):
					spawner._add(_found, ItemData.Habitat.RIVERSIDE, cell)
				if type in FOREST_TERRAIN:
					spawner._add(_found, ItemData.Habitat.FOREST, cell)
				if type in HIGH_TERRAIN:
					spawner._add(_found, ItemData.Habitat.HIGH_COUNTRY, cell)
			elif source == SOURCE_STARTER:
				var data := ground.get_cell_tile_data(cell)
				if data == null or not data.get_custom_data("open_ground"):
					continue
				spawner._add(_found, ItemData.Habitat.MEADOW, cell)
				if _near_starter_manzanita.has(cell):
					spawner._add(_found, ItemData.Habitat.CHAPARRAL, cell)
				if _near_starter_water.has(cell):
					spawner._add(_found, ItemData.Habitat.RIVERSIDE, cell)
			else:
				continue
			if _under_oak.has(cell):
				spawner._add(_found, ItemData.Habitat.OAK_WOODLAND, cell)
		return true

	func _start_walk() -> void:
		var region := spawner._region()
		if region == null:
			return
		_region = region
		for walls_path in ["Blocker", "Map/Blocker"]:
			if region.has_node(walls_path):
				_walls = region.get_node(walls_path) as TileMapLayer
		var ground := spawner.ground
		for parent_path in ["Markers", "Map/Spawns", "Spawns"]:
			var parent := region.get_node_or_null(parent_path)
			if parent == null:
				continue
			for spawn in parent.get_children():
				if not spawn is Node2D:
					continue
				var cell := spawner.world_to_cell((spawn as Node2D).global_position)
				# a spawn can sit on a doorstep or a road's edge: start from the
				# nearest open cell beside it
				for start: Vector2i in [cell, cell + Vector2i.DOWN, cell + Vector2i.UP, cell + Vector2i.LEFT, cell + Vector2i.RIGHT]:
					if not _seen.has(start) and ground.get_cell_source_id(start) != -1 and _is_open(start):
						_seen[start] = true
						_queue.append(start)
						break

	func _walk(deadline: int) -> bool:
		var ground := spawner.ground
		var count := 0
		while not _queue.is_empty():
			count += 1
			if _over(deadline, count):
				return false
			var at: Vector2i = _queue.pop_back()
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next := at + step
				if _seen.has(next) or ground.get_cell_source_id(next) == -1:
					continue
				_seen[next] = true
				if _is_open(next):
					_queue.append(next)
				else:
					_seen[next] = false
		return true

	## Can the player stand on [param cell], as far as the region itself goes?
	## (Where two maps overlap, the edge of the one next door is no part of it.)
	func _is_open(cell: Vector2i) -> bool:
		return (_walls == null or _walls.get_cell_source_id(cell) == -1) and spawner._is_unblocked(cell, _region)

	## [member result]: the habitats, with only the cells the player can
	## walk to from one of the region's spawns. A far riverbank with no
	## bridge (El Portal's south shore) or ground walled in by cliffs still
	## has habitat, but forage and press-book plants there would glint where
	## nobody can reach them. (No spawns to start from: all of them.)
	func _finish() -> void:
		if _seen.is_empty():
			result = _found
			return
		for habitat: int in _found:
			result[habitat] = (_found[habitat] as Array).filter(func(cell: Vector2i) -> bool: return _seen.get(cell, false))


## The ground cells the player can walk to from the region's spawns (open
## cells joined side by side), or {} if the region has no spawns to start from.
func reachable_cells() -> Dictionary:
	var scan := HabitatScan.new(self)
	scan._start_walk()
	scan._walk(-1)
	var out := {}
	for cell: Vector2i in scan._seen:
		if scan._seen[cell]:
			out[cell] = true
	return out


func _region() -> Region:
	var node := get_parent()
	while node != null and not node is Region:
		node = node.get_parent()
	return node as Region


## Marks [param cell] and its eight neighbours in [param cells].
static func _mark_around(cells: Dictionary, cell: Vector2i) -> void:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			cells[cell + Vector2i(dx, dy)] = true


## Nothing solid (a tree trunk, rock, sign, or building) is on this cell, and
## the player could stand on it: a body the player's size fits at its middle.
## (A bare point test let forage land in a slot by a cliff foot too narrow to
## walk into, out of reach: walk_everywhere_test found El Portal's and Tunnel
## View's.) With [param own], only what belongs to that region counts.
func _is_unblocked(cell: Vector2i, own: Region = null) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _body_shape()
	query.transform = Transform2D(0.0, ground.to_global(ground.map_to_local(cell)))
	query.collision_mask = 1
	var space := get_world_2d().direct_space_state
	var hits := space.intersect_shape(query, 1)
	if hits.is_empty() or own == null or own.is_ancestor_of(hits[0].collider):
		return hits.is_empty()
	for hit: Dictionary in space.intersect_shape(query, 16):
		if own.is_ancestor_of(hit.collider):
			return false
	return true


## The player's body (scenes/player/player.tscn's Collision, 20 x 12).
static var _body: RectangleShape2D


static func _body_shape() -> RectangleShape2D:
	if _body == null:
		_body = RectangleShape2D.new()
		_body.size = Vector2(20, 12)
	return _body


func _touches_tile(cell: Vector2i, atlas_coords: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if ground.get_cell_atlas_coords(cell + Vector2i(dx, dy)) == atlas_coords:
				return true
	return false


func _add(result: Dictionary, habitat: ItemData.Habitat, cell: Vector2i) -> void:
	if not result.has(habitat):
		result[habitat] = []
	result[habitat].append(cell)


static func _today() -> int:
	return ((GameClock.year - 1) * 4 + GameClock.season) * GameClock.DAYS_PER_SEASON + GameClock.day


func save_data() -> Dictionary:
	var items := []
	for child: Forageable in get_children():
		items.append({"id": child.item.id, "x": child.cell.x, "y": child.cell.y})
	return {"items": items, "day": spawned_day}


func load_data(data: Dictionary) -> void:
	clear()
	spawned_day = int(data.get("day", _today()))
	for saved: Dictionary in data.get("items", []):
		spawn(str(saved.id), Vector2i(int(saved.x), int(saved.y)))
