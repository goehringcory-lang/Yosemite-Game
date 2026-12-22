class_name ItemArt
extends RefCounted
## The right drawing of an item's picture for where it is shown, so one art
## pixel is always one game pixel. Menus are CanvasLayers at 2x (UiScale):
##
## - menu(): 64 px of art in the 32 px slot;
## - row(): 32 px of art in a 16 px row (cards, toasts);
## - world(): 24 px of art for the thing lying on the ground.
##
## All three are drawn from the same shapes (tools/icons). menu() and row()
## report their menu size, so whatever shows them needs no sizing of its own.
## A picture with no drawing here (a plant, an animal) comes back unchanged.

const MENU := "res://assets/sprites/items_menu.png"
const WORLD := "res://assets/sprites/items_world.png"
const CELLS := "res://data/art/items.json"
const MENU_CELL := 64
const WORLD_CELL := 24

static var _cells: Dictionary = {}
static var _images: Dictionary = {}
static var _cache: Dictionary = {}
## The menu sheet, held on to: load() reads it from disk again once nothing
## holds it, and _images would keep a copy of the whole sheet each time.
static var _menu_sheet: Texture2D


## The picture [param icon] was made from: the item's own PNG (or its frame
## in a sheet).
static func base(icon: Texture2D) -> Texture2D:
	if icon != null and icon.has_meta("item_art"):
		return icon.get_meta("item_art")
	return icon


static func menu(icon: Texture2D) -> Texture2D:
	var source := base(icon)
	var key := _key(source)
	if key == "":
		return icon
	var cache_key := "menu|" + key
	if not _cache.has(cache_key):
		var cell: Array = _cells[key]
		var at := Vector2i(int(cell[0]), int(cell[1])) * MENU_CELL
		if _menu_sheet == null:
			_menu_sheet = load(MENU)
		_cache[cache_key] = _sized(_image(_menu_sheet).get_region(Rect2i(at, Vector2i(MENU_CELL, MENU_CELL))), 32, source)
	return _cache[cache_key]


static func row(icon: Texture2D) -> Texture2D:
	var source := base(icon)
	var key := _key(source)
	if key == "":
		return icon
	var cache_key := "row|" + key
	if not _cache.has(cache_key):
		var image: Image
		if source is AtlasTexture:
			var atlas := source as AtlasTexture
			image = _image(atlas.atlas).get_region(Rect2i(atlas.region))
		else:
			image = _image(source)
		_cache[cache_key] = _sized(image, 16, source)
	return _cache[cache_key]


static func world(icon: Texture2D) -> Texture2D:
	var source := base(icon)
	var key := _key(source)
	if key == "":
		return icon
	var cache_key := "world|" + key
	if not _cache.has(cache_key):
		var cell: Array = _cells[key]
		var texture := AtlasTexture.new()
		texture.atlas = load(WORLD)
		texture.region = Rect2(int(cell[0]) * WORLD_CELL, int(cell[1]) * WORLD_CELL, WORLD_CELL, WORLD_CELL)
		texture.set_meta("item_art", source)
		_cache[cache_key] = texture
	return _cache[cache_key]


static func _key(icon: Texture2D) -> String:
	if icon == null:
		return ""
	if _cells.is_empty():
		_cells = JSON.parse_string(FileAccess.get_file_as_string(CELLS))
	var path := icon.resource_path
	var at := Vector2.ZERO
	if icon is AtlasTexture:
		var atlas := icon as AtlasTexture
		path = atlas.atlas.resource_path
		at = atlas.region.position
	var key := "%s|%d,%d" % [path, int(at.x), int(at.y)]
	return key if _cells.has(key) else ""


static func _image(texture: Texture2D) -> Image:
	var id := texture.get_rid()
	if not _images.has(id):
		var image := texture.get_image()
		if image.is_compressed():
			image.decompress()
		_images[id] = image
	return _images[id]


static func _sized(image: Image, size: int, source: Texture2D) -> Texture2D:
	var texture := ImageTexture.create_from_image(image)
	texture.set_size_override(Vector2i(size, size))
	texture.set_meta("item_art", source)
	return texture
