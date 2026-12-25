class_name RiverGlint
extends RiverThing
## Something somebody lost, lying on the bottom off a beach: it glints now and
## then. Duck under over it to bring it up (SwimRide), and Rory at the landing
## will be glad to have it.

## What it can be, in the order of the pictures (tools/raft/river_life_art.py).
const IDS := ["sandal", "paddle", "spoon", "sunglasses", "watch", "mitten"]

var id := ""
var _time := randf() * 3.0


func _init(what: String, where: Vector2) -> void:
	name = "Glint"
	id = what
	at = where
	z_index = -5


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_texture_rect_region(RiverLife.SHEET, Rect2(-24, -24, RiverLife.CELL.x, RiverLife.CELL.y),
			Rect2(Vector2(IDS.find(id), RiverLife.Row.LOST) * RiverLife.CELL, RiverLife.CELL), Color(0.34, 0.66, 0.70, 0.5))
	# a wink of light, then a rest
	var t := fposmod(_time, 1.9)
	if t < 0.5:
		var big := 1 + int(sin(t / 0.5 * PI) * 3.0)
		var lit := Color(1.0, 1.0, 0.94, 0.95)
		draw_rect(Rect2(4 - big, -6, big * 2 + 1, 1), lit)
		draw_rect(Rect2(4, -6 - big, 1, big * 2 + 1), lit)
