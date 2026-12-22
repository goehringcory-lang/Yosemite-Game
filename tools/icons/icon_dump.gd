extends Node
## Writes every icon the player sees in the backpack, shops, journal, toasts
## and HUD to one folder, one PNG each at its own art size, with a manifest
## (icons.json) saying what each is and where its pixels live. The icon set
## tools (tools/icons/*.py) read this to audit and redraw the set.
##   ICON_DIR  output folder (default /tmp/icons)
## Run: ICON_DIR=/tmp/icons godot --headless --path . res://tools/icons/icon_dump.tscn

var _seen: Dictionary = {}
var _rows: Array = []
var _dir := "/tmp/icons"


func _ready() -> void:
	if OS.get_environment("ICON_DIR") != "":
		_dir = OS.get_environment("ICON_DIR")
	DirAccess.make_dir_recursive_absolute(_dir)
	for id: String in ItemDB._by_id:
		var item: ItemData = ItemDB._by_id[id]
		_add("item", id, item.display_name, item.icon)
	for gear: GearData in Gear.GEAR:
		_add("gear", gear.id, gear.display_name, gear.icon)
	for i in CamSizes.SIZES.size():
		_add("gear", "cam_size_%d" % i, "Cam " + str(CamSizes.SIZES[i].size), load(CamSizes.SIZES[i].icon))
	for id: String in Wardrobe.WEARABLES:
		_add("clothes", id, Wardrobe.display_name(id), Wardrobe.icon(id))
	for find: Dictionary in Finds.all():
		_add("find", str(find.get("id", "")), str(find.get("name", find.get("id", ""))), Finds.icon_of(find))
	for dish: String in Cooking.DISHES:
		_add("dish", dish, dish, Cooking.dish_icon(dish))
	_add("glyph", "discovery", "Discovered card", Discoveries.icon())
	_add("glyph", "home", "Homestead card", HomeIcon.texture())
	_add("glyph", "heart_full", "Heart", Hearts.texture(true))
	_add("glyph", "heart_empty", "Heart (empty)", Hearts.texture(false))
	_add("glyph", "cursor", "Menu arrow", MenuInput.cursor_texture())
	_add("glyph", "check_on", "Checkbox ticked", MenuInput.checkbox_texture(true))
	_add("glyph", "check_off", "Checkbox", MenuInput.checkbox_texture(false))
	var f := FileAccess.open(_dir.path_join("icons.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(_rows, "\t"))
	f.close()
	print("icon_dump: %d icons (%d unique pictures) -> %s" % [_rows.size(), _seen.size(), _dir])
	get_tree().quit()


func _add(cat: String, id: String, name: String, tex: Texture2D) -> void:
	var row := {"cat": cat, "id": id, "name": name, "src": "", "region": [], "file": ""}
	if tex == null:
		row.missing = true
		_rows.append(row)
		return
	tex = ItemArt.base(tex) # the item's own picture, not its menu drawing
	var image: Image
	if tex is AtlasTexture:
		var atlas := tex as AtlasTexture
		row.src = atlas.atlas.resource_path
		var r := atlas.region
		row.region = [int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)]
		image = atlas.atlas.get_image().get_region(Rect2i(r))
	else:
		row.src = tex.resource_path
		image = tex.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var key := "%s|%s" % [row.src, str(row.region)]
	if row.src == "":
		key = cat + ":" + id
	if not _seen.has(key):
		_seen[key] = "%03d_%s.png" % [_seen.size(), id]
		image.save_png(_dir.path_join(_seen[key]))
	row.file = _seen[key]
	row.size = [image.get_width(), image.get_height()]
	_rows.append(row)
