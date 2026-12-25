class_name BikeFrames
extends RefCounted
## The pictures of you riding, painted from your look (PlayerLook) the first
## time each is wanted, a few milliseconds apiece, and kept. BikeRide has the
## rest painted ahead ([method paint_ahead]), one every few ticks, so a turn
## you haven't made yet doesn't cost anything when you make it.
##
##   var frames := BikeFrames.of(PlayerLook.look(), BikePainter.SHARE)
##   texture.update(frames.picture(way, "pedal", 3, 1, false))

## Poses with a picture for each turn of the pedals, and those with one.
const TURNING := ["pedal", "push"]
const STILL := ["stop", "stop_blink", "stop_breathe"]
## Pedals level, as they rest while you coast or stand with a foot down.
const LEVEL := 6

## The sets painted lately, newest first: you, and you before you changed.
static var _kept: Array[BikeFrames] = []

var style: Dictionary
var _rider: BikeRider
var _key := 0
var _bodies: Dictionary = {}
var _ahead: Array = []


## The pictures of [param rider_look] on a bike painted [param bike_style].
static func of(rider_look: Dictionary, bike_style: Dictionary) -> BikeFrames:
	var key := hash([rider_look, bike_style])
	for frames in _kept:
		if frames._key == key:
			return frames
	var made := BikeFrames.new()
	made.style = bike_style.duplicate(true)
	made._rider = BikeRider.new(rider_look, bike_style)
	made._key = key
	_kept.push_front(made)
	if _kept.size() > 2:
		_kept.pop_back()
	return made


## You heading [param way] (BikePainter.HEADINGS) in [param pose], the pedals
## at turn [param step] and the wheels at [param turn], [param blurred] at speed.
func picture(way: Vector2i, pose: String, step: int, turn: int, blurred: bool) -> Image:
	return BikePainter.lay_wheels(_body(way, pose, step), way, turn, blurred)


func _body(way: Vector2i, pose: String, step: int) -> Image:
	var key := "%s:%s:%d" % [way, pose, step]
	if not _bodies.has(key):
		_bodies[key] = BikePainter.frame(_rider, style, way, pose, step)
	return _bodies[key]


## Paints one picture not painted yet, those heading [param way] first. False
## once there are none left.
func paint_ahead(way: Vector2i) -> bool:
	if _ahead.is_empty() and _bodies.size() < BikePainter.HEADINGS.size() * (TURNING.size() * BikePainter.PEDAL_STEPS + STILL.size()):
		for heading in BikePainter.HEADINGS:
			for pose: String in TURNING:
				for step in BikePainter.PEDAL_STEPS:
					_ahead.append([heading, pose, step])
			for pose: String in STILL:
				_ahead.append([heading, pose, LEVEL])
	var at := -1
	for i in _ahead.size():
		if _ahead[i][0] == way:
			at = i
			break
	while not _ahead.is_empty():
		var next: Array = _ahead.pop_at(at if at >= 0 and at < _ahead.size() else 0)
		if not _bodies.has("%s:%s:%d" % next):
			_body(next[0], next[1], next[2])
			return true
	return false
