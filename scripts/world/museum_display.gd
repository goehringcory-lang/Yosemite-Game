class_name MuseumDisplay
extends Node2D
## What moves on one of the Yosemite Museum's displays (Museum): the ages of
## the Valley changing on their table, the reservoir filling, the Firefall
## running down its cliff, a stagecoach on the road, a climber on the Nose.
## They go by themselves while you walk about the room, and MuseumView works
## them when you step up to one: [method show_page] for each page of its
## caption, [method use] for the hands-on ones.
##
## Added under each exhibit's [InfoSign] by [method Museum.dress]. Places are
## on the display's own picture, from its top left corner. The pictures come
## from tools/blender/rooms/museum_displays.py.

const ART := "res://assets/sprites/museum/show_%s.png"
const GRAIN := "res://assets/sprites/museum/rock_%s.png"
## The displays that change by themselves: their states in turn ("" is the
## display as it stands) and how long each stays, in seconds.
const TURNS := {
	"homeland": [["", "homeland_fall"], 8.0],
	"valley_carved": [["valley_carved_0", "valley_carved_1", "valley_carved_2", "valley_carved_3", ""], 5.0],
	"hetch_hetchy": [["", "hetch_hetchy_dam", "hetch_hetchy_full"], 6.0],
	"stereo": [["", "stereo_1", "stereo_2", "stereo_3"], 6.0],
	"pictures": [["", "pictures_dark"], 7.0],
	"museum": [["", "museum_lit"], 9.0],
}
## What each page of a caption shows, one state after another.
const PAGES := {
	"homeland": [[""], ["", "homeland_fall"], ["homeland_fall"]],
	"hetch_hetchy": [[""], [""], ["", "hetch_hetchy_dam", "hetch_hetchy_full"]],
	"pictures": [["", "pictures_dark"], ["pictures_dark"], ["pictures_dark"]],
	"museum": [["museum_lit"], ["museum_lit"], ["museum_lit"]],
	"muir": [[""], ["", "muir_moved"], ["muir_moved"]],
	"changed_minds": [[""], ["changed_minds_fire"], [""]],
}
## Lamps and fires: x, y, how far they shine, color.
const GLOWS := {
	"remaining": [[98, 67, 9, "ff9040"], [110, 66, 10, "ff9040"], [119, 67, 8, "ff9040"]],
	"grant": [[133, 101, 12, "ffc060"]],
	"muir": [[122, 82, 13, "ff9040"]],
	"national_park": [[92, 86, 9, "ff9040"]],
	"rangers": [[12, 72, 12, "ffc060"], [131, 79, 12, "ff9040"]],
	"crowds": [[15, 60, 8, "ffb050"], [35, 58, 8, "ffb050"], [25, 74, 9, "ffb050"], [46, 72, 9, "ffb050"]],
	"changed_minds": [[10, 36, 18, "ffe8a0"], [44, 36, 18, "ffe8a0"], [28, 66, 26, "ffd890"]],
}

## The Firefall: where the coals leave the point, how far to the ledge they
## land on, and how long the fire lasts (seconds).
const LIP := Vector2(69, 22)
const FALL_LENGTH := 46.0
const FALL_SECONDS := 9.0
## The sequoia round: its middle, how far its rings run, and the years they
## cover.
const RING_MIDDLE := Vector2(74, 83)
const RING_RADIUS := 60.0
const RING_FIRST := 925.0
const RING_SPAN := 1100.0
const RING_CURVE := 1.55
## The rocks' polished faces, and the hand lens.
const ROCKS := [Vector2(26, 45), Vector2(65, 45), Vector2(103, 43), Vector2(142, 46)]
const LENS := 25.0
## Myth or fact?: the first door, one door's size with its hinges, and the
## way to the next.
const DOOR := Rect2(7, 9, 38, 48)
const DOOR_STEP := Vector2(38.5, 46)
## The visits on the counter's drums.
const DRUMS := Vector2(121, 55)
const DIGITS := {"0": 0x7B6F, "1": 0x2C97, "2": 0x73E7, "3": 0x72CF, "4": 0x5BC9, "5": 0x79CF, "6": 0x79EF, "7": 0x7252, "8": 0x7BEF, "9": 0x7BCF}

static var _glow: GradientTexture2D

var id := ""
## The display's picture, and its size.
var sprite: Sprite2D
var size := Vector2.ZERO
## The caption's page it's showing, or -1 with nobody at it.
var page := -1
## Myth or fact?: which doors have been lifted, and how far each is up.
var lifted := {}

var _state := ""
var _over: Sprite2D
var _queue: Array = []
var _turn := 0
var _wait := 0.0
var _age := 0.0
var _fall := -1.0
var _next_fall := 4.0
var _tumble := -1.0
var _next_tumble := 7.0
var _water := 0.0
var _year := RING_FIRST
var _year_to := RING_FIRST
var _near := 0.0
var _near_to := 0.0
var _visits := 5000.0
var _together := false
var _mover: Sprite2D
var _flock: Array[Sprite2D] = []
var _light: Node2D
var _on_screen := true


static func add_to(plate: Node2D, exhibit_id: String) -> MuseumDisplay:
	var show := MuseumDisplay.new()
	show.name = "Display"
	show.id = exhibit_id
	show.sprite = plate.get_node("Sprite") as Sprite2D
	plate.add_child(show)
	return show


func _ready() -> void:
	size = sprite.texture.get_size()
	position = sprite.position + sprite.offset - size / 2.0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_movers()
	# fire and lamps shine for themselves, over everything else
	_light = Node2D.new()
	var own := CanvasItemMaterial.new()
	own.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_light.material = own
	_light.draw.connect(_draw_light)
	add_child(_light)
	var seen := VisibleOnScreenNotifier2D.new()
	seen.rect = Rect2(Vector2.ZERO, size)
	seen.screen_entered.connect(func() -> void: _on_screen = true)
	seen.screen_exited.connect(func() -> void: _on_screen = page >= 0)
	add_child(seen)
	_wait = 2.0 + absf(float(id.hash() % 40)) / 10.0 # not all at once
	_next_tumble += _wait


# ------------------------------------------------------------ its pictures

## Puts [param state]'s picture over the display ("" takes it off).
func _show(state: String, seconds := 0.7) -> void:
	if state == _state:
		return
	_state = state
	var old := _over
	_over = null
	if state != "":
		_over = Sprite2D.new()
		_over.texture = load(ART % state)
		_over.centered = false
		_over.modulate.a = 0.0
		LitSprites.attach_sprite(_over) # the same light as the display under it
		add_child(_over)
		move_child(_over, 0 if old == null else old.get_index() + 1)
		_over.create_tween().tween_property(_over, "modulate:a", 1.0, seconds)
	if old:
		var tween := old.create_tween()
		if state == "":
			tween.tween_property(old, "modulate:a", 0.0, seconds)
		else:
			tween.tween_interval(seconds) # under the new one till it's all there
		tween.tween_callback(old.queue_free)


## What it's showing now ("" for the display as it stands).
func state() -> String:
	return _state


## Someone steps up to it, or turns its caption to page [param index]
## ([param here] is that page's data).
func show_page(index: int, here: Dictionary) -> void:
	var first := page < 0
	page = index
	_on_screen = true
	_queue.clear()
	_near_to = 0.0
	match id:
		"valley_carved":
			_show("" if int(here.stage) == 4 else "valley_carved_%d" % int(here.stage), 0.9)
		"stereo":
			_together = false
			_show("" if index == 0 else "stereo_%d" % index, 0.25)
		"rings":
			_year_to = float(here.get("year", RING_FIRST))
			if first:
				_year = RING_FIRST
		"rocks":
			_near = 0.0
		"rockfall":
			if index < 2:
				_tumble = 0.0
			else:
				_tumble = -1.0
		"crowds":
			if index == 2:
				_visits = 5000.0
		"walls", "roads":
			if first:
				_age = 0.0
	if PAGES.has(id):
		_queue = (PAGES[id][index] as Array).duplicate()
		_show(_queue.pop_front(), 0.4)
		_wait = 1.3


## They step back: it goes on by itself.
func leave() -> void:
	page = -1
	_queue.clear()
	_near_to = 0.0
	_together = false
	_turn = 0
	_wait = 4.0
	if not id in ["valley_carved"]:
		_show("")


## Works it. Myth or fact? lifts the flap; the rest go on and off.
func use() -> void:
	match id:
		"firefall":
			_fall = 0.0
		"rocks":
			_near_to = 0.0 if _near_to > 0.0 else 1.0
		"stereo":
			_together = not _together
			_show("stereo_%d_one" % page if _together else ("" if page == 0 else "stereo_%d" % page), 0.5)
		"myths":
			lifted[page] = lifted.get(page, 0.0)


## Is it doing what [method use] sets off?
func is_on() -> bool:
	match id:
		"firefall":
			return _fall >= 0.0
		"rocks":
			return _near_to > 0.0
		"stereo":
			return _together
		"myths":
			return lifted.has(page)
	return false


## Where the gallery's lamp falls for the page [param here]: {at, across}.
func spot(here: Dictionary) -> Dictionary:
	if here.has("spot"):
		return {"at": Vector2(here.spot[0], here.spot[1]), "across": float(here.spot[2])}
	match id:
		"myths":
			return {"at": door(page).get_center(), "across": 34.0}
		"rocks":
			return {"at": ROCKS[page] + Vector2(0, -10), "across": 40.0}
	return {"at": size / 2.0, "across": maxf(size.x, size.y) * 0.62}


static func door(index: int) -> Rect2:
	return Rect2(DOOR.position + DOOR_STEP * Vector2(index % 4, index / 4), DOOR.size)


# ---------------------------------------------------------- what moves on it

func _movers() -> void:
	match id:
		"roads":
			_mover = _mini(_glass(Rect2(6, 12, 148, 82)), "coach")
		"crowds":
			_mover = _mini(self, "car")
		"walls":
			_mover = _mini(self, "climber")
		"national_park":
			var glass := _glass(Rect2(110, 12, 40, 82))
			for i in 3:
				_flock.append(_mini(glass, "sheep"))


func _mini(on: Node, which: String) -> Sprite2D:
	var small := Sprite2D.new()
	small.texture = load(ART % which)
	small.offset = Vector2(0, -small.texture.get_height() / 2.0)
	LitSprites.attach_sprite(small)
	on.add_child(small)
	return small


## A diorama's opening: what goes past its edge is out of sight. Things in it
## keep the display's places.
func _glass(opening: Rect2) -> Node2D:
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = opening.position
	clip.size = opening.size
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)
	var inside := Node2D.new()
	inside.position = -opening.position
	clip.add_child(inside)
	return inside


func _process(delta: float) -> void:
	if not _on_screen:
		return
	_age += delta
	_wait -= delta
	if _wait <= 0.0:
		if page >= 0 and not _queue.is_empty():
			_show(_queue.pop_front(), 1.2)
			_wait = 1.8
		elif page < 0 and TURNS.has(id):
			var states: Array = TURNS[id][0]
			_turn = (_turn + 1) % states.size()
			_show(states[_turn], 1.2)
			_wait = TURNS[id][1]
	match id:
		"firefall":
			_next_fall -= delta
			if _fall >= 0.0:
				_fall += delta
				if _fall > FALL_SECONDS:
					_fall = -1.0
					_next_fall = 14.0
			elif page < 0 and _next_fall <= 0.0:
				_fall = 0.0
		"rockfall":
			_next_tumble -= delta
			if _tumble >= 0.0:
				_tumble += delta
				if _tumble > 3.5:
					_tumble = -1.0
					_next_tumble = 11.0
			elif page != 2 and _next_tumble <= 0.0:
				_tumble = 0.0
			_water = move_toward(_water, 1.0 if page == 2 else 0.0, delta * 0.3)
			queue_redraw()
		"rings":
			if page < 0: # the dial's light wanders out through the years
				_year = RING_FIRST + fposmod(_age * 60.0, RING_SPAN)
			else:
				_year = move_toward(_year, _year_to, maxf(absf(_year_to - _year) * 3.0, 30.0) * delta)
		"rocks":
			_near = move_toward(_near, _near_to, delta * 3.0)
		"crowds":
			var to := 5000000.0 if page < 0 or page == 2 else _visits
			_visits = move_toward(_visits, to, maxf(_visits * 0.9, 4000.0) * delta)
			if page < 0 and _visits >= to:
				_visits = 5000.0
			_drive()
		"myths":
			for i: int in lifted:
				lifted[i] = move_toward(lifted[i], 1.0, delta * 3.0)
			queue_redraw()
		"roads":
			_ride()
		"walls":
			_climb()
		"national_park":
			for i in _flock.size():
				var t := fposmod(_age * 0.05 + i * 0.34, 1.0)
				_flock[i].position = Vector2(106.0 + t * 54.0, 88.0 - i * 6.0 - absf(sin(_age * 5.0 + i * 2.0)) * 1.2).round()
	if id in ["rocks", "crowds"]:
		queue_redraw()
	_light.queue_redraw()


## The stagecoach comes down the grade, stops at the foot, and comes again.
func _ride() -> void:
	var t := fposmod(_age, 11.0) / 7.0
	var on := minf(t, 1.0) * 0.98 - 0.36
	_mover.position = Vector2(6.0 + 60.0 * on, 76.0 + 14.0 * on + (sin(_age * 14.0) * 0.6 if t < 1.0 else 0.0)).round()
	_mover.rotation = 0.16 if t < 0.9 else 0.06
	_mover.modulate.a = clampf((11.0 / 7.0 - t) * 5.0, 0.0, 1.0)


## A motorcar noses out of the Wawona Tunnel.
func _drive() -> void:
	var t := fposmod(_age, 8.0)
	_mover.position = Vector2(86, roundf(75.0 + minf(t / 3.0, 1.0) * 18.0 + (sin(_age * 16.0) * 0.4 if t < 3.0 else 0.0)))
	_mover.modulate.a = clampf(minf(t * 1.5, (8.0 - t) * 2.0), 0.0, 1.0)


## A climber works up the Nose, a reach at a time.
func _climb() -> void:
	var go := fposmod(_age, 40.0) / 34.0
	var t := clampf(floorf(go * 40.0) / 40.0 + smoothstep(0.5, 1.0, fposmod(go * 40.0, 1.0)) / 40.0, 0.0, 1.0)
	_mover.position = Vector2(55.0 + 2.2 * sin(t * 11.0), 172.0 - t * 128.0).round()
	_mover.flip_h = int(go * 40.0) % 2 == 0
	_mover.modulate.a = clampf((40.0 / 34.0 - go) * 8.0, 0.0, 1.0)


# ------------------------------------------------------------ drawn over it

func _draw() -> void:
	match id:
		"myths":
			_draw_doors()
		"rocks":
			_draw_lens()
		"rockfall":
			_draw_rockfall()


## The doors that are up, each with the word on it under a lifting flap.
func _draw_doors() -> void:
	var open := art("myths_open")
	for i: int in lifted:
		var at := door(i)
		var up: float = lifted[i]
		var tall := roundf(at.size.y * up)
		draw_texture_rect_region(open, Rect2(at.position + Vector2(0, at.size.y - tall), Vector2(at.size.x, tall)),
			Rect2(at.position + Vector2(0, at.size.y - tall), Vector2(at.size.x, tall)))


## A brass-rimmed hand lens over a rock, its grains as big as they come.
func _draw_lens() -> void:
	if _near <= 0.01 or page < 0:
		return
	var stone := art(["el_capitan", "half_dome", "cathedral_peak", "diorite"][page], GRAIN)
	var at: Vector2 = ROCKS[page] + Vector2(sin(_age * 0.7) * 5.0, cos(_age * 0.9) * 3.0 - 8.0 + (1.0 - _near) * 40.0)
	draw_line(at + Vector2(17, 17), at + Vector2(36, 36), Color("2a1f1a"), 7.0)
	draw_line(at + Vector2(17, 17), at + Vector2(35, 35), Color("7a4a2c"), 4.0)
	draw_circle(at, LENS + 3.0, Color("2a1f1a"))
	draw_circle(at, LENS + 2.0, Color("d8a63b"))
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 40:
		var way := Vector2.from_angle(TAU * i / 40.0) * LENS
		points.append(at + way)
		uvs.append((Vector2(150, 110) + Vector2(sin(_age * 0.7), cos(_age * 0.9)) * 14.0 + way) / stone.get_size())
	draw_colored_polygon(points, Color.WHITE, uvs, stone)
	draw_arc(at, LENS - 3.0, PI * 1.05, PI * 1.45, 10, Color(1, 1, 1, 0.6), 1.5)


## A slab lets go of the cliff, breaks and throws up its dust; and the river
## comes up the post to where it stood in 1997.
func _draw_rockfall() -> void:
	if _tumble >= 0.0:
		var rng := RandomNumberGenerator.new()
		for i in 16:
			rng.seed = i * 7919 + 5
			var t := _tumble - rng.randf() * 0.5
			if t < 0.0:
				continue
			var x := 32.0 + rng.randf() * 12.0 + (rng.randf() - 0.35) * 16.0 * t
			var y := minf(28.0 + rng.randf() * 20.0 + 46.0 * t * t, 104.0 + rng.randf() * 12.0)
			var wide := 2.0 + rng.randi() % 5
			if _tumble < 2.6 or rng.randf() > (_tumble - 2.6) / 0.9:
				draw_rect(Rect2(Vector2(x, y).round() - Vector2.ONE, Vector2(wide + 2, wide + 1)), Color("3a3436"))
				draw_rect(Rect2(Vector2(x, y).round(), Vector2(wide, wide - 1)), Color(["cfc7b8", "a8a29a", "8c8784"][i % 3]))
		for i in 12: # dust
			rng.seed = i * 104729 + 1
			var t := _tumble - 1.0 - rng.randf() * 0.4
			if t > 0.0:
				var out := 1.0 - exp(-t * 1.6)
				draw_circle(Vector2(38.0 + (rng.randf() - 0.35) * 92.0 * out, 108.0 - rng.randf() * 30.0 * out).round(), roundf(4.0 + 9.0 * out), Color(0.87, 0.83, 0.76, 0.42 * clampf(1.0 - t / 2.2, 0.0, 1.0)))
	if _water > 0.0:
		var top := roundf(lerpf(106.0, 47.0, smoothstep(0.0, 1.0, _water)))
		draw_rect(Rect2(119, top, 25, 112.0 - top), Color(0.22, 0.45, 0.6, 0.62))
		for x in range(119, 144):
			draw_rect(Rect2(x, top + roundf(sin(x * 0.7 + _age * 3.0)) - 1.0, 1, 2), Color("bfe0ea"))


## What shines: fires, lamps, the coals, the dial's ring and the drums.
func _draw_light() -> void:
	var c := _light
	var flick := 0.85 + 0.15 * sin(_age * 9.0) * sin(_age * 5.3)
	for g: Array in GLOWS.get(id, []):
		_shine(c, Vector2(g[0], g[1]), g[2], Color(str(g[3])), 0.42 * flick)
	if id == "changed_minds" and _state == "changed_minds_fire":
		_shine(c, Vector2(80, 78), 34.0, Color("ff8030"), 0.4 * flick)
	if id == "homeland" and _state == "homeland_fall":
		_shine(c, Vector2(17, 69), 11.0, Color("ff8030"), 0.4 * flick)
		_shine(c, Vector2(36, 69), 11.0, Color("ff8030"), 0.4 * flick)
	match id:
		"firefall":
			_draw_fall(c, flick)
		"rings":
			_draw_ring(c)
		"crowds":
			_digits(c, "%07d" % mini(int(_visits), 5000000), DRUMS, Color("ffe6a8"))


func _shine(c: Node2D, at: Vector2, far: float, color: Color, much: float) -> void:
	if _glow == null:
		var fade := Gradient.new()
		fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		fade.offsets = PackedFloat32Array([0.0, 0.3, 0.55, 0.78, 0.98])
		fade.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = fade
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 48
		_glow.height = 48
	c.draw_texture_rect(_glow, Rect2(at - Vector2(far, far), Vector2(far, far) * 2.0), false, Color(color, much))


## Glowing coals raked off the point in a ribbon of sparks, to the ledge.
func _draw_fall(c: Node2D, flick: float) -> void:
	_shine(c, LIP, 9.0, Color("ff9040"), 0.6 * flick) # the bonfire waits up there
	c.draw_rect(Rect2(LIP - Vector2(1, 2), Vector2(3, 2)), Color(1.0, 0.76, 0.36, flick))
	if _fall < 0.0:
		return
	var going := clampf(1.0 - (_fall - FALL_SECONDS + 2.0) / 2.0, 0.0, 1.0)
	var head := minf(_fall / 1.8, 1.0)
	for i in 4:
		_shine(c, LIP + Vector2(0, FALL_LENGTH * head * (i + 0.5) / 4.0), 17.0, Color("ff6a20"), 0.34 * going * flick)
	var rng := RandomNumberGenerator.new()
	for i in 230:
		rng.seed = i * 7919 + 3
		var t := fposmod(_age * 0.62 + rng.randf(), 1.0)
		if t > head or rng.randf() > going:
			continue
		var y := FALL_LENGTH * t * t
		var x := rng.randf_range(-1.6, 1.6) * (1.0 + 1.5 * t) + sin(_age * 3.0 + y * 0.2) * 0.9 * t
		var hot := Color("ffe9a8").lerp(Color("ff7a24"), clampf(t * 1.5, 0, 1)).lerp(Color("b8301a"), clampf(t * 2.0 - 1.1, 0, 1))
		c.draw_rect(Rect2((LIP + Vector2(x, y)).round(), Vector2(1, 1.0 + roundf(t * 1.6))), Color(hot, 1.0 - 0.3 * t))
	if head >= 1.0: # where they land
		_shine(c, LIP + Vector2(0, FALL_LENGTH), 13.0, Color("ff7028"), 0.7 * going * flick)
		c.draw_rect(Rect2(LIP + Vector2(-4, FALL_LENGTH - 1), Vector2(9, 2)), Color(1.0, 0.5, 0.18, 0.85 * going * flick))


## The ring that grew in the dial's year, lit, and the year on a brass tag.
func _draw_ring(c: Node2D) -> void:
	var out := pow(clampf((_year - RING_FIRST) / RING_SPAN, 0.002, 1.0), 1.0 / RING_CURVE) * RING_RADIUS
	var much := 1.0 if page >= 0 else 0.55
	var ring := PackedVector2Array()
	for i in 73:
		ring.append(RING_MIDDLE + Vector2.from_angle(TAU * i / 72.0) * out * (1.0 + 0.012 * sin(TAU * i / 24.0 + 0.6)))
	c.draw_polyline(ring, Color(0.35, 0.14, 0.07, 0.8 * much), 3.0)
	c.draw_polyline(ring, Color(1.0, 0.88, 0.54, much), 1.0)
	if page < 0:
		return
	var tip := RING_MIDDLE + Vector2(out, 0)
	var tag := Rect2(RING_MIDDLE + Vector2(38, -9), Vector2(36, 17))
	c.draw_line(tip, Vector2(maxf(tip.x, tag.position.x), tip.y), Color("e8c069"), 1.0)
	c.draw_rect(Rect2(tip.round() - Vector2(1, 1), Vector2(3, 3)), Color("fff3c4"))
	c.draw_rect(tag, Color("3a2418"))
	c.draw_rect(tag.grow(-1), Color("e8c069"))
	c.draw_rect(Rect2(tag.position + Vector2(1, 1), Vector2(34, 1)), Color("fff0b8"))
	_digits(c, str(roundi(_year)).lpad(4), tag.position + Vector2(3, 4), Color("4a2412"), 2)


## [param text]'s figures in dots, three wide and five high.
func _digits(c: Node2D, text: String, at: Vector2, color: Color, dot := 1) -> void:
	for i in text.length():
		var bits: int = DIGITS.get(text[i], 0)
		for k in 15:
			if bits >> (14 - k) & 1:
				c.draw_rect(Rect2(at + Vector2((i * 4 + k % 3) * dot, k / 3 * dot), Vector2(dot, dot)), color)


# Pictures drawn in a _draw have to be held on to until the frame is out.
static var _art := {}


static func art(picture: String, from := ART) -> Texture2D:
	if not _art.has(picture):
		_art[picture] = load(from % picture)
	return _art[picture]
