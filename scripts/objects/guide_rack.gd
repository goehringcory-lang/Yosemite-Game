class_name GuideRack
extends StaticBody2D
## A rack of the free Yosemite Guide (ParkGuide), the park's seasonal
## newspaper, standing beside a bulletin board (Camp 4, Tuolumne Meadows and
## Wawona). Interact to take this season's issue and read it (GuideView).
## While an issue is still unread a paper sticks up out of the top.
##
## The racks aren't in the area scenes: attach() puts one down beside each
## bulletin board when its area is set up.

## Which side of its board a rack stands on, and how far (pixels).
const BESIDE := Vector2(-36, 8)
const SIZE := Vector2(16, 26)
const BOX := Color("5a3a22")
const OUTLINE := Color("2a1a10")
const BOX_DARK := Color("3c2614")
const BOX_LIGHT := Color("7d5634")
const PAPER := Color("efe6cf")
const INK := Color("3a2f26")

var _busy := false
var _hitbox: Area2D


## Puts a rack beside every bulletin board in [param region] that hasn't one.
static func attach(region: Node) -> void:
	if region == null or not is_instance_valid(region):
		return
	for board: Node in region.find_children("*", "StaticBody2D", true, false):
		if not board is BulletinBoard or not Calendar.BOARDS.has(str(board.name)):
			continue
		var parent := board.get_parent()
		var rack_name := "GuideRack_" + str(board.name)
		if parent.has_node(rack_name):
			continue
		var rack := GuideRack.new()
		rack.name = rack_name
		rack.position = (board as Node2D).position + BESIDE
		parent.add_child(rack)


func _ready() -> void:
	add_to_group("guide_racks")
	collision_layer = 1
	collision_mask = 0
	var body := CollisionShape2D.new()
	body.name = "Collision"
	var body_shape := RectangleShape2D.new()
	body_shape.size = Vector2(SIZE.x, 4)
	body.shape = body_shape
	body.position = Vector2(0, -2)
	add_child(body)
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 4
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	var reach := CollisionShape2D.new()
	reach.name = "Shape"
	var reach_shape := RectangleShape2D.new()
	reach_shape.size = Vector2(28, 40)
	reach.shape = reach_shape
	reach.position = Vector2(0, -14)
	_hitbox.add_child(reach)
	add_child(_hitbox)
	Calendar.changed.connect(queue_redraw)
	GameClock.day_started.connect(queue_redraw.unbind(3))


func get_prompt() -> String:
	return "Take a Yosemite Guide" if ParkGuide.new_issue_waiting() else "Read: Yosemite Guide"


func interact(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var paper := ParkGuide.read()
	queue_redraw()
	var view := GuideView.open(player, paper)
	await view.closed
	_busy = false


func _draw() -> void:
	var w := SIZE.x
	var h := SIZE.y
	var left := -floorf(w / 2.0)
	# shadow and legs
	draw_rect(Rect2(left - 1, -2, w + 3, 3), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(left + 1, -5, 2, 5), BOX_DARK)
	draw_rect(Rect2(left + w - 3, -5, 2, 5), BOX_DARK)
	# the box: a dark outline, the body, a lighter lid and a shaded side
	var top := -h
	var body := h - 5
	draw_rect(Rect2(left - 1, top - 1, w + 2, body + 2), OUTLINE)
	draw_rect(Rect2(left, top, w, body), BOX)
	draw_rect(Rect2(left, top, w, 3), BOX_LIGHT)
	draw_rect(Rect2(left + w - 2, top + 3, 2, body - 3), BOX_DARK)
	# the window on the front, with the paper behind it
	draw_rect(Rect2(left + 2, top + 5, w - 5, 10), OUTLINE)
	draw_rect(Rect2(left + 3, top + 6, w - 7, 8), PAPER)
	draw_rect(Rect2(left + 4, top + 7, w - 9, 2), INK)
	draw_rect(Rect2(left + 4, top + 10, 3, 1), Color(INK, 0.55))
	draw_rect(Rect2(left + 8, top + 10, w - 13, 1), Color(INK, 0.55))
	draw_rect(Rect2(left + 4, top + 12, w - 9, 1), Color(INK, 0.55))
	# a handle under the window
	draw_rect(Rect2(left + 5, top + 17, w - 11, 2), BOX_DARK)
	# a new issue sticks up out of the top until it's read
	if ParkGuide.new_issue_waiting():
		draw_rect(Rect2(left + 2, top - 6, w - 5, 6), OUTLINE)
		draw_rect(Rect2(left + 3, top - 5, w - 7, 5), PAPER)
		draw_rect(Rect2(left + 4, top - 4, w - 9, 1), INK)
