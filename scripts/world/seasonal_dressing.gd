extends Node
## Makes a hand-built region follow the seasons without rebuilding its scene.
## Region adds one as a child. It finds the Ahwahnee-style trees and plants by
## their texture and swaps in the season's version from
## assets/sprites/ahwahnee/seasons/ (made by tools/hubs/build_seasonal_art.gd):
## black oaks go gold in fall and bare in winter, dogwoods bloom only in
## spring, wildflowers dry out in fall and vanish in winter, the garden beds
## and meadow grass turn, and the conifers pick up snow. It also grades the
## painted ground (GroundArt) with a small shader: dry and golden in fall,
## cool and frosted in winter. As the winter's snow builds up
## (Seasons.snow_cover) it lies on the ground in drifts and on the tops of
## roofs, cars, rocks, logs and signs (a small shader on each; deeper snow
## covers whole roofs, drawn by tools/art32/snow_roofs.py), and it melts
## away in early spring. Only sprites change. Collision and foraging don't.

const SPRITE_DIR := "res://assets/sprites/ahwahnee/"
const SEASON_DIR := SPRITE_DIR + "seasons/"
const SEASON_NAMES := ["spring", "summer", "fall", "winter"]
const GROUND_SHADER := preload("res://assets/shaders/seasonal_ground.gdshader")
const SNOW_CAP_SHADER := preload("res://assets/shaders/snow_cap.gdshader")

## Sprite folders whose pictures can hold snow on top: buildings, cars, camp
## gear, rocks and logs. Trees and plants have their own winter drawings.
## (The high country's own folders too: its camps, cabins and peaks stood
## bare on white ground in winter.)
const CAP_DIRS := ["buildings", "cars", "curry", "wawona", "el_portal", "glacier", "tuolumne", "ahwahnee", "lamon",
	"badger_pass", "crane_flat", "hub_buildings", "mariposa_grove", "may_lake", "merced_lake", "tioga",
	"vogelsang", "white_wolf", "lyell", "tuolumne_canyon"]
## Pictures that never hold snow: lit windows, shadows, the falls and walls,
## the painted ground, and the trees and plants.
const NO_CAP := ["glow", "shadow", "light", "window", "_fall_", "_mist_", "_wall", "ground_", "water", "pool", "rink",
	"snow_patch", "lift_rope", "lift_line", "clothesline", "_drop", "_view", "vista"]
const NO_CAP_PREFIX := ["tree_", "plant_", "garden_"]

## Snow this deep lies over whole roofs: a building whose roof
## tools/art32/snow_roofs.py found is drawn from <dir>/seasons/<name>_snow.png.
const ROOF_SNOW := 0.25

## Regions that don't get the shimmer on their water (Tuolumne's river runs by
## its own "water_flow" instead; see the shader).
const STILL_WATER := ["tuolumne_meadows"]

## Sprites with no place in a season: they are hidden, not swapped.
const HIDDEN_IN_WINTER := [
	"plant_lupine", "plant_paintbrush", "plant_wildflowers_a", "plant_wildflowers_b",
	"plant_wildflowers_c", "plant_cornlily",
]

## The wildflowers and shrubs that are only there to be seen part of the
## year (tools/art32/trees32/plants32.py; its hidden() prints this): sprite
## name -> the seasons (0 spring .. 3 winter) it is hidden in. Snow plants
## come up as the snow goes and are gone by fall; goldenrod and asters wait
## for late summer; the poppies and camas are spring's alone.
const HIDDEN := {
	"plant_bilberry": [3],
	"plant_cushion_a": [3],
	"plant_cushion_b": [3],
	"plant_mountain_pride": [3],
	"plant_lupine_high": [3],
	"plant_snow_plant": [2, 3],
	"plant_shooting_star": [2, 3],
	"plant_milkweed": [0, 3],
	"plant_cow_parsnip": [3],
	"plant_goldenrod": [0, 3],
	"plant_mules_ears": [3],
	"plant_monkeyflower": [2, 3],
	"plant_leopard_lily": [0, 2, 3],
	"plant_fireweed": [0, 3],
	"plant_elephant_heads": [0, 2, 3],
	"plant_aster": [0, 3],
	"plant_columbine": [2, 3],
	"plant_camas": [1, 2, 3],
	"plant_poppy": [1, 2, 3],
	"plant_alpine_gold": [0, 2, 3],
}

## Ground grade per season: tint, tint strength, desaturation, frost, and the
## colour that covers the painted wildflower dots (transparent keeps them).
## Spring is the fresh green of the snowmelt; by midsummer the Valley's
## meadows are drying toward straw (the wet ones and the high country stay
## greener, and the grade pulls grass hardest); fall is gold.
const GROUND_LOOKS := [
	{"tint": Color(0.62, 0.92, 0.45), "amount": 0.08, "desat": 0.0, "frost": 0.0, "fill": Color(0, 0, 0, 0)},
	{"tint": Color(0.88, 0.8, 0.48), "amount": 0.14, "desat": 0.05, "frost": 0.0, "fill": Color(0, 0, 0, 0)},
	{"tint": Color(0.93, 0.74, 0.34), "amount": 0.5, "desat": 0.12, "frost": 0.0, "fill": Color(0.5, 0.45, 0.2, 1)},
	{"tint": Color(0.62, 0.72, 0.86), "amount": 0.34, "desat": 0.5, "frost": 0.2, "fill": Color(0.42, 0.55, 0.45, 1)},
]

## texture name -> [spring, summer, fall, winter] texture, or null to hide.
static var _looks := {}

var _season := -1
var _date_key_int := -1
var _sprites: Array[Sprite2D] = []
## Sprites that take a snow cap, all sharing one material.
var _caps: Array[Sprite2D] = []
static var _cap_material: ShaderMaterial
## Each capped sprite's own picture, for when the snow on its roof melts.
var _bare: Dictionary = {}
## base texture path -> its snowed-roof picture, or null.
static var _roofs := {}
## base texture path -> the snow cap material lit through its normal map
## (null where it has none: those share _cap_material).
static var _lit_caps := {}
var _names: Array[String] = []
var _grounds: Array[CanvasItem] = []
var _wet := 0.0
var _wet_wait := 0.0


func _ready() -> void:
	var region := get_parent()
	for node in region.find_children("*", "Sprite2D", true, false):
		var sprite := node as Sprite2D
		if sprite.texture == null:
			continue
		var path := sprite.texture.resource_path
		if path.begins_with(SPRITE_DIR) and path.get_base_dir() + "/" == SPRITE_DIR:
			var tex_name := path.get_file().get_basename()
			if not _look_for(tex_name).is_empty():
				_sprites.append(sprite)
				_names.append(tex_name)
				continue
		if sprite.material == null and not sprite is SeasonalSprite and _holds_snow(path):
			_caps.append(sprite)
	for ground_name in ["GroundArt", "GroundPainting"]:
		var ground := region.get_node_or_null(ground_name) as Sprite2D
		if ground:
			ground.material = ShaderMaterial.new()
			(ground.material as ShaderMaterial).shader = GROUND_SHADER
			# a region whose painted river runs (see the shader)
			(ground.material as ShaderMaterial).set_shader_parameter("flow", region.get_meta("water_flow", Vector2.ZERO))
			if region is Region:
				RiverFlow.apply(ground.material as ShaderMaterial, (region as Region).region_id)
			# and the rest shimmer (STILL_WATER keeps theirs as painted)
			var still: bool = region is Region and (region as Region).region_id in STILL_WATER
			(ground.material as ShaderMaterial).set_shader_parameter("water_shimmer", 0.0 if still else 1.0)
			_grounds.append(ground)
	# The needles and slabs lying on the ground (tools/hubs/dress_wilds.gd)
	# turn with it: each sprite uses its parent's material.
	var detail := region.get_node_or_null("Entities/WildDressing/GroundDetail") as CanvasItem
	if detail:
		detail.material = ShaderMaterial.new()
		(detail.material as ShaderMaterial).shader = GROUND_SHADER
		_grounds.append(detail)
	apply()


func _process(delta: float) -> void:
	if _date_int() != _date_key_int:
		apply()
	_wet_wait -= delta
	if _wet_wait <= 0.0:
		_wet_wait = 0.5
		apply_wet()


## Rain on the painted ground (see the shader): how wet it is, whether rain
## is still falling, and the dull sky the puddles hold. Twice a second, since
## the puddles dry out through the morning after rain.
func apply_wet() -> void:
	var wet := Seasons.wetness()
	if wet <= 0.0 and _wet <= 0.0:
		return
	_wet = wet
	var rain: float = Weather.rain_now()
	var pal := ClimbSky.palette(Sun.gradient_progress() * 24.0)
	var sky: Color = (pal.mid as Color).lerp(pal.low, 0.35)
	sky = sky.lerp(Color(0.6, 0.63, 0.66), 0.7 if rain > 0.0 else 0.35)
	for ground in _grounds:
		var mat := ground.material as ShaderMaterial
		mat.set_shader_parameter("wet", wet)
		mat.set_shader_parameter("rain", rain)
		mat.set_shader_parameter("puddle_sky", sky)


static func _date_int() -> int:
	return (GameClock.year * 4 + GameClock.season) * 64 + GameClock.day


## Dresses everything for the clock's current season and today's snow.
func apply() -> void:
	_date_key_int = _date_int()
	_season = clampi(GameClock.season, 0, 3)
	for i in _sprites.size():
		var sprite := _sprites[i]
		if not is_instance_valid(sprite):
			continue
		var look: Array = _look_for(_names[i])
		var tex: Texture2D = look[_season]
		sprite.visible = tex != null
		if tex and sprite.texture != tex:
			sprite.texture = tex
			if sprite.has_meta("lit"):
				LitSprites.attach_sprite(sprite)
			Wind.attach_sprite(sprite)
	var g: Dictionary = GROUND_LOOKS[_season]
	for ground in _grounds:
		var mat := ground.material as ShaderMaterial
		mat.set_shader_parameter("tint", g["tint"])
		mat.set_shader_parameter("tint_amount", g["amount"])
		mat.set_shader_parameter("desaturate", g["desat"])
		mat.set_shader_parameter("frost", g["frost"])
		mat.set_shader_parameter("flower_fill", g["fill"])
	_wet_wait = 0.0
	# this area's own snow (up high it lies deeper and longer), so an area
	# laid beside you at a seam looks as it will when you walk into it
	var region := get_parent() as Region
	var snow := Seasons.snow_cover(-1, -1, -1, region.region_id, region.hub_id) if region else Seasons.snow_cover()
	for ground in _grounds:
		(ground.material as ShaderMaterial).set_shader_parameter("snow", snow)
	if _cap_material == null:
		_cap_material = ShaderMaterial.new()
		_cap_material.shader = SNOW_CAP_SHADER
	_cap_material.set_shader_parameter("snow", snow)
	for mat: ShaderMaterial in _lit_caps.values():
		if mat:
			mat.set_shader_parameter("snow", snow)
	# No snow shader at all on a bare day: when snow melts off a cap, put the
	# sprite back to being lit by real light (LitSprites), or to no shader.
	# On initial setup with no snow, World._set_up_step attaches LitSprites
	# in budgeted slices right after, so we avoid stalling step 1 here.
	if snow > 0.0:
		for sprite in _caps:
			if not is_instance_valid(sprite):
				continue
			LitSprites.detach_sprite(sprite)
			_roof(sprite, snow >= ROOF_SNOW)
			sprite.material = _cap_for(sprite, snow)
	else:
		for sprite in _caps:
			if not is_instance_valid(sprite):
				continue
			_roof(sprite, false)
			if sprite.material == _cap_material or sprite.material in _lit_caps.values():
				sprite.material = null
				LitSprites.attach_sprite(sprite)


## The snow cap material for [param sprite]: lit through its normal map as
## LitSprites lit it before the snow (on High), so it keeps its relief and
## doesn't stand brighter than the lit things round it.
func _cap_for(sprite: Sprite2D, snow: float) -> ShaderMaterial:
	var bare: Texture2D = _bare.get(sprite, sprite.texture)
	var path := bare.resource_path
	if not LitSprites.active():
		return _cap_material
	if not _lit_caps.has(path):
		var normal := LitSprites.normal_for(path)
		var mat: ShaderMaterial = null
		if normal:
			mat = ShaderMaterial.new()
			mat.shader = SNOW_CAP_SHADER
			mat.set_shader_parameter("normal_map", normal)
			mat.set_shader_parameter("lit", true)
			mat.set_shader_parameter("snow", snow)
		_lit_caps[path] = mat
	var lit: ShaderMaterial = _lit_caps[path]
	if lit:
		sprite.light_mask |= LitSprites.LIT_LAYER
		return lit
	return _cap_material


## Puts [param sprite]'s snowed roof on (or back off).
func _roof(sprite: Sprite2D, snowed: bool) -> void:
	if not snowed:
		if _bare.has(sprite):
			sprite.texture = _bare[sprite]
			_bare.erase(sprite)
		return
	if _bare.has(sprite) or sprite.region_enabled or sprite.hframes > 1 or sprite.vframes > 1:
		return
	var path := sprite.texture.resource_path
	if not _roofs.has(path):
		var roof := "%s/seasons/%s_snow.png" % [path.get_base_dir(), path.get_file().get_basename()]
		_roofs[path] = load(roof) if ResourceLoader.exists(roof) else null
	if _roofs[path] != null:
		_bare[sprite] = sprite.texture
		sprite.texture = _roofs[path]


## True if a sprite drawn from [param path] can hold snow on top.
static func _holds_snow(path: String) -> bool:
	if path == "res://assets/sprites/info_sign.png":
		return true
	var parts := path.trim_prefix("res://assets/sprites/").split("/")
	if parts.size() != 2 or not parts[0] in CAP_DIRS:
		return false
	var file := parts[1]
	for word: String in NO_CAP:
		if file.contains(word):
			return false
	for prefix: String in NO_CAP_PREFIX:
		if file.begins_with(prefix):
			return false
	return true


## The four textures for a base sprite, or [] if it has no seasonal versions.
## Seasons without a drawing keep the base sprite.
static func _look_for(tex_name: String) -> Array:
	if _looks.has(tex_name):
		return _looks[tex_name]
	var base := load(SPRITE_DIR + tex_name + ".png") as Texture2D
	var look := []
	var any := false
	for s in 4:
		var path: String = SEASON_DIR + "%s_%s.png" % [tex_name, SEASON_NAMES[s]]
		if ResourceLoader.exists(path):
			look.append(load(path))
			any = true
		elif (s == 3 and tex_name in HIDDEN_IN_WINTER) or (HIDDEN.has(tex_name) and s in HIDDEN[tex_name]):
			look.append(null)
			any = true
		else:
			look.append(base)
	if not any:
		look = []
	_looks[tex_name] = look
	return look
