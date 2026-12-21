class_name LookGround
extends RefCounted
## The ground at the foot of a route's first pitch: a bank of pine duff and
## dirt with talus blocks fallen from the wall, bracken and grass, sloping away
## past the arete toward the valley. On the high peaks it's gravel and frost-
## split rock, on the glacier trodden snow. Painted once per climb, at the
## wall's own scale (PX_PER_M).

const PPM := ClimbV2.PX_PER_M
## Metres of bank painted past the wall's picture on the right.
const PAST := 7.0
## The same on level ground, where the widest view runs along it.
const PAST_LEVEL := 24.0
## Metres painted above the ground line, for the ferns and blocks on it.
const ABOVE := 1.0

const FOREST := {"deep": "2c2620", "dark": "40352a", "body": "57462f", "lit": "72603e", "top": "8d7a4e",
	"litter": ["7d5a34", "8f6a3a", "4a3c2c", "9a8052", "3a3024"]}
const GRAVEL := {"deep": "4c4a50", "dark": "66636a", "body": "85807f", "lit": "a39d97", "top": "bab3a8",
	"litter": ["6c696e", "b4aea6", "918b88", "5a585e", "c8c2b8"]}
const SNOW := {"deep": "7d9cc8", "dark": "a4bfe0", "body": "cddff2", "lit": "e6f0fa", "top": "f8fbff",
	"litter": ["b8d0ec", "f8fbff", "dce9f7", "a4bfe0", "f8fbff"]}
const STONE := ["4e4c56", "74717a", "98948f", "bcb6a8", "dad3c2"]


## {"image": Image, "at": Vector2 (wall metres of its top left corner)}.
## [param level] keeps it flat past the arete, as round a boulder.
static func paint(wall: V2Wall, rect: Rect2, arete: float, kind: String, level := false) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([wall.route_id, "ground"])
	var snow := LookWallPaint.is_ice(wall)
	var bare := kind == "tuolumne" or kind == "moraine" or kind == "mist_wall"
	var names: Dictionary = SNOW if snow else (GRAVEL if bare else FOREST)
	var w := int((rect.size.x + (PAST if not level else PAST_LEVEL)) * PPM)
	var h := int((ABOVE - rect.position.y + 1.6) * PPM)
	var im := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var c := {}
	for key: String in ["deep", "dark", "body", "lit", "top"]:
		c[key] = Color(str(names[key]))
	var litter: Array[Color] = []
	for hex: String in names.litter:
		litter.append(Color(hex))
	# The ground line: nearly level along the wall, falling away past it.
	var turn := (arete - 0.6 - rect.position.x) * PPM
	var line := PackedInt32Array()
	line.resize(w)
	for x in w:
		var fall := maxf(x - turn, 0.0) if not level else 0.0
		var y := (ABOVE - 0.05) * PPM + sin(x * 0.021) * 1.6 + sin(x * 0.067 + 2.0) * 1.0
		y += fall * 0.34 + fall * fall * 0.0006
		line[x] = int(y)
		im.fill_rect(Rect2i(x, line[x], 1, h), c.body)
	# Hollows and rises in it: long low patches, darker and lighter, thicker
	# toward you.
	for i in int(w / 7.0):
		var x := rng.randi_range(-20, w)
		var down := int(rng.randf() * 170.0) + 8
		var long := rng.randi_range(14, 40) + down / 3
		var tall := rng.randi_range(2, 4) + down / 36
		var col: Color = (c.body as Color).lerp(c.dark if rng.randf() < 0.62 else c.lit, rng.randf_range(0.35, 0.75))
		for k in tall:
			var inset := int(long * 0.5 * (1.0 - sqrt(1.0 - pow(2.0 * (k + 0.5) / tall - 1.0, 2.0))))
			im.fill_rect(Rect2i(x + inset, line[clampi(x + long / 2, 0, w - 1)] + down + k, long - inset * 2, 1), col)
	for x in w:
		im.fill_rect(Rect2i(x, line[x], 1, 3 + (x / 3) % 2), c.lit)
		im.fill_rect(Rect2i(x, line[x], 1, 1), c.top)
	# Needles, twigs and gravel lying on it.
	for i in int(w * 3.4):
		var x := rng.randi_range(0, w - 1)
		var y := line[x] + 1 + int(pow(rng.randf(), 1.3) * 185.0)
		im.fill_rect(Rect2i(x, y, rng.randi_range(1, 4) if not snow else rng.randi_range(3, 12), 1), litter[rng.randi_range(0, litter.size() - 1)])
	# The dark line where the wall goes into the ground.
	if not snow:
		for x in int(turn):
			if (x * 7) % 11 < 9:
				im.fill_rect(Rect2i(x, line[x] - 1, 1, 2), c.deep)
	# Blocks off the wall, small ones on top, bigger ones below. None where
	# the climber and the belayer stand.
	var stand := (wall.start.x - rect.position.x) * PPM
	for i in int(w / 26.0):
		var x := rng.randi_range(0, w - 1)
		var deep := rng.randf()
		var y := line[x] + int(deep * 105.0)
		if absf(x - stand) < 130.0 and deep < 0.45:
			continue
		var r := int(lerpf(4.0, 20.0, deep) * rng.randf_range(0.45, 1.7))
		_block(im, x, y, r, snow, c, rng)
	if not snow:
		for i in int(w / (11.0 if not bare else 40.0)):
			var x := rng.randi_range(2, w - 3)
			_grass(im, x, line[x], rng)
		if not bare:
			for i in int(w / 85.0):
				var x := rng.randi_range(8, w - 9)
				if absf(x - stand) > 95.0:
					_fern(im, x, line[x] + 1, rng)
	return {"image": im, "at": Vector2(rect.position.x, ABOVE)}


## A block of talus: a chiselled lump with a lit top, a body and a shaded
## foot, half sunk in the ground. In snow only its crown shows.
static func _block(im: Image, cx: int, cy: int, r: int, snow: bool, c: Dictionary, rng: RandomNumberGenerator) -> void:
	var tones: Array[Color] = []
	for hex: String in STONE:
		tones.append(Color(hex))
	var tall := maxi(int(r * rng.randf_range(0.6, 0.95)), 2)
	var left := rng.randf_range(0.55, 1.0)
	var right := rng.randf_range(0.55, 1.0)
	var ridge := rng.randf_range(-0.35, 0.35)
	for dy in range(-tall, 3):
		var f := float(dy + tall) / tall
		var lo := cx - int(r * lerpf(0.4 * left, 1.0, minf(f * 1.5, 1.0)))
		var hi := cx + int(r * lerpf(0.4 * right, 1.0, minf(f * 1.2, 1.0)))
		var mid := cx + int(r * (ridge + f * 0.25))
		var y := cy + dy
		var body: Color = tones[2]
		if f < 0.22:
			body = tones[4]
		elif f > 0.85:
			body = tones[1]
		im.fill_rect(Rect2i(lo, y, hi - lo + 1, 1), body)
		if f >= 0.22 and mid < hi:
			im.fill_rect(Rect2i(mid, y, hi - mid + 1, 1), tones[1] if f < 0.85 else tones[0])
		if f >= 0.22 and f < 0.6:
			im.fill_rect(Rect2i(lo, y, maxi((mid - lo) / 3, 1), 1), tones[3])
	im.fill_rect(Rect2i(cx - r, cy + 3, r * 2 + 2, 1), c.deep)
	if snow:
		im.fill_rect(Rect2i(cx - r / 2, cy - tall, r, maxi(tall / 3, 1)), c.top)


static func _grass(im: Image, x: int, y: int, rng: RandomNumberGenerator) -> void:
	var cols: Array[Color] = [Color("4c6b32"), Color("6b8a3e"), Color("93a552"), Color("b8a85c")]
	for i in rng.randi_range(2, 5):
		var tall := rng.randi_range(3, 9)
		var lean := rng.randf_range(-0.45, 0.45)
		var col := cols[rng.randi_range(0, cols.size() - 1)]
		for k in tall:
			var gx := x + i + int(lean * k)
			if gx >= 0 and gx < im.get_width() and y - k >= 0 and y - k < im.get_height():
				im.set_pixel(gx, y - k, col)


## Bracken: a few arching fronds with leaflets either side.
static func _fern(im: Image, x: int, y: int, rng: RandomNumberGenerator) -> void:
	var dark := Color("2f5230")
	var mid := Color("477a3a")
	var lit := Color("7aa850")
	for i in rng.randi_range(4, 6):
		var dir := rng.randf_range(-1.0, 1.0)
		var length := rng.randi_range(13, 25)
		for k in length:
			var f := float(k) / length
			var fx := x + int(dir * k * 0.9)
			var fy := y - int((k * 1.1 - f * f * length * 0.6) * (1.0 - absf(dir) * 0.35))
			var leaf := int(4.0 * sin(PI * minf(f + 0.12, 1.0)))
			im.fill_rect(Rect2i(fx - leaf, fy, leaf * 2 + 1, 1), mid if k % 2 == 0 else dark)
			if leaf > 1 and k % 2 == 0:
				im.fill_rect(Rect2i(fx - leaf, fy, 2, 1), lit)
