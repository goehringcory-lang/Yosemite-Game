class_name LookDissolve
extends TextureRect
## Softens a cut on the climbing screen: the last frame shown stays on top
## and fades away over whatever comes next (one pitch into the next, the
## route card into the wall, the wall into the view from the top). Nothing
## waits on it, and with no window to copy (the tests) there is none.

var _time := 0.6
var _age := 0.0


## Fades the frame on screen now out over [param time] seconds, drawn right
## after [param behind] in its parent (over it, under what follows).
static func over(behind: Node, time: float) -> LookDissolve:
	if behind == null or not behind.is_inside_tree() or DisplayServer.get_name() == "headless":
		return null
	var parent := behind.get_parent()
	# Two cuts in a row: the first fade is part of the frame being copied.
	for child in parent.get_children():
		if child is LookDissolve:
			child.queue_free()
	var frame := behind.get_viewport().get_texture().get_image()
	if frame == null or frame.is_empty():
		return null
	var fade := LookDissolve.new()
	fade._time = maxf(time, 0.01)
	fade.texture = ImageTexture.create_from_image(frame)
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.size = behind.get_viewport().get_visible_rect().size
	parent.add_child(fade)
	parent.move_child(fade, behind.get_index() + 1)
	return fade


func _process(delta: float) -> void:
	# The frame after a cut is a long one (a wall being painted): don't let
	# it swallow the fade.
	_age += minf(delta, 0.05)
	modulate.a = 1.0 - smoothstep(0.0, 1.0, _age / _time)
	if _age >= _time:
		queue_free()
