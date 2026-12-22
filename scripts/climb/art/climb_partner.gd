class_name ClimbPartner
extends RefCounted
## The people beside the climb, in the climber's own style and at the same
## pixel (ClimberHD): whoever holds your rope or spots you, from behind while
## they watch you climb and facing you otherwise, dressed the way ClimberStyle
## dresses them; and you, seen from the side in a chimney.
##
## ClimbSprites.belayer and ClimbSprites.climber ask for these and report them
## at half their size, on the 480 x 270 menu grid.

const P := preload("res://scripts/climb/art/climb_paint.gd")
const H := preload("res://scripts/climb/art/climber_hd.gd")
const S := preload("res://scripts/climb/v2/art/climber_style.gd")
const SIZE := Vector2i(96, 112)
## The ledge they stand on, and the middle of the torso, standing and sitting.
const GROUND := 101
const STAND := Vector2(46, 51)
const SEAT := Vector2(46, 80)
## Where the rope leaves the upper hand while they belay (menu units from the
## torso): ClimbMinigame draws the rope from there.
const GUIDE := Vector2(9, 2)

## Styles by who they are; a style's pictures are cached by the style.
static var _styles := {}


static func style_of(look: Dictionary) -> ClimberStyle:
	var id := str(look.get("id", ""))
	if id.begins_with("player"):
		return S.current()
	var key := id if id != "" else str(look.hash())
	if not _styles.has(key):
		_styles[key] = S.for_person(look)
	return _styles[key]


## [param look] in [param mode] ("belay", "look_up", "sit", "anchor", "spot",
## "cheer", "ready" or "bump"), [param frame] 0..2: see ClimbSprites.
static func paint(look: Dictionary, mode: String, frame: int) -> Image:
	var im := P.make(SIZE.x, SIZE.y)
	var style := style_of(look)
	var id := str(look.get("id", ""))
	var seated := mode == "sit" or mode == "anchor"
	var front := mode not in ["look_up", "spot"]
	var t := SEAT if seated else STAND
	var roped := mode not in ["cheer", "spot", "ready", "bump"]
	var harness: bool = id != "chongo" and not look.get("no_harness", false)
	if mode == "cheer" and frame == 1:
		t.y -= 5
	elif mode in ["ready", "bump"]:
		t.y += 3
	elif frame == 2 and roped:
		t.y += 1
	if look.get("pack", "") != "" and front:
		_pack(im, S.ramp(Color(str(look.pack))), Vector2i(t), true)
	var shoes := H._shoe_colors(style, false)
	if seated:
		_sitting_legs(im, style, t, shoes, harness)
	else:
		for side in [-1, 1]:
			var hip: Vector2 = t + Vector2(side * 5, 14)
			var foot := Vector2(t.x + side * (9 if mode in ["ready", "bump", "spot"] else 7), GROUND - 4 + (t.y - STAND.y if mode == "cheer" else 0.0))
			H._leg(im, style, hip, H._limb_out(hip, foot, H.THIGH, H.SHIN, float(side)), "step", side > 0, shoes, false, harness)
	var c := Vector2i(t)
	H._torso(im, style, c, front)
	if look.has("apron"):
		_apron(im, S.ramp(Color(str(look.apron))), c, seated)
	if harness:
		H._harness(im, style, c, front)
	else:
		H._belt(im, style, c)
	if look.get("pack", "") != "" and not front:
		_pack(im, S.ramp(Color(str(look.pack))), c, false)
	_tools(im, style, id, c, seated)
	if mode == "anchor":
		_anchor(im, style, t)
	var hands := _hands(mode, frame)
	if roped:
		_rope(im, style, t, hands)
	# Arms that hang or work in front lie over the chest; raised ones and the
	# far side's go behind the head, which is always last.
	for side in [-1, 1]:
		var shoulder: Vector2 = t + (H.SHOULDER_R if side > 0 else H.SHOULDER_L)
		var hand: Vector2 = t + (hands[1] if side > 0 else hands[0]) * H.K
		H._arm(im, style, shoulder, H._limb_out(shoulder, hand, H.UPPER_ARM, H.FOREARM, float(side)), "", side > 0, false)
	var up := mode in ["look_up", "spot"]
	var hc := t + Vector2(0, H.HEAD_UP + (1 if up else 0))
	im.blend_rect(H._head_layer(style, front, up), Rect2i(Vector2i.ZERO, H.HEAD_SIZE), Vector2i(hc.round()) - H.HEAD_C)
	if id == "john_muir" and mode != "cheer" and not seated:
		# a walking stick planted beside him
		H._tube(im, Vector2(t.x - 22, t.y - 26), Vector2(t.x - 24, GROUND - 2), 2, 2, style.wood)
	H._ink(im, style)
	return im


## Where the left and right hands are, in menu units from the torso.
static func _hands(mode: String, frame: int) -> Array[Vector2]:
	match mode:
		"cheer":
			var wave := 2.0 if frame == 2 else 0.0
			return [Vector2(-12, -21 - wave), Vector2(12, -21 + wave)]
		"sit":
			return [Vector2(-5, 6), Vector2(5, 7)]
		"ready":
			return [Vector2(-9, 1), Vector2(9, 1)]
		"bump":
			return [Vector2(-2, 9), Vector2(2, 9)]
		"spot":
			var bob := 1.0 if frame == 1 else 0.0
			return [Vector2(-11, -18 + bob), Vector2(11, -18 + bob)]
	# Belaying: the right hand feeds the rope up, the left brakes at the hip.
	var guide := Vector2(9, -13) if mode == "anchor" else GUIDE
	match frame % 3:
		1:
			return [Vector2(-5, 3), guide + Vector2(0, -5)]
		2:
			return [Vector2(-9, 9), guide + Vector2(-1, 3)]
	return [Vector2(-7, 7), guide]


## The rope through the belay device: up from the guide hand, down to the
## brake hand, and a tail hanging from it.
static func _rope(im: Image, style: ClimberStyle, t: Vector2, hands: Array[Vector2]) -> void:
	var device := t + Vector2(1, 13)
	var guide := t + hands[1] * H.K
	var brake := t + hands[0] * H.K
	var tail := brake + Vector2(-3, 16)
	for pair: Array in [[device, guide], [device, brake], [brake, tail]]:
		H._tube(im, pair[0], pair[1], 1, 1, style.rope)
	var d := Vector2i(device) - Vector2i(3, 2)
	H._dots(im, d, ["oooooo", "olhslo", "olsdso", "osoodo", "oooooo"], style.steel)


## Sitting on the edge of the ledge: knees toward you, shins over the drop.
static func _sitting_legs(im: Image, style: ClimberStyle, t: Vector2, shoes: Dictionary, harness: bool) -> void:
	for side in [-1, 1]:
		var knee: Vector2 = t + Vector2(side * 9, 19)
		var ankle := Vector2(t.x + side * 8, SIZE.y - 9)
		var r := style.pants
		if style.bottom_style == "knickers":
			H._tube(im, knee, ankle, 6, 5, style.tape)
		else:
			H._tube(im, knee, ankle, 8, 6, r)
		H._tube(im, t + Vector2(side * 5, 15), knee, 10, 10, r)
		if harness and not style.waist_rope:
			P.rect(im, roundi(knee.x) - 5, roundi(knee.y) - 5, 10, 2, style.harness[S.BASE])
		H._stamp(im, H.FEET.step, ankle + Vector2(0, 6), side < 0, shoes)


## A pack: over both shoulders from behind, its top and straps from in front.
static func _pack(im: Image, r: PackedColorArray, c: Vector2i, front: bool) -> void:
	H._begin(im)
	if front:
		H._halves(c + Vector2i(0, -20), [9, 12, 14, 15, 15, 15, 15, 16, 16, 16, 16, 16, 16, 16, 16, 16, 16, 16, 15, 15, 15, 14])
		H._fill(im, r)
		return
	H._halves(c + Vector2i(0, -15), [8, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 10, 9])
	H._fill(im, r)
	P.rect(im, c.x - 11, c.y - 9, 21, 1, r[S.OUTLINE])
	P.rect(im, c.x - 1, c.y - 9, 3, 6, r[S.HI])
	H._begin(im)
	H._halves(c + Vector2i(0, -4), [7, 8, 8, 8, 8, 7])
	H._fill(im, r)


static func _apron(im: Image, r: PackedColorArray, c: Vector2i, seated: bool) -> void:
	H._begin(im)
	var skirt := [9, 9, 9, 9, 9, 9, 10, 10, 10, 10, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 10]
	H._halves(c + Vector2i(0, -9), skirt if seated else skirt + [10, 10, 10, 10, 10])
	H._fill(im, r)
	for x: int in [-8, 6]:
		P.line(im, Vector2(c) + Vector2(x, -9), Vector2(c) + Vector2(x * 0.8, -15), r[S.SHADE], 2)
	P.rect(im, c.x - 4, c.y - 4, 7, 1, r[S.DEEP])


## What the first climbers carry on their belts: drills, a blacksmith's
## hammer, and Harding's jug of wine.
static func _tools(im: Image, style: ClimberStyle, id: String, c: Vector2i, seated: bool) -> void:
	if seated:
		return
	match id:
		"george_anderson", "john_salathe":
			H._tube(im, Vector2(c) + Vector2(12, 8), Vector2(c) + Vector2(14, 26), 2, 2, style.wood)
			H._dots(im, c + Vector2i(9, 25), ["ooooooooo", "olhssssdo", "osssssddo", "ooooooooo"], style.steel)
		"warren_harding":
			H._begin(im)
			H._halves(c + Vector2i(-13, 8), [1, 1, 2, 4, 4, 5, 5, 5, 5, 5, 4])
			H._fill(im, S.ramp(Color("437f45")))
			P.rect(im, c.x - 14, c.y + 7, 2, 2, style.wood[S.LIGHT])


## A sling from the belt up to a bolt in the wall behind.
static func _anchor(im: Image, style: ClimberStyle, t: Vector2) -> void:
	var bolt := t + Vector2(26, -30)
	H._tube(im, t + Vector2(9, 9), bolt, 2, 2, style.chalk_bag)
	H._dots(im, Vector2i(bolt) - Vector2i(3, 4), ["oooooo", "olhlso", "osoodo", "olsdso", ".osso.", "..oo.."], style.steel)


# ---------------------------------------------------------------- chimney

## The climber across a chimney, from the side: back flat on the near wall
## (the left for side -1), knees up and feet flat on the far one, hands
## pressing down at the hips. Painted for side -1 and mirrored for +1.
static func paint_chimney(pose: Dictionary, kit: Dictionary, flags: Dictionary) -> Image:
	var im := P.make(H.SIZE.x, H.SIZE.y)
	var style := S.current()
	var o := H.ORIGIN
	var harness_on: bool = int(kit.get("harness", 0)) > 0 or flags.get("always_harness", false)
	var shoes := H._shoe_colors(style, int(kit.get("climbing_shoes", 0)) > 0)
	# The back is flat on the wall at o.x - 12.
	var t := Vector2(o.x - 1, o.y)
	for k in 2:
		var foot: Vector2 = o + (pose.get("fr" if k == 0 else "fl", Vector2(18, 10 + k * 8)) as Vector2) * H.K
		var hip := t + Vector2(1, 13 + k * 2)
		var ankle := foot + Vector2(-6, 0)
		var knee: Vector2 = ClimbSprites._limb(hip, ankle, 20.0, 20.0, -1.0)[0]
		var ramp := style.pants if k == 1 else S.far(style.pants)
		H._tube(im, knee, ankle, 8, 6, ramp)
		H._tube(im, hip, knee, 10, 9, ramp)
		# the sole flat on the far wall, toe up
		var f := Vector2i(foot.round())
		H._begin(im)
		H._rows(f + Vector2i(-7, -6), [[2, 5], [1, 5], [1, 5], [0, 5], [0, 5], [0, 5], [0, 5], [0, 5], [0, 5], [1, 5], [1, 5]])
		H._fill(im, style.shoe if int(kit.get("climbing_shoes", 0)) > 0 else style.boot)
		P.rect(im, f.x - 1, f.y - 7, 2, 13, shoes.b)
	# Seat and torso from the side.
	var c := Vector2i(t)
	H._begin(im)
	H._rows(c + Vector2i(0, 8), [[-10, 7], [-10, 8], [-10, 9], [-10, 9], [-10, 9], [-10, 8], [-10, 8], [-9, 7], [-8, 6], [-7, 5]])
	H._fill(im, style.pants)
	H._begin(im)
	H._rows(c + Vector2i(0, -16), [[-6, 3], [-8, 5], [-10, 6], [-10, 7], [-10, 8], [-10, 8], [-10, 8], [-10, 9], [-10, 9], [-10, 9], [-10, 9],
		[-10, 9], [-10, 9], [-10, 8], [-10, 8], [-10, 8], [-10, 8], [-10, 7], [-10, 7], [-10, 7], [-10, 7], [-10, 7], [-10, 7], [-10, 7], [-10, 7]])
	H._fill(im, style.shirt)
	if style.top_style in ["plaid", "stripes"]:
		for y: int in [-11, -5, 1]:
			H._on(im, c + Vector2i(-10, y), Vector2i(20, 2), style.shirt2[S.BASE], 0)
	H._begin(im)
	H._rows(c + Vector2i(0, 6), [[-11, 8], [-11, 8], [-11, 8], [-11, 8]])
	H._fill(im, style.harness if harness_on else style.boot)
	for i in mini(int(kit.get("cam", 0)), 3):
		H._dots(im, c + Vector2i(5 + (i % 2) * 5, 10 + i * 4), ["ooooooo", "olhslso", "osssdso", "ooooooo"], H._cam_ramp(i))
	if int(kit.get("chalk_bag", 0)) > 0:
		H._begin(im)
		H._halves(c + Vector2i(-9, 10), [3, 4, 4, 4, 4, 3])
		H._fill(im, style.chalk_bag)
		P.rect(im, c.x - 12, c.y + 9, 7, 2, style.tape[S.LIGHT])
	# The near arm, pressed flat on the wall beside the hip.
	H._arm(im, style, t + Vector2(-1, -9), [t + Vector2(8, 2), t + Vector2(-6, 13)] as Array[Vector2], "", true, false)
	_side_head(im, style, Vector2i(t) + Vector2i(1, int(H.HEAD_UP)))
	H._ink(im, style)
	if flags.has("rim"):
		H.rim_light(im, int(flags.get("rim_side", 0)), Color(str(flags.rim)), float(flags.get("rim_amount", 0.55)), flags.get("rim_night", false))
	if int(pose.get("side", -1)) > 0:
		im.flip_x()
		var shifted := P.make(H.SIZE.x, H.SIZE.y)
		shifted.blit_rect(im, Rect2i(Vector2i.ZERO, H.SIZE), Vector2i(2 * int(o.x) - (H.SIZE.x - 1), 0))
		return shifted
	return im


## The head in profile, looking right, across at the far wall.
static func _side_head(im: Image, style: ClimberStyle, c: Vector2i) -> void:
	var s := style.skin
	var r := style.hair
	H._begin(im)
	H._halves(c + Vector2i(0, 9), [4, 4, 4, 4])
	H._fill(im, S.far(s), false)
	H._begin(im)
	H._oval(Vector2(c) + Vector2(0, -1), 11.0, 11.0)
	H._rows(c + Vector2i(0, 2), [[-9, 12], [-9, 12], [-8, 10], [-7, 9], [-5, 9], [-3, 8], [-1, 6]])
	H._fill(im, s)
	if style.hair_style != "bald":
		H._begin(im)
		H._rows(c + Vector2i(0, -13), [[-6, 5], [-9, 8], [-10, 9], [-11, 9], [-12, 9], [-12, 7], [-12, 4], [-12, 2], [-12, 0], [-12, -1], [-12, -1], [-12, -1],
			[-12, -2], [-12, -3], [-12, -4], [-11, -4], [-11, -4], [-10, -4], [-9, -4], [-8, -4]])
		if style.hair_style in ["long", "braid"]:
			H._rows(c + Vector2i(0, 7), [[-12, -4], [-12, -4], [-12, -4], [-12, -4], [-12, -4], [-11, -4], [-11, -5], [-10, -6]])
		H._fill(im, r)
	P.rect(im, c.x + 5, c.y - 1, 2, 4, s[S.OUTLINE])
	P.px(im, c.x + 6, c.y - 1, Color("f8eeda"))
	P.rect(im, c.x + 4, c.y - 4, 5, 1, r[S.SHADE])
	P.rect(im, c.x + 5, c.y + 6, 3, 1, s[S.DEEP])
	if style.beard in ["short", "long", "goatee"]:
		H._begin(im)
		H._rows(c + Vector2i(0, 5), [[-4, 9], [-3, 9], [-2, 8], [0, 8], [2, 7]])
		H._fill(im, r)
	if style.glasses or style.shades:
		var rim := style.rubber[S.OUTLINE]
		P.rect(im, c.x + 4, c.y - 2, 6, 1, rim)
		P.rect(im, c.x - 3, c.y - 1, 7, 1, rim)
		P.rect(im, c.x + 4, c.y + 3, 6, 1, rim)
		P.rect(im, c.x + 4, c.y - 2, 1, 6, rim)
		P.rect(im, c.x + 9, c.y - 2, 1, 6, rim)
	H._hat(im, style, c, true)
