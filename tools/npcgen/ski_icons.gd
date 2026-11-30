extends SceneTree
## Draws the Badger Pass ski icons: the telemark skis Marit Solberg gives you
## at the Nordic Center (assets/sprites/gear/skis.png, 64×64, drawn on a 32×32
## grid and doubled like the puffy), and her snow thermometer that you fetch
## from Summit Meadow (snow_thermometer.png, 32×32, a story item). See
## SkiArea and SkiMinigame.
## Run: godot --headless --path . -s res://tools/npcgen/ski_icons.gd

const OUT := "res://assets/sprites/gear/"
const OUTLINE := Color("15141c")

var im: Image


func _init() -> void:
	var big := skis()
	big.resize(64, 64, Image.INTERPOLATE_NEAREST)
	big.save_png(ProjectSettings.globalize_path(OUT + "skis.png"))
	print("drew skis")
	thermometer().save_png(ProjectSettings.globalize_path(OUT + "snow_thermometer.png"))
	print("drew snow_thermometer")
	quit()


func px(x: int, y: int, hex: String) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, Color(hex))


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


## A pair of old rental-fleet telemark skis standing up side by side: deep
## blue tops with a yellow stripe, turned-up tips, steel edges, three-pin
## bindings with their cables, and a pole either side.
func skis() -> Image:
	im = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	# the poles: thin steel, red grips, baskets near the foot
	for x in [5, 26]:
		for y in range(5, 30):
			px(x, y, "8a9098")
		for y in range(3, 7):
			px(x, y, "c8402a")
		px(x, 3, "f07a52")
		for d in [-1, 1]:
			px(x + d, 26, "3a3a40")
		px(x, 26, "3a3a40")
	# the skis
	for k in 2:
		var x0 := 10 + k * 8
		for y in range(4, 31):
			px(x0, y, "bdb8ae") # the steel edge
			px(x0 + 1, y, "3a86a8")
			px(x0 + 2, y, "23567a")
			px(x0 + 3, y, "bdb8ae")
		# a yellow stripe down the middle
		for y in range(6, 29, 2):
			px(x0 + 1, y, "e8c040")
		# the tip curls up and back
		px(x0 + 1, 3, "3a86a8")
		px(x0 + 2, 3, "23567a")
		px(x0 + 1, 2, "23567a")
		px(x0 + 2, 2, "23567a")
		# the binding: a black toe piece with its cable round the heel
		for y in range(14, 17):
			for x in range(x0, x0 + 4):
				px(x, y, "2a2a30")
		px(x0 + 1, 14, "4a4a52")
		for y in range(17, 22):
			px(x0, y, "8a9098")
			px(x0 + 3, y, "8a9098")
	outline()
	return im


## Marit's snow thermometer: a steel dial on a long probe, its needle well
## below freezing, with a red tag on a string.
func thermometer() -> Image:
	im = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	# the probe
	for y in range(14, 30):
		px(16, y, "bdb8ae")
		px(17, y, "8a9098")
	px(16, 30, "6a7078")
	# the dial
	var c := Vector2(16.5, 9.5)
	for y in 20:
		for x in 32:
			var d := Vector2(x, y).distance_to(c)
			if d <= 7.2:
				px(x, y, "8a9098" if d > 6.0 else ("f5eee0" if d < 5.2 else "d6d0c4"))
	# ticks and the blue cold band
	for a in range(0, 360, 45):
		var p := c + Vector2.from_angle(deg_to_rad(a)) * 4.6
		px(int(p.x), int(p.y), "6a7078")
	px(12, 12, "3a86a8")
	px(13, 13, "3a86a8")
	px(12, 11, "3a86a8")
	# the needle, pointing down and left: well below freezing
	for i in 5:
		px(16 - i / 2, 10 + i / 2, "c8402a")
	px(16, 9, "2a2a30")
	# a red tag on a string
	px(20, 15, "6a7078")
	px(21, 16, "6a7078")
	for y in range(17, 21):
		for x in range(21, 25):
			px(x, y, "c8402a")
	px(22, 18, "f07a52")
	outline()
	return im
