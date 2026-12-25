class_name LitSprites
extends RefCounted
## Gives sprites their normal maps (assets/normals/, made by tools/normals) so
## real light shades them: the sun (SunLight) by day, lamps and fires
## (NightLight) after dark. A slope toward the light brightens and a slope
## away dims, while flat ground stays as painted (see lit.gdshaderinc), so a
## sprite without a normal map looks just as it did.
##
## World calls [method attach] on each region's first visit, after the
## seasons have dressed it, and [method attach_sprite] for the player.
## Only on High graphics (the Forward+ renderer): Low stays as painted.

const SHADER := preload("res://assets/shaders/lit_sprite.gdshader")
const DRAWN_SHADER := preload("res://assets/shaders/lit_drawn.gdshader")
const SPRITE_DIR := "res://assets/sprites/"
const NORMAL_DIR := "res://assets/normals/"
## The light layer only lit sprites are on, so the sun (SunLight) shapes them
## and leaves everything without a normal map alone.
const LIT_LAYER := 1 << 9
## How much relief the animals drawn frame by frame get (drawn_material).
const DRAWN_RELIEF := 0.3

## Art path -> its ShaderMaterial, shared by every sprite drawn from it.
static var _materials := {}
## Set to false to keep everything unlit (tests and the renderer comparison).
static var enabled := true
## Cached renderer check (-1 unset, 0 gl_compatibility, 1 Forward+/Mobile).
static var _renderer_high := -1


## True when the game shades sprites with real light.
static func active() -> bool:
	if not enabled:
		return false
	if _renderer_high < 0:
		_renderer_high = 1 if RenderingServer.get_current_rendering_method() != "gl_compatibility" else 0
	return _renderer_high == 1


static func attach(region: Node) -> void:
	if not active():
		return
	for sprite in sprites_in(region):
		attach_sprite(sprite)
	attach_ground(region)


## The sprites in [param region] that attach() goes over (World gives them
## their material a slice a frame while a region is set up beside a seam).
static func sprites_in(region: Node) -> Array[Sprite2D]:
	var sprites: Array[Sprite2D] = []
	for node in region.find_children("*", "Sprite2D", true, false):
		sprites.append(node as Sprite2D)
	return sprites


## The normal map on [param region]'s painted ground, the rest of attach().
static func attach_ground(region: Node) -> void:
	if not active():
		return
	for ground_name in ["GroundArt", "GroundPainting"]:
		var ground := region.get_node_or_null(ground_name) as Sprite2D
		if ground and ground.material is ShaderMaterial and ground.texture:
			var normal := normal_for(ground.texture.resource_path)
			if normal:
				(ground.material as ShaderMaterial).set_shader_parameter("normal_map", normal)
				ground.light_mask |= LIT_LAYER


## Puts the lit material on one sprite if its art has a normal map and it has
## no material of its own (the seasonal ground, snow caps, glows keep theirs).
## Returns true if it did.
static func attach_sprite(sprite: Sprite2D) -> bool:
	if not active() or sprite == null or sprite.texture == null:
		return false
	if sprite.material != null and not sprite.has_meta("lit"):
		return false
	var mat := material_for(sprite.texture.resource_path)
	if mat == null:
		if sprite.has_meta("lit"):
			detach_sprite(sprite)
		return false
	sprite.material = mat
	sprite.light_mask |= LIT_LAYER
	sprite.set_meta("lit", true)
	return true


## Takes the lit material off a sprite again (the snow cap needs it).
static func detach_sprite(sprite: Sprite2D) -> void:
	if sprite.has_meta("lit"):
		sprite.material = null
		sprite.light_mask &= ~LIT_LAYER
		sprite.remove_meta("lit")


## The lit material for sprites drawn from [param art], or null if it has no
## normal map.
static func material_for(art: String) -> ShaderMaterial:
	if _materials.has(art):
		return _materials[art]
	var mat: ShaderMaterial = null
	var normal := normal_for(art)
	if normal:
		mat = ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("normal_map", normal)
		# trees and plants sway in the wind through this same material
		mat.set_shader_parameter("sway", Wind.lean_for(art))
	_materials[art] = mat
	return mat


## The lit material for a node that draws frames of [param art] (a sheet
## with a normal map) in its own _draw(): Critters, the Wanderers, Falcons
## (see lit_drawn.gdshader). Null on Low graphics, or if the art has no
## normal map.
static func drawn_material(art: String) -> ShaderMaterial:
	if not active():
		return null
	var key := "drawn:" + art
	if _materials.has(key):
		return _materials[key]
	var mat: ShaderMaterial = null
	var normal := normal_for(art)
	var sheet := load(art) as Texture2D if ResourceLoader.exists(art) else null
	if normal and sheet:
		mat = ShaderMaterial.new()
		mat.shader = DRAWN_SHADER
		mat.set_shader_parameter("normal_map", normal)
		mat.set_shader_parameter("sheet_size", sheet.get_size())
		# a small animal is nearly all rounded edge, so full relief shades it
		# half black: a touch of it is enough to model a body in the sun
		mat.set_shader_parameter("relief", DRAWN_RELIEF)
	_materials[key] = mat
	return mat


## The normal maps the sprites of the scene at [param scene_path] will want,
## so World can load them in the background before the scene is set up
## (loading them as it is set up stalls a frame for tens of milliseconds).
static func normals_for_scene(scene_path: String) -> Array[String]:
	var found: Array[String] = []
	if not active():
		return found
	for dep in ResourceLoader.get_dependencies(scene_path):
		var art: String = dep.get_slice("::", dep.get_slice_count("::") - 1)
		if not art.begins_with(SPRITE_DIR) or _materials.has(art):
			continue
		var path := NORMAL_DIR + art.trim_prefix(SPRITE_DIR)
		if not ResourceLoader.has_cached(path) and ResourceLoader.exists(path):
			found.append(path)
	return found


## The normal map painted for [param art], or null. A cliff's snowy drawing
## (SeasonalDressing) is the same rock, and is lit through the bare one's.
static func normal_for(art: String) -> Texture2D:
	if not art.begins_with(SPRITE_DIR):
		return null
	for of: String in [art, SeamBackdrop.bare_path(art)]:
		var path := NORMAL_DIR + of.trim_prefix(SPRITE_DIR)
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null
