class_name CabinPorch
extends Node2D
## The front of your cabin's porch (once George Anderson builds it): the
## posts up to the eave and the rail along the deck's edge, with a gap for
## the steps. It stands at the deck's front edge, apart from Cabin, so you're
## drawn behind it when you're up on the porch and can't walk through the
## rail.

## From the middle of the cabin's front wall (Cabin.POS).
const AT := Vector2(0, 15)
## The rail's two spans, either side of the steps (x from, x to).
const SPANS := [Vector2(-90, -20), Vector2(20, 90)]

var _body: StaticBody2D


static func make() -> CabinPorch:
	var node := CabinPorch.new()
	node.name = "CabinPorch"
	node.position = Cabin.POS + AT
	return node


func _ready() -> void:
	_body = StaticBody2D.new()
	_body.name = "Body"
	_body.collision_mask = 0
	for span: Vector2 in SPANS:
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(span.y - span.x, 4)
		shape.shape = box
		shape.position = Vector2((span.x + span.y) / 2.0, -2)
		_body.add_child(shape)
	add_child(_body)
	Camp.changed.connect(_refresh)
	QuestLog.changed.connect(_refresh)
	GameClock.day_started.connect(_on_day_started)
	_refresh()


func _on_day_started(_day: int, _season: int, _year: int) -> void:
	queue_redraw()


func _refresh() -> void:
	var shown := Camp.has("porch")
	visible = shown
	queue_redraw()
	for child in _body.get_children():
		(child as CollisionShape2D).set_deferred("disabled", not shown)


func _draw() -> void:
	# posts holding up the eave, and the rail with its balusters
	draw_texture(Cabin.art("porch_front", Cabin.snowed_in()), Vector2(-94, -80))
	# the nameplate hangs from the eave, in front of the posts
	if Camp.has("register_stand"):
		draw_texture(Cabin.art("nameplate"), Cabin.POS + Cabin.AT.nameplate - position)
