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
const WATER_LIGHT := preload("res://assets/sprites/valley/water_light.png")
const SNOW_CAP_SHADER := preload("res://assets/shaders/snow_cap.gdshader")

## Sprite folders whose pictures can hold snow on top: buildings, cars, camp
## gear, rocks and logs. Trees and plants have their own winter drawings.
## (The high country's own folders too: its camps, cabins and peaks stood
## bare on white ground in winter.)
const CAP_DIRS := ["buildings", "cars", "curry", "wawona", "el_portal", "glacier", "tuolumne", "ahwahnee", "lamon",
	"badger_pass", "crane_flat", "hub_buildings", "mariposa_grove", "may_lake", "merced_lake", "tioga",
	"vogelsang", "white_wolf", "lyell", "tuolumne_canyon", "scenery",
	"echo_creek", "fletcher_creek", "long_meadow", "mcgee_lake", "merced_river", "north_rim", "sunrise_lakes",
	"snow_creek"]
## Pictures that never hold snow: lit windows, shadows, the falls and walls,
## the painted ground, and the trees and plants.
const NO_CAP := ["glow", "shadow", "light", "window", "_fall_", "_mist_", "_wall", "ground_", "water", "pool", "rink",
	"snow_patch", "lift_rope", "lift_line", "clothesline", "_drop", "_view", "vista"]
const NO_CAP_PREFIX := ["tree_", "plant_", "garden_"]

## Snow this deep lies over whole roofs: a building whose roof
## tools/art32/snow_roofs.py found is drawn from <dir>/seasons/<name>_snow.png.
const ROOF_SNOW := 0.25
## The cliffs, peaks and domes have two (tools/blender/bake_formations.py).
## They stand higher than the map at their feet, so from ROCK_SNOW on, while it
## comes or melts, snow lies in their gullies, on their ledges and in the shade
## (<name>_thaw.png). They are deep in it (<name>_snow.png) while it loads the
## trees' boughs by DEEP_SNOW (see snow_on_branches).
const ROCK_SNOW := 0.05
const DEEP_SNOW := 0.75

## The evergreens hold snow (their winter drawing) once the snow on the
## ground is this deep, each tree a little later than the last (up to
## TREE_SNOW_SPREAD more), whatever the calendar says: spring up high
## still stands under a winter's snow, and a Valley winter before the first
## storm has bare green trees. Flowers are buried from FLOWER_SNOW (up to
## FLOWER_SNOW_SPREAD more) and come up as it melts.
const TREE_SNOW := 0.22
const TREE_SNOW_SPREAD := 0.18
const FLOWER_SNOW := 0.25
const FLOWER_SNOW_SPREAD := 0.35
## A season comes in over its last week: each tree and plant turns on a
## day of its own in the last TURN_DAYS days of the season before (the
## first oaks gold in late summer, the last on fall's first morning), and
## the ground's grade eases across the same days.
const TURN_DAYS := 7.0

## How a sprite's drawings change (see [method kind_of]).
enum Kind { OTHER, EVERGREEN, DECIDUOUS, FLOWER }

## Project the area's own cliff painting upside down into each basin.
## Ground pixels, from the far shore to the near shore. The water mask
## clips these rectangles and leaves trails, islands and dry sand alone.
const BASINS := {
	"mirror_lake": [Vector4(790, 590, 830, 340)],
	"tenaya_lake": [Vector4(1200, 560, 1660, 590)],
	"merced_lake": [Vector4(0, 780, 1690, 620)],
	"cathedral_lakes": [Vector4(440, 640, 940, 550), Vector4(1590, 1260, 850, 540)],
	"ostrander_lake": [Vector4(530, 420, 1200, 610)],
	"may_lake": [Vector4(320, 430, 1536, 420)],
}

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

## The flower barrels at the doors of Curry Village and Yosemite Village:
## in flower in spring and summer, rusty in fall (seasons/<name>_fall.png),
## and cut back (_winter.png) in winter and whenever snow this deep lies.
## They hold a snow cap like the rest of the camp.
const TUBS := "res://assets/sprites/curry/planter_"
const TUB_SNOW := 0.05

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
## texture name -> Kind
static var _kinds := {}

var _season := -1
var _date_key_int := -1
var _sprites: Array[Sprite2D] = []
## Sprites that take a snow cap, all sharing one material.
var _caps: Array[Sprite2D] = []
## The flower barrels (see [constant TUBS]) and each one's own picture.
var _tubs: Dictionary[Sprite2D, String] = {}
## The rock that is drawn whole under snow: the cliff paintings (a "...Wall"
## along the map's top, and the "...Drop" and "...Walls" that fall away below
## the north rim), the peaks and the domes (tools/blender).
var _rocks: Array[Sprite2D] = []
const WALLS := {"Wall": "_wall.png", "Drop": "_drop.png", "Walls": "_walls.png"}
static var _cap_material: ShaderMaterial
## Each capped sprite's own picture, for when the snow on its roof melts.
var _bare: Dictionary = {}
## Path of a snowed picture -> was it drawn (see [method _is_drawn]).
static var _drawn := {}
## base texture path -> the snow cap material lit through its normal map
## (null where it has none: those share _cap_material).
static var _lit_caps := {}
var _names: Array[String] = []
## Each dressed sprite's own number (0..1) from where it stands: when it
## turns and how deep the snow must be to whiten or bury it.
var _hashes := PackedFloat32Array()
## The snow lying now (Seasons.snow_now) as last dressed, and the game hour
## last dressed for, so the snow builds and the season turns as you watch.
var _snow := -1.0
var _hour_key := -1
## The day, its days left, its snow and the branches' that the trees, plants
## and flower barrels were last put in their looks for.
var _worn := []
## 0 bare, 1 capped, 2 whole roofs: what the snow-holding sprites wear now.
var _cap_state := -1
var _grounds: Array[CanvasItem] = []
## What the ground's snow was last eased toward at its edges (see
## _ease_snow_edges), so it is only set again when that changes.
var _snow_edge_key := 0
var _wet := 0.0
var _wet_wait := 0.0
var _heat := 0.0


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
				_hashes.append(spot_hash(sprite.global_position))
				continue
		if sprite is SeasonalBackdrop:
			continue
		if _is_drawn(path, "_thaw") or sprite.get_parent() == region and _is_wall(String(sprite.name), path) and _is_drawn(path, "_snow"):
			_rocks.append(sprite)
			continue
		if sprite.material == null and not sprite is SeasonalSprite and _holds_snow(path):
			_caps.append(sprite)
			if path.begins_with(TUBS):
				_tubs[sprite] = path
	for ground_name in ["GroundArt", "GroundPainting"]:
		var ground := region.get_node_or_null(ground_name) as Sprite2D
		if ground:
			ground.material = ShaderMaterial.new()
			(ground.material as ShaderMaterial).shader = GROUND_SHADER
			if region is Region:
				var id := (region as Region).region_id
				var mat := ground.material as ShaderMaterial
				if LitSprites.active() and BASINS.has(id):
					var basins: Array = BASINS[id]
					mat.set_shader_parameter("lake_wall", load("res://assets/sprites/valley/%s_wall.png" % id))
					mat.set_shader_parameter("basin", basins[0])
					if basins.size() > 1:
						mat.set_shader_parameter("second_basin", basins[1])
			(ground.material as ShaderMaterial).set_shader_parameter("water_shimmer", 1.0)
			(ground.material as ShaderMaterial).set_shader_parameter("water_light", WATER_LIGHT)
			_grounds.append(ground)
	# The needles and slabs lying on the ground (tools/hubs/dress_wilds.gd)
	# turn with it: each sprite uses its parent's material. So does the ground
	# past the map's edges (GroundApron).
	for path: String in ["Entities/WildDressing/GroundDetail", "GroundApron"]:
		var more := region.get_node_or_null(path) as CanvasItem
		if more:
			more.material = ShaderMaterial.new()
			(more.material as ShaderMaterial).shader = GROUND_SHADER
			_grounds.append(more)
	apply()


static func _is_wall(sprite_name: String, path: String) -> bool:
	for tail: String in WALLS:
		if sprite_name.ends_with(tail) and path.ends_with(WALLS[tail]):
			return true
	return false


func _process(delta: float) -> void:
	if _date_int() != _date_key_int:
		apply()
	_wet_wait -= delta
	if _wet_wait <= 0.0:
		_wet_wait = 0.5
		apply_wet()
		# A slow weather update suffices. Keep heat off snow and out
		# of overcast scenes even at the hottest time of day.
		var heat := 0.0
		if LitSprites.active() and GameClock.season == GameClock.Season.SUMMER and _wet <= 0.0:
			heat = smoothstep(80.0, 96.0, Climate.temperature_f()) * Sun.daylight() * (1.0 - Weather.clouds_now())
		if absf(heat - _heat) > 0.001:
			_heat = heat
			for ground in _grounds:
				(ground.material as ShaderMaterial).set_shader_parameter("heat", heat)
	# every frame (cheap: the day's snow is cached), so a jump of the clock
	# shows at once
	var snow := _snow_here()
	var hour_key := _date_key_int * 24 + int(Weather.clock_hour())
	if absf(snow - _snow) > 0.004 or hour_key != _hour_key:
		# (only the ground's grade and snow move; see _dress)
		_dress(snow)
	else:
		# areas come and go beside this one as you walk
		_ease_snow_edges()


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
	_wet_wait = 0.0
	_cap_state = -1
	_worn = []
	_lay_ice()
	_dress(_snow_here())


## Freezes the area's lakes on its painted ground, as far as they have by
## today (Seasons.ice_cover; see lake_ice.gdshaderinc).
func _lay_ice() -> void:
	var region := get_parent() as Region
	if region == null or region.indoors:
		return
	var ice := Seasons.ice_cover(-1, -1, region.region_id, region.hub_id)
	for ground in _grounds:
		if not ground is Sprite2D:
			continue
		var mat := ground.material as ShaderMaterial
		mat.set_shader_parameter("ice", ice)
		if ice <= 0.0:
			continue
		var flow: Variant = WaterFlow.of(region)
		mat.set_shader_parameter("has_flow", flow != null)
		if flow != null:
			mat.set_shader_parameter("flow_tex", flow.tex)
			mat.set_shader_parameter("flow_size", Vector2(flow.tex.get_size()) * WaterFlow.CELL)


## This area's own snow now (up high it lies deeper and longer), so an
## area laid beside you at a seam looks as it will when you walk into it.
func _snow_here() -> float:
	var region := get_parent() as Region
	if region:
		return Seasons.snow_now(-1.0, region.region_id, region.hub_id)
	return Seasons.snow_now()


## Puts each tree and plant in its look for the season (turning early in
## the season's last week, see [constant TURN_DAYS]) and for the snow
## lying now, grades the ground between this season and the next, and lays
## [param snow] on the ground and the roofs.
func _dress(snow: float) -> void:
	_snow = snow
	var hour := Weather.clock_hour()
	_hour_key = _date_key_int * 24 + int(hour)
	var left := days_left(hour)
	var region := get_parent() as Region
	var region_id := region.region_id if region else "_here"
	var hub_id := region.hub_id if region else ""
	# The trees, plants and roofs change only from one day to the next
	# (while you sleep), by the day's snow and the morning's season: one
	# swapping its picture in front of you would be a snap of its own. The
	# ground and the caps' snow ease through the day.
	var day_snow := Seasons.snow_cover(-1, -1, -1, region_id, hub_id)
	var day_left := days_left(float(GameClock.DAY_START_HOUR))
	var branch_snow := snow_on_branches(day_snow, region_id, hub_id)
	# (so they're gone through once a day: a hub has hundreds, and an area is
	# dressed every hour, and again when it's laid out after one)
	var worn := [_date_key_int, day_left, day_snow, branch_snow]
	if worn != _worn:
		_worn = worn
		_dress_sprites(day_left, day_snow, branch_snow)
		_plant_tubs(day_left, day_snow)
	var g := ground_look(left)
	var ploughed := (not HighCountry.is_high(region_id) or Park.is_open(SkiTouring.CLOSURE)) and not WinterRim.buried_road(region_id)
	for ground in _grounds:
		var mat := ground.material as ShaderMaterial
		mat.set_shader_parameter("tint", g["tint"])
		mat.set_shader_parameter("tint_amount", g["amount"])
		mat.set_shader_parameter("desaturate", g["desat"])
		mat.set_shader_parameter("frost", g["frost"])
		mat.set_shader_parameter("flower_fill", g["fill"])
		mat.set_shader_parameter("snow", snow)
		mat.set_shader_parameter("ploughed_roads", ploughed)
	_ease_snow_edges()
	if _cap_material == null:
		_cap_material = ShaderMaterial.new()
		_cap_material.shader = SNOW_CAP_SHADER
	_cap_material.set_shader_parameter("snow", snow)
	for mat: ShaderMaterial in _lit_caps.values():
		if mat:
			mat.set_shader_parameter("snow", snow)
	for rock in _rocks:
		if is_instance_valid(rock):
			_roof(rock, day_snow, branch_snow)
	var state := 0 if snow <= 0.0 else (2 if day_snow >= ROOF_SNOW else 1)
	if state == _cap_state:
		return
	_cap_state = state
	# No snow shader at all on a bare day: when snow melts off a cap, put the
	# sprite back to being lit by real light (LitSprites), or to no shader.
	# On initial setup with no snow, World._set_up_step attaches LitSprites
	# in budgeted slices right after, so we avoid stalling step 1 here.
	if snow > 0.0:
		for sprite in _caps:
			if not is_instance_valid(sprite):
				continue
			LitSprites.detach_sprite(sprite)
			_roof(sprite, day_snow, branch_snow)
			sprite.material = _cap_for(sprite, snow)
	else:
		for sprite in _caps:
			if not is_instance_valid(sprite):
				continue
			_roof(sprite, 0.0, 0.0)
			if sprite.material == _cap_material or sprite.material in _lit_caps.values():
				sprite.material = null
				LitSprites.attach_sprite(sprite)


## Puts each tree and plant in its look for the day (see _dress).
func _dress_sprites(day_left: float, day_snow: float, branch_snow: float) -> void:
	for i in _sprites.size():
		var sprite := _sprites[i]
		if not is_instance_valid(sprite):
			continue
		var h := _hashes[i]
		var tex := pick(_names[i], season_for(h, day_left), day_snow, h, branch_snow)
		# (not what the Valley School field put away: SchoolField)
		sprite.visible = tex != null and not sprite.has_meta("put_away")
		if tex and sprite.texture != tex:
			sprite.texture = tex
			if sprite.has_meta("lit"):
				LitSprites.attach_sprite(sprite)
			Wind.attach_sprite(sprite)


## Days left in the season, counting the hours of today (TURN_DAYS..0
## over the last week; 0 at the stroke of the new season).
static func days_left(hour := -1.0) -> float:
	if hour < 0.0:
		hour = Weather.clock_hour()
	# the waking day runs 6:00 to 2:00 the next morning (26:00)
	var gone := clampf((hour - GameClock.DAY_START_HOUR) / float(GameClock.PASS_OUT_HOUR - GameClock.DAY_START_HOUR), 0.0, 1.0)
	return GameClock.DAYS_PER_SEASON - GameClock.day + 1.0 - gone


## The season a sprite numbered [param h] (0..1) wears: the next one once
## the season has fewer than h * TURN_DAYS days left.
static func season_for(h: float, left := -1.0) -> int:
	var season := clampi(GameClock.season, 0, 3)
	if left < 0.0:
		left = days_left()
	if left < h * TURN_DAYS:
		return (season + 1) % 4
	return season


## The ground's grade, this season's easing into the next over its last
## TURN_DAYS days.
static func ground_look(left := -1.0) -> Dictionary:
	var season := clampi(GameClock.season, 0, 3)
	if left < 0.0:
		left = days_left()
	var a: Dictionary = GROUND_LOOKS[season]
	var t := smoothstep(0.0, 1.0, 1.0 - left / TURN_DAYS)
	if t <= 0.0:
		return a
	var b: Dictionary = GROUND_LOOKS[(season + 1) % 4]
	return {
		"tint": (a["tint"] as Color).lerp(b["tint"], t),
		"amount": lerpf(a["amount"], b["amount"], t),
		"desat": lerpf(a["desat"], b["desat"], t),
		"frost": lerpf(a["frost"], b["frost"], t),
		"fill": _fill_between(a["fill"], b["fill"], t),
	}


## How much snow the branches hold with [param snow] lying in
## [param region_id]: all of it through the winter and on a day it snows
## there, but the old drifts of spring and summer up high are long shaken
## off the trees unless they are still deep.
static func snow_on_branches(snow: float, region_id := "_here", hub_id := "") -> float:
	if GameClock.season == GameClock.Season.WINTER:
		return snow
	var w: Dictionary = Weather.today() if region_id == "_here" else Weather.at(region_id, hub_id)
	if float(w.snow) > 0.0:
		return snow
	return clampf((snow - 0.45) / 0.55, 0.0, 1.0)


## The flower-dot fill between two seasons': the dots fill one by one (the
## shader dithers on alpha), in the colour of whichever season fills them.
static func _fill_between(a: Color, b: Color, t: float) -> Color:
	if a.a <= 0.0:
		a = Color(b, 0.0)
	if b.a <= 0.0:
		b = Color(a, 0.0)
	return a.lerp(b, t)


## A number 0..1 of its own for a sprite standing at [param at].
static func spot_hash(at: Vector2) -> float:
	return float(posmod(hash(Vector2i(at.round())), 1000)) / 1000.0


## [param tex_name]'s picture for [param season] with [param snow] lying,
## for a sprite numbered [param h] (0..1; see [method spot_hash]): the
## evergreens hold snow when it lies deep enough, in any season, and stand
## green when it doesn't; the leafless trees and dead grass stay so under a
## spring's late snow; the flowers are buried. null: hidden.
static func pick(tex_name: String, season: int, snow: float, h := 0.5, branch_snow := -1.0) -> Texture2D:
	if branch_snow < 0.0:
		branch_snow = snow
	var look := _look_for(tex_name)
	if look.is_empty():
		return null
	var tex: Texture2D = look[season]
	match kind_of(tex_name):
		Kind.EVERGREEN:
			var snowed := branch_snow >= TREE_SNOW + h * TREE_SNOW_SPREAD
			# (winter's own drawing is the snowy one: bare, it wears fall's)
			tex = look[3] if snowed else look[mini(season, 2)]
		Kind.DECIDUOUS:
			if season == GameClock.Season.SPRING and snow >= FLOWER_SNOW + h * FLOWER_SNOW_SPREAD:
				tex = look[3]
		Kind.FLOWER:
			if snow >= FLOWER_SNOW + h * FLOWER_SNOW_SPREAD:
				tex = null
	return tex


## How [param tex_name]'s drawings change through the year: EVERGREEN only
## gains snow in winter (conifers, manzanita), DECIDUOUS turns in fall and is
## bare in winter, FLOWER is gone in winter.
static func kind_of(tex_name: String) -> Kind:
	if _kinds.has(tex_name):
		return _kinds[tex_name]
	var look := _look_for(tex_name)
	var kind := Kind.OTHER
	if not look.is_empty():
		var base := load(SPRITE_DIR + tex_name + ".png") as Texture2D
		if look[3] == null:
			kind = Kind.FLOWER
		elif look[3] != base and look[1] == base and look[2] == base:
			kind = Kind.EVERGREEN
		elif look[3] != base and look[2] != base:
			kind = Kind.DECIDUOUS
	_kinds[tex_name] = kind
	return kind


## Over the ground near an edge it shares with an area laid out beside it
## (World._thin_edges), the lying snow eases halfway to that area's own, so
## the two meet on the same depth instead of on a straight line where a high
## area's snow ends against a lower one's bare ground.
func _ease_snow_edges() -> void:
	var region := get_parent() as Region
	if region == null:
		return
	var edges: Array = region.get_meta("snow_edges", [])
	var bands := PackedVector4Array()
	var axes := PackedInt32Array()
	var others := PackedFloat32Array()
	for e: Array in edges:
		if bands.size() >= 8:
			break
		var other := e[5] as Region
		if not is_instance_valid(other):
			continue
		bands.append(Vector4(e[1], signf(e[2] - e[1]), e[3], e[4]))
		axes.append(e[0])
		others.append(Seasons.snow_now(-1.0, other.region_id, other.hub_id))
	var count := bands.size()
	var origin := region.global_position
	var key := hash([bands, axes, others, origin])
	if key == _snow_edge_key:
		return
	_snow_edge_key = key
	while bands.size() < 8:
		bands.append(Vector4.ZERO)
		axes.append(0)
		others.append(0.0)
	for ground in _grounds:
		var mat := ground.material as ShaderMaterial
		mat.set_shader_parameter("snow_edge_count", count)
		if count == 0:
			continue
		mat.set_shader_parameter("snow_edge", bands)
		mat.set_shader_parameter("snow_edge_axis", axes)
		mat.set_shader_parameter("snow_edge_other", others)
		mat.set_shader_parameter("snow_origin", origin)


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


## Plants the flower barrels for the season.
func _plant_tubs(left: float, snow: float) -> void:
	var region := get_parent() as Node2D
	for sprite: Sprite2D in _tubs:
		if not is_instance_valid(sprite):
			continue
		# (its spot on its own map: an area laid out beside you stands
		# elsewhere, and a barrel would turn and turn back)
		var h := spot_hash(region.to_local(sprite.global_position))
		var tex := tub_art(_tubs[sprite], season_for(h, left), snow)
		if sprite.texture == tex:
			continue
		sprite.texture = tex
		# its light and its snow cap go by the picture
		if sprite.has_meta("lit"):
			LitSprites.attach_sprite(sprite)
		_cap_state = -1


## A flower barrel's picture ([param base] is it in flower).
static func tub_art(base: String, season: int, snow: float) -> Texture2D:
	var tail := ""
	if season == GameClock.Season.WINTER or snow > TUB_SNOW:
		tail = "_winter"
	elif season == GameClock.Season.FALL:
		tail = "_fall"
	if tail.is_empty():
		return load(base)
	return load("%s/seasons/%s%s.png" % [base.get_base_dir(), base.get_file().get_basename(), tail])


## Puts [param sprite]'s snowed picture on (see [method snowed]), or its own
## back.
func _roof(sprite: Sprite2D, snow: float, boughs: float) -> void:
	if sprite.region_enabled or sprite.hframes > 1 or sprite.vframes > 1:
		return
	var bare: Texture2D = _bare.get(sprite, sprite.texture)
	var look := snowed(bare.resource_path, snow, boughs)
	if look == bare.resource_path:
		sprite.texture = bare
		_bare.erase(sprite)
	elif look != sprite.texture.resource_path:
		_bare[sprite] = bare
		sprite.texture = load(look)


## The picture that stands for the one at [param path] while [param snow]
## lies in its area and [param boughs] of it on the trees (0 to 1): itself if
## there is too little, or if none was drawn for it.
static func snowed(path: String, snow: float, boughs: float) -> String:
	if path.ends_with(WALLS["Drop"]):  # far below the rim, it is the Valley floor's snow
		snow = Seasons.snow_cover(-1, -1, -1, "yosemite_village")
	var look := ""
	if _is_drawn(path, "_thaw"):
		look = "" if snow <= ROCK_SNOW else "_snow" if boughs >= DEEP_SNOW else "_thaw"
	elif snow >= ROOF_SNOW and _is_drawn(path, "_snow"):
		look = "_snow"
	return _drawing(path, look) if look != "" else path


## Where the drawing [param look] ("_snow", "_thaw") of the picture at
## [param path] is, if there is one.
static func _drawing(path: String, look: String) -> String:
	return "%s/seasons/%s%s.png" % [path.get_base_dir(), path.get_file().get_basename(), look]


static func _is_drawn(path: String, look: String) -> bool:
	var file := _drawing(path, look)
	if not _drawn.has(file):
		_drawn[file] = ResourceLoader.exists(file)
	return _drawn[file]


## Takes in the buildings a story overlay has just stood in [param region]
## (StoryContent comes after this dressing looked round), so snow lies on
## their roofs too: only those with a roof drawn under snow.
static func take_in_roofs(region: Node, added: Array[Node]) -> void:
	for dressing in region.get_children():
		if not dressing.get_script() == load("res://scripts/world/seasonal_dressing.gd"):
			continue
		for node in added:
			for sprite: Sprite2D in node.find_children("*", "Sprite2D", true, false):
				if sprite.texture == null or sprite.material != null or sprite in dressing._caps:
					continue
				var path := sprite.texture.resource_path
				if _holds_snow(path) and _is_drawn(path, "_snow"):
					dressing._caps.append(sprite)
					dressing._cap_state = -1
		if dressing._cap_state == -1:
			dressing._dress(dressing._snow_here())


## The snowed pictures the scene at [param scene_path] will want in area
## [param region_id] today, so World can load them in the background before it
## is set up, like its light maps (LitSprites.normals_for_scene).
static func snows_for_scene(scene_path: String, region_id: String) -> Array[String]:
	var found: Array[String] = []
	var snow := Seasons.snow_cover(-1, -1, -1, region_id)
	var boughs := snow_on_branches(snow, region_id)
	for dep in ResourceLoader.get_dependencies(scene_path):
		var art: String = dep.get_slice("::", dep.get_slice_count("::") - 1)
		if not (_holds_snow(art) or WALLS.values().any(func(tail: String) -> bool: return art.ends_with(tail))):
			continue
		var look := snowed(art, snow, boughs)
		if look != art and not ResourceLoader.has_cached(look):
			found.append(look)
	return found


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
