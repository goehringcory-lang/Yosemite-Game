class_name CampSetupHand
extends NPC
## One of the setup crew putting a High Sierra Camp up (CampSetupSite): stays
## at their spot doing one thing over and over, swinging a hammer, carrying
## canvas, lifting crates or checking the clipboard by day, and at the
## cookout after work cooking, playing the guitar, dancing or cheering.
## Talk to them for a word (the foreman says when the camp opens).

## hammer, carry, lift, clipboard, cook, play, dance, cheer, rest.
var pose := "rest"
## So the crew isn't in lockstep.
var phase := 0.0
var _t := 0.0


func is_out() -> bool:
	return true


func _ready() -> void:
	super._ready()
	# their things are drawn by the site, not ActivityProps
	for child in get_children():
		if child is ActivityProps:
			child.queue_free()


func _physics_process(delta: float) -> void:
	velocity = Vector2.ZERO
	_t += delta
	if _talking or _sprite == null:
		_idle_life(delta)
		if _sprite:
			_sprite.position = Vector2.ZERO
		return
	var t := _t + phase
	var col: int = CharacterSheet.Col.STAND
	var lift := 0.0
	var sway := 0.0
	match pose:
		"hammer":
			# three blows, a breather
			var beat := int(t * 3.0) % 8
			col = CharacterSheet.Col.ARMS_UP if beat < 6 and beat % 2 == 0 else CharacterSheet.Col.REACH
		"carry":
			col = [CharacterSheet.Col.CARRY_A, CharacterSheet.Col.CARRY, CharacterSheet.Col.CARRY_B, CharacterSheet.Col.CARRY][int(t * 3.0) % 4]
			sway = sin(t * PI * 1.5) * 2.0
		"lift":
			col = CharacterSheet.Col.CROUCH if int(t * 0.8) % 2 == 0 else CharacterSheet.Col.CARRY
		"clipboard":
			col = CharacterSheet.Col.BLINK if CharacterSheet.blinking(t, hash(name)) else CharacterSheet.Col.STAND
			if int(t * 0.4) % 3 == 2:
				col = CharacterSheet.Col.TALK if int(t * 4.0) % 2 == 0 else CharacterSheet.Col.STAND
		"cook":
			col = CharacterSheet.Col.REACH if int(t * 1.2) % 2 == 0 else CharacterSheet.Col.STAND
		"play":
			col = CharacterSheet.Col.TALK if int(t * 4.0) % 2 == 0 else CharacterSheet.Col.STAND
			lift = absf(sin(t * PI * 2.0)) * 1.0
		"dance":
			col = [CharacterSheet.Col.ARMS_UP, CharacterSheet.Col.STEP_A, CharacterSheet.Col.STAND, CharacterSheet.Col.STEP_B][int(t * 4.0) % 4]
			lift = absf(sin(t * PI * 2.0)) * 3.0
		"cheer":
			col = CharacterSheet.Col.ARMS_UP if int(t * 2.0) % 3 == 0 else CharacterSheet.Col.STAND
			lift = absf(sin(t * PI * 2.0)) * 2.0 if col == CharacterSheet.Col.ARMS_UP else 0.0
		_:
			col = CharacterSheet.Col.BLINK if CharacterSheet.blinking(t, hash(name)) else CharacterSheet.Col.STAND
	_sprite.frame = CharacterSheet.frame(_sprite.texture, facing, col)
	_sprite.position = Vector2(roundf(sway), -roundf(lift))
	queue_redraw()
