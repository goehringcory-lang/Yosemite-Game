class_name PixelScale
extends RefCounted
## Draws a person smaller (a child, someone carried on your back) with art of
## that size instead of a scaled sprite. A sprite at scale 0.8 shows its art
## pixels at uneven sizes, some one screen pixel wide and some two, next to
## art drawn at its true size; a sheet resized once, frame by frame and
## nearest-neighbour, keeps every pixel one art pixel and every colour the
## sheet's own. Its normal map is resized the same way, so the smaller person
## is lit like everyone else.
##
##   PixelScale.shrink(sprite, 0.8)   # after CharacterSheet.setup

## Sheets and normal maps already resized: "path@factor" -> Texture2D.
static var _sheets := {}
## Lit materials for resized sheets: "path@factor" -> ShaderMaterial.
static var _materials := {}


## Gives [param sprite] (already set up with its sheet, hframes and vframes)
## its sheet resized by [param factor], drawn at scale 1, with its offset
## scaled to match so the feet stay where they were. Nothing changes at a
## factor of 1.
static func shrink(sprite: Sprite2D, factor: float) -> void:
	if sprite == null or sprite.texture == null or is_equal_approx(factor, 1.0) or factor <= 0.0:
		return
	var art := sprite.texture.resource_path
	var resized := sheet(sprite.texture, sprite.hframes, sprite.vframes, factor)
	if resized == null:
		sprite.scale = Vector2(factor, factor)
		return
	sprite.texture = resized
	sprite.offset = (sprite.offset * factor).round()
	sprite.scale = Vector2.ONE
	var lit := _lit_material(art, sprite.hframes, sprite.vframes, factor)
	if sprite.has_meta("lit"):
		# LitSprites' material was for the full-size sheet
		LitSprites.detach_sprite(sprite)
	if lit:
		sprite.material = lit
		sprite.light_mask |= LitSprites.LIT_LAYER


## [param texture] (a sheet of [param hframes] x [param vframes] frames) with
## every frame resized by [param factor], nearest-neighbour.
static func sheet(texture: Texture2D, hframes: int, vframes: int, factor: float) -> Texture2D:
	var key := "%s@%s@%dx%d" % [texture.resource_path, factor, hframes, vframes]
	if texture.resource_path != "" and _sheets.has(key):
		return _sheets[key]
	var image := texture.get_image()
	if image == null:
		return null
	if image.is_compressed():
		image.decompress()
	var cell := Vector2i(image.get_width() / maxi(hframes, 1), image.get_height() / maxi(vframes, 1))
	var small := Vector2i(maxi(1, roundi(cell.x * factor)), maxi(1, roundi(cell.y * factor)))
	var out := Image.create_empty(small.x * hframes, small.y * vframes, false, image.get_format())
	for y in vframes:
		for x in hframes:
			var frame := image.get_region(Rect2i(Vector2i(x, y) * cell, cell))
			frame.resize(small.x, small.y, Image.INTERPOLATE_NEAREST)
			out.blit_rect(frame, Rect2i(Vector2i.ZERO, small), Vector2i(x, y) * small)
	var result := ImageTexture.create_from_image(out)
	if texture.resource_path != "":
		_sheets[key] = result
	return result


static func _lit_material(art: String, hframes: int, vframes: int, factor: float) -> ShaderMaterial:
	if art == "" or not LitSprites.active():
		return null
	var key := "%s@%s" % [art, factor]
	if _materials.has(key):
		return _materials[key]
	var mat: ShaderMaterial = null
	var base := LitSprites.material_for(art)
	var normal := LitSprites.normal_for(art)
	if base and normal:
		mat = base.duplicate() as ShaderMaterial
		mat.set_shader_parameter("normal_map", sheet(normal, hframes, vframes, factor))
	_materials[key] = mat
	return mat
