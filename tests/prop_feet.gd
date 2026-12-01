class_name PropFeet
extends RefCounted
## Finds pictures in an outdoor area that don't stand where they're sorted:
## a building, tent, sign or tree drawn floating above the line the map sorts
## it by (so you walk "behind" it below its painted base and its shadow
## hangs in the air), or two copies of the same plant stacked on one spot.
## Used by tests/prop_feet_test.gd and tools/shots/prop_audit.tscn.

## How far above its sort line a picture's lowest opaque pixel may be.
const FLOAT := 12.0
## Pictures shorter than this aren't checked (pebbles, flat decals).
const SHORT := 16.0
## Pictures meant to hang above the ground.
const HANGING := ["slackline", "string_lights", "lift_rope"]

static var _opaque := {}


## The opaque part of [param s]'s picture, in its own pixels.
static func drawn_rect(s: Sprite2D) -> Rect2:
	var tex := s.texture
	var src := Rect2(Vector2.ZERO, tex.get_size())
	if s.region_enabled:
		src = s.region_rect
	var frame := src.size / Vector2(s.hframes, s.vframes)
	var cell := Vector2(s.frame % s.hframes, s.frame / s.hframes) * frame + src.position
	var key := "%s|%s|%s" % [tex.resource_path, cell, frame]
	if not _opaque.has(key):
		var used := Rect2()
		var img := tex.get_image()
		if img:
			if img.is_compressed():
				img.decompress()
			used = Rect2(img.get_region(Rect2i(cell, frame)).get_used_rect())
		_opaque[key] = used
	var opaque: Rect2 = _opaque[key]
	var top_left := s.offset - (frame / 2.0 if s.centered else Vector2.ZERO)
	var local := Rect2(top_left + opaque.position, opaque.size)
	if s.flip_v:
		local.position.y = top_left.y + frame.y - opaque.end.y
	return local


## Sprites sorted on their own among the area's things (not flat ground
## groups, not lifted out by a z_index), with where they're drawn.
## Returns [sprite, rect in region pixels, sort line y] for each.
static func sorted_sprites(region: Node) -> Array:
	var out := []
	for node in region.find_children("*", "Sprite2D", true, false):
		var s := node as Sprite2D
		if s.texture == null or s.z_index != 0 or (s.is_inside_tree() and not s.is_visible_in_tree()):
			continue
		var item := HiddenSpots.sort_item(s, region)
		var parent := item.get_parent() if item else null
		if item == null or not (parent is CanvasItem and (parent as CanvasItem).y_sort_enabled):
			continue
		# a sprite inside an item sorted by its parent: only its own node or
		# the body it belongs to (not a group of many decals)
		if item != s and item != s.get_parent():
			continue
		var to_region := HiddenSpots.pos_in(s, region)
		if not to_region.origin.is_finite():
			continue
		out.append([s, to_region * drawn_rect(s), HiddenSpots.pos_in(item, region).origin.y])
	return out


static func _hangs(s: Sprite2D) -> bool:
	var file := s.texture.resource_path.get_file()
	for word: String in HANGING:
		if file.contains(word):
			return true
	return false


## Pictures drawn more than FLOAT above their sort line:
## [{sprite, rect, gap}].
static func floating(region: Node) -> Array:
	var out := []
	for entry: Array in sorted_sprites(region):
		var s: Sprite2D = entry[0]
		var rect: Rect2 = entry[1]
		var gap: float = entry[2] - rect.end.y
		if rect.size.y >= SHORT and gap > FLOAT and not _hangs(s):
			out.append({"sprite": s, "rect": rect, "gap": gap})
	return out


## Scenery drawn twice on one spot: [[sprite, its twin]].
static func twins(region: Node) -> Array:
	var seen := {}
	var out := []
	for entry: Array in sorted_sprites(region):
		var s: Sprite2D = entry[0]
		if not HiddenSpots.is_scenery(s.texture):
			continue
		var at: Vector2 = HiddenSpots.pos_in(s, region).origin
		var key := "%s|%d|%d" % [s.texture.resource_path, roundi(at.x / 3.0), roundi(at.y / 3.0)]
		if seen.has(key):
			out.append([s, seen[key]])
		seen[key] = s
	return out
