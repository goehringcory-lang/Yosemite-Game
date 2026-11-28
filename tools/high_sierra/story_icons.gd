extends SceneTree
## Draws the two story items of the High Sierra Camps stories
## (HighSierraStory): the canvas mail sack Michael Kochakji sends down to
## Glen Aulin (assets/sprites/gear/hsc_mail_sack.png) and Ranger Hodges's
## patrol log for Merced Lake (hsc_patrol_log.png). 32×32, lit from the upper
## left like the rest of the backpack (see tools/npcgen/post_icons.gd).
## Run: godot --headless --path . -s res://tools/high_sierra/story_icons.gd

const OUT := "res://assets/sprites/gear/"
const OUTLINE := Color("2a1f1a")
const CANVAS_HI := "d8ccaa"
const CANVAS := "b8aa84"
const CANVAS_DK := "8e8262"
const CORD := "6e4e26"
const INK := "3a3a5a"
const RED := "a83a2a"
const LEATHER_HI := "7a8a5a"
const LEATHER := "5a6a42"
const LEATHER_DK := "3e4a2e"
const PAGE := "f0e8d4"
const PAGE_DK := "d0c4a8"
const GOLD := "d8b04a"

var im: Image


func _init() -> void:
	sack().save_png(ProjectSettings.globalize_path(OUT + "hsc_mail_sack.png"))
	print("drew hsc_mail_sack")
	log_book().save_png(ProjectSettings.globalize_path(OUT + "hsc_patrol_log.png"))
	print("drew hsc_patrol_log")
	quit()


func rect(x: int, y: int, w: int, h: int, hex: String) -> void:
	im.fill_rect(Rect2i(x, y, w, h), Color(hex))


func px(x: int, y: int, hex: String) -> void:
	im.set_pixel(x, y, Color(hex))


## A canvas mail sack, cinched at the neck with a cord and a brass tag, with
## "U.S. MAIL" stencilled in red on the front.
func sack() -> Image:
	im = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	# the gathered neck and the cord
	rect(13, 4, 6, 4, CANVAS_HI)
	rect(17, 4, 2, 4, CANVAS)
	rect(12, 8, 8, 2, CORD)
	rect(20, 9, 3, 3, GOLD)
	# the body bulges out below the neck: rows of widths
	var widths := [12, 16, 18, 20, 20, 20, 20, 20, 20, 20, 20, 19, 18, 16]
	for i in widths.size():
		var w: int = widths[i]
		var x0 := 16 - w / 2
		rect(x0, 10 + i, w, 1, CANVAS)
		rect(x0, 10 + i, 3, 1, CANVAS_HI)
		rect(x0 + w - 4, 10 + i, 4, 1, CANVAS_DK)
	rect(9, 24, 14, 1, CANVAS_DK)
	# a seam down the middle and the red stencil
	rect(16, 11, 1, 12, CANVAS_DK)
	for x in [8, 10, 12]:
		rect(x, 16, 1, 3, RED)
	rect(18, 16, 6, 1, RED)
	rect(18, 18, 6, 1, RED)
	rect(9, 20, 14, 1, RED)
	_outline()
	return im


## A green clothbound field logbook, a little open so the pages show, with
## a pencil in the spine and a gold ranger's badge stamped on the cover.
func log_book() -> Image:
	im = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	# pages showing along the right and bottom
	rect(8, 7, 18, 19, PAGE)
	rect(8, 25, 18, 1, PAGE_DK)
	rect(25, 8, 1, 17, PAGE_DK)
	# the cover
	rect(6, 6, 18, 19, LEATHER)
	rect(6, 6, 18, 2, LEATHER_HI)
	rect(6, 6, 3, 19, LEATHER_DK)
	rect(22, 8, 2, 17, LEATHER_DK)
	# badge (a small shield) and a label
	rect(13, 10, 6, 5, GOLD)
	rect(14, 15, 4, 1, GOLD)
	px(15, 16, GOLD)
	px(16, 16, GOLD)
	px(15, 12, LEATHER_DK)
	px(16, 12, LEATHER_DK)
	rect(11, 19, 10, 3, PAGE)
	rect(12, 20, 8, 1, INK)
	# a pencil tucked in the spine
	rect(4, 4, 2, 20, "e0b040")
	rect(4, 24, 2, 2, "e8c8a0")
	px(4, 26, "3a3a3a")
	_outline()
	return im


## A dark outline round everything drawn, like every other icon.
func _outline() -> void:
	var src := im.duplicate()
	for y in 32:
		for x in 32:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var p := Vector2i(x, y) + d
				if p.x >= 0 and p.y >= 0 and p.x < 32 and p.y < 32 and src.get_pixelv(p).a > 0.0:
					im.set_pixel(x, y, OUTLINE)
					break
