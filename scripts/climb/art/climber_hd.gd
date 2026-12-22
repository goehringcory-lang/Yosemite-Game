class_name ClimberHD
extends RefCounted
## The people on the climbing screen, painted at the screen's own pixel: one
## pixel here is one pixel of the 960 x 540 view, as it is for everyone in the
## park (FigurePainter32). They're the same people, too: a big head and hat,
## chunky limbs, and flat tones off the people palette's ramps (ClimberStyle),
## each shape lit along its top and left and inked round the outside.
##
## [method paint] is the climber on the wall, from behind; [method belayer] is
## a partner on the ledge, from behind or facing you. ClimbSprites asks for
## both and reports the pictures at half their size, so they land on the
## 480 x 270 menu grid the screen is laid out on.
##
## The pose is the Dictionary ClimbSprites builds (hand and foot targets as
## offsets from the torso on the 480 grid), plus how each limb is on the
## rock (see HoldShape):
##
## - "gr" / "gl": the right and left hand's shape ("jug", "crimp",
##   "hand_jam", ...). A hand with none hangs relaxed.
## - "ftr" / "ftl": the right and left foot's technique ("edge", "smear",
##   "toe_jam", "step").
##
## Hands and shoes are small pixel sprites (HANDS, FEET below), drawn for the
## right side and mirrored for the left, seen from behind as the camera sees
## them: the back of the hand, the heel of the shoe. A jam hides the hand in
## a crack with only the taped back of it showing; a crimp's knuckles tent up;
## a smear shows the sole.

const P := preload("res://scripts/climb/art/climb_paint.gd")
const S := preload("res://scripts/climb/v2/art/climber_style.gd")
const K := 2.0
const SIZE := Vector2i(112, 128)
const ORIGIN := Vector2(56, 76)

const SHOULDER_L := Vector2(-11, -11)
const SHOULDER_R := Vector2(11, -11)
const HIP_L := Vector2(-5, 14)
const HIP_R := Vector2(5, 14)
const UPPER_ARM := 16.0
const FOREARM := 18.0
const THIGH := 17.0
const SHIN := 17.0
## The middle of the head, from the torso.
const HEAD_UP := -26.0

const CHALK := Color("f5eee0")
const CRACK := Color("1c1a22")
const CRACK_LIP := Color("6a6a70")
const GOLD := Color("d8a63b")

## Hand sprites for the right hand, fingers up, back of the hand to the
## camera, the wrist at the bottom middle. Thumbs are on the left (toward the
## body). Letters: s skin, l lit, d shade, k knuckle highlight, o deep shade,
## t tape, T tape shade, c crack, C crack lip, . clear.
const HANDS := {
	"jug": [
		".oooooooo.",
		".kkkkkkkk.",
		".sdsdsdsd.",
		".sssssssso",
		"lssssssssd",
		"lsssssssd.",
		".lsssssd..",
		"..lsssd...",
		"...lsd....",
	],
	"edge": [
		".k.k.k.k..",
		".ssssssss.",
		".sdsdsdsd.",
		".ssssssssd",
		".lsssssssd",
		"llsssssd..",
		".lssssd...",
		"..lsssd...",
		"...lsd....",
	],
	"crimp": [
		"..k.k.k.k.",
		".kskskskd.",
		".sdsdsdsd.",
		"lllsssssd.",
		"ldlssssd..",
		".lssssd...",
		"..lsssd...",
		"...lsd....",
	],
	"pinch": [
		"ll...ssss.",
		"ls...ssssd",
		"ls...sdsdd",
		"ls...ssssd",
		".ls..sssd.",
		".lsssssd..",
		"..lsssd...",
		"...lsd....",
	],
	"sidepull": [
		"...sssk...",
		"..ssssdk..",
		"..lsssdk..",
		"..lsssdk..",
		"..lsssdk..",
		"..lssssd..",
		"...lssd...",
		"...lsd....",
	],
	"undercling": [
		"cccccccccc",
		".s.s.s.s..",
		".ssssssss.",
		".sdsdsdsd.",
		".lssssssd.",
		"..lsssssd.",
		"...lsssd..",
		"...lsd....",
	],
	"palm": [
		".s.s.s.s..",
		".s.s.s.s..",
		".sssssssd.",
		"lsssssssd.",
		"lssssssssd",
		".lsssssd..",
		"..lsssd...",
		"...lsd....",
	],
	"finger_jam": [
		"....cC....",
		"...kcCk...",
		"...scCs...",
		"..lscCsd..",
		"..ttttttd.",
		".lttttttd.",
		"..lssssd..",
		"...lsd....",
	],
	"hand_jam": [
		"..ccccc...",
		".Ccccccc..",
		".CtTtTtc..",
		".Cttttttc.",
		".lltttttd.",
		"..lttttd..",
		"..lsssd...",
		"...lsd....",
	],
	"fist_jam": [
		"cccccccccc",
		"Cc......cc",
		"Cckkkkkkcc",
		"Cctttttdcc",
		"Ccttttttdc",
		".lttttttd.",
		"..lttttd..",
		"...lsd....",
	],
	"open": [
		"..ssss..",
		".lssssd.",
		".lsssssd",
		".lsssssd",
		"..lsssd.",
		"...ssd..",
	],
}

## Shoe sprites for the right foot, heel to the camera, the bottom middle at
## the foot target. R shoe, L shoe lit, D shoe shade, b rubber, B scuffed
## rubber, w logo, c crack, . clear.
const FEET := {
	"edge": [
		"...LRRRR...",
		"..LRRRRRD..",
		".LRRRwRRRD.",
		".LRRRRRRRD.",
		".RRRRRRRRD.",
		".bbbbbbbbb.",
		"..BbbbbbB..",
	],
	"smear": [
		"...LRRRR...",
		"..LRRRRRD..",
		".LRRRwRRRD.",
		".RRRRRRRRD.",
		".bbbbbbbbbb",
		".BBBBBBBBBb",
		"..BBBBBBBb.",
		"...bbbbbb..",
	],
	"toe_jam": [
		"......c......",
		"....LRcRRRR..",
		"..LLRRcRRRRD.",
		".LRRRRcRRRRRD",
		".bbbbbcbbbbbb",
		"......c......",
	],
	"step": [
		"...LRRRR...",
		"..LRRRRRD..",
		".LRRRwRRRRD",
		".RRRRRRRRRD",
		".RRRRRRRRRD",
		"bbbbbbbbbbb",
	],
}


## The climber in [param pose] wearing [param kit].
static func paint(pose: Dictionary, kit: Dictionary, flags: Dictionary) -> Image:
	var im := P.make(SIZE.x, SIZE.y)
	var style := S.current()
	var lean := float(pose.get("lean", 0)) * K
	var torso := ORIGIN + Vector2(lean, 0)
	var snow: bool = flags.get("snow", false)
	var harness_on: bool = int(kit.get("harness", 0)) > 0 or flags.get("always_harness", false)
	var crampons: bool = int(kit.get("crampons", 0)) > 0 and snow
	var shoes := _shoe_colors(style, int(kit.get("climbing_shoes", 0)) > 0, crampons)
	var axe: bool = int(kit.get("ice_axe", 0)) > 0 and snow
	# Legs, behind everything.
	for side in [-1, 1]:
		var hip: Vector2 = torso + (HIP_R if side > 0 else HIP_L)
		var foot: Vector2 = ORIGIN + _at(pose.get("fr" if side > 0 else "fl", Vector2(side * 5, 18))) + Vector2(lean * 0.3, 0)
		var tech: String = pose.get("ftr" if side > 0 else "ftl", "step" if pose.get("gr", "") == "" else "edge")
		if crampons:
			tech = "step"
		_leg(im, style, hip, _limb_out(hip, foot, THIGH, SHIN, float(side)), tech, side > 0, shoes, crampons, harness_on)
	var body := _body_layer(style, kit, flags, harness_on)
	im.blend_rect(body, Rect2i(Vector2i.ZERO, LAYER_SIZE), Vector2i(torso.round()) - LAYER_C)
	for side in [-1, 1]:
		var shoulder: Vector2 = torso + (SHOULDER_R if side > 0 else SHOULDER_L)
		var hand: Vector2 = ORIGIN + _at(pose.get("hr" if side > 0 else "hl", Vector2(side * 6, -12))) + Vector2(lean * 0.4, 0)
		var shape: String = pose.get("gr" if side > 0 else "gl", "")
		if axe and side > 0:
			shape = "tool"
		_arm(im, style, shoulder, _limb_out(shoulder, hand, UPPER_ARM, FOREARM, float(side)), shape, side > 0, pose.get("chalk", false))
	# The head last: the camera is behind you and your hands are on the
	# rock, so a raised arm passes behind the hat.
	var hc := torso + Vector2(lean * 0.25, HEAD_UP + float(pose.get("tilt", 0)) * 0.6)
	im.blend_rect(_head_layer(style, false), Rect2i(Vector2i.ZERO, HEAD_SIZE), Vector2i(hc.round()) - HEAD_C)
	_ink(im, style)
	if flags.has("rim"):
		rim_light(im, int(flags.get("rim_side", 0)), Color(str(flags.rim)), float(flags.get("rim_amount", 0.55)), flags.get("rim_night", false))
	return im


## Light by the hour on the climber: the pixels just inside the outline on
## the side the light comes from ([param side] -1 left, 1 right, 0 straight
## above) take [param col] (a warm rim at golden hour, cool moonlight at
## night), and the far side turns a touch into shade. The outline stays.
static func rim_light(im: Image, side: int, col: Color, amount: float, night := false) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var src := im.get_data()
	var out := src.duplicate()
	# Solid = opaque and not the dark outline.
	var solid := PackedByteArray()
	solid.resize(w * h)
	for i in w * h:
		var o := i * 4
		solid[i] = 1 if src[o + 3] > 127 and (src[o] * 3 + src[o + 1] * 6 + src[o + 2]) > 300 else 0
	var cr := col.r * 255.0
	var cg := col.g * 255.0
	var cb := col.b * 255.0
	for y in h:
		for x in w:
			var i := y * w + x
			if solid[i] == 0:
				continue
			# Two screen pixels in from the edge the light comes from.
			var up := y > 1 and solid[i - w] == 1 and solid[i - 2 * w] == 1
			var toward := side == 0 or (x + 2 * side >= 0 and x + 2 * side < w and solid[i + side] == 1 and solid[i + 2 * side] == 1)
			var o := i * 4
			if night:
				# Moonlight: everything cooler and dimmer, so the figure
				# doesn't glow against the dark rock.
				for ch in 3:
					out[o + ch] = int(src[o + ch] * lerpf(1.0, [0.557, 0.608, 0.784][ch], 0.45))
			if not up or not toward:
				var v := (src[o] * 0.3 + src[o + 1] * 0.59 + src[o + 2] * 0.11) / 255.0
				var k := 0.6 + v
				out[o] = int(lerpf(out[o], minf(cr * k, 255.0), amount))
				out[o + 1] = int(lerpf(out[o + 1], minf(cg * k, 255.0), amount))
				out[o + 2] = int(lerpf(out[o + 2], minf(cb * k, 255.0), amount))
			elif side != 0 and (x - side < 0 or x - side >= w or solid[i - side] == 0):
				out[o] = int(out[o] * 0.8)
				out[o + 1] = int(out[o + 1] * 0.8)
				out[o + 2] = int(out[o + 2] * 0.8)
	im.set_data(w, h, false, Image.FORMAT_RGBA8, out)


static func _at(v: Vector2) -> Vector2:
	return v * K


# ---------------------------------------------------------------- layers

## The torso with its harness and gear, and the head with its hat, painted
## once for each look and kit and stamped on every pose (they don't change
## shape when you move).
const LAYER_SIZE := Vector2i(56, 80)
const LAYER_C := Vector2i(28, 24)
const HEAD_SIZE := Vector2i(44, 48)
const HEAD_C := Vector2i(22, 22)
static var _layers := {}


static func _body_layer(style: ClimberStyle, kit: Dictionary, flags: Dictionary, harness_on: bool) -> Image:
	var key := "b|%d|%s|%s|%s|%s|%s" % [style.version, ClimbSprites._kit_key(kit), harness_on,
		flags.get("portaledge", false), flags.get("aiders", false), flags.get("rope_coil", false)]
	if _layers.has(key):
		return _layers[key]
	if _layers.size() > 64:
		_layers.clear()
	var im := P.make(LAYER_SIZE.x, LAYER_SIZE.y)
	var c := LAYER_C
	_torso(im, style, c, false)
	if harness_on:
		_harness(im, style, c, false)
	else:
		_belt(im, style, c)
	if int(kit.get("rope", 0)) > 0 and flags.get("rope_coil", false):
		for i in 3:
			_tube(im, Vector2(c) + Vector2(-12, -10 + i * 5), Vector2(c) + Vector2(12, -8 + i * 5), 2.0, 2.0, style.rope)
	if flags.get("portaledge", false):
		_portaledge(im, style, c)
	if int(kit.get("chalk_bag", 0)) > 0:
		_chalk_bag(im, style, c)
	_rack(im, style, c, int(kit.get("cam", 0)), int(kit.get("quickdraw", 0)))
	if int(kit.get("belay_device", 0)) > 0 and harness_on:
		_dots(im, c + Vector2i(4, 13), ["lss", "sos", "ssd", ".d."], style.steel)
	if int(kit.get("aiders", 0)) > 0 and flags.get("aiders", false):
		_aiders(im, style, c)
	_layers[key] = im
	return im


static func _head_layer(style: ClimberStyle, front: bool, up := false) -> Image:
	var key := "h|%d|%s|%s" % [style.get_instance_id() if style.version < 0 else style.version, front, up]
	if _layers.has(key):
		return _layers[key]
	var im := P.make(HEAD_SIZE.x, HEAD_SIZE.y)
	_head(im, style, HEAD_C, front, up)
	_layers[key] = im
	return im


# ---------------------------------------------------------------- shapes

## The shape being painted: a mask the size of [member _msize], filled by
## [method _rows], [method _oval] and [method _blob], painted by [method _fill].
static var _mask := PackedByteArray()
static var _msize := Vector2i.ZERO


static func _begin(im: Image) -> void:
	_msize = im.get_size()
	_mask.resize(_msize.x * _msize.y)
	_mask.fill(0)


static func _put(x: int, y: int) -> void:
	if x > 0 and y > 0 and x < _msize.x - 1 and y < _msize.y - 1:
		_mask[y * _msize.x + x] = 1


## Rows of the shape from [param at] down, each [first x, last x] from it.
static func _rows(at: Vector2i, rows: Array) -> void:
	for i in rows.size():
		for x in range(rows[i][0], rows[i][1] + 1):
			_put(at.x + x, at.y + i)


## Rows centred on [param at], each this many pixels either side of it.
static func _halves(at: Vector2i, halves: Array) -> void:
	for i in halves.size():
		for x in range(-int(halves[i]), int(halves[i])):
			_put(at.x + x, at.y + i)


static func _oval(c: Vector2, rx: float, ry: float) -> void:
	for y in range(floori(c.y - ry), ceili(c.y + ry) + 1):
		for x in range(floori(c.x - rx), ceili(c.x + rx) + 1):
			var d := Vector2((x + 0.5 - c.x) / rx, (y + 0.5 - c.y) / ry)
			if d.length_squared() <= 1.0:
				_put(x, y)


## Paints the shape in [param ramp]: lit along its top and left, shaded down
## its right and underneath, over a thin dark seam on whatever it lies on.
static func _fill(im: Image, ramp: PackedColorArray, seam := true) -> void:
	var w := _msize.x
	for y in range(1, _msize.y - 1):
		for x in range(1, w - 1):
			var i := y * w + x
			if _mask[i] == 0:
				if seam and (_mask[i - 1] or _mask[i + 1] or _mask[i - w]) and im.get_pixel(x, y).a > 0.5:
					im.set_pixel(x, y, ramp[S.OUTLINE])
				continue
			var left := 0
			while left < 4 and x - left > 0 and _mask[i - left - 1]:
				left += 1
			var right := 0
			while right < 4 and x + right < w - 1 and _mask[i + right + 1]:
				right += 1
			var slot := S.BASE
			if left + right < 4:
				slot = S.SHADE if right == 0 else (S.LIGHT if left == 0 and right > 1 else S.BASE)
			elif right == 0:
				slot = S.DEEP
			elif right < 3:
				slot = S.SHADE
			elif left == 0:
				slot = S.BASE
			elif left < 4 or _mask[i - w] == 0:
				slot = S.LIGHT
			if _mask[i + w] == 0 and slot != S.DEEP:
				slot = S.SHADE
			im.set_pixel(x, y, ramp[slot])


## A round limb from [param a] to [param b], [param wa] and [param wb] pixels
## across, inked on both sides so it stands off the body behind it.
static func _tube(im: Image, a: Vector2, b: Vector2, wa: float, wb: float, ramp: PackedColorArray) -> void:
	var steps := maxi(int(a.distance_to(b)), 1)
	var along := (b - a).normalized() if a.distance_to(b) > 0.1 else Vector2.DOWN
	var lit := Vector2(-along.y, along.x)
	if lit.dot(Vector2(-1.0, -0.8)) < 0.0:
		lit = -lit
	for pass_i in 4:
		for i in steps + 1:
			var t := float(i) / steps
			var p := a.lerp(b, t)
			var w := roundi(lerpf(wa, wb, t))
			match pass_i:
				0:
					_dot(im, p, w + 2, ramp[S.OUTLINE])
				1:
					_dot(im, p, w, ramp[S.SHADE])
				2:
					_dot(im, p + lit, maxi(w - 2, 1), ramp[S.BASE])
				3:
					if w >= 5:
						_dot(im, p + lit * (w * 0.5 - 1.5), 2 if w >= 7 else 1, ramp[S.LIGHT])


## A filled round dot [param w] pixels across.
static func _dot(im: Image, p: Vector2, w: int, col: Color) -> void:
	if w <= 1:
		P.px(im, roundi(p.x), roundi(p.y), col)
		return
	if w <= 2:
		P.rect(im, roundi(p.x - 0.5), roundi(p.y - 0.5), 2, 2, col)
		return
	# A rounded square from two or three native fills: fast enough to stamp
	# every pixel along a limb.
	var x0 := roundi(p.x - w * 0.5)
	var y0 := roundi(p.y - w * 0.5)
	var cut := 2 if w >= 8 else 1
	P.rect(im, x0 + cut, y0, w - cut * 2, w, col)
	P.rect(im, x0, y0 + cut, w, w - cut * 2, col)
	if cut == 2:
		P.rect(im, x0 + 1, y0 + 1, w - 2, w - 2, col)


## A small sprite in one ramp's tones, its top left at [param at]:
## o ink, D deep, d shade, s base, l light, h highlight.
static func _dots(im: Image, at: Vector2i, rows: Array, ramp: PackedColorArray) -> void:
	const TONE := {"o": 0, "D": 5, "d": 1, "s": 2, "l": 3, "h": 4}
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if TONE.has(row[x]):
				P.px(im, at.x + x, at.y + y, ramp[TONE[row[x]]])


## The dark line round the whole figure: each edge takes the ink of the ramp
## it runs along (FigurePainter32 does the same).
static func _ink(im: Image, style: ClimberStyle) -> void:
	var inks := _inks(style)
	var used := im.get_used_rect().grow(1).intersection(Rect2i(Vector2i.ZERO, im.get_size()))
	var part := im.get_region(used)
	var w := used.size.x
	var h := used.size.y
	var data := part.get_data().to_int32_array()
	var out := data.duplicate()
	for y in h:
		for x in w:
			var i := y * w + x
			if data[i] & 0xff000000:
				continue
			var near := 0
			if x > 0 and data[i - 1] & 0xff000000:
				near = data[i - 1]
			elif x < w - 1 and data[i + 1] & 0xff000000:
				near = data[i + 1]
			elif y > 0 and data[i - w] & 0xff000000:
				near = data[i - w]
			elif y < h - 1 and data[i + w] & 0xff000000:
				near = data[i + w]
			if near:
				var ink: int = inks.get(near, 0)
				if ink == 0:
					ink = ClimbHiRes._int(ClimbHiRes._color(near).darkened(0.68))
					inks[near] = ink
				out[i] = ink
	part.set_data(w, h, false, Image.FORMAT_RGBA8, out.to_byte_array())
	im.blit_rect(part, Rect2i(Vector2i.ZERO, used.size), used.position)


static var _ink_maps := {}


static func _inks(style: ClimberStyle) -> Dictionary:
	var key: int = style.version if style.version >= 0 else style.get_instance_id()
	if not _ink_maps.has(key):
		if _ink_maps.size() > 24:
			_ink_maps.clear()
		var map := {}
		for ramp: PackedColorArray in [style.skin, style.hair, style.hat, style.hat_band, style.shirt, style.shirt2, style.pants,
				style.shoe, style.rubber, style.harness, style.chalk_bag, style.steel, style.tape, style.rope, style.glove, style.boot, style.wood]:
			for col in ramp:
				var c := ClimbHiRes._int(col)
				if not map.has(c):
					map[c] = ClimbHiRes._int(ramp[S.OUTLINE])
		_ink_maps[key] = map
	return _ink_maps[key]


# ---------------------------------------------------------------- body

## The back (or the chest) and the seat of the trousers.
static func _torso(im: Image, style: ClimberStyle, c: Vector2i, front: bool) -> void:
	_begin(im)
	_halves(c + Vector2i(0, 8), [10, 10, 10, 11, 11, 11, 11, 10, 10, 10, 9])
	_fill(im, style.pants)
	P.vline(im, c.x, c.y + 14, 5, style.pants[S.DEEP])
	if style.bottom_style == "skirt":
		_begin(im)
		_halves(c + Vector2i(0, 8), [10, 10, 11, 11, 12, 12, 13, 13, 14, 14, 15, 15, 15, 16, 16])
		_fill(im, style.pants)
		for x: int in [-7, 1, 8]:
			P.line(im, Vector2(c) + Vector2(x * 0.7, 13), Vector2(c) + Vector2(x, 21), style.pants[S.SHADE])
	_begin(im)
	_halves(c + Vector2i(0, -16), [7, 10, 12, 13, 13, 13, 13, 13, 12, 12, 12, 12, 11, 11, 11, 11, 11, 10, 10, 10, 10, 10, 10, 10, 10])
	_fill(im, style.shirt)
	_shirt(im, style, c, front)
	if not style.neckwear.is_empty():
		_begin(im)
		_halves(c + Vector2i(0, -17), [7, 8, 7])
		if front:
			_rows(c + Vector2i(0, -14), [[-5, 4], [-3, 2], [-1, 0]])
		else:
			_rows(c + Vector2i(0, -14), [[-4, 3], [-2, 1], [-1, 0]])
		_fill(im, style.neckwear)


## What makes one top differ from another, over the plain shape.
static func _shirt(im: Image, style: ClimberStyle, c: Vector2i, front: bool) -> void:
	var s := style.shirt
	var t := style.shirt2
	match style.top_style:
		"plaid":
			for y: int in [-11, -4, 3]:
				_on(im, c + Vector2i(-13, y), Vector2i(26, 2), t[S.BASE], 1)
			for x: int in [-9, -2, 5]:
				_on(im, c + Vector2i(x, -16), Vector2i(2, 25), t[S.BASE], 1)
		"stripes":
			for y: int in [-12, -7, -2, 3]:
				_on(im, c + Vector2i(-13, y), Vector2i(26, 2), t[S.BASE], 0)
		"sweater":
			for x in range(-10, 11, 3):
				_on(im, c + Vector2i(x, -5), Vector2i(1, 2), t[S.LIGHT], 0)
				_on(im, c + Vector2i(x + 1, -6), Vector2i(1, 1), t[S.LIGHT], 0)
			_on(im, c + Vector2i(-13, -9), Vector2i(26, 1), t[S.LIGHT], 0)
			_on(im, c + Vector2i(-13, -2), Vector2i(26, 1), t[S.LIGHT], 0)
			for x in range(-10, 10, 2):
				_on(im, c + Vector2i(x, 6), Vector2i(1, 3), s[S.SHADE], 0)
		"vest":
			if front:
				for y in range(-16, 0):
					_on(im, c + Vector2i(-3 + (y + 16) / 6, y), Vector2i(6 - (y + 16) / 3, 1), t[S.LIGHT], 0)
				_on(im, c + Vector2i(-1, 0), Vector2i(1, 8), s[S.DEEP], 0)
			else:
				_on(im, c + Vector2i(-7, -10), Vector2i(14, 18), t[S.BASE], 1)
				_on(im, c + Vector2i(-3, 2), Vector2i(6, 1), t[S.DEEP], 0)
		"jacket":
			_on(im, c + Vector2i(-13, -9), Vector2i(26, 1), s[S.DEEP], 0)
			if front:
				_on(im, c + Vector2i(0, -14), Vector2i(1, 22), s[S.DEEP], 0)
				for y: int in [-5, 0, 5]:
					_on(im, c + Vector2i(2, y), Vector2i(1, 1), t[S.HI], 0)
			else:
				_on(im, c + Vector2i(0, -8), Vector2i(1, 16), s[S.SHADE], 0)
		"suspenders":
			if front:
				_on(im, c + Vector2i(-8, -15), Vector2i(2, 23), t[S.BASE], 0)
				_on(im, c + Vector2i(6, -15), Vector2i(2, 23), t[S.BASE], 0)
			else:
				for y in range(-15, 8):
					var x := maxi(8 - (y + 15) / 2, 0)
					_on(im, c + Vector2i(-x - 1, y), Vector2i(2, 1), t[S.BASE], 0)
					_on(im, c + Vector2i(x - 1, y), Vector2i(2, 1), t[S.BASE], 0)
		_:
			# a plain shirt: the yoke, and a fold or two at the waist
			_on(im, c + Vector2i(-11, -10), Vector2i(20, 1), s[S.SHADE], 0)
			if front:
				_on(im, c + Vector2i(0, -14), Vector2i(1, 22), s[S.SHADE], 0)
				for y: int in [-7, -2, 3]:
					_on(im, c + Vector2i(1, y), Vector2i(1, 1), s[S.HI], 0)
	if style.top_cut == "puffy":
		for y: int in [-12, -7, -2, 3]:
			_on(im, c + Vector2i(-13, y), Vector2i(26, 1), s[S.DEEP], 0)
			_on(im, c + Vector2i(-12, y + 1), Vector2i(18, 1), s[S.LIGHT], 0)
	elif style.top_style != "plaid" and style.top_style != "stripes":
		P.line(im, Vector2(c) + Vector2(-6, 5), Vector2(c) + Vector2(-2, 7), s[S.SHADE])
		P.line(im, Vector2(c) + Vector2(7, 1), Vector2(c) + Vector2(4, 5), s[S.DEEP])


## A box of [param col] on what's already painted; [param shade] 1 keeps the
## shape's shaded right side a step darker.
static func _on(im: Image, at: Vector2i, size: Vector2i, col: Color, shade: int) -> void:
	for y in size.y:
		for x in size.x:
			var p := at + Vector2i(x, y)
			if p.x < 0 or p.y < 0 or p.x >= im.get_width() or p.y >= im.get_height() or im.get_pixelv(p).a < 0.5:
				continue
			im.set_pixelv(p, col.darkened(0.25) if shade == 1 and im.get_pixelv(p + Vector2i(3, 0)).a < 0.5 else col)


static func _belt(im: Image, style: ClimberStyle, c: Vector2i) -> void:
	_begin(im)
	_halves(c + Vector2i(0, 7), [10, 10, 10])
	_fill(im, style.boot)
	P.rect(im, c.x - 2, c.y + 7, 4, 3, GOLD)


## The harness: a padded belt, a buckle, and the elastics down to the leg
## loops (which each leg wears).
static func _harness(im: Image, style: ClimberStyle, c: Vector2i, front: bool) -> void:
	var g := style.harness
	if style.waist_rope:
		# Before harnesses: a few turns of the rope and a knot.
		for i in 3:
			_on(im, c + Vector2i(-11, 6 + i * 2), Vector2i(22, 1), style.rope[S.LIGHT if i == 0 else S.BASE], 1)
			_on(im, c + Vector2i(-11, 7 + i * 2), Vector2i(22, 1), style.rope[S.OUTLINE], 0)
		if front:
			_begin(im)
			_oval(Vector2(c) + Vector2(0, 9), 3.0, 3.0)
			_fill(im, style.rope)
		return
	for x: int in [-6, 6]:
		P.line(im, Vector2(c) + Vector2(x * 0.8, 11), Vector2(c) + Vector2(x, 18), g[S.SHADE], 2)
	_begin(im)
	_halves(c + Vector2i(0, 6), [11, 11, 11, 11, 10])
	_fill(im, g)
	if front:
		# the belay loop, and the rope's knot through it
		P.rect(im, c.x - 1, c.y + 9, 3, 6, style.rope[S.OUTLINE])
		P.rect(im, c.x, c.y + 9, 1, 6, style.rope[S.LIGHT])
	else:
		P.rect(im, c.x - 2, c.y + 6, 4, 5, g[S.DEEP])


static func _chalk_bag(im: Image, style: ClimberStyle, c: Vector2i) -> void:
	_begin(im)
	_halves(c + Vector2i(0, 3), [5, 5, 5, 5, 5, 5, 5, 4, 3])
	_fill(im, style.chalk_bag)
	_begin(im)
	_halves(c + Vector2i(0, 0), [5, 6, 5])
	_fill(im, style.tape)
	_on(im, c + Vector2i(-3, 7), Vector2i(2, 2), style.tape[S.BASE], 0)


## Cams on the left of the harness, their lobes in their size's colour, and
## quickdraws on the right: enough of each to read at a glance.
static func _rack(im: Image, style: ClimberStyle, c: Vector2i, cams: int, draws: int) -> void:
	for i in mini(cams, 4):
		var col: PackedColorArray = _cam_ramp(i)
		var at := c + Vector2i(-19 + i * 4, 12 + (i % 2) * 4)
		P.vline(im, at.x + 2, at.y - 2, 4, style.steel[S.SHADE])
		_dots(im, at + Vector2i(-1, 1), ["ooooooo", "olhslso", "osssdso", "odoooDo", ".o...o."], col)
	for i in mini(draws, 3):
		var ramp := style.chalk_bag if i % 2 == 0 else style.rope
		var at := c + Vector2i(9 + i * 4, 10 + i)
		_dots(im, at, ["ls", "sd"], style.steel)
		_dots(im, at + Vector2i(0, 2), ["ls", "ld", "ls", "sd"], ramp)
		_dots(im, at + Vector2i(0, 6), ["ls", "sd", "sd"], style.steel)


static var _cam_ramps: Array[PackedColorArray] = []


static func _cam_ramp(i: int) -> PackedColorArray:
	if _cam_ramps.is_empty():
		for col: Color in ClimbSprites.CAM_COLORS:
			_cam_ramps.append(S.ramp(col))
	return _cam_ramps[i % _cam_ramps.size()]


static func _aiders(im: Image, style: ClimberStyle, c: Vector2i) -> void:
	for i in 2:
		var x := c.x + 12 + i * 6
		for k in 4:
			var y := c.y + 12 + k * 7
			P.rect(im, x, y, 1, 7, style.chalk_bag[S.LIGHT])
			P.rect(im, x + 4, y, 1, 7, style.chalk_bag[S.SHADE])
			P.rect(im, x, y + 6, 5, 2, style.chalk_bag[S.BASE])


## The rolled portaledge across the shoulders.
static func _portaledge(im: Image, style: ClimberStyle, c: Vector2i) -> void:
	_begin(im)
	_rows(c + Vector2i(0, -14), [[-17, 16], [-18, 17], [-18, 17], [-18, 17], [-18, 17], [-18, 17], [-18, 17], [-17, 16]])
	_fill(im, S.ramp(Color("d9772a")))
	for x: int in [-10, 8]:
		P.rect(im, c.x + x, c.y - 14, 2, 8, style.boot[S.SHADE])
	for x: int in [-18, 16]:
		P.rect(im, c.x + x, c.y - 12, 2, 4, style.steel[S.LIGHT])


# ---------------------------------------------------------------- limbs

static func _shoe_colors(style: ClimberStyle, climbing: bool, boots := false) -> Dictionary:
	var r := style.shoe if climbing and not boots else style.boot
	return {"R": r[S.BASE], "L": r[S.LIGHT], "D": r[S.SHADE], "b": style.rubber[S.SHADE], "B": style.rubber[S.LIGHT],
		"w": r[S.HI], "o": r[S.OUTLINE], "c": CRACK}


static func _leg(im: Image, style: ClimberStyle, hip: Vector2, joints: Array[Vector2], tech: String, right: bool, shoes: Dictionary, crampons: bool, harness_on: bool) -> void:
	var knee := joints[0]
	var foot := joints[1]
	var ankle := foot + Vector2(0, -5)
	match style.bottom_style:
		"knickers":
			# baggy to the knee, then wool socks
			_tube(im, knee, ankle, 6, 5, style.tape)
			_tube(im, hip, knee + (ankle - knee).limit_length(3.0), 10, 9, style.pants)
		"skirt":
			_tube(im, knee, ankle, 7, 5, S.far(style.pants))
			_tube(im, hip, knee, 9, 8, S.far(style.pants))
		_:
			_tube(im, knee, ankle, 8, 6, style.pants)
			_tube(im, hip, knee, 10, 9, style.pants)
			# the turned-up cuff
			P.rect(im, roundi(ankle.x) - 3, roundi(ankle.y) - 2, 7, 2, style.pants[S.LIGHT])
	if harness_on and not style.waist_rope and style.bottom_style != "skirt":
		var mid := hip.lerp(knee, 0.4)
		var across := (knee - hip).normalized().orthogonal() if knee.distance_to(hip) > 1.0 else Vector2.RIGHT
		if across.x < 0.0:
			across = -across
		P.line(im, mid - across * 5.0, mid + across * 5.0, style.harness[S.SHADE], 2)
		P.line(im, mid - across * 5.0 - Vector2(0, 1), mid + across * 1.0 - Vector2(0, 1), style.harness[S.LIGHT], 1)
	var sprite: Array = FEET.get(tech, FEET.edge)
	_stamp(im, sprite, foot + Vector2(0, 3), not right, shoes)
	if crampons:
		for i in 4:
			P.rect(im, roundi(foot.x) - 5 + i * 3, roundi(foot.y) + 3, 1, 3, style.steel[S.LIGHT if i % 2 == 0 else S.SHADE])


static func _arm(im: Image, style: ClimberStyle, shoulder: Vector2, joints: Array[Vector2], shape: String, right: bool, chalk: bool) -> void:
	var elbow := joints[0]
	var hand := joints[1]
	var d := (hand - elbow).normalized() if hand.distance_to(elbow) > 0.1 else Vector2.UP
	# The wrist sits a little short of the hand target: the hand sprite covers
	# the rest, reaching the hold.
	var upright := shape != "" and shape != "tool" and d.y < 0.35
	var wrist := hand + Vector2(0, 3) if upright else hand - d * 2.0
	var gloved := shape == "tool"
	# Sleeves pushed up past the elbow; a sweater or a jacket stays down.
	var covered := gloved or style.top_style in ["sweater", "jacket"]
	if covered:
		_tube(im, elbow, wrist, 8, 6, style.shirt)
	else:
		_tube(im, elbow, wrist, 7, 5, style.skin)
	_tube(im, shoulder, elbow, 9, 8, style.shirt2 if style.top_style == "vest" else style.shirt)
	if not covered:
		# the roll of the sleeve
		var roll := elbow + d * 1.5
		_dot(im, roll, 8, style.shirt[S.OUTLINE])
		_dot(im, roll - d, 8, style.shirt[S.BASE])
		_dot(im, roll - d + Vector2(-1.5, -1.5), 4, style.shirt[S.LIGHT])
	if not style.patch.is_empty() and right:
		_dot(im, shoulder.lerp(elbow, 0.45), 4, style.patch[S.BASE])
	if gloved:
		_axe(im, style, hand)
		return
	var key := shape if upright and HANDS.has(shape) else "open"
	var sprite: Array = HANDS[key]
	if key == "open":
		_stamp(im, sprite, hand + Vector2(0, 3), not right, _skin(style, chalk))
		return
	# A gaston is a sidepull turned the other way.
	var mirror := not right
	if shape == "gaston":
		sprite = HANDS.sidepull
		mirror = right
	_stamp(im, sprite, hand + Vector2(0, 4), mirror, _skin(style, chalk))
	if chalk:
		_chalk_fingers(im, sprite, hand + Vector2(0, 4), mirror)


static func _skin(style: ClimberStyle, chalk: bool) -> Dictionary:
	var s := style.skin
	return {
		"s": s[S.BASE], "l": s[S.LIGHT], "d": s[S.SHADE], "o": s[S.DEEP],
		"k": CHALK if chalk else s[S.HI],
		"t": style.tape[S.LIGHT], "T": style.tape[S.SHADE], "c": CRACK, "C": CRACK_LIP,
	}


static func _axe(im: Image, style: ClimberStyle, hand: Vector2) -> void:
	var h := Vector2i(hand.round())
	# the shaft, the head with its pick and adze, the spike
	P.rect(im, h.x - 2, h.y - 14, 4, 34, style.wood[S.OUTLINE])
	P.rect(im, h.x - 1, h.y - 14, 1, 33, style.wood[S.LIGHT])
	P.rect(im, h.x, h.y - 14, 1, 33, style.wood[S.SHADE])
	_dots(im, h + Vector2i(-12, -18), [
		"..oooooooooooooooooooo.",
		".olllllllllllllhhhhhhso",
		"osssddddddddsssssssssdo",
		"osoooooooooosddsooooooo",
		"osd.......oddddo.......",
		"od.........oooo........"], style.steel)
	P.rect(im, h.x - 1, h.y + 19, 2, 4, style.steel[S.BASE])
	# a gloved fist round it, and the leash
	_begin(im)
	_halves(h + Vector2i(0, -4), [4, 5, 5, 5, 5, 5, 4, 4])
	_fill(im, style.glove)
	P.rect(im, h.x - 4, h.y + 4, 8, 2, style.glove_cuff[S.BASE])


## Two-bone reach (ClimbSprites._limb) with the joint bent away from the body.
static func _limb_out(a: Vector2, t: Vector2, l1: float, l2: float, out: float) -> Array[Vector2]:
	var p1 := ClimbSprites._limb(a, t, l1, l2, 1.0)
	var p2 := ClimbSprites._limb(a, t, l1, l2, -1.0)
	return p1 if (p1[0].x - p2[0].x) * out > 0.0 else p2


## Chalk on the fingertips: the top two rows of skin go white here and there.
static func _chalk_fingers(im: Image, sprite: Array, base: Vector2, mirror: bool) -> void:
	var w: int = str(sprite[0]).length()
	var h := sprite.size()
	var x0 := roundi(base.x) - w / 2
	var y0 := roundi(base.y) - h
	for y in mini(2, h):
		var row: String = sprite[y]
		for x in w:
			if row[x] in ["s", "d"] and (x + y) % 2 == 0:
				var sx := (w - 1 - x) if mirror else x
				P.px(im, x0 + sx, y0 + y, CHALK)


## Stamps a letter sprite with its bottom middle at [param base].
static func _stamp(im: Image, sprite: Array, base: Vector2, mirror: bool, colors: Dictionary) -> void:
	var w: int = str(sprite[0]).length()
	var h := sprite.size()
	var x0 := roundi(base.x) - w / 2
	var y0 := roundi(base.y) - h
	for y in h:
		var row: String = sprite[y]
		for x in w:
			var ch := row[x] if x < row.length() else "."
			if ch == "." or not colors.has(ch):
				continue
			var sx := (w - 1 - x) if mirror else x
			P.px(im, x0 + sx, y0 + y, colors[ch])


# ---------------------------------------------------------------- head

## The head, [param front] on or from behind: neck, hair, ears, and the hat
## you chose. [param up] tips it back to watch someone above.
static func _head(im: Image, style: ClimberStyle, at: Vector2i, front: bool, up := false) -> void:
	var c := at + (Vector2i(0, 2) if up else Vector2i.ZERO)
	_begin(im)
	_halves(at + Vector2i(0, 9), [4, 4, 4, 4])
	_fill(im, S.far(style.skin), false)
	if front:
		_face(im, style, c, up)
	else:
		# ears either side of the hair
		_begin(im)
		_rows(c + Vector2i(0, 1), [[-13, -9], [-13, -9], [-13, -9], [-12, -9]])
		_rows(c + Vector2i(0, 1), [[8, 12], [8, 12], [8, 12], [8, 11]])
		_fill(im, style.skin)
		_hair_back(im, style, c)
	_hat(im, style, c + (Vector2i(0, 2) if up and not front else Vector2i.ZERO), front)


static func _hair_back(im: Image, style: ClimberStyle, c: Vector2i) -> void:
	var r := style.hair
	if style.hair_style == "bald":
		_begin(im)
		_oval(Vector2(c), 11.0, 11.5)
		_fill(im, style.skin)
		_begin(im)
		_halves(c + Vector2i(0, 2), [11, 11, 11, 10, 10, 9, 7])
		_fill(im, r)
		return
	_begin(im)
	_oval(Vector2(c) + Vector2(0, -1), 11.5, 11.5)
	_halves(c + Vector2i(0, 2), [11, 11, 11, 11, 10, 10, 9, 8, 6])
	match style.hair_style:
		"long":
			_halves(c + Vector2i(0, 4), [11, 11, 11, 11, 11, 11, 11, 11, 11, 10, 10, 9, 7])
		"wild":
			for p: Array in [[-13, -4], [-12, 5], [12, -5], [12, 4], [-9, 9], [8, 9], [-13, 1], [12, 0]]:
				_oval(Vector2(c) + Vector2(p[0], p[1]), 2.0, 2.0)
	_fill(im, r)
	# a few locks, not stripes
	for p: Array in [[-6, 5, 5], [-1, 7, 3], [4, 5, 5]]:
		P.vline(im, c.x + p[0], c.y + p[1], p[2], r[S.SHADE])
		P.px(im, c.x + p[0] - 1, c.y + p[1] + p[2], r[S.SHADE])
	match style.hair_style:
		"bun":
			_begin(im)
			_oval(Vector2(c) + Vector2(0, 7 if style.hat_shape != "none" else -11), 5.0, 4.5)
			_fill(im, r)
		"braid":
			for i in 4:
				_begin(im)
				_oval(Vector2(c) + Vector2(0, 11 + i * 4), 3.6 - i * 0.4, 2.8)
				_fill(im, r)
			P.rect(im, c.x - 2, c.y + 25, 4, 2, style.hat_band[S.LIGHT])


## The face, looking at you: hair round it, eyes, a mouth, any beard and
## glasses. [param up] lifts the eyes.
static func _face(im: Image, style: ClimberStyle, c: Vector2i, up: bool) -> void:
	var s := style.skin
	var r := style.hair
	if style.hair_style in ["long", "wild", "braid"]:
		_begin(im)
		_halves(c + Vector2i(0, -8), [10, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 12, 11, 9])
		_fill(im, r)
	_begin(im)
	_rows(c + Vector2i(0, 1), [[-13, -9], [-13, -9], [-12, -9]])
	_rows(c + Vector2i(0, 1), [[8, 12], [8, 12], [8, 11]])
	_fill(im, s)
	_begin(im)
	_oval(Vector2(c) + Vector2(0, -1), 11.0, 11.5)
	_halves(c + Vector2i(0, 2), [11, 11, 10, 10, 9, 8, 7, 5])
	_fill(im, s)
	if style.hair_style != "bald":
		_begin(im)
		_halves(c + Vector2i(0, -13), [6, 9, 10, 11, 11, 11, 11])
		_rows(c + Vector2i(0, -6), [[-11, -8], [-11, -9], [-11, -10]])
		_rows(c + Vector2i(0, -6), [[7, 10], [8, 10], [9, 10]])
		_fill(im, r)
	var ey := c.y - (3 if up else 0)
	for x: int in [-6, 4]:
		P.rect(im, c.x + x, ey - 1, 2, 4, s[S.OUTLINE])
		P.px(im, c.x + x, ey - 1, Color("f8eeda"))
		P.rect(im, c.x + x - 1, ey - 4, 4, 1, r[S.SHADE])
	P.rect(im, c.x - 1, ey + 3, 2, 1, s[S.SHADE])
	P.rect(im, c.x - 8, ey + 4, 2, 1, s[S.BASE].lerp(Color("d9574a"), 0.35))
	P.rect(im, c.x + 6, ey + 4, 2, 1, s[S.BASE].lerp(Color("d9574a"), 0.35))
	P.rect(im, c.x - 2, ey + 6, 4, 1, s[S.DEEP])
	match style.beard:
		"mustache":
			P.rect(im, c.x - 4, ey + 4, 8, 2, r[S.BASE])
		"goatee":
			P.rect(im, c.x - 3, ey + 4, 6, 1, r[S.BASE])
			P.rect(im, c.x - 2, ey + 7, 4, 3, r[S.BASE])
		"short", "long":
			_begin(im)
			_rows(c + Vector2i(0, 3), [[-11, -8], [-11, -7], [-10, 9], [-10, 9], [-9, 8], [-8, 7], [-6, 5]])
			_rows(c + Vector2i(0, 3), [[7, 10], [6, 10]])
			if style.beard == "long":
				_halves(c + Vector2i(0, 9), [8, 8, 8, 7, 7, 6, 5, 4, 2])
			_fill(im, r)
			P.rect(im, c.x - 2, c.y + 6, 4, 1, r[S.OUTLINE])
	if style.glasses:
		var rim := style.rubber[S.OUTLINE]
		for x: int in [-8, 2]:
			P.rect(im, c.x + x, ey - 2, 6, 1, rim)
			P.rect(im, c.x + x, ey + 3, 6, 1, rim)
			P.rect(im, c.x + x, ey - 2, 1, 6, rim)
			P.rect(im, c.x + x + 5, ey - 2, 1, 6, rim)
		P.rect(im, c.x - 2, ey, 4, 1, rim)
	if style.shades:
		for x: int in [-8, 2]:
			P.rect(im, c.x + x, ey - 2, 6, 5, style.rubber[S.OUTLINE])
			P.rect(im, c.x + x + 1, ey - 1, 2, 1, style.steel[S.SHADE])
		P.rect(im, c.x - 2, ey - 1, 4, 1, style.rubber[S.OUTLINE])


static func _hat(im: Image, style: ClimberStyle, c: Vector2i, front: bool) -> void:
	var r := style.hat
	var b := style.hat_band
	match style.hat_shape:
		"none":
			return
		"wide":
			_crown(im, style, c, [7, 9, 10, 10, 10, 10, 10, 10, 10], -16)
			_brim(im, r, c, 18.0, 4.6)
		"fedora":
			_crown(im, style, c, [5, 9, 10, 10, 10, 10, 10, 10], -15)
			P.rect(im, c.x - 1, c.y - 15, 3, 2, r[S.SHADE])
			_brim(im, r, c, 15.0, 3.8)
		"cowboy":
			_crown(im, style, c, [8, 9, 10, 10, 10, 10, 10, 10, 10], -16)
			P.rect(im, c.x - 2, c.y - 16, 4, 3, r[S.SHADE])
			_brim(im, r, c, 18.0, 4.0)
			_begin(im)
			_rows(c + Vector2i(0, -10), [[-20, -17], [-20, -15], [-19, -14]])
			_rows(c + Vector2i(0, -10), [[16, 19], [14, 19], [13, 18]])
			_fill(im, r)
		"campaign":
			# the pinched "Montana peak" of the ranger hat, a flat hard brim
			_crown(im, style, c, [3, 5, 7, 8, 9, 9, 9, 9, 9], -16)
			P.vline(im, c.x - 4, c.y - 14, 5, r[S.SHADE])
			P.vline(im, c.x + 3, c.y - 14, 5, r[S.DEEP])
			_brim(im, r, c, 18.0, 3.4)
		"bucket":
			_crown(im, style, c, [8, 10, 10, 11, 11, 11], -14)
			_begin(im)
			_halves(c + Vector2i(0, -8), [12, 13, 14, 15, 15])
			_fill(im, r)
			P.rect(im, c.x - 11, c.y - 8, 21, 1, r[S.LIGHT])
		"cap", "painter_cap":
			_begin(im)
			_halves(c + Vector2i(0, -14), [6, 9, 11, 12, 12, 12, 12, 12, 12, 12])
			_fill(im, r)
			P.rect(im, c.x - 1, c.y - 15, 3, 2, r[S.SHADE])
			P.vline(im, c.x - 5, c.y - 13, 7, r[S.SHADE])
			P.vline(im, c.x + 5, c.y - 13, 7, r[S.DEEP])
			if front:
				_begin(im)
				_halves(c + Vector2i(0, -5), [12, 12, 11, 9])
				_fill(im, r)
			else:
				# the gap over the strap at the back
				P.rect(im, c.x - 4, c.y - 7, 8, 3, style.hair[S.BASE])
				P.rect(im, c.x - 4, c.y - 7, 8, 1, r[S.OUTLINE])
		"headband":
			_begin(im)
			_halves(c + Vector2i(0, -5), [12, 12, 12])
			_fill(im, r)
			if not front:
				_begin(im)
				_rows(c + Vector2i(0, -4), [[-1, 2], [-2, 3], [-3, 0], [-4, -1], [-4, -2]])
				_rows(c + Vector2i(0, -2), [[1, 3], [2, 5], [3, 5]])
				_fill(im, r)
		"scarf":
			_begin(im)
			_halves(c + Vector2i(0, -14), [6, 9, 11, 12, 12, 12, 12, 12])
			if not front:
				_halves(c + Vector2i(0, -6), [12, 12, 11, 11, 10, 9, 7, 5])
			_fill(im, r)
			if not front:
				_begin(im)
				_rows(c + Vector2i(0, 0), [[-2, 1], [-3, 2], [-4, 3], [-5, -2]])
				_rows(c + Vector2i(0, 3), [[1, 4], [2, 5], [2, 4]])
				_fill(im, r)
		"trapper":
			_dome(im, r, c)
			_begin(im)
			_halves(c + Vector2i(0, -7), [13, 13, 13, 13])
			_rows(c + Vector2i(0, -4), [[-14, -9], [-14, -9], [-14, -9], [-14, -9], [-14, -9], [-14, -9], [-13, -10]])
			_rows(c + Vector2i(0, -4), [[8, 13], [8, 13], [8, 13], [8, 13], [8, 13], [8, 13], [9, 12]])
			_fill(im, b)
		"crown":
			_begin(im)
			for x: int in [-10, -4, 2, 8]:
				_rows(c + Vector2i(x, -16), [[0, 0], [-1, 1], [-1, 2], [-2, 2]])
			_halves(c + Vector2i(0, -12), [11, 11, 11, 11, 11])
			_fill(im, r)
			for x: int in [-8, -1, 6]:
				P.rect(im, c.x + x, c.y - 11, 2, 2, b[S.LIGHT])
		"helmet":
			_begin(im)
			_halves(c + Vector2i(0, -16), [6, 9, 11, 12, 13, 13, 13, 13, 13, 13, 13, 13])
			_fill(im, r)
			P.rect(im, c.x - 7, c.y - 13, 4, 2, r[S.HI])
			for x: int in [-4, 0, 4]:
				P.vline(im, c.x + x, c.y - 12, 4, r[S.DEEP])
			P.rect(im, c.x - 12, c.y - 5, 24, 1, r[S.DEEP])
		_:
			# a beanie, a toboggan with its pom-pom, a tassel cap
			_dome(im, r, c)
			for x in range(-8, 10, 4):
				P.vline(im, c.x + x, c.y - 13, 5, r[S.SHADE])
			_begin(im)
			_halves(c + Vector2i(0, -8), [12, 13, 13, 13, 12])
			_fill(im, r if style.hat_shape == "beanie" else b)
			for x in range(-10, 12, 3):
				P.vline(im, c.x + x, c.y - 7, 3, (r if style.hat_shape == "beanie" else b)[S.SHADE])
			if style.hat_shape in ["toboggan", "tassel"]:
				_begin(im)
				_oval(Vector2(c) + Vector2(0, -16), 3.6, 3.4)
				_fill(im, b)


static func _dome(im: Image, r: PackedColorArray, c: Vector2i) -> void:
	_begin(im)
	_halves(c + Vector2i(0, -15), [5, 8, 10, 11, 12, 12, 12, 12, 12])
	_fill(im, r)


static func _crown(im: Image, style: ClimberStyle, c: Vector2i, halves: Array, top: int) -> void:
	_begin(im)
	_halves(c + Vector2i(0, top), halves)
	_fill(im, style.hat)
	var y := c.y + top + halves.size() - 2
	var half: int = halves[-1]
	P.rect(im, c.x - half, y, half * 2, 3, style.hat_band[S.BASE])
	P.rect(im, c.x - half, y, half, 1, style.hat_band[S.LIGHT])
	P.rect(im, c.x + half - 3, y, 3, 3, style.hat_band[S.SHADE])


static func _brim(im: Image, r: PackedColorArray, c: Vector2i, rx: float, ry: float) -> void:
	_begin(im)
	_oval(Vector2(c) + Vector2(0, -4.5), rx, ry)
	_fill(im, r)
	# its shadow on whoever's under it
	for x in range(-10, 10):
		var p := c + Vector2i(x, roundi(-4.5 + ry) + 1)
		if im.get_pixelv(p).a > 0.5:
			im.set_pixelv(p, im.get_pixelv(p).darkened(0.28))
