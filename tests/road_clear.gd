class_name RoadClear
extends RefCounted
## Finds things standing on a road or a paved bike path (and in a play area, see in_courts()): a sign, bench, lamp,
## table, wall, tree, rock or person whose foot (the bottom of its picture) is on the painted asphalt (the lanes, the
## yellow centre line or the white edge line) of an outdoor area. Used by
## tests/road_clear_test.gd and by tools/roads/road_clear.tscn, which plans a
## move to the roadside for tools/flora/clear_spots.py.
##
## It reads the painted ground (GroundArt), not the tile grid: the painter
## traces each road and draws it at a steady width, so the asphalt you see
## and the road tiles differ by a few pixels along every edge. A pixel counts
## as road when it is asphalt, lane-line yellow or edge-line white and the
## tile grid has a road tile within a tile of it (so a grey granite slab or a
## parking lot doesn't count). The bike paths are painted from lines of their
## own (BikePaths), which say where their asphalt is.

const Terrain = preload("res://scripts/world/terrain.gd")

## The share of a thing's footprint that may be on the road.
const ON_ROAD := 0.2
## The footprint: up to this far either side of the foot, this tall above it
## and this far below it.
const HALF_MOST := 12
const ABOVE := 4
const BELOW := 2
## Things meant to stand on a road: vehicles, gates across it, the arches
## and the rock it runs under, an entrance kiosk between the lanes, the
## lights drawn over it at night. Matched against picture file names and
## node names (lower case).
const MEANT := ["car_", "_car", "cars", "bus_", "_bus", "shuttle_bus", "truck", "van_", "_van", "jeep",
	"tram", "vehicle", "road_gate", "wintergate", "entrance_sign", "entrancearch", "arch_rock", "archrock",
	"entrance_station", "kiosk", "road_bridge", "glow", "light_pool", "crosswalk", "traffic_cone", "plow", "puddle"]

static var _art := {}


## Lays the story over [param region] (in the tree) the way the game does on
## arrival: the overlays, and the trailhead signs Trailheads puts down.
static func dress(region: Region) -> void:
	StoryContent.attach(region)
	var heads := region.get_tree().root.get_node_or_null("Trailheads")
	if heads:
		heads.call("_place_signs", region)


## The play areas of [param region] nothing should stand in: each
## volleyball court's raked ground.
static func courts(region: Node) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for n: Node in region.find_children("*", "Node2D", true, false):
		if n is VolleyballCourt:
			var at := HiddenSpots.pos_in(n, region).origin
			out.append(Rect2(at - VolleyballCourt.RAKED / 2.0, VolleyballCourt.RAKED))
	return out


## The things standing in a play area of [param region] (people, who play
## there, left out): {node, foot, tex, half} for each.
static func in_courts(region: Node) -> Array:
	var found := []
	var rects := courts(region)
	if rects.is_empty():
		return found
	for it: Array in standing(region):
		var node: Node = it[0]
		if node is NPC or node is VolleyballCourt or _inside_court(node):
			continue
		for r: Rect2 in rects:
			if r.has_point(it[1]):
				found.append({"node": node, "foot": it[1], "share": 1.0, "tex": it[3], "half": it[2]})
				break
	return found


static func _inside_court(node: Node) -> bool:
	var n := node.get_parent()
	while n:
		if n is VolleyballCourt:
			return true
		n = n.get_parent()
	return false


## True if a thing [param half] wide standing at [param at] would block a
## road (any of its footprint on the asphalt) or a play area.
static func blocks(region: Node, g: Dictionary, at: Vector2, half: int) -> bool:
	if not g.is_empty() and share(g, at, half) > 0.0:
		return true
	for r: Rect2 in courts(region):
		if r.grow(half).has_point(at):
			return true
	return false


## The painted ground of [param region] and its tile grid, or {} if it
## has no road or bike path.
static func ground_of(region: Node) -> Dictionary:
	var ground: TileMapLayer = region.get_ground() if region.has_method("get_ground") else null
	var art := region.get_node_or_null("GroundArt") as Sprite2D
	if ground == null or art == null or art.texture == null:
		return {}
	var id := str(region.get("region_id"))
	var any := BikePaths.has(id)
	for c in ground.get_used_cells():
		if ground.get_cell_atlas_coords(c).y == Terrain.ROAD:
			any = true
			break
	if not any:
		return {}
	var key := art.texture.resource_path
	if not _art.has(key):
		var img := art.texture.get_image()
		if img.is_compressed():
			img.decompress()
		_art.clear()
		_art[key] = img
	var at := HiddenSpots.pos_in(art, region)
	return {"id": id, "ground": ground, "img": _art[key], "art": at.affine_inverse(), "to_ground": ground.global_transform.affine_inverse() * region.global_transform}


## True if the paint at [param p] (region pixels) is road you'd drive on, or
## bike path.
static func is_road(g: Dictionary, p: Vector2) -> bool:
	if not BikePaths.at(g["id"], p).is_empty():
		return true
	var img: Image = g["img"]
	var q: Vector2 = g["art"] * p
	var x := int(floor(q.x))
	var y := int(floor(q.y))
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return false
	var c := img.get_pixel(x, y)
	if not road_paint(c):
		return false
	# the edge line runs on the asphalt; sunlit granite as pale lies off it
	if c.b8 > 95 and (c.r8 + c.g8 + c.b8) / 3.0 >= 185.0 and not _by_asphalt(img, x, y):
		return false
	var ground: TileMapLayer = g["ground"]
	var cell := ground.local_to_map(g["to_ground"] * p)
	var own := ground.get_cell_atlas_coords(cell).y if ground.get_cell_source_id(cell) >= 0 else -1
	if own == Terrain.PARKING:
		return false
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var near := cell + Vector2i(dx, dy)
			if ground.get_cell_source_id(near) >= 0 and ground.get_cell_atlas_coords(near).y == Terrain.ROAD:
				return true
	return false


## True if there is asphalt within a few pixels of a pixel of [param img].
static func _by_asphalt(img: Image, x: int, y: int) -> bool:
	for d: Vector2i in [Vector2i(0, 5), Vector2i(0, -5), Vector2i(5, 0), Vector2i(-5, 0)]:
		var q := Vector2i(x, y) + d
		if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height():
			var c := img.get_pixelv(q)
			if (c.r8 + c.g8 + c.b8) / 3.0 <= 95.0 and road_paint(c):
				return true
	return false


## True if [param c] is asphalt, a yellow lane line or a white edge line.
static func road_paint(c: Color) -> bool:
	var r := c.r8
	var gg := c.g8
	var b := c.b8
	var hi := maxi(r, maxi(gg, b))
	var lo := mini(r, mini(gg, b))
	var mean := (r + gg + b) / 3.0
	if hi - lo <= 22 and b >= r - 2 and mean >= 30.0 and mean <= 95.0:
		return true  # asphalt
	if r >= 170 and gg >= 120 and gg <= 195 and b <= 95 and r - b >= 100:
		return true  # yellow line
	if mean >= 185.0 and hi - lo <= 30 and b <= r:
		return true  # white edge line (warm white; snow and slab are cooler)
	return false


## How much of a footprint [param half] wide either side of [param foot] is
## on the road, 0..1.
static func share(g: Dictionary, foot: Vector2, half: int) -> float:
	var n := 0
	var on := 0
	for y in range(-ABOVE, BELOW + 1):
		for x in range(-half, half + 1):
			n += 1
			if is_road(g, foot + Vector2(x, y)):
				on += 1
	return float(on) / n


## True if [param node] (with picture [param tex]) is meant to stand on a road.
static func meant(node: Node, tex: String) -> bool:
	var name := (str(node.name) + " " + tex).to_lower()
	for m: String in MEANT:
		if name.contains(m):
			return true
	return false


## The things standing in [param region]: [item, foot (region pixels),
## half footprint width, picture file] for each. An item is what the map
## sorts by height (a child of a sorting parent) and draws something or can
## be used; people walking about and animals aren't counted.
static func standing(region: Node) -> Array:
	var out := []
	var seen := {}
	for n: Node in region.find_children("*", "Node2D", true, false):
		var p := n.get_parent()
		if not (p is CanvasItem and (p as CanvasItem).y_sort_enabled):
			continue
		if n is TileMapLayer or n is Traveler or n.name == "GroundArt" or (n as CanvasItem).y_sort_enabled:
			continue
		if n is CanvasItem and n.is_inside_tree() and not (n as CanvasItem).is_visible_in_tree():
			continue
		if not (n as CanvasItem).visible:
			continue
		var cls := str(n.get_script().get_global_name()) if n.get_script() else ""
		if cls in ["Critters", "Animal", "Bird", "Critter", "Fish"] or n is AnimatedSprite2D and cls == "":
			continue
		var s := _picture(n)
		if s == null and not n.has_method("interact"):
			continue
		var tex := s.texture.resource_path.get_file() if s and s.texture else ""
		var half := 6
		var foot := HiddenSpots.pos_in(n, region).origin
		if not foot.is_finite():
			continue
		if s and s.texture:
			# where the picture meets the ground: the middle of its lowest
			# opaque row (a node's own spot can sit a tile below that)
			var drawn := PropFeet.drawn_rect(s)
			if drawn.size.y > 0.0:
				var t := HiddenSpots.pos_in(s, region)
				foot = t * Vector2(drawn.get_center().x, drawn.end.y - 1.0)
				half = clampi(int(drawn.size.x * absf(s.scale.x) / 2.0), 3, HALF_MOST)
		seen[n] = true
		out.append([n, foot, half, tex])
	# people stand at their spot plus their offset
	for s: Array in HiddenSpots.spots(region):
		if not seen.has(s[0]):
			out.append([s[0], s[1], 5, ""])
	return out


## The node's own picture: itself, or the first Sprite2D under it.
static func _picture(n: Node) -> Sprite2D:
	if n is Sprite2D:
		return n
	for c in n.find_children("*", "Sprite2D", true, false):
		if (c as Sprite2D).visible and (c as Sprite2D).texture:
			return c
	return null


## The things on a road in [param region]: {node, foot, share, tex} for
## each, leaving out what's meant to be there.
static func on_road(region: Node) -> Array:
	var g := ground_of(region)
	if g.is_empty():
		return []
	var found := []
	for it: Array in standing(region):
		var node: Node = it[0]
		if meant(node, it[3]):
			continue
		var sh := share(g, it[1], it[2])
		if sh > ON_ROAD:
			found.append({"node": node, "foot": it[1], "share": sh, "tex": it[3], "half": it[2]})
	return found
