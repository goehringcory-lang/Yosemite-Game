class_name RaftCrew
extends RefCounted
## The people in a raft: sat up on its side tubes in life jackets, paddles in
## their hands. Their sheet is painted from the same look their walking sheet
## is (FigurePainter32), with the paddle over it, so whatever you're wearing
## comes along.
##
## A sheet is FRAME px frames: a column for each of POSES, a row for each way
## they can face (FigurePainter32.Facing's order). A paddler keeps to the side of
## the raft they sit on, so a left-hander's sheet is not a right-hander's.

enum Pose { REST, CATCH, PULL, EXIT, WAVE_A, WAVE_B, POINT, CHEER }
enum Seat { PORT, STARBOARD }

const POSES := ["raft_rest", "raft_catch", "raft_pull", "raft_exit", "wave_a", "wave_b", "raft_point", "arms_up"]
const FRAME := Vector2i(68, 76)
## Where the painter's own 32x48 frame lies in one of these.
const FIGURE_AT := Vector2i(18, 10)
## The middle of the seat of their pants, in a frame: it goes on the tube.
const SAT_AT := Vector2i(34, 49)

const JACKET := "e2b23a"
const SHAFT := Color("b87a3e")
const SHAFT_LIT := Color("dea05a")
const SHAFT_INK := Color("4a2a1c")
const BLADE := Color("e0b040")
const BLADE_LIT := Color("f4d670")
const BLADE_DARK := Color("a87824")
const INK := Color("2a1c26")

## The shoulders the painter draws arms from: facing you, and from the side.
const S := Vector2(8.6, 24.6)
const SR := Vector2(22.4, 24.6)
const SS := Vector2(16.8, 25)

## Each stroke's hands. For a paddler on the raft's port (their left) side:
## "front" is facing you, [the arm on the picture's left, the right one, the
## paddle's grip, its blade's tip]; "near" and "far" are facing left with the
## paddle on the side toward you or away, [near arm, far arm, grip, tip].
const STROKES := {
	"raft_rest": {
		"front": [[S, Vector2(7.6, 28.6), Vector2(12.4, 31)], [SR, Vector2(24, 28.6), Vector2(22, 30.6)], Vector2(9, 31.4), Vector2(38, 33)],
		"near": [[SS, Vector2(16, 29), Vector2(11, 31)], [SS, Vector2(13, 28.4), Vector2(9, 29.4)], Vector2(11.6, 29), Vector2(9, 49)],
		"far": [[SS, Vector2(16, 29), Vector2(11, 31)], [SS, Vector2(12.4, 28.4), Vector2(8.6, 29.4)], Vector2(12, 32.4), Vector2(3, 24)],
	},
	"raft_catch": {
		"front": [[S, Vector2(9.4, 22.6), Vector2(18.6, 21.6)], [SR, Vector2(25.4, 27.6), Vector2(24.6, 31)], Vector2(18.6, 20.6), Vector2(34, 52)],
		"near": [[SS, Vector2(13, 28), Vector2(7, 30)], [SS, Vector2(12, 23), Vector2(8, 20)], Vector2(8.2, 19), Vector2(4, 53)],
		"far": [[SS, Vector2(12, 24), Vector2(7.6, 21)], [SS, Vector2(12, 28), Vector2(6.4, 28)], Vector2(7.8, 20), Vector2(2, 43)],
	},
	"raft_pull": {
		"front": [[S, Vector2(9.4, 22), Vector2(18.6, 19.6)], [SR, Vector2(26, 27), Vector2(25.6, 29)], Vector2(18.6, 18.6), Vector2(38, 48)],
		"near": [[SS, Vector2(16, 29.4), Vector2(12, 31.6)], [SS, Vector2(12.4, 23.4), Vector2(9, 21)], Vector2(9, 20), Vector2(15.6, 54)],
		"far": [[SS, Vector2(12.4, 24.4), Vector2(8.6, 22)], [SS, Vector2(13, 28.4), Vector2(9.4, 29.4)], Vector2(8.6, 21), Vector2(11, 44)],
	},
	"raft_exit": {
		"front": [[S, Vector2(9, 23.6), Vector2(17.4, 22)], [SR, Vector2(26, 26), Vector2(26.4, 26.6)], Vector2(16.4, 21), Vector2(43, 41)],
		"near": [[SS, Vector2(20, 28.4), Vector2(18.6, 31)], [SS, Vector2(13.6, 26), Vector2(11, 24.6)], Vector2(10.4, 23.6), Vector2(32, 49)],
		"far": [[SS, Vector2(14, 26.4), Vector2(10.4, 24.6)], [SS, Vector2(19, 28), Vector2(17, 30)], Vector2(10, 23.6), Vector2(27, 42)],
	},
	"raft_point": {
		"front": [[S, Vector2(5, 22.6), Vector2(1.6, 18.6)], [SR, Vector2(24, 28.6), Vector2(22, 30.6)], Vector2(9, 31.4), Vector2(38, 33)],
		"near": [[SS, Vector2(16, 29), Vector2(11, 31)], [SS, Vector2(10.4, 22.6), Vector2(3.6, 18.4)], Vector2(11.6, 29), Vector2(9, 49)],
		"far": [[SS, Vector2(10.6, 23), Vector2(4, 18.4)], [SS, Vector2(12.4, 28.4), Vector2(8.6, 29.4)], Vector2(12, 32.4), Vector2(3, 24)],
	},
}


## Paints the sheet for someone with [param look] (the painters' own keys)
## paddling on [param side] of the raft.
static func paint(look: Dictionary, side: Seat, jacket := JACKET) -> Image:
	var sat := look.duplicate()
	for left_ashore: String in ["carry", "pack"]:
		sat.erase(left_ashore)
	sat["bench"] = true
	sat["life_jacket"] = jacket
	var arms := {}
	for pose: String in STROKES:
		var stroke: Dictionary = STROKES[pose]
		var front: Array = [stroke.front[0], stroke.front[1]]
		if side == Seat.STARBOARD:
			front = [_flip_arm(front[1]), _flip_arm(front[0])]
		var near: Array = [stroke.near[0], stroke.near[1]]
		var far: Array = [stroke.far[0], stroke.far[1]]
		arms[pose] = [front, near, far] if side == Seat.PORT else [front, far, near]
	sat["arms"] = arms
	var figures := FigurePainter32.paint_poses(sat, POSES.map(func(pose: String) -> Array: return [pose, 0]))
	var out := Image.create_empty(FRAME.x * POSES.size(), FRAME.y * 4, false, Image.FORMAT_RGBA8)
	for column in POSES.size():
		var stroke: Dictionary = STROKES.get(POSES[column], {})
		for facing in 4:
			var figure := figures.get_region(Rect2i(column * FigurePainter32.FW, facing * FigurePainter32.FH, FigurePainter32.FW, FigurePainter32.FH))
			var at := Vector2i(column, facing) * FRAME
			_frame(out, at, figure, stroke, facing, side)
	return out


## One frame at [param at]: the figure, and the paddle in front of it or
## behind it with the hands closed round the shaft.
static func _frame(out: Image, at: Vector2i, figure: Image, stroke: Dictionary, facing: int, side: Seat) -> void:
	var whole := Rect2i(Vector2i.ZERO, figure.get_size())
	if stroke.is_empty():
		out.blend_rect(figure, whole, at + FIGURE_AT)
		return
	var sideways := facing == FigurePainter32.Facing.LEFT or facing == FigurePainter32.Facing.RIGHT
	var mirrored := facing == FigurePainter32.Facing.RIGHT
	var far := (facing == FigurePainter32.Facing.LEFT) == (side == Seat.STARBOARD)
	var drop := Vector2(1.0 if sideways else 0.0, FigurePainter32.BENCH)
	var hold: Array = stroke.front
	if sideways:
		hold = stroke.far if far else stroke.near
	else:
		# facing you their left is on the picture's right; from behind, its left
		mirrored = (facing == FigurePainter32.Facing.UP) != (side == Seat.STARBOARD)
	var place := func(p: Vector2) -> Vector2:
		var q := p + drop
		if mirrored:
			q.x = FigurePainter32.LAST - q.x
		return q + Vector2(FIGURE_AT)
	var grip: Vector2 = place.call(hold[2])
	var tip: Vector2 = place.call(hold[3])
	var behind := facing == FigurePainter32.Facing.UP or sideways and far
	if behind:
		_paddle(out, at, grip, tip)
		out.blend_rect(figure, whole, at + FIGURE_AT)
		return
	out.blend_rect(figure, whole, at + FIGURE_AT)
	_paddle(out, at, grip, tip)
	# the fists over the shaft
	for arm: Array in [hold[0], hold[1]]:
		var hand := Vector2i((place.call(arm[2]) as Vector2).round()) - FIGURE_AT
		if _off_shaft(Vector2(hand + FIGURE_AT), grip, tip) > 3.0:
			continue
		for y in range(hand.y - 1, hand.y + 2):
			for x in range(hand.x - 1, hand.x + 2):
				if whole.has_point(Vector2i(x, y)) and figure.get_pixel(x, y).a > 0.0:
					out.set_pixelv(at + FIGURE_AT + Vector2i(x, y), figure.get_pixel(x, y))


static func _off_shaft(p: Vector2, grip: Vector2, tip: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, grip, tip))


static func _flip_arm(arm: Array) -> Array:
	return arm.map(func(p: Vector2) -> Vector2: return Vector2(FigurePainter32.LAST - p.x, p.y))


## A paddle from [param grip] to [param tip] in the frame at [param at]: a
## wooden shaft and grip, a yellow blade, an ink line round it all.
static func _paddle(out: Image, at: Vector2i, grip: Vector2, tip: Vector2) -> void:
	var along := (tip - grip).normalized()
	var across := along.orthogonal()
	var length := grip.distance_to(tip)
	var blade := minf(11.0, length * 0.36)
	var paint := {}
	for i in ceili(length * 2.0) + 1:
		var d := i * 0.5
		var p := grip + along * minf(d, length)
		var left := length - d
		if left < blade:
			# a rounded blade, lit along one edge
			var half := 2.6 * minf(1.0, minf((blade - left) / 3.0 + 0.35, left / 2.5 + 0.45))
			for k in range(-6, 7):
				var off := k * 0.5
				if absf(off) <= half:
					var tone := BLADE
					if off < -half + 1.1:
						tone = BLADE_LIT
					elif off > half - 0.8:
						tone = BLADE_DARK
					paint[Vector2i((p + across * off).round())] = tone
		else:
			paint[Vector2i(p.round())] = SHAFT_LIT if i % 7 < 3 else SHAFT
			if d < 2.0:
				paint[Vector2i((p + across * 1.0).round())] = SHAFT
				paint[Vector2i((p - across * 1.0).round())] = SHAFT_LIT
	var box := Rect2i(Vector2i.ZERO, FRAME)
	for q: Vector2i in paint:
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var edge: Vector2i = q + step
			if not paint.has(edge) and box.has_point(edge):
				out.set_pixelv(at + edge, SHAFT_INK if (paint[q] as Color) in [SHAFT, SHAFT_LIT] else INK)
	for q: Vector2i in paint:
		if box.has_point(q):
			out.set_pixelv(at + q, paint[q])


## Where in a sheet the frame for [param pose] facing [param facing] is.
static func region(pose: Pose, facing: int) -> Rect2:
	return Rect2(pose * FRAME.x, facing * FRAME.y, FRAME.x, FRAME.y)
