extends SceneTree
## Draws the five pages of the Guardian's Rounds (GuardianRounds), one for
## each High Sierra Camp, each on different paper in a different hand:
## a camp menu (Glen Aulin), a school exercise page (May Lake), a sack-lunch
## bag (Sunrise), a field-notebook leaf (Merced Lake) and a weather card
## (Vogelsang). 32×32, lit from the upper left like the rest of the backpack.
## Run: godot --headless --path . -s res://tools/high_sierra/rounds_icons.gd

const OUT := "res://assets/sprites/gear/"
const OUTLINE := Color("2a1f1a")

## camp -> [paper, paper shadow, ink, ruled lines ("" for none), tilt]
const PAPERS := {
	"glen_aulin": ["f0e8d4", "d0c4a8", "6a6a6a", "", -1],
	"may_lake": ["f4f0e4", "d4ccb8", "2e3a6a", "9ab4d0", 0],
	"sunrise": ["c8a878", "a08458", "2e4a8a", "", 1],
	"merced_lake": ["e8e4c8", "c4c0a0", "4a4a4a", "a8c0a0", 0],
	"vogelsang": ["e4ecf0", "b8c4cc", "5a5a6a", "", -1],
}

var im: Image


func _init() -> void:
	for camp: String in PAPERS:
		page(PAPERS[camp]).save_png(ProjectSettings.globalize_path(OUT + "rounds_page_%s.png" % camp))
		print("drew rounds_page_%s" % camp)
	quit()


func page(spec: Array) -> Image:
	im = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	var paper := Color(spec[0])
	var shadow := Color(spec[1])
	var ink := Color(spec[2])
	var tilt: int = spec[4]
	for y in range(4, 29):
		var shift := int(round(float(y - 16) * tilt / 12.0))
		var x0 := 7 + shift
		var x1 := 25 + shift
		for x in range(x0, x1):
			var c := paper
			if x >= x1 - 2 or y >= 27:
				c = shadow
			if x == x0 or x == x1 - 1 or y == 4 or y == 28:
				c = OUTLINE
			im.set_pixel(x, y, c)
		if spec[3] != "" and y > 6 and y < 27 and y % 3 == 0:
			for x in range(x0 + 1, x1 - 2):
				im.set_pixel(x, y, Color(spec[3]))
		# a few lines of writing, and a blank line at the foot with one short new line
		if y > 6 and y < 22 and y % 3 == 1:
			var w := 10 + (y * 7) % 5
			for x in range(x0 + 3, min(x0 + 3 + w, x1 - 3)):
				if (x + y) % 4 != 0:
					im.set_pixel(x, y, ink)
		if y == 25:
			for x in range(x0 + 3, x0 + 9):
				im.set_pixel(x, y, Color("2a1f1a"))
	return im
