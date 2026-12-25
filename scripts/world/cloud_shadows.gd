class_name CloudShadows
extends Node2D
## Shadows of fair-weather clouds sliding across the ground on sunny days
## (assets/shaders/cloud_shadows.gdshader). One rectangle the size of the
## view, redrawn where the camera is; the shader works in world pixels, so
## the shadows stay put on the ground while you walk under them. They fade
## out at dusk, on overcast days (when there's no sun to cast them) and
## indoors.
##
## The shade comes in whole 2x2 cells of world pixels, so it is worked out
## once a cell, into a small picture rendered off screen (a SubViewport, one
## texel a cell), and that is laid over the view, scaled up, with
## cloud_shadows_show.gdshader. The same picture as working it out for every
## pixel of a 1080p screen, at a sixteenth of the work.

const SHADER := preload("res://assets/shaders/cloud_shadows.gdshader")
const SHOW_SHADER := preload("res://assets/shaders/cloud_shadows_show.gdshader")
## How fast the clouds drift, in world pixels a second.
const WIND := Vector2(-8.0, -3.0)
const STRENGTH := 0.38

var _drift := Vector2.ZERO
var _view := Rect2()
var _tint: CanvasModulate
## the noise, worked out in the off-screen picture
var _mat: ShaderMaterial
## laying the picture over the world
var _show: ShaderMaterial
var _viewport: SubViewport
var _cells: ColorRect
## Each sky pane (OutdoorSky) in the tree -> its cut-out in the picture: the
## clouds' shadows fall on the land, not on the sky.
var _cuts := {}


func _ready() -> void:
	# after LandmarkFraming (10) has put the view in place this frame: a frame
	# behind, a fast bike left a bare strip along the edge it rides toward
	process_priority = 15
	z_index = 15
	z_as_relative = false
	# read between the cells: the shade's edge is soft
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_show = ShaderMaterial.new()
	_show.shader = SHOW_SHADER
	material = _show
	_viewport = SubViewport.new()
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.size = Vector2i(2, 2)
	_cells = ColorRect.new()
	_cells.material = _mat
	_viewport.add_child(_cells)
	add_child(_viewport)
	_drift = Vector2(randf() * 4000.0, randf() * 4000.0)
	var world := get_parent()
	if world and world.has_signal("seam_crossed"):
		world.seam_crossed.connect(shift)


## Over a seam the world moved by [param by]: the clouds' shadows move with
## it, instead of the whole pattern changing at once.
func shift(by: Vector2) -> void:
	_drift -= by
	_view = Rect2()


## Where the clouds have drifted to, in world pixels (the water mirrors them).
func drift() -> Vector2:
	return _drift


func _process(delta: float) -> void:
	var clouds: float = Weather.clouds_now()
	var world := get_parent()
	var strength := STRENGTH
	# In the high country the afternoon cumulus build over the domes (see
	# HighCountry): more of the meadow in shadow, and darker under them.
	if world and "region" in world and world.region and HighCountry.is_high(world.region.region_id) and clouds < 1.0:
		var build := HighCountry.cloud_build()
		clouds = lerpf(clouds, 0.72, build)
		strength *= 1.0 + build * 0.6
	# Overcast skies cast no separate shadows.
	var sun := 1.0 - _darkness() * 1.6
	if clouds >= 1.0:
		sun = 0.0
	if world and "region" in world and world.region and world.region.indoors:
		sun = 0.0
	visible = sun > 0.02
	var update := SubViewport.UPDATE_ALWAYS if visible and not CoveredWorld.active else SubViewport.UPDATE_DISABLED
	if _viewport.render_target_update_mode != update:
		_viewport.render_target_update_mode = update
	if not visible:
		return
	_drift += WIND * delta
	_mat.set_shader_parameter("drift", _drift)
	_mat.set_shader_parameter("coverage", clampf(clouds, 0.0, 0.75))
	_show.set_shader_parameter("strength", strength * clampf(sun, 0.0, 1.0))
	var size := get_viewport_rect().size
	var camera := get_viewport().get_camera_2d()
	var center := size / 2.0
	if camera:
		size /= camera.zoom
		center = camera.get_screen_center_position()
	# whole cells (2x2 world pixels, on even coordinates) covering the view
	var corner := ((center - size / 2.0) / 2.0).floor() * 2.0 - Vector2(4, 4)
	var cells := Vector2i(((size + Vector2(8, 8)) / 2.0).ceil()) + Vector2i(1, 1)
	var view := Rect2(corner, Vector2(cells) * 2.0)
	if cells != _viewport.size:
		_viewport.size = cells
		_cells.size = Vector2(cells)
	_mat.set_shader_parameter("origin", corner)
	_cut_sky(corner, center.x)
	if view != _view:
		_view = view
		queue_redraw()


## Cuts the sky over the cliffs out of the picture, whose first cell is at
## [param corner], with the camera's middle at [param camera_x].
func _cut_sky(corner: Vector2, camera_x: float) -> void:
	for pane in _cuts.keys():
		if not is_instance_valid(pane) or not pane.is_inside_tree():
			(_cuts[pane] as Sprite2D).queue_free()
			_cuts.erase(pane)
	for pane: OutdoorSky.Pane in OutdoorSky.panes(get_tree()):
		var cut: Sprite2D = _cuts.get(pane)
		if cut == null:
			cut = Sprite2D.new()
			cut.centered = false
			cut.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var mat := ShaderMaterial.new()
			mat.shader = OutdoorSky.SHADER
			mat.set_shader_parameter("mask_only", true)
			mat.set_shader_parameter("sky_rows", pane.rows)
			mat.set_shader_parameter("drop", pane.drop)
			cut.material = mat
			_viewport.add_child(cut)
			_cuts[pane] = cut
		cut.visible = (pane.get_parent() as Sprite2D).is_visible_in_tree()
		cut.texture = pane.texture
		cut.offset = pane.offset
		cut.scale = pane.global_scale / 2.0
		cut.position = (pane.global_position + Vector2(pane.slid(camera_x), 0) - corner) / 2.0


func _draw() -> void:
	draw_texture_rect(_viewport.get_texture(), _view, false)


func _darkness() -> float:
	if _tint == null:
		_tint = get_parent().get_node_or_null("DayNight") as CanvasModulate
		if _tint == null:
			return 0.0
	var lum := (_tint.color.r + _tint.color.g + _tint.color.b) / 3.0
	return clampf((0.9 - lum) / 0.45, 0.0, 1.0)
