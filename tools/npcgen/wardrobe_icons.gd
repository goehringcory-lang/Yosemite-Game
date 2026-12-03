extends SceneTree
## Draws the icons of wearables that had none (Wardrobe.WEARABLES): the
## yellow Search and Rescue team shirt Mateo hands you at Camp 4. A 32×32
## icon in assets/sprites/gear/, lit from the upper left like the rest of
## the backpack, with the same dark rim.
## Run: godot --headless --path . -s res://tools/npcgen/wardrobe_icons.gd

const ICONS := "res://assets/sprites/gear/"
const OUTLINE := Color("2a1f1a")
const HI := "f6d860"
const MID := "e8b820"
const DK := "b88a10"
const DEEP := "8a6408"
const CROSS := "b3362b"

var im: Image


func _init() -> void:
	_save(sar_shirt(), ICONS + "sar_shirt.png")
	quit()


func _save(image: Image, path: String) -> void:
	image.save_png(ProjectSettings.globalize_path(path))
	print("drew ", path.get_file())


func rect(x: int, y: int, w: int, h: int, hex: String) -> void:
	im.fill_rect(Rect2i(x, y, w, h).intersection(Rect2i(Vector2i.ZERO, im.get_size())), Color(hex))


func px(x: int, y: int, hex: String) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, Color(hex))


## A dark edge round everything drawn (any clear pixel next to a solid one).
func _outline() -> void:
	var src := im.duplicate()
	var size := im.get_size()
	for y in size.y:
		for x in size.x:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var p := Vector2i(x, y) + d
				if p.x >= 0 and p.y >= 0 and p.x < size.x and p.y < size.y and src.get_pixelv(p).a > 0.0:
					im.set_pixel(x, y, OUTLINE)
					break


## The team shirt laid flat: short sleeves out, a ringed collar, a red
## cross on a white badge on the chest, and a fold down the shaded right side.
func sar_shirt() -> Image:
	im = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	# body
	rect(9, 6, 14, 22, MID)
	rect(9, 6, 3, 22, HI)
	rect(20, 6, 3, 22, DK)
	rect(9, 26, 14, 2, DK)
	# sleeves, angled down and out
	for i in 7:
		rect(3 + i / 2, 7 + i, 6 - i / 2, 1, HI if i < 3 else MID)
		rect(23, 7 + i, 6 - i / 2, 1, DK if i < 4 else DEEP)
	rect(3, 13, 4, 1, DK)
	rect(25, 13, 4, 1, DEEP)
	# the shoulders' slope into the collar
	rect(10, 4, 4, 2, HI)
	rect(18, 4, 4, 2, MID)
	# the collar: a darker ring round a scooped neck
	rect(13, 4, 6, 1, DEEP)
	rect(14, 5, 4, 2, DEEP)
	rect(15, 5, 2, 1, Color(0, 0, 0, 0).to_html())
	px(13, 5, DK)
	px(18, 5, DK)
	# the team mark: a white badge with a dark cross, on the left chest
	rect(11, 8, 6, 6, "f5eee0")
	for c: Vector2i in [Vector2i(11, 8), Vector2i(16, 8), Vector2i(11, 13), Vector2i(16, 13)]:
		px(c.x, c.y, MID)
	rect(13, 9, 2, 4, CROSS)
	rect(12, 10, 4, 2, CROSS)
	# a fold down the middle and the hem's stitching
	rect(17, 14, 1, 12, DK)
	for x in range(10, 22, 2):
		px(x, 25, DK)
	_outline()
	return im
