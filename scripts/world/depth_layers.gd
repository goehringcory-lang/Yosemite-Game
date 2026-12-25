class_name DepthLayers
extends Node2D
## Depth as you walk: near things between the camera and the player that slip
## past faster than the ground. The view looks down on the map from the
## south, so what stands nearest the camera is just past the bottom of the
## screen: the tips of a clump of firs poking up into the view, a bank of
## ferns, tufts of sedge at a meadow's edge. They slide by [constant NEAR]
## times as fast as the ground does, both ways, and are drawn in the shade,
## cooler and darker than the lit map, with a thin rim of light along their
## tops (assets/shaders/depth_near.gdshader). Only their tops ever show, low
## along the bottom edge of the screen: walking south one rises into view and,
## once more than a hand's breadth of it shows, quickly fades; walking along,
## it slides by and away. One that would cover the player, someone, something
## you can use or read, or a giant sequoia fades out until it's clear. The
## far side of the same idea, the mountains past the maps hanging back as you
## walk, is the hung skylines' lag (backdrop_unlit.gdshader).
##
## Where they stand comes from the map, not the screen: each area is cut
## into cells ([constant CELL]), and a cell holds a near clump or not, and
## which, by a hash of the area's id and the cell and by the ground at the
## cell's spot (woods give firs and ferns, scrub brush, meadows sedge; the
## road, water, rock and buildings nothing), in clusters with long gaps. So
## the same stretch of trail always has the same trees by it, at every visit,
## and the view drawn from a spot depends only on where the camera is
## (the fades snap after a jump, so the renderer tour's pictures match). Each
## area keeps its own; at a seam both areas' show, the one with the lower id
## winning the strip they share. A clump is put together from the map's own
## tree and plant pictures (the woods of its height, as past the maps' edges,
## SeamBackdrop), at their own pixel size, and wears the season as they do.
##
## None indoors, during a conversation or a camera beat, or with the Camera
## moves setting off (near things stuck to the screen are worse than none).
## The look up at a cliff sinks them by as much as the view tilts, so they
## don't climb up over the player standing low on the screen.
##
## World adds one. A few sprites from a pool, one shared shader.

## How much faster than the ground the near things slide.
const NEAR := 1.5
## Each area is cut into cells this big; a cell holds at most one clump.
const CELL := Vector2(208, 120)
## The share of cells in the woods that hold a clump of firs, and a bank of
## ferns; in scrub, brush; in a meadow, sedge. A cell only counts where its
## larger "clump" of cells ([constant CLUMP]) is a thick one, so there are
## long stretches with none.
const TREE_SHARE := 0.4
const BRUSH_SHARE := 0.3
const SCRUB_SHARE := 0.4
const GRASS_SHARE := 0.35
const CLUMP := Vector2i(3, 2)
const CLUMP_THICK := 0.5
## Sprites in the pool: the most that can show at once.
const POOL := 4
## How much of a near thing shows above the bottom edge before it fades: a
## fir clump's tips, and a fern bank or tufts of sedge.
const SHOW_TREES := 128.0
const SHOW_LOW := 48.0
## ...and shows only once this much of it has risen into view (less is a
## sliver along the edge that reads as a smudge, not a tree).
const SHOW_LEAST_TREES := 48.0
const SHOW_LEAST_LOW := 16.0
## Fades in and out take this long, in seconds: a quick turn, never held
## half-way.
const FADE_IN := 0.2
const FADE_OUT := 0.28
## A near thing whose picture comes within this many pixels of the player,
## someone, something you can use or a giant sequoia fades out.
const CLEAR := 24.0
## The whole layer fades in and out (a conversation, going indoors) at this
## rate a second.
const LAYER_RATE := 2.5
## The time a frame (usec, as much as there is of it: see SpareTime) for
## putting together the picture of one that's coming up: a dozen trees take 5 ms.
const PICTURE_USEC := 1000
## So many pictures are kept, those used last.
const KEEP_PICTURES := 48
## A view that moves more than this in a frame jumped (a door, a spawn): the
## fades are set at once, not eased.
const JUMP := 48.0
## The physics layers of the player (2), people (1, bodies) and things you
## can use (3, areas).
const BLOCK_MASK := 1 | 2 | 4
const INTERACT_LAYER := 4
## Pictures on the map nothing near may cover (hero trees).
const HEROES: Array[String] = ["sequoia", "grizzly_giant"]
const SHADER := preload("res://assets/shaders/depth_near.gdshader")

enum Kind { NONE, TREES, BRUSH, SCRUB, GRASS }

const _Terrain = preload("res://scripts/world/terrain.gd")
const SeasonalDressing = preload("res://scripts/world/seasonal_dressing.gd")
const WOODS := [_Terrain.FOREST, _Terrain.FIR, _Terrain.SUBALPINE]
const SCRUBS := [_Terrain.SCRUB]
const MEADOWS := [_Terrain.MEADOW, _Terrain.WET_MEADOW, _Terrain.FOOTHILL, _Terrain.ALPINE]
const GRASS: Array[String] = ["plant_tall_grass_a", "plant_tall_grass_b", "plant_sedge"]
const GRASS_HIGH: Array[String] = ["plant_sedge", "plant_sedge", "plant_willow_low_a"]
const SCRUB: Array[String] = ["plant_manzanita", "plant_shrub_a", "plant_shrub_b", "plant_chamise_a"]

## Off in tests and the "before" of a film (tools/shots/depth_film.gd).
static var enabled := true
## Tints the near things (a film can show where they are).
static var tint := Color.WHITE

var _sprites: Array[Sprite2D] = []
var _material: ShaderMaterial
## Each near thing's fade (key -> 0..1) while it is about.
var _fades := {}
var _layer := 0.0
var _last_center := Vector2.INF
var _rect_shape := RectangleShape2D.new()
## The season and snow the pictures were put together for, the pictures, the
## trees and plants they were put together from (see _part), and the one being
## put together (see _put_together).
var _look_key := -1
var _pictures := {}
var _parts := {}
var _making := {}


func _ready() -> void:
	name = "DepthLayers"
	z_index = 19
	z_as_relative = false
	process_priority = 11 # after LandmarkFraming has put the view in place
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	for i in POOL:
		var s := Sprite2D.new()
		s.centered = false
		s.light_mask = 0
		s.material = _material
		s.visible = false
		add_child(s)
		_sprites.append(s)


## How many near things are drawn now (for tests).
func showing() -> int:
	var n := 0
	for s in _sprites:
		if s.visible and s.modulate.a > 0.0:
			n += 1
	return n


## The near things drawn now: [{key, rect (world), alpha}] (for tests).
func drawn() -> Array:
	var out := []
	for s in _sprites:
		if s.visible:
			out.append({"key": s.get_meta("key"), "rect": _rect_of(s), "alpha": s.modulate.a})
	return out


func _process(delta: float) -> void:
	var world := get_parent()
	var player: Node2D = world.get("player") if world else null
	var region: Region = world.get("region") if world else null
	var camera := player.get_node_or_null("Camera") as Camera2D if player else null
	if camera == null or not is_instance_valid(region):
		_hide_all()
		return
	var framing: LandmarkFraming = world.get("framing")
	var center := camera.get_screen_center_position()
	var jumped := _last_center == Vector2.INF or center.distance_to(_last_center) > JUMP
	_last_center = center
	var want := 1.0 if _wanted(world, region, framing) else 0.0
	_layer = want if jumped else move_toward(_layer, want, LAYER_RATE * delta)
	if _layer <= 0.0:
		_hide_all()
		_fades.clear()
		return
	_check_look(region)
	var viewport := get_viewport()
	var size := viewport.get_visible_rect().size / camera.zoom
	var half := size / 2.0
	var s := LandmarkFraming.screen_scale(viewport, camera.zoom)
	if s == Vector2.ZERO:
		s = Vector2.ONE
	_material.set_shader_parameter("sway", 3.0 if Wind.enabled and Settings.wind else 0.0)
	# The view's top-left sits on a screen pixel (set_offset_on_pixel); the
	# near things go on the same grid. The shake moves them as it moves the
	# ground (not NEAR times as much).
	var shake := framing.shake if framing else Vector2.ZERO
	var corner := center - half
	var still := center - shake
	var sink := -framing.tilt if framing else 0.0
	var used := 0
	var making := false
	var seen := {}
	var regions := _regions(world, region)
	for r: Region in regions:
		var laid := near_things(r)
		for a: Dictionary in laid.clumps:
			if used >= POOL:
				break
			var foot := r.to_global(a.at)
			var d: Vector2 = (foot - still) * NEAR + Vector2(0.0, sink)
			if absf(d.x) > half.x + 200.0 or d.y < half.y or d.y > half.y + 400.0:
				continue
			if _claimed_by_other(foot, r, regions):
				continue
			if not _pictures.has(a.key) and not jumped:
				# walking, they come up a good way before they show: put
				# together one at a time, a little a frame
				var box := _box_of(a)
				var in_sight := d.y + box.position.y < half.y and absf(d.x) - box.size.x / 2.0 < half.x
				if not in_sight:
					if making:
						continue
					making = true
					if not _put_together(a, SpareTime.until(PICTURE_USEC, true)):
						continue
			var tex := _picture(a)
			if tex == null:
				continue
			var tsize := tex.get_size()
			# on screen at all? How much of it rises above the bottom edge?
			var up := half.y - (d.y - tsize.y)
			if d.x + tsize.x / 2.0 < -half.x or d.x - tsize.x / 2.0 > half.x or up <= 0.0:
				continue
			var show_max := SHOW_TREES if a.kind == Kind.TREES else SHOW_LOW
			var key: String = a.key
			var fade: float = _fades.get(key, -1.0)
			if up > show_max and (fade <= 0.0 or jumped):
				# risen past showing, and gone
				_fades.erase(key)
				continue
			var sprite := _sprites[used]
			used += 1
			sprite.texture = tex
			sprite.offset = Vector2(-floorf(tsize.x / 2.0), -tsize.y)
			sprite.position = corner + ((half + d) * s).round() / s
			sprite.set_meta("key", key)
			sprite.visible = true
			var least := SHOW_LEAST_TREES if a.kind == Kind.TREES else SHOW_LEAST_LOW
			var clear := up >= least and up <= show_max and not _blocks(sprite, player, corner, size, regions)
			var target := 1.0 if clear else 0.0
			fade = target if (fade < 0.0 or jumped) else move_toward(fade, target, delta / (FADE_IN if target > fade else FADE_OUT))
			_fades[key] = fade
			seen[key] = true
			sprite.modulate = Color(tint, fade * _layer)
	for i in range(used, POOL):
		_sprites[i].visible = false
	for key in _fades.keys():
		if not seen.has(key):
			_fades.erase(key)


## Should the near things show at all now?
func _wanted(world: Node, region: Region, framing: LandmarkFraming) -> bool:
	if not enabled or not Settings.camera_moves or region.indoors:
		return false
	if not world.visible or not is_visible_in_tree():
		return false
	if not get_tree().get_nodes_in_group("dialogue_box").is_empty():
		return false
	if framing and framing.beat and framing.beat.weight > 0.0:
		return false
	return true


func _hide_all() -> void:
	for s in _sprites:
		s.visible = false


## The areas laid out about the view: the player's, the seam's neighbor and
## the Valley's extras.
func _regions(world: Node, region: Region) -> Array[Region]:
	var out: Array[Region] = [region]
	var seam = world.get("seam")
	if seam and is_instance_valid(seam.neighbor) and seam.neighbor.is_inside_tree() and seam.neighbor is Region:
		out.append(seam.neighbor)
	var extras = world.get("_extras")
	if extras is Dictionary:
		for r in extras.values():
			if is_instance_valid(r) and r is Region and r.is_inside_tree() and r not in out:
				out.append(r)
	return out


## Where two areas overlap (the 64-pixel strip at a seam), only the one with
## the lower id keeps its near things there.
func _claimed_by_other(foot: Vector2, own: Region, regions: Array[Region]) -> bool:
	for r in regions:
		if r == own or r.region_id >= own.region_id:
			continue
		if r.get_bounds().has_point(r.to_local(foot)):
			return true
	return false


## The picture's rect in the world as drawn.
func _rect_of(sprite: Sprite2D) -> Rect2:
	return Rect2(sprite.position + sprite.offset, sprite.texture.get_size())


## Would [param sprite], as much of it as is on screen, cover the player,
## someone, something you can use or a hero tree?
func _blocks(sprite: Sprite2D, player: Node2D, corner: Vector2, size: Vector2, regions: Array[Region]) -> bool:
	var rect := _rect_of(sprite).intersection(Rect2(corner, size)).grow(CLEAR)
	if rect.size.y <= CLEAR * 2.0:
		return false
	# the player: their feet and the body above them
	if rect.intersects(Rect2(player.global_position - Vector2(10, 30), Vector2(20, 34))):
		return true
	for r in regions:
		for hero: Rect2 in near_things(r).heroes:
			if rect.intersects(Rect2(r.to_global(hero.position), hero.size)):
				return true
	var space := get_world_2d().direct_space_state
	if space == null:
		return false
	_rect_shape.size = rect.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _rect_shape
	query.transform = Transform2D(0.0, rect.get_center())
	query.collision_mask = BLOCK_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = true
	for hit in space.intersect_shape(query, 16):
		var c = hit.get("collider")
		if c is CharacterBody2D and c != player:
			return true
		if c is Area2D and ((c as Area2D).collision_layer & INTERACT_LAYER) != 0:
			return true
	return false


## [param r]'s near clumps and hero trees, laid out once and kept on it:
## {"clumps": [{at (region pixels, the foot), kind, parts [[art, offset,
## flip]], key}], "heroes": [Rect2 region pixels]}. World asks for them as it
## sets an area up, so they're there when it's laid out.
static func near_things(r: Region) -> Dictionary:
	if not r.has_meta("near_things"):
		r.set_meta("near_things", {"clumps": lay_out(r), "heroes": heroes_of(r)})
	return r.get_meta("near_things")


## The giant trees standing on [param r] (region pixels): the near things
## never cover them.
static func heroes_of(r: Region) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if r.entities == null:
		return out
	for child in r.entities.get_children():
		var sprite := child as Sprite2D
		if sprite == null or sprite.texture == null:
			continue
		var path := sprite.texture.resource_path
		for hero in HEROES:
			if hero in path:
				var rect := sprite.get_rect()
				var top_left := r.to_local(sprite.to_global(rect.position))
				out.append(Rect2(top_left, rect.size * sprite.global_scale.abs()))
				break
	return out


## Cuts [param r] into cells and picks each one's near clump (see the class
## notes): the same every time for the same area.
static func lay_out(r: Region) -> Array:
	var out := []
	var ground := r.get_ground()
	if ground == null or r.indoors or r.region_id == "":
		return out
	var bounds := r.get_bounds()
	var feet := Climate.elevation(r.region_id)
	var woods: Array = SeamBackdrop.woods_for(feet)
	var high := feet >= SeamBackdrop.HIGH_WOODS_FT
	var brush_names: Array = []
	for b: Array in woods[1]:
		brush_names.append(b[0])
	var cols := ceili(bounds.size.x / CELL.x)
	var rows := ceili(bounds.size.y / CELL.y)
	var id := r.region_id
	for cy in rows:
		for cx in cols:
			var cell := Vector2i(cx, cy)
			var clump := Vector2i(floori(cx / float(CLUMP.x)), floori(cy / float(CLUMP.y)))
			if _hash3(id, clump, 7) < 1.0 - CLUMP_THICK:
				continue
			var h := _hash3(id, cell, 0)
			var jitter := Vector2(_hash3(id, cell, 1), _hash3(id, cell, 2))
			var at := bounds.position + (Vector2(cell) + Vector2(0.15, 0.15) + jitter * 0.7) * CELL
			at = (at / 2.0).round() * 2.0
			var kind := _kind_at(ground, r, at)
			var parts := []
			match kind:
				Kind.TREES:
					if h < TREE_SHARE:
						parts = _trees(id, cell, woods[0])
					elif h < TREE_SHARE + BRUSH_SHARE:
						parts = _row(id, cell, brush_names, 2, 3, 40.0)
						kind = Kind.BRUSH
				Kind.SCRUB:
					if h < SCRUB_SHARE:
						parts = _row(id, cell, SCRUB, 2, 3, 36.0)
				Kind.GRASS:
					if h < GRASS_SHARE:
						parts = _row(id, cell, GRASS_HIGH if high else GRASS, 3, 4, 22.0)
			if parts.is_empty():
				continue
			out.append({"at": at, "kind": kind, "parts": parts, "key": "%s:%d:%d" % [id, cx, cy]})
	return out


## A clump of five to seven firs in two loose rows, the back row standing a
## little higher, their tips what shows: a near stand, not one tree. Their
## heights are uneven, one standing well above the rest.
static func _trees(id: String, cell: Vector2i, names: Array) -> Array:
	var parts := []
	var n := 5 + int(_hash3(id, cell, 5) * 3.0)
	var apex := int(_hash3(id, cell, 6) * n) % n
	var x := 0.0
	for i in n:
		var pick := _hash3(id, cell, 10 + i)
		var art: String = names[int(pick * names.size()) % names.size()]
		var back := i % 2 == 1
		var y := -roundf(_hash3(id, cell, 20 + i) * 14.0) * 2.0 - (24.0 if back else 0.0)
		if i == apex:
			y -= 44.0
		parts.append([art, Vector2(x, y), _hash3(id, cell, 30 + i) < 0.5])
		x += 18.0 + roundf(_hash3(id, cell, 40 + i) * 7.0) * 2.0
	return parts


## A row of [param least] to [param most] low plants about [param apart]
## pixels apart.
static func _row(id: String, cell: Vector2i, names: Array, least: int, most: int, apart: float) -> Array:
	var parts := []
	var n := least + int(_hash3(id, cell, 5) * float(most - least + 1))
	var x := 0.0
	for i in n:
		var pick := _hash3(id, cell, 10 + i)
		var art: String = names[int(pick * names.size()) % names.size()]
		var y := -roundf(_hash3(id, cell, 20 + i) * 3.0) * 2.0
		parts.append([art, Vector2(x, y), _hash3(id, cell, 30 + i) < 0.5])
		x += apart + roundf(_hash3(id, cell, 40 + i) * 4.0) * 2.0
	return parts


## What the ground around [param at] (region pixels) grows: most of the
## nine tiles around it must agree.
static func _kind_at(ground: TileMapLayer, r: Region, at: Vector2) -> Kind:
	var mid := ground.local_to_map(ground.to_local(r.to_global(at)))
	var counts := {Kind.TREES: 0, Kind.SCRUB: 0, Kind.GRASS: 0, Kind.NONE: 0}
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var c := mid + Vector2i(dx, dy)
			var k := Kind.NONE
			if ground.get_cell_source_id(c) == ForageSpawner.SOURCE_TERRAIN:
				var t := ground.get_cell_atlas_coords(c).y
				if t in WOODS:
					k = Kind.TREES
				elif t in SCRUBS:
					k = Kind.SCRUB
				elif t in MEADOWS:
					k = Kind.GRASS
			counts[k] += 1
	for k in [Kind.TREES, Kind.SCRUB, Kind.GRASS]:
		if counts[k] >= 7:
			return k
	return Kind.NONE


## A number in 0..1 from the area's id, a cell and a salt: the same every run.
static func _hash3(id: String, cell: Vector2i, salt: int) -> float:
	var h := ("%s|%d|%d|%d" % [id, cell.x, cell.y, salt]).hash()
	h = (h ^ (h >> 13)) * 0x5bd1e995
	h = h ^ (h >> 15)
	return float(h & 0xffffff) / float(0x1000000)


## The pictures follow the season and the snow on the branches, as the woods
## past the maps do.
func _check_look(region: Region) -> void:
	var snow := Seasons.snow_now(-1.0, region.region_id, region.hub_id)
	var branches: float = SeasonalDressing.snow_on_branches(snow, region.region_id, region.hub_id)
	var snowy: bool = branches >= SeasonalDressing.TREE_SNOW
	var key := GameClock.season * 2 + (1 if snowy else 0)
	if key != _look_key:
		_look_key = key
		_pictures.clear()
		_parts.clear()
		_making = {}
	_material.set_shader_parameter("snow_cap", branches)


## Tree or plant [param art] as an image to put a clump together from, turned
## about if [param flip], and where in it anything is drawn: [image, Rect2i],
## or [] if there's none. Kept: a texture's image is read back from the
## graphics card, which holds the frame until the card is done with all it has,
## and the same few trees make every clump.
func _part(art: String, flip: bool) -> Array:
	var key := [art, flip]
	if _parts.has(key):
		return _parts[key]
	var out := []
	if flip:
		var plain := _part(art, false)
		if not plain.is_empty():
			var turned := Image.new()
			turned.copy_from(plain[0])
			turned.flip_x()
			var drawn: Rect2i = plain[1]
			out = [turned, Rect2i(turned.get_width() - drawn.end.x, drawn.position.y, drawn.size.x, drawn.size.y)]
	else:
		var tex := _art(art)
		var img := tex.get_image() if tex else null
		if img:
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			out = [img, img.get_used_rect()]
	_parts[key] = out
	return out


## The picture of [param art] for the season and the snow now.
func _art(art: String) -> Texture2D:
	return SeamBackdrop._picture(art, GameClock.season, (_look_key % 2) == 1)


## The box [param a]'s clump fills, from its foot. Each part stands on its
## offset, centred on it.
func _box_of(a: Dictionary) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for part: Array in a.parts:
		var tex := _art(part[0])
		if tex:
			var size := tex.get_size()
			var at := _corner(part, size)
			lo = lo.min(at)
			hi = hi.max(at + size)
	return Rect2(lo, hi - lo) if lo.x < hi.x else Rect2()


static func _corner(part: Array, size: Vector2) -> Vector2:
	return part[1] - Vector2(floorf(size.x / 2.0), size.y)


## [param a]'s clump as one picture, its foot along the bottom edge, put
## together from its parts' pictures at their own size; null if it has none.
func _picture(a: Dictionary) -> Texture2D:
	if not _pictures.has(a.key):
		_put_together(a, 1 << 62)
	# the latest used go last (see _put_together)
	var tex: Texture2D = _pictures[a.key]
	_pictures.erase(a.key)
	_pictures[a.key] = tex
	return tex


## Works on [param a]'s picture until it's done (true) or the clock passes
## [param until] (usec, Time.get_ticks_usec), a part at a time.
func _put_together(a: Dictionary, until: int) -> bool:
	if _pictures.size() > KEEP_PICTURES:
		_pictures.erase(_pictures.keys()[0])
	if _making.get("key") != a.key:
		_making = {"key": a.key, "read": 0, "images": [], "canvas": null, "drawn": 0}
	var images: Array = _making.images
	while _making.read < a.parts.size():
		var part: Array = a.parts[_making.read]
		var found := _part(part[0], part[2])
		if not found.is_empty():
			images.append([found[0], _corner(part, Vector2((found[0] as Image).get_size())), found[1]])
		_making.read += 1
		if Time.get_ticks_usec() >= until:
			return false
	if images.is_empty():
		_pictures[a.key] = null
		_making = {}
		return true
	var box := _box_of(a)
	if _making.canvas == null:
		# the furthest back first
		images.sort_custom(func(x: Array, y: Array) -> bool: return x[1].y + x[0].get_height() < y[1].y + y[0].get_height())
		_making.canvas = Image.create_empty(int(box.size.x), int(box.size.y), false, Image.FORMAT_RGBA8)
	var canvas: Image = _making.canvas
	while _making.drawn < images.size():
		var one: Array = images[_making.drawn]
		var drawn: Rect2i = one[2]
		canvas.blend_rect(one[0], drawn, Vector2i(one[1] - box.position) + drawn.position)
		_making.drawn += 1
		if Time.get_ticks_usec() >= until and _making.drawn < images.size():
			return false
	_pictures[a.key] = ImageTexture.create_from_image(canvas)
	_making = {}
	return true
