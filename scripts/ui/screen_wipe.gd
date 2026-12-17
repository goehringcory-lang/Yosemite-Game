class_name ScreenWipe
extends CanvasLayer
## The pixel-diamond wipe for the screens that take over the whole view (the
## climbing wall, the slackline, the Half Dome cables, rock work, a rescue
## lower). A screen used to pop up in one frame and vanish in another. Now,
## as it opens, it is first hidden under the palette's night color, which
## then breaks into diamonds and shrinks away in a sweep from the top left
## (the same pixel_wipe.gdshader the HUD wipes between places with). When
## the screen closes, the valley opens up out of the diamonds the same way.
##
## It is a cover over everything, drawn after the fact: it never holds the
## game up, so nothing waits on it and every input reaches the screen at once.
##
##   tree.root.add_child(minigame)
##   ScreenWipe.attach(minigame)

## How long the diamonds take to clear, in seconds.
const TIME := Transition.SCREEN_TIME
## Above every screen and menu (the pause menu is 28).
const LAYER := 40

var _time := TIME
var _cover_in := 0.0
var _hidden: Node
var _rect: ColorRect


## Wipes [param screen] open now, and wipes the world open again when it
## leaves the tree.
static func attach(screen: Node) -> void:
	if screen == null or not screen.is_inside_tree():
		return
	var tree := screen.get_tree()
	# Start pauses it under the Paused card (LookAway)
	screen.add_to_group(LookAway.GAME_SCREEN)
	# The valley covers over first, then the screen opens out of the cover,
	# so the world never cuts straight to a solid color. The screen stays
	# hidden for that short cover (a CanvasLayer and a CanvasItem both have
	# visible); without a screen (the tests) it opens at once as it always did.
	var covering := Transition.hold_long_frames and "visible" in screen
	if covering:
		screen.set("visible", false)
	reveal(tree, TIME, Transition.COVER_IN if covering else 0.0, screen if covering else null)
	screen.tree_exiting.connect(func() -> void: reveal(tree), CONNECT_ONE_SHOT)


## Lays the cover over the whole view and wipes it away over [param time]
## seconds.
## With [param cover_in] above zero the cover first rises over that many
## seconds, then [param hidden] (a screen kept out of sight until now) shows.
static func reveal(tree: SceneTree, time := TIME, cover_in := 0.0, hidden: Node = null) -> ScreenWipe:
	if tree == null or tree.root == null:
		return null
	var wipe := ScreenWipe.new()
	wipe._time = time
	wipe._cover_in = cover_in
	wipe._hidden = hidden
	# Deferred: a screen often opens or closes while the tree is busy.
	tree.root.add_child.call_deferred(wipe)
	return wipe


func _ready() -> void:
	name = "ScreenWipe"
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiScale.layer(self)
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiScale.fit(_rect)
	var wipe := ShaderMaterial.new()
	wipe.shader = preload("res://assets/shaders/pixel_wipe.gdshader")
	wipe.set_shader_parameter("rect_size", UiScale.SCREEN)
	_rect.material = wipe
	_rect.color = Color(HUD.WIPE_COLOR, 1.0)
	add_child(_rect)
	_clear()


func _clear() -> void:
	if _cover_in > 0.0:
		_rect.color.a = 0.0
		await Transition.run(self, _cover_in, func(t: float) -> void: _rect.color.a = t)
	# a screen shown only now, under a full cover
	if is_instance_valid(_hidden):
		_hidden.set("visible", true)
	await Transition.run(self, _time, func(t: float) -> void: _rect.color.a = 1.0 - t)
	queue_free()

