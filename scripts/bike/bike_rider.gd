class_name BikeRider
extends FigurePainter32
## You on a bike's saddle, for BikePainter: the figure you walk about as, from
## the same look, with a helmet on, your hands on the grips and your feet on
## the pedals. Like the walking figure it is modelled, posed and lit in Blender
## and comes in layers (ON_BIKE, baked by tools/blender/bikes/rider.py): every
## top, and what the legs wear, in each pose here and for each heading. Your
## face, hair, helmet and pack are the walking figure's own.
##
##   var rider := BikeRider.new(look, BikePainter.SHARE)
##   rider.sit(Vector2i(-1, 0), "pedal", 3)
##   rider.pixels()    # palette indices, FW x TALL
##   rider.nearness()  # and how near each is, for the bike to go between
##
## The poses are held to the bike by tools/blender/bikes/poses.gd, which reads
## [constant LEGS], [constant TOPS] and [method seat]: bake again after
## changing any of them, or where BikePainter's grips and pedals are.

const ON_BIKE := "res://assets/sprites/bikes/rider/"
## Rows in a frame: a foot down on the ground from the saddle reaches past the
## walking figure's.
const TALL := 60
## Where the hip is in the frame, side on, and the column of the body's middle.
const HIP := Vector2(15.8, 33.4)
const MIDDLE := 16.2
## The layers' columns, [pose, turn of the pedals]. Sat pedaling, the top
## keeps still.
const LEGS := [["pedal", 0], ["pedal", 1], ["pedal", 2], ["pedal", 3], ["pedal", 4], ["pedal", 5], ["pedal", 6], ["pedal", 7],
	["push", 0], ["push", 1], ["push", 2], ["push", 3], ["push", 4], ["push", 5], ["push", 6], ["push", 7], ["stop", 0]]
const TOPS := [["pedal", 0], ["stop", 0], ["stop_breathe", 0],
	["push", 0], ["push", 1], ["push", 2], ["push", 3], ["push", 4], ["push", 5], ["push", 6], ["push", 7]]
## How far the head is from sitting bolt upright: ahead (side on) and down. In
## step with LEAN in rider.py.
const HEAD_ON := {"pedal": Vector2i(1, 0), "push": Vector2i(3, 1), "stop": Vector2i(1, 0), "stop_breathe": Vector2i(1, 1)}

## Where this figure's frame goes in the bike's (its top left corner).
var at := Vector2i.ZERO


func _init(look: Dictionary, bike_style: Dictionary) -> void:
	var mine := look.duplicate()
	mine["hat"] = "bike"
	mine["hat_color"] = bike_style.get("helmet", "e4ddcc")
	mine["hat_band"] = bike_style.color
	mine.erase("carry")
	_read(mine)
	_top_layer = PersonBake.pixels(ON_BIKE + "top_" + str(look.get("top_style", "shirt")) + ".png")
	var legs: String = {"skirt": "skirt", "dress": "skirt", "coat_long": "coat"}.get(look.get("bottom_style", "pants"), "legs")
	_legs_layer = PersonBake.pixels(ON_BIKE + legs + ".png")


## Of your face, hair and pack, a ride shows only the eyes open and shut, so
## nothing else is put together.
func _rider(face: int, roped: bool) -> PackedInt32Array:
	return super(face, roped) if roped and face < 2 else PackedInt32Array()


## The palette index of each pixel, FW x TALL, or -1 where there's nothing.
func pixels() -> PackedInt32Array:
	return _idx


## How near each pixel is, in the layers' numbers (128 is the middle of the
## body, 6 to a pixel), 0 where there's nothing.
func nearness() -> PackedInt32Array:
	return _depth


## The way the body faces on a bike heading [param way].
static func facing(way: Vector2i) -> Facing:
	if way.x == 0:
		return Facing.UP if way.y < 0 else Facing.DOWN
	return Facing.LEFT if way.x < 0 else Facing.RIGHT


## Where the figure's frame goes in the bike's, heading [param way]: on the
## saddle, forward off it with a foot down ([param stopped]), or up over the
## pedals ([param up]), swaying with each push of turn [param step].
static func seat(way: Vector2i, stopped: bool, up: bool, step: int) -> Vector2i:
	var turn := TAU * step / BikePainter.PEDAL_STEPS
	if way.x != 0:
		var hip := BikePainter.SEAT + Vector2(-0.6, -2.0)
		if up:
			hip += Vector2(-3.4, -3.0 - absf(sin(turn)) * 1.2)
		elif stopped:
			hip += Vector2(-2.4, 1.4)
		var corner := Vector2i((BikePainter.lay_on(way, hip) - Vector2(0.5, 0.5) - HIP).round())
		if way.x > 0:
			corner.x = BikePainter.W - FW - corner.x
		return corner
	# the saddle is behind the middle of the bike, so it stands up the screen
	# of it heading toward us and down the screen heading away
	var high := -BikePainter.SEAT.y + 2.0 + BikePainter.SEAT.x * BikePainter.DEPTH * (1.0 if way.y > 0 else -1.0)
	var sway := 0
	if up:
		high += 3.0 + absf(sin(turn)) * 1.2
		sway = roundi(cos(turn) * 1.4)
	elif stopped:
		high -= 1.4
	return Vector2i(BikePainter.CX - FW / 2 + sway, roundi(BikePainter.GROUND - high - HIP.y))


## Sits in [param pose] (see BikePainter.frame), the pedals at turn [param step].
func sit(way: Vector2i, pose: String, step: int) -> void:
	var stopped := pose.begins_with("stop")
	at = BikeRider.seat(way, stopped, pose == "push", step)
	for a: PackedInt32Array in [_idx, _depth]:
		a.resize(FW * TALL)
	_idx.fill(-1)
	_depth.fill(0)
	_mask.resize(FW * TALL)
	_facing = BikeRider.facing(way)
	_side = way.x != 0
	_back = _facing == Facing.UP
	_mirror = _facing == Facing.RIGHT
	_pose = "walk"
	_step = 0
	_over = ANYWHERE
	var row := BikePainter.HEADINGS.find(way)
	var top := "stop" if pose == "stop_blink" else pose
	_lay_tall(_legs_layer, LEGS.find(["stop", 0] if stopped else [pose, step]), row, TALL, Vector2i.ZERO)
	_lay_tall(_top_layer, TOPS.find([top, step if pose == "push" else 0]), row, TALL, Vector2i.ZERO)
	var head: Vector2i = HEAD_ON[top]
	head.x = 0 if not _side else (-head.x if way.x < 0 else head.x)
	_lay_tall(_riders[1 if pose == "stop_blink" else 0], 0, _facing, FH, head)
	_at = Vector2i(-absi(head.x), head.y)
	_pins()


## Lays one frame of a layer over what's there, wherever it is nearer: column
## [param column] of row [param row], in frames [param tall] high.
func _lay_tall(px: PackedInt32Array, column: int, row: int, tall: int, by: Vector2i) -> void:
	var rows := BikePainter.HEADINGS.size() if tall == TALL else 4
	var stride := px.size() / (tall * rows)
	for y in range(maxi(0, -by.y), mini(tall, TALL - by.y)):
		var to := (y + by.y) * FW + by.x
		var from := (row * tall + y) * stride + column * FW
		for x in range(maxi(0, -by.x), mini(FW, FW - by.x)):
			var v := px[from + x]
			if v >= 0:
				continue
			var z := (v >> 16) & 0xff
			if z > _depth[to + x]:
				_depth[to + x] = z
				_idx[to + x] = _tones[(v & 0xff) * PersonBake.TONES + ((v >> 8) & 0xff)]
