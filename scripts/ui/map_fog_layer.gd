class_name MapFogLayer
extends TextureRect
## The park map's fog, laid over the map picture inside ParkMap's zoomed
## layers, one map pixel each. The look is drawn by map_fog.gdshader from
## MapFog's map state: parchment where you've never been, brown ink where
## you've only seen the country, full colour where you've walked.
##
## What's new since the map was last open inks in when it opens (play_reveal):
## spreading out from where you stand, with a warm ink front, and a page
## rustle. Then MapFog.mark_shown() catches the map up.

const SHADER := preload("res://scripts/ui/map_fog.gdshader")
## Seconds the ink takes to spread, for a little news and for a lot.
const REVEAL_MIN := 0.9
const REVEAL_MAX := 2.0
## Map pixels around each changed one that turn with it, so the edge's
## toasted rim moves with the reveal.
const SPREAD := 2

var _version := -1
var _base: Texture2D
var _progress := 1.0
var _duration := 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2(MapFog.SIZE)
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = SHADER
	_set_shader("map_size", Vector2(MapFog.SIZE))


## Draws over [param base] (the park map picture).
func set_base(base: Texture2D) -> void:
	_base = base
	_set_shader("base_map", base)


## A finer print of the land to sketch with (a sepia relief at the map's
## zoom); [param scale] and [param offset] take the map's 0..1 onto it.
## Without one, the sketch is drawn from the base picture.
func set_print(print: Texture2D, scale := Vector2.ONE, offset := Vector2.ZERO) -> void:
	_set_shader("has_print", print != null)
	_set_shader("print_tex", print)
	_set_shader("print_scale", scale)
	_set_shader("print_offset", offset)


## Brings the fog up to date. With [param animate] (the park map is on
## screen) and anything new since the map was last shown, inks the news in
## from [param here] (map pixel, may be Vector2.INF) and counts it as shown.
## Returns true if it started inking something in.
func refresh(here := Vector2.INF, animate := true) -> bool:
	var fresh := animate and MapFog.has_fresh()
	if _version == MapFog.version and not fresh:
		return false
	_version = MapFog.version
	var now := _state_texture(MapFog.map_state())
	texture = now
	_set_shader("new_state", now)
	if not fresh:
		_set_shader("old_state", now)
		_finish()
		return false
	_set_shader("old_state", _state_texture(MapFog.shown_state()))
	var order := _order(MapFog.shown_state(), MapFog.map_state(), here)
	_set_shader("order_map", ImageTexture.create_from_image(order.image))
	_duration = lerpf(REVEAL_MIN, REVEAL_MAX, clampf(float(order.count) / 1500.0, 0.0, 1.0))
	_progress = 0.0
	_set_shader("progress", 0.0)
	Sound.play("rustle", -8.0, 0.08, 1.2)
	MapFog.mark_shown()
	return true


func is_revealing() -> bool:
	return _progress < 1.0


## Jumps to the end of the inking (a test or a key press).
func skip() -> void:
	if is_revealing():
		_finish()


func _process(delta: float) -> void:
	if not is_revealing() or not is_visible_in_tree():
		return
	_progress = minf(1.0, _progress + delta / _duration)
	_set_shader("progress", _progress)
	if _progress >= 1.0:
		_finish()


func _finish() -> void:
	_progress = 1.0
	_set_shader("progress", 1.0)


func _set_shader(param: String, value: Variant) -> void:
	(material as ShaderMaterial).set_shader_parameter(param, value)


## The map state as a picture the shader reads: red is state * 100.
static func _state_texture(state: PackedByteArray) -> ImageTexture:
	var bytes := PackedByteArray()
	bytes.resize(state.size() * 4)
	for i in state.size():
		bytes[i * 4] = state[i] * 100
		bytes[i * 4 + 3] = 255
	return ImageTexture.create_from_image(Image.create_from_data(MapFog.SIZE.x, MapFog.SIZE.y, false, Image.FORMAT_RGBA8, bytes))


## When each changed pixel turns, 0..1 (red), alpha 255 where it does:
## nearest [param here] first, with a little grain so the front is ragged
## like ink soaking in. {image, count}.
static func _order(was: PackedByteArray, now: PackedByteArray, here: Vector2) -> Dictionary:
	var w := MapFog.SIZE.x
	var h := MapFog.SIZE.y
	var changed := PackedInt32Array()
	for i in now.size():
		if now[i] != was[i]:
			changed.append(i)
	var origin := here
	if origin == Vector2.INF or changed.is_empty():
		origin = Vector2(w, h) / 2.0
	var far := 1.0
	for i in changed:
		far = maxf(far, Vector2(i % w, i / w).distance_to(origin))
	var order := PackedFloat32Array()
	order.resize(w * h)
	order.fill(-1.0)
	for i in changed:
		var p := Vector2(i % w, i / w)
		var grain := fposmod(sin(p.x * 12.9898 + p.y * 78.233) * 43758.5453, 1.0)
		order[i] = clampf(p.distance_to(origin) / far * 0.85 + grain * 0.15, 0.0, 1.0)
	# the pixels beside each change turn with it (the rim moves with the edge)
	var front := changed
	for step in SPREAD:
		var next := PackedInt32Array()
		for i in front:
			var x := i % w
			var y := i / w
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var xx := x + o.x
				var yy := y + o.y
				if xx < 0 or yy < 0 or xx >= w or yy >= h:
					continue
				var j := yy * w + xx
				if order[j] < 0.0:
					order[j] = order[i]
					next.append(j)
		front = next
	var bytes := PackedByteArray()
	bytes.resize(w * h * 4)
	for i in w * h:
		if order[i] >= 0.0:
			bytes[i * 4] = roundi(order[i] * 255.0)
			bytes[i * 4 + 3] = 255
	return {"image": Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, bytes), "count": changed.size()}
