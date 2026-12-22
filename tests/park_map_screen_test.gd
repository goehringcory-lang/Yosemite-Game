extends Node
## Checks the map screen's look and layout (ParkMap): the park map runs
## edge to edge with the info card, header and footer over it; each zoom
## shows the pictures drawn for it (tools/map/park_art.py), a texel to a
## screen pixel; the prompts sit on one line in the footer band; the fog
## shows the brochure print; and the map fades in when it opens.
## Run: godot --headless --path . res://tests/park_map_screen_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://park_map_screen_test_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	MapFog.start_new_game()
	var map: ParkMap = world.park_map
	_check_pictures()
	world.open_map()
	await get_tree().process_frame
	check(map._root.modulate.a < 1.0, "the map fades in as it opens (%.2f)" % map._root.modulate.a)
	await get_tree().create_timer(0.5).timeout
	check(is_equal_approx(map._root.modulate.a, 1.0) and is_equal_approx(map._info_panel.position.x, ParkMap.INFO_RECT.position.x), "and settles, card in place")
	map._tab = ParkMap.Tab.PARK
	for zoom in range(1, ParkMap.ZOOM_MAX + 1):
		map._set_zoom(zoom)
		var art: Texture2D = map._terrain_rect.texture
		check(art == ParkMap.TERRAIN[zoom - 1] and is_equal_approx(map._terrain_rect.scale.x * zoom * UiScale.FACTOR, 1.0), "zoom %d shows its own picture, a texel a pixel" % zoom)
		check(map._print_rect.texture == ParkMap.PRINT[zoom - 1], "and its own print")
		check((map._fog_rect.material as ShaderMaterial).get_shader_parameter("print_tex") == ParkMap.PRINT[zoom - 1], "and the fog shows that print")
		_check_footer(map._hint_label, "park map, zoom %d" % zoom)
	# the print covers the screen around the whole park
	map._set_zoom(1)
	var print_rect := Rect2(map._park_layers.position - ParkMap.PRINT_PAD, Vector2(ParkMap.PRINT[0].get_size()) / UiScale.FACTOR)
	check(print_rect.encloses(Rect2(Vector2.ZERO, ParkMap.SCREEN)), "at the whole park the print fills the screen (%s)" % print_rect)
	check(not ParkMap.INFO_RECT.intersects(Rect2(ParkMap.MAP_POS, ParkMap.WINDOW)), "the info card is clear of the map's window")
	check(ParkMap.HEADER.end.y <= ParkMap.MAP_POS.y and ParkMap.MAP_POS.y + ParkMap.WINDOW.y <= ParkMap.FOOTER.position.y, "the window sits between the header and footer")
	check(map._hint_label.visible and not map._area_hint.visible, "the park's prompts show, the area's don't")
	map._tab = ParkMap.Tab.AREA
	map._refresh()
	check(map._area_hint.visible and not map._hint_label.visible, "on the Area tab, the area's prompts show")
	_check_footer(map._area_hint, "area map")
	check(map._header_title() == "Yosemite Valley", "the header names the area (%s)" % map._header_title())
	map.close()
	await get_tree().process_frame
	world.open_travel_map("wawona")
	await get_tree().process_frame
	_check_footer(map._hint_label, "travel map")
	check(map._header_status() == "Choose where to go", "choosing a trip, the header says so")
	map.close()
	await get_tree().process_frame
	world.open_shuttle_map("Curry Village")
	await get_tree().process_frame
	_check_footer(map._area_hint, "shuttle map")
	map.close()
	SaveManager.delete_save()
	print("%d failed" % failures)
	get_tree().quit(failures)


## The prompts fit their footer band on one line.
func _check_footer(label: Label, where: String) -> void:
	check(label.get_combined_minimum_size().x <= label.size.x + 0.5 and label.get_line_count() <= 1,
		"%s: the prompts fit the footer (%.0f of %.0f): %s" % [where, label.get_combined_minimum_size().x, label.size.x, label.text])


## Each zoom's pictures are the park map's size times the zoom, the print
## with its border, all in the game's palette.
func _check_pictures() -> void:
	var base := ParkMap.PARK_MAP.get_size()
	for i in ParkMap.TERRAIN.size():
		var zoom := i + 1
		var fine := zoom * UiScale.FACTOR # one art pixel to a screen pixel
		check(ParkMap.TERRAIN[i].get_size() == base * fine, "terrain %dx is the park map at %dx (%s)" % [zoom, zoom, ParkMap.TERRAIN[i].get_size()])
		check(Vector2(ParkMap.PRINT[i].get_size()) == (Vector2(base) + ParkMap.PRINT_PAD * 2.0) * fine, "print %dx runs on past the map (%s)" % [zoom, ParkMap.PRINT[i].get_size()])
