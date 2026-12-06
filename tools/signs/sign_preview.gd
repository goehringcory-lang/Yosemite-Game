extends SceneTree
## Writes sample trail signs (TrailSignArt) to a PNG for a look:
## godot --headless --script tools/signs/sign_preview.gd -- out.png

const Art := preload("res://scripts/world/trail_sign_art.gd")

func _init() -> void:
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp/sign_preview.png"
	var signs := [
		[PackedStringArray(["< GLACIER PT 2.1", "> TAFT PT 1.1", "^ SENTINEL DOME"]), ""],
		[PackedStringArray(["> MCGURK MDW 1", "< BRIDALVEIL CR 2.5"]), "DEWEY POINT"],
		[PackedStringArray(["TUOLUMNE MDWS 7.2", "MERCED LK 7.6", "VOGELSANG PASS", "EVELYN LK"]), ""],
		[PackedStringArray(["> MAY LAKE"]), ""],
	]
	var x := 4
	var sheet := Image.create(400, 90, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("6f7f55"))
	for s: Array in signs:
		var img: Image = Art.image(s[0], s[1])
		sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(x, 84 - img.get_height()))
		x += img.get_width() + 8
	sheet.resize(sheet.get_width() * 4, sheet.get_height() * 4, Image.INTERPOLATE_NEAREST)
	sheet.save_png(out)
	quit()
