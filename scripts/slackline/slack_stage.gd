class_name SlackStage
extends TextureRect
## The slackline's world: the real country beyond (VistaPicture), the ground
## running away under the line, the trees, boulders and tents each at their own
## distance, and layers
## for what the screen draws itself (the line, the walker, the weather). It is
## all painted into one picture of 960 x 540, the game's own pixels, so
## nothing in it is ever finer or coarser than a pixel and the cards over it
## stay clean.
##
## SlacklineMinigame makes one, moves [member view] along, and connects to
## [signal people], [signal walker] and [signal air] to draw on it.

const SCENERY := preload("res://scripts/slackline/slackline_scenery.gd")
const GROUND := preload("res://assets/shaders/slack_ground.gdshader")
const TRUNK := preload("res://assets/shaders/slack_trunk.gdshader")
const BARK := preload("res://assets/minigames/bark.png")
const SPRITE_SHADER := "shader_type canvas_item;
uniform vec4 air : source_color;
uniform vec3 shade = vec3(0.5, 0.54, 0.76);
varying flat vec2 how;
void vertex() { how = COLOR.rg; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.5) { discard; }
	COLOR = vec4(mix(c.rgb * mix(vec3(1.0), shade, how.g), air.rgb, how.r), 1.0);
}"
## How far off things fade into the air, metres, and how much.
const HAZE_FROM := 12.0
const HAZE_TO := 72.0
const HAZE := 0.46
## How far the country behind slides across the walk, in game pixels.
const SLIDE := 14.0
const SIZE := Vector2(480, 270)

## Draw what's far off, the shadows on the ground, the watchers, the line and
## the walker, then what's in the air.
signal back_drawn(ci: CanvasItem)
signal floor_drawn(ci: CanvasItem)
signal people(ci: CanvasItem)
signal walker(ci: CanvasItem)
signal air(ci: CanvasItem)

var view := SlackView.new()
var light: SlacklineLight
var scene := {}
var time := 0.0
## Moves the whole picture (a shake), in menu units.
var shake := Vector2.ZERO

var _pal := {}
var _terrain := {}
var _season := 1
var _snow := 0.0
var _port: SubViewport
var _root: Control
var _vista: VistaPicture
var _vista_at := Vector2.ZERO
var _haze := Color.WHITE
var _back: Control
var _ground: ColorRect
var _floor: Control
var _things: Control
var _beams: Control
var _people: Control
var _walker: Control
var _air: Control
var _litter: Control
var _sprites := {}
var _atlases := {}
var _bits: SlackAtlas
var _bit_list: Array[Dictionary] = []
var _land := {}
var _sprite_mat: ShaderMaterial
var _items: Array[_Item] = []
var _far_half := 0.4


## Something standing in the clearing.
class _Item extends Control:
	var stage: SlackStage
	var x := 0.0
	var along := 0.0
	var sprite: SlackSprite
	## Drawn in turn, for a flickering fire.
	var frames: Array[SlackSprite] = []
	var flip := false
	var flat := false
	## How far in the shade it stands, 0..1.
	var dark := 0.0
	var width := 1.0
	var at := Vector2.ZERO
	var units := 1.0
	var z := 1.0

	func place() -> void:
		z = stage.view.z_of(along)
		visible = z > SlackView.NEAR
		if not visible:
			return
		units = stage.view.scale_at(z)
		at = stage.view.at(x, stage.view.ground(), z)
		visible = absf(at.x - 240.0) < 260.0 + width * units
		if visible:
			queue_redraw()

	func _draw() -> void:
		var pic := sprite
		if not frames.is_empty():
			pic = frames[int(stage.time * 8.0) % frames.size()]
		pic.draw(self, at, units, flip, Color(stage.haze_at(z), dark, 0))


## A tree: its trunk is a shader, and its limbs are pictures hung all round it,
## the far ones in its shade.
class _Tree extends _Item:
	var trunk: Dictionary
	var tall := 22.0
	var trunk_rect: ColorRect
	var before: Control
	## SlacklineScenery.crown_of, from the top down, and their pictures.
	var limbs: Array[Dictionary] = []
	var pics: SlackAtlas

	func _ready() -> void:
		before = Control.new()
		before.mouse_filter = Control.MOUSE_FILTER_IGNORE
		before.material = stage._sprite_mat
		before.draw.connect(func() -> void: _hang(before, true))
		add_child(before)

	func place() -> void:
		super()
		if not visible:
			return
		before.queue_redraw()
		var ppm := units * 2.0
		var half: float = trunk.half
		var w := ceilf(half * 2.6 * ppm / 2.0) * 2.0 + 2.0
		var top := maxf(0.0, floorf((at.y - tall * units) * 2.0))
		var foot := roundf(at.y * 2.0) + 1.0
		trunk_rect.position = Vector2(roundf(at.x * 2.0) - w * 0.5, top) * 0.5
		trunk_rect.size = Vector2(w, maxf(foot - top, 2.0)) * 0.5
		var mat: ShaderMaterial = trunk_rect.material
		mat.set_shader_parameter("size", Vector2(w, maxf(foot - top, 2.0)))
		mat.set_shader_parameter("ppm", ppm)
		var far := stage.haze_at(z)
		for i in 4:
			mat.set_shader_parameter(["base", "lit", "dark", "shade"][i], (trunk.colors[i] as Color).lerp(stage.air_color(), far))
		mat.set_shader_parameter("ink", Color("2a1b14").lerp(stage.air_color(), far))

	func _draw() -> void:
		_hang(self, false)

	func _hang(ci: CanvasItem, front: bool) -> void:
		var haze := stage.haze_at(z)
		var blow := stage.light.wind() if stage.light else 0.0
		for b in limbs:
			if b.front != front:
				continue
			var size := units * float(b.size)
			var y := at.y - float(b.h) * units
			if y < -1.2 * size or y > at.y:
				continue
			var nod := sin(stage.time * (0.9 + 0.2 * b.side) + float(b.h) + x) * blow * 0.05 * units
			pics.draw(ci, b.cell, Vector2(at.x + float(b.off) * units + nod, y + absf(nod) * 0.4), size, b.side < 0.0, Color(haze, b.dark, 0), b.reach)


func _ready() -> void:
	UiScale.fit(self)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_port = SubViewport.new()
	_port.size = Vector2i(SIZE * 2.0)
	_port.disable_3d = true
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_port.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(_port)
	_root = Control.new()
	_root.scale = Vector2(2, 2)
	_root.size = SIZE
	_port.add_child(_root)
	_vista = VistaPicture.new()
	_vista.size = SIZE * 2.0
	_vista.scale = Vector2(0.5, 0.5)
	_root.add_child(_vista)
	_ground = ColorRect.new()
	_ground.material = ShaderMaterial.new()
	_ground.material.shader = GROUND
	_root.add_child(_ground)
	_back = _layer(_draw_back)
	_floor = _layer(_draw_floor)
	_litter = _layer(_draw_litter)
	_things = _layer(Callable())
	_beams = _layer(func() -> void: light.beams(_beams, time, 1.0 - 0.8 * float(_terrain.get("open", 0.2))) if light else null)
	_beams.material = CanvasItemMaterial.new()
	_beams.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_people = _layer(func() -> void: people.emit(_people))
	_walker = _layer(func() -> void: walker.emit(_walker))
	_air = _layer(func() -> void: air.emit(_air))
	_sprite_mat = ShaderMaterial.new()
	_sprite_mat.shader = Shader.new()
	_sprite_mat.shader.code = SPRITE_SHADER
	_litter.material = _sprite_mat
	texture = _port.get_texture()


func _layer(paint: Callable) -> Control:
	var c := Control.new()
	c.size = SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if paint.is_valid():
		c.draw.connect(paint)
	_root.add_child(c)
	return c


# ------------------------------------------------------------------ painting

## Sets the far country for [param prof] (SlacklineScenery.profile_for), and
## everything's colours, for the light of [param pal].
func paint(pal: Dictionary, prof: Dictionary, light_now: SlacklineLight, snow: float) -> void:
	_pal = pal
	light = light_now
	_terrain = prof.terrain
	_season = GameClock.season
	_snow = snow
	_sprites.clear()
	_atlases.clear()
	_show_vista(prof)
	var water: String = _terrain.get("water", "none")
	scene = {"horizon": SCENERY.FOOT, "water": Rect2(6, SCENERY.FOOT, 468, 8) if water != "none" else Rect2()}
	var kind: String = _terrain.get("ground", "duff")
	var cols := SCENERY.floor_colors(_terrain, pal, _season, snow)
	var g: ShaderMaterial = _ground.material
	g.set_shader_parameter("cols", PackedColorArray(cols.slice(0, 5)))
	g.set_shader_parameter("worn", PackedColorArray(cols.slice(5)))
	g.set_shader_parameter("path", 0.0 if kind == "granite" else 1.0)
	g.set_shader_parameter("rock", 1.0 if kind == "granite" and snow <= 0.3 else 0.0)
	g.set_shader_parameter("grain", 0.0 if kind == "granite" or snow > 0.3 else 1.0)
	g.set_shader_parameter("shade", lerpf(0.76, 0.12, float(_terrain.get("open", 0.2))))
	g.set_shader_parameter("ice", 1.0 if water == "lake" and snow > 0.3 else 0.0)
	g.set_shader_parameter("sky_col", pal.low)
	g.set_shader_parameter("sunlit", Vector3(1.03, 1.0, 0.95) if snow > 0.3 else Vector3(1.13, 1.05, 0.9))
	g.set_shader_parameter("deep", ClimbProps._lit(Color("1c4a5c"), pal))
	g.set_shader_parameter("air", _haze)
	_sprite_mat.set_shader_parameter("air", _haze)
	_bits = SlackAtlas.make(MiniArt.lit(MiniArt.sprite("%s%s.png" % [SCENERY.WOODS, SCENERY.litter_of(_terrain, _season, snow)]), pal), SCENERY.BIT_CELL, SCENERY.BIT_FOOT, SCENERY.BIT_PPM)


## Puts the painted view of the real country behind it all, its level line on
## the camera's horizon, looking on the area's bearing.
func _show_vista(prof: Dictionary) -> void:
	_vista.show_view(prof.vista)
	var hour := float(_pal.get("hour", 12.0))
	_vista.set_light(hour, _season, {"clouds": light.clouds, "rain": light.rain, "snow": light.snow})
	_vista.set_snow(_snow)
	_vista.set_moonlight(1.6)
	var m := _vista.meta
	# one texel of the painting to one game pixel, so it is drawn at twice the panorama's own size
	var wide := VistaPicture.size_of(m).x * 2.0
	var x := SIZE.x - VistaPicture.x_of(m, float(prof.bearing)) * 2.0
	_vista_at = Vector2(clampf(x, SIZE.x * 2.0 - wide + SLIDE, -SLIDE) if wide > SIZE.x * 2.0 + SLIDE * 2.0 else (SIZE.x * 2.0 - wide) * 0.5,
		SlackView.HORIZON * 2.0 - VistaPicture.horizon_of(m) * 2.0).round()
	var h: Vector3 = VistaPicture.light(hour).haze
	# the air between here and the trees is less blue than the air of ten miles
	_haze = Color(h.x, h.y, h.z).lerp((_pal.low as Color).lerp(_pal.mid, 0.45), 0.4)
	var grey := clampf(light.clouds * 0.4 + light.rain * 0.3 + light.snow * 0.3, 0.0, 0.7) * (1.0 - light.night)
	_haze = _haze.lerp(Color(0.66, 0.71, 0.78), grey)


## Sets out what stands along [param line]: [param kind] is the far tree
## ("ponderosa pine", or whatever TravelSlackline tied to), [param camp] pitches
## Camp 4 round it, and [param prize] is the six-pack's stump, if there is one.
func set_out(line: Dictionary, kind: String, camp: bool, prize: Image = null) -> void:
	view.set_line(line)
	for it in _items:
		_things.remove_child(it)
		it.queue_free()
	_items.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + int(line.meters)
	var young: bool = line.get("young", false)
	var list := SCENERY.things(_terrain, float(line.meters), 5, camp, _season, _snow)
	_land = SCENERY.reach_of(_terrain, float(line.meters))
	_bit_list = SCENERY.litter(_terrain, float(line.meters), 5, _snow)
	list.append({"x": 0.0, "along": float(line.meters) + SlackView.TREE_GAP, "tree": SCENERY.species_of(kind), "young": young, "anchor": true})
	if prize != null:
		list.append({"x": 1.55, "along": float(line.meters) + 0.9, "image": prize, "ppm": 72.0})
	if camp:
		var fire := MiniArt.sprite("buildings/camp4_fire_ring.png")
		var frames: Array[Image] = []
		for i in 4:
			frames.append(fire.get_region(Rect2i(i * 56, 0, 56, 60)))
		list.append({"x": -2.9, "along": float(line.meters) + 3.4, "images": frames, "ppm": 40.0})
	# the far ones first, so the near ones stand in front of them
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.along > b.along)
	for spec in list:
		var it: _Item = _tree(spec, rng) if spec.has("tree") else _thing(spec)
		it.stage = self
		it.x = spec.x
		it.along = spec.along
		it.mouse_filter = Control.MOUSE_FILTER_IGNORE
		it.material = _sprite_mat
		if spec.has("image"):
			it.name = "Prize"
		if spec.get("anchor", false):
			_far_half = (it as _Tree).trunk.half
		_items.append(it)
		_things.add_child(it)


func _thing(spec: Dictionary) -> _Item:
	var it := _Item.new()
	it.flip = spec.get("flip", false)
	it.flat = spec.get("small", false)
	it.dark = spec.get("dark", 0.0)
	if spec.has("images"):
		for im: Image in spec.images:
			it.frames.append(SlackSprite.make(MiniArt.lit(im, _pal), spec.ppm, Vector2(28, 58)))
		it.sprite = it.frames[0]
	elif spec.has("image"):
		it.sprite = SlackSprite.standing(spec.image, spec.ppm)
	else:
		if not _sprites.has(spec.sprite):
			_sprites[spec.sprite] = SlackSprite.standing(MiniArt.lit(MiniArt.sprite(spec.sprite), _pal), 1.0)
		var shared: SlackSprite = _sprites[spec.sprite]
		it.sprite = shared.at_scale(spec.ppm)
	it.width = it.sprite.size.x / it.sprite.ppm
	return it


func _tree(spec: Dictionary, rng: RandomNumberGenerator) -> _Item:
	var it := _Tree.new()
	var young: bool = spec.get("young", false)
	var sp: String = spec.tree
	it.trunk = SCENERY.trunk_of(sp, young)
	if not young:
		it.trunk.half = float(it.trunk.half) * rng.randf_range(0.85, 1.1)
	it.trunk["colors"] = it.trunk.cols.map(func(hex: String) -> Color: return ClimbProps._lit(Color(hex), _pal))
	it.tall = 8.5 if young else 24.0
	it.width = 5.0
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = TRUNK
	mat.set_shader_parameter("bark", it.trunk.bark)
	mat.set_shader_parameter("relief", BARK)
	mat.set_shader_parameter("half_w", it.trunk.half)
	mat.set_shader_parameter("tall", it.tall)
	mat.set_shader_parameter("seed", rng.randf() * 40.0)
	mat.set_shader_parameter("snow", _snow)
	rect.material = mat
	it.trunk_rect = rect
	it.add_child(rect)
	it.limbs = SCENERY.crown_of(sp, it.trunk, it.tall, young, rng)
	if not it.limbs.is_empty():
		it.pics = _boughs(SCENERY.boughs_of(sp, it.trunk.crown, _season, _snow))
	return it


## The row of boughs called [param name], in today's light.
func _boughs(name: String) -> SlackAtlas:
	if not _atlases.has(name):
		_atlases[name] = SlackAtlas.make(MiniArt.lit(MiniArt.sprite("%s%s.png" % [SCENERY.WOODS, name]), _pal), SCENERY.BOUGH_CELL, SCENERY.BOUGH_ROOT, SCENERY.BOUGH_PPM)
	return _atlases[name]


# ------------------------------------------------------------------ per frame

## The colour things fade to with distance.
func air_color() -> Color:
	return _haze


func haze_at(z: float) -> float:
	return HAZE * smoothstep(HAZE_FROM, HAZE_TO, z)


## Half the far tree's width in metres.
func far_half() -> float:
	return _far_half


## Swaps the picture on the far stump.
func set_prize(im: Image) -> void:
	for it in _items:
		if it.name == "Prize":
			it.sprite = SlackSprite.standing(im, it.sprite.ppm)


## Moves everything to where [member view] says and redraws it.
func update(delta: float) -> void:
	time += delta
	_root.position = (shake * 2.0).round()
	for it in _items:
		it.place()
	var top := float(scene.get("horizon", SCENERY.FOOT)) + 3.0
	_ground.position = Vector2(0, top)
	_ground.size = Vector2(SIZE.x, SIZE.y - top)
	var g: ShaderMaterial = _ground.material
	g.set_shader_parameter("size", _ground.size * 2.0)
	g.set_shader_parameter("top", top * 2.0)
	g.set_shader_parameter("horizon", SlackView.HORIZON * 2.0)
	g.set_shader_parameter("focal", SlackView.F * 2.0)
	g.set_shader_parameter("middle", view.at(view.side(), 0.0, 1.0).x * 2.0)
	g.set_shader_parameter("side", view.side())
	g.set_shader_parameter("eye", SlackView.EYE - view.ground())
	g.set_shader_parameter("walked", view.progress * view.meters - view.walker_z())
	g.set_shader_parameter("clock", time)
	for key: String in ["end", "shore", "bank"]:
		g.set_shader_parameter(key, _land.get(key, 0.0))
	g.set_shader_parameter("drop", 1.0 if _land.get("drop", false) else 0.0)
	if not _vista.meta.is_empty():
		var slide := roundf((1.0 - view.progress * 2.0) * SLIDE)
		_vista.set_camera(_vista_at + Vector2(slide if VistaPicture.size_of(_vista.meta).x * 2.0 > SIZE.x * 2.0 + SLIDE * 2.0 else 0.0, 0.0), 2.0)
	if light:
		g.set_shader_parameter("sun", light.strength if light.night < 0.5 else light.strength * 0.5)
		g.set_shader_parameter("wet", clampf(light.rain * 1.4, 0.0, 1.0))
	for c: Control in [_back, _floor, _litter, _beams, _people, _walker, _air]:
		c.queue_redraw()


func _draw_back() -> void:
	if scene.is_empty():
		return
	light.sky(_back, time)
	if not _land.get("drop", false):
		light.haze(_back, _haze, _ground.position.y)
	back_drawn.emit(_back)


## The tufts, cones and stones on the ground, the far ones first.
func _draw_litter() -> void:
	var g := view.ground()
	for b in _bit_list:
		var z := view.z_of(b.along)
		if z > 26.0:
			continue
		if z < 2.6:
			break
		var at := view.at(b.x, g, z)
		if absf(at.x - 240.0) < 252.0:
			_bits.draw(_litter, b.cell, at, view.scale_at(z) * float(b.size), b.flip, Color(haze_at(z), 0, 0))


## Which way the sun throws a shadow, in metres across per metre of height.
func shadow_run() -> float:
	return clampf(light.shadow_run, -1.6, 1.6)


func shadow_color() -> Color:
	var s := light.strength
	return Color(SlacklineLight.SHADOW, clampf(0.5 * s + 0.12, 0.0, 0.5))


## The shadows lying on the ground: a soft pool under everything, and the big
## trees' long ones.
func _draw_floor() -> void:
	var ci := _floor
	if light == null:
		return
	var sh := shadow_color()
	var g := view.ground()
	for it in _items:
		if not it.visible:
			continue
		var w := it.width * it.units * (0.4 if it.flat else 0.55)
		if it is _Tree:
			w = float((it as _Tree).trunk.half) * it.units * 1.7
			if light.strength > 0.1:
				var tree := it as _Tree
				var half: float = tree.trunk.half
				var reach := shadow_run() * 9.0
				var near := it.z * 1.05
				ci.draw_colored_polygon(PackedVector2Array([view.at(it.x, g, it.z + half * 0.6), view.at(it.x, g, it.z - half * 0.6),
					view.at(it.x + reach, g, near - half * 0.4), view.at(it.x + reach, g, near + half * 0.4)]), sh)
		oval(ci, it.at, w, maxf(w * 0.18, 0.5), Color(sh, sh.a * 0.8))
	floor_drawn.emit(ci)


## A flat ellipse on the ground.
static func oval(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color) -> void:
	if rx < 0.6:
		return
	var pts := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, col)
