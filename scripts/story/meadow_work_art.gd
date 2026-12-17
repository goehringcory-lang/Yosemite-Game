class_name MeadowWorkArt
extends RefCounted
## How a restoration site's work spots look (WorkSpot draws the Guardian's
## Year's own kinds; it hands these to draw()). Each is drawn small and in
## place, like the rest of WorkSpot, so no map needs a rebuild:
##   "plug":      the gully's raw cut; then a low wall of rocks and sod
##                across it; grassed over once the meadow heals
##   "rut_fill":  the old stock rut; then filled and capped with sod
##   "lodgepole": a lodgepole seedling walking into the meadow; then a hole
##   "sedge":     bare bank; then a row of sedge plugs; then a sedge tussock
##   "well":      a monitoring pipe with a cap, read at first light
##   "seed":      bare dust; then raked seed; then little green shoots
## ("path", the roped-off shortcut, is WorkSpot's own.)

const DAWN_TEXT := "Water in a meadow is read at first light, before the day warms it. Camp out here tonight and read it in the morning."

const ROCK := Color("a8a296")
const ROCK_HI := Color("d2cdc2")
const ROCK_DARK := Color("6b665c")
const SOD := Color("5f8a3a")
const SOD_DARK := Color("3f6328")
const DUST := Color("b8a27a")
const MUD := Color("5a4632")
const PINE := Color("3f6a3a")
const PINE_HI := Color("5e8a4a")
const PIPE := Color("d8d4c8")


static func draw(on: Node2D, kind: String, done: bool, healed: bool) -> void:
	match kind:
		"plug":
			_plug(on, done, healed)
		"rut_fill":
			_rut(on, done, healed)
		"lodgepole":
			if not healed:
				_lodgepole(on, done)
		"sedge":
			_sedge(on, done, healed)
		"well":
			_well(on, done)
		"seed":
			_seed(on, done, healed)


static func _oval(on: Node2D, center: Vector2, size: Vector2, color: Color) -> void:
	on.draw_set_transform(center, 0.0, Vector2(1.0, size.y / size.x))
	on.draw_circle(Vector2.ZERO, size.x / 2.0, color)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _rock(on: Node2D, at: Vector2, size: Vector2) -> void:
	on.draw_rect(Rect2(at, size).grow(1), ROCK_DARK)
	on.draw_rect(Rect2(at, size), ROCK)
	on.draw_rect(Rect2(at, Vector2(size.x, 1)), ROCK_HI)


## A check dam of rock and sod across the gully (the patch draws the gully).
static func _plug(on: Node2D, done: bool, healed: bool) -> void:
	if not done:
		# the raw headcut: a crumbling lip with a pile of loose rocks beside it
		_oval(on, Vector2(0, -2), Vector2(26, 10), Color(MUD, 0.9))
		for at in [Vector2(10, -8), Vector2(14, -5), Vector2(8, -4)]:
			_rock(on, at, Vector2(4, 3))
		return
	if healed:
		_oval(on, Vector2(0, -3), Vector2(34, 10), SOD)
		for x in [-12, -6, 0, 6, 12]:
			on.draw_line(Vector2(x, -3), Vector2(x + 1, -8), SOD_DARK, 1.0)
		return
	for i in 5:
		_rock(on, Vector2(-15 + i * 6, -8 + (i % 2)), Vector2(6, 5))
	on.draw_rect(Rect2(-15, -10, 30, 2), SOD)
	on.draw_rect(Rect2(-15, -10, 30, 1), SOD.lightened(0.2))


static func _rut(on: Node2D, done: bool, healed: bool) -> void:
	if not done:
		_oval(on, Vector2(0, -2), Vector2(30, 10), Color(MUD, 0.9))
		on.draw_rect(Rect2(10, -10, 2, 10), Color("7a5634")) # a shovel stuck in the spoil
		on.draw_rect(Rect2(8, -2, 6, 3), ROCK_DARK)
		_oval(on, Vector2(-10, -6), Vector2(10, 6), DUST)
		return
	_oval(on, Vector2(0, -2), Vector2(32, 10), SOD if healed else Color(SOD, 0.75))
	if not healed:
		for x in [-10, -2, 6]:
			on.draw_rect(Rect2(x, -5, 6, 1), SOD_DARK)


static func _lodgepole(on: Node2D, done: bool) -> void:
	if done:
		_oval(on, Vector2(0, -1), Vector2(10, 5), Color(MUD, 0.7))
		return
	on.draw_line(Vector2(0, 0), Vector2(0, -16), Color("6b4a32"), 1.5)
	for y in [-14, -11, -8, -5]:
		var w: float = 2.0 + (y + 16) * 0.45
		on.draw_colored_polygon(PackedVector2Array([Vector2(0, y - 3), Vector2(-w, y + 1), Vector2(w, y + 1)]), PINE)
		on.draw_line(Vector2(-w + 1, y), Vector2(0, y - 3), PINE_HI, 1.0)


static func _sedge(on: Node2D, done: bool, healed: bool) -> void:
	if not done:
		_oval(on, Vector2(0, -2), Vector2(24, 9), Color(DUST, 0.9))
		return
	var tufts := 5 if healed else 4
	for i in tufts:
		var x := -10 + i * 5
		var tall := 8 if healed else 4
		for k in 3:
			on.draw_line(Vector2(x + k - 1, -1), Vector2(x + (k - 1) * 2, -1 - tall), SOD_DARK if k == 1 else SOD, 1.0)
		if not healed:
			_oval(on, Vector2(x, 0), Vector2(5, 2), MUD)


static func _well(on: Node2D, done: bool) -> void:
	_oval(on, Vector2(0, 0), Vector2(12, 4), Color(0, 0, 0, 0.25))
	on.draw_rect(Rect2(-2, -14, 4, 14), PIPE)
	on.draw_rect(Rect2(-2, -14, 1, 14), PIPE.lightened(0.3))
	on.draw_rect(Rect2(-3, -16, 6, 2), Color("c8322a") if not done else Color("e8c64a"))


static func _seed(on: Node2D, done: bool, healed: bool) -> void:
	if not done:
		_oval(on, Vector2(0, -2), Vector2(28, 10), DUST)
		return
	if healed:
		_oval(on, Vector2(0, -2), Vector2(28, 10), Color(SOD, 0.8))
		return
	_oval(on, Vector2(0, -2), Vector2(28, 10), Color(DUST, 0.8))
	for i in 9:
		on.draw_rect(Rect2(-11 + (i * 7) % 22, -6 + (i * 3) % 7, 1, 1), Color("6b5a3a"))
		if i % 2 == 0:
			on.draw_line(Vector2(-10 + (i * 5) % 20, -2), Vector2(-10 + (i * 5) % 20, -4), SOD, 1.0)
