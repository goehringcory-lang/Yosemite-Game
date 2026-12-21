class_name StageActor
extends Node2D
## A person as a staged scene moves them (HeartStage): their sheet, a facing,
## a walk, and whatever pose the scene holds. No routine, no collision.

var walking := false
var carrying := false
var _speaker := ""
var _sprite: Sprite2D
var _facing := Vector2i.DOWN
var _cols: Array = []
var _left := 0.0
var _speaking := 0.0
var _time := 0.0


func _init(character: CharacterData = null, speaker := "") -> void:
	_speaker = speaker
	if character:
		_sprite = Sprite2D.new()
		CharacterSheet.setup(_sprite, character.sprite_sheet)
		_sprite.offset = Vector2(0, -22)
		add_child(_sprite)


func _ready() -> void:
	add_to_group("talkers")


## The four-way facing nearest [param direction].
static func toward(direction: Vector2) -> Vector2i:
	if absf(direction.x) > absf(direction.y):
		return Vector2i.RIGHT if direction.x > 0.0 else Vector2i.LEFT
	return Vector2i.DOWN if direction.y > 0.0 else Vector2i.UP


func face(direction: Vector2) -> void:
	_facing = toward(direction)


## Holds [param cols] (cycled, for a wave) for [param seconds], or until the
## next pose when negative.
func pose(cols: Array, seconds: float) -> void:
	_cols = cols
	_left = seconds


func on_line(speaker: String, text: String, mood: String) -> void:
	if speaker != _speaker:
		return
	_speaking = clampf(text.length() * NPC.TALK_PER_LETTER, NPC.TALK_MIN, NPC.TALK_MAX)
	var kind := Emote.for_line(text, mood)
	if kind != "":
		Emote.pop(self, kind)


func _process(delta: float) -> void:
	if _sprite == null:
		return
	_time += delta
	_speaking = maxf(_speaking - delta, 0.0)
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_cols = []
	var col: int = CharacterSheet.Col.STAND
	if walking:
		var cycle: Array = CharacterSheet.HAUL_WALK if carrying else CharacterSheet.WALK
		col = cycle[int(_time / (NPC.FRAME_TIME / 2.0)) % cycle.size()]
		if not carrying:
			col = CharacterSheet.walk_col(_sprite.texture, _time / (NPC.FRAME_TIME / 2.0))
		_cols = []
	elif not _cols.is_empty():
		col = _cols[int(_time * 4.0) % _cols.size()]
	elif carrying:
		col = CharacterSheet.Col.HAUL
	elif _speaking > 0.0:
		col = CharacterSheet.Col.TALK if int(_speaking * NPC.TALK_FPS) % 2 == 0 else CharacterSheet.Col.STAND
	elif CharacterSheet.blinking(_time, hash(_speaker)):
		col = CharacterSheet.Col.BLINK
	elif CharacterSheet.breathing(_time, hash(_speaker)):
		col = CharacterSheet.Col.BREATHE
	var row := 0 if _facing == Vector2i.DOWN else (1 if _facing == Vector2i.UP else (2 if _facing == Vector2i.LEFT else 3))
	_sprite.frame = row * _sprite.hframes + CharacterSheet.column_of(_sprite.hframes, col)
