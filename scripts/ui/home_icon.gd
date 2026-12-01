class_name HomeIcon
extends RefCounted
## A 16 px cabin with a gold star, for the cards that say something new came
## to your homestead (HUD, ItemToasts). Drawn once, in code.

static var _texture: Texture2D


static func texture() -> Texture2D:
	if _texture:
		return _texture
	var ink := Color("2a1b14")
	var log := Color("8a5f3a")
	var log_hi := Color("b0804e")
	var roof := Color("9a6a3e")
	var gold := Color("f1cf6a")
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	# walls
	image.fill_rect(Rect2i(2, 8, 12, 7), ink)
	image.fill_rect(Rect2i(3, 9, 10, 5), log)
	for y in [10, 12]:
		image.fill_rect(Rect2i(3, y, 10, 1), log_hi)
	image.fill_rect(Rect2i(7, 11, 2, 3), ink)
	# roof
	for i in 5:
		image.fill_rect(Rect2i(1 + i, 8 - i, 14 - i * 2, 1), ink)
		if i > 0 and i < 4:
			image.fill_rect(Rect2i(2 + i, 8 - i, 12 - i * 2, 1), roof)
	# the star
	image.fill_rect(Rect2i(12, 0, 1, 5), gold)
	image.fill_rect(Rect2i(10, 2, 5, 1), gold)
	_texture = ImageTexture.create_from_image(image)
	return _texture
