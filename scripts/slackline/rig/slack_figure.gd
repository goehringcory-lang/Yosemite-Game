class_name SlackFigure
extends Node
## The slackliner as a picture. Put one in the tree (the slackline screen
## does), call [method show_pose] each frame with a SlackPose dictionary and
## draw [method texture] where the figure stands with [method draw_at].
##
## The pose is solved (SlackRig) and painted (SlackPainter) into a small
## SubViewport at [constant DENSITY] texels per screen pixel, which is one
## texel to one game pixel (UiScale), the same grain as the people walking the
## park. The picture is one frame behind the pose, which nobody can see at
## 60 fps.
##
##   var fig := SlackFigure.new()
##   add_child(fig)
##   fig.show_pose(SlackPose.make({"lean": 0.1}))
##   fig.draw_at(canvas_item, feet_position)

## Size of the bake in screen px, and where the figure's feet land in it.
const BOX := Vector2(84, 80)
const FEET := Vector2(42, 62)
## Texels per screen pixel: one texel to one game pixel.
const DENSITY := UiScale.FACTOR

var density := DENSITY
## How much bigger than usual the person is painted (see [method set_zoom]).
var zoom := 1.0
## How big they can get before the bake runs out of room.
var room := 1.0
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
	_bake.render_target_update_mode = SubViewport.UPDATE_ONCE
	_bake.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_bake)
	_canvas = _Canvas.new()
	_canvas.fig = self
	_bake.add_child(_canvas)
	set_density(DENSITY)


func set_density(d: int) -> void:
	density = maxi(d, 1)
	if _bake == null:
		return
	_bake.size = Vector2i((BOX * density * room).ceil())
	if _sil != null:
		_sil.size = _bake.size
		_sil_rect.size = Vector2(_bake.size)
	painter.k = float(density) * zoom
	painter.origin = (FEET * density * room).round()
	_repaint()


## Paints the person [param z] times the usual size (still one texel to one
## game pixel, so they gain detail, not blocks). [param most] is the biggest
## they will be asked to be, so the bake is made once.
func set_zoom(z: float, most := 0.0) -> void:
	var want := maxf(most, z)
	if want > room or most > 0.0 and not is_equal_approx(want, room):
		room = want
		zoom = z
		set_density(density)
	elif not is_equal_approx(z, zoom):
		zoom = z
		painter.k = float(density) * zoom
		_repaint()


func show_pose(p: Dictionary) -> void:
	pose = p
	joints = SlackRig.solve(p)
	_repaint()


## Bakes the picture again this frame (somebody nobody is posing costs nothing).
func _repaint() -> void:
	if _canvas != null:
		_canvas.queue_redraw()
		_bake.render_target_update_mode = SubViewport.UPDATE_ONCE


## The bake, or null before the first frame.
func texture() -> Texture2D:
	return _bake.get_texture() if _bake != null else null


## Draws the figure onto [param ci] with its feet at [param at] (screen px).
## The position snaps to whole texels.
func draw_at(ci: CanvasItem, at: Vector2, modulate_with := Color.WHITE) -> void:
	var tex := texture()
	if tex == null:
		return
	ci.draw_texture_rect(tex, rect_at(at), false, modulate_with * tint)


## The rect [method draw_at] fills for feet at [param at].
func rect_at(at: Vector2) -> Rect2:
	var snapped := (at * density).round() / density
	return Rect2(snapped - (FEET * density * room).round() / density, (BOX * density * room).ceil() / density)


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
