class_name Fingerpost
extends Node2D
## A trail-junction signpost beside an area's ways out: a post with one arm
## board for each trail or road that leaves near it, pointing the way. Walk
## up to it and the sign's plate shows on screen (SignPlate): each way's
## name, where it goes, and how far.
##
## Fingerposts.place puts them down when an area loads; nothing is saved. A
## post beside a sign that's already there (a trailhead signpost, a kiosk, an
## interpretive sign) draws nothing of its own and lends that sign its plate.

## Arms, nearest first: {dir (Vector2, unit), to (region id), name, trail,
## miles, closed, drive}.
var arms: Array[Dictionary] = []
## True when the post stands in for a sign already here and draws nothing.
var borrowed := false

const OUTLINE := Color("2a1b14")
const BOARD := Color("b0925f")
const BOARD_LIGHT := Color("d6bd88")
const BOARD_SHADE := Color("92693d")
const POST := Color("6b4829")
const POST_LIGHT := Color("92693d")
const LINE := Color("47301f")
const SHADOW := Color(0.08, 0.05, 0.03, 0.35)
## How tall the post stands, and how far apart its boards are, in pixels.
const HEIGHT := 30
const STEP := 7


func _ready() -> void:
	add_to_group("fingerposts")
	z_as_relative = true


func _draw() -> void:
	if borrowed:
		return
	draw_set_transform(Vector2.ZERO)
	# shadow, post
	draw_rect(Rect2(-5, -1, 11, 2), SHADOW)
	draw_rect(Rect2(-2, -HEIGHT, 4, HEIGHT), OUTLINE)
	draw_rect(Rect2(-1, -HEIGHT + 1, 2, HEIGHT - 1), POST)
	draw_rect(Rect2(-1, -HEIGHT + 1, 1, HEIGHT - 1), POST_LIGHT)
	var shown := mini(arms.size(), 3)
	for i in shown:
		var arm: Dictionary = arms[i]
		var dir: Vector2 = arm.dir
		var y := -HEIGHT + 3 + i * STEP
		var right := dir.x >= 0.0 if absf(dir.x) > 0.2 else (i % 2 == 0)
		_board(Vector2(0, y), right, absf(dir.y) > 0.8 and dir.y < 0.0)
	# a cap on top
	draw_rect(Rect2(-3, -HEIGHT - 2, 6, 3), OUTLINE)
	draw_rect(Rect2(-2, -HEIGHT - 1, 4, 1), POST_LIGHT)


## One arm board, 15 x 5, its point toward [param right] (or up, for a way
## straight ahead into the distance).
func _board(at: Vector2, right: bool, up: bool) -> void:
	var w := 15.0
	var x0 := at.x - 3.0 if right else at.x - w + 3.0
	var rect := Rect2(x0, at.y, w, 5)
	draw_rect(rect.grow(1.0), OUTLINE)
	draw_rect(rect, BOARD)
	draw_rect(Rect2(rect.position, Vector2(w, 1)), BOARD_LIGHT)
	draw_rect(Rect2(rect.position + Vector2(0, 4), Vector2(w, 1)), BOARD_SHADE)
	# the pointed end
	var tip_x := rect.end.x if right else rect.position.x
	var s := 1.0 if right else -1.0
	draw_colored_polygon(PackedVector2Array([Vector2(tip_x, at.y - 1), Vector2(tip_x + s * 4, at.y + 2.5), Vector2(tip_x, at.y + 6)]), OUTLINE)
	draw_colored_polygon(PackedVector2Array([Vector2(tip_x, at.y), Vector2(tip_x + s * 3, at.y + 2.5), Vector2(tip_x, at.y + 5)]), BOARD)
	# carved letters
	for k in 3:
		draw_rect(Rect2(x0 + 3 + k * 4, at.y + 2, 3, 1), LINE)
	if up:
		draw_rect(Rect2(at.x - 1, at.y - 3, 2, 2), LINE)


## The post's plate title: the first arm's place, or "Trail junction".
func title() -> String:
	return "Trail junction" if arms.size() > 1 else "Trail"
