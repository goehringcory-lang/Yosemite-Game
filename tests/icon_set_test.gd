extends Node
## Headless test of the icon set (tools/icons/icon_set.py): every item, gear
## piece, cam size, wearable, find and cooked dish has an icon, and each is a
## 32x32 picture drawn by the set's rules: only the 46 palette colours, no
## part-clear pixels, an outer rim of bark 2a1b14 all round, and nothing
## touching the slot's edge (the drawing sits in the middle 28x28).
## Run: godot --headless --path . res://tests/icon_set_test.tscn
## Exit code is the number of failed checks.

const PALETTE := "res://tools/art32/valley_days_palette.png"
const RIM := Color("2a1b14")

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
	var image: Image
	if tex is AtlasTexture:
		image = (tex as AtlasTexture).atlas.get_image().get_region(Rect2i((tex as AtlasTexture).region))
	else:
		image = tex.get_image()
	if image.is_compressed():
		image.decompress()
	check(image.get_size() == Vector2i(32, 32), "%s is 32x32 (%s)" % [what, image.get_size()])
	if image.get_size() != Vector2i(32, 32):
		return 1
	var off := 0
	var soft := 0
	var edge := 0
	var bad_rim := 0
	for y in 32:
		for x in 32:
			var c := image.get_pixel(x, y)
			if c.a == 0.0:
				continue
			if c.a < 1.0:
				soft += 1
				continue
			if not _palette.has(c.to_html(false)):
				off += 1
			if x < 2 or y < 2 or x > 29 or y > 29:
				edge += 1
			# a solid pixel next to clear space is the rim
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var p := Vector2i(x, y) + d
				if p.x < 0 or p.y < 0 or p.x > 31 or p.y > 31 or image.get_pixelv(p).a == 0.0:
					if not c.is_equal_approx(RIM):
						bad_rim += 1
					break
	check(off == 0, "%s uses only palette colours (%d off)" % [what, off])
	check(soft == 0, "%s has no part-clear pixels (%d)" % [what, soft])
	check(edge == 0, "%s stays inside the 28 px box (%d outside)" % [what, edge])
	check(bad_rim == 0, "%s has a closed 2a1b14 rim (%d edge pixels not rim)" % [what, bad_rim])
	return 1
