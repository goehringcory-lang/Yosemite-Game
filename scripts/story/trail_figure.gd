class_name TrailFigure
extends Node2D
## Someone met out on the trail (TrailTales): a passerby for the day, or a
## trail tale's person. A tale's person who's waiting for you has a small
## tent pitched beside them and a curl of smoke from their stove, so you
## can pick them out from across a meadow. A speech mark floats over them
## while they've something to say.

const MARK_BOB := 2.0
const MARK_COLOR := Color(1.0, 0.92, 0.55)
## A trail tale's mark is a warmer gold than a passerby's, so the ones with
## a story to them stand out.
const TALE_COLOR := Color(1.0, 0.78, 0.42)
const MARK_EDGE := Color(0.24, 0.17, 0.1)
const TENT := Color(0.86, 0.5, 0.24)
const TENT_SHADE := Color(0.62, 0.32, 0.16)
const TENT_DOOR := Color(0.28, 0.17, 0.1)

## TrailTales.here_now's entry for whoever this is.
var entry: Dictionary = {}
var key := ""
## For a tale's person: how many chapters were told when they were put out,
## so once this one's told they only say goodbye.
var chapter := 0
var _sprite: Sprite2D
var _clock := 0.0
var _busy := false
var facing := Vector2i.DOWN


func setup(for_entry: Dictionary, look: CharacterData) -> void:
	entry = for_entry
	key = str(entry.key)
	name = "Trail_" + key.replace(":", "_")
	if key.begins_with("tale:"):
		chapter = TrailTales.chapters_done(key.substr(5))
	if look and look.sprite_sheet:
		_sprite = Sprite2D.new()
		CharacterSheet.setup(_sprite, look.sprite_sheet)
		_sprite.offset = Vector2(0, -22)
		add_child(_sprite)
		LitSprites.attach_sprite(_sprite)
	facing = Vector2i.UP if entry.get("kind", "") == "witness" else Vector2i.DOWN
	var hitbox := Area2D.new()
	hitbox.name = "Hitbox"
	hitbox.collision_layer = 4
	hitbox.collision_mask = 0
	hitbox.monitoring = false
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(28, 32)
	shape.shape = box
	shape.position = Vector2(0, -14)
	hitbox.add_child(shape)
	add_child(hitbox)


## True once they've nothing more for you: today's passerby talked to, or
## this chapter of a tale told (they stay till you've gone, then move on).
func is_done() -> bool:
	if key.begins_with("tale:"):
		return TrailTales.chapters_done(key.substr(5)) > chapter
	return TrailTales.is_spent(key)


func get_prompt() -> String:
	return "Talk to %s" % entry.get("who", "them")


func interact(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var was := facing
	var to := player.global_position - global_position
	facing = (Vector2i.RIGHT if to.x > 0 else Vector2i.LEFT) if absf(to.x) > absf(to.y) else (Vector2i.DOWN if to.y > 0 else Vector2i.UP)
	player.can_act = false
	var box := DialogueBox.open(player)
	if key.begins_with("tale:") and is_done():
		await box.say([{"speaker": str(entry.who), "text": TrailTales.lead_of(key.substr(5))}])
	else:
		await TrailTales.talk(box, key)
	box.close()
	player.can_act = true
	facing = was
	_busy = false
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	if _sprite:
		var col: int = CharacterSheet.Col.TALK if _busy and int(_clock * 7.0) % 2 == 0 else CharacterSheet.Col.STAND
		if not _busy and CharacterSheet.blinking(_clock, hash(name)):
			col = CharacterSheet.Col.BLINK
		_sprite.frame = CharacterSheet.frame(_sprite.texture, facing, col)
	queue_redraw()


func _draw() -> void:
	if entry.get("camped", false):
		_draw_camp(Vector2(-40, 2))
	GroundShadow.draw_under(self)
	if _busy or is_done():
		return
	var color := TALE_COLOR if key.begins_with("tale:") else MARK_COLOR
	var at := Vector2(0, -54 + sin(_clock * 3.0) * MARK_BOB).round()
	draw_rect(Rect2(at + Vector2(-8, -6), Vector2(16, 10)), MARK_EDGE)
	draw_rect(Rect2(at + Vector2(-7, -5), Vector2(14, 8)), color)
	draw_rect(Rect2(at + Vector2(-2, 4), Vector2(4, 2)), MARK_EDGE)
	draw_rect(Rect2(at + Vector2(-1, 3), Vector2(2, 2)), color)
	for x in [-4, 0, 4]:
		draw_rect(Rect2(at + Vector2(x - 1, -2), Vector2(2, 2)), MARK_EDGE)


## A little two-person tent, its door open, a pack leaning on it, and a
## thin curl of stove smoke drifting up beside it. Drawn in 2x2 art pixels,
## like the world's other props.
func _draw_camp(at: Vector2) -> void:
	draw_set_transform(at, 0.0, Vector2(2, 2))
	draw_rect(Rect2(Vector2(-9, -1), Vector2(18, 2)), Color(0, 0, 0, 0.22))
	for row in 8:
		var half := row
		var y := -8 + row
		draw_rect(Rect2(Vector2(-half - 1, y), Vector2(half + 1, 1)), TENT_SHADE)
		draw_rect(Rect2(Vector2(0, y), Vector2(half + 1, 1)), TENT)
		draw_rect(Rect2(Vector2(-half - 2, y), Vector2(1, 1)), MARK_EDGE)
		draw_rect(Rect2(Vector2(half + 1, y), Vector2(1, 1)), MARK_EDGE)
	draw_rect(Rect2(Vector2(-9, 0), Vector2(19, 1)), MARK_EDGE)
	draw_rect(Rect2(Vector2(-2, -4), Vector2(3, 4)), TENT_DOOR)
	# the pack against the tent, and the stove
	draw_rect(Rect2(Vector2(8, -5), Vector2(4, 5)), MARK_EDGE)
	draw_rect(Rect2(Vector2(9, -4), Vector2(2, 4)), Color(0.33, 0.45, 0.32))
	draw_rect(Rect2(Vector2(14, -2), Vector2(2, 2)), Color(0.55, 0.55, 0.58))
	for i in 4:
		var t := fmod(_clock * 0.6 + i * 0.25, 1.0)
		var p := Vector2(15 + sin(t * 6.0 + i) * 1.5, -3 - t * 12.0)
		draw_rect(Rect2(p.round(), Vector2(1, 1)), Color(0.9, 0.9, 0.92, 0.5 * (1.0 - t)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
