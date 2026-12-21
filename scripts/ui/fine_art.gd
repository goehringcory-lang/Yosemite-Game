class_name FineArt
extends Node
## The UI's art at the game's own grain. Menus are laid out at half the screen's
## size and drawn twice as big (UiScale), so a picture painted at its menu size
## shows with every pixel doubled. The pieces in assets/ui are painted at twice
## that size instead, and handed out here reporting half of it: nine-slice
## margins and layouts stay in menu pixels, and one art pixel lands on one
## screen pixel. Load UI art through tex(), never with load().
##
## Also an autoload: the themes name their pictures as resources, so it swaps
## those over when the game starts.

const THEMES := ["res://assets/ui/theme.tres", "res://assets/ui/paper.tres"]

static var _cache := {}


## [param path]'s picture, sized in menu pixels.
static func tex(path: String) -> Texture2D:
	if not _cache.has(path):
		var image: Image = (load(path) as Texture2D).get_image()
		var texture := ImageTexture.create_from_image(image)
		texture.set_size_override(image.get_size() / UiScale.FACTOR)
		_cache[path] = texture
	return _cache[path]


func _ready() -> void:
	for path: String in THEMES:
		var theme: Theme = load(path)
		for type in theme.get_stylebox_type_list():
			for name in theme.get_stylebox_list(type):
				var box := theme.get_stylebox(name, type) as StyleBoxTexture
				if box and box.texture is CompressedTexture2D:
					box.texture = tex(box.texture.resource_path)
