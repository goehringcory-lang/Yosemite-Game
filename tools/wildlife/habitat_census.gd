extends SceneTree
## Counts the ground each outdoor area is made of and the trees that stand
## on it, so the animals of scripts/world/critters.gd can be given the
## habitat that's really there (a pika wants talus, a dipper fast water, a
## white-headed woodpecker big pines):
##
##   godot --headless --path . -s res://tools/wildlife/habitat_census.gd
##   CENSUS_REGIONS=vogelsang,may_lake godot --headless --path . -s res://tools/wildlife/habitat_census.gd
##
## Prints one line per area: the share of each kind of ground (of
## Terrain.NAMES) over 1%, then the count of each kind of tree.

const Terrain := preload("res://scripts/world/terrain.gd")
const FLORA_NAMES := ["ponderosa", "incense_cedar", "black_oak", "white_fir", "dogwood", "snag", "red_fir", "jeffrey_pine",
	"lodgepole", "whitebark", "hemlock", "gray_pine", "live_oak", "manzanita", "shrub", "sequoia", "sugar_pine", "boulder", "erratic"]


func _init() -> void:
	var only := OS.get_environment("CENSUS_REGIONS")
	var ids: Array = []
	if only != "":
		ids = Array(only.split(","))
	else:
		for file in DirAccess.get_files_at("res://scenes/regions"):
			if file.ends_with(".tscn"):
				ids.append(file.trim_suffix(".tscn"))
	ids.sort()
	for id: String in ids:
		var scene := load("res://scenes/regions/%s.tscn" % id) as PackedScene
		if scene == null:
			continue
		var region := scene.instantiate()
		var ground: TileMapLayer = region.get_node_or_null("Map/Ground")
		if ground == null:
			ground = region.get_node_or_null("Ground")
		if ground == null or region.get("indoors"):
			region.free()
			continue
		var counts := {}
		var total := 0
		for cell in ground.get_used_cells():
			if ground.get_cell_source_id(cell) != 1:
				continue
			var kind := ground.get_cell_atlas_coords(cell).y
			counts[kind] = int(counts.get(kind, 0)) + 1
			total += 1
		var parts := PackedStringArray()
		for kind: int in counts:
			var share: float = 100.0 * float(counts[kind]) / maxi(total, 1)
			if share >= 1.0 and kind < Terrain.NAMES.size():
				parts.append("%s %d%%" % [Terrain.NAMES[kind], roundi(share)])
		var flora: TileMapLayer = region.get_node_or_null("Map/Flora")
		if flora == null:
			flora = region.get_node_or_null("Flora")
		var trees := {}
		if flora:
			for cell in flora.get_used_cells():
				var at := flora.get_cell_atlas_coords(cell)
				var kind := at.y * Terrain.FLORA_COLUMNS + at.x
				trees[kind] = int(trees.get(kind, 0)) + 1
		var tree_parts := PackedStringArray()
		for kind: int in trees:
			if kind < FLORA_NAMES.size():
				tree_parts.append("%s %d" % [FLORA_NAMES[kind], trees[kind]])
		print("%s: %s | %s" % [id, ", ".join(parts), ", ".join(tree_parts)])
		region.free()
	quit()
