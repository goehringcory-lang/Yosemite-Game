class_name CampSetupHand
extends NPC
## One of the setup crew putting a High Sierra Camp up (CampSetupSite): stays
## at their spot doing one thing over and over, swinging a hammer, hauling
## a box, lifting crates or checking the clipboard by day, and at the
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
			# three blows (the hammer held up a moment, brought down, a hold
			# on the stake), then a breather
			var beat := int(t * 4.0) % 12
			col = CharacterSheet.Col.STAND
			if beat < 9:
				col = CharacterSheet.Col.CHOP_UP if beat % 3 == 0 else CharacterSheet.Col.CHOP_DOWN
			if beat < 9 and beat % 3 == 1:
				lift = -1.0
		"carry":
			col = CharacterSheet.HAUL_WALK[int(t * 3.0) % 4]
			sway = sin(t * PI * 1.5) * 2.0
		"lift":
			col = CharacterSheet.Col.CROUCH if int(t * 0.8) % 2 == 0 else CharacterSheet.Col.HAUL
		"clipboard":
			col = CharacterSheet.Col.BLINK if CharacterSheet.blinking(t, hash(name)) else CharacterSheet.Col.STAND
			if int(t * 0.4) % 3 == 2:
				col = CharacterSheet.Col.TALK if int(t * 4.0) % 2 == 0 else CharacterSheet.Col.STAND
		"cook":
			# round the pot, and a look into it now and then
			col = CharacterSheet.Col.STIR_A if int(t * 3.3) % 2 == 0 else CharacterSheet.Col.STIR_B
			if int(t * 0.25) % 3 == 2:
				col = CharacterSheet.Col.STAND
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
