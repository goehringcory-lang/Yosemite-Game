class_name PlaneTable
extends Node2D
## François Matthes's plane table on its tripod, a drawing board with the
## alidade on it, set up on the rim while a quest is on one step (like an
## NPC's only_on_step: "quest_id:step index"). Drawn in pixels in the sprites'
## style. Matthes really mapped Yosemite Valley this way for the U.S.
## Geological Survey in 1905 and 1906; this spot is invented.

@export var only_on_step := ""

const RIM := Color("2a1b14")
const WOOD := Color("8a6a44")
const WOOD_LIT := Color("b08a5a")
const SHEET := Color("f0ece0")
const BRASS := Color("c8a050")
const INK := Color("5a5a70")


func _ready() -> void:
	QuestLog.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = only_on_step == "" or NPC._on_step(only_on_step)


func _px(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x * 2.0, y * 2.0, w * 2.0, h * 2.0), color)


func _draw() -> void:
	# three legs
	for leg: Array in [[-6, 1], [5, 1], [0, 2]]:
		_px(leg[0] - 1, -12, 2, 12 + leg[1], RIM)
		_px(leg[0] - 1, -12, 1, 11 + leg[1], WOOD_LIT)
	# the board, the sheet on it, a pencilled contour and the alidade
	_px(-9, -16, 19, 5, RIM)
	_px(-8, -15, 17, 3, WOOD)
	_px(-7, -16, 15, 2, SHEET)
	_px(-5, -16, 6, 1, INK)
	_px(2, -15, 4, 1, INK)
	_px(-3, -18, 9, 2, RIM)
	_px(-2, -18, 7, 1, BRASS)
