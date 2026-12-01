class_name UiFitScan
extends RefCounted
## Looks for anything a player could see running off the 480x270 menu screen:
## a visible Control whose box leaves it (once the boxes that clip it are
## taken into account), or a Label whose text spills past it. Used by
## tests/ui_fit_test.gd on every screen with its worst-case content.

const SCREEN := Rect2(Vector2.ZERO, Vector2(480, 270))
## A thing a little past an edge is a rounding error, not a clipped letter.
const SLACK := 1.0


## Lines like "HUD/Card/Title: text spills (-3, 10, 210, 12)", one per problem
## among everything under UI layers (scaled CanvasLayers) in [param root].
static func scan(root: Node) -> PackedStringArray:
	var found := PackedStringArray()
	for layer in _ui_layers(root):
		if layer.visible:
			_walk(layer, layer, Rect2(Vector2(-1e6, -1e6), Vector2(2e6, 2e6)), found)
	return found


static func _ui_layers(root: Node) -> Array[Node]:
	var layers: Array[Node] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		var scaled := Vector2(UiScale.FACTOR, UiScale.FACTOR)
		# a menu layer, or a screen that scales itself (the title)
		if (node is CanvasLayer and node.scale == scaled) or (node is Control and node.scale == scaled):
			layers.append(node)
			if node is CanvasLayer:
				continue
		stack.append_array(node.get_children())
	return layers


static func _walk(node: Node, layer: Node, clip: Rect2, found: PackedStringArray) -> void:
	for child in node.get_children():
		if child is CanvasLayer:
			continue
		var child_clip := clip
		if child is CanvasItem:
			if not child.visible:
				continue
			if child.modulate.a < 0.05 or child.self_modulate.a < 0.05 and not child is Label:
				continue
		if child is Control:
			var control := child as Control
			var rect := _rect(control, layer)
			if control.clip_contents or control is ScrollContainer:
				child_clip = clip.intersection(rect)
				if not child_clip.has_area():
					continue
			var shown := rect.intersection(clip)
			if shown.has_area() or rect.size == Vector2.ZERO:
				if control.is_visible_in_tree() and not _screen_sized(rect):
					if rect.has_area() and clip.encloses(rect) and not SCREEN.grow(SLACK).encloses(rect):
						found.append("%s: box leaves the screen %s" % [_path(control, layer), rect])
			if control is Label and control.is_visible_in_tree():
				var text := _text_rect(control as Label, layer)
				if text.has_area() and clip.encloses(text) and not SCREEN.grow(SLACK).encloses(text):
					found.append("%s: text '%s' leaves the screen %s" % [_path(control, layer), (control as Label).text.left(40), text])
		_walk(child, layer, child_clip, found)


## A control's box on the menu screen, with any scale it or its parents have.
static func _rect(control: Control, layer: Node) -> Rect2:
	var to_screen := control.get_global_transform()
	if layer is Control:
		to_screen = (layer as Control).get_global_transform().affine_inverse() * to_screen
	return to_screen * Rect2(Vector2.ZERO, control.size)


## A full-screen backdrop (a shade, a veil) is meant to cover the edges.
static func _screen_sized(rect: Rect2) -> bool:
	return rect.size.x >= SCREEN.size.x - 1 and rect.size.y >= SCREEN.size.y - 1


## Where a label's text actually lands (it can be wider than its box).
static func _text_rect(label: Label, layer: Node) -> Rect2:
	if label.text == "" or label.clip_text or label.autowrap_mode != TextServer.AUTOWRAP_OFF:
		return Rect2()
	var box := _rect(label, layer)
	var size := label.get_minimum_size()
	var x := box.position.x
	match label.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			x = box.get_center().x - size.x / 2.0
		HORIZONTAL_ALIGNMENT_RIGHT:
			x = box.end.x - size.x
	return Rect2(Vector2(x, box.position.y), Vector2(size.x, box.size.y))


static func _path(node: Node, layer: Node) -> String:
	var parts: Array[String] = []
	var at := node
	while at != null and at != layer.get_parent():
		parts.push_front(str(at.name))
		at = at.get_parent()
	return "/".join(parts)
