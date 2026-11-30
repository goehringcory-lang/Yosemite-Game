class_name HiddenSpots
extends RefCounted
## Finds the things you can walk up to and use (climb starts, doors, signs,
## finds, vistas, caches, people) that a tree, shrub, flower or rock is drawn
## over, so you can't see them. Used by tests/hidden_spots_test.gd and by
## tools/flora/clear_spots.tscn, which lists them for tools/flora/clear_spots.py.
##
## A spot's face is the 16 x 20 pixels just above where it stands (the
## sign, the post, the box, a person's legs). Scenery hides it when the
## scenery stands lower on the screen (so it's drawn after, the map being
## sorted by height) and its opaque pixels cover more than COVERED of that face.

## The share of a spot's face scenery may cover.
const COVERED := 0.4
## The face: half its width, and its height above the foot.
const FACE_HALF := 8
const FACE_TALL := 20
## Pictures that are scenery (by file name).
const SCENERY := ["tree_", "plant_", "rock_", "log_", "shrub", "bush", "fern", "wild_", "garden_", "boulder", "flower", "sapling"]

static var _alpha := {}


## True if [param tex] is a picture of scenery.
static func is_scenery(tex: Texture2D) -> bool:
	if tex == null or tex.resource_path == "":
		return false
	var file := tex.resource_path.get_file()
	for p: String in SCENERY:
		if file.begins_with(p):
			return true
	return false


## The node's place relative to [param root] (without the tree: the region
## needn't be in one).
static func pos_in(node: Node, root: Node) -> Transform2D:
	var t := Transform2D.IDENTITY
	var n := node
	while n != null and n != root:
		if n is Node2D:
			t = (n as Node2D).transform * t
		elif n is CanvasLayer:
			return Transform2D(0, Vector2(INF, INF))
		n = n.get_parent()
	return t


## The node that is sorted among the others for [param node]: the nearest
## one (itself or an ancestor) whose parent sorts its children by height.
## (Nested sorting parents mix their children in, each by its own place.)
static func sort_item(node: Node, root: Node) -> Node2D:
	var n := node
	while n != null and n != root:
		var p := n.get_parent()
		if p is CanvasItem and (p as CanvasItem).y_sort_enabled and n is Node2D:
			return n
		n = p
	return node as Node2D


## The things in [param region] the player can use: [node, foot (region
## pixels)] for each.
static func spots(region: Node) -> Array:
	var out := []
	for area: Node in region.find_children("*", "Area2D", true, false):
		var owner_node := area.get_parent()
		if owner_node == null or not owner_node.has_method("interact") or not (owner_node is Node2D):
			continue
		if not (area as Area2D).collision_layer & 4:
			continue
		if owner_node is CanvasItem and not (owner_node as CanvasItem).is_visible_in_tree() and owner_node.is_inside_tree():
			continue
		var foot := pos_in(owner_node, region).origin
		if not foot.is_finite():
			continue
		out.append([owner_node, foot])
	return out


## Every scenery picture in [param region]: [sprite, sort y, rect, image].
static func scenery(region: Node) -> Array:
	var out := []
	for s: Node in region.find_children("*", "Sprite2D", true, false):
		var sprite := s as Sprite2D
		if not is_scenery(sprite.texture) or not sprite.visible:
			continue
		var item := sort_item(sprite, region)
		var t := pos_in(sprite, region)
		if not t.origin.is_finite():
			continue
		var r := sprite.get_rect()
		var rect := Rect2(t * r.position, t.basis_xform(r.size)).abs()
		out.append([sprite, pos_in(item, region).origin.y, rect, item])
	return out


static func _image(tex: Texture2D) -> Image:
	var key := tex.resource_path
	if not _alpha.has(key):
		var img := tex.get_image()
		if img and img.is_compressed():
			img.decompress()
		_alpha[key] = img
	return _alpha[key]


## How much of the face at [param foot] [param sprite] covers, 0..1.
static func _cover_mask(sprite: Sprite2D, region: Node, foot: Vector2, mask: PackedByteArray) -> void:
	var img := _image(sprite.texture)
	if img == null:
		return
	var inv := pos_in(sprite, region).affine_inverse()
	var r := sprite.get_rect()
	var w := img.get_width()
	var h := img.get_height()
	var i := 0
	for y in range(FACE_TALL):
		for x in range(FACE_HALF * 2):
			if mask[i] == 0:
				var p := inv * (foot + Vector2(x - FACE_HALF + 0.5, y - FACE_TALL + 0.5)) - r.position
				var px := int(floor(p.x))
				var py := int(floor(p.y))
				if sprite.flip_h:
					px = w - 1 - px
				if sprite.flip_v:
					py = h - 1 - py
				if px >= 0 and py >= 0 and px < w and py < h and img.get_pixel(px, py).a > 0.5:
					mask[i] = 1
			i += 1


## The spots of [param region] hidden by its scenery: a list of
## {spot, foot, cover (0..1), by: [sprite...]}.
static func hidden(region: Node) -> Array:
	var found := []
	var trees := scenery(region)
	for s: Array in spots(region):
		var h := cover_at(region, s[0], s[1], trees)
		if h["cover"] > COVERED:
			found.append(h)
	return found


## How much of [param node]'s face, were it standing at [param foot], the
## scenery [param trees] (from scenery()) covers, leaving out [param skip]:
## {spot, foot, cover (0..1), by: [sprite...]}.
static func cover_at(region: Node, node: Node2D, foot: Vector2, trees: Array, skip: Array = []) -> Dictionary:
	var face := Rect2(foot.x - FACE_HALF, foot.y - FACE_TALL, FACE_HALF * 2, FACE_TALL)
	var spot_item := sort_item(node, region)
	var spot_y := pos_in(spot_item, region).origin.y + foot.y - pos_in(node, region).origin.y
	var mask := PackedByteArray()
	mask.resize(FACE_HALF * 2 * FACE_TALL)
	var by := []
	for t: Array in trees:
		var sprite: Sprite2D = t[0]
		if t[1] <= spot_y or not (t[2] as Rect2).intersects(face) or skip.has(sprite):
			continue
		if node.is_ancestor_of(sprite) or t[3] == spot_item:
			continue
		var before := mask.count(1)
		_cover_mask(sprite, region, foot, mask)
		if mask.count(1) > before:
			by.append(sprite)
	return {"spot": node, "foot": foot, "cover": float(mask.count(1)) / mask.size(), "by": by}


## A short name for [param node] inside [param region], for reports.
static func label(node: Node, region: Node) -> String:
	return str(region.get_path_to(node)) if region.is_ancestor_of(node) else node.name
