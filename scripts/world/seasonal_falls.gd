class_name SeasonalFalls
extends Node
## Makes a region's waterfalls follow the snowmelt (Seasons.waterfall_flow):
## full and roaring in late spring, thinner through the summer, and a dark
## stain on dry rock through most of fall. Region adds one as a child. It
## finds the falls by their drawings (an AnimatedSprite2D whose frames are
## *_fall_N.png), the mist at their feet (*_mist_N.png), the rivers' cascades
## ([constant CASCADES]), and the mist particles and their roar (AmbientFx
## "mist"), and dresses them each day. The drawings give the shapes; shaders
## draw the moving water in them.
## Water painted on the ground that the falls feed dries with them (see
## [constant DRY_AREAS]): Yosemite Creek's bed below the Lower Fall turns to
## cobbles, and Mirror Lake shrinks to the sandy meadow it becomes each late
## summer. Only the drawing changes; the scenes are never rebuilt.

const FLOW_SHADER := preload("res://assets/shaders/waterfall_flow.gdshader")
const MIST_SHADER := preload("res://assets/shaders/fall_mist.gdshader")
const CASCADE_SHADER := preload("res://assets/shaders/cascade_flow.gdshader")
const WHEEL_SHADER := preload("res://assets/shaders/water_wheel.gdshader")

## Texture pixels waterfall_flow.gdshader draws past a fall's picture, on each
## side (the veil of spray) and below it (the boiling foot).
const SPREAD := 64.0
const FOOT := 36.0
## How much larger than its picture fall_mist.gdshader draws the mist: wider
## about the middle, taller from the foot.
const MIST_GROW := Vector2(1.7, 2.0)

## Falls whose picture reaches above the cliff they pour over (or past the
## map's edge): the texture pixels of it to leave out, so they start at the rim
## and not in the sky.
const LIPS := {"WapamaFall": 112.0, "TueeulalaFall": 84.0, "RancheriaFall": 100.0, "SentinelFall": 58.0}

## The rivers' cascades, by their picture's name: where the river comes in and
## where it lands, half its width at each, in texture pixels (as painted by
## tools/hubs/glen_aulin_cascades.py and tuolumne_canyon_water.py), and how far
## apart its steps are in art pixels. They're fed by the whole high country,
## so they thin through the summer but never stop.
const CASCADES := {
	"white_cascade": {"from": Vector2(368, 322), "to": Vector2(40, 36), "half": Vector2(16, 74), "step": 28.0},
	"tuolumne_falls": {"from": Vector2(214, 60), "to": Vector2(10, 60), "half": Vector2(28, 40), "step": 20.0},
	"tuolumne_falls_202x42": {"from": Vector2(193, 21), "to": Vector2(9, 21), "half": Vector2(10, 14), "step": 18.0},
	"california_falls": {"from": Vector2(352, 220), "to": Vector2(32, 36), "half": Vector2(20, 34), "step": 22.0},
	"leconte_falls": {"from": Vector2(416, 236), "to": Vector2(32, 52), "half": Vector2(18, 92), "step": 44.0},
	"waterwheel_falls": {"from": Vector2(800, 400), "to": Vector2(32, 32), "half": Vector2(18, 30), "step": 40.0},
}

## Which Seasons.FALLS kind each region's fall is. Anything not listed is
## "yosemite".
const KINDS := {
	"bridalveil_fall": "steady",
	"four_mile_trailhead": "ephemeral", # Sentinel Fall
	"curry_village": "ephemeral", # Staircase Falls
	"the_ahwahnee": "ephemeral", # Royal Arch Cascade
	"hetch_hetchy": "wapama", # Wapama Falls
}

## Falls in a region with a different kind from the region's own, by the
## start of the node's name (the fall, its mist and its spray): Hetch Hetchy
## has two, and Tueeulala dries up while Wapama keeps a thin flow.
const NAMED_KINDS := {
	"hetch_hetchy": {"Tueeulala": "tueeulala"},
}

## The falls in an overlook's far view, in the order its material has them
## (vista.gdshader's falls), by the painting.
const VISTA_KINDS := {
	"res://assets/sprites/glacier/vista.png": ["yosemite", "steady", "steady"], # Yosemite, Vernal, Nevada
	"res://assets/sprites/glacier/dewey_vista.png": ["ephemeral"], # Ribbon Fall
	"res://assets/sprites/valley/tunnel_vista.png": ["steady"], # Bridalveil Fall
	"res://assets/sprites/valley/hetch_hetchy_gorge.png": ["steady", "steady"], # O'Shaughnessy Dam's outlets
}

## Speed in art pixels per second and how readily the falling sheets
## twist in a crosswind. Bridalveil fans out and Wapama holds together.
const CURTAINS := {
	"steady": Vector2(29.0, 1.75),
	"wapama": Vector2(43.0, 0.55),
	"tueeulala": Vector2(31.0, 1.4),
	"ephemeral": Vector2(24.0, 1.5),
	"yosemite": Vector2(37.0, 1.0),
}

## Painted water that dries up, per region: the area (ground texture pixels),
## how it dries (0 a cobbled creek bed, 1 sand and meadow), and the flow at
## which it starts to (it is all dry at 0).
const DRY_AREAS := {
	"yosemite_village": {"rect": Rect2(1336, 0, 208, 1590), "kind": 0, "from": 0.35},
	"mirror_lake": {"rect": Rect2(790, 590, 830, 340), "kind": 1, "from": 0.5},
}

var kind := "yosemite"
var flow := 1.0

var _falls: Array[AnimatedSprite2D] = []
## The rivers' cascades and Waterwheel Falls' wheels.
var _cascades: Array[AnimatedSprite2D] = []
var _mists: Array[AnimatedSprite2D] = []
var _mist_alpha: Array[float] = []
var _spray: Array[AmbientFx] = []
## The droplets and rainbow beside each spray (FallSpray).
var _bows: Array[FallSpray] = []
## The overlooks' far views (their materials) -> their falls' kinds.
var _vistas := {}
var _date_key := -1
var _region_id := ""
var _dry_area := {}
var _ground: ShaderMaterial


func _ready() -> void:
	var region := get_parent()
	if region is Region:
		_region_id = (region as Region).region_id
		kind = KINDS.get(_region_id, "yosemite")
		_dry_area = DRY_AREAS.get((region as Region).region_id, {})
	var ground := region.get_node_or_null("GroundArt") as CanvasItem
	if ground and ground.material is ShaderMaterial and not _dry_area.is_empty():
		_ground = ground.material
		var rect: Rect2 = _dry_area["rect"]
		_ground.set_shader_parameter("dry_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
		_ground.set_shader_parameter("dry_kind", _dry_area["kind"])
	for node in region.find_children("*", "AnimatedSprite2D", true, false):
		var sprite := node as AnimatedSprite2D
		var art := _art_name(sprite)
		var cascade := art.trim_suffix(".png").rstrip("0123456789").trim_suffix("_")
		if CASCADES.has(cascade):
			var spec: Dictionary = CASCADES[cascade]
			var mat := _dress(sprite, CASCADE_SHADER)
			mat.set_shader_parameter("from", spec["from"])
			mat.set_shader_parameter("to", spec["to"])
			mat.set_shader_parameter("half_width", spec["half"])
			mat.set_shader_parameter("step_length", spec["step"])
			_cascades.append(sprite)
		elif cascade == "waterwheel_plume":
			_dress(sprite, WHEEL_SHADER)
			_cascades.append(sprite)
		elif art.contains("_fall_") or cascade == "cascade": # Royal Arch Cascade
			_dress_fall(sprite)
		elif art.contains("_mist_") or cascade == "mist":
			_dress(sprite, MIST_SHADER)
			_grow(sprite, func(size: Vector2) -> Rect2:
				return Rect2(size.x * (1.0 - MIST_GROW.x) * 0.5, size.y * (1.0 - MIST_GROW.y), size.x * MIST_GROW.x, size.y * MIST_GROW.y))
			_mists.append(sprite)
			_mist_alpha.append(sprite.modulate.a)
	for node in region.find_children("*", "Sprite2D", true, false):
		var view := (node as Sprite2D).material as ShaderMaterial
		var painting := view.get_shader_parameter("painting") as Texture2D if view else null
		if painting and VISTA_KINDS.has(painting.resource_path):
			_vistas[view] = VISTA_KINDS[painting.resource_path]
	for node in region.find_children("*", "CPUParticles2D", true, false):
		if node is AmbientFx and (node as AmbientFx).effect == "mist":
			_spray.append(node)
	for spray in _spray:
		var bow := FallSpray.new()
		bow.name = "FallSpray"
		bow.area = spray.area
		bow.kind = _kind_of(spray)
		bow.position = spray.position
		spray.add_sibling.call_deferred(bow)
		_bows.append(bow)
	apply()


func _process(_delta: float) -> void:
	if GameClock.season * 64 + GameClock.day != _date_key:
		apply()


## Takes [param sprite] as one of the region's falls, for a fall added after
## the region was set up (BackdropFall, from a story overlay).
func add_fall(sprite: AnimatedSprite2D) -> void:
	if sprite in _falls:
		return
	_dress_fall(sprite)
	# It hangs on the backdrop, miles off: just the water.
	(sprite.material as ShaderMaterial).set_shader_parameter("near", 0.0)
	apply()


func _dress_fall(sprite: AnimatedSprite2D) -> void:
	var mat := _dress(sprite, FLOW_SHADER)
	mat.set_shader_parameter("lip", LIPS.get(str(sprite.name), 0.0))
	_grow(sprite, func(size: Vector2) -> Rect2: return Rect2(-SPREAD, 0.0, size.x + 2.0 * SPREAD, size.y + FOOT))
	_falls.append(sprite)


func _dress(sprite: AnimatedSprite2D, shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	sprite.material = mat
	return mat


## Tells the renderer how large [param sprite]'s shader really draws it (the
## rect [param grown] makes of its picture's size), so it isn't dropped while
## its picture is off the screen but its spray isn't.
func _grow(sprite: AnimatedSprite2D, grown: Callable) -> void:
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, 0)
	var rect: Rect2 = grown.call(tex.get_size())
	rect.position += sprite.offset - (tex.get_size() * 0.5 if sprite.centered else Vector2.ZERO)
	RenderingServer.canvas_item_set_custom_rect(sprite.get_canvas_item(), true, rect)


## The kind of fall [param node] is (its name, else the region's).
func _kind_of(node: Node) -> String:
	for key: String in NAMED_KINDS.get(_region_id, {}):
		if str(node.name).begins_with(key):
			return NAMED_KINDS[_region_id][key]
	return kind


## Dresses the falls for today's flow.
func apply() -> void:
	_date_key = GameClock.season * 64 + GameClock.day
	flow = Seasons.waterfall_flow(kind)
	var frost := Seasons.fall_ice()
	for cascade in _cascades:
		var runs := WaterwheelPlume.strength() if cascade is WaterwheelPlume else lerpf(0.3, 1.0, Seasons.snowmelt())
		(cascade.material as ShaderMaterial).set_shader_parameter("flow", runs)
	for fall in _falls:
		var fall_kind := _kind_of(fall)
		var curtain: Vector2 = CURTAINS.get(fall_kind, CURTAINS.yosemite)
		var fall_flow := Seasons.waterfall_flow(fall_kind)
		var dry := fall_flow <= 0.0
		var mat := fall.material as ShaderMaterial
		mat.set_shader_parameter("fall_speed", curtain.x)
		mat.set_shader_parameter("wind_response", curtain.y)
		mat.set_shader_parameter("flow", fall_flow)
		mat.set_shader_parameter("dry", dry)
		mat.set_shader_parameter("frost", frost)
		# A dry stain doesn't move.
		if dry:
			fall.pause()
		elif not fall.is_playing():
			fall.play()
	for i in _mists.size():
		var mist_flow := Seasons.waterfall_flow(_kind_of(_mists[i]))
		_mists[i].visible = mist_flow > 0.0
		_mists[i].modulate.a = _mist_alpha[i] * lerpf(0.6, 1.0, mist_flow)
		(_mists[i].material as ShaderMaterial).set_shader_parameter("flow", mist_flow)
	for spray in _spray:
		var spray_kind := _kind_of(spray)
		var spray_flow := Seasons.waterfall_flow(spray_kind)
		spray.emitting = spray_flow > 0.0
		spray.modulate.a = lerpf(0.4, 1.0, spray_flow)
		for child in spray.get_children():
			if child is SoundEmitter:
				# Heard in proportion to the water coming down.
				(child as SoundEmitter).flow_kind = spray_kind
				(child as SoundEmitter)._refresh_level()
	for view: ShaderMaterial in _vistas:
		var flows: Array = _vistas[view].map(func(k: String) -> float: return Seasons.waterfall_flow(k))
		flows.resize(6)
		view.set_shader_parameter("fall_flow", PackedFloat32Array(flows.map(func(f: Variant) -> float: return f if f else 0.0)))
	for bow in _bows:
		bow.flow = Seasons.waterfall_flow(bow.kind)
		bow.visible = bow.flow > 0.0
		bow.apply()
	if _ground:
		_ground.set_shader_parameter("dry_amount", 1.0 - clampf(flow / float(_dry_area["from"]), 0.0, 1.0))


## True if the painted water at [param at] (a world position in
## [param region]) has dried up today, so there's nothing to fish in.
static func dried_up(region: Region, at: Vector2) -> bool:
	var area: Dictionary = DRY_AREAS.get(region.region_id, {})
	if area.is_empty():
		return false
	var flow := Seasons.waterfall_flow(KINDS.get(region.region_id, "yosemite"))
	var rect: Rect2 = area["rect"]
	# Within the area, away from the edges where the drying fades out.
	return rect.grow(-64.0).has_point(at - region.global_position) and flow / float(area["from"]) < 0.25


## The file name of the sprite's first frame, or "".
static func _art_name(sprite: AnimatedSprite2D) -> String:
	var frames := sprite.sprite_frames
	if frames == null or not frames.has_animation(sprite.animation) or frames.get_frame_count(sprite.animation) == 0:
		return ""
	var tex := frames.get_frame_texture(sprite.animation, 0)
	return tex.resource_path.get_file() if tex else ""
