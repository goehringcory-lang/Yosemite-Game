class_name RaftSprite
extends Node2D
## A rental raft with its people in it, drawn at whichever of HEADINGS its bow
## is nearest (tools/blender/raft models the raft, RaftCrew paints the people).
## Its origin is the middle of the raft on the water.

const BACK := preload("res://assets/sprites/raft/raft_back.png")
const FRONT := preload("res://assets/sprites/raft/raft_front.png")
const HEADINGS := 32
const ACROSS := 8
const FRAME := Vector2(112, 96)
const PIVOT := Vector2(56, 52)
## The tubes the people sit on: how far out from the middle, and how high
## their tops stand on screen.
const TUBE_OUT := 12.5
const TUBE_UP := 7.0
## How far back from the middle a hat lies, and the middle of its picture.
const HAT_ASTERN := Vector2(25, 14)
const HAT_MIDDLE := Vector2(24, 26)

## Someone aboard.
class Rider:
	var sheet: Texture2D
	var seat := RaftCrew.Seat.PORT
	## How far toward the bow they sit, in px.
	var along := 0.0
	var pose := RaftCrew.Pose.REST
	## The way they're looking if it isn't ahead (FigurePainter32.Facing), or -1.
	var looking := -1
	## Rocked this many px toward the bow by a stroke.
	var lean := 0.0

	func _init(their_sheet: Texture2D, their_seat: RaftCrew.Seat, how_far := 0.0) -> void:
		sheet = their_sheet
		seat = their_seat
		along = how_far


var riders: Array[Rider] = []
## The heading shown, in steps of a HEADINGS'th of a turn.
var step := HEADINGS / 2
## Drawn a px lower or higher as the water lifts it.
var bob := 0.0
## A hat out of the river, on the floor in the stern (RiverCompany).
var hat := false
var _time := randf() * 9.0


## Shows the bow at [param heading]. It holds the step it's on until the bow is
## well past halfway to the next, so it doesn't flicker between two.
func point(heading: float) -> void:
	var at := heading / TAU * HEADINGS
	if absf(wrapf(at - step, -HEADINGS / 2.0, HEADINGS / 2.0)) < 0.62:
		return
	step = posmod(roundi(at), HEADINGS)
	queue_redraw()


## Moves it on the water as [param body] does.
func float_on(body: RaftBody, delta: float) -> void:
	point(body.heading)
	_time += delta * (0.9 + body.water.length() * 0.012)
	var up := 0.0 if body.beached else roundf(sin(_time * 1.7) * 0.6 + sin(_time * 2.9) * 0.4)
	if up != bob:
		bob = up
		queue_redraw()


## [param rider] at their paddle, in time with [param body]'s strokes, or
## resting it with [param working] false.
func row(rider: Rider, body: RaftBody, working := true) -> void:
	if not working or body.stroke < 0.0:
		pose(rider, RaftCrew.Pose.REST)
		return
	var t := body.stroke / RaftBody.PULL
	var hold := RaftCrew.Pose.REST
	var lean := 0.0
	if t < 0.36:
		hold = RaftCrew.Pose.CATCH
		lean = 1.0
	elif t < 0.72:
		hold = RaftCrew.Pose.PULL
	elif t < 1.25:
		hold = RaftCrew.Pose.EXIT
		lean = -1.0
	elif t > 1.7:
		hold = RaftCrew.Pose.CATCH
	# from behind, reaching ahead is reaching up the picture; going
	# backwards the stroke runs the other way
	var flip := body.backing != (ahead_facing() == FigurePainter32.Facing.UP)
	if flip and hold == RaftCrew.Pose.CATCH:
		hold = RaftCrew.Pose.EXIT
	elif flip and hold == RaftCrew.Pose.EXIT:
		hold = RaftCrew.Pose.CATCH
	pose(rider, hold, lean)


func pose(rider: Rider, what: RaftCrew.Pose, lean := 0.0) -> void:
	if what != rider.pose or lean != rider.lean:
		rider.pose = what
		rider.lean = lean
		queue_redraw()


## Which way the bow is drawn, on the ground.
func shown_heading() -> float:
	return step * TAU / HEADINGS


## Where [param rider] sits, on screen from the raft's middle.
func seat_at(rider: Rider) -> Vector2:
	var way := Vector2.from_angle(shown_heading())
	var out := Vector2(way.y, -way.x) * (1.0 if rider.seat == RaftCrew.Seat.PORT else -1.0)
	var on := way * (rider.along + rider.lean) + out * TUBE_OUT
	return Vector2(on.x, on.y * RaftBody.FLAT - TUBE_UP + bob)


## The way someone sitting forward in it faces.
func ahead_facing() -> int:
	var way := Vector2.from_angle(shown_heading())
	if absf(way.x) > 0.46:
		return FigurePainter32.Facing.LEFT if way.x < 0.0 else FigurePainter32.Facing.RIGHT
	return FigurePainter32.Facing.UP if way.y < 0.0 else FigurePainter32.Facing.DOWN


func _draw() -> void:
	var cell := Rect2(Vector2(step % ACROSS, step / ACROSS) * FRAME, FRAME)
	var at := Rect2(-PIVOT + Vector2(0, bob), FRAME)
	draw_texture_rect_region(BACK, at, cell)
	var astern := Vector2.from_angle(shown_heading()) * -HAT_ASTERN
	if hat and astern.y < -4.0:
		_draw_hat(astern)
	var order := riders.duplicate()
	order.sort_custom(func(a: Rider, b: Rider) -> bool: return seat_at(a).y < seat_at(b).y)
	var tube_drawn := false
	for rider: Rider in order:
		var seat := seat_at(rider)
		var near := seat.y > -TUBE_UP + bob + 3.0
		if near and not tube_drawn:
			tube_drawn = true
			draw_texture_rect_region(FRONT, at, cell)
		var facing := rider.looking if rider.looking >= 0 else ahead_facing()
		var from := RaftCrew.region(rider.pose, facing)
		draw_texture_rect_region(rider.sheet, Rect2((seat - Vector2(RaftCrew.SAT_AT)).round(), from.size), from)
	if not tube_drawn:
		draw_texture_rect_region(FRONT, at, cell)
	if hat and astern.y >= -4.0:
		_draw_hat(astern)


func _draw_hat(spot: Vector2) -> void:
	draw_texture_rect_region(RiverLife.SHEET, Rect2((spot + Vector2(0, bob) - HAT_MIDDLE).round(), RiverLife.CELL),
			Rect2(Vector2(2, RiverLife.Row.HAT) * RiverLife.CELL, RiverLife.CELL))
