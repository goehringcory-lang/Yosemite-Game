class_name RaftCrew
extends RefCounted
## The people in a raft: sat up on its side tubes in life jackets, paddles in
## their hands. Their sheet is put together from the same look their walking
## sheet is (FigurePainter32), with the paddle over it, so whatever you're
## wearing comes along.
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

## The tops and legs baked for these poses (tools/blender/raft/crew.py): on the
## left side of a raft, then on the right.
const KIT := "res://assets/sprites/raft/crew_kit/"
## The joints they were posed by, and where the paddle goes (its first line
## says how to read it).
const TABLES := "res://data/raft/crew_poses.json"
## How far the body comes down to sit on the tube.
const BENCH := 4

static var _strokes: Dictionary


## Paints the sheet for someone with [param look] (the painters' own keys)
## paddling on [param side] of the raft.
static func paint(look: Dictionary, side: Seat, jacket := JACKET) -> Image:
	var sat := look.duplicate()
	for left_ashore: String in ["carry", "pack"]:
		sat.erase(left_ashore)
	sat["pack_color"] = jacket
	var figures := FigurePainter32.paint_posed(sat, KIT, range(POSES.size()).map(func(i: int) -> Array:
		return [i + POSES.size() * int(side), 0, Vector2i(0, BENCH), Vector2i(1, BENCH)]), "life_jacket")
	if _strokes.is_empty():
		_strokes = (JSON.parse_string(FileAccess.get_file_as_string(TABLES)) as Dictionary).raft
	var out := Image.create_empty(FRAME.x * POSES.size(), FRAME.y * 4, false, Image.FORMAT_RGBA8)
	for column in POSES.size():
		var stroke: Dictionary = _strokes.get(POSES[column], {})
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
	var drop := Vector2(1.0 if sideways else 0.0, BENCH)
	var hold: Array = stroke.front
	if sideways:
		hold = stroke.far if far else stroke.near
	else:
		# facing you their left is on the picture's right; from behind, its left
		mirrored = (facing == FigurePainter32.Facing.UP) != (side == Seat.STARBOARD)
	var place := func(p: Array) -> Vector2:
		var q := Vector2(p[0], p[1]) + drop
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
		var hand := Vector2i((place.call(arm[0]) as Vector2).lerp(place.call(arm[1]), 0.92).round()) - FIGURE_AT
		if _off_shaft(Vector2(hand + FIGURE_AT), grip, tip) > 3.0:
			continue
		for y in range(hand.y - 1, hand.y + 2):
			for x in range(hand.x - 1, hand.x + 2):
				if whole.has_point(Vector2i(x, y)) and figure.get_pixel(x, y).a > 0.0:
					out.set_pixelv(at + FIGURE_AT + Vector2i(x, y), figure.get_pixel(x, y))


static func _off_shaft(p: Vector2, grip: Vector2, tip: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, grip, tip))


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
