class_name UseNudge
extends RefCounted
## The answer to pressing Use: the prompt dips a pixel (HUD.dip_prompt) and
## a small thing you used (a chest, a sign, a stove, a register) gives a
## quick squash and springs back, so the most common press in the game lands
## on something. People, the water you fish and big things (buildings, the
## art a door belongs to) don't squash.
##
##   UseNudge.pressed(player, target)

## Bigger than this (either side, pixels) is scenery, not a thing you prod.
const MAX_SIZE := 48.0
const SQUASH := Vector2(1.06, 0.9)
const TIME := 0.12


static func pressed(player: Node, target: Node) -> void:
	if player == null or not player.is_inside_tree():
		return
	player.get_tree().call_group("hud", "dip_prompt")
	var sprite := sprite_of(target)
	if sprite == null:
		return
	if sprite.has_meta("use_nudge"):
		return # still springing back from the last press
	var rest := sprite.scale
	sprite.scale = rest * SQUASH
	sprite.set_meta("use_nudge", true)
	var tween := sprite.create_tween()
	tween.tween_property(sprite, "scale", rest, TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		sprite.scale = rest
		sprite.remove_meta("use_nudge"))


## The picture that squashes for [param target], or null if it shouldn't.
static func sprite_of(target: Node) -> Sprite2D:
	if target == null or not target is Node2D or target is NPC or target is CharacterBody2D:
		return null
	if target.is_in_group("talkers"):
		return null # a shopkeeper, anyone you talk to
	if not (target as Node2D).is_inside_tree() or target.is_queued_for_deletion():
		return null
	if target.get_parent() is Player:
		return null # the water you fish, a place to camp
	var sprite: Sprite2D = null
	var named = target.get("sprite") if "sprite" in target else null
	if named is Sprite2D:
		sprite = named
	else:
		sprite = target.get_node_or_null("Sprite") as Sprite2D
	if sprite == null:
		for child in target.get_children():
			if child is Sprite2D and not String(child.name).to_lower().contains("shadow"):
				sprite = child
				break
	if sprite == null or sprite.texture == null or not sprite.visible:
		return null
	# it squashes toward its own origin: only a picture standing on it (its
	# feet there) stays on the ground, a centred one would float up
	if sprite.get_rect().end.y > 2.0:
		return null
	var size := sprite.get_rect().size * sprite.scale.abs()
	if size.x > MAX_SIZE or size.y > MAX_SIZE:
		return null
	return sprite
