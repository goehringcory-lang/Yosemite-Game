class_name LookBivy
extends Node2D
## A night on the wall, on the v2 climbing screen: between two pitches the
## evening runs down, you and your partner eat by lantern light on the ledge
## (or on the portaledge, where the route sleeps hanging), lie down under the
## stars, and sit up with something hot as the sun comes back. The clock runs
## from the hour you got there to 6:30 in SECONDS, and the wall, the sky and
## the valley follow it. Nothing waits for it: Space starts the next pitch.
##
## Lives in the world node (1 unit = 1 pixel, wall metres through
## ClimberView.px), painted at the climber's own two texels a pixel.

const SECONDS := 13.0
## The morning it ends on (GameClock hours, past midnight).
const WAKE := 30.5
## Asleep between these hours.
const BED := 21.8
const STIR := 29.4
const K := 2.0
const SIZE := Vector2i(400, 400)
## Where the bed's front edge is in the picture.
const BED_Y := 300
const TUBE := [Color("6f7480"), Color("aeb4bd"), Color("e2e4e2")]
const FLAME := [Color("3c7fd6"), Color("86c8f2")]

## True while the night is showing.
var on := false
## The hour of the night, running past 24.
var hour := 20.0
## Where the bed is: the middle of its front edge (wall metres).
var at := Vector2.ZERO
var hanging := false
## Rain or snow coming down: the fly goes over the portaledge.
var fly := false

var _from := 20.0
var _age := 0.0
var _anchor := Vector2.ZERO
var _pictures := {}
var _time := 0.0


## Starts the night at [param from_hour] (0-24), sleeping at [param bed] below
## [param anchor] (wall metres), on a portaledge if [param p_hanging].
func start(from_hour: float, bed: Vector2, anchor: Vector2, p_hanging: bool) -> void:
	# In before dark (or still up in the small hours), the night starts there.
	_from = from_hour if from_hour > 12.0 else maxf(from_hour + 24.0, 24.0)
	_from = minf(_from, WAKE - 1.0)
	hour = _from
	at = bed
	_anchor = anchor
	hanging = p_hanging
	_age = 0.0
	on = true
	visible = true
	_paint()
	queue_redraw()


func stop() -> void:
	on = false
	visible = false


## Runs the night on. Evening and morning take their time; the small hours fly.
func frame(delta: float) -> void:
	if not on:
		return
	_time += delta
	_age = minf(_age + delta, SECONDS)
	hour = hour_at(_age / SECONDS, _from)
	queue_redraw()


## The hour at share [param t] of a night that began at [param from].
static func hour_at(t: float, from: float) -> float:
	var dark := maxf(from, 22.0)
	if t < 0.36:
		return lerpf(from, dark, t / 0.36)
	if t < 0.68:
		return lerpf(dark, 28.8, (t - 0.36) / 0.32) if dark < 28.8 else dark
	return lerpf(maxf(dark, 28.8), WAKE, (t - 0.68) / 0.32)


func asleep() -> bool:
	return hour > BED and hour < STIR


## How brightly the lantern burns: lit at dusk, out while you sleep, and not
## wanted once it's light.
func lantern() -> float:
	if asleep():
		return 0.0
	return smoothstep(18.8, 19.6, hour) if hour < 24.0 else 1.0 - smoothstep(29.7, 30.2, hour)


## Where the lantern hangs (wall metres).
func lantern_at() -> Vector2:
	return at + Vector2(0.12, 1.02)


## Seconds of a slow breath under the bag, in whole texels.
func _breath(phase: float) -> int:
	return 1 if sin(_time * 1.5 + phase) > 0.2 else 0


# ------------------------------------------------------------------ paint

func _paint() -> void:
	var s := ClimberStyle.current()
	var you := {"skin": s.skin, "hat": s.hat if s.hat_kind == "beanie" else ClimberStyle.ramp(Color("b8452f")),
		"top": s.shirt, "bag": ClimberStyle.ramp(Color("2f62a8"))}
	var mate := {"skin": ClimberStyle.ramp(Color("c8905e"), 0.9), "hat": ClimberStyle.ramp(Color("4a7f78")),
		"top": ClimberStyle.ramp(Color("a8762f")), "bag": ClimberStyle.ramp(Color("a6432e"))}
	_pictures.clear()
	_pictures["bed"] = _tex(_portaledge() if hanging else _pads())
	if fly and hanging:
		_pictures["fly"] = _tex(_fly_sheet())
	for who: Array in [["you", you, 1], ["mate", mate, -1]]:
		for pose: String in ["sit", "sit2", "lie", "lie2"]:
			var im := Image.create_empty(230, 130, false, Image.FORMAT_RGBA8)
			if pose.begins_with("sit"):
				_sitting(im, who[1], pose == "sit2")
			else:
				_lying(im, who[1], 1 if pose == "lie2" else 0)
			if int(who[2]) < 0:
				im.flip_x()
			_pictures[str(who[0]) + pose] = _tex(im)
	_pictures["stove"] = _tex(_stove())
	_pictures["lantern"] = _tex(_lantern_picture())


func _tex(im: Image) -> ImageTexture:
	return ImageTexture.create_from_image(im)


static func _line(im: Image, a: Vector2, b: Vector2, col: Color, wide := 1) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in n + 1:
		var p := a.lerp(b, i / float(n)).round()
		im.fill_rect(Rect2i(int(p.x), int(p.y), wide, wide), col)


static func _ell(im: Image, x: int, y: int, rx: int, ry: int, col: Color) -> void:
	VistaArt._ell(im, x, y, rx, ry, col)


## A portaledge: an aluminium frame with a taut nylon floor seen from a little
## above, and its straps gathered to the anchor.
static func _portaledge() -> Image:
	var im := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var cloth := ClimberStyle.ramp(Color("c9742c"))
	var l := 66
	var r := 334
	var back := BED_Y - 20
	# straps from the back corners first, then the bed, then the front ones
	var top := Vector2(200, 96)
	for x: int in [l + 12, r - 12]:
		_line(im, top, Vector2(x, back), Color("4c5262"), 2)
	for y in range(back, BED_Y + 1):
		var t := (y - back) / 20.0
		var x0 := int(lerpf(l + 12, l, t))
		var x1 := int(lerpf(r - 12, r, t))
		im.fill_rect(Rect2i(x0, y, x1 - x0, 1), cloth[3] if t < 0.4 else cloth[2])
		im.fill_rect(Rect2i(199, y, 2, 1), cloth[1])
	# the floor bellies a little under the weight
	for x in range(l, r):
		var u := (x - l) / float(r - l) * 2.0 - 1.0
		var sag := int(9.0 * (1.0 - u * u))
		im.fill_rect(Rect2i(x, BED_Y + 1, 1, 5 + sag), cloth[1])
		im.fill_rect(Rect2i(x, BED_Y + 4 + sag, 1, 2), cloth[0])
	im.fill_rect(Rect2i(l + 12, back - 1, r - l - 24, 3), TUBE[0])
	im.fill_rect(Rect2i(l - 2, BED_Y - 1, r - l + 4, 5), TUBE[0])
	im.fill_rect(Rect2i(l - 2, BED_Y - 1, r - l + 4, 3), TUBE[1])
	im.fill_rect(Rect2i(l - 2, BED_Y - 1, r - l + 4, 1), TUBE[2])
	for x: int in [l, r]:
		im.fill_rect(Rect2i(x - 3, BED_Y - 3, 7, 8), Color("2c2e38"))
	for x: int in [l, 200, r]:
		_line(im, top, Vector2(x, BED_Y - 2), Color("22252f"), 3)
		_line(im, top, Vector2(x, BED_Y - 2), Color("7f8798"), 1)
	im.fill_rect(Rect2i(197, 90, 8, 10), TUBE[0])
	im.fill_rect(Rect2i(198, 90, 5, 8), TUBE[2])
	_haul_bag(im, 306, BED_Y + 26)
	return im


## A natural ledge: foam pads laid out on the rock, the bag at one end.
static func _pads() -> Image:
	var im := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var foam := ClimberStyle.ramp(Color("4f7a86"))
	for y in 9:
		im.fill_rect(Rect2i(62 + y / 2, BED_Y - 8 + y, 268 - y, 1), foam[3] if y < 4 else (foam[2] if y < 7 else foam[0]))
	for x in range(70, 326, 9):
		im.fill_rect(Rect2i(x, BED_Y - 7, 1, 4), foam[2])
	_haul_bag(im, 352, BED_Y - 44)
	return im


## The haul bag, [param x] its middle and [param y] its top.
static func _haul_bag(im: Image, x: int, y: int) -> void:
	var c := ClimberStyle.ramp(Color("d9b23c"))
	_line(im, Vector2(x - 9, y), Vector2(x, y - 14), Color("22252f"), 2)
	_line(im, Vector2(x + 9, y), Vector2(x, y - 14), Color("22252f"), 2)
	for k in 46:
		var half := 15 - (2 if k < 2 or k > 42 else 0)
		im.fill_rect(Rect2i(x - half, y + k, half * 2, 1), c[2])
		im.fill_rect(Rect2i(x - half, y + k, 6, 1), c[3])
		im.fill_rect(Rect2i(x + half - 7, y + k, 7, 1), c[1])
	im.fill_rect(Rect2i(x - 15, y + 9, 30, 2), c[0])
	im.fill_rect(Rect2i(x - 15, y + 34, 30, 2), c[0])
	im.fill_rect(Rect2i(x - 6, y + 17, 12, 9), c[1])


## The rain fly, pitched from the anchor to the frame, open at the front.
static func _fly_sheet() -> Image:
	var im := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var c := ClimberStyle.ramp(Color("4d8f86"))
	for y in range(88, BED_Y + 6):
		var t := (y - 88) / float(BED_Y - 82)
		var half := int(8 + 138 * pow(t, 0.8))
		var open := int(96.0 * smoothstep(0.25, 0.75, t))
		for side: int in [-1, 1]:
			var x0 := 200 + side * open
			var x1 := 200 + side * half
			var a := mini(x0, x1)
			im.fill_rect(Rect2i(a, y, absi(x1 - x0), 1), c[2] if side < 0 else c[1])
			im.fill_rect(Rect2i(x0 - (0 if side < 0 else 2), y, 2, 1), c[0])
			im.fill_rect(Rect2i(x1 - (0 if side < 0 else 3), y, 3, 1), c[3] if side < 0 else c[0])
	return im


## Someone sitting up in their bag facing right, a mug in both hands; the
## second picture has the mug at their lips.
static func _sitting(im: Image, c: Dictionary, sip: bool) -> void:
	var bag: PackedColorArray = c.bag
	var top: PackedColorArray = c.top
	var skin: PackedColorArray = c.skin
	var hat: PackedColorArray = c.hat
	# legs under the bag, knees up a little
	for pass_i in 2:
		var o := 2 if pass_i == 0 else 0
		var col := bag[0] if pass_i == 0 else bag[2]
		_ell(im, 58, 112, 30 + o, 15 + o, col)
		_ell(im, 92, 104, 27 + o, 17 + o, col)
		_ell(im, 126, 113, 27 + o, 11 + o, col)
		_ell(im, 146, 111, 10 + o, 13 + o, col)
	_ell(im, 90, 96, 21, 8, bag[3])
	_ell(im, 88, 92, 12, 3, bag[4])
	for x: int in [74, 108, 128]:
		_line(im, Vector2(x, 92 if x < 120 else 104), Vector2(x + 4, 121), bag[1], 2)
	im.fill_rect(Rect2i(28, 125, 128, 3), bag[1])
	# body, leaning on the rock
	for y in range(52, 108):
		var t := (y - 52) / 56.0
		var half := int(lerpf(13.0, 19.0, sqrt(t)))
		var x := int(lerpf(56.0, 50.0, t))
		im.fill_rect(Rect2i(x - half - 2, y, half * 2 + 4, 1), top[0])
		im.fill_rect(Rect2i(x - half, y, half * 2, 1), top[2])
		im.fill_rect(Rect2i(x - half, y, 7, 1), top[1])
		im.fill_rect(Rect2i(x + half - 6, y, 5, 1), top[3])
	for y: int in [66, 79, 92]:
		im.fill_rect(Rect2i(36, y, 34, 1), top[1])
	# head
	_ell(im, 60, 36, 13, 15, skin[0])
	_ell(im, 60, 36, 11, 13, skin[2])
	_ell(im, 56, 37, 6, 11, skin[1])
	im.fill_rect(Rect2i(70, 36, 4, 5), skin[2])
	im.fill_rect(Rect2i(70, 41, 3, 1), skin[1])
	im.fill_rect(Rect2i(66, 34, 2, 3), skin[0])
	im.fill_rect(Rect2i(66, 44, 4, 1), skin[0])
	im.fill_rect(Rect2i(51, 50, 16, 5), top[3])
	_ell(im, 58, 26, 14, 11, hat[0])
	_ell(im, 58, 26, 12, 9, hat[2])
	_ell(im, 54, 23, 6, 4, hat[3])
	im.fill_rect(Rect2i(45, 28, 28, 6), hat[1])
	for x in range(46, 73, 4):
		im.fill_rect(Rect2i(x, 28, 1, 6), hat[0])
	_ell(im, 57, 14, 4, 4, hat[4])
	# arm and mug
	var mug := Vector2(80, 42) if sip else Vector2(88, 70)
	var elbow := Vector2(74, 78)
	for wide: int in [11, 8]:
		var col := top[0] if wide == 11 else top[3]
		var o := Vector2(wide, wide) * 0.5
		_line(im, Vector2(56, 64) - o, elbow - o, col, wide)
		_line(im, elbow - o, mug + Vector2(-5, 5) - o, col, wide)
	im.fill_rect(Rect2i(int(mug.x) - 5, int(mug.y) - 6, 13, 14), Color("23262e"))
	im.fill_rect(Rect2i(int(mug.x) - 4, int(mug.y) - 5, 11, 12), Color("b9bdc2"))
	im.fill_rect(Rect2i(int(mug.x) - 4, int(mug.y) - 5, 3, 12), Color("e8eae8"))
	_ell(im, int(mug.x) - 5, int(mug.y) + 4, 5, 4, skin[2])


## Someone asleep on their back, head at the left end; [param up] 1 with a
## breath in.
static func _lying(im: Image, c: Dictionary, up: int) -> void:
	var bag: PackedColorArray = c.bag
	var skin: PackedColorArray = c.skin
	var hat: PackedColorArray = c.hat
	for x in range(20, 216):
		var t := (x - 20) / 196.0
		var tall := 17.0 + 11.0 * smoothstep(0.0, 0.2, t) - 9.0 * smoothstep(0.42, 0.85, t) + 8.0 * exp(-pow((t - 0.93) / 0.05, 2.0))
		tall *= sqrt(clampf((1.0 - t) * 22.0, 0.0, 1.0))
		if t > 0.12 and t < 0.5:
			tall += up
		var y0 := 126 - int(tall)
		im.fill_rect(Rect2i(x, y0 - 2, 1, 128 - y0 + 2), bag[0])
		im.fill_rect(Rect2i(x, y0, 1, 126 - y0), bag[2])
		im.fill_rect(Rect2i(x, y0, 1, 2), bag[4])
		im.fill_rect(Rect2i(x, y0 + 2, 1, 4), bag[3])
		im.fill_rect(Rect2i(x, 119, 1, 7), bag[1])
		if x % 17 == 3 and x > 40:
			im.fill_rect(Rect2i(x, y0 + 2, 2, 122 - y0), bag[1])
	# the hood, and a face looking at the stars
	_ell(im, 24, 113, 18, 15, bag[0])
	_ell(im, 24, 113, 16, 13, bag[2])
	_ell(im, 23, 107, 11, 7, skin[0])
	_ell(im, 24, 106, 9, 6, skin[2])
	im.fill_rect(Rect2i(24, 98, 3, 4), skin[2])
	im.fill_rect(Rect2i(20, 103, 3, 1), skin[0])
	_ell(im, 13, 107, 9, 9, hat[0])
	_ell(im, 13, 107, 7, 7, hat[2])
	im.fill_rect(Rect2i(17, 100, 4, 13), hat[1])


## A hanging stove: burner, pot and gas can.
static func _stove() -> Image:
	var im := Image.create_empty(40, 60, false, Image.FORMAT_RGBA8)
	im.fill_rect(Rect2i(11, 40, 18, 17), Color("23262e"))
	im.fill_rect(Rect2i(12, 41, 16, 15), Color("3f78b8"))
	im.fill_rect(Rect2i(12, 41, 4, 15), Color("7fb0dc"))
	im.fill_rect(Rect2i(18, 33, 4, 8), TUBE[0])
	im.fill_rect(Rect2i(10, 31, 20, 2), TUBE[0])
	im.fill_rect(Rect2i(8, 11, 24, 18), Color("23262e"))
	im.fill_rect(Rect2i(9, 12, 22, 16), TUBE[1])
	im.fill_rect(Rect2i(9, 12, 5, 16), TUBE[2])
	im.fill_rect(Rect2i(25, 12, 6, 16), TUBE[0])
	im.fill_rect(Rect2i(7, 9, 26, 3), TUBE[0])
	im.fill_rect(Rect2i(18, 6, 4, 3), Color("23262e"))
	return im


static func _lantern_picture() -> Image:
	var im := Image.create_empty(16, 26, false, Image.FORMAT_RGBA8)
	im.fill_rect(Rect2i(7, 0, 2, 5), Color("7f8798"))
	im.fill_rect(Rect2i(3, 5, 10, 4), Color("2c2e38"))
	im.fill_rect(Rect2i(3, 9, 10, 11), Color("fff0c0"))
	im.fill_rect(Rect2i(5, 9, 5, 11), Color("ffffff"))
	im.fill_rect(Rect2i(3, 20, 10, 5), Color("2c2e38"))
	return im


# ------------------------------------------------------------------- draw

func _put(key: String, corner: Vector2, tint := Color.WHITE) -> void:
	if not _pictures.has(key):
		return
	var tex: ImageTexture = _pictures[key]
	draw_texture_rect(tex, Rect2((corner * K).round() / K, tex.get_size() / K), false, tint)


func _draw() -> void:
	if not on:
		return
	var bed := ClimberView.px(at).round()
	# The pictures' own corner: BED_Y is the bed's front edge.
	var corner := bed - Vector2(SIZE.x * 0.5, BED_Y) / K
	if hanging:
		# from the anchor's ring down to where the straps gather
		draw_line(ClimberView.px(_anchor).round() + Vector2(0, 4), corner + Vector2(200, 92) / K, Color("3a4050"), 1.5)
	_put("bed", corner)
	var lie := asleep()
	var sip := func(phase: float) -> String: return "sit2" if fposmod(_time + phase, 5.2) < 1.3 else "sit"
	if lie:
		_put("mate" + ("lie2" if _breath(1.9) else "lie"), corner + Vector2(82, BED_Y - 142) / K)
		_put("you" + ("lie2" if _breath(0.0) else "lie"), corner + Vector2(78, BED_Y - 126) / K)
	else:
		_put("mate" + str(sip.call(2.4)), corner + Vector2(118, BED_Y - 136) / K)
		_put("you" + str(sip.call(0.0)), corner + Vector2(56, BED_Y - 128) / K)
		var pot := corner + Vector2(188, BED_Y - 62) / K
		_put("stove", pot)
		var lick := 2.0 + (1.0 if fposmod(_time * 9.0, 2.0) < 1.0 else 0.0)
		for i in 4:
			draw_rect(Rect2(pot + Vector2(6.5 + i * 2.0, 15.5 - lick * 0.5), Vector2(1, lick * 0.5 + 0.5)), FLAME[i % 2])
		_steam(pot + Vector2(10, 3))
	if hanging:
		_put("lantern", ClimberView.px(lantern_at()) - Vector2(4, 0), Color(0.55, 0.55, 0.6).lerp(Color.WHITE, lantern()))
		_put("fly", corner)


## Steam off the pot, a few curls climbing and going.
func _steam(from: Vector2) -> void:
	for i in 7:
		var k := fposmod(_time * 0.35 + i / 7.0, 1.0)
		var p := from + Vector2(sin(k * 7.0 + i * 2.0) * 3.0 * k, -k * 24.0)
		draw_rect(Rect2((p * K).round() / K, Vector2(1.5, 1.5)), Color(1, 1, 1, 0.42 * (1.0 - k)))
