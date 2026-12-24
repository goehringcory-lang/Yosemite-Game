class_name ClimbWall
extends RefCounted
## Paints one pitch of rock at the game's 32px standard, one art pixel to a
## screen pixel, the way the cliffs and boulders of the park are drawn: big
## clean planes of pale granite in a handful of flat tones, blue-grey water
## streaks, thin exfoliation arcs and cracks with a lit lip, and on top of it
## the line you climb, drawn bold: cracks, chalked holds and rock ledges.
##
## The picture is worked in tone numbers first, a byte to a pixel, so every
## mark is "two tones darker" rather than a new colour, and turned into colour
## at the end. 1..STEPS is the granite's ramp (ClimbRock.colors(...).ramp),
## WARM + 1..STEPS the same tones where the stone is stained peach, and the
## numbers from EXTRA on are lichen, moss and chalk. 0 is empty air.
##
## Positions come from ClimbLayout on the 480 x 270 menu grid; the picture is
## twice that. What the screen needs back (edge, outline, gap) is on the menu
## grid, as ClimbRock.paint returns it.

const L := preload("res://scripts/climb/art/climb_layout.gd")
const P := preload("res://scripts/climb/art/climb_paint.gd")

const STEPS := ClimbRock.RAMP_STEPS
const WARM := 24
const EXTRA := 48
const LICHEN_O := EXTRA
const LICHEN_Y := EXTRA + 1
const LICHEN_G := EXTRA + 2
const MOSS_D := EXTRA + 3
const MOSS := EXTRA + 4
const MOSS_L := EXTRA + 5
const CHALK := EXTRA + 6
const CHALK_D := EXTRA + 7
const BOLT := EXTRA + 8
const BOLT_D := EXTRA + 9
const SAND := EXTRA + 10
const COLORS := 64
## Where pitches baked in Blender are kept (tools/blender/README.md).
const BAKED := "res://assets/climb/blender"

## Tones by name.
const SEAM := 1
const DEEP := 3
const DARK := 5
const SHADE := 7
const DIM := 9
const BASE := 12
const FACE := 14
const LIT := 16
const HI := 18
const CREAM := 20

const BANDS := 8
## How far in from the picture's right side the front arete keeps, on the menu
## grid (x: at most, y: at least): the room past it is the turned face.
const EDGE_IN := Vector2i(40, 16)

## How each rock's face is laid out: the flat tones of its planes from shade
## to light, how far apart the planes are (bigger is broader), how tall they
## stretch, and how much of it is stained peach (0..1).
const FACES := {
	"apron": {"tones": [8, 10, 12, 13, 14, 15, 16], "size": 1.3, "tall": 5, "warm": 0.22, "mottle": 1.0},
	"polished": {"tones": [10, 12, 13, 14, 15, 16, 18], "size": 1.6, "tall": 4, "warm": 0.1, "mottle": 0.5},
	"golden": {"tones": [7, 9, 11, 13, 14, 15, 16], "size": 1.0, "tall": 5, "warm": 0.0, "mottle": 1.0},
	"orange": {"tones": [6, 9, 11, 12, 14, 15, 16], "size": 1.0, "tall": 6, "warm": 0.0, "mottle": 0.9},
	"dark": {"tones": [5, 7, 9, 11, 12, 14, 15], "size": 0.9, "tall": 5, "warm": 0.12, "mottle": 1.2},
	"pale": {"tones": [9, 11, 13, 14, 15, 16, 17], "size": 1.2, "tall": 5, "warm": 0.2, "mottle": 0.9},
	"roof": {"tones": [5, 7, 9, 11, 12, 14, 15], "size": 0.9, "tall": 3, "warm": 0.1, "mottle": 1.0},
	"elcap": {"tones": [7, 10, 12, 14, 14, 15, 17], "size": 1.4, "tall": 7, "warm": 0.34, "mottle": 0.9},
	"arches": {"tones": [8, 10, 12, 13, 14, 15, 16], "size": 1.1, "tall": 3, "warm": 0.25, "mottle": 0.8},
	"dome": {"tones": [10, 12, 13, 14, 15, 16, 18], "size": 1.7, "tall": 3, "warm": 0.12, "mottle": 0.8},
	"knobby": {"tones": [8, 10, 12, 13, 14, 15, 16], "size": 1.1, "tall": 3, "warm": 0.0, "mottle": 1.4},
	"columbia": {"tones": [7, 9, 11, 12, 13, 14, 16], "size": 1.0, "tall": 3, "warm": 0.12, "mottle": 1.3},
	"ice": {"tones": [8, 10, 12, 13, 14, 16, 18], "size": 1.3, "tall": 2, "warm": 0.0, "mottle": 0.4},
}

var w := 0
var h := 0
## The tone of every pixel.
var px := PackedByteArray()
var rng := RandomNumberGenerator.new()
var state: ClimbState
var top := 0
var style := "crack"
var deco: Array = []
var rock := "apron"
var sun_right := false
## The front edge of the wall, and the outer outline past its turned side:
## the first pixel that isn't rock in each row.
var edge := PackedInt32Array()
var outline := PackedInt32Array()
## The arete before its chips and steps, for the flutes behind it to follow.
var _spine := PackedInt32Array()


## Paints the wall for the pitch in [param p_state]. [param wet] (0..1) darkens
## it and runs water down it. Returns {"image", "edge", "outline", "gap",
## "ramp"}: the picture at full size, the rest on the menu grid.
static func paint(p_state: ClimbState, rock_key: String, pal: Dictionary, seed_value: int, wet := 0.0) -> Dictionary:
	var wall := ClimbWall.new()
	return wall._paint(p_state, rock_key, pal, seed_value, wet)


func _setup(p_state: ClimbState, rock_key: String, seed_value: int) -> void:
	state = p_state
	top = state.top_row
	rock = rock_key if FACES.has(rock_key) else "apron"
	style = state.spec.get("style", "crack")
	deco = state.spec.get("deco", [])
	rng.seed = seed_value


func _paint(p_state: ClimbState, rock_key: String, pal: Dictionary, seed_value: int, wet: float) -> Dictionary:
	_setup(p_state, rock_key, seed_value)
	var c := ClimbRock.colors(rock_key, pal)
	w = L.WALL_W * 2
	h = L.wall_height(top) * 2
	var hour := float(pal.get("hour", 12.0))
	sun_right = Sun.direction(hour).x > 0.2 and Sun.daylight(hour) > 0.3
	var icy := style in ["snow", "ice"]
	_make_edge()
	var baked := _baked_face()
	if not baked:
		_face(seed_value, wet)
	var gap := Rect2i()
	if icy:
		_glacier()
	else:
		if not baked:
			_mottle(FACES[rock].mottle)
		if style == "chimney":
			gap = _chimney()
		elif not baked:
			_planes()
			_big_marks()
		_streaks(wet)
		if not baked:
			_cracks()
		_lichen()
	_side_face()
	if not icy and style != "chimney":
		_features(baked)
	_ledges()
	_holds()
	_cut_edge()
	var im := _image(c, pal, wet)
	var half := {"edge": PackedInt32Array(), "outline": PackedInt32Array()}
	for y in range(0, h, 2):
		half.edge.append(edge[y] / 2)
		half.outline.append((outline[y] + 1) / 2)
	return {"image": im, "edge": half.edge, "outline": half.outline, "gap": gap, "ramp": c.ramp}


# ---------------------------------------------------------------- marks

func put(x: int, y: int, tone: int) -> void:
	if x >= 0 and y >= 0 and x < w and y < h:
		px[y * w + x] = tone


func rect(x: int, y: int, rw: int, rh: int, tone: int) -> void:
	for yy in range(maxi(y, 0), mini(y + rh, h)):
		for xx in range(maxi(x, 0), mini(x + rw, w)):
			px[yy * w + xx] = tone


## Moves the stone at (x, y) [param by] tones, keeping it stone.
func shift(x: int, y: int, by: int) -> void:
	if x < 0 or y < 0 or x >= w or y >= h:
		return
	var at := y * w + x
	var v := px[at]
	if v >= EXTRA or v == 0:
		return
	var family := WARM if v > WARM else 0
	px[at] = family + clampi(v - family + by, 1, STEPS)


func shift_row(x: int, y: int, rw: int, by: int) -> void:
	for xx in range(x, x + rw):
		shift(xx, y, by)


## The tone at (x, y) without its stain, 0 for air.
func tone_at(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= w or y >= h:
		return 0
	var v := px[y * w + x]
	return v - WARM if v > WARM and v < EXTRA else v


## A patch [param by] tones off the stone round it.
func blot(x: int, y: int, rx: float, ry: float, by: int) -> void:
	for yy in range(int(-ry), int(ry) + 1):
		var half := int(rx * sqrt(maxf(1.0 - (yy / (ry + 0.5)) ** 2, 0.0)))
		shift_row(x - half, y + yy, half * 2 + 1, by)


## A menu-grid hold position in picture pixels.
func at_hold(r: int, col: int) -> Vector2i:
	return Vector2i(L.wall_px(top, r, col) * 2.0)


# ---------------------------------------------------------------- the face

static func _noise(nw: int, nh: int, seed_value: int, freq: float, octaves := 2) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = octaves
	n.fractal_gain = 0.35
	return n.get_image(maxi(nw, 4), maxi(nh, 4), false, false, true)


## The planes: broad noise, stretched up the wall, cut into a few flat tones
## so each plane has a clean edge, with a second noise for the peach stain.
func _face(seed_value: int, wet: float) -> void:
	var look: Dictionary = FACES[rock]
	var tall: int = look.tall
	var size: float = look.size
	if style == "slab" or style == "dike":
		size *= 1.25
	var broad: Image
	var fine: Image
	var stain: Image
	var made: Array = [null, null, null]
	var jobs := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var im: Image
		match i:
			0: im = _noise(w / 2, h / 2 / tall, seed_value + 11, 0.014 / size)
			1: im = _noise(w / 2, h / 2 / maxi(tall - 1, 2), seed_value + 23, 0.05 / size, 1)
			_: im = _noise(w / 4, h / 4 / 4, seed_value + 37, 0.022 / size)
		im.resize(w, h, Image.INTERPOLATE_CUBIC)
		made[i] = im, 3)
	WorkerThreadPool.wait_for_group_task_completion(jobs)
	broad = made[0]
	fine = made[1]
	stain = made[2]
	var a := broad.get_data()
	var b := fine.get_data()
	var s := stain.get_data()
	# The light across the face: the left of it catches the sky, and the
	# right turns away, or toward the morning sun.
	var across := PackedInt32Array()
	across.resize(w)
	for x in w:
		var f := float(x) / w
		across[x] = int((f - 0.5) * (36.0 if sun_right else -44.0)) - int(maxf(0.0, 1.0 - x / 26.0) * 26.0)
	var tones: Array = look.tones
	var lut := PackedByteArray()
	lut.resize(1024)
	for v in 1024:
		# -256..767 as an index; the planes' edges are where this steps
		var t := clampf((v - 256) / 255.0, 0.0, 0.999)
		var cuts := [0.17, 0.29, 0.40, 0.52, 0.66, 0.80]
		var k := 0
		while k < cuts.size() and t > cuts[k]:
			k += 1
		lut[v] = tones[k]
	var warm_from := 256 if look.warm <= 0.0 else int(255.0 * (0.72 - look.warm * 0.5))
	var rows := ceili(h / float(BANDS))
	var parts: Array = []
	parts.resize(BANDS)
	var ends := outline
	var ww := w
	var task := WorkerThreadPool.add_group_task(func(band: int) -> void:
		var y0 := mini(band * rows, h)
		var y1 := mini((band + 1) * rows, h)
		var out := PackedByteArray()
		out.resize((y1 - y0) * ww)
		for y in range(y0, y1):
			var row := y * ww
			var o := (y - y0) * ww
			for x in ends[y]:
				var i := row + x
				var v := lut[256 + ((a[i] * 5 + b[i] * 2) / 7) + across[x]]
				if s[i] > warm_from:
					v += WARM
				out[o + x] = v
		parts[band] = out, BANDS)
	WorkerThreadPool.wait_for_group_task_completion(task)
	px = PackedByteArray()
	for part: PackedByteArray in parts:
		px.append_array(part)


## How big the picture of the pitch [param p_state] is on is, in pixels.
static func picture_size(p_state: ClimbState) -> Vector2i:
	if p_state.style() == "roof":
		return Vector2i(L.roof_width(p_state.top_row), int(L.SCREEN.y)) * 2
	return Vector2i(L.WALL_W, L.wall_height(p_state.top_row)) * 2


## Where the Blender bake of the pitch [param p_state] is on is kept, lit from
## the right for a morning sun when [param from_right].
static func baked_path(p_state: ClimbState, from_right := false) -> String:
	return "%s/%s_%d%s.png" % [BAKED, p_state.route.id, p_state.pitch, "_r" if from_right else ""]


## A pitch modelled and lit in Blender (tools/blender/): its planes, joints,
## shells and flakes already worked into tone numbers, one per pixel, so it
## stands in for the face, the mottling, the planes, the shells and the joints.
## The climb itself (cracks, holds, ledges) is still drawn on top. False when
## the pitch has no bake or the bake is not this picture's size.
func _baked_face() -> bool:
	var path := baked_path(state, sun_right)
	if not ResourceLoader.exists(path):
		return false
	var im := (load(path) as Texture2D).get_image()
	if im.get_width() != w or im.get_height() != h:
		return false
	if im.get_format() != Image.FORMAT_L8:
		im.convert(Image.FORMAT_L8)
	px = im.get_data()
	for y in h:
		for x in range(outline[y], w):
			px[y * w + x] = 0
	return true


## The stone's own texture: soft mottled patches a tone up or down, in drifts,
## and a few single crystals.
func _mottle(amount: float) -> void:
	for i in int(w * h / 2600.0 * amount):
		var cx := rng.randi_range(4, w - 30)
		var cy := rng.randi_range(4, h - 6)
		var by := 1 if rng.randf() < 0.45 else -1
		for k in rng.randi_range(2, 5):
			blot(cx + rng.randi_range(-16, 16), cy + rng.randi_range(-12, 12), rng.randf_range(1.5, 5.0), rng.randf_range(1.0, 3.0), by)
	for i in int(w * h / 900.0 * amount):
		var x := rng.randi_range(2, w - 24)
		var y := rng.randi_range(2, h - 3)
		var by := 2 if rng.randf() < 0.5 else -3
		shift(x, y, by)
		if rng.randf() < 0.5:
			shift(x + 1, y, by)


## Big planes of the wall that face another way: a tall slab of it a couple of
## tones darker, its lit edge where the wall breaks back toward you.
func _planes() -> void:
	if style in ["slab", "dike", "knobs"] or rock in ["dome", "polished"]:
		return
	for i in 1 + h / 700:
		var x := rng.randi_range(20, w - 220)
		var y0 := rng.randi_range(-120, h - 260)
		var long := rng.randi_range(260, 620)
		var wide := rng.randi_range(34, 96)
		var lean := rng.randf_range(-0.12, 0.12)
		var phase := rng.randf() * TAU
		var jag := 0
		var jag_until := 0
		for k in long:
			var y := y0 + k
			if y < 0 or y >= h:
				continue
			if k >= jag_until:
				jag = rng.randi_range(-5, 5)
				jag_until = k + rng.randi_range(14, 60)
			var t := float(k) / long
			var taper := minf(minf(t, 1.0 - t) * 7.0, 1.0)
			var left := x + int(lean * k + sin(k * 0.018 + phase) * 5.0) + jag / 2
			var width := int(wide * taper)
			if width < 3:
				continue
			# the break: a dark line, and the lit corner beside it
			put(left - 1, y, _keep_warm(left - 1, y, LIT))
			put(left, y, _keep_warm(left, y, SHADE))
			for xx in range(left + 1, left + width):
				# the far side feathers back into the face in clean fingers
				var f := float(xx - left) / width
				if f > 0.72 and P.smooth_noise(xx * 0.11, y * 0.012, i * 9 + 3) < (f - 0.72) * 3.6:
					continue
				shift(xx, y, -3 if f < 0.4 else -2)


func _keep_warm(x: int, y: int, tone: int) -> int:
	if x < 0 or y < 0 or x >= w or y >= h:
		return tone
	var v := px[y * w + x]
	return tone + WARM if v > WARM and v < EXTRA else tone


## Exfoliation: thin shells of granite, each ending in an arc or a slanting
## lip with a line of shadow under it and the light on the edge below.
func _big_marks() -> void:
	var arches := rock == "arches"
	var count := (h / 110 if arches else h / 210) if style != "knobs" else h / 500
	if style in ["slab", "dike"] or rock in ["polished", "dome"]:
		count = h / 260
	for i in count:
		var cx := rng.randi_range(40, w - 120)
		var cy := rng.randi_range(20, h - 40)
		var span := rng.randi_range(110, 330) if arches else rng.randi_range(50, 190)
		var rise := span * rng.randf_range(0.14, 0.34)
		var lean := rng.randf_range(-0.2, 0.2)
		var deep := rng.randi_range(4, 11) if arches else rng.randi_range(2, 7)
		var phase := rng.randf() * TAU
		for k in span:
			var t := float(k) / span
			var x := cx - span / 2 + k
			if x < 2 or x >= w - 24:
				continue
			var y := cy + int(-sin(t * PI) * rise + (t - 0.5) * span * lean + sin(k * 0.09 + phase) * 1.4)
			var fade := sin(t * PI)
			# broken here and there, so it reads as rock and not as wire
			if P.smooth_noise(k * 0.05, i * 3.7, 5) < 0.18:
				continue
			shift(x, y - 1, 2)
			put(x, y, _keep_warm(x, y, DARK if fade > 0.35 else DIM))
			var shade := int(deep * fade)
			for d in shade:
				shift(x, y + 1 + d, -3 if d < shade / 2 else -2)
			if fade < 0.75:
				shift(x, y + 1 + shade, 2)


## Water streaks: long blue-grey stripes with clean edges, running down from
## the ledges and the cracks and splitting into fingers as they dry out.
func _streaks(wet: float) -> void:
	var amount := 0.55
	if "streaks" in deco:
		amount = 1.3
	elif style in ["slab", "dike", "knobs"]:
		amount = 0.3
	amount += wet * 0.7
	var starts: Array[Vector2i] = []
	for r in [0, top]:
		var y := at_hold(r, 0).y + 40
		for i in int(7.0 * amount) + 1:
			starts.append(Vector2i(rng.randi_range(int(L.GRID_X * 2.0) - 40, w - 130), y))
	var under := starts.size()
	for i in int(h / 260.0 * amount) + 1:
		starts.append(Vector2i(rng.randi_range(16, w - 110), rng.randi_range(-80, h - 200)))
	for i in starts.size():
		var start := starts[i]
		# one that comes out from under a ledge starts full width
		var hangs := i < under
		var long := rng.randi_range(110, 420)
		var by := -3 if rng.randf() < 0.6 else -4
		var phase := rng.randf() * TAU
		# one wet stripe at the top; further down only its deepest threads
		var fingers: Array[Vector3i] = []
		var off := 0
		for f in rng.randi_range(1, 4):
			var fw := rng.randi_range(3, 9)
			fingers.append(Vector3i(off, fw, int(long * rng.randf_range(0.35, 1.0))))
			off += fw + (0 if rng.randf() < 0.55 else rng.randi_range(2, 6))
		for k in long:
			var y := start.y + k
			if y < 0 or y >= h:
				continue
			var x := start.x + int(sin(k * 0.021 + phase) * 2.5)
			for f in fingers:
				var left := f.z - k
				if left <= 0:
					continue
				# it narrows to a point where it dries out
				var fw := clampi(left / 9, 1, f.y)
				if not hangs:
					fw = mini(fw, 1 + (k - f.x) / 7)
				if fw < 1:
					continue
				shift_row(x + f.x + (f.y - fw) / 2, y, fw, by)
				if f.y > 6 and left > 60:
					shift_row(x + f.x + f.y / 2, y, 2, -2)


## Cracks that aren't the climb: long joints wandering up the face, a dark
## hair with the light on its right-hand lip.
func _cracks() -> void:
	var count := w * h / 26000
	if style in ["slab", "dike", "knobs"]:
		count /= 2
	for i in count:
		var x := float(rng.randi_range(10, w - 60))
		var y := rng.randi_range(-20, h)
		var long := rng.randi_range(30, 190)
		var drift := rng.randf_range(-0.22, 0.22)
		var bold := rng.randf() < 0.3
		for k in long:
			if rng.randf() < 0.06:
				drift = clampf(drift + rng.randf_range(-0.3, 0.3), -0.5, 0.5)
			x += drift
			var xx := int(x)
			var yy := y + k
			if yy < 0 or yy >= h or xx < 2 or xx >= w - 30:
				continue
			if k % 53 > 44 and not bold:
				continue
			put(xx, yy, _keep_warm(xx, yy, DARK if bold else SHADE))
			if bold and k > 6 and k < long - 6:
				put(xx - 1, yy, _keep_warm(xx - 1, yy, DIM))
			shift(xx + 1, yy, 2)
			# a side branch
			if k == long / 2 and rng.randf() < 0.45:
				var bx := xx
				var dir := 1 if rng.randf() < 0.5 else -1
				for b in rng.randi_range(8, 26):
					bx += dir
					var by := yy - b / 2
					put(bx, by, _keep_warm(bx, by, SHADE))
					shift(bx, by + 1, 2)


func _lichen() -> void:
	var patches := h / 150
	if "lichen" in deco:
		patches = h / 50
	for i in patches:
		var cx := rng.randi_range(16, w - 80)
		var cy := rng.randi_range(16, h - 16)
		var col: int = [LICHEN_O, LICHEN_Y, LICHEN_G, LICHEN_O][rng.randi() % 4]
		# rosettes: small rings and dots in a drift, biggest in the middle
		for k in rng.randi_range(5, 12):
			var p := Vector2i(cx + int(rng.randfn(0.0, 9.0)), cy + int(rng.randfn(0.0, 6.0)))
			var r := rng.randi_range(0, 2)
			if r == 0:
				put(p.x, p.y, col)
				continue
			for a in 12:
				var q := p + Vector2i((Vector2.from_angle(a * TAU / 12.0) * r).round())
				put(q.x, q.y, col)
			if r == 2 and rng.randf() < 0.5:
				put(p.x, p.y, col)


# ---------------------------------------------------------------- the edge

## The arete against the sky: straight runs stepped in and out from each
## other, with small chips in them, and past it the side of the wall turning
## away from you, with a ragged outline of its own.
func _make_edge() -> void:
	edge.resize(h)
	outline.resize(h)
	_spine.resize(h)
	var far := w - EDGE_IN.x * 2
	var near := w - EDGE_IN.y * 2
	var ex := near - 14
	var y := 0
	while y < h:
		var run := rng.randi_range(26, 130)
		var big := rng.randf() < 0.2
		ex = clampi(ex + (rng.randi_range(12, 22) if big else rng.randi_range(2, 8)) * (1 if rng.randf() < 0.5 else -1), far, near)
		var drift := rng.randf_range(-0.12, 0.12)
		var chip := rng.randi_range(0, run)
		for k in run:
			if y + k >= h:
				break
			var e := ex + int(drift * k)
			_spine[y + k] = clampi(e, far - 4, near + 4)
			if absi(k - chip) < 5:
				e -= 5 - absi(k - chip)
			edge[y + k] = clampi(e, far - 4, near + 4)
		ex = _spine[mini(y + run, h) - 1]
		y += run
	y = 0
	var width := 16
	while y < h:
		var run := rng.randi_range(18, 80)
		width = clampi(width + rng.randi_range(-8, 8), 7, 28)
		var drift := rng.randf_range(-0.15, 0.15)
		for k in run:
			if y + k >= h:
				break
			outline[y + k] = mini(_spine[y + k] + clampi(width + int(drift * k), 5, 31), w)
		y += run


## The turned side: lit or in shade as one flat plane, ribbed with a few
## flutes, a joint across it now and then, and the arete itself in a bright
## or a dark line.
func _side_face() -> void:
	var tone := LIT if sun_right else DARK
	var icy := style in ["snow", "ice"]
	if icy and not sun_right:
		tone = DIM
	var flute := 6
	var next := 0
	for y in h:
		if y >= next:
			flute = rng.randi_range(4, 11)
			next = y + rng.randi_range(20, 90)
			if rng.randf() < 0.6:
				for x in range(edge[y], outline[y]):
					put(x, y, tone - 4)
				continue
		var e := edge[y]
		var o := outline[y]
		for x in range(e, o):
			var k := x - _spine[y]
			var v := tone
			if k == flute or k == flute * 2 + 3:
				v = tone - 3
			elif k == flute + 1 or k == flute * 2 + 4:
				v = tone + 2
			elif k > flute * 2 + 4:
				v = tone - 1 if sun_right else tone + 2
			put(x, y, clampi(v, 1, STEPS))
		# the face turns before the corner
		var turn := 2 if sun_right else -2
		shift_row(e - 9, y, 7, turn / 2)
		put(e - 2, y, CREAM if sun_right else DIM)
		put(e - 1, y, HI if sun_right else SHADE)
		put(e, y, tone - 4 if sun_right else SEAM + 1)
	# steps in the arete: a lit sill where it juts, shade under it
	for y in range(1, h):
		var d := edge[y] - edge[y - 1]
		if d > 2:
			rect(edge[y - 1] - 3, y, d + 3, 1, HI)
			rect(edge[y - 1] - 3, y + 1, d + 2, 1, LIT)
		elif d < -2:
			rect(edge[y] - 4, y, 4, 2, DARK)


## Clears everything past the outline and draws its dark edge.
func _cut_edge() -> void:
	for y in h:
		var o := outline[y]
		var row := y * w
		for x in range(o, w):
			px[row + x] = 0
		if o > 0:
			px[row + o - 1] = SEAM + 1
	for y in range(1, h):
		# close the outline where it steps
		var a := mini(outline[y], outline[y - 1])
		var b := maxi(outline[y], outline[y - 1])
		if b - a > 1:
			var yy := y if outline[y] > outline[y - 1] else y - 1
			for x in range(a, b):
				px[yy * w + x] = SEAM + 1


# ---------------------------------------------------------------- features

func _features(baked: bool) -> void:
	if "corner" in deco:
		_corner()
	if "flake" in deco or style == "flake":
		_flakes()
	if style == "dike":
		_dike()
	if style == "knobs" and not baked:
		_knob_field()
	if "lightning_bolt" in deco:
		_lightning_bolt()


## Two planes meeting in an inside corner: the right-hand one in shade, a
## crack down the seam.
func _corner() -> void:
	var seam := int((L.GRID_X + 2.5 * L.COL_W) * 2.0)
	for y in h:
		var x := seam + int(sin(y * 0.013) * 3.0)
		for xx in range(x + 5, mini(edge[y], w)):
			var f := float(xx - x) / 180.0
			if f < 1.0:
				shift(xx, y, -4 if f < 0.35 else (-3 if f < 0.7 else -2))
		shift_row(x - 30, y, 26, 1)
		put(x - 2, y, CREAM)
		put(x - 1, y, HI)
		rect(x, y, 5, 1, SEAM)
		put(x + 5, y, DARK)


## Flakes standing off the face: a plate with a bright free edge, the dark gap
## behind it and the shadow it throws.
func _flakes() -> void:
	for r in range(1, top, 3):
		var cols: Array = state.holds.get(r, {}).keys()
		if cols.is_empty():
			continue
		var p := at_hold(r, cols[0])
		_flake(p.x - 14, p.y + 52, rng.randi_range(120, 190), rng.randi_range(18, 28), rng.randf_range(-0.12, 0.12))


func _flake(x: int, bottom: int, tall: int, wide: int, lean: float) -> void:
	for k in tall:
		var t := float(k) / tall
		var body := sqrt(maxf(sin(t * PI), 0.0))
		var half := int(wide * body) + int(P.smooth_noise(k * 0.12, x, 3) * 3.0)
		var left := x + int(lean * k)
		var y := bottom - k
		if y < 0 or y >= h:
			continue
		for s in half:
			var f := float(s) / maxi(half, 1)
			if f > 0.3 + P.smooth_noise(k * 0.06, x * 0.1, 7) * 0.4:
				shift(left + s, y, 1)
		var e := left + half
		put(e - 1, y, HI)
		put(e, y, CREAM)
		var gap := 2 + int(body * 3.0)
		rect(e + 1, y, gap, 1, SEAM)
		put(e + gap, y, DEEP)
		var cast := int(3 + 8.0 * body)
		for s in cast:
			shift(e + 1 + gap + s, y, -4 if s < cast / 2 else -2)


## The dike: a ribbon of darker, knobbly rock snaking up the slab along the
## holds.
func _dike() -> void:
	var line: Array[Vector2] = [Vector2(at_hold(0, 2)) + Vector2(0, 140)]
	for r in range(1, top):
		for col: int in state.holds[r]:
			if state.holds[r][col].get("dike", false):
				line.append(Vector2(at_hold(r, col)))
				break
	line.append(Vector2(at_hold(top, 2)) - Vector2(0, 200))
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		for y in range(int(b.y), int(a.y)):
			var t := inverse_lerp(a.y, b.y, y)
			t = t * t * (3.0 - 2.0 * t)
			var x := int(lerpf(a.x, b.x, t) + sin(y * 0.026) * 4.0)
			var half := 10 + int(P.smooth_noise(y * 0.07, 2.0, 4) * 7.0)
			# a rough, raised rib: dark rock crowded with pale crystals
			for xx in range(x - half, x + half):
				var n := P.smooth_noise((xx - x) * 0.21 + i * 9.0, y * 0.17, 14)
				var side := float(xx - x) / half
				var v := DIM + 1 - int(side * 2.0)
				if n > 0.62:
					v += 4
				elif n < 0.3:
					v -= 3
				elif P.smooth_noise((xx - x) * 0.21 + i * 9.0, y * 0.17 - 0.2, 14) > 0.62:
					v = DARK
				put(xx, y, v)
			rect(x - half - 1, y, 2, 1, HI)
			rect(x + half - 2, y, 2, 1, DEEP)
			for s in 7:
				shift(x + half + s, y, -4 if s < 4 else -2)


## Feldspar knobs standing out of the face in loose clusters.
func _knob_field() -> void:
	for k in w * h / 15000:
		var cx := rng.randi_range(20, w - 90)
		var cy := rng.randi_range(20, h - 20)
		for i in rng.randi_range(2, 5):
			_knob(cx + rng.randi_range(-28, 28), cy + rng.randi_range(-20, 20), rng.randf_range(3.0, 8.0), FACE)


## One knob: a rounded lump, lit on its upper left, its shadow down and right.
func _knob(x: int, y: int, r: float, tone: int) -> void:
	var ry := r * 0.8
	for yy in range(int(-ry) - 1, int(ry * 2.4) + 2):
		for xx in range(int(-r) - 1, int(r * 2.2) + 2):
			var d := Vector2(xx / r, yy / ry)
			var n := d.length()
			if n <= 1.0:
				var f := -(d.x * 0.6 + d.y * 0.8)
				put(x + xx, y + yy, CREAM if f > 0.62 and r > 3.5 else (tone + 3 if f > 0.2 else (tone if f > -0.45 else SHADE)))
			elif n <= 1.0 + 1.3 / r and d.x + d.y > -0.5:
				put(x + xx, y + yy, SEAM + 1)
			elif Vector2((xx - r * 0.55) / r, (yy - ry * 0.8) / ry).length() < 1.0:
				shift(x + xx, y + yy, -4)


## Midnight Lightning's chalk bolt beside its hold, smudged where it's been
## redrawn for decades.
func _lightning_bolt() -> void:
	var o := Vector2(at_hold(6, 4)) + Vector2(-4, -4)
	var pts := PackedVector2Array()
	for v: Vector2 in [Vector2(0, 0), Vector2(-20, 36), Vector2(-4, 32), Vector2(-22, 76), Vector2(12, 26), Vector2(-6, 29), Vector2(14, 0)]:
		pts.append(o + v)
	for y in range(int(o.y) - 2, int(o.y) + 80):
		for x in range(int(o.x) - 28, int(o.x) + 22):
			var at := Vector2(x, y)
			if Geometry2D.is_point_in_polygon(at, pts):
				put(x, y, CHALK_D if P.noise(x / 2, y / 2, 3) > 0.86 else CHALK)
			elif Geometry2D.is_point_in_polygon(at - Vector2(1, 1), pts) or Geometry2D.is_point_in_polygon(at + Vector2(1, 0), pts):
				put(x, y, CHALK_D)


# ---------------------------------------------------------------- chimney

## Two walls close together with a dark slot between them: columns of deep
## shade, a little sky-light on its back wall. Returns the slot on the menu
## grid.
func _chimney() -> Rect2i:
	var left := (int(L.CHIMNEY_X) - L.CHIMNEY_HALF) * 2
	var right := (int(L.CHIMNEY_X) + L.CHIMNEY_HALF) * 2
	for y in h:
		var wl := int(P.smooth_noise(y * 0.03, 1.0, 6) * 4.0)
		var wr := int(P.smooth_noise(y * 0.035, 9.0, 6) * 4.0)
		for x in range(right - wr, edge[y]):
			var f := float(x - right) / 120.0
			shift(x, y, -5 if f < 0.2 else (-4 if f < 0.7 else -3))
		for x in range(left + wl, right - wr):
			var f := absf(x - (left + right) * 0.5) / ((right - left) * 0.5)
			var v := DARK if f < 0.34 else (DEEP if f < 0.66 else SEAM + 1)
			if P.smooth_noise(x * 0.16, y * 0.02, 12) > 0.62:
				v += 1
			put(x, y, v)
		put(left + wl - 3, y, HI)
		put(left + wl - 2, y, CREAM)
		put(left + wl - 1, y, HI)
		put(left + wl, y, SEAM)
		put(right - wr - 1, y, SEAM)
		put(right - wr, y, DIM)
		put(right - wr + 1, y, BASE)
	return Rect2i(left / 2, 0, (right - left) / 2, h / 2)


# ---------------------------------------------------------------- roofs

## A roof pitch, from the side: the cliff you belay on at the left, a ceiling
## jutting out over the drop with its crack, the lip, and the ledge above it.
## Returns {"image", "lip_x", "ledge_y", "wall_x", "shelf_top", "ramp"}, the
## picture at full size and the rest on the menu grid.
static func paint_roof(p_state: ClimbState, rock_key: String, pal: Dictionary, seed_value: int, wet := 0.0) -> Dictionary:
	var wall := ClimbWall.new()
	return wall._paint_roof(p_state, rock_key, pal, seed_value, wet)


func _paint_roof(p_state: ClimbState, rock_key: String, pal: Dictionary, seed_value: int, wet: float) -> Dictionary:
	_setup(p_state, rock_key, seed_value)
	var c := ClimbRock.colors(rock_key, pal)
	w = L.roof_width(top) * 2
	h = int(L.SCREEN.y) * 2
	var hour := float(pal.get("hour", 12.0))
	sun_right = Sun.direction(hour).x > 0.2 and Sun.daylight(hour) > 0.3
	var wall_x := (int(L.roof_px(top, 0, 2).x) - 26) * 2
	var lip_x := (int(L.roof_px(top, top - 1, 2).x) + 14) * 2
	var shelf_top := (int(L.ROOF_Y - L.ROOF_TOP_LIFT) - 2) * 2
	var crack_y := int(L.ROOF_Y) * 2
	outline.resize(h)
	outline.fill(w)
	edge = outline.duplicate()
	var baked := _baked_face()
	if not baked:
		_face(seed_value, wet)
		_mottle(FACES[rock].mottle)
	style = "crack"
	if not baked:
		_big_marks()
	_streaks(wet)
	if not baked:
		_cracks()
	_lichen()
	var ledge_y := crack_y + 124
	# The ceiling's underside, in blocks that hang to different depths.
	var under := PackedInt32Array()
	under.resize(w)
	var roof_from := PackedInt32Array()
	roof_from.resize(w)
	var x := 0
	var depth := 30
	while x < w:
		var run := rng.randi_range(22, 84)
		depth = clampi(depth + rng.randi_range(-7, 7), 24, 38)
		for k in run:
			if x + k < w:
				under[x + k] = crack_y + depth + int(P.smooth_noise((x + k) * 0.06, 1.0, 7) * 4.0)
				roof_from[x + k] = x
		x += run
	for xx in w:
		var from := 0
		var to := h
		if xx >= wall_x:
			to = under[xx]
		if xx >= lip_x:
			from = shelf_top + int(P.smooth_noise(xx * 0.04, 5.0, 8) * 3.0)
			to = under[xx] - 44 - (xx - lip_x) / 5
			if xx >= lip_x + 240 or to <= from + 6:
				to = from
		for y in range(0, mini(from, h)):
			px[y * w + xx] = 0
		# the block the belay ledge is the top of stays, a wedge off the cliff
		var prow := 0
		if xx >= wall_x and xx < wall_x + 150:
			var f := (xx - wall_x) / 150.0
			prow = int(lerpf(150.0, 16.0, sqrt(f)) + P.noise(xx / 23, 2, 6) * 16.0)
		for y in range(maxi(to, 0), h):
			if prow > 0 and y > ledge_y + 8 and y < ledge_y + prow:
				shift(xx, y, -3)
				if y == ledge_y + prow - 1:
					px[y * w + xx] = SEAM + 1
				continue
			px[y * w + xx] = 0
		if xx < wall_x or to <= from:
			continue
		# the underside turns away from the light: three flat steps of shade
		var hang := to - from
		for d in mini(46, hang):
			shift(xx, to - 1 - d, -6 if d < 10 else (-4 if d < 26 else -2))
		if roof_from[xx] == xx:
			for d in range(1, mini(22, hang)):
				put(xx, to - d, SEAM + 1)
				shift(xx + 1, to - d, 3)
		put(xx, to - 1, SEAM + 1)
		put(xx, to - 2, DEEP)
		if xx >= lip_x:
			put(xx, from - 1, SEAM + 1)
			rect(xx, from, 1, 5, HI)
			put(xx, from + 5, CREAM)
			put(xx, from + 6, SHADE)
	# the face above the lip, its edge broken in blocks and lit along it
	for y in shelf_top:
		var out := lip_x - 2 - int(P.noise(y / 23, 4, 6) * 9.0) - int(P.smooth_noise(y * 0.09, 6.0, 6) * 3.0)
		for xx in range(out, lip_x + 1):
			put(xx, y, 0)
		put(out, y, SEAM + 1)
		rect(out - 2, y, 2, 1, HI if sun_right else SHADE)
		shift_row(out - 14, y, 12, 2 if sun_right else -2)
	# the lip itself, square-cut, and the edge of the cliff you belay on
	for y in range(shelf_top + 8, under[mini(lip_x, w - 1)]):
		var out := lip_x + int(P.smooth_noise(y * 0.07, 2.0, 4) * 4.0)
		if y > shelf_top + 60:
			put(out - 1, y, SEAM + 1)
			put(out - 2, y, LIT)
			put(out - 3, y, FACE)
	for y in range(0, h):
		var e := wall_x + int(P.smooth_noise(y * 0.03, 8.0, 5) * 8.0) - 4
		if y < under[clampi(e, 0, w - 1)]:
			continue
		if y > ledge_y and y < ledge_y + 130:
			continue
		for xx in range(e, mini(e + 14, w)):
			put(xx, y, 0)
		put(e - 1, y, SEAM + 1)
		put(e - 2, y, HI if sun_right else SHADE)
		shift_row(e - 12, y, 10, 1 if sun_right else -2)
	_ledge(wall_x - 96, wall_x + 148, ledge_y + 2, 0)
	# The crack along the ceiling, and what your hands and feet have on it.
	var x0 := int(L.roof_px(top, 0, 2).x) * 2
	var x1 := int(L.roof_px(top, top - 1, 2).x) * 2 + 16
	for xx in range(x0 - 20, x1):
		var y := crack_y + int(sin(xx * 0.03) * 3.0) + int(P.smooth_noise(xx * 0.07, 3.0, 5) * 9.0 + P.noise(xx / 4, 3, 5) * 2.0) - 5
		var wide := 2 + int(P.smooth_noise(xx * 0.08, 0.0, 9) * 9.0)
		rect(xx, y - wide / 2, 1, wide, SEAM)
		put(xx, y - wide / 2 - 1, DARK)
		put(xx, y - wide / 2 + wide, HI)
		put(xx, y - wide / 2 + wide + 1, LIT)
	for r in range(1, top):
		for col: int in state.holds.get(r, {}):
			var p := Vector2i(L.roof_px(top, r, col) * 2.0)
			_block(p + Vector2i(-7, 6), 15, 3, 5)
			_chalk_top(p + Vector2i(-5, 6), 10)
			if state.holds[r][col].get("crux", false):
				_chalk_dabs(p + Vector2i(0, 8), 10, 7)
	return {"image": _image(c, pal, wet), "lip_x": lip_x / 2, "ledge_y": ledge_y / 2 + 1, "wall_x": wall_x / 2, "shelf_top": shelf_top / 2, "ramp": c.ramp}


# ---------------------------------------------------------------- snow and ice

func _glacier() -> void:
	var snow := style == "snow"
	if snow:
		# wind ridges: long low crescents, lit on top and blue below
		for i in w * h / 5200:
			var x := rng.randi_range(6, w - 40)
			var y := rng.randi_range(6, h - 6)
			var long := rng.randi_range(14, 60)
			for k in long:
				var t := float(k) / long
				var yy := y - int(sin(t * PI) * long * 0.09)
				put(x + k, yy, CREAM)
				shift(x + k, yy + 1, -2)
				if t > 0.2 and t < 0.8:
					shift(x + k, yy + 2, -3)
					shift(x + k, yy + 3, -2)
	else:
		# old ice: pale fractures, bubbles, and blue hollows chopped in it
		for i in w * h / 15000:
			var x := float(rng.randi_range(10, w - 60))
			var y := rng.randi_range(0, h)
			var drift := rng.randf_range(-0.7, 0.7)
			for k in rng.randi_range(20, 90):
				x += drift
				if rng.randf() < 0.1:
					drift = rng.randf_range(-0.8, 0.8)
				put(int(x), y + k, CREAM)
				shift(int(x) + 1, y + k, -4)
		for i in w * h / 3400:
			var x := rng.randi_range(6, w - 50)
			var y := rng.randi_range(6, h - 8)
			var rx := rng.randf_range(3, 9)
			blot(x, y, rx, rx * 0.5, -3)
			for k in range(int(-rx) + 1, int(rx)):
				put(x + k, y + int(rx * 0.5) + 1, HI)
	for i in maxi(h / 420, 2):
		var x := rng.randi_range(0, w - 260)
		var y := rng.randi_range(16, h - 16)
		var phase := rng.randf() * 6.0
		var long := rng.randi_range(120, 300)
		for k in long:
			var yy := y + int(sin(k * 0.025 + phase) * 7.0 + k * 0.05)
			var deep := int(sin(float(k) / long * PI) * 5.0) + 1
			put(x + k, yy - 1, CREAM)
			rect(x + k, yy, 1, deep, DARK)
			put(x + k, yy, DEEP)
			put(x + k, yy + deep, HI)
	if "crevasse" in deco:
		for r in range(3, top, 3):
			var p := at_hold(r, 2)
			for k in 344:
				var t := float(k) / 344.0
				var x := p.x - 172 + k
				var y := p.y - 10 + int(sin(k * 0.014 + r) * 6.0)
				var deep := 4 + int(sin(t * PI) * 14.0)
				put(x, y - 2, CREAM)
				put(x, y - 1, CREAM)
				for d in deep:
					put(x, y + d, SEAM if d < 3 else (DEEP if d < deep - 4 else DARK))
				put(x, y + deep, HI)
			# the snow bridge carrying the line across
			var bx := int(at_hold(r, state.holds[r].keys()[0]).x) - 26
			for k in 62:
				var t := sin(k / 61.0 * PI)
				var y0 := p.y - 8 - int(t * 3.0) + int(P.smooth_noise(k * 0.2, r, 3) * 2.0)
				var y1 := p.y + 8 + int(t * 9.0)
				rect(bx - 4 + k, y0, 1, y1 - y0, LIT)
				rect(bx - 4 + k, y0, 1, 3, CREAM)
				rect(bx - 4 + k, y1 - 5, 1, 5, BASE)
				put(bx - 4 + k, y1, DARK)


# ---------------------------------------------------------------- ledges

func _ledges() -> void:
	for r in [0, top]:
		var y := at_hold(r, 0).y + 14
		var from := int(L.GRID_X * 2.0) - 60 - rng.randi_range(0, 120)
		var to := mini(edge[clampi(y, 0, h - 1)] - 26, int((L.GRID_X + 5 * L.COL_W) * 2.0) + 16 + rng.randi_range(0, 70))
		_ledge(from, to, y, r)
		var left := from - rng.randi_range(16, 46)
		if left > 60 and rng.randf() < 0.8:
			_ledge(maxi(left - rng.randi_range(40, 110), 4), left, y + rng.randi_range(-12, 14), -1)
		if r == top and not state.route.boulder:
			_anchor_bolts(int((L.GRID_X + 1.6 * L.COL_W) * 2.0), y)


## A ledge: you look a little down onto its top, a pale shelf with grit and
## pebbles on it. Its front is broken into blocks of their own depth and tone,
## each with a lit corner, and under it the rock is undercut and in shadow.
## [param y] is where you stand. [param row] -1 for a small one off to the side.
func _ledge(from: int, to: int, y: int, row: int) -> void:
	var icy := style in ["snow", "ice"]
	var length := maxi(to - from, 1)
	var x := maxi(from, 0)
	var last := mini(to, w)
	var stand := Vector2i(int(L.GRID_X * 2.0) - 60, int((L.GRID_X + 5 * L.COL_W) * 2.0))
	while x < last:
		var wide := mini(rng.randi_range(14, 58), last - x)
		if last - x - wide < 10:
			wide = last - x
		var tone: int = [SHADE + 1, DIM, DIM + 1, DIM + 2][rng.randi() % 4]
		if icy:
			tone = BASE
		var front := rng.randi_range(9, 26)
		var slant := rng.randi_range(-7, 7)
		var step := rng.randi_range(-2, 3)
		# off to the sides of where people stand, the shelf breaks up and down
		if x < stand.x or x > stand.y or row < 0:
			step = rng.randi_range(-7, 6)
		var facet := rng.randi_range(5, maxi(wide - 4, 6))
		for i in wide:
			var xx := x + i
			var ends := minf(float(xx - from), float(to - xx))
			var full := clampf(ends / minf(38.0, length * 0.4), 0.0, 1.0)
			full = sqrt(full)
			var back := y + step - 3 - int((3.0 + P.smooth_noise(xx * 0.06, row, 4) * 5.0) * full)
			var lip := maxi(y + step + 3 + int(P.smooth_noise(xx * 0.045, row + 5.0, 8) * 3.0), back + 2)
			var deep := maxi(int((front + slant * i / float(wide)) * (0.15 + 0.85 * full)), 2)
			put(xx, back - 1, DIM)
			for yy in range(back, lip):
				put(xx, yy, LIT)
			if P.noise(xx / 3, row, 21) > 0.7:
				put(xx, back + 1, FACE)
			if P.noise(xx / 5, row, 22) > 0.7:
				put(xx, lip - 2, HI)
			put(xx, lip, CREAM)
			put(xx, lip + 1, HI)
			for d in range(2, deep):
				# two facets to a block, the left one turned to the light
				var v := tone + 2 if i < facet else tone
				if d > deep * 0.62:
					v -= 2
				put(xx, lip + d, v)
			if i == 0 and x > from:
				for d in range(1, deep + 1):
					put(xx, lip + d, SEAM + 1)
			elif i == 1 and not icy:
				for d in range(2, deep - 1):
					put(xx, lip + d, tone + 4)
			put(xx, lip + deep, DEEP)
			put(xx, lip + deep + 1, SEAM + 1)
			# the undercut, then the shadow the ledge throws on the wall
			var cast := int((12 + 20.0 * P.smooth_noise(xx * 0.03, 2.0, row + 3)) * full)
			for d in cast:
				shift(xx, lip + deep + 2 + d, -5 if d < cast / 3 else (-3 if d < cast * 2 / 3 else -2))
		x += wide
	if icy:
		return
	# loose blocks and grit on the shelf, tufts in its back corner
	for i in length / 60 + 1:
		var sx := rng.randi_range(from + 12, maxi(to - 20, from + 13))
		if sx > stand.x + 60 and sx < stand.y - 20 and rng.randf() < 0.6:
			continue
		_stone(sx, y + 2, rng.randi_range(4, 11))
	for i in length / 34:
		var sx := rng.randi_range(from + 8, maxi(to - 12, from + 9))
		rect(sx, y, rng.randi_range(2, 4), 2, DIM)
		put(sx, y, HI)
	for i in length / 90 + 1:
		_tuft(rng.randi_range(from + 6, maxi(to - 10, from + 7)), y - 3)


## A loose stone sitting on a ledge, its foot at [param y].
func _stone(x: int, y: int, wide: int) -> void:
	var tall := maxi(wide * 2 / 3, 3)
	for yy in tall:
		var half := wide / 2 - (1 if yy == 0 or yy == tall - 1 else 0) - (1 if yy == 0 and wide > 7 else 0)
		for xx in range(-half, half + 1):
			put(x + xx, y - tall + yy, HI if yy < tall / 3 else (FACE if xx < half / 3 else DIM))
		put(x - half - 1, y - tall + yy, SEAM + 1)
		put(x + half + 1, y - tall + yy, SEAM + 1)
	rect(x - wide / 2 + 2, y - tall - 1, wide - 3, 1, DARK)
	rect(x - wide / 2, y, wide + 3, 1, SEAM + 1)


## A tuft of grass or a cushion of moss growing out of the rock.
func _tuft(x: int, y: int) -> void:
	var tall := rng.randi_range(4, 9)
	for i in rng.randi_range(5, 9):
		var bx := x + i * 2 - 8
		var hh := tall - absi(i - 4) + rng.randi_range(-1, 1)
		var lean := (i - 4) / 3
		for k in maxi(hh, 2):
			put(bx + lean * k / 4, y - k, MOSS_L if k > hh - 3 else (MOSS if i % 2 == 0 else MOSS_D))


## Two bolts, their hangers and the chain between them, above a belay.
func _anchor_bolts(x: int, y: int) -> void:
	for i in 2:
		var bx := x + i * 52
		var by := y - 22
		rect(bx - 1, by - 1, 9, 10, SEAM)
		rect(bx, by, 7, 8, BOLT)
		rect(bx + 5, by + 1, 2, 7, BOLT_D)
		rect(bx + 2, by + 2, 3, 3, SEAM)
		put(bx + 2, by + 2, BOLT)
	for k in range(4, 52):
		var sag := int(sin((k - 4) / 48.0 * PI) * 7.0)
		if k % 5 != 4:
			put(x + k + 1, y - 13 + sag, SEAM)
			put(x + k + 1, y - 14 + sag, BOLT if k % 5 < 2 else BOLT_D)
			put(x + k + 1, y - 15 + sag, SEAM)


# ---------------------------------------------------------------- the line

func _holds() -> void:
	if style == "chimney":
		_chimney_holds()
		return
	var icy := style in ["snow", "ice"]
	if not icy:
		for r in range(1, top):
			for col: int in state.holds.get(r, {}):
				if not state.holds[r][col].get("crack", false):
					continue
				var p := Vector2(at_hold(r, col)) + Vector2(6, 0)
				var joined := false
				for dx in [0, -1, 1]:
					if r < top - 1 and state.holds.get(r + 1, {}).get(col + dx, {}).get("crack", false):
						_crack_line(p, Vector2(at_hold(r + 1, col + dx)) + Vector2(6, 0), false)
						joined = true
						break
				if not joined:
					_crack_line(p + Vector2(0, 4), p - Vector2(0, 34), true)
				if not _crack_below(r, col):
					_crack_line(p + Vector2(0, 32), p, true)
	for r in range(1, top):
		for col: int in state.holds.get(r, {}):
			_hold(at_hold(r, col), state.holds[r][col])


func _crack_below(r: int, col: int) -> bool:
	for dx in [-1, 0, 1]:
		if state.holds.get(r - 1, {}).get(col + dx, {}).get("crack", false):
			return true
	return false


## A crack you climb, from [param a] up to [param b]: a dark slot that opens
## into pods and pinches down, its left lip in the light, the right wall of it
## catching a little. [param fades] narrows it to nothing at the upper end.
func _crack_line(a: Vector2, b: Vector2, fades: bool) -> void:
	var y0 := int(minf(a.y, b.y))
	var y1 := int(maxf(a.y, b.y))
	for y in range(y0, y1 + 1):
		var t := inverse_lerp(a.y, b.y, y)
		# straight runs with a kink every so often, as granite splits
		var knot := y / 17
		var u := (y % 17) / 17.0
		var jog := lerpf(P.noise(knot, int(a.x), 6), P.noise(knot + 1, int(a.x), 6), u) * 11.0 - 5.5
		var along := clampf(t * 1.24 - 0.12, 0.0, 1.0)
		if absf(b.x - a.x) > 20.0:
			# a crack crossing the face goes over in steps, steep then slack
			along = clampf(along + 0.12 * sin(along * TAU * 2.0 + a.y), 0.0, 1.0)
		var x := int(roundf(lerpf(a.x, b.x, along) + (jog + P.noise(y / 3, int(a.x), 8) * 3.0 - 1.5) * sin(clampf(t, 0.0, 1.0) * PI)))
		var wide := 2 + int(P.smooth_noise(y * 0.09, a.x, 4) * 7.0)
		if fades:
			var near := t if a.y > b.y and b.y < a.y - 33 else t
			wide = int(wide * clampf((1.0 - near) * 3.0, 0.0, 1.0)) if a.y - b.y > 33 else int(wide * clampf(near * 3.0, 0.0, 1.0))
			if wide < 1:
				continue
		shift_row(x - 5, y, 3, 1)
		put(x - 2, y, HI)
		put(x - 1, y, CREAM)
		rect(x, y, wide, 1, SEAM)
		if wide > 4:
			put(x + wide - 2, y, DEEP)
		put(x + wide - 1, y, DEEP if wide > 1 else SEAM)
		put(x + wide, y, SHADE)
		put(x + wide + 1, y, LIT)
		shift_row(x + wide + 2, y, 3, -1)


func _chimney_holds() -> void:
	var left := (int(L.CHIMNEY_X) - L.CHIMNEY_HALF) * 2
	var right := (int(L.CHIMNEY_X) + L.CHIMNEY_HALF) * 2
	for r in range(1, top):
		var y := at_hold(r, 0).y
		if r % 2 == 0:
			_nub(left - 2, y, 14, 1)
		else:
			_nub(right - 13, y, 14, -1)
		if state.holds[r].values().any(func(hd: Dictionary) -> bool: return hd.get("crux", false)):
			_chalk_dabs(Vector2i(int(L.CHIMNEY_X) * 2, y), 18, 10)


## A foothold on a chimney's wall.
func _nub(x: int, y: int, wide: int, _side: int) -> void:
	rect(x, y - 1, wide, 7, SEAM)
	rect(x, y, wide - 1, 2, CREAM)
	rect(x, y + 2, wide - 1, 3, DIM)


## One hold, drawn for what your hand does on it: jugs are big shelves you can
## see from below, edges flat rails, crimps thin ones, slopers round bulges,
## sidepulls and pinches upright ribs. Each has a lit top, a dark underside, a
## shadow and the chalk of everyone who has pulled on it.
func _hold(p: Vector2i, hold: Dictionary) -> void:
	var shape: String = hold.get("shape", hold.get("grip", "edge"))
	var size := absi(hash(p)) % 5
	if style in ["snow", "ice"]:
		_kicked_step(p)
		return
	if style == "knobs":
		_knob(p.x, p.y, 9.0 if hold.get("grip", "") == "jug" else 6.5, FACE)
		rect(p.x - 4, p.y - 4, 5, 1, CHALK)
		rect(p.x - 5, p.y - 3, 4, 1, CHALK)
	elif hold.get("crack", false):
		# the crack is the hold: chalk on its lips where hands go in
		for k in 9:
			var y := p.y - 6 + k + rng.randi_range(-1, 1)
			rect(p.x + 1 - rng.randi_range(1, 3), y, rng.randi_range(1, 3), 1, CHALK if k % 3 else CHALK_D)
		if hold.get("grip", "") == "jug":
			_block(p + Vector2i(-7, 1), 13, 5, 5)
	else:
		match shape:
			"jug":
				_block(p + Vector2i(-11 - size / 2, -2), 22 + size, 5, 8)
				_chalk_top(p + Vector2i(-8, -3), 15)
			"palm":
				_bulge(p, 13 + size, 8)
			"crimp":
				_block(p + Vector2i(-5, 0), 11 + size / 2, 2, 3)
				_chalk_top(p + Vector2i(-3, 0), 7)
			"undercling":
				_undercling(p)
			"sidepull", "gaston", "pinch":
				_rib(p, 1 if shape != "gaston" else -1)
			_:
				_block(p + Vector2i(-8, -1), 16 + size, 3, 5)
				_chalk_top(p + Vector2i(-6, -1), 11)
	if hold.get("rest", false):
		_block(p + Vector2i(-24, 12), 48, 5, 8)
	if hold.get("crux", false):
		_chalk_dabs(p, 11, 9)


## A block of rock standing out of the face: [param shelf] rows of lit top you
## look down on, [param front] rows of front in shade, an outline under it and
## to its right, and its shadow.
func _block(o: Vector2i, wide: int, shelf: int, front: int) -> void:
	var key := absi(hash(o))
	var left_cut := 2 + key % 3
	var right_cut := 2 + (key / 7) % 4
	var facet := wide * (35 + (key / 31) % 35) / 100
	var tilt := ((key / 97) % 5 - 2) / float(maxi(wide, 1))
	for x in wide:
		# a chipped slab: its ends break back at a slant, its top tilts a
		# little, and its front is two facets, the left one in the light
		var y0 := o.y + int(roundf(tilt * x)) + (1 if x < 2 or x > wide - 3 else 0)
		var tall := shelf + front
		tall -= maxi((left_cut - x) * 2, 0)
		tall -= maxi((right_cut - (wide - 1 - x)) * 2, 0)
		tall = maxi(tall - (1 if x > facet else 0), shelf)
		var y1 := y0 + tall
		put(o.x + x, y0 - 1, DIM)
		for y in range(y0, y1):
			var d := y - y0
			var v := LIT + 1 if d < shelf - 1 else CREAM
			if d >= shelf:
				v = BASE if x < facet else DIM
				if d >= shelf + front * 0.6:
					v -= 2
			put(o.x + x, y, v)
		put(o.x + x, y1, SEAM)
		for d in range(1, 4 + front / 2):
			shift(o.x + x + 2 + d / 3, y1 + d, -5 if d < 3 else -3)
	for d in range(1, shelf + front - 5):
		put(o.x + facet, o.y + shelf + d, SHADE)
	rect(o.x + wide, o.y + 1, 1, maxi(shelf + front - right_cut * 2, 1), SEAM + 1)


## A sloper: a smooth bulge, bright where it turns up to the sky.
func _bulge(p: Vector2i, rx: int, ry: int) -> void:
	for y in range(-ry, ry + 5):
		for x in range(-rx, rx + 1):
			var d := Vector2(float(x) / rx, float(y) / ry)
			var n := d.length()
			if n <= 1.0:
				var f := -(d.x * 0.35 + d.y)
				put(p.x + x, p.y + y, CREAM if f > 0.7 else (HI if f > 0.35 else (LIT if f > -0.05 else (BASE if f > -0.5 else DIM))))
			elif y > 0 and n < 1.0 + 1.4 / ry:
				put(p.x + x, p.y + y, DEEP)
			elif y > 0 and Vector2((x - 2.0) / rx, (y - 5.0) / ry).length() < 1.0:
				shift(p.x + x, p.y + y, -4)
	# palms, not fingers: a smear of chalk over the top
	for k in 5:
		rect(p.x - 7 + rng.randi_range(0, 4), p.y - ry + 2 + k, rng.randi_range(4, 9), 1, CHALK if k % 2 == 0 else CHALK_D)


## A rib you pull sideways on; [param side] is the way its good edge faces.
func _rib(p: Vector2i, side: int) -> void:
	for y in range(-11, 12):
		var half := 5 - absi(y) / 4
		for x in range(-half, half + 1):
			var f := x * side
			put(p.x + x, p.y + y, CREAM if f == half - 1 else (HI if f > 0 else (BASE if f > -half + 1 else SHADE)))
		put(p.x + half + 1, p.y + y, SEAM if side < 0 else SEAM + 1)
		put(p.x - half - 1, p.y + y, DARK)
		for s in 4:
			shift(p.x + half + 2 + s, p.y + y + 2, -4)
	rect(p.x - 1, p.y - 12, 3, 1, HI)
	rect(p.x - 1, p.y + 12, 4, 1, SEAM)
	for k in 8:
		put(p.x + side * 3 + rng.randi_range(-1, 1), p.y - 5 + k, CHALK)


## An undercling: a lip you pull up on from below, chalked in its dark side.
func _undercling(p: Vector2i) -> void:
	_block(p + Vector2i(-10, -8), 21, 3, 7)
	for x in range(-7, 8):
		put(p.x + x, p.y + 3, SEAM)
		if P.noise(p.x + x, p.y, 9) > 0.3:
			put(p.x + x, p.y + 1, CHALK if x % 3 else CHALK_D)


func _chalk_top(o: Vector2i, wide: int) -> void:
	for x in wide:
		if P.noise(o.x + x, o.y, 9) > 0.22:
			put(o.x + x, o.y + 2, CHALK)
		if P.noise(o.x + x, o.y, 10) > 0.5:
			put(o.x + x, o.y + 1, CHALK)
		if P.noise(o.x + x, o.y, 11) > 0.8:
			put(o.x + x, o.y + 3 + int(P.noise(x, o.y, 2) * 4.0), CHALK_D)


func _chalk_dabs(p: Vector2i, rx: int, ry: int) -> void:
	for i in 12:
		var q := p + Vector2i(rng.randi_range(-rx, rx), rng.randi_range(-ry, ry))
		rect(q.x, q.y, rng.randi_range(1, 4), rng.randi_range(1, 2), CHALK if i % 3 else CHALK_D)


## A step kicked in the snow, or hacked in the ice.
func _kicked_step(p: Vector2i) -> void:
	for x in range(-9, 10):
		var half := 5 - absi(x) / 3
		for y in range(-half, half):
			put(p.x + x, p.y + y, DARK if y < -half + 2 else (SHADE if y < half - 3 else DIM + 2))
		put(p.x + x, p.y + half, CREAM)
		put(p.x + x, p.y + half + 1, HI)


# ---------------------------------------------------------------- colour

## The colour of every tone number.
func _palette(c: Dictionary, pal: Dictionary, wet: float) -> PackedInt32Array:
	var cols: Array[Color] = []
	cols.resize(COLORS)
	cols.fill(Color(0, 0, 0, 0))
	var ramp: PackedColorArray = c.ramp
	var peach := ClimbRock._light(Color("f0b98a"), c.tint, 1.0)
	for i in STEPS:
		var stone := ramp[i]
		cols[1 + i] = stone
		# the stain is strongest in the middle tones; shadows stay cool
		var k := 0.34 * sin(clampf(i / float(STEPS - 1), 0.0, 1.0) * PI * 0.92)
		var v := stone.get_luminance() * 1.42
		cols[WARM + 1 + i] = stone.lerp(Color(peach.r * v, peach.g * v, peach.b * v).clamp(), k)
	cols[LICHEN_O] = c.lichen_o
	cols[LICHEN_Y] = c.lichen_y
	cols[LICHEN_G] = c.lichen_g
	cols[MOSS_D] = ClimbRock._light(Color("2f5d3a"), c.tint, c.lum)
	cols[MOSS] = ClimbRock._light(Color("4d8742"), c.tint, c.lum)
	cols[MOSS_L] = ClimbRock._light(Color("86b04e"), c.tint, c.lum)
	cols[CHALK] = ClimbRock._light(Color("fdfbf4"), c.tint, minf(float(c.lum) + 0.1, 1.05))
	cols[CHALK_D] = (cols[CHALK] as Color).lerp(ramp[LIT - 1], 0.45)
	cols[BOLT] = ClimbRock._light(Color("c9ced2"), c.tint, c.lum)
	cols[BOLT_D] = ClimbRock._light(Color("6d6f7c"), c.tint, c.lum)
	cols[SAND] = ClimbRock._light(Color("d8c49a"), c.tint, c.lum)
	var out := PackedInt32Array()
	for i in COLORS:
		var col := cols[i]
		if wet > 0.0 and i > 0 and i < EXTRA:
			var soaked := Color(col.r * 0.7, col.g * 0.74, col.b * 0.84, 1.0)
			col = col.lerp(soaked, wet)
		out.append(col.r8 | col.g8 << 8 | col.b8 << 16 | (255 << 24 if col.a > 0.0 else 0))
	return out


func _image(c: Dictionary, pal: Dictionary, wet: float) -> Image:
	var lut := _palette(c, pal, wet)
	var rows := ceili(h / float(BANDS))
	var parts: Array = []
	parts.resize(BANDS)
	var src := px
	var ww := w
	var task := WorkerThreadPool.add_group_task(func(band: int) -> void:
		var i0 := mini(band * rows, h) * ww
		var i1 := mini((band + 1) * rows, h) * ww
		var out := PackedInt32Array()
		out.resize(i1 - i0)
		for i in range(i0, i1):
			out[i - i0] = lut[src[i]]
		parts[band] = out, BANDS)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var all := PackedInt32Array()
	for part: PackedInt32Array in parts:
		all.append_array(part)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, all.to_byte_array())
