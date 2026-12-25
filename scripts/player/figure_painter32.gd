class_name FigurePainter32
extends RefCounted
## Paints a person's walking sheet at the game's own 32px grain, one art pixel
## to one sheet pixel, from a look (the keys in tools/npcgen/looks.gd), with the
## columns FigurePainter lists:
##
##   var sheet := CharacterSheet.with_breath(FigurePainter.paint(look))
##
## The figures are modelled, posed and lit in Blender (tools/blender/people/)
## and come in layers (KIT): every top in every pose, trousers and skirts the
## same, and what rides along without bending, in four facings (the face, each
## head of hair, hat and beard, packs, an apron). A layer holds what each
## pixel is, its tone and how near it is, so the layers of a look are laid
## together pixel by pixel (PersonBake), take the look's colors from the
## people palette (PersonPass.RAMPS), and a line goes round them in the ink of
## their own colors.
##
## What the hands hold and pins on a chest are a few pixels each and are
## painted here, on the joints the figures were posed by ([method _arms];
## tools/blender/people/body.py has the same tables, so change both).

const FW := 32
const FH := 48
const LAST := FW - 1
enum Facing { DOWN, UP, LEFT, RIGHT }

const KIT := "res://assets/sprites/player_kit/figure/"
## PersonPass.RAMPS starts with five skin ramps of six tones.
const SKIN_TONES := 30
const WHITE := Color("fffaf0")
const STEEL := "8c8a96"
const WOOD := "7e5030"
const ROPE := "d8b85a"
const BOX := "a4703e"
const LEATHER := "5a3622"

## The tops' columns for a walk with something in one hand come after the
## sheet's own (body.py HOLDS): walk 0-2, then the passing frames.
const HOLD_COLUMN := 28
## How near things painted by hand are, in the layers' numbers (128 is the
## middle of the body, 6 to a pixel): a pin on the chest, a box hugged to it
## (the hands come round it), something on the back.
const ON_CHEST := 160
const HUGGED := 164
const AT_SIDE := 136
const ANYWHERE := 1000
## Near steps some layers are brought forward, as they were baked over a plain
## shirt and a bare head.
const LIFT := {"hat": 6, "hair_long": 8, "hair_braid": 14, "beard": 6, "glasses": 12, "straps": 4, "apron": 5, "rope": 8, "bandana": 7, "binoculars": 9,
	"vest": 3}
## The last row of a top's trunk, standing, and what's cut off below it.
const HEM := 32
## The upper body comes down at least this far to sit.
const LAP := 4
const TRUNK := [PersonBake.Part.TOP, PersonBake.Part.TOP2, PersonBake.Part.BELT, PersonBake.Part.BUTTON, PersonBake.Part.SPOT,
	PersonBake.Part.APRON]

static var _near: Dictionary = {}
## The frame being painted: a palette index for each pixel, or -1, and how
## near it is (0: nothing there).
var _idx := PackedInt32Array()
var _depth := PackedInt32Array()
## What's painted by hand goes only over pixels no nearer than this.
var _over := ANYWHERE
## The shape being drawn: 1 where it covers.
var _mask := PackedByteArray()
var _min := Vector2i.ZERO
var _max := Vector2i.ZERO
## Moves everything drawn: the body's bob and lean.
var _at := Vector2i.ZERO
var _mirror := false

var _look: Dictionary
var _facing := 0
var _side := false
var _back := false
var _pose := "walk"
var _step := 0
var _skin := 0
## Part and tone (PersonBake) -> palette index.
var _tones := PackedInt32Array()
var _top_layer := PackedInt32Array()
var _legs_layer := PackedInt32Array()
## What rides on the body, put together: [eyes open, shut, talking], and the
## same without the rope.
var _riders: Array[PackedInt32Array] = []


## [param look]'s sheet: 32x48 frames, a column for each of
## FigurePainter.COLUMNS then FigurePainter.ACTED.
static func paint(look: Dictionary) -> Image:
	var all: Array = FigurePainter.COLUMNS + FigurePainter.ACTED
	var me := new()
	me._read(look)
	return me._sheet(all.size(), func(column: int, facing: int) -> void: me._frame(column, facing, all[column][0], all[column][1]))


## A sheet of poses that aren't the walking sheet's and have layers of their
## own (RaftCrew, SwimSheet): [param kit] is the folder of their tops and legs,
## named as KIT's are, and each of [param poses] is [the top's column, the
## legs' column, how far the upper body is from standing, the same side on].
## [param vest] is a layer in the kit that goes over any top.
static func paint_posed(look: Dictionary, kit: String, poses: Array, vest := "") -> Image:
	var me := new()
	me._read(look, kit)
	var over := PersonBake.pixels(kit + vest + ".png") if vest != "" else PackedInt32Array()
	return me._sheet(poses.size(), func(column: int, facing: int) -> void: me._posed(poses[column], facing, over))


## [param draw] paints a frame, given its column and facing.
func _sheet(columns: int, draw: Callable) -> Image:
	var w := FW * columns
	var h := FH * 4
	# each palette color as one RGBA8 pixel
	var pixels := PackedInt32Array()
	for c: Color in PersonPass.colors():
		pixels.append(c.to_abgr32())
	var out := PackedInt32Array()
	out.resize(w * h)
	for column in columns:
		for facing in 4:
			draw.call(column, facing)
			_ink_edges()
			for y in FH:
				var at := (facing * FH + y) * w + column * FW
				for x in FW:
					var i := _idx[y * FW + x]
					if i >= 0:
						out[at + x] = pixels[i]
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, out.to_byte_array())


## The one-pixel outline: each empty pixel touching the figure (below and
## right first) takes the ink of the ramp it touches.
func _ink_edges() -> void:
	var starts := PersonPass._start
	var figure := _idx.duplicate()
	for i in figure.size():
		if figure[i] >= 0:
			continue
		var x := i % FW
		if i < FW * (FH - 1) and figure[i + FW] >= 0:
			_idx[i] = starts[figure[i + FW]]
		elif x < LAST and figure[i + 1] >= 0:
			_idx[i] = starts[figure[i + 1]]
		elif i >= FW and figure[i - FW] >= 0:
			_idx[i] = starts[figure[i - FW]]
		elif x > 0 and figure[i - 1] >= 0:
			_idx[i] = starts[figure[i - 1]]


## Fetches the layers this look needs, tops and legs from [param kit], and
## works out its colors.
func _read(look: Dictionary, kit := KIT) -> void:
	_look = look
	_skin = skin_tone(look)
	_tones = PackedInt32Array()
	for part: Array in PersonBake.palette(look, true):
		for t in PersonBake.TONES:
			_tones.append(_tone(part[0], roundi((t - PersonBake.BASE + 1.9 + int(part[1])) / 2.0)))
	_top_layer = PersonBake.pixels(kit + "top_" + str(look.get("top_style", "shirt")) + ".png")
	var legs: String = {"skirt": "skirt", "dress": "skirt", "coat_long": "coat"}.get(look.get("bottom_style", "pants"), "legs")
	_legs_layer = PersonBake.pixels(kit + legs + ".png")
	_riders.clear()
	for roped: bool in [true, false]:
		for face in 3:
			_riders.append(_rider(face, roped))


## Everything that rides on the body as one picture, in the four facings:
## [param face] 0 eyes open, 1 shut, 2 talking.
func _rider(face: int, roped: bool) -> PackedInt32Array:
	var hat: String = _look.get("hat", "none")
	var parts := [["face", face]]
	var hair: String = _look.get("hair_style", "short")
	if hair != "none":
		parts.append(["hair_" + hair, 0 if hat in PortraitPainter.OPEN_HATS else 1])
	if _look.get("beard", "none") != "none":
		parts.append(["beard_" + PortraitPainter.beard_of(_look), 0])
	if hat not in ["", "none"]:
		parts.append(["hat_" + hat, 0])
	if _look.has("aviators"):
		parts.append(["glasses_aviators", 0])
	elif _look.get("glasses", false):
		parts.append(["glasses_shades" if _look.has("shades") else "glasses_round", 0])
	if _look.has("apron"):
		parts.append(["apron", 0])
	if _look.get("pack", "none") != "none":
		parts.append(["straps", 0])
		parts.append([_look.pack, 0])
	for worn: String in ["bandana", "binoculars"]:
		if _look.has(worn):
			parts.append([worn, 0])
	var items: Array = _look.get("carry", [])
	if roped and "rope" in items:
		parts.append(["rope", 0])
	if "chalk_bag" in items:
		parts.append(["chalk_bag", 0])
	var layers: Array[PackedInt32Array] = []
	var at := PackedInt32Array()
	var strides := PackedInt32Array()
	var lift := PackedInt32Array()
	for part: Array in parts:
		var px := PersonBake.pixels(KIT + part[0] + ".png")
		layers.append(px)
		strides.append(px.size() / (FH * 4))
		at.append(int(part[1]) * FW)
		lift.append(LIFT.get(part[0], LIFT.get(str(part[0]).get_slice("_", 0), 0)))
	return PersonBake.stack(layers, at, strides, FW, FH * 4, lift)


# ----------------------------------------------------------------- colors

static func _col(v: Variant) -> Color:
	return v if v is Color else Color(str(v))


## The palette index a color is painted from: its nearest, kept off the ends
## of its ramp so there is always a tone to light it and one to shade it.
## Near-black hair and cloth go to the black ramp, so they stay black.
static func _base(v: Variant) -> int:
	var c := _col(v)
	if maxf(c.r, maxf(c.g, c.b)) < 0.18 and c.s < 0.6:
		return near(Color("1e1824"))
	var i := PersonPass.index_of(c)
	if i < SKIN_TONES:
		i = near(c, true)
	return PersonPass._start[i] + clampi(PersonPass._step[i], 1, PersonPass._len[i] - 2)


## The same for skin and hair, matched to the color as given: PersonPass's
## livelier match is meant for cloth, and would turn fair skin tan.
static func _natural(v: Variant, skin := false) -> int:
	var c := _col(v)
	if maxf(c.r, maxf(c.g, c.b)) < 0.18 and c.s < 0.6:
		return near(Color("1e1824"))
	var i := near(c, not skin)
	return PersonPass._start[i] + clampi(PersonPass._step[i], 1, PersonPass._len[i] - 2)


static func skin_tone(look: Dictionary) -> int:
	return _natural(look.get("skin", "e0ac7e"), true)


static func hair_tone(v: Variant) -> int:
	var hair := _col(v)
	# auburn keeps the livelier match, or it would settle on brown
	return _base(hair) if hair.h < 0.06 and hair.s > 0.6 and hair.v > 0.4 else _natural(hair)


## The palette index truly nearest [param c] (Lab), kept once found;
## [param cloth] leaves out the skin ramps, so cream trousers and sandy hair
## don't come out pink.
static func near(c: Color, cloth := false) -> int:
	var key := c.to_rgba32() * 2 + int(cloth)
	if _near.has(key):
		return _near[key]
	PersonPass._build()
	var lab := Palette32._lab(c.r8, c.g8, c.b8)
	var best := SKIN_TONES if cloth else 0
	for i in range(best, PersonPass._labs.size()):
		if lab.distance_squared_to(PersonPass._labs[i]) < lab.distance_squared_to(PersonPass._labs[best]):
			best = i
	_near[key] = best
	return best


## The palette index [param k] tones lighter (or darker) than [param i], never
## the ramp's ink, which is kept for the outline and the deepest lines.
static func _tone(i: int, k: int) -> int:
	return PersonPass._start[i] + clampi(PersonPass._step[i] + k, 1, PersonPass._len[i] - 1)


static func _ink(i: int) -> int:
	return PersonPass._start[i]


# ----------------------------------------------------------------- shapes

func _begin() -> void:
	_mask.fill(0)
	_min = Vector2i(FW, FH)
	_max = Vector2i(-1, -1)


func _put(x: int, y: int) -> void:
	x += _at.x
	y += _at.y
	if _mirror:
		x = LAST - x
	if x < 1 or y < 1 or x >= LAST or y >= FH - 1:
		return
	_mask[y * FW + x] = 1
	_min = Vector2i(mini(_min.x, x), mini(_min.y, y))
	_max = Vector2i(maxi(_max.x, x), maxi(_max.y, y))


## Rows of the shape from [param y] down, each [first x, last x].
func _rows(y: int, rows: Array) -> void:
	for r: Array in rows:
		for x in range(r[0], r[1] + 1):
			_put(x, y)
		y += 1


func _box(x: int, y: int, w: int, h: int) -> void:
	for yy in h:
		for xx in w:
			_put(x + xx, y + yy)


## A round-ended limb from [param a] to [param b], [param r] either side.
func _limb(a: Vector2, b: Vector2, r: float) -> void:
	var lo := Vector2i((a.min(b) - Vector2(r, r)).floor())
	var hi := Vector2i((a.max(b) + Vector2(r, r)).ceil())
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var p := Vector2(x, y)
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, a, b)) <= r * r:
				_put(x, y)


## Paints the shape in [param base]'s ramp: lit along its top and left, shaded
## down its right and under it. [param lift] moves every tone (a far limb is
## -1), and [param seam] is how many tones the shape darkens what it lies on.
func _fill(base: int, lift := 0, seam := 2) -> void:
	for y in range(_min.y, _max.y + 1):
		for x in range(_min.x, _max.x + 1):
			var i := y * FW + x
			if _mask[i] == 0 or _depth[i] > _over:
				continue
			var left := 0
			while left < 3 and _mask[i - left - 1]:
				left += 1
			var right := 0
			while right < 3 and _mask[i + right + 1]:
				right += 1
			var wide := left + right >= 5
			var k := lift
			if right == 0 and left >= 1 or wide and right == 1:
				k -= 1
			elif left == 0 and right >= 2 or _mask[i - FW] == 0 and right >= 2:
				k += 1
			if _mask[i + FW] == 0 and left + right >= 2 and k >= lift:
				k -= 1
			_idx[i] = _tone(base, k)
	if seam == 0:
		return
	for y in range(maxi(_min.y - 1, 0), mini(_max.y + 2, FH)):
		for x in range(maxi(_min.x - 1, 0), mini(_max.x + 2, FW)):
			var i := y * FW + x
			if _mask[i] or _idx[i] < 0 or _depth[i] > _over:
				continue
			var under := y > 0 and _mask[i - FW]
			var beside := x > 0 and _mask[i - 1] or x < LAST and _mask[i + 1]
			if under or beside:
				_idx[i] = _tone(_idx[i], -seam)


## One pixel of [param base]'s ramp at [param k] tones, over whatever's there.
func _dot(x: int, y: int, base: int, k := 0) -> void:
	x += _at.x
	y += _at.y
	if _mirror:
		x = LAST - x
	if x >= 1 and y >= 1 and x < LAST and y < FH - 1 and _depth[y * FW + x] <= _over:
		_idx[y * FW + x] = _tone(base, k)


func _line(x: int, y: int, w: int, h: int, base: int, k := 0) -> void:
	for yy in h:
		for xx in w:
			_dot(x + xx, y + yy, base, k)


## Moves the tone of what's already painted there (a fold, a shadow).
func _shade(x: int, y: int, w: int, h: int, k: int) -> void:
	for yy in h:
		for xx in w:
			var px := x + xx + _at.x
			if _mirror:
				px = LAST - px
			var i := (y + yy + _at.y) * FW + px
			if px >= 0 and px < FW and i >= 0 and i < _idx.size() and _idx[i] >= 0:
				_idx[i] = _tone(_idx[i], k)


static func _flip(v: Vector2) -> Vector2:
	return Vector2(LAST - v.x, v.y)


# ------------------------------------------------------------------ frame

## Clears the frame for the next one.
func _start(facing: int, pose: String, step: int) -> void:
	_idx.resize(FW * FH)
	_idx.fill(-1)
	_depth.resize(FW * FH)
	_depth.fill(0)
	_mask.resize(FW * FH)
	_facing = facing
	_side = facing == Facing.LEFT or facing == Facing.RIGHT
	_back = facing == Facing.UP
	_mirror = facing == Facing.RIGHT
	_pose = pose
	_step = step
	_over = ANYWHERE
	_at = Vector2i.ZERO


func _frame(column: int, facing: int, pose: String, step: int) -> void:
	_start(facing, pose, step)
	var body := _body_at()
	var arms := _arms()
	var busy: bool = pose in FigurePainter.BUSY
	var top := column
	if _holds() and pose in ["walk", "blink", "talk", "half"]:
		top = HOLD_COLUMN + (step if pose != "half" else step + 2)
	# the hem hangs over the trousers, but not over a lap
	var lap := pose in ["sit", "sit_blink", "crouch"]
	_lay(_legs_layer, column, facing, Vector2i.ZERO, 0 if lap else -6)
	_lay(_top_layer, top, facing, Vector2i.ZERO, 0, HEM + body.y - (3 if lap else 0))
	var face := 1 if pose in ["blink", "sit_blink"] else (2 if pose == "talk" else 0)
	var roped: bool = not pose in ["haul", "sit", "sit_blink", "coil_a", "coil_b"]
	var lean := Vector2i(-body.x if _mirror else body.x, body.y)
	_lay(_riders[face + (0 if roped else 3)], 0, facing, lean, 0, HEM if lap else FH)
	_at = body
	_pins()
	if not _back and not busy and "parasol" in _look.get("carry", []):
		_over = 0
		_parasol(arms[0][2] if _side else arms[1][2])
	_over = HUGGED if not _side else AT_SIDE
	if _back:
		_over = 100
	if pose == "chop_up":
		_axe_up()
	else:
		_held_front()
	_over = ANYWHERE
	if not busy:
		_carry(arms)


## One of [method paint_posed]'s frames, with [param vest] over the top.
func _posed(pose: Array, facing: int, vest: PackedInt32Array) -> void:
	_start(facing, "walk", 0)
	_at = pose[3] if _side else pose[2]
	var lap := _at.y >= LAP
	_lay(_legs_layer, pose[1], facing, Vector2i.ZERO, 0 if lap else -6)
	_lay(_top_layer, pose[0], facing, Vector2i.ZERO, 0, HEM + _at.y - (3 if lap else 0))
	var lean := Vector2i(-_at.x if _mirror else _at.x, _at.y)
	_lay(_riders[0], 0, facing, lean, 0, HEM if lap else FH)
	if vest.is_empty():
		_pins()
	else:
		_lay(vest, 0, facing, lean, LIFT.vest)


## Lays one frame of a layer over what's there, wherever it is nearer;
## [param lift] brings it forward, and a top's trunk stops at row [param hem].
func _lay(px: PackedInt32Array, column: int, facing: int, by: Vector2i, lift := 0, hem := FH) -> void:
	var stride := px.size() / (FH * 4)
	for y in range(maxi(0, -by.y), mini(FH, FH - by.y)):
		var to := (y + by.y) * FW + by.x
		if y + by.y > 45:
			break
		var from := (facing * FH + y) * stride + column * FW
		for x in range(maxi(0, -by.x), mini(FW, FW - by.x)):
			var v := px[from + x]
			if v >= 0:
				continue
			if y > hem and (v & 0xff) in TRUNK:
				continue
			var z := ((v >> 16) & 0xff) + lift
			if z > _depth[to + x]:
				_depth[to + x] = z
				_idx[to + x] = _tones[(v & 0xff) * PersonBake.TONES + ((v >> 8) & 0xff)]


## Pins and patches on the chest, a belt's buckle, ink on bare arms.
func _pins() -> void:
	_over = ON_CHEST
	var front := not _back and not _side
	if not _back and (_look.has("harness") or _look.has("belt")) and _look.get("bottom_style", "") != "dress" and not _look.has("apron"):
		_line(15 if not _side else 12, 32, 2 if not _side else 1, 1, _base("dc9e2a" if not _look.has("harness") else STEEL), 1)
	if _look.has("harness") and _pose not in ["sit", "sit_blink", "crouch"]:
		# the leg loops, round the tops of the thighs
		var q := _base(_look.harness)
		if _side:
			_line(13, 35, 6, 1, q, 0)
		else:
			_line(11, 35, 4, 1, q, 0)
			_line(17, 35, 4, 1, q, -1)
	if _look.has("patch") and not _back:
		_line(18 if not _side else 13, 25, 3 if not _side else 2, 3, _base(_look.patch))
		_dot(18 if not _side else 13, 25, _base(_look.patch), 1)
	if _look.has("corsage") and not _back:
		var q := _base(_look.corsage)
		var x := 12 if not _side else 13
		_line(x, 24, 2, 2, q, 1)
		_dot(x + 1, 25, q, -1)
		_dot(x, 26, _base("4e9452"))
		_dot(x + 1, 27, _base("c03c30"))
	if _look.get("badge", false) and front:
		var g := _base(_look.badge if _look.badge is String else "dc9e2a")
		_line(18, 25, 2, 2, g, 0)
		_dot(18, 25, g, 1)
	_over = ANYWHERE
	if _look.has("tattoos"):
		var ink := _base(_look.tattoos)
		var bare := PersonPass._start[_skin]
		for arm: Array in _arms():
			var wrist: Vector2 = (arm[1] as Vector2).lerp(arm[2], 0.7)
			for p: Vector2 in [arm[0] + Vector2(0, 1), arm[1] + Vector2(-1, -1), arm[1] + Vector2(0, 1), wrist + Vector2(0, -1)]:
				var i := _pixel(roundi(p.x), roundi(p.y))
				if i >= 0 and _idx[i] >= 0 and PersonPass._start[_idx[i]] == bare:
					_dot(roundi(p.x), roundi(p.y), ink)


## Where in the frame the body's (x, y) is, or -1 off it.
func _pixel(x: int, y: int) -> int:
	x += _at.x
	y += _at.y
	if _mirror:
		x = LAST - x
	return y * FW + x if x >= 1 and y >= 1 and x < LAST and y < FH - 1 else -1


## Where the upper body goes in this pose: up on a step, down to sit or bend,
## and (side views) toward the way they face to lean.
func _body_at() -> Vector2i:
	var lean := 1 if _side else 0
	match _pose:
		"run":
			return Vector2i(-2 * lean, -1)
		"crouch":
			return Vector2i(-2 * lean, 5)
		"carry":
			return Vector2i(-2 * lean, 2 if _step == 0 else 1)
		"sit", "sit_blink":
			return Vector2i(lean, 8)
		"chop_down":
			return Vector2i(-2 * lean, 4)
		"stir_a", "stir_b":
			return Vector2i(-lean, 2)
		"haul":
			return Vector2i(lean, 0)
	return Vector2i(0, -1 if _step != 0 and _pose != "half" else 0)


# ------------------------------------------------------------------- arms

## Each arm's shoulder, elbow and hand for this pose, before the body's bob.
## Front view: the arm on the left of the frame, then the right. Side view:
## the near arm, then the far one.
func _arms() -> Array:
	return _side_arms() if _side else _front_arms()


func _front_arms() -> Array:
	var s := Vector2(8.6, 24.6)
	var l := [s, Vector2(7.6, 28), Vector2(7.6, 31.6)]
	var r := [_flip(s), _flip(l[1]), _flip(l[2])]
	match _pose:
		"half":
			# between a step and standing: the hands half way there
			var lead := [s, Vector2(7.3, 28), Vector2(8.3, 31)]
			var trail := [s, Vector2(7.2, 27.8), Vector2(7.1, 31.1)]
			l = lead if _step == 1 else trail
			r = _flip_arm(trail if _step == 1 else lead)
		"walk", "blink", "talk":
			# the leading hand comes up and across, the other hangs back
			if _step > 0:
				var lead := [s, Vector2(7, 28), Vector2(9, 30.4)]
				var trail := [s, Vector2(6.8, 27.6), Vector2(6.6, 30.6)]
				l = lead if _step == 1 else trail
				r = _flip_arm(trail if _step == 1 else lead)
		"run":
			var lead := [s, Vector2(6.2, 28), Vector2(10, 26.4)]
			var trail := [s, Vector2(5.6, 27), Vector2(6.6, 30)]
			l = lead if _step == 1 else trail
			r = _flip_arm(trail if _step == 1 else lead)
		"crouch":
			l = [s, Vector2(7.4, 29), Vector2(11, 32.4)]
			r = _flip_arm(l)
		"arms_up":
			l = [s, Vector2(5.4, 18.6), Vector2(4.6, 11.4)]
			r = _flip_arm(l)
		"reach":
			l = [s, Vector2(7.4, 27.6), Vector2(11.6, 27)]
			r = _flip_arm(l)
		"carry":
			l = [s, Vector2(6.6, 28), Vector2(9, 30.6)]
			r = _flip_arm(l)
		"sit", "sit_blink":
			l = [s, Vector2(6.6, 27.4), Vector2(12.6, 27)]
			r = _flip_arm(l)
		"wave_a", "wave_b":
			var hand := Vector2(27.6, 13.4) if _pose == "wave_a" else Vector2(28.6, 14.6)
			r = [_flip(s), Vector2(26, 20.6), hand]
			if _pose == "wave_b":
				r[1] = Vector2(25.4, 20.4)
				r[2] = Vector2(25.4, 12.6)
		"chop_up":
			l = [s, Vector2(6, 17), Vector2(12.4, 5.4)]
			r = [_flip(s), Vector2(25, 17), Vector2(17.4, 4.4)]
		"chop_down":
			l = [s, Vector2(8.4, 28.6), Vector2(14, 32)]
			r = [_flip(s), Vector2(22.6, 28.6), Vector2(17, 33.4)]
		"stir_a", "stir_b":
			l = [s, Vector2(7, 28), Vector2(10.4, 30.6)]
			var at := Vector2(18.6, 28.4) if _pose == "stir_a" else Vector2(13.6, 28)
			r = [_flip(s), Vector2(23.6, 28.6), at]
		"coil_a", "coil_b":
			l = [s, Vector2(7, 28), Vector2(10.6, 26)]
			var at := Vector2(24, 30) if _pose == "coil_a" else Vector2(16, 25.4)
			r = [_flip(s), Vector2(24.4, 27.6), at]
		"haul":
			l = [s, Vector2(6.6, 28), Vector2(8.4, 31.4)]
			r = _flip_arm(l)
	if _holds() and _pose in ["walk", "blink", "talk", "half"]:
		r = [_flip(s), Vector2(23.8, 28.4), Vector2(22.6, 30.6)]
	if _back:
		# from behind, their left arm is on the left
		return [_flip_arm(r), _flip_arm(l)]
	return [l, r]


static func _flip_arm(arm: Array) -> Array:
	return [_flip(arm[0]), _flip(arm[1]), _flip(arm[2])]


## True with something in the hand that they'd carry with a bent arm.
func _holds() -> bool:
	return (_look.get("carry", []) as Array).any(func(item: String) -> bool: return not item in FigurePainter.WORN)


func _side_arms() -> Array:
	var s := Vector2(16.8, 25)
	var fore := [s, Vector2(15, 28.6), Vector2(11.6, 30.6)]
	var aft := [s, Vector2(19, 28), Vector2(20.4, 31)]
	var near := [s, Vector2(17, 28.6), Vector2(16, 32)]
	var far := [s, Vector2(15.6, 28.6), Vector2(14.4, 32)]
	match _pose:
		"half":
			var toward_fore := [s, Vector2(16, 28.6), Vector2(13.8, 31.3)]
			var toward_aft := [s, Vector2(18, 28.3), Vector2(18.2, 31.5)]
			near = toward_fore if _step == 1 else toward_aft
			far = toward_aft if _step == 1 else toward_fore
			if _holds():
				near = [s, Vector2(16.4, 29), Vector2(10.4, 30)]
		"walk", "blink", "talk":
			if _step == 1:
				near = fore
				far = aft
			elif _step == 2:
				near = aft
				far = fore
			if _holds():
				near = [s, Vector2(16.4, 29), Vector2(10.4, 30)]
		"run":
			var up := [s, Vector2(14.6, 29), Vector2(10.6, 26.6)]
			var down := [s, Vector2(21, 27.4), Vector2(21.4, 31)]
			near = down if _step == 1 else up
			far = up if _step == 1 else down
		"crouch":
			near = [s, Vector2(13.6, 29), Vector2(9.6, 33)]
			far = [s, Vector2(12, 28.6), Vector2(8, 32)]
		"arms_up":
			near = [s, Vector2(19.6, 18.6), Vector2(20.6, 11)]
			far = [s, Vector2(17, 18), Vector2(17, 11)]
		"reach":
			near = [s, Vector2(12, 25.6), Vector2(7, 25)]
			far = [s, Vector2(12, 26.6), Vector2(7, 27)]
		"carry":
			near = [s, Vector2(18.6, 28.4), Vector2(23, 29.6)]
			far = near
		"sit", "sit_blink":
			near = [s, Vector2(13.6, 28), Vector2(9, 27)]
			far = [s, Vector2(12, 27), Vector2(8, 27.6)]
		"wave_a", "wave_b":
			near = [s, Vector2(10.4, 24), Vector2(6.4, 17)] if _pose == "wave_a" else [s, Vector2(10.4, 24), Vector2(4.4, 19)]
		"chop_up":
			near = [s, Vector2(19.4, 18), Vector2(20.8, 9.6)]
		"chop_down":
			near = [s, Vector2(12.6, 28), Vector2(7.4, 31)]
			far = [s, Vector2(12, 27), Vector2(6.4, 32)]
		"stir_a", "stir_b":
			near = [s, Vector2(14.4, 29), Vector2(8.6 if _pose == "stir_a" else 11.6, 28.6)]
			far = [s, Vector2(13.6, 29.6), Vector2(12, 31.6)]
		"coil_a", "coil_b":
			near = [s, Vector2(14.4, 28.6), Vector2(9, 25.6)]
			far = [s, Vector2(19, 28.6), Vector2(20.6, 31)] if _pose == "coil_a" else [s, Vector2(12.4, 25), Vector2(9.6, 22.6)]
		"haul":
			near = [s, Vector2(15.6, 29.4), Vector2(11, 31.4)]
			far = near
	return [near, far]


# ------------------------------------------------------------ in the hands

## What the hands work with, drawn under the near arm.
func _held_front() -> void:
	match _pose:
		"haul":
			var b := _base(BOX)
			_begin()
			if _side:
				_box(3, 23, 9, 9)
			elif _back:
				_box(5, 25, 22, 5)
			else:
				_box(8, 25, 16, 9)
			_fill(b)
			if _side:
				_line(3, 27, 9, 1, b, -1)
				_line(6, 23, 2, 4, b, 1)
			elif not _back:
				_line(8, 29, 16, 1, b, -1)
				_line(15, 25, 2, 4, b, 1)
				_line(9, 32, 14, 1, b, -1)
		"chop_down":
			if _back:
				return
			_axe_down()
		"stir_a", "stir_b":
			if _back:
				return
			var w := _base(WOOD)
			var a := _pose == "stir_a"
			if _side:
				var x := 8 if a else 11
				for n in 13:
					_dot(x - (n / 4 if a else n / 6), 27 + n, w, 1 if n < 3 else 0)
			else:
				var x := 19 if a else 13
				for n in 13:
					_dot(x + (n / 5 if a else -(n / 5)), 27 + n, w, 1 if n < 3 else 0)
		"coil_a", "coil_b":
			if _back:
				return
			var r := _base(ROPE)
			var c := Vector2(9, 28.6) if _side else Vector2(11, 29.4)
			for ring in 3:
				var rx := 3.4 - ring * 0.7
				var ry := 5.4 - ring * 0.9
				for n in 28:
					var t := TAU * n / 28.0
					_dot(roundi(c.x + cos(t) * rx), roundi(c.y + sin(t) * ry), r, 1 - ring)
			if _pose == "coil_a" and not _side:
				for n in 8:
					_dot(14 + n, 26 + n / 2, r, 0)


## An open parasol leaning on the shoulder: behind the head from the front
## and side, over it from behind.
func _parasol(hand: Vector2) -> void:
	var w := _base(LEATHER)
	var pink := near(Color("f4a8a8"))
	var c := Vector2(22, 12) if not _back else Vector2(9, 12)
	_begin()
	_limb(hand, c, 0.8)
	_fill(w, 0, 0)
	_begin()
	for y in range(1, 25):
		for x in range(0, FW):
			var d := Vector2(x, y) - c
			var ribs := 1.0 - 0.09 * absf(sin(d.angle() * 4.0))
			if d.length() < 9.6 * ribs:
				_put(x, y)
	_fill(pink)
	for n in 8:
		var a := TAU * (n + 0.5) / 8.0
		for k in range(2, 9):
			_dot(roundi(c.x + cos(a) * k), roundi(c.y + sin(a) * k), pink, -1)
	_line(roundi(c.x), roundi(c.y), 1, 1, w)


func _axe_up() -> void:
	var w := _base(WOOD)
	var hammer: bool = "hammer" in _look.get("carry", [])
	var s := _base("626070" if hammer else STEEL)
	if _side:
		for n in 9:
			_dot(20 + n / 2, 9 - n, w, 1 if n % 2 == 0 else 0)
			_dot(21 + n / 2, 9 - n, w, -1)
		_begin()
		_rows(1, [[23, 27], [23, 27], [23, 27]] if hammer else [[23, 28], [23, 29], [24, 29], [26, 29]])
		_fill(s, 0)
		return
	_line(10, 3, 13, 1, w, 1)
	_line(10, 4, 13, 1, w, -1)
	_begin()
	if hammer:
		_box(22, 1, 4, 6)
		_fill(s)
		return
	_rows(1, [[23, 26], [22, 27], [22, 27], [22, 27], [22, 27], [23, 26]])
	_fill(s)
	_line(27, 2, 1, 4, s, 2)


func _axe_down() -> void:
	var w := _base(WOOD)
	var hammer: bool = "hammer" in _look.get("carry", [])
	var s := _base("626070" if hammer else STEEL)
	if _side:
		for n in 7:
			_dot(8 - n / 2, 31 + n, w, 1)
			_dot(9 - n / 2, 31 + n, w, -1)
		_begin()
		_rows(37, [[3, 6], [3, 6], [3, 6]] if hammer else [[2, 5], [2, 6], [2, 6], [3, 5]])
		_fill(s)
		return
	_line(15, 31, 1, 7, w, 1)
	_line(16, 31, 1, 7, w, -1)
	_begin()
	_rows(37, [[13, 18], [13, 18], [13, 18]] if hammer else [[14, 17], [13, 18], [13, 18], [14, 17]])
	_fill(s)
	if not hammer:
		_line(13, 40, 5, 1, s, 2)


## What the resting hands hold.
func _carry(arms: Array) -> void:
	# their right hand: on the left from the front, and the near hand side on
	var hand: Vector2 = arms[0][2] if _side else (arms[1][2] if not _back else arms[0][2])
	var hx := roundi(hand.x)
	var hy := roundi(hand.y)
	var held := true
	for item: String in _look.get("carry", []):
		match item:
			"stick", "cane":
				var w := _base(WOOD)
				var top := hy - 12 if item == "stick" else hy - 1
				var x := hx + (2 if not _back else -3) if not _side else hx - 2
				_line(x, top, 1, 45 - top - _at.y, w, 1)
				_line(x + 1, top, 1, 45 - top - _at.y, w, -1)
				if item == "cane":
					_line(x - 1, top - 1, 3, 1, w, 1)
				_line(x, top + 3, 2, 1, _base(LEATHER), 0)
			"ski_pole":
				# a thin dark pole with a leather grip, a ring near its point
				var steel := near(Color(STEEL), true)
				var x := hx + (1 if not _back else -2) if not _side else hx - 2
				var top := hy - 4
				_line(x, top, 1, 45 - top - _at.y, steel, -1)
				_line(x, top, 1, 3, _base(LEATHER), 0)
				var ring := 41 - _at.y
				_line(x - 2, ring, 5, 1, _base(LEATHER), 1)
				_dot(x - 2, ring - 1, _base(LEATHER), 0)
				_dot(x + 2, ring - 1, _base(LEATHER), 0)
			"book", "register", "notebook":
				var c := _base({"book": "902428", "register": "5a3622", "notebook": "c4ae78"}[item])
				_begin()
				_box(hx - 3, hy - 5, 6, 7)
				_fill(c)
				_line(hx - 3, hy + 1, 6, 1, _base(WHITE), 0)
				_line(hx - 1, hy - 3, 3, 1, _base("dc9e2a"), 0)
			"map":
				var p := _base("e2d2a0")
				_begin()
				_box(hx - 4, hy - 5, 8, 6)
				_fill(p)
				_shade(hx - 1, hy - 5, 1, 6, -1)
				_dot(hx - 3, hy - 3, _base("347040"))
				_dot(hx - 2, hy - 2, _base("347040"))
				_dot(hx + 1, hy - 3, _base("2e7ea6"))
				_dot(hx + 1, hy - 2, _base("c03c30"))
			"loaf":
				var b := near(Color("c89a5e"))
				_begin()
				_rows(hy - 3, [[hx - 3, hx + 2], [hx - 4, hx + 3], [hx - 4, hx + 3], [hx - 3, hx + 2]])
				_fill(b)
				for n in 3:
					_dot(hx - 3 + n * 2, hy - 2, b, 2)
			"basket":
				var b := _base("a08a58")
				_begin()
				_rows(hy - 1, [[hx - 4, hx + 3], [hx - 4, hx + 3], [hx - 4, hx + 3], [hx - 3, hx + 2], [hx - 3, hx + 2]])
				_fill(b)
				for n in 4:
					_dot(hx - 3 + n * 2, hy + 1, b, -2)
					_dot(hx - 4 + n * 2, hy + 2, b, 1)
				_line(hx - 4, hy, 8, 1, _base(LEATHER))
			"acorn":
				_line(hx - 1, hy - 3, 3, 1, _base("5a3622"))
				_line(hx - 1, hy - 2, 3, 2, _base("a4703e"))
			"parasol":
				if _back:
					_parasol(hand)
			"camera":
				_begin()
				_box(hx - 4, hy - 4, 8, 6)
				_box(hx - 2, hy - 5, 3, 1)
				_fill(_base("3e3c48"))
				_line(hx - 1, hy - 3, 3, 3, _base("5a80bc"), 0)
				_dot(hx - 1, hy - 3, _base("5a80bc"), 2)
				_line(hx - 4, hy - 4, 8, 1, _base(STEEL))
			"rod":
				var w := _base(WOOD)
				for n in 25:
					_dot(mini(hx + (n / 5 if not _back else -n / 5), LAST - 2) if not _side else maxi(hx - n / 4, 2), hy - n, w, 1 if n % 6 else -1)
				_line(hx - 1, hy + 1, 3, 2, _base(STEEL))
			"shovel":
				_line(hx, hy - 10, 1, 45 - 4 - hy + 10 - _at.y, _base(WOOD), 1)
				_line(hx + 1, hy - 10, 1, 45 - 4 - hy + 10 - _at.y, _base(WOOD), -1)
				_begin()
				_rows(39 - _at.y, [[hx - 2, hx + 3], [hx - 2, hx + 3], [hx - 2, hx + 3], [hx - 1, hx + 2], [hx, hx + 1]])
				_fill(_base(STEEL))
			"hammer":
				_line(hx, hy - 9, 1, 11, _base(WOOD), 1)
				_line(hx + 1, hy - 9, 1, 11, _base(WOOD), -1)
				_begin()
				_box(hx - 2, hy - 12, 6, 3)
				_fill(_base(STEEL))
			"drill":
				_line(hx, hy - 10, 1, 13, _base(STEEL), 1)
				_line(hx + 1, hy - 10, 1, 13, _base(STEEL), -1)
				_dot(hx, hy - 11, _base(STEEL), 2)
			"lantern":
				var m := _base("3e3c48")
				_line(hx - 1, hy + 1, 3, 1, m, 1)
				_line(hx - 2, hy + 2, 5, 1, m)
				_begin()
				_box(hx - 1, hy + 3, 3, 4)
				_fill(_base("f6cc50"), 1)
				_line(hx - 2, hy + 7, 5, 1, m)
			"suitcase":
				_begin()
				_box(hx - 5, hy + 2, 10, 8)
				_fill(_base("7e5030"))
				_line(hx - 1, hy + 1, 3, 1, _base(LEATHER))
				_line(hx - 3, hy + 2, 1, 8, _base("c89a5e"))
				_line(hx + 2, hy + 2, 1, 8, _base("c89a5e"), -1)
			"apple":
				_begin()
				_rows(hy - 4, [[hx - 1, hx + 1], [hx - 2, hx + 2], [hx - 2, hx + 2], [hx - 1, hx + 1]])
				_fill(_base("c03c30"))
				_dot(hx, hy - 5, _base("347040"))
				_dot(hx + 1, hy - 5, _base("347040"), 1)
			"palette":
				_begin()
				_rows(hy - 4, [[hx - 3, hx + 2], [hx - 4, hx + 3], [hx - 4, hx + 3], [hx - 3, hx + 2]])
				_fill(_base("a4703e"))
				_dot(hx - 2, hy - 3, _base("c03c30"))
				_dot(hx, hy - 3, _base("f6cc50"))
				_dot(hx + 2, hy - 3, _base("5a80bc"))
				_dot(hx - 3, hy - 2, _base("4e9452"))
			_:
				held = false
				continue
		if held:
			# the fingers round it
			var finger := _base(_look.gloves) if _look.has("gloves") else _skin
			_line(hx - 1, hy, 2, 1, finger, 0)
			_dot(hx, hy + 1, finger, -1)
