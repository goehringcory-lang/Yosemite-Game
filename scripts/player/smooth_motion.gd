class_name SmoothMotion
extends Node
## Draws its parent (a walker that moves on the physics tick: the player, the
## townsfolk) between where it was on the last two ticks, so it glides every
## frame instead of stepping 60 times a second. Most screens draw faster than
## the tick, and the camera moves every frame, so a walker drawn where the
## tick left it stood still on some frames and jumped on others: the judder
## of walking about. Only the drawing moves; the body, its collisions and the
## doorways it walks into stay on the tick. A camera under the parent follows
## the drawn walker, not the ticked one.
##
## Moving the parent off the tick (a spawn, a door, a test) puts it straight
## there, with no glide.
##
## A light carried by the parent (the player's Lantern) glides too. A Light2D
## hands the renderer its own place in the world rather than following its
## parent's drawing, so without this the pool of lantern light stepped on
## the tick while the player glided through it.

## A move of more than this many pixels in one tick is a jump, not a walk.
const TELEPORT := 64.0

var _parent: Node2D
var _camera: Camera2D
var _prev := Vector2.ZERO
var _cur := Vector2.ZERO
## The parent's lights (direct children), kept as they come and go.
var _lights: Array[Light2D] = []
## The glide each light was last moved by (see _glide_lights).
var _light_offsets := {}


func _ready() -> void:
	name = "SmoothMotion"
	_parent = get_parent() as Node2D
	_camera = _parent.get_node_or_null("Camera") as Camera2D
	_prev = _parent.position
	_cur = _parent.position
	# draw before the camera looks for where to be this frame
	process_priority = -100
	for child in _parent.get_children():
		_on_child_entered(child)
	_parent.child_entered_tree.connect(_on_child_entered)
	_parent.child_exiting_tree.connect(_on_child_exiting)


func _on_child_entered(child: Node) -> void:
	if child is Light2D and not _lights.has(child):
		_lights.append(child)


func _on_child_exiting(child: Node) -> void:
	if child is Light2D:
		_lights.erase(child)
		_light_offsets.erase(child)


## The parent moved by [param by] along with everything around it (the world
## shifted under it, as across a seam between regions): it keeps gliding.
func shift(by: Vector2) -> void:
	_prev += by
	_cur += by


## Puts the drawing (and the camera, and the lights) straight on the parent
## where it is now, with no glide left over: an arrival somewhere new, so
## the first frame there is already where it will stay.
func settle() -> void:
	_prev = _parent.position
	_cur = _parent.position
	RenderingServer.canvas_item_set_transform(_parent.get_canvas_item(), _parent.get_transform())
	if _camera:
		_camera.position = Vector2.ZERO
	if not _lights.is_empty():
		_glide_lights(Vector2.ZERO)


## Runs after the parent's own tick (a child ticks after its parent).
func _physics_process(_delta: float) -> void:
	_prev = _cur
	_cur = _parent.position
	# Further than any walk goes in a tick: it was put there (a spawn, a
	# door, a ride), not walked there, so no glide across the gap.
	if _prev.distance_to(_cur) > TELEPORT:
		_prev = _cur


func _process(_delta: float) -> void:
	if _parent.position != _cur:
		# moved off the tick: no glide from where it was
		_prev = _parent.position
		_cur = _parent.position
	var drawn := _on_screen_pixel(_prev.lerp(_cur, Engine.get_physics_interpolation_fraction()))
	var local := Transform2D(_parent.rotation, _parent.scale, _parent.skew, drawn)
	RenderingServer.canvas_item_set_transform(_parent.get_canvas_item(), local)
	if _camera:
		_camera.position = drawn - _parent.position
	if not _lights.is_empty():
		_glide_lights(_parent.transform.affine_inverse().basis_xform(drawn - _parent.position))


## [param at] (a place in [param node]'s parent's frame) moved by under a
## screen pixel so it lands on a whole one, as the view's corner does
## (LandmarkFraming.set_offset_on_pixel). Every art pixel of the walker then
## covers whole screen pixels instead of straddling two, which made sprites
## shimmer a column wider or narrower as they glided. The glide still moves
## in screen pixels (half an art pixel at 1920x1080), so it stays smooth. On
## Low the engine already snaps to the art's own pixels.
static func on_screen_pixel(node: Node2D, at: Vector2) -> Vector2:
	var viewport := node.get_viewport()
	var camera := viewport.get_camera_2d() if viewport else null
	var s := LandmarkFraming.screen_scale(viewport, camera.zoom if camera else Vector2.ONE)
	if s == Vector2.ZERO:
		return at
	var up := node.get_parent() as CanvasItem
	var to_world := up.get_global_transform() if up else Transform2D.IDENTITY
	var world := to_world * at
	return to_world.affine_inverse() * ((world * s).round() / s)


## Draws [param node] (something moved in _process, like a wandering deer) on
## the screen pixel nearest where it is, without moving it: only its drawing
## shifts, by under a pixel, until it next moves.
static func draw_on_screen_pixel(node: Node2D) -> void:
	var drawn := on_screen_pixel(node, node.position)
	if drawn != node.position:
		RenderingServer.canvas_item_set_transform(node.get_canvas_item(),
				Transform2D(node.rotation, node.scale, node.skew, drawn))


func _on_screen_pixel(at: Vector2) -> Vector2:
	return on_screen_pixel(_parent, at)


## Moves each light by [param off] (the glide, in the parent's own frame) so
## its pool of light sits on the drawn parent. Its drawing (and anything under
## it, like a lamp's halo) already follows the drawn parent, so that stays
## where the light was placed.
func _glide_lights(off: Vector2) -> void:
	for light in _lights:
		if not is_instance_valid(light):
			continue
		var base: Vector2 = light.position - (_light_offsets.get(light, Vector2.ZERO) as Vector2)
		light.position = base + off
		_light_offsets[light] = off
		RenderingServer.canvas_item_set_transform(light.get_canvas_item(),
				Transform2D(light.rotation, light.scale, light.skew, base))
