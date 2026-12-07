class_name SlackFigure
extends Node
## The slackliner as a picture. Put one in the tree (the slackline screen
## does), call [method show_pose] each frame with a SlackPose dictionary and
## draw [method texture] where the figure stands with [method draw_at].
##
## The pose is solved (SlackRig) and painted (SlackPainter) with vector
## polygons into a small SubViewport at [member density] texels per screen
## pixel (1 texel = 1 window pixel when density matches the window scale),
## so the person has real shape, not a 16 px sprite. The picture is one frame
## behind the pose, which nobody can see at 60 fps.
##
##   var fig := SlackFigure.new()
##   add_child(fig)
##   fig.show_pose(SlackPose.make({"lean": 0.1}))
##   fig.draw_at(canvas_item, feet_position)

## Size of the bake in screen px, and where the figure's feet land in it.
const BOX := Vector2(84, 74)
const FEET := Vector2(42, 62)
const MAX_DENSITY := 4

var density := 3
var painter := SlackPainter.new()
var joints := {}
var pose := {}
## Dark shadow-side tint at night (multiplies the picture), white = none.
var tint := Color.WHITE

var _bake: SubViewport
var _canvas: _Canvas
## A solid white copy of the figure's shape (for rim light and tints), made
## on the GPU from the bake the first time someone asks for it.
var _sil: SubViewport
var _sil_rect: TextureRect

const SIL_SHADER := "shader_type canvas_item;\nvoid fragment() { COLOR = vec4(1.0, 1.0, 1.0, texture(TEXTURE, UV).a); }"


class _Canvas extends Node2D:
	var fig: SlackFigure

	func _draw() -> void:
		if fig == null or fig.joints.is_empty():
			return
		fig.painter.paint(self, fig.joints)


func _ready() -> void:
	_bake = SubViewport.new()
	_bake.transparent_bg = true
	_bake.disable_3d = true
	_bake.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_bake.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_bake)
	_canvas = _Canvas.new()
	_canvas.fig = self
	_bake.add_child(_canvas)
	set_density(_window_density())


## Texels per screen pixel that match the window (1 texel = 1 window pixel).
func _window_density() -> int:
	var w := get_window()
	if w == null:
		return 3
	return clampi(roundi(float(w.size.x) / 480.0), 1, MAX_DENSITY)


func set_density(d: int) -> void:
	density = clampi(d, 1, MAX_DENSITY)
	if _bake == null:
		return
	_bake.size = Vector2i(BOX * density)
	if _sil != null:
		_sil.size = _bake.size
		_sil_rect.size = Vector2(_bake.size)
	painter.k = float(density)
	painter.origin = FEET * density
	_canvas.queue_redraw()


func show_pose(p: Dictionary) -> void:
	pose = p
	joints = SlackRig.solve(p)
	var d := _window_density()
	if d != density:
		set_density(d)
	if _canvas != null:
		_canvas.queue_redraw()


## The bake, or null before the first frame.
func texture() -> Texture2D:
	return _bake.get_texture() if _bake != null else null


## Draws the figure onto [param ci] with its feet at [param at] (screen px).
## The position snaps to whole texels.
func draw_at(ci: CanvasItem, at: Vector2, modulate_with := Color.WHITE) -> void:
	var tex := texture()
	if tex == null:
		return
	var snapped := (at * density).round() / density
	ci.draw_texture_rect(tex, Rect2(snapped - FEET, BOX), false, modulate_with * tint)


## The rect [method draw_at] fills for feet at [param at].
func rect_at(at: Vector2) -> Rect2:
	var snapped := (at * density).round() / density
	return Rect2(snapped - FEET, BOX)


## The figure's shape in flat white, the same size as [method texture]; null
## before the figure is in the tree.
func silhouette() -> Texture2D:
	if _bake == null:
		return null
	if _sil == null:
		_sil = SubViewport.new()
		_sil.transparent_bg = true
		_sil.disable_3d = true
		_sil.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_sil.size = _bake.size
		_sil_rect = TextureRect.new()
		_sil_rect.texture = _bake.get_texture()
		_sil_rect.size = Vector2(_bake.size)
		var sh := Shader.new()
		sh.code = SIL_SHADER
		var mat := ShaderMaterial.new()
		mat.shader = sh
		_sil_rect.material = mat
		_sil.add_child(_sil_rect)
		add_child(_sil)
	return _sil.get_texture()
