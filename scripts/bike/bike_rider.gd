class_name BikeRider
extends FigurePainter32
## You on a bike's saddle, for BikePainter: the figure you walk about as
## (FigurePainter32, from the same look), with a helmet on, your hands on the
## grips and your feet on the pedals. It is painted in layers rather than one
## picture, so the bike can go between them:
##
##   var rider := BikeRider.new()
##   rider.seat_on(look, bike, "pedal", 3)
##   rider.layer("far")   # the far leg and arm, behind the bike
##   rider.layer("leg")   # the near leg (both, end on)
##   rider.layer("body")  # trunk, pack and head
##   rider.layer("arm")   # the near arm (both, end on)

## Hip to knee, knee to ankle, shoulder to elbow and elbow to hand.
const THIGH := 5.6
const SHIN := 5.4
const UPPER_ARM := 4.6
const FOREARM := 4.8
## Where the hip and the near shoulder are in the figure's own frame, side on.
const HIP := Vector2(15.8, 33.4)
const SHOULDER := Vector2(16.4, 25.0)
## The hem of a skirt ends at the knee on a bike, over dark stockings.
const STOCKINGS := "47464d"
## The legs are painted this much higher than they hang and laid back down
## ([method drop]): a foot down on the ground from the saddle reaches past
## the bottom of the figure's own frame.
const LEGS_UP := 12

## Where this figure's frame goes in the bike's (its top left corner).
var at := Vector2i.ZERO

var _layers: Dictionary = {}
var _bike: BikePainter
## Eyes shut, for a blink at a standstill.
var _blinking := false


## The palette index of each pixel of layer [param id], -1 where it's clear.
func layer(id: String) -> PackedInt32Array:
	return _layers.get(id, PackedInt32Array())


## How far below [member at] layer [param id] is laid.
static func drop(id: String) -> int:
	return LEGS_UP if id in ["far", "leg"] else 0


## Paints [param look] on [param bike] in [param pose] (see
## BikePainter.frame), the pedals at turn [param step].
func seat_on(look: Dictionary, bike: BikePainter, pose: String, step: int) -> void:
	_bike = bike
	var mine := look.duplicate()
	mine["hat"] = "bike"
	mine["hat_color"] = bike.style.get("helmet", "e4ddcc")
	mine["hat_band"] = bike.style.color
	mine.erase("carry")
	_read(mine)
	_idx.resize(FW * FH)
	_mask.resize(FW * FH)
	_pose = "blink" if pose == "stop_blink" else "walk"
	_step = 0
	_side = bike.heading.x != 0
	_back = not _side and bike.heading.y < 0
	_mirror = bike.heading.x > 0
	_facing = (Facing.RIGHT if _mirror else Facing.LEFT) if _side else (Facing.UP if _back else Facing.DOWN)
	_layers.clear()
	if _side:
		_ride_side(pose, step)
	else:
		_ride_end_on(pose, step)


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


func _open() -> void:
	_at = Vector2i.ZERO
	_idx.fill(-1)


func _close(id: String) -> void:
	_layers[id] = _idx.duplicate()


## A place on the bike, in this figure's frame (painted heading left).
func _on_bike(p: Vector2) -> Vector2:
	var px := _bike.lay(p)
	var left := at.x if not _mirror else BikePainter.W - FW - at.x
	return px - Vector2(left, at.y) - Vector2(0.5, 0.5)


## The joint between [param a] and [param b], bones [param l1] and
## [param l2], bent to the side [param bend] says (1 or -1).
static func _joint(a: Vector2, b: Vector2, l1: float, l2: float, bend: float) -> Vector2:
	var d := clampf(a.distance_to(b), 0.01, l1 + l2 - 0.01)
	var along := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var out := sqrt(maxf(l1 * l1 - along * along, 0.0))
	var dir := (b - a).normalized()
	return a + dir * along + Vector2(-dir.y, dir.x) * out * bend


# ---------------------------------------------------------------- side on

func _ride_side(pose: String, step: int) -> void:
	var stopped := pose.begins_with("stop")
	var up := pose == "push"
	at = BikeRider.seat(_bike.heading, stopped, up, step)
	var hip := HIP
	var lean := Vector2i(-1 if not stopped else 0, 0)
	var breath := Vector2i(0, 1 if pose == "stop_breathe" else 0)
	var near := BikePainter.pedal(step)
	var far := BikePainter.pedal(step + BikePainter.PEDAL_STEPS / 2)

	_open()
	_at = breath
	_reach(SHOULDER + Vector2(lean) * 0.5 + Vector2(-0.8, 0.4), _on_bike(BikePainter.GRIP + Vector2(-0.8, -1.0)), -1)
	_close("far_arm")

	_open()
	_at = Vector2i(0, -LEGS_UP)
	_pedal_leg(hip + Vector2(0.4, 0.0), _on_bike(far), -1)
	_close("far")

	_open()
	_at = Vector2i(0, -LEGS_UP)
	if stopped:
		_foot_down(hip)
	else:
		_pedal_leg(hip, _on_bike(near), 0)
	_close("leg")

	_open()
	_at = breath
	_pack(true)
	_at = breath + lean
	_hair_behind()
	_at = breath
	_trunk()
	_worn()
	_at = breath + lean
	_head()
	_close("body")

	_open()
	_at = breath
	_reach(SHOULDER + Vector2(lean) * 0.5, _on_bike(BikePainter.GRIP), 0)
	_close("arm")


## An arm from [param s] to a hand at [param h], the elbow dropped.
func _reach(s: Vector2, h: Vector2, lift: int) -> void:
	if s.distance_to(h) > UPPER_ARM + FOREARM:
		h = s + (h - s).limit_length(UPPER_ARM + FOREARM)
	_arm([s, _joint(s, h, UPPER_ARM, FOREARM, -1.0), h], lift)


## A leg from [param hip] to the pedal at [param p]: the ball of the foot on
## it, the knee ahead.
func _pedal_leg(hip: Vector2, p: Vector2, lift: int) -> void:
	var sole := roundi(p.y) - 1
	var ax := roundi(p.x) + 2
	var ankle := Vector2(ax + 0.4, sole - 3.6)
	var knee := _joint(hip, ankle, THIGH, SHIN, 1.0)
	_boot(ax, sole, lift)
	_leg(hip, knee, ankle, lift)


## Stopped: the near foot flat on the ground beside you.
func _foot_down(hip: Vector2) -> void:
	var ground := _on_bike(Vector2(1.0, 1.0))
	var ankle := Vector2(hip.x - 0.6, ground.y - 4.6)
	var knee := hip.lerp(ankle, 0.5) + Vector2(-0.9, 0.0)
	_boot(roundi(ankle.x), roundi(ground.y) - 1, 0)
	_leg(hip, knee, ankle, 0)


## A boot side on, its sole on row [param sole], the ankle at [param ax].
func _boot(ax: int, sole: int, lift: int) -> void:
	_begin()
	_rows(sole - 3, [[ax - 1, ax + 2], [ax - 2, ax + 2], [ax - 4, ax + 2], [ax - 4, ax + 2]])
	_fill(_shoes, lift, 0)
	_line(ax - 4, sole, 7, 1, _shoes, lift - 2)


func _leg(hip: Vector2, knee: Vector2, ankle: Vector2, lift: int) -> void:
	var style: String = _look.get("bottom_style", "pants")
	if style in ["skirt", "dress", "coat_long"]:
		_begin()
		_limb(knee, ankle, 1.6)
		_fill(_base(STOCKINGS), lift, 0)
		_begin()
		_limb(hip, knee, 3.0)
		_limb(knee + Vector2(0.6, 1.2), knee + Vector2(3.0, 1.6), 1.8)
		_fill(_bottom, lift, 1 if lift == 0 else 0)
		return
	if style == "knickers":
		_begin()
		_limb(knee, ankle, 1.7)
		_fill(_base(_look.get("socks", "8a8a7a")), lift, 0)
	_begin()
	_limb(hip, knee, 2.5)
	_limb(knee, knee.lerp(ankle, 0.2) if style == "knickers" else ankle, 2.1)
	_fill(_bottom, lift, 1 if lift == 0 else 0)
	if _look.has("chaps"):
		_begin()
		_limb(knee, ankle, 1.6)
		_fill(_base(_look.chaps), lift, 0)


# ----------------------------------------------------------------- end on

func _ride_end_on(pose: String, step: int) -> void:
	var stopped := pose.begins_with("stop")
	var up := pose == "push"
	at = BikeRider.seat(_bike.heading, stopped, up, step)
	var sway := at.x - (BikePainter.CX - FW / 2)
	var breath := Vector2i(0, 1 if pose == "stop_breathe" else 0)

	_open()
	_at = Vector2i(0, -LEGS_UP)
	for side in 2:
		_leg_end_on(side, stopped, step)
	# the seat of your trousers
	_begin()
	_rows(33, [[10, 21], [10, 21], [11, 20]])
	_fill(_bottom, 0, 0)
	_close("leg")

	_open()
	_at = breath
	if not _back:
		_pack(true)
		_hair_behind()
	_trunk()
	_worn()
	if _back:
		_pack(false)
	_head()
	_close("body")

	_open()
	_at = breath
	var grip := _bike.bars_end_on() - at.y
	for side in 2:
		var s := Vector2(8.6, 24.6)
		var h := Vector2(5.4 + (sway if side == 0 else -sway), grip - breath.y)
		if s.distance_to(h) > UPPER_ARM + FOREARM + 1.0:
			h = s + (h - s).limit_length(UPPER_ARM + FOREARM + 1.0)
		var e := s.lerp(h, 0.5) + Vector2(-1.3, 0.3 if not _back else 2.0)
		var arm := [s, e, h]
		_arm(arm if side == 0 else _flip_arm(arm), 0 if side == 0 or not _back else 0)
	_close("arm")


## One leg toward or away from us, its foot on the pedal (or on the ground:
## the left one of the frame, stopped).
func _leg_end_on(side: int, stopped: bool, step: int) -> void:
	var keep := _mirror
	_mirror = side == 1
	var down := stopped and side == 0
	var sole: int
	var out := 0
	if down:
		sole = BikePainter.GROUND - at.y + 1
		out = 2
	else:
		sole = roundi(_bike.pedal_end_on(side, step)) - at.y - 1
	var hip := Vector2(12.2, 34.0)
	var ankle := Vector2(10.4 - out, sole - 3.4)
	var reach := clampf((ankle.y - hip.y) / (THIGH + SHIN), 0.0, 1.0)
	# a raised knee comes toward us and out to the side
	var knee := Vector2(9.8 - out * 0.4 - (1.0 - reach) * 1.4, lerpf(hip.y, ankle.y, 0.5) - (1.0 - reach) * (1.6 if not _back else 0.6))
	_begin()
	_rows(sole - 3, [[10 - out, 13 - out], [9 - out, 13 - out], [8 - out, 13 - out], [8 - out, 13 - out]])
	_fill(_shoes, 0, 0)
	_line(8 - out, sole, 6, 1, _shoes, -2)
	_leg(hip, knee, ankle, 0)
	_mirror = keep


# ----------------------------------------------------------------- helmet

func _hat(hat: String) -> void:
	if hat != "bike":
		super(hat)
		return
	var c := _base(_look.hat_color)
	var trim := _base(_look.hat_band)
	_begin()
	if _side:
		# longer behind than before, tipped to the brow
		_rows(2, [[13, 19], [11, 21], [10, 23], [9, 24], [9, 24], [9, 24], [10, 23]])
	else:
		_rows(2, [[12, 19], [10, 21], [9, 22], [8, 23], [8, 23], [8, 23], [8, 23]])
	_fill(c, 0, 1)
	# the vents, and a stripe in the bike's own color round the rim
	if _side:
		for v: Array in [[12, 4, 4], [17, 3, 4], [17, 5, 5], [12, 6, 4]]:
			_line(v[0], v[1], v[2], 1, c, -3)
		_line(10, 8, 14, 1, trim, 0)
		_line(16, 9, 1, 8, _base("47464d"))
		_line(15, 17, 1, 3, _base("47464d"))
	else:
		for x: int in [11, 15, 19]:
			_line(x, 3 if x == 15 else 4, 2, 4 if x == 15 else 3, c, -3)
		_line(8, 8, 16, 1, trim, 0)
		if not _back:
			for x: int in [9, 22]:
				_line(x, 9, 1, 8, _base("47464d"))
	_line(13 if not _side else 13, 2, 3, 1, c, 1)
