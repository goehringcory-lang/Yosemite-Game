class_name UiInkScan
extends RefCounted
## Looks for words a player couldn't read because their ink doesn't suit what
## they sit on: pale letters on a cream card, or dark ink straight on the world.
## Used by tests/ui_fit_test.gd on every screen, and by tests/ui_ink_test.gd.

## Letters at least this bright are pale, and at most this bright are dark.
const PALE := 0.45
const DARK := 0.2


## One line for each visible Label under [param root] in the wrong ink.
static func scan(root: Node) -> PackedStringArray:
	var found := PackedStringArray()
	_walk(root, false, found)
	return found


static func _walk(node: Node, paper: bool, found: PackedStringArray) -> void:
	if node is CanvasItem and not node.visible or node is CanvasLayer and not node.visible:
		return
	if node is Control and node.theme != null:
		paper = node.theme == UiInk.PAPER_THEME
	if node is Label and node.is_visible_in_tree() and node.text.strip_edges() != "" and node.modulate.a > 0.05:
		var label := node as Label
		# an outline of the other shade makes a word readable on anything
		if label.get_theme_constant("outline_size") == 0:
			var light := luminance(label.get_theme_color("font_color"))
			# a label with a card of its own needs the paper theme too
			if paper and light > PALE:
				found.append("%s: pale letters on paper: %s" % [label.get_path(), label.text.left(30)])
			elif not paper and light < DARK:
				found.append("%s: dark letters off the paper: %s" % [label.get_path(), label.text.left(30)])
	for child in node.get_children():
		_walk(child, paper, found)


## How bright a colour is to the eye, 0 to 1 (WCAG's relative luminance).
static func luminance(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


## WCAG contrast of [param ink] on [param paper]: 1 is none, 4.5 reads well.
static func contrast(ink: Color, paper: Color) -> float:
	var a := luminance(paper.blend(ink))
	var b := luminance(paper)
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)
