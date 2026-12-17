extends SceneTree
## Draws the icons for the night sky line (Stargazing, Dara Whitlow's
## quests): the red headlamp filter (gear red_lens), the sky quality meter
## (story item sky_quality_meter), the planisphere (story item star_chart)
## and the green laser pointer (gear green_laser), 32×32 in
## assets/sprites/gear/.
## Run: godot --headless --path . -s res://tools/npcgen/night_sky_icons.gd
## The shipped icons are the icon set's hand-drawn masters
## (tools/icons/masters/night_sky.py): after this, run
## python3 tools/icons/icon_set.py --only red_lens,sky_quality_meter,star_chart,green_laser

const OUT := "res://assets/sprites/gear/"
const OUTLINE := Color("15141c")

var im: Image


func _init() -> void:
	for pair: Array in [["red_lens", red_lens()], ["sky_quality_meter", meter()], ["star_chart", star_chart()], ["green_laser", laser()]]:
		(pair[1] as Image).save_png(ProjectSettings.globalize_path(OUT + str(pair[0]) + ".png"))
		print("drew ", pair[0])
	quit()


func px(x: int, y: int, hex: String) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, Color(hex))


func rect(x0: int, y0: int, w: int, h: int, hex: String) -> void:
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			px(x, y, hex)


func disc(cx: float, cy: float, r: float, hex: String) -> void:
	for y in im.get_height():
		for x in im.get_width():
			if Vector2(x + 0.5 - cx, y + 0.5 - cy).length() <= r:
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


## A round red filter that clips over a headlamp's lens: a black rubber
## rim, deep red glass with a highlight, and the clip tab.
func red_lens() -> Image:
	im = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	disc(16, 17, 11, "2a2a30")
	disc(16, 17, 9, "8a1a14")
	disc(15, 16, 7, "b8281e")
	disc(13, 14, 3, "e0483a")
	px(12, 13, "f8a090")
	px(13, 12, "f8a090")
	rect(14, 3, 4, 4, "3a3a42")
	rect(14, 3, 4, 1, "5a5a62")
	outline()
	return im


## A sky quality meter: a small black box with a lens at the top end and a
## little red-lit readout on its face.
func meter() -> Image:
	im = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	rect(10, 6, 12, 22, "2c2c34")
	rect(10, 6, 1, 22, "4a4a54")
	rect(21, 6, 1, 22, "1a1a20")
	# the lens, up top
	rect(13, 3, 6, 3, "3a3a42")
	rect(14, 3, 4, 2, "5a7a9a")
	px(14, 3, "a8c8e8")
	# the readout: red digits on black
	rect(12, 10, 8, 5, "100808")
	for x: int in [13, 15, 18]:
		rect(x, 11, 1, 3, "e04030")
	px(14, 11, "e04030")
	px(14, 13, "e04030")
	px(17, 13, "e04030")
	# the button
	rect(14, 19, 4, 3, "6a6a72")
	rect(14, 19, 4, 1, "9a9aa2")
	outline()
	return im


## A planisphere: a round star wheel in a square card holder, deep blue
## with a scatter of stars and the oval window.
func star_chart() -> Image:
	im = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	rect(4, 4, 24, 24, "d8cfb8")
	rect(4, 4, 24, 1, "efe8d4")
	rect(4, 27, 24, 1, "a89e86")
	disc(16, 16, 10, "1e2a4a")
	disc(16, 15, 7.5, "2e4070")
	for p: Vector2i in [Vector2i(12, 12), Vector2i(18, 11), Vector2i(15, 15), Vector2i(20, 17), Vector2i(11, 18), Vector2i(17, 20), Vector2i(14, 10), Vector2i(21, 13)]:
		px(p.x, p.y, "f0e8c0")
	px(16, 16, "ffffff")
	rect(15, 5, 2, 2, "8a2a20")
	outline()
	return im


## A slim green laser pointer: a dark barrel with a pocket clip and a
## button, aimed up and right, and a short green beam from its tip.
func laser() -> Image:
	im = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for i in 16:
		var x := 6 + i
		var y := 25 - i
		rect(x, y, 2, 2, "3a3e46")
		px(x, y, "6a707a")
	# the button and the clip
	px(12, 19, "40c050")
	px(13, 18, "40c050")
	for i in 5:
		px(9 + i, 24 - i, "9aa0aa")
	# the beam, fading out
	for i in 7:
		var c := "c8ffb8" if i < 3 else ("60e070" if i < 5 else "2a8a3a")
		px(23 + i, 9 - i, c)
	outline()
	# the beam has no outline
	for i in 7:
		var c := "c8ffb8" if i < 3 else ("60e070" if i < 5 else "2a8a3a")
		px(23 + i, 9 - i, c)
	return im
