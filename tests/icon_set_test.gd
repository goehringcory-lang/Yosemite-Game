extends Node
## Headless test of the icon set (tools/icons/icon_set.py): every item, gear
## piece, cam size, wearable, find and cooked dish has an icon, and each is a
## 32x32 picture drawn by the set's rules: only the 46 palette colours, no
## part-clear pixels, an outer rim of bark 2a1b14 all round, and a margin
## inside its cell; 64 px in menu slots, 32 in rows, 24 in the world.
## Run: godot --headless --path . res://tests/icon_set_test.tscn
## Exit code is the number of failed checks.

const PALETTE := "res://tools/art32/valley_days_palette.png"
const RIM := Color("2c1b1a")

var failures := 0
var _palette: Dictionary = {}


func check(cond: bool, what: String) -> void:
	if not cond:
		print("FAIL  " + what)
		failures += 1


func _ready() -> void:
	_load_palette()
	var n := 0
	for id: String in ItemDB._by_id:
		n += _icon("item " + id, (ItemDB._by_id[id] as ItemData).icon)
	for gear: GearData in Gear.GEAR:
		n += _icon("gear " + gear.id, gear.icon)
	for i in CamSizes.SIZES.size():
		n += _icon("cam size %d" % i, CamSizes.icon(i))
	for id: String in Wardrobe.WEARABLES:
		n += _icon("wearable " + id, Wardrobe.icon(id))
	for find: Dictionary in Finds.all():
		n += _icon("find " + str(find.get("id", "")), Finds.icon_of(find))
	for dish: String in Cooking.DISHES:
		n += _icon("dish " + dish, Cooking.dish_icon(dish))
	print("PASS  %d icons checked" % n if failures == 0 else "%d icons checked" % n)
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _load_palette() -> void:
	var swatch := (load(PALETTE) as Texture2D).get_image()
	if swatch.is_compressed():
		swatch.decompress()
	for y in swatch.get_height():
		for x in swatch.get_width():
			var c := swatch.get_pixel(x, y)
			if c.a > 0.5:
				_palette[c.to_html(false)] = true
	_palette[RIM.to_html(false)] = true


func _icon(what: String, tex: Texture2D) -> int:
	check(tex != null, what + " has an icon")
	if tex == null:
		return 0
	# menus are at 2x: a 32 px slot holds 64 px of art (ItemArt)
	check(tex.get_size() == Vector2(32, 32), "%s takes a 32 px slot (%s)" % [what, tex.get_size()])
	_drawing(what, tex, 64)
	_drawing(what + " (row)", ItemArt.row(tex), 32)
	_drawing(what + " (world)", ItemArt.world(tex), 24)
	return 1


## [param size] px of art following the set's rules.
func _drawing(what: String, tex: Texture2D, size: int) -> void:
	var image: Image
	if tex is AtlasTexture:
		image = (tex as AtlasTexture).atlas.get_image()
		if image.is_compressed():
			image.decompress()
		image = image.get_region(Rect2i((tex as AtlasTexture).region))
	else:
		image = tex.get_image()
	check(image.get_size() == Vector2i(size, size), "%s is %d px (%s)" % [what, size, image.get_size()])
	if image.get_size() != Vector2i(size, size):
		return
	var margin := roundi(3.0 * size / 32.0) - 1
	var off := 0
	var soft := 0
	var edge := 0
	var bad_rim := 0
	for y in size:
		for x in size:
			var c := image.get_pixel(x, y)
			if c.a == 0.0:
				continue
			if c.a < 1.0:
				soft += 1
				continue
			if not _palette.has(c.to_html(false)):
				off += 1
			if x < margin or y < margin or x >= size - margin or y >= size - margin:
				edge += 1
			# a solid pixel next to clear space is the rim
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var p := Vector2i(x, y) + d
				if p.x < 0 or p.y < 0 or p.x >= size or p.y >= size or image.get_pixelv(p).a == 0.0:
					if not c.is_equal_approx(RIM):
						bad_rim += 1
					break
	check(off == 0, "%s uses only palette colours (%d off)" % [what, off])
	check(soft == 0, "%s has no part-clear pixels (%d)" % [what, soft])
	check(edge == 0, "%s keeps its margin (%d outside)" % [what, edge])
	check(bad_rim == 0, "%s has a closed 2a1b14 rim (%d edge pixels not rim)" % [what, bad_rim])
