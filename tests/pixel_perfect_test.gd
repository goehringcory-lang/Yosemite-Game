extends Node
## Headless test that the park's art stays pixel perfect:
## - no sprite in a region scene is drawn stretched or squashed (a scale other
##   than 1 or -1 shows art pixels at uneven sizes; bake art of the drawn size
##   with tools/art32/unscale_sprites.py);
## - PixelScale draws a smaller person with a sheet of that size, at scale 1,
##   feet where they were;
## - SmoothMotion puts a gliding walker on a whole screen pixel.
## Run: godot --headless --path . res://tests/pixel_perfect_test.tscn
## Exit code is the number of failed checks.

const REGIONS_DIR := "res://scenes/regions/"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	test_no_stretched_sprites()
	test_shrink()
	await test_on_screen_pixel()
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


func test_no_stretched_sprites() -> void:
	var node := RegEx.create_from_string('^\\[node name="([^"]+)" type="(?:Sprite2D|AnimatedSprite2D)"')
	var scale := RegEx.create_from_string("^scale = Vector2\\(([^,]+), ([^)]+)\\)")
	var stretched: Array[String] = []
	var scenes := 0
	for file in DirAccess.get_files_at(REGIONS_DIR):
		if not file.ends_with(".tscn"):
			continue
		scenes += 1
		var sprite := ""
		for line in FileAccess.get_file_as_string(REGIONS_DIR + file).split("\n"):
			if line.begins_with("["):
				var m := node.search(line)
				sprite = m.get_string(1) if m else ""
				continue
			if sprite == "":
				continue
			var s := scale.search(line)
			if s and (absf(float(s.get_string(1))) != 1.0 or absf(float(s.get_string(2))) != 1.0):
				stretched.append("%s %s (%s, %s)" % [file, sprite, s.get_string(1), s.get_string(2)])
	check(scenes > 50, "read the region scenes (%d)" % scenes)
	check(stretched.is_empty(), "no sprite is drawn stretched or squashed %s" % [stretched])


func test_shrink() -> void:
	var look := load("res://assets/sprites/player.png") as Texture2D
	var sprite := Sprite2D.new()
	CharacterSheet.setup(sprite, look)
	sprite.offset = Vector2(0, -22)
	var cell := look.get_size() / Vector2(sprite.hframes, sprite.vframes)
	PixelScale.shrink(sprite, 0.8)
	check(sprite.scale == Vector2.ONE, "a smaller person is drawn at scale 1")
	var small := sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes)
	check(small == (cell * 0.8).round(), "with frames of the smaller size (%s from %s)" % [small, cell])
	check(sprite.offset == Vector2(0, -18), "feet where they were (offset %s)" % sprite.offset)
	# every colour in the smaller sheet is one of the sheet's own
	var colours := {}
	var big := look.get_image()
	for y in range(0, big.get_height(), 3):
		for x in range(0, big.get_width(), 3):
			colours[big.get_pixel(x, y).to_html()] = true
	var image := sprite.texture.get_image()
	var foreign := 0
	for y in range(0, image.get_height(), 7):
		for x in range(0, image.get_width(), 7):
			var c := image.get_pixel(x, y)
			if c.a > 0.0 and not colours.has(c.to_html()):
				foreign += 1
	check(foreign < 20, "no new in-between colours (%d unmatched samples)" % foreign)
	var again := Sprite2D.new()
	CharacterSheet.setup(again, look)
	PixelScale.shrink(again, 1.0)
	check(again.texture == look, "at full size nothing changes")
	sprite.free()
	again.free()


func test_on_screen_pixel() -> void:
	var walker := Node2D.new()
	add_child(walker)
	await get_tree().process_frame
	var s := LandmarkFraming.screen_scale(get_viewport())
	check(s.x >= 1.0, "a screen scale of at least one (%s)" % s)
	var at := SmoothMotion.on_screen_pixel(walker, Vector2(10.3, 20.71))
	var px := at * s
	check(px.is_equal_approx(px.round()), "a gliding walker lands on a whole screen pixel (%s)" % at)
	check(at.distance_to(Vector2(10.3, 20.71)) <= 0.75 / s.x, "and by under a screen pixel")
	walker.queue_free()
