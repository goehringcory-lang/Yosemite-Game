extends SceneTree
## Draws the icon for the bottle of whiskey Cobble wants at Glen Aulin, sold
## at the Village Store (assets/sprites/gear/whiskey.png, 32×32, a store
## item). See the quest "Megatron's Match" (cobble_megatron_match).
## Run: godot --headless --path . -s res://tools/npcgen/cobble_icons.gd

const OUT := "res://assets/sprites/gear/"
const OUTLINE := Color("15141c")

var im: Image


func _init() -> void:
	whiskey().save_png(ProjectSettings.globalize_path(OUT + "whiskey.png"))
	print("drew whiskey")
	quit()


func px(x: int, y: int, hex: String) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, Color(hex))


func rect(x0: int, y0: int, w: int, h: int, hex: String) -> void:
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			px(x, y, hex)


## Outlines every opaque pixel's empty neighbours.
func outline() -> void:
	var src := im.duplicate()
	for y in im.get_height():
		for x in im.get_width():
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < im.get_width() and q.y < im.get_height() and src.get_pixel(q.x, q.y).a > 0.0:
					im.set_pixel(x, y, OUTLINE)
					break


## A square-shouldered fifth of amber whiskey: a red wax-dipped cap, a cream
## label with a black band, the glass catching the light on its left.
func whiskey() -> Image:
	im = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	# the body of the bottle: amber, darker to the right
	rect(10, 12, 12, 17, "b8681e")
	rect(18, 12, 4, 17, "8a4612")
	rect(10, 28, 12, 1, "6a3410")
	# the shoulders and the neck
	rect(11, 10, 10, 2, "a85c1a")
	rect(12, 9, 8, 1, "a85c1a")
	rect(14, 4, 4, 5, "a85c1a")
	rect(17, 4, 1, 5, "7a3e10")
	# the red wax cap, dripping
	rect(13, 1, 6, 4, "b8281e")
	rect(13, 1, 6, 1, "e0483a")
	px(14, 5, "b8281e")
	px(17, 6, "b8281e")
	# the label: cream, a black band, a little gold
	rect(11, 16, 10, 9, "efe4c8")
	rect(11, 18, 10, 2, "2a2420")
	px(13, 18, "d8a830")
	px(16, 18, "d8a830")
	px(19, 18, "d8a830")
	rect(13, 21, 6, 1, "8a4612")
	rect(14, 23, 4, 1, "8a4612")
	rect(19, 16, 2, 9, "d6cab0")
	# the glint down the glass
	for y in range(12, 16):
		px(11, y, "f0c878")
	px(11, 26, "f0c878")
	px(11, 27, "e0a050")
	px(15, 5, "f0c878")
	outline()
	return im
