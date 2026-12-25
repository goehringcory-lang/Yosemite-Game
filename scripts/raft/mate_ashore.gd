class_name MateAshore
extends Node2D
## Whoever came down the river with you, out on the sand at the landing while
## you and Rory talk. Then they walk off up the beach.

const PACE := 62.0
const GONE_IN := 1.9

var _sheet: Texture2D
var _sprite := Sprite2D.new()
var _facing := Vector2i.RIGHT
var _time := randf() * 3.0
var _going := -1.0


func _init(who: CharacterData, at: Vector2) -> void:
	name = "MateAshore"
	position = at
	_sheet = who.sprite_sheet
	CharacterSheet.setup(_sprite, _sheet)
	_sprite.offset = Vector2(0, -22)
	add_child(_sprite)
	add_child(SmoothMotion.new())


func _physics_process(delta: float) -> void:
	_time += delta
	var column: int = CharacterSheet.Col.BREATHE if fposmod(_time, 2.6) < 1.1 else CharacterSheet.Col.STAND
	if _going >= 0.0:
		_going += delta
		position += Vector2(PACE * 0.8, PACE * 0.45) * delta
		modulate.a = clampf((GONE_IN - _going) / 0.6, 0.0, 1.0)
		column = CharacterSheet.walk_col(_sheet, _going * Player.WALK_FPS * 0.5)
		if _going > GONE_IN:
			queue_free()
	elif CharacterSheet.blinking(_time, 5):
		column = CharacterSheet.Col.BLINK
	_sprite.frame = CharacterSheet.frame(_sheet, _facing, column)


## Off they go.
func leave() -> void:
	_going = maxf(_going, 0.0)


func _draw() -> void:
	GroundShadow.draw_under(self)
