extends Node
## Saves the pre-climb route card (the card that opens before a v2 climb)
## for each route in CARD_ROUTES (comma list, default swan_slab,the_nose).
##   CARD_OUT  folder for the pictures (default user://route_card)
## Run: xvfb-run godot --path . res://tools/shots/climb_v2_route_card_shot.tscn


func _ready() -> void:
	var env := OS.get_environment("CARD_ROUTES")
	var ids := (env if env != "" else "swan_slab,the_nose").split(",")
	var out := OS.get_environment("CARD_OUT")
	if out == "":
		out = "user://route_card"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	for id in ids:
		var route := load("res://data/routes/%s.tres" % id) as RouteData
		ClimbV2LeaderBot.kit_up(route)
		var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
		screen.auto_close = false
		screen.show_bookends = true
		screen.setup(route, 1)
		add_child(screen)
		for i in 45:
			await get_tree().process_frame
		if screen.look and "backdrop" in screen.look and screen.look.backdrop:
			screen.look.backdrop.finish_painting()
		for i in 5:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		var path := ProjectSettings.globalize_path("%s/%s.png" % [out, id])
		img.save_png(path)
		print("route card shot: ", path)
		screen.queue_free()
		await get_tree().process_frame
	get_tree().quit()
