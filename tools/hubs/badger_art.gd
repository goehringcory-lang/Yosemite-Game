extends "res://tools/hubs/valley_art.gd"
## Glacier Point Road pixel art, in the Village's style (valley_art.gd):
##
## - The Badger Pass ski lodge (1935), a long, low chalet in the park's rustic
##   style: dark brown board siding, a broad green roof with deep eaves and
##   one steep gable over the front, big windows, and a sundeck facing the
##   slopes.
## - A chairlift line seen from above: the bottom bullwheel terminal, steel
##   towers up the hill with the haul rope and chairs hung between them, and
##   the top terminal.
## - A rack of skis, and the winter gate where the road closes beyond the ski
##   area.
## - The Ostrander ski hut (1941): two stories of rough granite under a steep
##   gabled roof, with small-paned windows.
##
## Drawn at 16px scale into assets/sprites/badger_pass/;
## tools/hubs/rebuild_glacier_road.sh upgrades them onto the 32px grid.

const BP_OUT := "res://assets/sprites/badger_pass/"
## The chairlift's length in px at 16px scale (the builder lays it uphill).
const LIFT_LEN := 208
const LIFT_W := 26
const GREEN_ROOF := ["1c2a22", "2a4030", "3a5640", "4d6e50", "658a64", "84a67c"]
const SHAKE_ROOF := ["2a2622", "3e3832", "564e44", "6e6456", "887c6a", "a49882"]
const STEEL_RAMP := ["24262a", "3a3e44", "565c64", "7a828c", "a4acb4"]
const CHAIR_RAMP := ["1a2c4a", "24406a", "34588c", "4a74aa"]


func save_badger() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BP_OUT))
	var lodge := lodge()
	_bp_write(lodge[0], "badger_lodge")
	_bp_write(lodge[1], "badger_lodge_glow")
	var hut := ostrander_hut()
	_bp_write(hut[0], "ostrander_hut")
	_bp_write(hut[1], "ostrander_hut_glow")
	_bp_write(lift_line(), "lift_line")
	_bp_write(ski_rack(), "ski_rack")
	_bp_write(road_gate(), "road_gate")


func _bp_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(BP_OUT + sprite_name + ".png"))


## The lodge: the Village's building generator with the lodge's materials,
## and a sundeck along the front with chairs set out toward the slopes.
func lodge() -> Array:
	var built := building("badger_lodge", {
		"size": Vector2i(112, 52), "wall": "board", "tone": 1, "label": "BADGER PASS", "seed": 1935,
		"roof": GREEN_ROOF, "windows": [12, 24, 36, 76, 88, 100], "chalet": true, "chimney": 22,
		"scale": 1.4, "dark": true})
	var im: Image = built[0]
	var w := im.get_width()
	var h := im.get_height()
	# the sundeck: a railed timber deck along the front, with rows of chairs
	var deck_y := h - 8
	K.rect(im, 4, deck_y, w - 8, 5, timber[2])
	for x in range(4, w - 4):
		if x % 3 == 0:
			K.px(im, x, deck_y + 1, timber[1])
	K.hline(im, 4, deck_y, w - 8, timber[4])
	for x in range(6, w - 6, 6):
		if absi(x - w / 2) < 12:
			continue
		K.vline(im, x, deck_y - 4, 4, timber[3])
	K.hline(im, 4, deck_y - 4, w / 2 - 16, timber[4])
	K.hline(im, w / 2 + 12, deck_y - 4, w / 2 - 16, timber[4])
	# deck chairs, in faded red and blue
	for i in 6:
		var cx := 12 + i * 16 + (8 if i >= 3 else 0)
		if absi(cx - w / 2) < 14:
			continue
		var col := Color("b04a3a") if i % 2 == 0 else Color("3a6aa0")
		K.rect(im, cx, deck_y + 1, 4, 2, col)
		K.px(im, cx, deck_y, col.darkened(0.3))
	K.outline(im, Color("231a16"))
	return [im, built[1]]


## The Ostrander hut: rough granite, two stories, a steep roof of shakes.
func ostrander_hut() -> Array:
	return building("ostrander_hut", {
		"size": Vector2i(56, 56), "wall": "stone", "seed": 1941, "roof": SHAKE_ROOF,
		"windows": [12, 44], "chalet": true, "chimney": 44, "scale": 1.2, "dark": true})


## A chairlift from above, bottom terminal at the foot of the sprite and the
## top terminal at its head: towers every 52 px, two haul ropes, chairs.
func lift_line() -> Image:
	var w := LIFT_W
	var h := LIFT_LEN
	var im := K.make(w, h)
	var steel := _ramp(STEEL_RAMP)
	var chair := _ramp(CHAIR_RAMP)
	var cx := w / 2
	# the haul rope, up one side and down the other
	for y in range(10, h - 14):
		K.px(im, cx - 6, y, steel[1])
		K.px(im, cx + 6, y, steel[1])
	# towers: a shadowed post with a crossarm and sheave trains each side
	for ty in range(h - 40, 14, -52):
		K.shadow(im, cx + 3, ty + 2, 6.0, 1.6, 0.3)
		K.rect(im, cx - 1, ty - 10, 3, 12, steel[2])
		K.vline(im, cx - 1, ty - 10, 12, steel[3])
		K.rect(im, cx - 8, ty - 11, 17, 2, steel[2])
		K.hline(im, cx - 8, ty - 11, 17, steel[4])
		for s in [-6, 6]:
			K.rect(im, cx + s - 1, ty - 12, 3, 4, steel[1])
	# chairs every 26 px, alternating up and down the line
	var i := 0
	for y in range(22, h - 22, 13):
		var side := -6 if i % 2 == 0 else 6
		K.px(im, cx + side, y - 1, steel[0])
		K.rect(im, cx + side - 3, y, 7, 3, chair[1])
		K.hline(im, cx + side - 3, y, 7, chair[3])
		K.hline(im, cx + side - 3, y + 3, 7, steel[0])
		i += 1
	# the bottom terminal: the bullwheel over its drive house
	var by := h - 14
	K.shadow(im, cx, h - 2, 12.0, 2.0, 0.3)
	K.rect(im, cx - 9, by, 19, 12, timber[2])
	K.hline(im, cx - 9, by, 19, timber[4])
	K.rect(im, cx - 3, by + 5, 6, 7, timber[0])
	K.ellipse(im, cx, by - 1, 9.0, 3.0, steel[2])
	K.ring(im, cx, by - 1, 9.0, 3.0, steel[0])
	# the top terminal: the return bullwheel on its frame
	K.rect(im, cx - 2, 4, 5, 8, steel[1])
	K.ellipse(im, cx, 5, 8.0, 3.0, steel[2])
	K.ring(im, cx, 5, 8.0, 3.0, steel[0])
	K.outline(im, Color("231a16"))
	return im


## A wooden rack with skis and poles leaning on it.
func ski_rack() -> Image:
	var w := 28
	var h := 18
	var im := K.make(w, h)
	K.shadow(im, w / 2.0, h - 2.0, w / 2.0 - 2.0, 1.8, 0.3)
	K.rect(im, 2, 8, w - 4, 2, timber[3])
	K.hline(im, 2, 8, w - 4, timber[5])
	K.vline(im, 3, 8, 9, timber[2])
	K.vline(im, w - 4, 8, 9, timber[2])
	var cols := [Color("c8402a"), Color("2a6ab0"), Color("e8c040"), Color("3a8a4a"), Color("e0e0e0")]
	for i in 6:
		var x := 5 + i * 3
		var col: Color = cols[i % cols.size()]
		K.vline(im, x, 1 + (i % 2), 15 - (i % 2), col)
		K.px(im, x, 1 + (i % 2), col.lightened(0.4))
	K.vline(im, w - 7, 3, 13, iron[2])
	K.vline(im, w - 9, 4, 12, iron[2])
	K.outline(im, Color("231a16"))
	return im


## The swing gate where the road closes beyond Badger Pass in winter,
## standing open beside the road.
func road_gate() -> Image:
	var w := 40
	var h := 16
	var im := K.make(w, h)
	K.shadow(im, 8.0, h - 2.0, 6.0, 1.6, 0.3)
	K.rect(im, 3, 3, 3, 12, iron[2])
	K.vline(im, 3, 3, 12, iron[3])
	for x in range(6, w - 2):
		var col := Color("e8c040") if ((x - 6) / 4) % 2 == 0 else Color("1e1e22")
		K.px(im, x, 5, col)
		K.px(im, x, 6, col.darkened(0.25))
	K.rect(im, w - 6, 3, 4, 3, Color("c8402a"))
	K.outline(im, Color("231a16"))
	return im
