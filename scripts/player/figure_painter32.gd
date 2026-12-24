class_name FigurePainter32
extends RefCounted
## Paints a person's walking sheet at the game's own 32px grain, one art pixel
## to one sheet pixel, from a look (the keys in tools/npcgen/looks.gd), with the
## columns FigurePainter lists:
##
##   var sheet := CharacterSheet.with_breath(FigurePainter.paint(look))
##
## How a frame is made: the body is a set of shapes laid back to front (far
## arm, far leg, near leg, trunk, head, hat, near arm). Arms and legs are
## jointed limbs (shoulder, elbow, hand), so a new pose is a few joints in
## [method _arms] and [method _legs]. Each shape is filled from one ramp of
## the people palette (PersonPass.RAMPS), lit on the upper left, shaded on the
## lower right, and darkens what it overlaps by a tone, so an arm reads
## against a shirt of its own color. Side views are drawn facing left; the
## right view mirrors the shapes and lights them the same way.

const FW := 32
const FH := 48
const LAST := FW - 1
## How far the body comes down to sit on a bench (on the ground it's 8).
const BENCH := 4
enum Facing { DOWN, UP, LEFT, RIGHT }

## PersonPass.RAMPS starts with five skin ramps of six tones.
const SKIN_TONES := 30
const BLUSH := Color("e8786c")
const LIP := Color("a04a44")
const MOUTH := Color("5e1420")
const EYE := Color("0e0a12")
const WHITE := Color("fffaf0")
const STEEL := "8c8a96"
const WOOD := "7e5030"
const ROPE := "d8b85a"
const BOX := "a4703e"
const LEATHER := "5a3622"

## Shirts worn with the sleeves rolled to the elbow.
const ROLLED := ["shirt", "plaid", "vest", "suspenders", "stripes"]
## Hats whose brim shades the forehead.
const BRIMMED := ["wide", "campaign", "fedora", "bowler", "top", "cowboy", "bucket", "cap", "painter_cap"]
## Poses that put one hand or both past the head: drawn over it.
const OVERHEAD := ["arms_up", "wave_a", "wave_b", "chop_up"]

## The frame being painted: a palette index for each pixel, or -1.
static var _near: Dictionary = {}
var _idx := PackedInt32Array()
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
var _hair := 0
var _top := 0
var _top2 := 0
var _sleeve := 0
var _bottom := 0
var _shoes := 0


## [param look]'s sheet: 32x48 frames, a column for each of
## FigurePainter.COLUMNS then FigurePainter.ACTED.
static func paint(look: Dictionary) -> Image:
	return new()._sheet(look, FigurePainter.COLUMNS + FigurePainter.ACTED)


## Only [param poses] ([pose, step] each), laid out the same way: for what
## happens off the walking sheet, like sitting in a raft (RaftCrew).
static func paint_poses(look: Dictionary, poses: Array) -> Image:
	return new()._sheet(look, poses)


func _sheet(look: Dictionary, all: Array) -> Image:
	var w := FW * all.size()
	var h := FH * 4
	# each palette color as one RGBA8 pixel
	var pixels := PackedInt32Array()
	for c: Color in PersonPass.colors():
		pixels.append(c.to_abgr32())
	var out := PackedInt32Array()
	out.resize(w * h)
	_read(look)
	for column in all.size():
		for facing in 4:
			_frame(facing, all[column][0], all[column][1])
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


func _read(look: Dictionary) -> void:
	_look = look
	_skin = skin_tone(look)
	_hair = hair_tone(look.get("hair", "4a3020"))
	var top := _col(look.get("top", "6b7d4a"))
	_top = _base(top)
	_top2 = _base(look.get("top2", top.darkened(0.35)))
	_sleeve = _base(look.get("sleeve", top))
	_bottom = _base(look.get("bottom", "3b4660")) if look.get("bottom_style", "pants") != "dress" else _top
	_shoes = _base(look.get("shoes", FigurePainter.SHOE))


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
			if _mask[i] == 0:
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
			if _mask[i] or _idx[i] < 0:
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
	if x >= 1 and y >= 1 and x < LAST and y < FH - 1:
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

func _frame(facing: int, pose: String, step: int) -> void:
	_idx.resize(FW * FH)
	_idx.fill(-1)
	_mask.resize(FW * FH)
	_facing = facing
	_side = facing == Facing.LEFT or facing == Facing.RIGHT
	_back = facing == Facing.UP
	_mirror = facing == Facing.RIGHT
	_pose = pose
	_step = step
	var body := _body_at()
	var arms := _arms()
	var busy: bool = pose in FigurePainter.BUSY

	_at = body
	if not _back:
		if "parasol" in _look.get("carry", []) and not busy:
			_parasol(arms[0][2] if _side else arms[1][2])
		_pack(true)
		_hair_behind()
	if _side or _back:
		_arm(arms[1], -1)
	if _back:
		_arm(arms[0], 0)
		_held_front()
	_at = Vector2i.ZERO
	_legs()
	_at = body
	_trunk()
	if _seated() and not _back:
		_at = Vector2i.ZERO
		_knees()
		_at = body
	if not _back and not _side and pose != "wave_a" and pose != "wave_b":
		_arm(arms[1], 0)
	_worn()
	if _back:
		_pack(false)
	if not pose in OVERHEAD:
		if not _back:
			_held_front()
			_arm(arms[0], 0)
		_head()
		if not busy:
			_carry(arms)
	else:
		if pose in ["wave_a", "wave_b"] and not _side and not _back:
			_arm(arms[0], 0)
		_head()
		if pose == "chop_up":
			_axe_up()
		if pose in ["wave_a", "wave_b"]:
			_arm(arms[0] if _side else arms[1], 0)
		else:
			_arm(arms[0], 0)
			if not _side:
				_arm(arms[1], 0)


## Where the upper body goes in this pose: up on a step, down to sit or bend,
## and (side views) toward the way they face to lean.
func _body_at() -> Vector2i:
	var lean := 1 if _side else 0
	if _seated():
		return Vector2i(lean, BENCH if _on_bench() else 8)
	match _pose:
		"run":
			return Vector2i(-2 * lean, -1)
		"crouch":
			return Vector2i(-2 * lean, 5)
		"carry":
			return Vector2i(-2 * lean, 2 if _step == 0 else 1)
		"chop_down":
			return Vector2i(-2 * lean, 4)
		"stir_a", "stir_b":
			return Vector2i(-lean, 2)
		"haul":
			return Vector2i(lean, 0)
	return Vector2i(0, -1 if _step != 0 and _pose != "half" else 0)


## Down on a seat: sitting on the ground, or up on a bench.
func _seated() -> bool:
	return _pose == "sit" or _pose == "sit_blink" or _on_bench()


## In a look with "bench", every pose is sat on something as high as a chair
## (someone in a raft paddles and waves from the tube they sit on).
func _on_bench() -> bool:
	return _look.get("bench", false)


# ------------------------------------------------------------------- arms

## Each arm's shoulder, elbow and hand for this pose, before the body's bob.
## Front view: the arm on the left of the frame, then the right. Side view:
## the near arm, then the far one. A look can bring its own "arms" for a pose:
## [the front view's pair, facing left's, facing right's], every one drawn as
## if they faced left.
func _arms() -> Array:
	var own: Array = _look.get("arms", {}).get(_pose, [])
	if own.is_empty():
		return _side_arms() if _side else _front_arms()
	if _back:
		return [_flip_arm(own[0][1]), _flip_arm(own[0][0])]
	return own[2 if _mirror else 1] if _side else own[0]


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


## One arm: the sleeve from the shoulder, a rolled cuff at the elbow or a cuff
## at the wrist, and the hand.
func _arm(arm: Array, lift: int) -> void:
	var a: Vector2 = arm[0]
	var e: Vector2 = arm[1]
	var h: Vector2 = arm[2]
	var bare := _natural(_look.get("sleeve", "000000"), true) == _skin and _look.has("sleeve")
	var rolled: bool = _look.get("top_style", "shirt") in ROLLED and not _look.has("sleeve") or bare
	var wrist := e.lerp(h, 0.7)
	if rolled:
		_begin()
		_limb(e, wrist, 1.5)
		_fill(_skin, lift)
	# the hand, a thumb on the side toward the body
	_begin()
	_limb(h, h, 1.5)
	_fill(_base(_look.gloves) if _look.has("gloves") else _skin, lift, 2)
	_begin()
	_limb(a, e, 1.95)
	if not rolled:
		_limb(e, wrist, 1.7)
	_fill(_sleeve, lift)
	if rolled and not bare:
		_dot(roundi(e.x) - 1, roundi(e.y) + 1, _sleeve, lift + 1)
		_dot(roundi(e.x), roundi(e.y) + 1, _sleeve, lift + 1)
	if _look.has("tattoos"):
		var ink := _base(_look.tattoos)
		_dot(roundi(a.x), roundi(a.y) + 1, ink)
		_dot(roundi(e.x) - 1, roundi(e.y) - 1, ink)
		_dot(roundi(e.x), roundi(e.y) + 1, ink)
		_dot(roundi(wrist.x), roundi(wrist.y) - 1, ink)
	if _look.get("top_style", "") == "plaid":
		_dot(roundi(a.x), roundi(a.y) + 1, _top2, lift)
		_dot(roundi(a.x) - 1, roundi(a.y) + 1, _top2, lift)
	elif _look.get("top_style", "") == "stripes":
		_dot(roundi(a.x), roundi(a.y), _top2, lift)
		_dot(roundi(a.x) - 1, roundi(a.y), _top2, lift)
		_dot(roundi(e.x), roundi(e.y) - 1, _top2, lift)
		_dot(roundi(e.x) - 1, roundi(e.y) - 1, _top2, lift)


# ------------------------------------------------------------------- legs

func _legs() -> void:
	if _seated():
		_seat()
	elif _side:
		_side_legs()
	else:
		_front_legs()
	var style: String = _look.get("bottom_style", "pants")
	if style in ["skirt", "dress", "coat_long"] and not _seated():
		_skirt(style)


func _front_legs() -> void:
	var up := [0, 0]
	if _step > 0:
		up[0 if _step == 1 else 1] = 3 if _pose == "run" else (1 if _pose == "half" else 2)
	var drop := _body_at().y if _pose in ["crouch", "chop_down", "carry", "stir_a", "stir_b"] else 0
	var knickers: bool = _look.get("bottom_style", "pants") == "knickers"
	var out := 2 if _pose in ["crouch", "chop_down"] else 0
	for n: int in [1, 0]:
		var lift: int = up[n]
		var mir := n == 1
		var keep := _mirror
		_mirror = mir
		# the boot, toe a little out, with a sole
		_begin()
		_rows(41 - lift, [[11 - out, 14 - out], [10 - out, 14 - out], [9 - out, 14 - out], [9 - out, 14 - out]])
		_fill(_shoes, 0, 0)
		_line(9 - out, 44 - lift, 6, 1, _shoes, -2)
		if knickers:
			_begin()
			_box(11 - out, 38 - lift, 4, 3)
			_fill(_base(_look.get("socks", "8a8a7a")))
			_dot(11 - out, 38 - lift, _base(_look.get("socks", "8a8a7a")), 1)
		_begin()
		var low := (38 if knickers else 40) - lift
		for y in range(33 + drop, low + 1):
			var bow := roundi(out * clampf((y - 33.0 - drop) / 3.0, 0.0, 1.0))
			_rows(y, [[10 - bow, (15 if y < 35 + drop else 14) - bow + (1 if bow else 0)]])
		_fill(_bottom, 0, 1)
		if _look.has("chaps"):
			_begin()
			_box(10, 35 + drop, 4, 6 - lift - drop)
			_fill(_base(_look.chaps), 0, 0)
		_mirror = keep
	# the crotch and the line between the legs
	_line(15, 34 + drop, 2, 1, _bottom, -1)
	if drop == 0:
		_shade(15, 35, 2, 1, -2)


func _side_legs() -> void:
	var hip := Vector2(15.8, 33.4)
	var near := [Vector2(15.4, 37), Vector2(15.8, 40), 0]
	var far := [Vector2(15.8, 37), Vector2(17, 40), 0]
	var fore := [Vector2(13.4, 36.6), Vector2(11.4, 40), 0]
	var aft := [Vector2(17.6, 37), Vector2(20, 39.4), 1]
	match _pose:
		"run":
			fore = [Vector2(11.8, 35.6), Vector2(9.8, 39.4), 0]
			aft = [Vector2(17.4, 38), Vector2(21.6, 37.4), 2]
			# the near leg leads on the first stride, the other way round from
			# a walk's first step (Player._animate counts on it)
			near = fore if _step == 1 else aft
			far = aft if _step == 1 else fore
		"crouch":
			hip = Vector2(17, 38)
			near = [Vector2(10.6, 37), Vector2(11.6, 40), 0]
			far = [Vector2(14, 41), Vector2(19, 41), 1]
		"chop_down", "carry", "stir_a", "stir_b":
			hip.y += _body_at().y - 1
			near = [Vector2(13, 37.6), Vector2(14.4, 40), 0]
			far = [Vector2(15.4, 38), Vector2(18.4, 40), 0]
			if _step > 0:
				near = aft if _step == 1 else fore
				far = fore if _step == 1 else aft
		"half":
			# passing: half a stride apart, the back foot just off the ground
			var back := [Vector2(16.8, 36.8), Vector2(18.2, 39.2), 0]
			var front := [Vector2(14.4, 36.8), Vector2(13.6, 40), 0]
			near = back if _step == 1 else front
			far = front if _step == 1 else back
		_:
			if _step > 0:
				near = aft if _step == 1 else fore
				far = fore if _step == 1 else aft
	_side_leg(hip + Vector2(0.4, 0), far, -1)
	_side_leg(hip, near, 0)


func _side_leg(hip: Vector2, leg: Array, lift: int) -> void:
	var knee: Vector2 = leg[0]
	var ankle: Vector2 = leg[1]
	var knickers: bool = _look.get("bottom_style", "pants") == "knickers"
	var ax := roundi(ankle.x)
	_begin()
	match int(leg[2]):
		0:
			# flat on the ground, the toe ahead
			_rows(41, [[ax - 1, ax + 2], [ax - 2, ax + 2], [ax - 4, ax + 2], [ax - 4, ax + 2]])
		1:
			# pushing off: the heel up, the toe still down
			var ay := roundi(ankle.y)
			_rows(ay, [[ax - 1, ax + 3], [ax - 2, ax + 3], [ax - 2, ax + 2], [ax - 3, ax]])
			_rows(ay + 4, [[ax - 3, ax - 1]])
		2:
			# kicked up behind, the sole to the back
			var ay := roundi(ankle.y)
			_rows(ay - 3, [[ax + 1, ax + 3], [ax, ax + 4], [ax, ax + 4], [ax, ax + 4], [ax, ax + 3], [ax, ax + 3], [ax, ax + 2], [ax, ax + 1]])
	if int(leg[2]) != 2:
		_fill(_shoes, lift, 0)
	var boot := _mask.duplicate()
	var lo := _min
	var hi := _max
	if int(leg[2]) == 0:
		_line(ax - 4, 44, 7, 1, _shoes, -2)
	if knickers:
		_begin()
		_limb(knee, ankle, 1.7)
		_fill(_base(_look.get("socks", "8a8a7a")), lift)
	_begin()
	_limb(hip, knee, 2.5)
	_limb(knee, knee.lerp(ankle, 0.15) if knickers else ankle, 2.1)
	_fill(_bottom, lift, 1 if lift == 0 else 0)
	if int(leg[2]) == 2:
		# the kicked-up boot goes over the end of the trouser leg
		_mask = boot
		_min = lo
		_max = hi
		_fill(_shoes, lift, 0)
	if _look.has("chaps"):
		_begin()
		_limb(knee, ankle, 1.6)
		_fill(_base(_look.chaps), lift, 0)


func _skirt(style: String) -> void:
	var base := _bottom
	var drop := maxi(_body_at().y, 0)
	var sway := 0 if _step == 0 else (-1 if _step == 1 else 1)
	var low := 39 if style == "coat_long" else 41
	var spread := 2.4 if style == "coat_long" else 4.4
	var x0 := 11.0
	var x1 := 20.0
	if _side:
		x0 = 11.6
		x1 = 19.4
		spread *= 0.8
	_begin()
	var first := 32 + drop
	for y in range(first, low + 1):
		var t := float(y - first) / maxf(low - first, 1.0)
		var s := sway * t
		var grow := spread * sqrt(t)
		_rows(y, [[roundi(x0 - grow + s), roundi(x1 + grow + s)]])
	_fill(base, 0, 1)
	# folds falling from the waist, and the hem
	for f: Array in [[13, -1.2], [16, 0.0], [19, 1.4]]:
		for y in range(first + 3, low + 1):
			var t := float(y - first) / maxf(low - first, 1.0)
			if f[0] != 16 or style == "coat_long" or y > first + 5:
				_dot(roundi(f[0] + (f[1] + sway) * t), y, base, -1)
	if style != "coat_long":
		_shade(0, low, FW, 1, 0)


## Sitting: the seat on the ground, behind the body.
func _seat() -> void:
	if _on_bench():
		_at.y = BENCH - 8
	_begin()
	if _side:
		_limb(Vector2(17, 42.4), Vector2(19.4, 42.4), 2.4)
	elif _back:
		_rows(39, [[9, 22], [8, 23], [7, 24], [7, 24], [7, 24], [8, 23]])
	else:
		_rows(40, [[10, 21], [10, 21], [10, 21], [10, 21]])
	_fill(_bottom, -1 if not _back else 0, 0)
	if _back:
		_line(15, 41, 2, 4, _bottom, -1)


## Sitting: the knees drawn up in front of the body, feet flat.
func _knees() -> void:
	var skirt: bool = _look.get("bottom_style", "pants") in ["skirt", "dress", "coat_long"]
	if _on_bench():
		_bench_legs(skirt)
		return
	if _side:
		for lift: int in [-1, 0]:
			var off := 1.4 if lift == 0 else 0.0
			_begin()
			var ax := roundi(8.0 + off)
			_rows(41, [[ax - 1, ax + 2], [ax - 2, ax + 2], [ax - 4, ax + 2], [ax - 4, ax + 2]])
			_fill(_shoes, lift, 0)
			_line(ax - 4, 44, 7, 1, _shoes, -2)
			_begin()
			_limb(Vector2(17.6, 41), Vector2(10 + off, 35.6), 2.5)
			_limb(Vector2(10 + off, 35.6), Vector2(8.6 + off, 40), 2.1)
			if skirt and lift == 0:
				_rows(37, [[8, 18], [8, 19], [8, 20], [8, 21], [8, 21], [9, 21], [10, 21]])
			_fill(_bottom, lift, 1)
		return
	for n: int in [1, 0]:
		var keep := _mirror
		_mirror = n == 1
		_begin()
		_rows(41, [[8, 12], [7, 12], [7, 12], [7, 12]])
		_fill(_shoes, 0, 0)
		_line(7, 44, 6, 1, _shoes, -2)
		_begin()
		_limb(Vector2(10.5, 36), Vector2(10.2, 40), 2.7)
		_fill(_bottom, 0, 2)
		_mirror = keep
	if skirt:
		_begin()
		_rows(34, [[9, 22], [8, 23], [8, 23], [8, 23], [8, 23], [7, 24], [7, 24], [7, 24], [8, 23]])
		_fill(_bottom, 0, 1)
		_line(12, 37, 1, 6, _bottom, -1)
		_line(16, 36, 1, 7, _bottom, -1)
		_line(20, 37, 1, 6, _bottom, -1)


## Sat on a bench: the thighs out level, the shins hanging from the knees.
func _bench_legs(skirt: bool) -> void:
	if _side:
		for lift: int in [-1, 0]:
			var off := 1.6 if lift == 0 else 0.0
			var ax := roundi(8.4 + off)
			_begin()
			_rows(41, [[ax - 1, ax + 2], [ax - 3, ax + 2], [ax - 4, ax + 2], [ax - 4, ax + 2]])
			_fill(_shoes, lift, 0)
			_line(ax - 4, 44, 7, 1, _shoes, -2)
			_begin()
			_limb(Vector2(9.6 + off, 37), Vector2(9.2 + off, 40.4), 2.0)
			_limb(Vector2(18, 36.6), Vector2(9.8 + off, 36.4), 2.4)
			if skirt and lift == 0:
				_rows(36, [[9, 20], [9, 20], [9, 19], [9, 17]])
			_fill(_bottom, lift, 1)
		return
	for n: int in [1, 0]:
		var keep := _mirror
		_mirror = n == 1
		_begin()
		_rows(41, [[8, 12], [7, 12], [7, 12], [7, 12]])
		_fill(_shoes, 0, 0)
		_line(7, 44, 6, 1, _shoes, -2)
		_begin()
		_limb(Vector2(10.8, 36), Vector2(10.4, 40), 2.5)
		_fill(_bottom, 0, 2)
		_mirror = keep
	if skirt:
		_begin()
		_rows(34, [[9, 22], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [9, 22]])
		_fill(_bottom, 0, 1)
		_line(16, 36, 1, 5, _bottom, -1)


# ------------------------------------------------------------------ trunk

func _trunk() -> void:
	var style: String = _look.get("top_style", "shirt")
	# the neck
	_begin()
	_box(14 if not _side else 14, 20, 4 if not _side else 5, 4)
	_fill(_skin, -1, 0)
	_begin()
	if _side:
		_rows(22, [[14, 19], [13, 20], [12, 20], [12, 20], [12, 20], [12, 20], [12, 20], [12, 20], [12, 19], [12, 19], [12, 19]])
	else:
		_rows(22, [[11, 20], [10, 21], [10, 21], [10, 21], [10, 21], [10, 21], [10, 21], [11, 20], [11, 20], [11, 20], [11, 20]])
	_fill(_top, 0, 1)
	if not _back and not _side:
		_line(14, 22, 4, 1, _skin, -1)
		_line(15, 23, 2, 1, _skin, -1)
	_top_details(style)
	if _look.has("bottom_style") and _look.bottom_style == "dress":
		_line(11 if not _side else 12, 32, 10 if not _side else 8, 1, _top, -1)
	else:
		# a belt and buckle only where the look names one; else the shirt's hem
		var belted := _look.has("harness") or _look.has("belt")
		var belt := _base(_look.harness if _look.has("harness") else _look.belt) if belted else _tone(_top, -1)
		_line(11 if not _side else 12, 32, 10 if not _side else 8, 1, belt, -1)
		if belted and not _back:
			_line(15 if not _side else 12, 32, 2 if not _side else 1, 1, _base("dc9e2a" if not _look.has("harness") else STEEL), 1)
	if _look.has("apron") and not _back:
		var a := _base(_look.apron)
		var hang := 13 - _at.y
		_begin()
		if _side:
			_rows(26, [[12, 14], [12, 14], [12, 14], [11, 14], [11, 14], [11, 15], [11, 15]])
			for y in range(33, 26 + hang):
				_rows(y, [[10, 15]])
		else:
			_rows(25, [[13, 18], [12, 19], [12, 19], [12, 19], [12, 19], [11, 20], [11, 20], [11, 20]])
			for y in range(33, 26 + hang):
				_rows(y, [[10, 21]])
		_fill(a, 0, 1)
		if not _side:
			_line(12, 23, 1, 2, a, -1)
			_line(19, 23, 1, 2, a, -1)
			_line(11, 31, 10, 1, a, -1)
			_line(13, 34, 6, 1, a, -1)
	elif _look.has("apron"):
		_line(11, 31, 10, 1, _base(_look.apron), 0)
		_line(14, 32, 1, 4, _base(_look.apron), 0)
		_line(17, 32, 1, 3, _base(_look.apron), -1)
	if _look.has("life_jacket"):
		_life_jacket(_base(_look.life_jacket))


## A life jacket over the shirt: fat foam panels, two black straps buckled
## across them.
func _life_jacket(c: int) -> void:
	var strap := _base("2b2a30")
	var clip := _base(STEEL)
	if _side:
		_begin()
		_rows(21, [[14, 18], [12, 20], [11, 21], [11, 21], [11, 21], [11, 21], [11, 21], [11, 21], [11, 21], [12, 20]])
		_fill(c, 0, 1)
		_line(11, 25, 11, 1, strap)
		_line(11, 28, 11, 1, strap)
	elif _back:
		_begin()
		_rows(21, [[11, 20], [10, 21], [9, 22], [9, 22], [9, 22], [9, 22], [9, 22], [9, 22], [9, 22], [10, 21]])
		_fill(c, 0, 1)
		_line(9, 25, 14, 1, strap)
		_line(9, 28, 14, 1, strap)
		_line(13, 23, 6, 1, _base("e2ded8"), 1)
	else:
		for right: bool in [false, true]:
			_begin()
			_rows(21, [[17, 20], [17, 21], [17, 22], [17, 22], [17, 22], [17, 22], [17, 22], [17, 22], [17, 22], [17, 21]]
					if right else [[11, 14], [10, 14], [9, 14], [9, 14], [9, 14], [9, 14], [9, 14], [9, 14], [9, 14], [10, 14]])
			_fill(c, 0, 1)
		_line(15, 23, 2, 8, c, -2)
		for y: int in [25, 28]:
			_line(9, y, 14, 1, strap)
			_line(15, y, 2, 1, clip, 1)


func _top_details(style: String) -> void:
	var front := not _side and not _back
	var x0 := 12 if _side else 10
	var x1 := 20 if _side else 21
	match style:
		"vneck":
			var white := _base(_look.get("top2", "f4f0e4"))
			# the turtleneck rolled up under the chin, and the V it fills
			if front:
				_line(13, 20, 6, 2, white, 0)
				_line(13, 21, 6, 1, white, -1)
				for row: Array in [[22, 12, 19], [23, 12, 19], [24, 13, 18], [25, 14, 17], [26, 14, 17], [27, 15, 16]]:
					_line(row[1], row[0], row[2] - row[1] + 1, 1, white, 1 if row[0] < 25 else 0)
			elif _side:
				_line(13, 20, 6, 2, white, 0)
				_line(13, 22, 3, 2, white, 1)
				_line(13, 24, 2, 2, white, 0)
			else:
				_line(13, 20, 6, 2, white, -1)
			# ribbed hem
			_line(x0 if _side else 11, 31, x1 - x0 if _side else 10, 1, _top, -1)
		"shirt", "plaid", "stripes", "puffy":
			if style == "plaid":
				for y in range(23, 32):
					for x in range(x0, x1 + 1):
						if not _on(x, y):
							continue
						if y % 4 == 0 and (x + 1) % 4 == 0:
							_dot(x, y, _top2, -1)
						elif y % 4 == 0 or (x + 1) % 4 == 0:
							_dot(x, y, _top2, 0 if x < x1 - 1 else -1)
			elif style == "stripes":
				for y in range(24, 32, 3):
					for x in range(x0, x1 + 1):
						if _on(x, y):
							_dot(x, y, _top2, 0 if x < x1 - 1 else -1)
			elif style == "puffy":
				for y in [25, 28, 31]:
					_shade(x0, y, x1 - x0 + 1, 1, -1)
			if front:
				# a collar, the button line and a chest pocket
				var c := _base(_look.get("collar", _look.get("top", "6b7d4a")))
				_dot(13, 22, c, 1)
				_dot(18, 22, c, 1)
				_dot(13, 23, c, 1)
				_dot(14, 23, c, 1)
				_dot(17, 23, c, 1)
				_dot(18, 23, c, 1)
				_dot(14, 24, c, -1)
				_dot(17, 24, c, -1)
				if style == "shirt":
					_line(16, 24, 1, 8, _top, -1)
					_line(18, 26, 3, 1, _top, -1)
			elif _side:
				_line(13, 22, 3, 1, _base(_look.get("collar", _look.get("top", "6b7d4a"))), 1)
		"vest":
			if front:
				for y in range(22, 32):
					for x in range(10, 22):
						if _on(x, y) and (x <= 13 or x >= 18):
							_dot(x, y, _top2, 1 if x == 10 else (-1 if x >= 20 else 0))
				_line(13, 24, 1, 8, _top2, -1)
				_line(18, 24, 1, 8, _top2, -1)
				_line(11, 28, 2, 1, _top2, -1)
				_line(19, 28, 2, 1, _top2, -2)
			else:
				for y in range(22, 32):
					for x in range(x0 + (2 if _side else 0), x1 + 1):
						if _on(x, y):
							_dot(x, y, _top2, 0 if x < x1 - 1 else -1)
		"suspenders":
			if _side:
				_line(16, 22, 1, 10, _top2)
			else:
				_line(12, 22, 1, 10, _top2)
				_line(19, 22, 1, 10, _top2, -1)
				if _back:
					_line(12, 27, 8, 1, _top2)
		"jacket", "coat":
			if front:
				# open over a shirt, with lapels
				_line(14, 23, 4, 3, _top2, 1)
				_line(15, 26, 2, 6, _top2, 0)
				for n in 3:
					_dot(13 + n / 2, 23 + n, _top, 1)
					_dot(18 - n / 2, 23 + n, _top, 1)
				_line(14, 26, 1, 6, _top, -1)
				_line(17, 26, 1, 6, _top, -1)
				_line(11, 29, 2, 1, _top, -1)
				_line(19, 29, 2, 1, _top, -1)
			elif _side:
				_line(12, 24, 1, 8, _top2)
				_line(13, 23, 2, 1, _top, 1)
		"sweater":
			_line(x0 if _side else 11, 31, x1 - x0 if _side else 10, 1, _top2)
			if front:
				_line(13, 22, 6, 1, _top2)
				_line(12, 25, 8, 1, _top2)
				for x in range(12, 20, 2):
					_dot(x, 26, _top2)
			else:
				for x in range(x0 + 1, x1, 2):
					_dot(x, 25, _top2)
					_dot(x + 1, 26, _top2)
		"shawl":
			_begin()
			if _side:
				_rows(22, [[13, 20], [12, 21], [12, 21], [12, 21], [13, 21], [15, 21], [17, 20]])
			else:
				_rows(22, [[10, 21], [8, 23], [7, 24], [7, 24], [8, 23], [10, 21], [13, 18], [15, 16]])
			_fill(_top2, 0, 2)
		"blouse":
			if front:
				_line(13, 22, 6, 1, _top2, 1)
				_line(13, 23, 2, 1, _top2, 0)
				_line(17, 23, 2, 1, _top2, 0)
				_dot(15, 24, _top2)
				_dot(16, 24, _top2, -1)
				for y in range(26, 31, 2):
					_dot(16, y, _top2, 0)
			elif _side:
				_line(13, 22, 5, 1, _top2, 1)
	if _look.has("bandana") and not _back:
		var b := _base(_look.bandana)
		if _side:
			_line(12, 21, 6, 1, b)
			_line(12, 22, 3, 1, b, -1)
		else:
			_line(12, 21, 8, 1, b, 0)
			_line(13, 22, 6, 1, b, 0)
			_line(14, 23, 4, 1, b, -1)
			_dot(15, 24, b, -1)
	if _look.has("patch") and not _back:
		var q := _base(_look.patch)
		_begin()
		_box(18 if not _side else 13, 25, 3 if not _side else 2, 3)
		_fill(q, 0, 0)
	if _look.has("corsage") and not _back:
		var q := _base(_look.corsage)
		var x := 12 if not _side else 13
		_line(x, 24, 2, 2, q, 1)
		_dot(x + 1, 25, q, -1)
		_dot(x, 26, _base("4e9452"))
		_dot(x + 1, 27, _base("c03c30"))
	if _look.has("harness"):
		var q := _base(_look.harness)
		_line(11 if not _side else 12, 32, 10 if not _side else 8, 1, q, 0)
		# the leg loops, round the tops of the thighs
		if _side:
			_line(13, 35, 6, 1, q, 0)
		else:
			_line(11, 35, 4, 1, q, 0)
			_line(17, 35, 4, 1, q, -1)
	if _look.has("binoculars") and not _back:
		var q := _base(_look.binoculars)
		if _side:
			_line(14, 23, 1, 4, q, 1)
			_line(11, 27, 4, 3, q)
			_dot(11, 27, q, 2)
		else:
			_line(12, 23, 1, 4, q, 1)
			_line(19, 23, 1, 4, q, 1)
			_line(12, 27, 3, 4, q)
			_line(17, 27, 3, 4, q, -1)
			_line(15, 28, 2, 1, q)
			_dot(12, 30, _base("5a80bc"), 1)
			_dot(17, 30, _base("5a80bc"), 1)
	if _look.get("badge", false) and front:
		var g := _base(_look.badge if _look.badge is String else "dc9e2a")
		_line(18, 25, 2, 2, g, 0)
		_dot(18, 25, g, 1)


## True where the figure is painted at (x, y) of the body.
func _on(x: int, y: int) -> bool:
	var px := x + _at.x
	if _mirror:
		px = LAST - px
	var i := (y + _at.y) * FW + px
	return i >= 0 and i < _idx.size() and _idx[i] >= 0


# ------------------------------------------------------------------- head

func _head() -> void:
	var hat: String = _look.get("hat", "none")
	if _back:
		_begin()
		_rows(9, [[9, 22], [9, 22], [9, 22], [9, 22], [9, 22], [9, 22], [9, 22], [9, 22], [9, 22], [10, 21], [11, 20], [13, 18]])
		_box(8, 13, 1, 3)
		_box(23, 13, 1, 3)
		_fill(_skin, 0, 1)
	elif _side:
		_begin()
		_rows(7, [[12, 20], [11, 21], [10, 22], [10, 22], [10, 22], [10, 22], [10, 22], [10, 22], [9, 22], [9, 22], [10, 22], [10, 21], [11, 20], [12, 18]])
		_fill(_skin, 0, 2)
		_side_face()
	else:
		_begin()
		_rows(7, [[11, 20], [10, 21], [9, 22], [9, 22], [9, 22], [9, 22], [9, 22], [9, 22], [9, 22], [9, 22], [9, 22], [10, 21], [11, 20], [13, 18]])
		_box(8, 13, 1, 3)
		_box(23, 13, 1, 3)
		_fill(_skin, 0, 2)
		_dot(8, 14, _skin, -1)
		_dot(23, 14, _skin, -2)
		_front_face()
	_beard()
	_hair_over()
	if hat in BRIMMED and not _back:
		_shade(9, 10, 14, 1, -1)
	_hat(hat)


func _shut() -> bool:
	return _pose == "blink" or _pose == "sit_blink"


## The eyes: two pixels wide and three tall under a brow, with a glint, the
## eye's own color low in the iris; closed, a lash line.
func _eye(x: int, y: int) -> void:
	if _shut():
		_line(x, y + 2, 2, 1, _skin, -3)
		_shade(x, y + 1, 2, 1, -1)
		return
	for n in 6:
		_raw(x + n % 2, y + n / 2, EYE)
	_raw(x, y, WHITE)
	var iris := _col(_look.get("eyes", "5a3622"))
	_raw(x + 1, y + 2, iris if iris.get_luminance() > 0.12 else Color("5a3622"))


## A pixel of the palette's nearest to exactly [param c].
func _raw(x: int, y: int, c: Color) -> void:
	x += _at.x
	y += _at.y
	if _mirror:
		x = LAST - x
	if x >= 1 and y >= 1 and x < LAST and y < FH - 1:
		_idx[y * FW + x] = near(c)


## How much of the blush shows on this skin: less on deeper ones.
static func _flush(skin: Color) -> float:
	return lerpf(0.16, 0.4, clampf(skin.get_luminance() * 1.8, 0.0, 1.0))


func _front_face() -> void:
	var skin := _col(_look.get("skin", "e0ac7e"))
	_eye(12, 13)
	_eye(18, 13)
	# brows, in the hair's own dark
	for x: int in [11, 18]:
		_line(x + (1 if x == 11 else 0), 11, 2, 1, _hair, -1)
	_dot(11, 12, _hair, -1)
	_dot(20, 12, _hair, -1)
	# cheeks, nose, and a small smile
	var blush := skin.lerp(BLUSH, _flush(skin))
	for x: int in [10, 11, 20, 21]:
		_raw(x, 16, blush)
	_dot(15, 15, _skin, 1)
	_dot(16, 15, _skin, -1)
	_line(15, 16, 2, 1, _skin, -1)
	if _pose == "talk":
		_line(14, 18, 4, 1, near(MOUTH))
		_raw(15, 18, Color("f4a8a8"))
		_raw(16, 18, Color("d87a8a"))
		_line(15, 19, 2, 1, _skin, -2)
	else:
		_raw(13, 17, skin.lerp(LIP, 0.5))
		_raw(18, 17, skin.lerp(LIP, 0.5))
		for x in range(14, 18):
			_raw(x, 18, skin.lerp(LIP, 0.85))
	if _look.has("aviators"):
		var d := _base(_look.aviators)
		var wire := near(Color("c8c4b8"), true)
		for x: int in [11, 17]:
			_line(x, 12, 4, 1, wire)
			_line(x, 13, 4, 2, d, 0)
			_line(x + 1, 15, 2, 1, d, -1)
			_dot(x + 1, 13, d, 3)
		_line(15, 13, 2, 1, wire)
		_dot(10, 13, wire)
		_dot(21, 13, wire)
	elif _look.has("shades"):
		var d := _base(_look.shades)
		_line(11, 13, 4, 3, d, -1)
		_line(17, 13, 4, 3, d, -1)
		_line(15, 13, 2, 1, d, -1)
		_dot(12, 13, d, 3)
		_dot(18, 13, d, 3)
	elif _look.get("glasses", false):
		var g := near(Color("626070"))
		for x: int in [11, 17]:
			_line(x, 12, 4, 1, g)
			_dot(x, 14, g)
			_dot(x + 3, 14, g)
			_dot(x, 13, g)
			_dot(x + 3, 13, g)
			_line(x + 1, 16, 2, 1, g)
			_dot(x, 15, g)
			_dot(x + 3, 15, g)
		_line(15, 13, 2, 1, g)


func _side_face() -> void:
	var skin := _col(_look.get("skin", "e0ac7e"))
	_eye(12, 13)
	_line(11, 11, 3, 1, _hair, -1)
	_dot(9, 16, _skin, -1)
	_dot(9, 15, _skin, 1)
	for x: int in [13, 14]:
		_raw(x, 16, skin.lerp(BLUSH, _flush(skin)))
	if _pose == "talk":
		_line(10, 18, 3, 1, near(MOUTH))
		_raw(11, 18, Color("d87a8a"))
	else:
		_raw(10, 18, skin.lerp(LIP, 0.85))
		_raw(11, 18, skin.lerp(LIP, 0.85))
		_raw(12, 17, skin.lerp(LIP, 0.5))
	# the ear
	_line(17, 13, 2, 3, _skin, 0)
	_dot(17, 13, _skin, 1)
	_dot(18, 14, _skin, -2)
	_dot(17, 16, _skin, -1)
	if _look.has("aviators"):
		var d := _base(_look.aviators)
		var wire := near(Color("c8c4b8"), true)
		_line(10, 12, 4, 1, wire)
		_line(10, 13, 4, 2, d, 0)
		_line(10, 15, 2, 1, d, -1)
		_dot(11, 13, d, 3)
		_line(14, 13, 3, 1, wire)
	elif _look.has("shades"):
		var d := _base(_look.shades)
		_line(10, 13, 4, 3, d, -1)
		_line(14, 13, 3, 1, d, -1)
		_dot(11, 13, d, 3)
	elif _look.get("glasses", false):
		var g := near(Color("626070"))
		_line(11, 12, 4, 1, g)
		_line(11, 16, 4, 1, g)
		_line(14, 12, 1, 4, g)
		_line(14, 13, 4, 1, g)


func _beard() -> void:
	var style: String = str(_look.get("beard", "none"))
	if style == "none" or _back:
		return
	var c := _natural(_look.get("beard_color", _look.get("hair", "4a3020")))
	var lip := _col(_look.get("skin", "e0ac7e")).lerp(LIP, 0.85)
	_begin()
	if _side:
		match style:
			"mustache":
				_rows(17, [[9, 13]])
				_dot(13, 18, c, -1)
			"goatee":
				_rows(17, [[9, 12]])
				_rows(19, [[10, 13], [10, 13], [11, 12]])
			"short":
				_rows(15, [[16, 17], [15, 17], [9, 17], [12, 17], [10, 17], [11, 17], [12, 15]])
			_:
				_rows(15, [[16, 17], [15, 17], [9, 17], [12, 17], [9, 17], [9, 17], [9, 16], [9, 15], [9, 14], [9, 13], [10, 12]])
	else:
		match style:
			"mustache":
				_rows(17, [[13, 18], [12, 19]])
			"goatee":
				_rows(17, [[13, 18]])
				_box(13, 18, 1, 1)
				_box(18, 18, 1, 1)
				_rows(19, [[13, 18], [14, 17], [14, 17]])
			"short":
				_rows(15, [[9, 9], [9, 10], [9, 22], [9, 22], [10, 21], [11, 20], [13, 18]])
				_box(22, 15, 1, 2)
				_box(21, 16, 1, 1)
			_:
				_rows(15, [[9, 9], [9, 10], [9, 22], [9, 22], [9, 22], [9, 22], [10, 21], [10, 21], [11, 20], [12, 19], [13, 18], [14, 17], [15, 16]])
				_box(22, 15, 1, 2)
				_box(21, 16, 1, 1)
	_fill(c, 0, 1)
	if style in ["short", "long", "goatee"]:
		# the mouth shows through, the mustache over it
		if _side:
			_raw(10, 18, lip)
			_raw(11, 18, lip)
		else:
			for x in range(14, 18):
				_raw(x, 18, lip if _pose != "talk" else MOUTH)
			_line(13, 17, 6, 1, c, 1)
			_line(15, 17, 2, 1, c, 0)
	if style == "long":
		if _side:
			_line(11, 20, 1, 4, c, -1)
			_line(13, 20, 1, 3, c, -1)
		else:
			_line(13, 20, 1, 4, c, -1)
			_line(16, 20, 1, 5, c, 1)
			_line(18, 20, 1, 4, c, -1)


## Long hair and braids hanging behind the shoulders (front and side views).
func _hair_behind() -> void:
	var style: String = _look.get("hair_style", "short")
	if style != "long":
		return
	_begin()
	if _side:
		_rows(12, [[17, 23], [17, 23], [17, 23], [17, 23], [17, 23], [17, 23], [17, 23], [17, 23], [17, 23], [17, 23], [17, 23], [17, 23], [17, 22], [18, 22], [19, 21]])
	else:
		_rows(10, [[7, 24], [7, 24], [7, 24], [7, 24], [7, 24], [7, 24], [7, 24], [7, 24], [7, 24], [7, 24], [7, 24], [7, 24], [8, 23], [8, 23], [9, 22]])
	_fill(_hair, -1, 0)


func _hair_over() -> void:
	var style: String = _look.get("hair_style", "short")
	var hat: String = _look.get("hat", "none")
	if style == "none":
		return
	if _back:
		_hair_back(style)
		return
	if _side:
		_hair_side(style)
		return
	if style == "bald":
		_begin()
		_rows(10, [[8, 9], [8, 9], [8, 9], [8, 8], [8, 8]])
		_rows(10, [[22, 23], [22, 23], [22, 23], [23, 23], [23, 23]])
		_fill(_hair, 0, 1)
		return
	if style == "balding":
		# a bare crown, thick dark sides down past the ears
		_begin()
		_rows(9, [[9, 11], [8, 10], [8, 9], [8, 9], [8, 9], [8, 8]])
		_rows(9, [[20, 22], [21, 23], [22, 23], [22, 23], [22, 23], [23, 23]])
		_fill(_hair, 0, 1)
		_line(13, 8, 3, 1, _skin, 1)
		return
	if style == "bun" and hat == "none":
		_begin()
		_limb(Vector2(15, 4), Vector2(16, 4), 2.6)
		_fill(_hair)
	_begin()
	_rows(5, [[12, 19], [10, 21], [9, 22], [8, 23], [8, 23]])
	match style:
		"long", "braid", "bun":
			# parted, swept to either side
			_rows(10, [[8, 14], [8, 12], [8, 10], [8, 9], [8, 8], [8, 8]])
			_rows(10, [[16, 23], [18, 23], [20, 23], [22, 23], [23, 23], [23, 23]])
		"wild":
			_rows(10, [[7, 23], [7, 10], [7, 9], [7, 8], [8, 8]])
			_rows(11, [[13, 14], [13, 13]])
			_rows(10, [[7, 24], [20, 24], [21, 24], [23, 24], [23, 23]])
			for p: Array in [[11, 4], [12, 4], [16, 3], [16, 4], [17, 4], [20, 5], [21, 5], [7, 8], [6, 9], [24, 8], [25, 9]]:
				_put(p[0], p[1])
		_:
			_rows(10, [[8, 15], [8, 11], [8, 9], [8, 8]])
			_rows(10, [[17, 23], [20, 23], [22, 23], [23, 23]])
	_fill(_hair, 0, 1)
	# a sheen across the crown, and the locks parting
	_line(11, 7, 4, 1, _hair, 1)
	_line(12, 6, 2, 1, _hair, 1)
	if style in ["long", "braid", "bun"]:
		_line(15, 6, 1, 4, _hair, -1)
	else:
		_dot(12, 9, _hair, -1)
		_dot(13, 8, _hair, -1)
		_dot(18, 9, _hair, -1)
	if style == "long":
		_begin()
		_rows(13, [[7, 8], [7, 8], [7, 8], [7, 8], [7, 9], [7, 9], [7, 9], [7, 9], [7, 9], [7, 9], [7, 9], [8, 9]])
		_fill(_hair, 0, 1)
		_begin()
		_rows(13, [[23, 24], [23, 24], [23, 24], [23, 24], [22, 24], [22, 24], [22, 24], [22, 24], [22, 24], [22, 24], [22, 24], [22, 23]])
		_fill(_hair, 0, 1)
	elif style == "braid":
		_plait(21, 18, 9)


## A plait of [param n] rows down from (x, y), three pixels wide.
func _plait(x: int, y: int, n: int) -> void:
	_begin()
	_box(x, y, 3, n)
	_put(x + 1, y + n + 1)
	_fill(_hair, 0, 2)
	for i in range(0, n, 3):
		_dot(x, y + i, _hair, 1)
		_dot(x + 1, y + i + 1, _hair, -1)
		_dot(x + 2, y + i + 2, _hair, -1)
	_line(x, y + n, 3, 1, _base(_look.get("tie", "c03c30")))


func _hair_side(style: String) -> void:
	var hat: String = _look.get("hat", "none")
	if style == "bald":
		_begin()
		_rows(10, [[19, 22], [19, 22], [19, 22], [19, 22], [19, 22], [19, 22], [20, 21]])
		_fill(_hair, 0, 1)
		return
	if style == "balding":
		_begin()
		_rows(9, [[18, 21], [15, 22], [15, 22], [15, 22], [19, 22], [19, 22], [19, 22], [20, 22], [20, 21]])
		_fill(_hair, 0, 1)
		_line(12, 8, 4, 1, _skin, 1)
		return
	if style == "bun":
		_begin()
		if hat == "none":
			_limb(Vector2(20, 4.6), Vector2(20.6, 4.6), 2.6)
		else:
			_limb(Vector2(23.4, 14.6), Vector2(23.4, 15), 2.2)
		_fill(_hair)
	_begin()
	_rows(5, [[13, 19], [11, 21], [10, 22], [9, 23], [9, 23]])
	if style in ["long", "braid", "bun"]:
		_rows(10, [[11, 23], [14, 23], [16, 23], [19, 23], [19, 23], [19, 23], [19, 23], [19, 22], [20, 22]])
		_put(17, 12)
	else:
		_rows(10, [[10, 23], [10, 12], [15, 23], [19, 23], [19, 23], [19, 22], [20, 22], [20, 21]])
		_rows(11, [[15, 23]])
		_box(16, 13, 1, 2)
	if style == "long":
		_rows(13, [[19, 23], [19, 23], [19, 23], [19, 23], [19, 23], [19, 23], [19, 23], [19, 23], [19, 23], [19, 23], [19, 23], [20, 23], [20, 22]])
	if style == "wild":
		for p: Array in [[13, 4], [17, 3], [17, 4], [18, 4], [21, 5], [24, 8], [24, 11], [24, 14], [9, 10]]:
			_put(p[0], p[1])
	_fill(_hair, 0, 1)
	_line(13, 7, 5, 1, _hair, 1)
	_line(21, 11, 1, 5, _hair, -1)
	if style == "braid":
		_plait(21, 18, 9)


func _hair_back(style: String) -> void:
	if style == "bald":
		_begin()
		_rows(11, [[9, 22], [9, 22], [9, 22], [9, 22], [9, 22], [10, 21], [11, 20]])
		_fill(_hair, 0, 1)
		return
	if style == "balding":
		_begin()
		_rows(9, [[9, 11], [8, 12], [8, 23], [8, 23], [8, 23], [8, 23], [9, 22], [9, 22], [10, 21], [11, 20]])
		_rows(9, [[20, 22], [19, 23]])
		_fill(_hair, 0, 1)
		return
	_begin()
	_rows(5, [[12, 19], [10, 21], [9, 22], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [9, 22], [9, 22], [9, 22], [9, 22], [10, 21], [10, 21], [12, 19]])
	if style == "long":
		_rows(13, [[8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [9, 22], [10, 21], [12, 19]])
	if style == "wild":
		for p: Array in [[11, 4], [16, 3], [16, 4], [17, 4], [21, 5], [7, 8], [7, 12], [24, 9], [24, 13], [8, 15], [23, 16]]:
			_put(p[0], p[1])
	_fill(_hair, 0, 1)
	_line(11, 7, 5, 1, _hair, 1)
	_line(10, 9, 3, 1, _hair, 1)
	# a whorl at the crown and short locks at the nape, not stripes
	for p: Array in [[17, 9], [18, 10], [18, 11], [17, 12], [16, 12]]:
		_dot(p[0], p[1], _hair, -1)
	for p: Array in [[11, 14, 2], [15, 15, 3], [19, 14, 2], [21, 16, 2]]:
		_line(p[0], p[1], 1, p[2], _hair, -1)
		_dot(p[0] - 1, p[1] + p[2], _hair, -1)
	if style == "long":
		for p: Array in [[11, 18, 5], [15, 20, 4], [20, 17, 6]]:
			_line(p[0], p[1], 1, p[2], _hair, -1)
	if style == "bun":
		_begin()
		if _look.get("hat", "none") == "none":
			_limb(Vector2(15, 4), Vector2(16, 4), 2.6)
		else:
			_limb(Vector2(14.6, 16), Vector2(16.4, 16), 2.4)
		_fill(_hair)
	elif style == "braid":
		_plait(14, 18, 10)


# ------------------------------------------------------------------- hats

func _hat(hat: String) -> void:
	if hat == "none":
		return
	var color := _col(_look.get("hat_color", "6b4a2a"))
	var c := _base(color)
	if c == _hair and hat != "wide":
		# a dark cap on dark hair: a tone up, so it reads as a cap
		c = near(Color("4c4454")) if c == near(Color("1e1824")) else _tone(c, 1)
	var band := _base(_look.hat_band) if _look.has("hat_band") else _tone(c, -2)
	match hat:
		"wide":
			_crown([[12, 19], [11, 20], [10, 21], [10, 21], [10, 21], [10, 21]], 2, c, band)
			_brim([[7, 24], [5, 26], [6, 25]], c)
		"fedora":
			_crown([[12, 14], [11, 20], [10, 21], [10, 21], [10, 21]], 3, c, band)
			_line(15, 4, 2, 1, c, -1)
			_brim([[8, 23], [6, 25], [7, 24]], c)
		"cowboy":
			_crown([[11, 13], [10, 21], [10, 21], [10, 21], [10, 21], [10, 21]], 2, c, band)
			_begin()
			_box(18, 2, 3, 1)
			_fill(c)
			_line(14, 3, 4, 2, c, -1)
			_brim([[8, 23], [5, 26], [7, 24]], c)
			_begin()
			_rows(6, [[4, 5], [4, 6], [4, 6]])
			_rows(6, [[26, 27], [25, 27], [25, 27]])
			_fill(c, 0, 0)
		"campaign":
			# the pinched "Montana peak" of the ranger hat, a flat hard brim
			_crown([[14, 17], [13, 18], [12, 19], [11, 20], [11, 20], [11, 20]], 2, c, band)
			_line(14, 3, 1, 3, c, -1)
			_line(17, 3, 1, 3, c, -1)
			_line(15, 3, 1, 2, c, 1)
			_brim([[7, 24], [4, 27], [6, 25]], c)
		"cap", "painter_cap":
			_begin()
			_rows(4, [[12, 19], [10, 21], [9, 22], [9, 22], [9, 22]])
			_fill(c, 0, 1)
			_line(15, 4, 1, 1, c, 1)
			if _side:
				_shade(16, 5, 1, 4, -1)
				_begin()
				_rows(8, [[5, 13], [4, 13]])
				_fill(c, -1, 1)
			elif _back:
				_begin()
				_box(9, 9, 14, 1)
				_fill(c, -1, 1)
				_line(14, 8, 4, 1, _hair, -1)
			else:
				_line(12, 6, 1, 3, c, -1)
				_line(19, 6, 1, 3, c, -2)
				_begin()
				_rows(9, [[9, 22], [10, 21]])
				_fill(c, -1, 1)
				_line(10, 9, 9, 1, c, 0)
		"beanie", "toboggan":
			_begin()
			_rows(3, [[13, 18], [11, 20], [10, 21], [9, 22], [9, 22]])
			_fill(c, 0, 0)
			for x in range(12, 21, 3):
				_line(x, 4, 1, 4, c, -1)
			_begin()
			_rows(8, [[8, 23], [8, 23]])
			_fill(c if hat == "beanie" else band, 0, 1)
			for x in range(10, 23, 2):
				_shade(x, 8, 1, 2, -1)
			if hat == "toboggan":
				_begin()
				_limb(Vector2(15, 2.4), Vector2(16, 2.4), 1.6)
				_fill(band)
		"scarf":
			_begin()
			if _back:
				_rows(4, [[12, 19], [10, 21], [9, 22], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [9, 22], [10, 21], [12, 19]])
			elif _side:
				_rows(4, [[13, 19], [11, 21], [10, 22], [9, 23], [9, 23], [10, 23], [14, 23], [17, 23], [19, 23], [20, 23]])
			else:
				_rows(4, [[12, 19], [10, 21], [9, 22], [8, 23], [8, 23], [8, 23]])
				_box(8, 10, 2, 2)
				_box(22, 10, 2, 2)
			_fill(c, 0, 1)
			_line(12, 6, 4, 1, c, 1)
			_line(17, 8, 3, 1, c, -1)
			if _side or _back:
				_begin()
				var kx := 23 if _side else 15
				_limb(Vector2(kx, 14), Vector2(kx + 1, 14), 1.4)
				_limb(Vector2(kx, 16), Vector2(kx + 1, 18), 1.1)
				_fill(c, -1)
		"headband":
			_begin()
			_box(8 if not _side else 10, 9, 16 if not _side else 14, 2)
			_fill(c, 0, 1)
			if _side:
				_line(23, 11, 2, 2, c, -1)
		"bowler":
			_crown([[13, 18], [11, 20], [10, 21], [10, 21], [10, 21]], 3, c, band)
			_brim([[9, 22], [7, 24], [8, 23]], c)
		"top":
			_crown([[10, 21], [10, 21], [11, 20], [11, 20], [11, 20], [11, 20], [11, 20]], 1, c, band)
			_brim([[9, 22], [7, 24], [8, 23]], c)
		"bucket":
			_crown([[12, 19], [11, 20], [10, 21], [10, 21]], 3, c, band)
			_begin()
			_rows(7, [[9, 22], [8, 23], [7, 24], [6, 25]])
			_fill(c, 0, 1)
			_line(9, 7, 14, 1, band)
		"toque":
			# a chef's hat: a puff over a pleated band
			_begin()
			_rows(1, [[11, 20], [9, 22], [8, 23], [8, 23], [9, 22]])
			_fill(c, 0, 0)
			_begin()
			_rows(6, [[10, 21], [10, 21], [10, 21], [9, 22]])
			_fill(c, 0, 1)
			for x in range(12, 21, 2):
				_line(x, 6, 1, 3, c, -1)
		"bonnet":
			_begin()
			if _back:
				_rows(4, [[12, 19], [10, 21], [9, 22], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [9, 22], [9, 22], [10, 21], [11, 20]])
			elif _side:
				_rows(4, [[13, 19], [11, 21], [9, 22], [8, 23], [8, 23], [8, 23], [15, 23], [16, 23], [16, 23], [16, 23], [16, 23], [16, 22], [16, 22], [16, 21], [15, 19]])
			else:
				_rows(3, [[11, 20], [9, 22], [8, 23], [7, 24], [7, 24], [7, 24], [7, 24]])
				_box(7, 10, 2, 9)
				_box(23, 10, 2, 9)
			_fill(c, 0, 1)
			if not _back:
				# the ribbon tied under the chin
				_line(13, 21, 6 if not _side else 3, 1, band, 1)
				_dot(14, 22, band)
				if not _side:
					_dot(17, 22, band)
		"headphones":
			var dot: String = _look.get("hat_dot", "63b3c6")
			_begin()
			if _side:
				_box(15, 3, 3, 9)
			else:
				_rows(3, [[11, 20], [9, 22]])
				_box(8, 5, 2, 7)
				_box(22, 5, 2, 7)
			_fill(band, 0, 1)
			_begin()
			if _side:
				_rows(11, [[15, 18], [14, 19], [14, 19], [14, 19], [14, 19], [15, 18]])
			else:
				_box(6, 11, 3, 6)
				_box(23, 11, 3, 6)
			_fill(c, 0, 1)
			for x: int in ([16] if _side else [7, 24]):
				_raw(x, 13, _col(dot))
		"trapper":
			_begin()
			_rows(3, [[12, 19], [10, 21], [9, 22], [9, 22], [9, 22]])
			_fill(c, 0, 0)
			_begin()
			if _back:
				_rows(7, [[8, 23], [8, 23], [8, 23], [8, 23], [8, 23], [9, 22]])
			elif _side:
				_rows(7, [[9, 23], [9, 23], [9, 23], [15, 21], [15, 21], [15, 21], [15, 21], [15, 21], [15, 21], [16, 20]])
			else:
				_box(8, 7, 16, 3)
				_box(7, 9, 3, 9)
				_box(22, 9, 3, 9)
			_fill(band, 0, 1)
		"tassel":
			_begin()
			_rows(3, [[14, 18], [11, 20], [10, 21], [9, 22], [9, 22], [9, 22]])
			_fill(c, 0, 1)
			_line(9, 9, 14, 1, band)
			_line(18, 3, 4, 1, c)
			_line(22, 4, 2, 5, band)
			_dot(22, 4, band, 1)
			_dot(23, 8, band, -1)
		"crown":
			_begin()
			_rows(6, [[9, 22], [9, 22], [9, 22]])
			for x: int in [9, 13, 17, 21]:
				_box(x, 4, 2, 2)
				_put(x if x < 16 else x + 1, 3)
			_fill(c, 0, 1)
			for x in range(10, 22, 3):
				_dot(x, 7, c, 2)
			_line(9, 8, 14, 1, band)
		"helmet":
			_begin()
			_rows(3, [[12, 19], [10, 21], [9, 22], [8, 23], [8, 23], [8, 23], [8, 23]])
			_fill(c, 0, 1)
			_line(12, 5, 2, 1, c, 2)
			for x: int in [14, 17]:
				_line(x, 5, 1, 2, c, -2)
			_line(8 if not _side else 9, 9, 15, 1, c, -1)
			if not _back:
				_line(9 if not _side else 16, 10, 1, 8, _base(LEATHER))
				if not _side:
					_line(22, 10, 1, 8, _base(LEATHER))


## A crown of [param rows] from [param y] down, over its band.
func _crown(rows: Array, y: int, c: int, band: int) -> void:
	_begin()
	_rows(y, rows)
	_fill(c, 0, 0)
	var last: Array = rows[-1]
	_begin()
	_rows(y + rows.size() - 1, [last])
	_fill(band, 0, 0)


## A brim, its three rows [top, widest, underside] from row 8 (7 for the
## band above): lit along the top, dark underneath.
func _brim(rows: Array, c: int) -> void:
	_begin()
	_rows(8, [rows[0], rows[1]])
	_fill(c, 0, 1)
	_line(rows[1][0] + 1, 9, rows[1][1] - rows[1][0] - 2, 1, c, 0)
	_line(rows[0][0] + 1, 8, 9, 1, c, 1)
	if not _back:
		_line(rows[2][0] + 2, 10, rows[2][1] - rows[2][0] - 3, 1, c, -2)


# ------------------------------------------------------------ packs, gear

## A pack: behind the body from the front and side, over it from behind.
func _pack(behind: bool) -> void:
	var pack: String = _look.get("pack", "none")
	if pack == "none":
		return
	var c := _base(_look.get("pack_color", "7a5a3a"))
	var big := pack != "pack"
	var y := 23 if not big else 19
	if behind:
		if _side:
			_begin()
			_rows(y, [[20, 24]])
			_box(20, y + 1, 6, (32 if not big else 34) - y - 1)
			_rows(32 if not big else 34, [[20, 24]])
			_fill(c, 0, 0)
			_line(22, 28, 4, 1, c, -2)
			_line(24, 29, 1, 1, _base("dc9e2a"))
			if big:
				_top_of_pack(pack, 20, 6)
		elif big:
			_begin()
			_box(9, 18, 14, 4)
			_fill(c, 0, 0)
			if pack != "haul_bag":
				_top_of_pack(pack, 6, 20)
		return
	_begin()
	_rows(y, [[12, 19], [11, 20]])
	_box(10, y + 2, 12, (31 if not big else 34) - y - 1)
	_fill(c, 0, 1)
	# the flap, its buckled straps and a pocket
	_line(11, y + 4, 10, 1, c, -2)
	for x: int in [13, 18]:
		_line(x, y + 2, 1, 4, _base(LEATHER), 0)
		_dot(x, y + 5, _base("dc9e2a"), 1)
	_line(13, y + 7, 6, 1, c, 1)
	_line(12, y + 7, 1, 3, c, -1)
	_line(19, y + 7, 1, 3, c, -2)
	if big:
		_top_of_pack(pack, 8, 16)


## What rides on a big pack: a sleeping pad rolled across the top of a frame,
## with a tent bag strapped under it on the full backpacking pack, or a haul
## bag's drawn-up neck.
func _top_of_pack(pack: String, x: int, w: int) -> void:
	if pack == "haul_bag":
		_line(x + 1, 18, w - 2, 1, _base(ROPE), 0)
		return
	var steel := _base(STEEL)
	if _side:
		_line(x + w - 1, 19, 1, 16, steel, 0)
	elif _back:
		_line(9, 19, 1, 16, steel, 1)
		_line(22, 19, 1, 16, steel, -1)
	var full := pack == "backpacking"
	_begin()
	_box(x, 16, w, 4)
	_fill(_base("c4ae78" if full else "2e7ea6"))
	if w > 8:
		_line(x + 3, 16, 1, 4, _base(LEATHER))
		_line(x + w - 4, 16, 1, 4, _base(LEATHER))
	if full and not (_facing == Facing.DOWN):
		_begin()
		_box(x if _side else 10, 34, w if _side else 12, 3)
		_fill(_base("1e5a64"))


## Pack straps, a rope across the chest, a chalk bag: worn, whatever the
## hands do.
func _worn() -> void:
	var items: Array = _look.get("carry", [])
	if _look.get("pack", "none") != "none" and not _back:
		var c := _base(_look.get("pack_color", "7a5a3a"))
		if _side:
			_line(17, 22, 2, 2, c, -1)
			_line(18, 24, 1, 6, c, -1)
		else:
			_line(11, 22, 2, 8, c, 0)
			_line(12, 22, 1, 8, c, -1)
			_line(19, 22, 2, 8, c, -1)
			_line(20, 22, 1, 8, c, -2)
			_dot(11, 27, _base("dc9e2a"), 1)
			_dot(19, 27, _base("dc9e2a"), 1)
	if "rope" in items and not _pose in ["haul", "sit", "sit_blink", "coil_a", "coil_b"]:
		var r := _base(ROPE)
		if _side:
			_begin()
			_limb(Vector2(18, 23), Vector2(13, 31), 1.2)
			_fill(r)
			for n in 4:
				_dot(17 - n, 24 + n * 2, r, -2)
		else:
			_begin()
			var a := Vector2(11.5, 23)
			var b := Vector2(20.5, 32)
			_limb(a if not _back else _flip(a), b if not _back else _flip(b), 1.5)
			_fill(r)
			for n in 5:
				var x := 12 + n * 2
				_dot(x if not _back else LAST - x, 23 + n * 2, r, -2)
	if "chalk_bag" in items and (_side or _back):
		_begin()
		_box(19 if _side else 14, 31, 4, 4)
		_fill(_base("3e5a94"))
		_line(19 if _side else 14, 31, 4, 1, _base("e2ded8"), 1)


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
