class_name Seam
extends RefCounted
## Where two outdoor regions meet at a road or trail that runs off the edge
## of one map and onto the edge of the next, like Northside Drive from
## Yosemite Village into Leidig Meadow. World lays the next region beside
## this one at the seam, so the player walks across without a fade.
##
## A seam is one RegionExit on a map edge whose target spawn sits on the
## facing edge of the next region. Exits that take clock time (long trails
## and drives) or keep hours (shop doors) aren't seams: they still fade.

## How far the next map slides along the edge at each seam so the painted
## road meets itself, measured by tools/seams/measure_seams.tscn:
## {region id: {exit name: pixels}}.
const NUDGES_PATH := "res://data/park/seam_nudges.json"
static var _nudges = null
## More nudges, a file per region: data/park/seam_nudges/<region id>.json,
## {exit name: pixels}. An exit in both uses its region's own file.
const NUDGES_DIR := "res://data/park/seam_nudges/"
static var _own_nudges := {}

## An exit or spawn this close to a map edge is on that edge.
const EXIT_SLACK := 48.0
const SPAWN_SLACK := 160.0

## The exit in the region the player is in.
var exit: RegionExit
## The region it leads to, and where that region sits in this one's
## coordinates when the two are laid side by side.
var neighbor: Region
var offset := Vector2.ZERO
## The edge of this region the seam is on: (-1, 0) west, (1, 0) east,
## (0, -1) north, (0, 1) south.
var side := Vector2i.ZERO
## Where the exit meets the edge, in this region's coordinates.
var point := Vector2.ZERO
## The blocker cells taken out of the two maps' rims while the seam is open:
## [TileMapLayer, cell, source, atlas coords, alternative].
var _opened: Array = []
## The two regions whose grounds blend while the seam is open.
var _blended_a: Region
var _blended_b: Region
## The two overlooks' far-view materials linked across this seam (see
## link_vistas), unlinked when it closes.
var _linked: Array[ShaderMaterial] = []
## The cliff wall paintings thinned out over the seam's band while it is
## open: [Sprite2D, its own material, whether it was lit] (see _blend_walls).
var _walls: Array = []
## The far paintings hung past a map's edge (backdrop_unlit.gdshader) kept off
## the other map while the seam is open: [Sprite2D, its own material].
var _hung: Array = []

## The two maps overlap by this many pixels at a seam, and their painted
## grounds blend across the overlap (see seasonal_ground.gdshader).
const OVERLAP := 64.0
## A cliff wall painting thins out over the band like the ground under it.
## The group the far paintings hung past a map's edge are in (see _hide_hung).
const HUNG_GROUP := "hung_painting"
const WALL_SHADER := preload("res://assets/shaders/seam_wall.gdshader")

## Each map is ringed by blocker cells just past its edge. Across a seam
## they are taken out all along the stretch of edge the two maps share (see
## span), so you can wander over a meadow or along a riverbank into the next
## area, not only walk the road. At least this many pixels either side of the
## road are always open.
const CORRIDOR := 192.0
## Where one edge meets two regions (the Village's west edge meets Leidig
## Meadow and Four Mile), each seam's stretch stops this far short of the
## point halfway between their roads, and the rim between stays a hedge.
const SPLIT_GAP := 96.0

## The stretch of the edge that is open while the seam is: from x to y along
## the edge (y for an east or west edge, x for a north or south one), in this
## region's coordinates.
var span := Vector2.ZERO


## Every RegionExit in [param region], looked for once (it takes 1 to 3 ms in
## an area of a thousand things) and kept on it: exits come with an area and
## stay in it.
static func exits_in(region: Region) -> Array:
	if not region.has_meta("exits"):
		region.set_meta("exits", region.find_children("*", "RegionExit", true, false))
	return (region.get_meta("exits") as Array).filter(is_instance_valid)


## The exits in [param region] that could be seams, before the regions they
## lead to are loaded: the walking exits on a map edge.
static func candidates(region: Region) -> Array[RegionExit]:
	var exits: Array[RegionExit] = []
	if region.indoors:
		return exits
	var bounds := region.get_bounds()
	for exit: RegionExit in exits_in(region):
		if exit.target_region == "" or exit.minutes > 0 or exit.open_hour != 0 or exit.close_hour != 24:
			continue
		if _side_of(bounds, region.to_local(exit.global_position), EXIT_SLACK) != Vector2i.ZERO:
			exits.append(exit)
	return exits


## The seam from [param region] through [param exit] into [param neighbor],
## or null if the two maps don't meet edge to edge there. [param nudged]
## slides the neighbor by the measured nudge (see NUDGES_PATH), and where both
## are in the ValleyAtlas, unless [param placed] is false, puts it where the
## atlas does.
static func make(region: Region, exit: RegionExit, neighbor: Region, nudged := true, placed := true) -> Seam:
	if neighbor.indoors:
		return null
	var bounds := region.get_bounds()
	var exit_at := region.to_local(exit.global_position)
	var side := _side_of(bounds, exit_at, EXIT_SLACK)
	var landing := _landing(region, exit, neighbor, -side)
	if side == Vector2i.ZERO or landing == Vector2.INF:
		return null
	var seam := Seam.new()
	seam.exit = exit
	seam.neighbor = neighbor
	seam.side = side
	seam.point = _onto_edge(bounds, exit_at, side)
	seam.offset = seam.point - _onto_edge(neighbor.get_bounds(), landing, -side)
	if nudged:
		seam.offset += Vector2(absf(side.y), absf(side.x)) * nudge(region.region_id, exit.name)
		seam.offset -= Vector2(side) * OVERLAP
		# Both in the atlas: it says where, so every way round a loop of
		# seams agrees, and the areas laid out together tile (ValleyAtlas).
		var at := ValleyAtlas.delta(region.region_id, neighbor.region_id) if placed else Vector2.INF
		if at != Vector2.INF:
			seam.offset = at
	seam.span = seam._shared_span(region, bounds)
	return seam


## The seam along the whole edge [param region] and [param neighbor] share,
## both placed in the ValleyAtlas and lying side by side there, with no road
## between them: a riverbank, a meadow running on. Null if they don't.
## [member exit] is left null (no exit marks the way); the stretch they share
## is open (span), and the seam's point is its middle.
static func beside(region: Region, neighbor: Region) -> Seam:
	if neighbor.indoors or region.indoors:
		return null
	var at := ValleyAtlas.delta(region.region_id, neighbor.region_id)
	if at == Vector2.INF:
		return null
	var bounds := region.get_bounds()
	var theirs := neighbor.get_bounds()
	theirs.position += at
	var side := side_beside(bounds, theirs)
	if side == Vector2i.ZERO:
		return null
	var seam := Seam.new()
	seam.neighbor = neighbor
	seam.offset = at
	seam.side = side
	var axis := 0 if side.y != 0 else 1
	var lo := maxf(bounds.position[axis], theirs.position[axis])
	var hi := minf(bounds.end[axis], theirs.end[axis])
	var middle := (lo + hi) * 0.5
	seam.point = _onto_edge(bounds, Vector2(middle, middle), side)
	seam.span = Vector2(lo, hi)
	return seam


## Which edge of [param bounds] [param other] lies beside (sharing a stretch
## of it, no further off it than a seam's overlap and a little), or ZERO.
static func side_beside(bounds: Rect2, other: Rect2) -> Vector2i:
	var slack := OVERLAP + 32.0
	var shares_y := minf(bounds.end.y, other.end.y) - maxf(bounds.position.y, other.position.y) > slack
	var shares_x := minf(bounds.end.x, other.end.x) - maxf(bounds.position.x, other.position.x) > slack
	if shares_y and absf(other.end.x - bounds.position.x) <= slack:
		return Vector2i.LEFT
	if shares_y and absf(other.position.x - bounds.end.x) <= slack:
		return Vector2i.RIGHT
	if shares_x and absf(other.end.y - bounds.position.y) <= slack:
		return Vector2i.UP
	if shares_x and absf(other.position.y - bounds.end.y) <= slack:
		return Vector2i.DOWN
	return Vector2i.ZERO


## How far along the edge [param pos] is: y on an east or west edge, x on a
## north or south one.
func _along(pos: Vector2) -> float:
	return pos.y if side.x != 0 else pos.x


## The stretch of edge both maps cover, cut short where the edge also meets
## another region by another road (see SPLIT_GAP), and never less than the
## road's own CORRIDOR.
func _shared_span(region: Region, bounds: Rect2) -> Vector2:
	var nb := neighbor_bounds()
	var axis := 1 if side.x != 0 else 0
	var lo := maxf(bounds.position[axis], nb.position[axis])
	var hi := minf(bounds.end[axis], nb.end[axis])
	var mine := _along(point)
	# Other roads off this edge, and off the neighbor's facing edge, in this
	# region's coordinates.
	var others: Array[float] = []
	var targets: Array[String] = []
	for other in candidates(region):
		var at := region.to_local(other.global_position)
		if other != exit and other.target_region != exit.target_region and _side_of(bounds, at, EXIT_SLACK) == side:
			others.append(_along(at))
			targets.append(other.target_region)
	var theirs_bounds := neighbor.get_bounds()
	for other in candidates(neighbor):
		var at := neighbor.to_local(other.global_position)
		if other.target_region != region.region_id and _side_of(theirs_bounds, at, EXIT_SLACK) == -side:
			others.append(_along(at + offset))
			targets.append(other.target_region)
	var placed := ValleyAtlas.has(region.region_id) and ValleyAtlas.has(neighbor.region_id)
	for i in others.size():
		var theirs := others[i]
		# Both areas off this edge placed in the ValleyAtlas: their maps
		# meet without overlapping more than a seam's overlap, so the
		# stretches meet where the further one starts, with the edge open
		# all the way along (a riverbank between two roads).
		if placed and ValleyAtlas.has(targets[i]):
			var at := ValleyAtlas.rect_in(region.region_id, targets[i])
			if theirs > mine:
				hi = minf(hi, at.position[axis])
			continue
		var middle := (mine + theirs) * 0.5
		if theirs > mine:
			hi = minf(hi, middle - SPLIT_GAP)
		else:
			lo = maxf(lo, middle + SPLIT_GAP)
	lo = minf(lo, mine - CORRIDOR)
	hi = maxf(hi, mine + CORRIDOR)
	return Vector2(maxf(lo, maxf(bounds.position[axis], nb.position[axis])), minf(hi, minf(bounds.end[axis], nb.end[axis])))


## How far [param pos] (in this region's coordinates) is from the open
## stretch of the edge.
func gap_to(pos: Vector2) -> float:
	var on_edge := point
	var along := clampf(_along(pos), span.x, span.y)
	if side.x != 0:
		on_edge.y = along
	else:
		on_edge.x = along
	return pos.distance_to(on_edge)


## How far [param pos] is from the edge of [param bounds] that [param exit_at]
## sits on, as the crow flies to the edge's line: a rough guide, before the
## region past it is loaded, to whether its seam might be near.
static func edge_gap(bounds: Rect2, exit_at: Vector2, pos: Vector2) -> float:
	match _side_of(bounds, exit_at, EXIT_SLACK):
		Vector2i.LEFT: return absf(pos.x - bounds.position.x)
		Vector2i.RIGHT: return absf(bounds.end.x - pos.x)
		Vector2i.UP: return absf(pos.y - bounds.position.y)
		Vector2i.DOWN: return absf(bounds.end.y - pos.y)
	return INF


## The measured slide along the edge for [param region]'s [param exit_name].
static func nudge(region_id: String, exit_name: String) -> float:
	if _nudges == null:
		_nudges = {}
		if FileAccess.file_exists(NUDGES_PATH):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(NUDGES_PATH))
			if parsed is Dictionary:
				_nudges = parsed
	if not _own_nudges.has(region_id):
		# A region's own file (data/park/seam_nudges/<id>.json), so threads
		# adding seams in different areas don't all edit the one file.
		var own := NUDGES_DIR + region_id + ".json"
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(own)) if FileAccess.file_exists(own) else null
		_own_nudges[region_id] = parsed if parsed is Dictionary else {}
	var mine: Dictionary = _own_nudges[region_id]
	if mine.has(exit_name):
		return float(mine[exit_name])
	return float(_nudges.get(region_id, {}).get(exit_name, 0.0))


## Where the road comes in on [param neighbor]'s [param edge]: the exit's
## spawn if it's on that edge, or else the neighbor's own exit back along
## the road (some spawns sit well inside the next map, by a gate), or INF.
static func _landing(region: Region, exit: RegionExit, neighbor: Region, edge: Vector2i) -> Vector2:
	var nb := neighbor.get_bounds()
	var spawn := neighbor.get_spawn(exit.target_spawn)
	if spawn and _side_of(nb, neighbor.to_local(spawn.global_position), SPAWN_SLACK) == edge:
		return neighbor.to_local(spawn.global_position)
	for back: RegionExit in exits_in(neighbor):
		var at := neighbor.to_local(back.global_position)
		if back.target_region == region.region_id and back.minutes == 0 and _side_of(nb, at, EXIT_SLACK) == edge:
			return at
	return Vector2.INF


## The neighbor's playable area, in this region's coordinates.
func neighbor_bounds() -> Rect2:
	var rect := neighbor.get_bounds()
	rect.position += offset
	return rect


## Has a spot (in this region's coordinates) gone over the edge onto the
## neighbor's ground?
func is_across(pos: Vector2, bounds: Rect2) -> bool:
	if not neighbor_bounds().has_point(pos):
		return false
	match side:
		Vector2i.LEFT: return pos.x < bounds.position.x
		Vector2i.RIGHT: return pos.x >= bounds.end.x
		Vector2i.UP: return pos.y < bounds.position.y
	return pos.y >= bounds.end.y


## How far the two maps overlap: OVERLAP once nudged into place, measured
## from where the neighbor's edge sits against this one's.
func _overlap() -> float:
	var nb := neighbor_bounds()
	match side:
		Vector2i.LEFT: return nb.end.x - point.x
		Vector2i.RIGHT: return point.x - nb.position.x
		Vector2i.UP: return nb.end.y - point.y
	return point.y - nb.position.y


## Takes the rims out of both maps around the road (see CORRIDOR), and
## blends their painted grounds across the overlap.
func open(region: Region) -> void:
	close()
	_blend(region, point, side, neighbor_bounds(), point)
	var mine := region.get_bounds()
	mine.position -= offset
	_blend(neighbor, point - offset - Vector2(side) * _overlap(), -side, mine, point - offset)
	var shift := _along(offset)
	_hide_hung(region, _past(neighbor_bounds(), side))
	_hide_hung(neighbor, _past(mine, -side))
	_open_rim(region, point, side, neighbor_bounds(), span)
	_open_rim(neighbor, point - offset - Vector2(side) * _overlap(), -side, mine, span - Vector2(shift, shift))
	link_vistas(region)


## Puts the rims back and the grounds' edges as they were.
func close() -> void:
	for r in [_blended_a, _blended_b]:
		if is_instance_valid(r):
			for ground in _grounds(r):
				(ground.material as ShaderMaterial).set_shader_parameter("seam_on", false)
	_blended_a = null
	_blended_b = null
	for wall in _walls:
		var sprite := wall[0] as Sprite2D
		if is_instance_valid(sprite):
			sprite.material = wall[1]
			if wall[2]:
				sprite.set_meta("lit", true)
			elif wall[1] == null:
				LitSprites.attach_sprite(sprite)
	_walls.clear()
	for hung in _hung:
		if is_instance_valid(hung[0]):
			(hung[0] as Sprite2D).material = hung[1]
	_hung.clear()
	for mat in _linked:
		mat.set_shader_parameter("linked", 0.0)
	_linked.clear()
	for cell in _opened:
		var layer: TileMapLayer = cell[0]
		if is_instance_valid(layer):
			layer.set_cell(cell[1], cell[2], cell[3], cell[4])
	_opened.clear()


## Sets [param r]'s painted ground to blend over its [param edge] (whose
## point near the road is [param at]) into [param other]'s ground, in r's
## coordinates. [param origin] is the same spot for both maps.
func _blend(r: Region, at: Vector2, edge: Vector2i, other: Rect2, origin: Vector2) -> void:
	if _blended_a == null:
		_blended_a = r
	else:
		_blended_b = r
	var depth := _overlap()
	if depth <= 0.0:
		return
	var axis := 0 if edge.x != 0 else 1
	var inner := at - Vector2(edge) * depth
	for ground in _grounds(r):
		var mat := ground.material as ShaderMaterial
		var to_tex := func(p: Vector2) -> Vector2: return ground.to_local(r.to_global(p))
		var a: Vector2 = to_tex.call(at)
		var b: Vector2 = to_tex.call(inner)
		var lo: Vector2 = to_tex.call(other.position)
		var hi: Vector2 = to_tex.call(other.end)
		mat.set_shader_parameter("seam_on", true)
		mat.set_shader_parameter("seam_axis", axis)
		mat.set_shader_parameter("seam_band", Vector2(a.x, b.x) if axis == 0 else Vector2(a.y, b.y))
		mat.set_shader_parameter("seam_span", Vector2(lo.y, hi.y) if axis == 0 else Vector2(lo.x, hi.x))
		mat.set_shader_parameter("seam_origin", to_tex.call(origin))
		mat.set_shader_parameter("seam_flip", edge == Vector2i.RIGHT or edge == Vector2i.DOWN)
	_blend_walls(r, at, inner, other, origin, axis, edge)


## [param other] stretched endlessly along the edge on [param edge]: all
## that lies past that edge, from as deep as [param other] reaches back.
static func _past(other: Rect2, edge: Vector2i) -> Rect2:
	const FAR := 100000.0
	if edge.x != 0:
		return Rect2(other.position.x, -FAR, other.size.x, 2.0 * FAR)
	return Rect2(-FAR, other.position.y, 2.0 * FAR, other.size.y)


## Far paintings hung past [param r]'s map edge (May Lake's Mount Hoffmann,
## Tuolumne's skyline: Sprite2Ds drawn with backdrop_unlit.gdshader, in the
## group HUNG_GROUP) that
## reach over [param other] (past the edge the next map lies on, in r's
## coordinates) are kept off it while the seam is open, thinning out toward
## the edge, rather than hanging over the next map's ground as a slab of sky
## (or beside it over the woods). Put back in close().
func _hide_hung(r: Region, other: Rect2) -> void:
	if not r.is_inside_tree():
		return
	# tagged in their scenes, so this need not look through every prop
	for node in r.get_tree().get_nodes_in_group(HUNG_GROUP):
		var sprite := node as Sprite2D
		if sprite == null or not r.is_ancestor_of(sprite):
			continue
		var own := sprite.material as ShaderMaterial
		if sprite.texture == null or own == null or own.shader == null or not own.shader.resource_path.ends_with("backdrop_unlit.gdshader"):
			continue
		var to_r := r.get_global_transform().affine_inverse() * sprite.get_global_transform()
		var rect := to_r * Rect2(Vector2.ZERO if not sprite.centered else -sprite.texture.get_size() / 2.0, sprite.texture.get_size())
		if not rect.intersects(other):
			continue
		var to_sprite := to_r.affine_inverse()
		var a: Vector2 = to_sprite * other.position
		var b: Vector2 = to_sprite * other.end
		if sprite.centered:
			a += sprite.texture.get_size() / 2.0
			b += sprite.texture.get_size() / 2.0
		var mat := own.duplicate() as ShaderMaterial
		mat.set_shader_parameter("hide", Vector4(minf(a.x, b.x), minf(a.y, b.y), maxf(a.x, b.x), maxf(a.y, b.y)))
		mat.set_shader_parameter("hide_soft", OVERLAP)
		sprite.material = mat
		_hung.append([sprite, own])


## The cliff wall paintings of [param r] (Sprite2Ds named "...Wall", drawn
## over the top of its map) that reach into the seam's band thin out over it
## in the same torn patches as r's ground (see seam_wall.gdshader), so where the
## ground gives way to the next map's the wall does too, instead of its top
## lying over the next area along a ruled line (Merced Lake's wall at the
## foot of the Fletcher Creek trail). Put back as they were in close().
func _blend_walls(r: Region, at: Vector2, inner: Vector2, other: Rect2, origin: Vector2, axis: int, edge: Vector2i) -> void:
	var band := Rect2(at, Vector2.ZERO).expand(inner)
	for child in r.get_children():
		var wall := child as Sprite2D
		if wall == null or wall.texture == null or wall.centered or not String(wall.name).ends_with("Wall"):
			continue
		var rect := Rect2(wall.position, wall.texture.get_size() * wall.scale)
		# the band's whole length along the edge, to test against the wall
		var reach := band
		if axis == 0:
			reach = Rect2(Vector2(band.position.x, rect.position.y), Vector2(maxf(band.size.x, 1.0), rect.size.y))
		else:
			reach = Rect2(Vector2(rect.position.x, band.position.y), Vector2(rect.size.x, maxf(band.size.y, 1.0)))
		if not rect.intersects(reach):
			continue
		var own: Material = wall.material
		var lit := wall.has_meta("lit")
		var mat := ShaderMaterial.new()
		mat.shader = WALL_SHADER
		if own is ShaderMaterial:
			var normal = (own as ShaderMaterial).get_shader_parameter("normal_map")
			if normal:
				mat.set_shader_parameter("normal_map", normal)
		var to_tex := func(p: Vector2) -> Vector2: return wall.to_local(r.to_global(p))
		var a: Vector2 = to_tex.call(at)
		var b: Vector2 = to_tex.call(inner)
		var lo: Vector2 = to_tex.call(other.position)
		var hi: Vector2 = to_tex.call(other.end)
		mat.set_shader_parameter("seam_axis", axis)
		mat.set_shader_parameter("seam_band", Vector2(a.x, b.x) if axis == 0 else Vector2(a.y, b.y))
		mat.set_shader_parameter("seam_span", Vector2(lo.y, hi.y) if axis == 0 else Vector2(lo.x, hi.x))
		mat.set_shader_parameter("seam_origin", to_tex.call(origin))
		mat.set_shader_parameter("seam_flip", edge == Vector2i.RIGHT or edge == Vector2i.DOWN)
		# off the lit list while it wears this, so LitSprites leaves it be
		wall.remove_meta("lit")
		wall.material = mat
		_walls.append([wall, own, lit])


## Where both maps have an overlook showing the same far painting
## (assets/shaders/vista.gdshader), hands each the other's framing in its own
## pixels, so near the seam both slide between the two framings together
## and the sky reads as one picture across the two maps.
func link_vistas(region: Region) -> void:
	var mine := vista_material(region)
	var theirs := vista_material(neighbor)
	if mine == null or theirs == null or mine == theirs:
		return
	if mine.get_shader_parameter("painting") != theirs.get_shader_parameter("painting"):
		return
	# the neighbor's pixels are this region's less the offset
	_link(mine, theirs, offset, point, Vector2(side))
	_link(theirs, mine, -offset, point - offset, -Vector2(side))
	_linked = [mine, theirs]


static func _link(mat: ShaderMaterial, other: ShaderMaterial, other_at: Vector2, seam_at: Vector2, normal: Vector2) -> void:
	mat.set_shader_parameter("linked", 1.0)
	mat.set_shader_parameter("other_anchor", other.get_shader_parameter("anchor") + other_at)
	mat.set_shader_parameter("other_offset", other.get_shader_parameter("offset"))
	mat.set_shader_parameter("other_parallax", other.get_shader_parameter("parallax"))
	mat.set_shader_parameter("seam_point", seam_at)
	mat.set_shader_parameter("seam_normal", normal)


## The far-view material of [param r]'s overlook, or null if it has none.
static func vista_material(r: Region) -> ShaderMaterial:
	for child in r.get_children():
		var sprite := child as Sprite2D
		if sprite and sprite.material is ShaderMaterial:
			var shader := (sprite.material as ShaderMaterial).shader
			if shader and shader.resource_path.ends_with("vista.gdshader"):
				return sprite.material
	return null


## The painted grounds of [param r] that take the seasonal ground shader.
static func _grounds(r: Region) -> Array[Sprite2D]:
	var found: Array[Sprite2D] = []
	for ground_name in ["GroundArt", "GroundPainting"]:
		var ground := r.get_node_or_null(ground_name) as Sprite2D
		if ground and ground.material is ShaderMaterial and (ground.material as ShaderMaterial).shader.resource_path.ends_with("seasonal_ground.gdshader"):
			found.append(ground)
	return found


## Takes out [param r]'s rim cells on [param edge] (through [param at]) from
## [param stretch].x to .y along it that stand on [param other]'s ground, in
## r's coordinates.
func _open_rim(r: Region, at: Vector2, edge: Vector2i, other: Rect2, stretch: Vector2) -> void:
	var layer := r.get_node_or_null("Blocker") as TileMapLayer
	if r.map:
		layer = r.map.get_node_or_null("Blocker") as TileMapLayer
	if layer == null:
		return
	var bounds := r.get_bounds()
	var along := Vector2(absf(edge.y), absf(edge.x))
	var tile := Vector2(layer.tile_set.tile_size)
	var step_px := tile.dot(along)
	var start := at - along * at.dot(along) + along * stretch.x
	var steps := ceili((stretch.y - stretch.x) / step_px)
	for depth in 2:
		for step in range(0, steps + 1):
			var spot := start + along * step_px * step + Vector2(edge) * tile * (depth + 0.5)
			var cell := layer.local_to_map(layer.to_local(r.to_global(spot)))
			var source := layer.get_cell_source_id(cell)
			var middle := r.to_local(layer.to_global(layer.map_to_local(cell)))
			if source == -1 or bounds.has_point(middle) or not other.has_point(middle):
				continue
			_opened.append([layer, cell, source, layer.get_cell_atlas_coords(cell), layer.get_cell_alternative_tile(cell)])
			layer.erase_cell(cell)


## The same seam seen from the other side, once the player has crossed.
func reversed(region: Region) -> Seam:
	var back := Seam.new()
	back.neighbor = region
	back.offset = -offset
	back.side = -side
	# the neighbor's own edge, OVERLAP back from this one's
	back.point = point - offset - Vector2(side) * _overlap()
	var shift := _along(offset)
	back.span = span - Vector2(shift, shift)
	for candidate: RegionExit in exits_in(neighbor):
		if candidate.target_region == region.region_id and (neighbor.to_local(candidate.global_position) - back.point).length() < SPAWN_SLACK * 2.0:
			back.exit = candidate
	return back


## Which edge of [param bounds] [param pos] is on, within [param slack].
static func _side_of(bounds: Rect2, pos: Vector2, slack: float) -> Vector2i:
	var gaps := [pos.x - bounds.position.x, bounds.end.x - pos.x, pos.y - bounds.position.y, bounds.end.y - pos.y]
	var nearest: float = gaps.min()
	if nearest > slack:
		return Vector2i.ZERO
	return [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN][gaps.find(nearest)]


static func _onto_edge(bounds: Rect2, pos: Vector2, side: Vector2i) -> Vector2:
	match side:
		Vector2i.LEFT: return Vector2(bounds.position.x, pos.y)
		Vector2i.RIGHT: return Vector2(bounds.end.x, pos.y)
		Vector2i.UP: return Vector2(pos.x, bounds.position.y)
	return Vector2(pos.x, bounds.end.y)
