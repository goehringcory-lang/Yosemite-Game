class_name SurveyKitchen
extends StaticBody2D
## The U.S. Geological Survey's camp kitchen at Ostrander Lake, drawn in
## pixels in the sprites' style (shaded from the upper left, a dark rim): a
## canvas cook fly on two poles, the plank table under it laid with a white
## cloth, two kitchen boxes that came up on a mule, a washtub, and the day's
## linen drying on a line. The stove stands beside it (SurveyStove). Look at
## it to read about it. Nothing here is documented in detail: Tie Sing's kit
## is invented (see TieSingKitchen and docs/CAST.md).

const RIM := Color("2a1b14")
const CANVAS := Color("d8ccaa")
const CANVAS_LIT := Color("ece2c4")
const CANVAS_DARK := Color("a89a78")
const POLE := Color("6b4829")
const POLE_LIT := Color("92693d")
const PLANK := Color("8a6a44")
const PLANK_DARK := Color("5e4630")
const LINEN := Color("f0ece0")
const LINEN_SHADE := Color("d4cebe")
const BOX := Color("7a5a3a")
const BOX_LIT := Color("9a7a52")
const STRAP := Color("3e2c1e")
const TIN := Color("8a8a90")
const TIN_LIT := Color("b4b4b8")

const TEXT_IN_SEASON := "The Survey's kitchen: a canvas fly on two poles, a plank table with a white cloth on it, and two pine kitchen boxes stenciled U.S.G.S. that came up on a mule. Everything has a place, and everything is in it."
const TEXT_WINTER := "The Survey's kitchen, struck for the winter: the fly folded, the boxes lashed shut under a tarp, and snow over all of it."
const TEXT_YOURS := "The Survey's kitchen, left standing for you: the fly, the plank table, the kitchen boxes and the stove. A card is tacked to the pole: \"Every tin that came up on a mule goes down on one. T.S.\""


func _ready() -> void:
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(120, 20)
	shape.shape = rect
	shape.position = Vector2(0, -10)
	add_child(shape)
	var hitbox := Area2D.new()
	hitbox.name = "Hitbox"
	hitbox.collision_layer = 4
	hitbox.collision_mask = 0
	hitbox.monitoring = false
	var hit := CollisionShape2D.new()
	var hit_rect := RectangleShape2D.new()
	hit_rect.size = Vector2(130, 44)
	hit.shape = hit_rect
	hit.position = Vector2(0, -20)
	hitbox.add_child(hit)
	add_child(hitbox)
	GameClock.day_started.connect(queue_redraw.unbind(3))


func get_prompt() -> String:
	return "Look at the Survey's kitchen"


func interact(player: Player) -> void:
	var text := TEXT_IN_SEASON
	if GameClock.season == GameClock.Season.WINTER:
		text = TEXT_WINTER
	elif QuestLog.is_completed(TieSingKitchen.LINEN_QUEST):
		text = TEXT_YOURS
	DialogueBox.say_to(player, [{"speaker": "", "text": text}])


func _px(x: float, y: float, w: float, h: float, color: Color) -> void:
	# 16 px art grid, drawn at 2x like the other pixel-drawn props.
	draw_rect(Rect2(x * 2.0, y * 2.0, w * 2.0, h * 2.0), color)


func _draw() -> void:
	if GameClock.season == GameClock.Season.WINTER:
		_draw_struck()
		return
	# the two poles of the fly
	for x in [-30, 28]:
		_px(x - 1, -30, 3, 31, RIM)
		_px(x, -29, 1, 30, POLE_LIT)
		_px(x + 1, -29, 1, 30, POLE)
	# the fly: a canvas roof sloping back, its front edge scalloped
	_px(-33, -33, 66, 9, RIM)
	_px(-32, -32, 64, 7, CANVAS)
	_px(-32, -32, 64, 2, CANVAS_LIT)
	_px(-32, -27, 64, 2, CANVAS_DARK)
	for x in range(-32, 32, 8):
		_px(x + 2, -25, 4, 1, CANVAS_DARK)
	# the guy lines out to the ground
	_px(-36, -28, 1, 1, RIM)
	_px(-38, -24, 1, 1, RIM)
	_px(-40, -20, 1, 1, RIM)
	_px(35, -28, 1, 1, RIM)
	_px(37, -24, 1, 1, RIM)
	_px(39, -20, 1, 1, RIM)
	# the plank table under it, laid with a white cloth that hangs over
	_px(-20, -13, 30, 7, RIM)
	_px(-19, -12, 28, 3, LINEN)
	_px(-19, -12, 28, 1, Color.WHITE)
	_px(-19, -9, 28, 2, LINEN_SHADE)
	_px(-18, -6, 2, 6, RIM)
	_px(6, -6, 2, 6, RIM)
	_px(-17, -6, 1, 5, PLANK)
	_px(7, -6, 1, 5, PLANK)
	# tin plates and cups laid out
	for x in [-16, -9, -2, 5]:
		_px(x, -12, 3, 1, TIN_LIT)
	# two kitchen boxes stacked at the right, strapped, U.S.G.S. on the front
	_px(13, -15, 14, 16, RIM)
	_px(14, -14, 12, 6, BOX)
	_px(14, -14, 12, 1, BOX_LIT)
	_px(14, -7, 12, 7, BOX)
	_px(14, -7, 12, 1, BOX_LIT)
	_px(14, -8, 12, 1, PLANK_DARK)
	_px(19, -14, 1, 14, STRAP)
	_px(16, -4, 2, 1, LINEN)
	_px(21, -4, 3, 1, LINEN)
	# a washtub at the left with a scrub board in it
	_px(-29, -7, 9, 7, RIM)
	_px(-28, -6, 7, 5, TIN)
	_px(-28, -6, 7, 1, TIN_LIT)
	_px(-26, -9, 3, 4, PLANK)
	# the day's linen on a line between the pole and a tree beyond
	_px(-30, -23, 1, 1, RIM)
	_px(-44, -23, 14, 1, Color("6a6a6a"))
	_px(-43, -22, 5, 5, LINEN)
	_px(-37, -22, 5, 4, LINEN)
	_px(-43, -18, 5, 1, LINEN_SHADE)


## Winter: the boxes under a tarp in the snow, the poles lying across them.
func _draw_struck() -> void:
	_px(-16, -9, 34, 10, RIM)
	_px(-15, -8, 32, 8, Color("6a7a5a"))
	_px(-15, -8, 32, 2, Color("e8eef2"))
	_px(-20, -2, 42, 2, POLE)
