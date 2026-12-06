class_name TrailSignArt
extends RefCounted
## Paints the park's one trail sign: a weathered rust-steel plate on a single
## dark steel post, the way Yosemite signs its trails, with the places cut out
## of the plate as pale letters and a small arrow for each way. Every trail,
## junction and trailhead sign in the game is drawn by this one painter: the
## posts put down at trail and road exits (Fingerpost), the trailhead signs
## (TrailheadSign) and the signs baked into areas (tools/signs/bake_trail_signs,
## data/park/trail_signs.json), so they all look alike.
##
## A line is its words with an optional arrow first: "< GLACIER PT 2.1",
## "> TAFT POINT", "^ SENTINEL DOME". A trailhead sign has a header line (the
## trailhead's name) over a thin cut rule and a small hiker cut-out.

## Letters are 3x5 with a pixel between, lines 7 pixels apart.
const GLYPH_W := 3
const GLYPH_H := 5
const ADVANCE := 4
const LINE_H := 7
const PAD_X := 3
const PAD_Y := 3
## How far the post shows below the plate.
const POST_BELOW := 12
## The most lines the plate carries; more ways go on the on-screen plate.
const MAX_LINES := 3
## The most letters in a line before it is cut down.
const MAX_CHARS := 15

const PLATE := Color("5f301f")
const MOTTLE_A := Color("54291a")
const MOTTLE_B := Color("4a2416")
const RUST_A := Color("8a4b26")
const RUST_B := Color("97532a")
const EDGE_LIGHT := Color("9a5a33")
const EDGE_DARK := Color("2e170f")
const CUT := Color("eadfc4")
const CUT_SHADE := Color("2e170f")
const POST := Color("3a2a22")
const POST_LIGHT := Color("5a4032")
const SHADOW := Color(0.08, 0.05, 0.03, 0.35)

## Rows of each glyph, top to bottom, 3 bits each (4 = left pixel).
const FONT := {
	"A": [2, 5, 7, 5, 5], "B": [6, 5, 6, 5, 6], "C": [3, 4, 4, 4, 3], "D": [6, 5, 5, 5, 6],
	"E": [7, 4, 6, 4, 7], "F": [7, 4, 6, 4, 4], "G": [3, 4, 5, 5, 3], "H": [5, 5, 7, 5, 5],
	"I": [7, 2, 2, 2, 7], "J": [1, 1, 1, 5, 2], "K": [5, 5, 6, 5, 5], "L": [4, 4, 4, 4, 7],
	"M": [5, 7, 7, 5, 5], "N": [6, 5, 5, 5, 5], "O": [2, 5, 5, 5, 2], "P": [6, 5, 6, 4, 4],
	"Q": [2, 5, 5, 6, 3], "R": [6, 5, 6, 5, 5], "S": [3, 4, 2, 1, 6], "T": [7, 2, 2, 2, 2],
	"U": [5, 5, 5, 5, 7], "V": [5, 5, 5, 5, 2], "W": [5, 5, 7, 7, 5], "X": [5, 5, 2, 5, 5],
	"Y": [5, 5, 2, 2, 2], "Z": [7, 1, 2, 4, 7],
	"0": [7, 5, 5, 5, 7], "1": [2, 6, 2, 2, 7], "2": [6, 1, 2, 4, 7], "3": [6, 1, 2, 1, 6],
	"4": [5, 5, 7, 1, 1], "5": [7, 4, 6, 1, 6], "6": [3, 4, 7, 5, 7], "7": [7, 1, 2, 2, 2],
	"8": [7, 5, 7, 5, 7], "9": [7, 5, 7, 1, 6],
	".": [0, 0, 0, 0, 2], "-": [0, 0, 7, 0, 0], "'": [2, 2, 0, 0, 0], "/": [1, 1, 2, 4, 4],
	"&": [2, 5, 2, 5, 3], ",": [0, 0, 0, 2, 4], " ": [0, 0, 0, 0, 0],
}
## Arrows, 3 wide and 5 tall like the letters.
const ARROWS := {
	"<": [1, 2, 4, 2, 1], ">": [4, 2, 1, 2, 4], "^": [2, 7, 7, 2, 2], "v": [2, 2, 7, 7, 2],
}
## A small hiker, 5 wide and 7 tall, rows with 5 bits (16 = left pixel).
const HIKER := [4, 14, 21, 4, 4, 10, 17]
## Short forms a sign uses for long names, longest first.
const SHORT := [
	["HIGH SIERRA CAMP", "HSC"], ["LITTLE YOSEMITE VALLEY", "LTL YOSEMITE"],
	["YOSEMITE VALLEY", "VALLEY"], ["TRAILHEAD", "TH"], ["MEADOWS", "MDWS"],
	["MEADOW", "MDW"], ["CAMPGROUND", "CG"], ["POINT", "PT"], ["MOUNT ", "MT "],
	["JUNCTION", "JCT"], ["CREEK", "CR"], ["VILLAGE", "VLG"], ["CANYON", "CYN"],
	["LAKES", "LKS"], ["LAKE", "LK"], ["ROAD", "RD"], ["TRAIL", "TR"],
]

## Where the signs baked into areas are (tools/signs/bake_trail_signs.gd).
const BAKED := "res://assets/sprites/trail_signs/"

static var _cache := {}


## True for a trail, junction or trailhead sign standing in an area: one
## baked into the area, or a trailhead sign (TrailheadSign) that draws its
## own. A trailhead sign riding on a baked sign doesn't count twice.
static func is_trail_sign(node: Node) -> bool:
	if node is TrailheadSign:
		return not (node as TrailheadSign).riding()
	var sprite := node.get_node_or_null("Sprite") as Sprite2D
	return sprite != null and sprite.texture != null and sprite.texture.resource_path.begins_with(BAKED)


## The sign for [param lines] (see the top) as a texture, its foot at the
## bottom middle. [param header] makes it a trailhead sign.
static func texture(lines: PackedStringArray, header := "") -> Texture2D:
	var key := "%s|%s" % [header, "/".join(lines)]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(image(lines, header))
	return _cache[key]


## What [param name] reads on a sign: capitals, short forms, cut to fit
## [param room] letters.
static func sign_words(name: String, room := MAX_CHARS) -> String:
	var words := name.to_upper().replace("’", "'").replace("·", " ").strip_edges()
	words = words.replace(" THE ", " ").trim_prefix("THE ")
	for pair: Array in SHORT:
		if words.length() <= room:
			break
		words = words.replace(pair[0], pair[1])
	var clean := ""
	for c in words:
		clean += c if FONT.has(c) else ""
	clean = clean.strip_edges()
	while "  " in clean:
		clean = clean.replace("  ", " ")
	if clean.length() > room:
		clean = clean.substr(0, room).strip_edges()
	return clean


## One line: an arrow toward [param dir] (none if zero), the place, and the
## miles if any, all inside MAX_CHARS.
static func line(name: String, miles := 0.0, dir := Vector2.ZERO) -> String:
	var tail := ""
	if miles > 0.0:
		tail = " " + (("%d" % roundi(miles)) if miles >= 10.0 else ("%.1f" % miles).trim_suffix(".0"))
	var words := sign_words(name, MAX_CHARS - tail.length())
	return arrow_for(dir) + words + tail


## The arrow mark for a way toward [param dir]: "< ", "> ", "^ " or "".
static func arrow_for(dir: Vector2) -> String:
	if dir == Vector2.ZERO:
		return ""
	if absf(dir.x) >= absf(dir.y) * 0.7:
		return "< " if dir.x < 0.0 else "> "
	return "^ " if dir.y < 0.0 else "v "


## The sign as an image (see texture()).
static func image(lines: PackedStringArray, header := "") -> Image:
	var rows: Array[Dictionary] = []
	var arrows := false
	for text in lines.slice(0, MAX_LINES + (1 if header == "" else 0)):
		var mark := ""
		if text.length() >= 2 and ARROWS.has(text[0]) and text[1] == " ":
			mark = text[0]
			text = text.substr(2)
			arrows = true
		rows.append({"mark": mark, "text": text.to_upper()})
	var head := header.to_upper()
	var text_w := 0
	for row in rows:
		text_w = maxi(text_w, _width(row.text))
	var arrow_w := ADVANCE + 1 if arrows else 0
	var head_w := (_width(head) + 7) if head != "" else 0
	var plate_w := maxi(maxi(text_w + arrow_w, head_w) + PAD_X * 2, 15)
	var head_h := 0
	if head != "":
		head_h = LINE_H + 3 if not rows.is_empty() else LINE_H
	var plate_h := PAD_Y * 2 + head_h + rows.size() * LINE_H - 2
	if rows.is_empty() and head == "":
		plate_h += LINE_H
	var w := plate_w + 2
	var h := plate_h + POST_BELOW + 1
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var mid := w / 2
	# shadow and post
	img.fill_rect(Rect2i(mid - 4, h - 2, 9, 2), SHADOW)
	img.fill_rect(Rect2i(mid - 1, plate_h - 2, 3, POST_BELOW + 1), POST)
	img.fill_rect(Rect2i(mid - 1, plate_h - 2, 1, POST_BELOW + 1), POST_LIGHT)
	img.set_pixel(mid + 1, plate_h + 1, RUST_A)
	img.set_pixel(mid + 1, plate_h + 2, MOTTLE_A)
	# the plate: base, weathering, rust, edges
	var plate := Rect2i(1, 0, plate_w, plate_h)
	img.fill_rect(plate, PLATE)
	var seed := plate_w * 31 + plate_h * 17 + lines.size()
	for y in plate_h:
		for x in plate_w:
			var n := _hash(x, y, seed)
			var px := plate.position + Vector2i(x, y)
			var near_edge := x < 2 or y < 2 or x >= plate_w - 2 or y >= plate_h - 3
			if n < 0.03 or (near_edge and n < 0.09):
				img.set_pixelv(px, RUST_A if n < 0.02 or y >= plate_h - 3 else RUST_B)
			elif n > 0.86:
				img.set_pixelv(px, MOTTLE_A)
			elif n > 0.8 and (y + x) % 3 == 0:
				img.set_pixelv(px, MOTTLE_B)
	img.fill_rect(Rect2i(plate.position.x, 0, plate_w, 1), EDGE_LIGHT)
	img.fill_rect(Rect2i(plate.position.x, 0, 1, plate_h), EDGE_LIGHT)
	img.fill_rect(Rect2i(plate.position.x, plate_h - 1, plate_w, 1), EDGE_DARK)
	img.fill_rect(Rect2i(plate.end.x - 1, 0, 1, plate_h), EDGE_DARK)
	# a run of rust down from the bottom edge
	img.set_pixel(plate.position.x + plate_w / 4, plate_h, RUST_A)
	# the header: hiker and trailhead name over a cut rule
	var y0 := PAD_Y
	if head != "":
		_hiker(img, Vector2i(plate.position.x + PAD_X, y0 - 1))
		_text(img, head, Vector2i(plate.position.x + PAD_X + 7, y0))
		y0 += LINE_H
		if not rows.is_empty():
			img.fill_rect(Rect2i(plate.position.x + PAD_X, y0, plate_w - PAD_X * 2, 1), CUT)
			y0 += 3
	for i in rows.size():
		var row: Dictionary = rows[i]
		var x0 := plate.position.x + PAD_X
		if row.mark != "":
			_glyph(img, ARROWS[row.mark], Vector2i(x0, y0 + i * LINE_H))
		_text(img, row.text, Vector2i(x0 + arrow_w, y0 + i * LINE_H))
	return img


static func _width(text: String) -> int:
	return maxi(text.length() * ADVANCE - 1, 0)


static func _text(img: Image, text: String, at: Vector2i) -> void:
	for i in text.length():
		var rows: Array = FONT.get(text[i], FONT[" "])
		_glyph(img, rows, at + Vector2i(i * ADVANCE, 0))


## A cut-out glyph: pale where light shows through, a dark pixel at the
## top-left inside edge for the depth of the cut.
static func _glyph(img: Image, rows: Array, at: Vector2i) -> void:
	for y in rows.size():
		for x in GLYPH_W:
			if int(rows[y]) & (4 >> x):
				img.set_pixelv(at + Vector2i(x, y), CUT)
	for y in rows.size():
		for x in GLYPH_W:
			if int(rows[y]) & (4 >> x):
				continue
			var right: bool = x + 1 < GLYPH_W and int(rows[y]) & (4 >> (x + 1))
			var below: bool = y + 1 < rows.size() and int(rows[y + 1]) & (4 >> x)
			if right or below:
				img.set_pixelv(at + Vector2i(x, y), CUT_SHADE)


static func _hiker(img: Image, at: Vector2i) -> void:
	for y in HIKER.size():
		for x in 5:
			if int(HIKER[y]) & (16 >> x):
				img.set_pixelv(at + Vector2i(x, y), CUT)


## A steady 0..1 value for a pixel, so a sign looks the same every time.
static func _hash(x: int, y: int, seed: int) -> float:
	var n := (x * 374761393 + y * 668265263 + seed * 982451653) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n % 10007) / 10007.0
