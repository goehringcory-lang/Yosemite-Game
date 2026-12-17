class_name PatrolBoard
extends InfoSign
## A sign that goes up once Hodges's blaze line is done (Blazes.BOARDS) and
## stays: the board she had lettered for the ranger station, naming the units
## that patrolled the park before there were rangers, and the one at Wawona
## for the 9th Cavalry's arboretum of 1904. Before then it isn't there.
## It draws from the park's own sign art, so no region scene is edited.

const ART := preload("res://assets/sprites/info_sign.png")

## The quest that puts it up.
var after_quest := ""

var _hitbox: Area2D
var _body: CollisionShape2D


## A board for [param entry] (a Blazes.BOARDS entry), placed and named.
static func make(entry: Dictionary) -> PatrolBoard:
	var board := PatrolBoard.new()
	board.name = str(entry.name)
	board.position = entry.pos
	board.title = str(entry.title)
	board.text = str(entry.text)
	board.after_quest = str(entry.get("after", Blazes.PATROL))
	return board


func _ready() -> void:
	collision_mask = 0
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = ART
	sprite.offset = Vector2(0, -ART.get_height() / 2.0)
	add_child(sprite)
	_body = CollisionShape2D.new()
	_body.name = "Collision"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(ART.get_width(), 8)
	_body.shape = rect
	_body.position = Vector2(0, -4)
	add_child(_body)
	_hitbox = Area2D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 4
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var hit := RectangleShape2D.new()
	hit.size = Vector2(maxf(28.0, ART.get_width()), 28)
	shape.shape = hit
	shape.position = Vector2(0, -14)
	_hitbox.add_child(shape)
	add_child(_hitbox)
	QuestLog.changed.connect(_refresh)
	_refresh()


## Up once its quest is done.
func is_up() -> bool:
	return QuestLog.is_completed(after_quest)


func _refresh() -> void:
	var up := is_up()
	visible = up
	if _hitbox:
		_hitbox.set_deferred("monitorable", up)
	if _body:
		_body.set_deferred("disabled", not up)
