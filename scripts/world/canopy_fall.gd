class_name CanopyFall
extends Node2D
## Bits coming down out of the trees near you: now and then a pine sheds a
## needle or two, an oak in the fall lets go a leaf, and where snow lies a
## clump slides off a fir's boughs and falls in a puff. More often when the
## wind gusts. Each bit drops from the tree's upper boughs, rocks side to
## side on the way down and the wind carries it a little, lies on the ground
## at the tree's foot a moment and is gone. Weather's falling leaves are the
## air's; these come from the trees you can see. World adds one.
##
## Drawn by hand in world space, a few rects each, the same on both
## renderers. Still air (the Wind setting off) drops nothing.

## Most bits in the air (and lying) at once.
const MAX_BITS := 16
## Seconds between drops, in a lull and in a full gust.
const GAP_LULL := 3.6
const GAP_GUST := 0.9
## Trees further than this from the view's centre don't drop (world px).
const REACH := Vector2(500, 300)
## Fall speed (px/s), how far it rocks (px), how long a bit lies (s).
const FALL := Vector2(14.0, 24.0)
const ROCK := 3.0
const LIE := 1.4
## What drops: a needle, a leaf, a clump of snow.
enum Kind { NEEDLE, LEAF, SNOW }
const CONIFERS := ["pine", "fir", "cedar", "lodgepole", "hemlock", "sequoia",
		"juniper", "whitebark", "jeffrey", "ponderosa", "giant", "spruce", "gp_"]
const NEEDLE_COLORS := [Color("3e5a2e"), Color("8a5a2b"), Color("6b7a35")]
const LEAF_COLORS := [Color("d9a03a"), Color("c2622a"), Color("e3c14a")]
const SNOW_COLOR := Color(0.96, 0.98, 1.0, 0.9)

## Each bit: {p, ground (y it lands at), kind, color, age, lying (seconds on
## the ground, -1 in the air), phase, speed}.
var _bits: Array = []
## Trees in the region: [region-local foot, region-local top, half width,
## conifer?].
var _trees: Array = []
var _region: Node
var _wait := 1.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "CanopyFall"
	z_index = 18
	z_as_relative = false
	_rng.randomize()
	var world := get_parent()
	if world and world.has_signal("seam_crossed"):
		world.seam_crossed.connect(_on_seam_crossed)


## How many bits are about (for tests).
func bit_count() -> int:
	return _bits.size()


## How many trees the region has that can drop things (for tests).
func tree_count() -> int:
	return _trees.size()


func _on_seam_crossed(shift: Vector2) -> void:
	for bit: Dictionary in _bits:
		bit.p += shift
		bit.ground += shift.y


func _process(delta: float) -> void:
	var world := get_parent()
	if world == null or not "region" in world:
		return
	var region: Node = world.region
	# (walking into the area next door, a moment later: the frame that takes you
	# over has enough to do, and going through all that's in it is a few ms)
	if region != _region and not (SpareTime.busy() and _still_near()):
		SpareTime.none()
		_region = region
		_collect()
		_bits.clear()
		queue_redraw()
	var on: bool = region != null and not region.indoors and not _trees.is_empty() and Wind.strength_now() > 0.0
	if visible != on:
		visible = on
		if not on:
			_bits.clear()
	if not on:
		return
	var centre := _view_centre()
	var gust := Wind.gust_at(centre)
	_wait -= delta
	if _wait <= 0.0:
		_wait = lerpf(GAP_LULL, GAP_GUST, gust) * _rng.randf_range(0.6, 1.4)
		_drop(centre)
	if _bits.is_empty():
		return
	var push := Wind.strength_now() * (2.0 + 10.0 * gust)
	for i in range(_bits.size() - 1, -1, -1):
		var bit: Dictionary = _bits[i]
		bit.age += delta
		if bit.lying >= 0.0:
			bit.lying += delta
			if bit.lying >= LIE:
				_bits.remove_at(i)
			continue
		var p: Vector2 = bit.p
		p.y += bit.speed * delta
		if bit.kind != Kind.SNOW:
			# rocks side to side (a leaf more than a needle), and drifts
			p.x += (cos(bit.age * 2.6 + bit.phase) * ROCK * (2.0 if bit.kind == Kind.LEAF else 1.0) + push) * delta
		if p.y >= bit.ground:
			p.y = bit.ground
			bit.lying = 0.0
		bit.p = p
	queue_redraw()


## Is the area these trees are in still in the world (beside the one you've
## just walked into)?
func _still_near() -> bool:
	return is_instance_valid(_region) and _region.is_inside_tree()


## Picks a tree near the view and lets something go from it.
func _drop(centre: Vector2) -> void:
	if _bits.size() >= MAX_BITS:
		return
	var root := _region as Node2D
	var local_centre := root.to_local(centre) if root else centre
	var near: Array = []
	for tree: Array in _trees:
		var foot: Vector2 = tree[0]
		if absf(foot.x - local_centre.x) < REACH.x and absf(foot.y - local_centre.y) < REACH.y:
			near.append(tree)
	if near.is_empty():
		return
	var tree: Array = near[_rng.randi() % near.size()]
	var kind := _kind_for(tree[3])
	if kind < 0:
		return
	var foot: Vector2 = tree[0]
	var top: Vector2 = tree[1]
	var half: float = tree[2]
	var count := 1 if kind == Kind.SNOW else _rng.randi_range(1, 2 if kind == Kind.LEAF else 3)
	for n in count:
		if _bits.size() >= MAX_BITS:
			break
		var from := Vector2(
			foot.x + _rng.randf_range(-half, half) * 0.6,
			lerpf(top.y, foot.y, _rng.randf_range(0.15, 0.45)))
		var at := root.to_global(from) if root else from
		var ground_y := (root.to_global(foot) if root else foot).y + _rng.randf_range(-6.0, 10.0)
		var colors: Array = NEEDLE_COLORS if kind == Kind.NEEDLE else LEAF_COLORS
		_bits.append({
			"p": at,
			"ground": ground_y,
			"kind": kind,
			"color": SNOW_COLOR if kind == Kind.SNOW else colors[_rng.randi() % colors.size()],
			"age": 0.0,
			"lying": -1.0,
			"phase": _rng.randf() * TAU,
			"speed": _rng.randf_range(FALL.x, FALL.y) * (3.0 if kind == Kind.SNOW else 1.0),
		})


## What a tree drops today (or -1 for nothing): snow off any bough where it
## lies, needles off conifers all year, leaves off broadleaves in the fall
## (and the odd one in summer).
func _kind_for(conifer: bool) -> int:
	if Seasons.snow_cover() >= Footprints.MIN_SNOW:
		return Kind.SNOW if conifer and _rng.randf() < 0.6 else -1
	if conifer:
		return Kind.NEEDLE
	match GameClock.season:
		GameClock.Season.FALL:
			return Kind.LEAF
		GameClock.Season.SUMMER:
			return Kind.LEAF if _rng.randf() < 0.2 else -1
	return -1


func _collect() -> void:
	_trees.clear()
	if _region == null or _region.indoors or not "entities" in _region or _region.entities == null:
		return
	var root := _region as Node2D
	for node in _region.entities.find_children("*", "Sprite2D", true, false):
		var sprite := node as Sprite2D
		if sprite.texture == null:
			continue
		var file := sprite.texture.resource_path.get_file()
		if not Wind._has_any(file, Wind.TREES) or Wind._has_any(file, Wind.STIFF):
			continue
		var size := sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes)
		if size.y < 40.0:
			continue # saplings
		var foot := Hearths._texture_point(sprite, Vector2(size.x * 0.5, size.y))
		var top := Hearths._texture_point(sprite, Vector2(size.x * 0.5, 0))
		_trees.append([
			root.to_local(foot) if root else foot,
			root.to_local(top) if root else top,
			size.x * 0.5 * absf(sprite.global_scale.x),
			Wind._has_any(file, CONIFERS),
		])


func _draw() -> void:
	for bit: Dictionary in _bits:
		var c: Color = bit.color
		if bit.lying >= 0.0:
			# fades in two steps as it settles into the litter
			c.a *= 1.0 - floorf(bit.lying / LIE * 2.0) / 2.0
		var p: Vector2 = (bit.p as Vector2).floor()
		match bit.kind:
			Kind.NEEDLE:
				# a needle: 2 px, turning between lying flat and on end
				if bit.lying >= 0.0 or int(bit.age * 3.0 + bit.phase) % 2 == 0:
					draw_rect(Rect2(p, Vector2(2, 1)), c)
				else:
					draw_rect(Rect2(p, Vector2(1, 2)), c)
			Kind.LEAF:
				# a leaf: 3x3, flipping to its thin edge now and then
				if bit.lying < 0.0 and int(bit.age * 4.0 + bit.phase) % 3 == 0:
					draw_rect(Rect2(p, Vector2(3, 1)), c.darkened(0.2))
				else:
					PixelStamp.draw(self, [" W#", "#=#", "=# "], p, Color(c.r * PixelStamp.LIFT, c.g * PixelStamp.LIFT, c.b * PixelStamp.LIFT, c.a))
			Kind.SNOW:
				# a clump falling, then a little puff on the snow
				if bit.lying < 0.0:
					PixelStamp.draw(self, ["  + ", " +W ", " WW#", "#W#=", " == "], p, Color(c.r, c.g, c.b, c.a))
				else:
					var r := 2.0 + floorf(bit.lying / LIE * 3.0) * 2.0
					draw_rect(Rect2(p + Vector2(-r, -1), Vector2(r * 2.0, 1)), c)
					draw_rect(Rect2(p + Vector2(-r * 0.5, -2 - floorf(bit.lying * 3.0)), Vector2(2, 1)), c)


func _view_centre() -> Vector2:
	var camera := get_viewport().get_camera_2d()
	return camera.get_screen_center_position() if camera else Vector2.ZERO
