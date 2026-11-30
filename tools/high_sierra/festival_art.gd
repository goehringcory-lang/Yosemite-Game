extends SceneTree
## Draws the art of the High Sierra Camps' festivals (Festivals.CAMP_FESTIVALS):
## the keepsakes and things you carry (32×32 icons in assets/sprites/gear/,
## lit from the upper left like the rest of the backpack) and the props the
## crews put out (CampFestivalSite): Megatron, the cardboard-box bear of Glen
## Aulin, half built and finished, and Sunrise Prom's bedsheet banner.
## Run: godot --headless --path . -s res://tools/high_sierra/festival_art.gd

const ICONS := "res://assets/sprites/gear/"
const PROPS := "res://assets/sprites/high_sierra/festival/"
const OUTLINE := Color("2a1f1a")
const BOX_HI := "e2bd84"
const BOX := "c99a5e"
const BOX_MID := "b0834c"
const BOX_DK := "8a6036"
const BOX_EDGE := "5e3e22"
const TAPE := "d9c9a0"
const TAPE_DK := "b8a67c"
const PRINT_RED := "a8402e"
const PRINT_BLUE := "3e5a8a"
const MARKER := "2e2a34"
const TIN_HI := "f4f4f0"
const TIN := "c4c8cc"
const TIN_DK := "8a9098"
const GOLD_HI := "fff0a0"
const GOLD := "e0b23c"
const GOLD_DK := "9a7020"
const SHEET := "f2ede0"
const SHEET_DK := "d4ccb8"
const POLE := "6a4a2c"
const POLE_DK := "4a3220"

var im: Image
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PROPS))
	_save(flattened_box(), ICONS + "flattened_box.png")
	_save(corsage(), ICONS + "paper_corsage.png")
	_save(crown(), ICONS + "tinfoil_crown.png")
	_save(ear(), ICONS + "megatron_ear.png")
	_save(spatula(), ICONS + "golden_spatula.png")
	_save(patch(), ICONS + "space_camp_patch.png")
	_save(megatron(true), PROPS + "megatron.png")
	_save(megatron(false), PROPS + "megatron_half.png")
	_save(prom_banner(), PROPS + "prom_banner.png")
	_save(rocket(), PROPS + "space_rocket.png")
	_save(prom_dress(), ICONS + "prom_dress.png")
	_save(spotting_scope(), ICONS + "spotting_scope.png")
	_save(beach_volleyball(), ICONS + "beach_volleyball.png")
	_save(recycling_cage(), PROPS + "recycling_cage.png")
	_save(costume_trunk(), PROPS + "costume_trunk.png")
	_save(scope_tripod(), PROPS + "scope_tripod.png")
	quit()


func _save(image: Image, path: String) -> void:
	image.save_png(ProjectSettings.globalize_path(path))
	print("drew ", path.get_file())


func rect(x: int, y: int, w: int, h: int, hex: String) -> void:
	im.fill_rect(Rect2i(x, y, w, h).intersection(Rect2i(Vector2i.ZERO, im.get_size())), Color(hex))


func px(x: int, y: int, hex: String) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, Color(hex))


func disc(cx: float, cy: float, r: float, hex: String) -> void:
	for y in range(int(cy - r - 1), int(cy + r + 2)):
		for x in range(int(cx - r - 1), int(cx + r + 2)):
			if Vector2(x + 0.5 - cx, y + 0.5 - cy).length() <= r:
				px(x, y, hex)


func line(a: Vector2, b: Vector2, hex: String, width := 1) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		rect(int(p.x), int(p.y), width, width, hex)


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


## One cardboard box seen from the front: a lit top edge, shaded right and
## bottom, a strip of packing tape down the middle and maybe some print.
func box(x: int, y: int, w: int, h: int, tape := true, marks := true) -> void:
	rect(x, y, w, h, BOX_EDGE)
	rect(x + 1, y + 1, w - 2, h - 2, BOX)
	rect(x + 1, y + 1, w - 2, 2, BOX_HI)
	rect(x + 1, y + 1, 2, h - 2, BOX_HI)
	rect(x + w - 3, y + 2, 2, h - 3, BOX_DK)
	rect(x + 2, y + h - 3, w - 3, 2, BOX_MID)
	# the flaps' seam across the top
	if h > 14:
		rect(x + 1, y + 5, w - 2, 1, BOX_MID)
	if tape and w > 10:
		var tx := x + w / 2 - 1
		rect(tx - 1, y + 1, 4, mini(8, h - 2), TAPE)
		rect(tx + 2, y + 1, 1, mini(8, h - 2), TAPE_DK)
	if marks and w > 14 and h > 14:
		match _rng.randi() % 4:
			0:  # THIS SIDE UP arrows
				for i in 2:
					var ax := x + 4 + i * 5
					var ay := y + h - 10
					rect(ax + 1, ay + 1, 1, 5, PRINT_RED)
					px(ax, ay + 2, PRINT_RED)
					px(ax + 2, ay + 2, PRINT_RED)
					px(ax + 1, ay, PRINT_RED)
			1:  # a printed label block
				rect(x + w - 11, y + h - 10, 7, 5, PRINT_BLUE)
				rect(x + w - 10, y + h - 9, 5, 1, SHEET)
				rect(x + w - 10, y + h - 7, 4, 1, SHEET)
			2:  # a stamped ring (a brand)
				for a in 12:
					var t := a * TAU / 12.0
					px(int(x + w * 0.35 + cos(t) * 3), int(y + h * 0.6 + sin(t) * 3), PRINT_RED)
			_:
				pass


## Signatures and doodles in marker, for the guests who sign Megatron.
func scribbles(x: int, y: int, w: int, h: int, count: int) -> void:
	for i in count:
		var sx := x + _rng.randi_range(0, maxi(w - 8, 1))
		var sy := y + _rng.randi_range(0, maxi(h - 3, 1))
		var prev := Vector2(sx, sy + 1)
		for k in range(1, 7):
			var next := Vector2(sx + k, sy + (_rng.randi() % 3))
			line(prev, next, MARKER)
			prev = next


## Megatron, standing up on his hind legs with his paws in the air: legs,
## a body and a belly, arms and paws, all boxes, and (finished) a head with
## box ears, a box snout, a nose and two pie-tin eyes. Half built he has no
## head and no right arm yet, and a stepladder leans on him.
func megatron(finished: bool) -> Image:
	_rng.seed = 1927
	im = Image.create_empty(112, 136, false, Image.FORMAT_RGBA8)
	var ox := 8
	# legs and feet
	box(ox + 22, 104, 22, 28)
	box(ox + 52, 104, 22, 28)
	rect(ox + 18, 128, 30, 6, BOX_EDGE)
	rect(ox + 19, 128, 28, 5, BOX_MID)
	rect(ox + 50, 128, 30, 6, BOX_EDGE)
	rect(ox + 51, 128, 28, 5, BOX_MID)
	# body, stacked two boxes high
	box(ox + 18, 78, 60, 30)
	box(ox + 20, 52, 56, 30)
	# belly patch: a lighter box face turned the other way
	rect(ox + 33, 62, 30, 38, BOX_EDGE)
	rect(ox + 34, 63, 28, 36, BOX_HI)
	rect(ox + 34, 63, 28, 2, "f0d2a0")
	rect(ox + 59, 64, 3, 35, BOX)
	scribbles(ox + 36, 70, 22, 26, 7 if finished else 3)
	# arms up, paws in the air
	box(ox + 2, 40, 18, 34)
	box(ox, 28, 22, 14, false, false)
	for c in 3:
		rect(ox + 3 + c * 6, 27, 3, 3, BOX_EDGE)
	if finished:
		box(ox + 76, 40, 18, 34)
		box(ox + 74, 28, 22, 14, false, false)
		for c in 3:
			rect(ox + 77 + c * 6, 27, 3, 3, BOX_EDGE)
		# the head: ears, the box, the snout, a nose and pie-tin eyes
		box(ox + 26, 6, 14, 14, false, false)
		box(ox + 56, 6, 14, 14, false, false)
		rect(ox + 29, 9, 8, 8, BOX_DK)
		rect(ox + 59, 9, 8, 8, BOX_DK)
		box(ox + 24, 14, 48, 38, true, false)
		box(ox + 37, 36, 22, 16, false, false)
		rect(ox + 43, 38, 10, 6, "3a2a22")
		rect(ox + 44, 38, 4, 2, "6a5a52")
		rect(ox + 47, 44, 2, 5, "3a2a22")
		rect(ox + 43, 48, 10, 1, "3a2a22")
		for ex in [ox + 35, ox + 61]:
			disc(ex, 28, 6.0, TIN_DK)
			disc(ex, 28, 5.0, TIN)
			disc(ex - 1, 27, 2.5, TIN_HI)
			disc(ex + 1, 29, 1.6, "2a2a30")
		# a tinfoil bow tie, for the occasion
		rect(ox + 40, 52, 6, 6, TIN)
		rect(ox + 50, 52, 6, 6, TIN)
		rect(ox + 45, 53, 6, 4, TIN_DK)
		rect(ox + 41, 53, 2, 2, TIN_HI)
	else:
		# an open box on top where the head will go, and a stepladder
		rect(ox + 26, 46, 44, 7, BOX_EDGE)
		rect(ox + 27, 47, 42, 5, "6a4a2e")
		line(Vector2(ox + 76, 50), Vector2(ox + 98, 132), POLE_DK, 2)
		line(Vector2(ox + 86, 50), Vector2(ox + 104, 132), POLE, 2)
		for r in 6:
			var t := 0.12 + r * 0.15
			var a := Vector2(ox + 76, 50).lerp(Vector2(ox + 98, 132), t)
			var b := Vector2(ox + 86, 50).lerp(Vector2(ox + 104, 132), t)
			line(a, b, POLE, 1)
		# a roll of tape left on his shoulder
		disc(ox + 30, 49, 4.0, TAPE_DK)
		disc(ox + 30, 49, 2.0, Color(0, 0, 0, 0).to_html())
	_outline()
	return im


## Space Camp's rocket: three boxes stood on end, a stovepipe for a nose
## cone, cardboard fins, a porthole drawn in marker and red tape stripes.
func rocket() -> Image:
	_rng.seed = 10130
	im = Image.create_empty(48, 104, false, Image.FORMAT_RGBA8)
	# fins
	for i in 18:
		rect(6 + i / 3, 84 - i, 8 - i / 3, 1, BOX_DK)
		rect(34, 84 - i, 8 - i / 3, 1, BOX_DK)
	rect(4, 84, 12, 16, BOX_MID)
	rect(32, 84, 12, 16, BOX_MID)
	# the three boxes
	box(13, 72, 22, 28, false, false)
	box(13, 46, 22, 28, true, false)
	box(13, 22, 22, 26, true, false)
	# the stovepipe nose
	for i in 20:
		var w := 2 + i
		var c := TIN if i % 4 else TIN_DK
		rect(24 - w / 2, 2 + i, w, 1, c)
		px(24 - w / 2, 2 + i, TIN_HI)
	# a porthole in marker and tape lettering stripes
	disc(24, 34, 5.0, MARKER)
	disc(24, 34, 4.0, "a8d0f0")
	disc(23, 33, 1.5, "f0f8ff")
	for y in [52, 56, 60, 64]:
		rect(19, y, 10, 2, PRINT_RED)
	rect(15, 78, 18, 2, TAPE)
	scribbles(16, 86, 14, 8, 2)
	_outline()
	return im


const FONT := {
	"S": ["111", "100", "111", "001", "111"], "U": ["101", "101", "101", "101", "111"],
	"N": ["1001", "1101", "1011", "1001", "1001"], "R": ["110", "101", "110", "101", "101"],
	"I": ["111", "010", "010", "010", "111"], "E": ["111", "100", "110", "100", "111"],
	"P": ["110", "101", "110", "100", "100"], "O": ["111", "101", "101", "101", "111"],
	"M": ["10001", "11011", "10101", "10001", "10001"],
}


func text(s: String, x: int, y: int, scale: int, hex: String) -> void:
	var cx := x
	for ch in s:
		if ch == " ":
			cx += 3 * scale
			continue
		var glyph: Array = FONT[ch]
		var width: int = glyph[0].length()
		for gy in 5:
			for gx in width:
				if glyph[gy][gx] == "1":
					rect(cx + gx * scale, y + gy * scale, scale, scale, hex)
		cx += (width + 1) * scale


## Sunrise Prom's banner: a bedsheet hung between two tent poles, lettered
## SUNRISE PROM in paint, with paper stars pinned along the hem.
func prom_banner() -> Image:
	im = Image.create_empty(132, 72, false, Image.FORMAT_RGBA8)
	for x in [4, 124]:
		rect(x, 6, 4, 64, POLE)
		rect(x, 6, 1, 64, "8a6a48")
		rect(x - 1, 4, 6, 3, POLE_DK)
	# guy-lines down to the ground
	line(Vector2(5, 8), Vector2(0, 70), "8a8070")
	line(Vector2(127, 8), Vector2(131, 70), "8a8070")
	# the sheet, sagging a little in the middle
	for x in range(9, 124):
		var sag := int(round(2.0 * sin(PI * (x - 9) / 115.0)))
		rect(x, 10 + sag, 1, 26, SHEET)
		px(x, 35 + sag, SHEET_DK)
		px(x, 34 + sag, SHEET_DK)
		if (x / 6) % 2 == 0:
			px(x, 10 + sag, "e4dccc")
	rect(9, 10, 2, 26, SHEET_DK)
	text("SUNRISE", 16, 17, 2, "c0506e")
	text("PROM", 82, 17, 2, "3e5a9a")
	# paper stars along the hem
	for i in 8:
		var sx := 16 + i * 14
		var sy := 36 + int(round(2.0 * sin(PI * (sx - 9) / 115.0)))
		var c: String = [GOLD, "f2c0d0", "a8d0f0"][i % 3]
		rect(sx, sy + 2, 5, 1, c)
		rect(sx + 2, sy, 1, 5, c)
		rect(sx + 1, sy + 1, 3, 3, c)
	_outline()
	return im


func _icon() -> void:
	im = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)


## A mule-string box flattened for the trip home: a sheet of cardboard with
## its fold lines, a strip of tape and a THIS SIDE UP arrow.
func flattened_box() -> Image:
	_icon()
	for i in 20:
		var y := 7 + i
		var x0 := 4 + i / 4
		rect(x0, y, 22, 1, BOX)
	rect(4, 7, 22, 2, BOX_HI)
	rect(4, 7, 2, 20, BOX_HI)
	for i in 20:
		px(25 + i / 4, 7 + i, BOX_DK)
		px(24 + i / 4, 7 + i, BOX_MID)
	rect(9, 25, 21, 2, BOX_MID)
	# fold lines
	for i in 20:
		px(12 + i / 4, 7 + i, BOX_MID)
		px(19 + i / 4, 7 + i, BOX_MID)
	rect(5, 14, 23, 1, TAPE)
	rect(6, 15, 23, 1, TAPE_DK)
	rect(14, 18, 1, 6, PRINT_RED)
	rect(13, 19, 3, 1, PRINT_RED)
	rect(12, 20, 5, 1, PRINT_RED)
	_outline()
	return im


## A paper corsage: three paper flowers and a sprig of green on a band of
## red bandana for your wrist.
func corsage() -> Image:
	_icon()
	rect(5, 20, 22, 5, "b83a32")
	rect(5, 20, 22, 1, "d8584a")
	for x in [8, 14, 20]:
		px(x, 22, "f0e8d0")
		px(x + 2, 23, "f0e8d0")
	rect(9, 15, 3, 6, "5a8a42")
	rect(20, 14, 3, 7, "5a8a42")
	for f: Array in [[11, 12, "f2a6c0", "c86888"], [20, 11, "f6f2e6", "c8c0b0"], [16, 16, "f4d060", "c89a30"]]:
		disc(f[0], f[1], 4.5, f[3])
		disc(f[0] - 0.5, f[1] - 0.5, 3.5, f[2])
		disc(f[0], f[1], 1.2, "c87a2a")
	_outline()
	return im


## A tinfoil crown, crinkled, with five points.
func crown() -> Image:
	_icon()
	rect(5, 17, 22, 8, TIN)
	rect(5, 23, 22, 2, TIN_DK)
	for i in 5:
		var cx := 6 + i * 5
		for h in 7:
			rect(cx + h / 3, 16 - h, maxi(4 - h / 2 * 1, 1), 1, TIN if h < 5 else TIN_HI)
	rect(5, 18, 22, 1, TIN_HI)
	for x in [8, 13, 19, 24]:
		px(x, 20, TIN_HI)
		px(x + 1, 21, TIN_DK)
	disc(16, 21, 1.6, "c0506e")
	_outline()
	return im


## Megatron's ear: a half-round of cardboard cut from the bear after the
## party, signed all over in marker.
func ear() -> Image:
	_icon()
	_rng.seed = 9
	for y in 32:
		for x in 32:
			var d := Vector2(x + 0.5 - 16, y + 0.5 - 22).length()
			if y <= 24 and d <= 12.5:
				px(x, y, BOX)
	disc(16, 22, 7.5, BOX_DK)
	rect(4, 23, 25, 2, BOX_MID)
	for x in range(5, 16):
		px(x, int(22 - sqrt(max(0.0, 156.0 - pow(x + 0.5 - 16, 2)))), BOX_HI)
	scribbles(6, 11, 20, 10, 4)
	_outline()
	return im


## The Golden Spatula: a kitchen spatula sprayed gold, the Merced Lake
## Classic's trophy.
func spatula() -> Image:
	_icon()
	line(Vector2(7, 26), Vector2(18, 15), GOLD_DK, 3)
	line(Vector2(7, 25), Vector2(17, 15), GOLD, 2)
	for i in 9:
		rect(16 + i / 2, 6 + i, 10 - i / 2, 1, GOLD)
	rect(17, 6, 8, 2, GOLD_HI)
	for s in 3:
		line(Vector2(19 + s * 2, 8), Vector2(19 + s * 2, 11), GOLD_DK)
	px(9, 23, GOLD_HI)
	_outline()
	return im


## The Space Camp patch: a round sewn patch, a cardboard rocket over a
## granite peak against the night, stitched gold round the edge.
func patch() -> Image:
	_icon()
	disc(16, 16, 13.0, GOLD_DK)
	disc(16, 16, 12.0, GOLD)
	disc(16, 16, 10.5, "1e2448")
	disc(15, 15, 9.0, "26305a")
	for st: Vector2i in [Vector2i(9, 9), Vector2i(21, 8), Vector2i(12, 13), Vector2i(23, 15), Vector2i(17, 7)]:
		px(st.x, st.y, "f6f0c8")
	# a granite peak
	for i in 9:
		rect(8 + i, 24 - i, 18 - 2 * i, 1, "9aa0a8" if i > 5 else "7a808a")
	rect(6, 24, 20, 2, "5a6068")
	# the rocket
	rect(18, 9, 4, 10, BOX)
	rect(18, 9, 1, 10, BOX_HI)
	rect(19, 7, 2, 2, BOX_HI)
	disc(20, 12, 1.0, "a8d0f0")
	rect(17, 17, 1, 3, PRINT_RED)
	rect(22, 17, 1, 3, PRINT_RED)
	rect(19, 19, 2, 2, "f4a040")
	px(19, 21, "f4d060")
	_outline()
	return im


## The Bracebridge costume trunk's gown: a long sea-green gown on a hanger,
## a sash at the waist and a sparkle or two of sequins.
func prom_dress() -> Image:
	_icon()
	const HI := "8fe0c8"
	const MID := "4fb89a"
	const DK := "2e7e6a"
	line(Vector2(12, 4), Vector2(16, 2), TIN_DK)
	line(Vector2(20, 4), Vector2(16, 2), TIN_DK)
	rect(15, 1, 2, 2, TIN_DK)
	# bodice and straps
	rect(12, 5, 1, 3, MID)
	rect(19, 5, 1, 3, MID)
	rect(12, 8, 8, 6, MID)
	rect(13, 8, 3, 6, HI)
	rect(18, 8, 2, 6, DK)
	# the sash
	rect(11, 14, 10, 2, "f0d0e0")
	rect(19, 14, 2, 3, "d8a8c0")
	# the skirt, flaring to the floor
	for i in 14:
		var w := 10 + i
		var x := 16 - w / 2
		rect(x, 16 + i, w, 1, MID)
		rect(x, 16 + i, maxi(2, w / 3), 1, HI)
		rect(x + w - maxi(2, w / 4), 16 + i, maxi(2, w / 4), 1, DK)
	for st: Vector2i in [Vector2i(14, 20), Vector2i(18, 24), Vector2i(12, 27), Vector2i(20, 28), Vector2i(16, 10)]:
		px(st.x, st.y, "fffbe8")
	_outline()
	return im


## Search and Rescue's retired spotting scope: an olive tube with a big
## front lens and an eyepiece, on its little folding legs.
func spotting_scope() -> Image:
	_icon()
	const OL := "6e7a48"
	const OL_HI := "96a468"
	const OL_DK := "4a5430"
	# legs
	line(Vector2(15, 18), Vector2(9, 29), POLE_DK)
	line(Vector2(16, 18), Vector2(23, 29), POLE_DK)
	line(Vector2(16, 18), Vector2(16, 29), POLE)
	# the tube, tilted up toward the sky
	for i in 18:
		var x := 5 + i
		var y := 17 - i / 2
		rect(x, y - 2, 1, 5, OL)
		px(x, y - 2, OL_HI)
		px(x, y + 2, OL_DK)
	# the front lens hood
	rect(22, 4, 4, 8, OL_DK)
	rect(23, 5, 2, 6, "26304a")
	px(23, 6, "a8d0f0")
	# eyepiece
	rect(2, 16, 4, 4, "2e2a34")
	rect(3, 17, 2, 2, "5a5664")
	# yellow SAR band
	rect(13, 8, 2, 7, "e8c020")
	_outline()
	return im


## The volleyball Greg hooked off Housekeeping beach: white panels,
## river-scuffed, with a blue stripe.
func beach_volleyball() -> Image:
	_icon()
	disc(16, 16, 12.0, "e8e4d8")
	disc(14, 14, 9.0, "f6f4ee")
	disc(11, 11, 3.0, "ffffff")
	# panel seams
	for a in 24:
		var t := a * PI / 23.0
		px(int(16 + cos(t) * 12 * 0.5 - 6 + a * 0.5), int(9 + sin(t) * 4), "a8a49a")
	line(Vector2(6, 20), Vector2(26, 12), "3e5a8a", 2)
	line(Vector2(9, 24), Vector2(27, 17), "a8a49a")
	line(Vector2(16, 4), Vector2(12, 28), "a8a49a")
	# a river scuff
	rect(20, 22, 3, 1, "b8b0a0")
	rect(21, 23, 2, 1, "b8b0a0")
	_outline()
	return im


## A Valley store's chain-link recycling cage behind the loading dock, with
## flattened boxes stacked inside and a stencilled sign.
func recycling_cage() -> Image:
	_rng.seed = 2207
	im = Image.create_empty(48, 44, false, Image.FORMAT_RGBA8)
	# boxes stacked inside, leaning
	for i in 6:
		var y := 14 + i * 4
		rect(4 + (i % 2) * 2, y, 38, 4, BOX_EDGE)
		rect(5 + (i % 2) * 2, y + 1, 36, 2, BOX if i % 2 == 0 else BOX_MID)
		rect(14 + i * 3, y + 1, 3, 2, TAPE)
	# the frame posts and top rail
	for x in [1, 23, 45]:
		rect(x, 6, 2, 38, TIN_DK)
		rect(x, 6, 1, 38, TIN)
	rect(1, 6, 46, 2, TIN)
	rect(1, 42, 46, 2, TIN_DK)
	# chain link: a diagonal lattice
	for y in range(8, 42, 4):
		for x in range(3, 45, 4):
			px(x, y, TIN)
			px(x + 1, y + 1, TIN_DK)
			px(x + 2, y + 2, TIN)
			px(x + 1, y + 3, TIN_DK)
	# the sign: CARDBOARD ONLY, green on white
	rect(12, 0, 24, 8, "2e6a3a")
	rect(13, 1, 22, 6, SHEET)
	for i in 6:
		rect(15 + i * 3, 3, 2, 2, "2e6a3a")
	_outline()
	return im


## The Ahwahnee's Bracebridge Dinner costume trunk: a steamer trunk with
## brass corners and its lid propped, a sleeve of gown hanging out.
func costume_trunk() -> Image:
	im = Image.create_empty(40, 30, false, Image.FORMAT_RGBA8)
	const WOOD := "7a4a2c"
	const WOOD_HI := "9c6440"
	const WOOD_DK := "54301c"
	# the lid, propped open behind
	rect(3, 1, 34, 9, WOOD_DK)
	rect(4, 2, 32, 7, "a8443a")
	rect(4, 2, 32, 1, "c8645a")
	# the body
	rect(2, 10, 36, 18, WOOD)
	rect(2, 10, 36, 2, WOOD_HI)
	rect(2, 26, 36, 2, WOOD_DK)
	for x in [2, 13, 25, 35]:
		rect(x, 10, 3, 18, WOOD_DK)
		rect(x, 10, 1, 18, WOOD_HI)
	for c: Vector2i in [Vector2i(2, 10), Vector2i(35, 10), Vector2i(2, 25), Vector2i(35, 25)]:
		rect(c.x, c.y, 3, 3, GOLD)
		px(c.x, c.y, GOLD_HI)
	rect(18, 13, 4, 4, GOLD)
	rect(19, 14, 2, 2, GOLD_DK)
	# velvet and a green sleeve spilling over the edge
	rect(6, 8, 10, 3, "6a2a5a")
	rect(22, 8, 8, 3, "c8b070")
	rect(27, 9, 4, 12, "4fb89a")
	rect(27, 9, 1, 12, "8fe0c8")
	_outline()
	return im


## The spotting scope set up for Space Camp: up on a tall tripod by the
## dining tent, pointed at the sky, a step stool for the short cadets.
func scope_tripod() -> Image:
	im = Image.create_empty(36, 52, false, Image.FORMAT_RGBA8)
	const OL := "6e7a48"
	const OL_HI := "96a468"
	const OL_DK := "4a5430"
	line(Vector2(17, 20), Vector2(6, 50), POLE_DK, 2)
	line(Vector2(18, 20), Vector2(30, 50), POLE_DK, 2)
	line(Vector2(17, 20), Vector2(18, 50), POLE, 2)
	rect(14, 18, 8, 4, "2e2a34")
	for i in 22:
		var x := 6 + i
		var y := 20 - int(i * 0.7)
		rect(x, y - 2, 1, 5, OL)
		px(x, y - 2, OL_HI)
		px(x, y + 2, OL_DK)
	rect(26, 0, 5, 7, OL_DK)
	rect(27, 1, 3, 5, "26304a")
	rect(2, 18, 5, 4, "2e2a34")
	rect(14, 10, 2, 6, "e8c020")
	# the step stool: an upturned crate
	rect(0, 42, 10, 8, BOX)
	rect(0, 42, 10, 1, BOX_HI)
	rect(0, 49, 10, 1, BOX_EDGE)
	_outline()
	return im
