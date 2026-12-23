extends Node
## Paints assets/ui/title_background.png, the title screen's stand-in until
## its own picture has loaded, from the same bake of the real valley the title
## shows, one art pixel to a screen pixel. (The view from the Tunnel View
## overlook in the world is tools/vistas/overlooks.py's.)
## Needs a window:
##   godot --path . res://tools/ui/tunnel_painting.tscn

const SIZE := Vector2i(960, 540)
## The view's camera, in menu pixels: the title's frame, as low in the panorama
## as it goes, so the cliffs stand well above the overlook's rim.
const AT := Vector2(-72, -31)


func _ready() -> void:
	var view := SubViewport.new()
	view.size = SIZE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var picture := VistaPicture.new()
	picture.size = Vector2(SIZE) / UiScale.FACTOR
	picture.scale = Vector2(UiScale.FACTOR, UiScale.FACTOR)
	view.add_child(picture)
	picture.show_view("vista_tunnel_view")
	picture.set_light(14.5, 1, {"clouds": 0.0})
	picture.set_camera(AT, 1.0)
	(picture.material as ShaderMaterial).set_shader_parameter("still", 1.0)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(ProjectSettings.globalize_path("res://assets/ui/title_background.png"))
	get_tree().quit()
