class_name BikePainter
extends RefCounted
## Paints a bicycle, with you on it or standing by itself, at the game's own
## 32px grain: one art pixel to one game pixel, from the people palette's
## ramps (PersonPass), lit from the upper left like everyone else.
##
##   var rider := BikeRider.new(look, BikePainter.SHARE)
##   BikePainter.frame(rider, BikePainter.SHARE, Vector2i(-1, 0), "pedal", 3)
##   BikePainter.parked(BikePainter.SHARE, Vector2i(-1, 0))
##
## The rider is BikeRider: the figure you walk about as, from the same look,
## so your shirt, hair and pack come along. It knows how near each of its
## pixels is, and so does the bike, so the far leg goes behind the frame and
## the near hand round its grip.
##
## There are eight headings ([constant HEADINGS]). The ones across the screen
## are drawn heading left, and the ones heading right mirror the shapes, not
## the light. A slanting heading is the same bike narrowed a little, with its
## front wheel further down the screen than its back one (or further up), as
## it is on the ground.
##
## Wheels are laid under the rest from pictures of their own ([method wheel]),
## so they can go on turning while you coast with your feet still.

## A frame's size, and where in it the ground under the bike's middle is.
const W := 64
const H := 72
const CX := 32
const GROUND := 60

## The headings drawn, in the order of a sheet's rows.
const HEADINGS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0),
	Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1)]
## A slanting heading: how much narrower the bike is, and how far down or up
## the screen a pixel along it goes.
const NARROW := 0.84
const SLANT := 0.34
## End on, how far down the screen a pixel along the bike goes: much less
## than one, or the bike would look as long as a car.
const DEPTH := 0.42

## Turns of the pedals drawn, and of a wheel's spokes (which look the same
## again a sixth of a turn on).
const PEDAL_STEPS := 8
const SPOKE_STEPS := 4

## A Bike Share bike: Yosemite Conservancy's blue, pale mudguards, a basket
## with the bike's number on it and a helmet to match. "color" is the frame's.
const SHARE := {"color": "1268b3", "fender": "d8cfc6", "seat": "5a3622", "basket": true, "plate": true, "helmet": "e4ddcc"}

## The paints Tina has for a bike of your own, an old cruiser from the first
## fleet: no number, and a lamp where the basket's plate was.
const PAINTS := {
	"poppy": {"color": "d9772a", "fender": "e4ddcc", "seat": "5a3622", "helmet": "d9772a"},
	"lupine": {"color": "6f5aa6", "fender": "e4ddcc", "seat": "3a2a20", "helmet": "6f5aa6"},
	"pine": {"color": "2c5c37", "fender": "d8cfc6", "seat": "7a5232", "helmet": "2c5c37"},
	"snow_plant": {"color": "b3362b", "fender": "e4ddcc", "seat": "3a2a20", "helmet": "b3362b"},
	"sky": {"color": "3a86a8", "fender": "e4ddcc", "seat": "7a5232", "helmet": "3a86a8"},
	"granite": {"color": "6a6a70", "fender": "d8cfc6", "seat": "5a3622", "helmet": "6a6a70"},
}

## How many of the people's near numbers there are to a pixel.
const NEARER := 6

const TIRE := "3e3c48"
const STEEL := "b8b6bc"
const WICKER := "a08a58"

# Where things are on the bike, side on and heading left: pixels from the
# ground under its middle.
const REAR := Vector2(14.0, -9.0)
const FRONT := Vector2(-14.5, -9.0)
const TIRE_OUT := 9.2
const TIRE_IN := 7.4
const CRANK := Vector2(0.6, -7.6)
const CRANK_R := 3.5
const SEAT := Vector2(6.4, -17.0)
const GRIP := Vector2(-2.4, -22.4)

## The bike's paint (SHARE's keys) and which way it's heading.
var style: Dictionary = {}
var heading := Vector2i(-1, 0)

var _idx := PackedInt32Array()
## How near each pixel painted is, in the people's numbers: 128 is the middle
## of whoever's riding, NEARER to a pixel toward you.
var _near := PackedInt32Array()
## The same for the shape being painted ([method _depth]).
var _z := 128
var _mask := PackedByteArray()
var _min := Vector2i.ZERO
var _max := Vector2i.ZERO
var _mirror := false
## How the bike is laid on the screen (see NARROW and SLANT).
var _squash := 1.0
var _slope := 0.0

## Wheel pictures, once painted: "heading.y:turn:blurred" -> Image.
static var _wheels: Dictionary = {}


## [param rider] on the bike, without its wheels ([method lay_wheels] puts
## them under): on a bike painted [param bike_style], heading [param way] (one
## of HEADINGS), in [param pose] at turn [param step] of the pedals (0 to
## PEDAL_STEPS - 1). Poses: "pedal", "push" (up off the saddle), "stop" (a foot
## down), "stop_blink" and "stop_breathe".
static func frame(rider: BikeRider, bike_style: Dictionary, way: Vector2i, pose: String, step: int) -> Image:
	var painter := BikePainter.new()
	painter._start(bike_style, way)
	rider.sit(way, pose, step)
	painter._paint(rider, step)
	return painter._image()


## The bike by itself on its stand, wheels and all.
static func parked(bike_style: Dictionary, way := Vector2i(-1, 0)) -> Image:
	var painter := BikePainter.new()
	painter._start(bike_style, way)
	painter._paint(null, 2)
	return lay_wheels(painter._image(), way, 1, false)


## [param bike] (a frame) over its wheels, their spokes at turn [param turn]
## of SPOKE_STEPS, or run together as they are at speed ([param blurred]).
## End on, the tires are part of the frame and it comes back as it is.
static func lay_wheels(bike: Image, way: Vector2i, turn: int, blurred: bool) -> Image:
	if way.x == 0:
		return bike
	var out := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var spokes := wheel(way.y, turn, blurred)
	var whole := Rect2i(Vector2i.ZERO, spokes.get_size())
	var painter := BikePainter.new()
	painter._aim(way)
	for hub: Vector2 in [REAR, FRONT]:
		var middle := painter.lay(hub)
		if way.x > 0:
			middle.x = W - middle.x
		out.blend_rect(spokes, whole, Vector2i((middle - Vector2(whole.size) / 2.0).round()))
	out.blend_rect(bike, Rect2i(0, 0, W, H), Vector2i.ZERO)
	return out


## A wheel side on: tire, rim, hub and spokes, on a bike heading straight
## across the screen ([param slant] 0) or slanting down it (1) or up it (-1).
static func wheel(slant: int, turn: int, blurred := false) -> Image:
	var key := "%d:%d:%s" % [slant, turn, blurred]
	if _wheels.has(key):
		return _wheels[key]
	PersonPass._build()
	var size := ceili(TIRE_OUT) * 2 + 8
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var tire := FigurePainter32._base(TIRE)
	var steel := FigurePainter32._base(STEEL)
	var ink := PersonPass.colors()[FigurePainter32._ink(tire)]
	var middle := Vector2(size, size) / 2.0
	var squash := NARROW if slant != 0 else 1.0
	for y in size:
		for x in size:
			# back to the flat of the wheel
			var on := Vector2(x + 0.5, y + 0.5) - middle
			var v := Vector2(on.x / squash, on.y + on.x / squash * SLANT * slant)
			var d := v.length()
			var c := Color.TRANSPARENT
			if d <= TIRE_OUT + 1.0 and d > TIRE_OUT:
				c = ink
			elif d <= TIRE_OUT and d > TIRE_IN + 0.5:
				# lit along its top left, like everything else
				var lit := v.normalized().dot(Vector2(-0.6, -0.8))
				c = _tint(tire, 1 if lit > 0.55 else (0 if lit > -0.5 else -1))
			elif d <= TIRE_IN + 0.5 and d > TIRE_IN - 0.5:
				c = _tint(steel, 0 if v.y < 0.0 else -1)
			elif d <= 1.5:
				c = _tint(steel, 1)
			elif d <= TIRE_IN - 0.5:
				if blurred:
					# a shimmer going round
					if fposmod(v.angle() + turn * TAU / 3.0 / SPOKE_STEPS, TAU / 3.0) < 0.55:
						c = Color(_tint(steel, 0), 0.4)
				else:
					for spoke in 6:
						var along := Vector2.from_angle(spoke * TAU / 6.0 - turn * TAU / 6.0 / SPOKE_STEPS)
						if v.dot(along) > 0.0 and absf(v.cross(along)) < 0.5:
							c = _tint(steel, -1)
							break
			image.set_pixel(x, y, c)
	_wheels[key] = image
	return image


static func _tint(base: int, k: int) -> Color:
	return PersonPass.colors()[FigurePainter32._tone(base, k)]


## Where a pedal is at turn [param step], side on (heading left, the top of
## the turn comes forward).
static func pedal(step: int) -> Vector2:
	var a := TAU * fposmod(step, PEDAL_STEPS) / PEDAL_STEPS
	return CRANK + Vector2(-sin(a), -cos(a)) * CRANK_R


# ----------------------------------------------------------------- the bike

func _start(bike_style: Dictionary, way: Vector2i) -> void:
	PersonPass._build()
	style = bike_style
	_aim(way)
	_idx.resize(W * H)
	_idx.fill(-1)
	_near.resize(W * H)
	_mask.resize(W * H)


func _aim(way: Vector2i) -> void:
	heading = way
	_mirror = way.x > 0
	var slanting := way.x != 0 and way.y != 0
	_squash = NARROW if slanting else 1.0
	_slope = -SLANT * way.y if slanting else 0.0


## The place in the frame of [param p] on a bike heading left (a mirrored
## one is turned over as it's painted).
func lay(p: Vector2) -> Vector2:
	return Vector2(CX + p.x * _squash, GROUND + p.y + p.x * _slope)


## The same for a bike heading [param way].
static func lay_on(way: Vector2i, p: Vector2) -> Vector2:
	if way.x == 0 or way.y == 0:
		return Vector2(CX + p.x, GROUND + p.y)
	return Vector2(CX + p.x * NARROW, GROUND + p.y - p.x * SLANT * way.y)


## End on, how far down the frame the bars are.
func bars_end_on() -> float:
	return GROUND + GRIP.y + (4.0 if heading.y > 0 else -4.0) * 0.7


## End on, how far down the frame the pedal on [param side] (0 the left of
## the frame) is.
func pedal_end_on(side: int, step: int) -> float:
	var a := TAU * fposmod(step + (0 if side == 0 else PEDAL_STEPS / 2), PEDAL_STEPS) / PEDAL_STEPS
	return GROUND + CRANK.y - cos(a) * CRANK_R


func _paint(rider: BikeRider, step: int) -> void:
	if heading.x != 0:
		_side(rider, step)
	elif heading.y < 0:
		_away(rider, step)
	else:
		_toward(rider, step)
	if rider:
		_add(rider)
	_ink_edges()


## Side on, painted heading left.
func _side(rider: BikeRider, step: int) -> void:
	var paint := FigurePainter32._base(style.color)
	var steel := FigurePainter32._base(STEEL)
	var dark := FigurePainter32._base(TIRE)
	var near := pedal(step)
	var far := pedal(step + PEDAL_STEPS / 2)
	# the far pedal
	_depth(-5.0)
	_begin()
	_limb(CRANK, far, 0.6)
	_fill(steel, -2, 0)
	_begin()
	_box_at(far + Vector2(-2.0, 0.0), 4, 2)
	_fill(dark, 0, 0)
	# mudguards round the tops of the wheels
	_depth(1.0)
	var fender := FigurePainter32._base(style.get("fender", STEEL))
	_arc(REAR, 10.4, 200.0, 345.0, fender)
	_arc(FRONT, 10.4, 215.0, 325.0, fender)
	# the fork, the back stays, then the main tubes, dipping in the middle so
	# a skirt or a stiff knee gets over
	_begin()
	_limb(Vector2(-10.4, -15.6), Vector2(-12.6, -12.0), 0.9)
	_limb(Vector2(-12.6, -12.0), FRONT, 0.8)
	_fill(steel, 0, 1)
	_begin()
	_limb(Vector2(4.8, -13.0), REAR, 0.7)
	_limb(CRANK, REAR, 0.7)
	_fill(paint, -1, 1)
	_begin()
	_limb(SEAT + Vector2(-0.6, 3.4), CRANK, 1.0)
	_limb(Vector2(-9.8, -18.4), Vector2(-3.6, -15.6), 1.0)
	_limb(Vector2(-3.6, -15.6), Vector2(4.0, -11.8), 1.0)
	_limb(Vector2(-10.2, -16.4), Vector2(-5.6, -10.6), 1.0)
	_limb(Vector2(-5.6, -10.6), CRANK, 1.0)
	_limb(Vector2(-9.5, -20.4), Vector2(-10.4, -15.8), 1.2)
	_fill(paint, 0, 1)
	# chain guard, chainring and the hubs' nuts
	_begin()
	_limb(CRANK + Vector2(1.0, -1.2), REAR + Vector2(-2.6, -0.8), 0.9)
	_fill(paint, 1, 1)
	_begin()
	_limb(CRANK, CRANK, 2.2)
	_fill(steel, -1, 1)
	_spot(CRANK, steel, 1)
	_spot(REAR, steel, 1)
	_spot(FRONT, steel, 1)
	# the post and the saddle
	_depth(2.5)
	_begin()
	_limb(SEAT + Vector2(0.0, 1.2), SEAT + Vector2(-0.6, 3.0), 0.6)
	_fill(steel, 0, 0)
	_begin()
	_limb(SEAT + Vector2(-3.4, 0.4), SEAT + Vector2(1.6, 0.4), 0.9)
	_limb(SEAT + Vector2(1.6, 0.3), SEAT + Vector2(4.0, 0.0), 1.5)
	_fill(FigurePainter32._base(style.get("seat", "5a3622")), 0, 1)
	# the stem and the bars, swept back to the grips
	_depth(6.0)
	_begin()
	_limb(Vector2(-9.4, -20.4), Vector2(-9.0, -23.0), 0.7)
	_limb(Vector2(-9.0, -23.0), Vector2(-5.6, -23.2), 0.7)
	_limb(Vector2(-5.6, -23.2), GRIP, 0.7)
	_fill(steel, 1, 1)
	_begin()
	_limb(GRIP + Vector2(-1.4, -0.4), GRIP + Vector2(0.6, 0.0), 0.9)
	_fill(dark, 0, 0)
	_depth(6.5)
	_front_load()
	if rider == null:
		# on its stand
		_begin()
		_limb(CRANK + Vector2(2.0, 0.8), Vector2(5.0, -0.4), 0.6)
		_fill(steel, -1, 0)
	_depth(5.0)
	_begin()
	_limb(CRANK, near, 0.7)
	_fill(steel, 1, 1)
	_begin()
	_box_at(near + Vector2(-2.0, 0.0), 4, 2)
	_fill(dark, 1, 1)


## What the front carries, side on: a wicker basket, or a lamp.
func _front_load() -> void:
	if not style.get("basket", false):
		_begin()
		_limb(Vector2(-11.6, -20.6), Vector2(-12.4, -20.6), 1.5)
		_fill(FigurePainter32._base(STEEL), 0, 1)
		_spot(Vector2(-14.0, -21.0), FigurePainter32._base("f6cc50"), 1)
		return
	var c := FigurePainter32._base(WICKER)
	_begin()
	for row in 6:
		var in_by := row / 3
		_box_at(Vector2(-20.0 + in_by, -25.0 + row), 10 - in_by * 2, 1)
	_fill(c, 0, 1)
	for row in range(1, 6, 2):
		var in_by := row / 3
		for x in range(row % 4 / 2, 10 - in_by * 2, 2):
			_spot(Vector2(-20.0 + in_by + x, -25.0 + row), c, -1)
	_begin()
	_box_at(Vector2(-21.0, -26.0), 12, 1)
	_fill(c, 1, 0)
	if style.get("plate", false):
		_begin()
		_box_at(Vector2(-20.0, -24.0), 1, 3)
		_fill(FigurePainter32._base("e2ded8"), 1, 0)


## Heading toward us: the front wheel nearest, down the screen.
func _toward(rider: BikeRider, step: int) -> void:
	var paint := FigurePainter32._base(style.color)
	var steel := FigurePainter32._base(STEEL)
	var dark := FigurePainter32._base(TIRE)
	var fender := FigurePainter32._base(style.get("fender", STEEL))
	var near := roundf(-FRONT.x * DEPTH)
	var far := roundf(-REAR.x * DEPTH)
	# the back wheel, behind
	_depth(-8.0)
	_begin()
	_box_at(Vector2(-2.0, far - 12.0), 4, 12)
	_fill(dark, -1, 0)
	if rider == null:
		_saddle(SEAT.y - SEAT.x * DEPTH)
	_depth(SEAT.x - CRANK.x)
	_pedals(step)
	# the head tube, then the front wheel, its tire toward us, in the fork
	_depth(SEAT.x - FRONT.x)
	_begin()
	_box_at(Vector2(-1.0, near - 24.0), 2, 7)
	_fill(paint, 0, 1)
	_end_wheel(near, dark)
	_begin()
	_box_at(Vector2(-3.0, near - 20.0), 6, 4)
	_fill(fender, 0, 1)
	for x: float in [-4.0, 3.0]:
		_begin()
		_box_at(Vector2(x, near - 19.0), 1, 11)
		_fill(steel, 0, 0)
	_depth(SEAT.x - GRIP.x - 1.5)
	_bars(bars_end_on() - GROUND)
	_depth(SEAT.x - FRONT.x)
	if style.get("basket", false):
		_basket(bars_end_on() - GROUND + 1.0)
	else:
		_begin()
		_limb(Vector2(0.0, near - 23.0), Vector2(0.0, near - 23.0), 2.2)
		_fill(steel, 0, 1)
		_begin()
		_limb(Vector2(0.0, near - 23.0), Vector2(0.0, near - 23.0), 1.1)
		_fill(FigurePainter32._base("f6cc50"), 1, 0)


## Heading away: the back wheel nearest.
func _away(rider: BikeRider, step: int) -> void:
	var paint := FigurePainter32._base(style.color)
	var dark := FigurePainter32._base(TIRE)
	var fender := FigurePainter32._base(style.get("fender", STEEL))
	var near := roundf(REAR.x * DEPTH)
	var bars := bars_end_on() - GROUND
	_depth(FRONT.x - SEAT.x)
	if style.get("basket", false):
		_basket(bars - 3.0)
	_depth(GRIP.x - SEAT.x - 1.5)
	_bars(bars)
	if rider == null:
		_begin()
		_box_at(Vector2(-1.0, bars), 2, 12)
		_fill(paint, 0, 1)
	_depth(CRANK.x - SEAT.x)
	_pedals(step)
	_depth(5.0)
	_saddle(SEAT.y + SEAT.x * DEPTH)
	# the back wheel in its stays, under its mudguard, with a red reflector
	_depth(REAR.x - SEAT.x)
	_end_wheel(near, dark)
	_begin()
	_box_at(Vector2(-3.0, near - 20.0), 6, 8)
	_fill(fender, 0, 1)
	_begin()
	_box_at(Vector2(-1.0, near - 16.0), 2, 2)
	_fill(FigurePainter32._base("c03c30"), 1, 0)
	for x: float in [-4.0, 3.0]:
		_begin()
		_box_at(Vector2(x, near - 18.0), 1, 9)
		_fill(paint, 0, 0)


## A wheel end on, standing on [param foot]: its tread, with a groove.
func _end_wheel(foot: float, dark: int) -> void:
	_begin()
	_box_at(Vector2(-2.0, foot - 17.0), 4, 17)
	_box_at(Vector2(-1.0, foot), 2, 1)
	_fill(dark, 0, 1)
	for y in range(int(foot) - 13, int(foot), 3):
		_spot(Vector2(-1.0, y), dark, -1)
		_spot(Vector2(0.0, y + 1), dark, -1)


func _pedals(step: int) -> void:
	var steel := FigurePainter32._base(STEEL)
	var dark := FigurePainter32._base(TIRE)
	for side in 2:
		var x := -1.0 if side == 0 else 1.0
		var y := pedal_end_on(side, step) - GROUND
		_begin()
		_limb(Vector2(x * 1.5, CRANK.y), Vector2(x * 4.0, y), 0.7)
		_fill(steel, -1, 0)
		_begin()
		_box_at(Vector2(x * 5.0 - 2.5, y), 5, 2)
		_fill(dark, 0, 0)


## The bars right across, end on, [param y] down from the ground line.
func _bars(y: float) -> void:
	_begin()
	_limb(Vector2(-9.0, y), Vector2(-4.5, y - 1.0), 0.7)
	_limb(Vector2(-4.5, y - 1.0), Vector2(4.5, y - 1.0), 0.7)
	_limb(Vector2(4.5, y - 1.0), Vector2(9.0, y), 0.7)
	_fill(FigurePainter32._base(STEEL), 1, 1)
	for x: float in [-12.0, 9.0]:
		_begin()
		_box_at(Vector2(x, y - 0.5), 3, 2)
		_fill(FigurePainter32._base(TIRE), 0, 0)


## The basket end on, its rim on row [param y].
func _basket(y: float) -> void:
	var c := FigurePainter32._base(WICKER)
	_begin()
	for row in 6:
		var in_by := row / 3
		_box_at(Vector2(-6.0 + in_by, y + 1.0 + row), 12 - in_by * 2, 1)
	_fill(c, 0, 1)
	for row in range(1, 6, 2):
		var in_by := row / 3
		for x in range(row % 4 / 2, 12 - in_by * 2, 2):
			_spot(Vector2(-6.0 + in_by + x, y + 1.0 + row), c, -1)
	_begin()
	_box_at(Vector2(-7.0, y), 14, 1)
	_fill(c, 1, 0)
	if style.get("plate", false) and heading.y > 0:
		_begin()
		_box_at(Vector2(-2.0, y + 2.0), 4, 3)
		_fill(FigurePainter32._base("e2ded8"), 1, 0)
		_spot(Vector2(-1.0, y + 3.0), FigurePainter32._base(style.color), 0)
		_spot(Vector2(0.0, y + 3.0), FigurePainter32._base(style.color), 0)


func _saddle(y: float) -> void:
	_begin()
	_box_at(Vector2(-5.0, y), 10, 2)
	_box_at(Vector2(-4.0, y + 2.0), 8, 1)
	_fill(FigurePainter32._base(style.get("seat", "5a3622")), 0, 1)


# ------------------------------------------------------------------ shapes
# The same ways of laying a shape as FigurePainter32's, on a wider frame, in
# pixels from the ground under the bike's middle.

func _begin() -> void:
	_mask.fill(0)
	_min = Vector2i(W, H)
	_max = Vector2i(-1, -1)


func _put(x: int, y: int) -> void:
	if x < 1 or y < 1 or x >= W - 1 or y >= H - 1:
		return
	_mask[y * W + x] = 1
	_min = Vector2i(mini(_min.x, x), mini(_min.y, y))
	_max = Vector2i(maxi(_max.x, x), maxi(_max.y, y))


## The frame's pixel for a place on the bike.
func _px(p: Vector2) -> Vector2:
	var at := lay(p)
	return Vector2(W - at.x, at.y) if _mirror else at


## A box [param w] by [param h], its corner nearest the front at [param at].
func _box_at(at: Vector2, w: int, h: int) -> void:
	var corner := lay(at)
	var left := roundi(corner.x)
	if _mirror:
		left = W - left - w
	for yy in h:
		for xx in w:
			_put(left + xx, roundi(corner.y) + yy)


func _limb(a: Vector2, b: Vector2, r: float) -> void:
	a = _px(a)
	b = _px(b)
	var lo := Vector2i((a.min(b) - Vector2(r + 1.0, r + 1.0)).floor())
	var hi := Vector2i((a.max(b) + Vector2(r + 1.0, r + 1.0)).ceil())
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var p := Vector2(x + 0.5, y + 0.5)
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, a, b)) <= r * r:
				_put(x, y)


## A band of a circle round [param hub], from [param from] to [param to]
## degrees (0 is behind, 270 straight up).
func _arc(hub: Vector2, r: float, from: float, to: float, base: int) -> void:
	_begin()
	var c := lay(hub)
	for y in range(int(c.y - r - 6.0), int(c.y + r + 6.0)):
		for x in range(int(c.x - r - 2.0), int(c.x + r + 2.0)):
			var on := Vector2(x + 0.5, y + 0.5) - c
			var v := Vector2(on.x / _squash, on.y - on.x / _squash * _slope)
			if absf(v.length() - r) > 0.9:
				continue
			var a := fposmod(rad_to_deg(v.angle()), 360.0)
			if a >= from and a <= to:
				_put(W - 1 - x if _mirror else x, y)
	_fill(base, 0, 0)


func _spot(at: Vector2, base: int, k: int) -> void:
	var p := Vector2i(_px(at + Vector2(0.01, 0.01)).floor())
	if p.x > 0 and p.y > 0 and p.x < W - 1 and p.y < H - 1:
		_idx[p.y * W + p.x] = FigurePainter32._tone(base, k)


## The shapes from here on are [param px] pixels nearer than the middle of
## whoever's riding (or further, below nothing).
func _depth(px: float) -> void:
	_z = clampi(roundi(128.0 + px * NEARER), 1, 255)


## See FigurePainter32._fill.
func _fill(base: int, lift := 0, seam := 2) -> void:
	for y in range(_min.y, _max.y + 1):
		for x in range(_min.x, _max.x + 1):
			var i := y * W + x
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
			elif left == 0 and right >= 2 or _mask[i - W] == 0 and right >= 1:
				k += 1
			if _mask[i + W] == 0 and left + right >= 2 and k >= lift:
				k -= 1
			_idx[i] = FigurePainter32._tone(base, k)
			_near[i] = _z
	if seam > 0:
		_darken_round(seam)


func _darken_round(seam: int) -> void:
	for y in range(maxi(_min.y - 1, 1), mini(_max.y + 2, H - 1)):
		for x in range(maxi(_min.x - 1, 1), mini(_max.x + 2, W - 1)):
			var i := y * W + x
			if _mask[i] or _idx[i] < 0:
				continue
			if _mask[i - W] or _mask[i - 1] or _mask[i + 1]:
				_idx[i] = FigurePainter32._tone(_idx[i], -seam)


## Puts [param rider] on the bike, whichever is nearer showing at each pixel,
## with a tone of shade on what's behind along the edge.
func _add(rider: BikeRider) -> void:
	var from := rider.pixels()
	var near := rider.nearness()
	_mask.fill(0)
	for y in BikeRider.TALL:
		var to := (rider.at.y + y) * W + rider.at.x
		if rider.at.y + y < 1 or rider.at.y + y >= H - 1:
			continue
		for x in BikeRider.FW:
			var i := y * BikeRider.FW + x
			if from[i] >= 0 and (_idx[to + x] < 0 or near[i] >= _near[to + x]):
				_idx[to + x] = from[i]
				_near[to + x] = near[i]
				_mask[to + x] = 1
	for i in range(W, W * (H - 1)):
		if _idx[i] < 0:
			continue
		for n: int in [i - W, i - 1, i + 1]:
			if _mask[n] != _mask[i] and _idx[n] >= 0 and _near[n] > _near[i] + NEARER:
				_idx[i] = FigurePainter32._tone(_idx[i], -1)
				break


## The one-pixel outline (see FigurePainter32._ink_edges).
func _ink_edges() -> void:
	var starts := PersonPass._start
	var was := _idx.duplicate()
	for i in was.size():
		if was[i] >= 0:
			continue
		var x := i % W
		if i < W * (H - 1) and was[i + W] >= 0:
			_idx[i] = starts[was[i + W]]
		elif x < W - 1 and was[i + 1] >= 0:
			_idx[i] = starts[was[i + 1]]
		elif i >= W and was[i - W] >= 0:
			_idx[i] = starts[was[i - W]]
		elif x > 0 and was[i - 1] >= 0:
			_idx[i] = starts[was[i - 1]]


func _image() -> Image:
	var pixels := PackedInt32Array()
	for c: Color in PersonPass.colors():
		pixels.append(c.to_abgr32())
	var out := PackedInt32Array()
	out.resize(W * H)
	for i in _idx.size():
		if _idx[i] >= 0:
			out[i] = pixels[_idx[i]]
	return Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, out.to_byte_array())
