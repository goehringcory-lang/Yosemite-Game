class_name SandwichScreen
extends CanvasLayer
## The sack-lunch line in Merced Lake's kitchen, at dawn after the Beach
## Party (rules: SandwichLine). The plank counter runs along the bottom with
## its bins; last night's tickets hang on the rail; the window over the
## counter goes from grey to gold as the bell gets nearer; the bags you've
## filled line up on the shelf with names on them. Cass, in an apron over
## her grass skirt, calls out from the stove.
##
## Controls: Left/Right move along the counter, interact puts the thing in
## the bin on the bread (or bags it), cancel leaves.

## [param made] lunches bagged, of [param wanted].
signal finished(made: int, wanted: int)

const UI := preload("res://scripts/climb/art/climb_ui.gd")
const P := preload("res://scripts/climb/art/climb_paint.gd")
const SCREEN := Vector2(480, 270)
const OUTLINE := Color("2a1b14")
const PLANK := Color("8a6038")
const PLANK_DK := Color("6a4a2c")
const PLANK_HI := Color("a8784a")
const WALL := Color("5a3e28")
const COUNTER_Y := 200.0
## The glass of the window over the counter.
const WINDOW := Rect2(300, 24, 150, 84)
const BIN_W := 54.0
const BIN_X := 24.0
## Seconds of play for each game minute before the bell (capped).
const SECONDS_PER_MINUTE := 0.5
const MIN_SECONDS := 40.0
const MAX_SECONDS := 80.0
const SHOUTS := {
	"good": ["Bagged!", "Next!", "Beautiful.", "Write the name big."],
	"bad": ["Crew lunch!", "Ha, that one's mine.", "Mustard on PB&J? Bold."],
}
## The colors of what's in each bin.
const FOOD := {
	"wheat": Color("b07a3c"), "sourdough": Color("e8d0a0"), "turkey": Color("e8b8a0"),
	"pbj": Color("8a2a4a"), "veggie": Color("6ac05a"), "cheese": Color("f2c84a"),
	"mustard": Color("e0b020"), "bag": Color("c8a878"),
}

var line: SandwichLine
var _canvas: Control
var _room: Texture2D
var _dawn: Texture2D
var _gold: Texture2D
var _bins := {}
var _layers := {}
var _bag: Texture2D
var _time := 0.0
var _leaving := false
var _shout := {"text": "", "age": 99.0, "good": true}
var _start_minutes := 0
var _bell_minutes := 0
var _seconds := 60.0
var _seed := -1
var _over_age := 0.0
var _rng := RandomNumberGenerator.new()


## [param now] and [param bell] are game minutes from midnight; a [param seed]
## of 0 or more deals the same tickets every time (tests).
func setup(now: int, bell: int, seed := -1) -> void:
	_start_minutes = now
	_bell_minutes = bell
	_seconds = clampf((bell - now) * SECONDS_PER_MINUTE, MIN_SECONDS, MAX_SECONDS)
	_seed = seed


func _ready() -> void:
	layer = 20
	UiScale.layer(self)
	_canvas = Control.new()
	UiScale.fit(_canvas)
	UiText.keep_plain(_canvas)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	if _bell_minutes == 0:
		setup(GameClock.minutes, GameClock.minutes + 120)
	line = SandwichLine.new(_seconds, _seed)
	line.bagged.connect(_on_bagged)
	line.mistake.connect(_on_mistake)
	_rng.seed = maxi(_seed, 0) + 7
	_paint_art()
	Sound.play("ui_open")


func _process(delta: float) -> void:
	_time += delta
	_shout.age += delta
	if line and not _leaving:
		if line.is_over():
			_over_age += delta
		else:
			line.step(delta)
	_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if _leaving:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
	elif line.is_over():
		if (event.is_action_pressed("interact") or event.is_action_pressed("use_tool")) and _over_age > 0.6:
			get_viewport().set_input_as_handled()
			leave()
	elif event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		line.move(-1)
		Sound.play("ui_move", -10.0)
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		line.move(1)
		Sound.play("ui_move", -10.0)
	elif event.is_action_pressed("interact") or event.is_action_pressed("use_tool"):
		get_viewport().set_input_as_handled()
		line.press()


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	Sound.play("ui_back")
	finished.emit(line.made if line else 0, SandwichLine.WANTED)
	queue_free()


## Game minutes the line took: the morning, scaled from the seconds played.
func minutes() -> int:
	if line == null:
		return 0
	var played := _seconds - line.time_left
	return clampi(int(played / _seconds * (_bell_minutes - _start_minutes)), 5, maxi(_bell_minutes - _start_minutes, 5))


## The clock on the wall now, in game minutes.
func clock_now() -> int:
	return _start_minutes + minutes()


func _on_bagged(_t: Dictionary) -> void:
	Sound.play("item_get", -8.0, 0.08)
	_shout = {"text": SHOUTS.good[_rng.randi() % SHOUTS.good.size()], "age": 0.0, "good": true}


func _on_mistake(_what: String) -> void:
	Sound.play("ui_back", -6.0, 0.1)
	_shout = {"text": SHOUTS.bad[_rng.randi() % SHOUTS.bad.size()], "age": 0.0, "good": false}


# ------------------------------------------------------------------ drawing

func _draw_screen() -> void:
	var ci := _canvas
	_draw_room(ci)
	if line == null:
		return
	_draw_bins(ci)
	_draw_ticket(ci)
	_draw_bread(ci)
	_draw_bags(ci)
	_draw_hud(ci)


## The kitchen's plank wall, the window over the counter going gold as the
## bell gets near, and the counter.
func _draw_room(ci: CanvasItem) -> void:
	var t := 1.0 - (line.time_left / _seconds if line and _seconds > 0.0 else 1.0)
	ci.draw_texture(_dawn, WINDOW.position)
	ci.draw_texture(_gold, WINDOW.position, Color(1, 1, 1, clampf(t, 0.0, 1.0)))
	ci.draw_texture(_room, Vector2.ZERO)


## Paints the kitchen once, at full size: the room round a see-through window,
## the two skies behind it, and everything on the counter.
func _paint_art() -> void:
	_room = MiniArt.texture(_paint_room())
	_dawn = MiniArt.texture(_paint_view(0.0))
	_gold = MiniArt.texture(_paint_view(1.0))
	_bins.clear()
	_layers.clear()
	for bin: Array in SandwichLine.BINS:
		_bins[bin[0]] = MiniArt.texture(_paint_bin(bin[0]))
	for id: String in FOOD:
		_layers[id] = MiniArt.texture(_paint_layer(id))
	_bag = MiniArt.texture(_paint_bag())


func _paint_room() -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var im := P.make(960, 540)
	var top := int(COUNTER_Y) * 2
	# wall planks, lying, with grain, butt joints and nail heads
	for row in top / 36 + 1:
		var y := row * 36
		var col := WALL.darkened(rng.randf_range(-0.07, 0.07))
		P.rect(im, 0, y, 960, 36, col)
		P.rect(im, 0, y, 960, 2, col.lightened(0.14))
		P.rect(im, 0, y + 33, 960, 3, col.darkened(0.35))
		for i in 90:
			var gx := rng.randi_range(0, 940)
			var gy := y + rng.randi_range(5, 30)
			P.rect(im, gx, gy, rng.randi_range(8, 40), 1, col.darkened(0.14) if i % 3 else col.lightened(0.09))
		var x := rng.randi_range(80, 300)
		while x < 960:
			P.rect(im, x, y, 3, 34, col.darkened(0.3))
			for nx in [x - 9, x + 8]:
				for ny in [y + 8, y + 26]:
					P.rect(im, nx, ny, 3, 3, OUTLINE)
					P.px(im, nx, ny, PLANK_HI)
			x += rng.randi_range(240, 420)
	# the window: its frame and mullions, with the glass left clear
	var w := Rect2i(Vector2i(WINDOW.position * 2.0), Vector2i(WINDOW.size * 2.0))
	_board(im, w.grow(10), PLANK_HI, rng)
	im.fill_rect(w, Color(0, 0, 0, 0))
	_board(im, Rect2i(w.position.x + 148, w.position.y, 6, w.size.y), PLANK_HI, rng)
	_board(im, Rect2i(w.position.x, w.position.y + 84, w.size.x, 6), PLANK_HI, rng)
	_board(im, Rect2i(w.position.x - 18, w.end.y + 8, w.size.x + 36, 12), PLANK_HI, rng)
	# the ticket rail, and the shelf for the bags
	P.rect(im, 28, 43, 512, 4, OUTLINE)
	P.rect(im, 28, 43, 512, 1, Color("8a7a6a"))
	for x in [28, 538]:
		P.ellipse(im, x, 45, 4.0, 4.0, OUTLINE)
	_board(im, Rect2i(28, 240, 544, 8), PLANK_HI, rng)
	for x in [56, 530]:
		P.line(im, Vector2(x, 248), Vector2(x, 272), OUTLINE, 5)
		P.line(im, Vector2(x, 270), Vector2(x + 18, 249), OUTLINE, 4)
	# the counter: its lip, then worn planks
	P.rect(im, 0, top - 8, 960, 8, OUTLINE)
	P.rect(im, 0, top - 6, 960, 4, PLANK_DK)
	for row in (540 - top) / 24 + 1:
		var y := top + row * 24
		var col := PLANK.darkened(rng.randf_range(-0.05, 0.08))
		P.rect(im, 0, y, 960, 24, col)
		P.rect(im, 0, y, 960, 2, PLANK_HI)
		P.rect(im, 0, y + 22, 960, 2, PLANK_DK)
		for i in 120:
			var gx := rng.randi_range(0, 930)
			P.rect(im, gx, y + rng.randi_range(4, 20), rng.randi_range(6, 34), 1, PLANK_DK if i % 3 else PLANK_HI)
		for i in 3:
			var kx := rng.randi_range(20, 940)
			var ky := y + rng.randi_range(8, 16)
			P.ellipse(im, kx, ky, 6.0, 3.0, PLANK_DK)
			P.ellipse(im, kx, ky, 3.0, 1.4, OUTLINE)
	return im


## A sawn board in an ink line, lit along the top.
func _board(im: Image, r: Rect2i, col: Color, rng: RandomNumberGenerator) -> void:
	P.rect(im, r.position.x - 1, r.position.y - 1, r.size.x + 2, r.size.y + 2, OUTLINE)
	P.rect(im, r.position.x, r.position.y, r.size.x, r.size.y, col)
	P.rect(im, r.position.x, r.position.y, r.size.x, 2, col.lightened(0.2))
	P.rect(im, r.position.x, r.end.y - 2, r.size.x, 2, col.darkened(0.3))
	for i in r.size.x * r.size.y / 90:
		if r.size.x >= r.size.y:
			P.rect(im, r.position.x + rng.randi_range(1, maxi(r.size.x - 14, 2)), r.position.y + rng.randi_range(2, maxi(r.size.y - 3, 3)), rng.randi_range(4, 12), 1, col.darkened(0.15))
		else:
			P.rect(im, r.position.x + rng.randi_range(2, maxi(r.size.x - 3, 3)), r.position.y + rng.randi_range(1, maxi(r.size.y - 14, 2)), 1, rng.randi_range(4, 12), col.darkened(0.15))


## Through the window: the Merced's canyon wall across the lake, at dawn
## ([param t] 0) or as the sun comes down the wall (1).
func _paint_view(t: float) -> Image:
	var w := int(WINDOW.size.x * 2.0)
	var h := int(WINDOW.size.y * 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var im := P.make(w, h)
	var sky_top := Color("4a5a78").lerp(Color("7aa0c8"), t)
	var sky_low := Color("8a8aa0").lerp(Color("f2c070"), t)
	for y in h:
		for x in w:
			var q: float = y / float(h) * 9.0 + (P.BAYER[y % 4][x % 4] / 16.0 - 0.5) * 0.8
			im.set_pixel(x, y, sky_top.lerp(sky_low, clampf(floorf(q) / 8.0, 0.0, 1.0)))
	var rock := Color("5a5a68").lerp(Color("c8a488"), t)
	var crest := [Vector2(0, 100), Vector2(36, 74), Vector2(80, 58), Vector2(112, 76), Vector2(144, 82), Vector2(190, 52), Vector2(220, 42), Vector2(262, 64), Vector2(300, 76)]
	for x in w:
		var i := 0
		while i < crest.size() - 2 and x > crest[i + 1].x:
			i += 1
		var a: Vector2 = crest[i]
		var b: Vector2 = crest[i + 1]
		var y := int(lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)) + P.smooth_noise(x * 0.12, 0.0, 6) * 7.0)
		P.rect(im, x, y, 1, 134 - y, rock if b.y < a.y else rock.darkened(0.16))
		P.rect(im, x, y, 1, 2, rock.lightened(0.22))
		if P.noise(x, 2, 8) > 0.86:
			P.rect(im, x, y + 8 + int(P.noise(x, 3, 8) * 20.0), 1, rng.randi_range(12, 36), rock.darkened(0.28))
	# the pines along the far shore
	var air := pal_air(t)
	var pal := {"low": air, "mid": air, "tint": Color("8aa0c0").lerp(Color("fff0d8"), t), "lum": lerpf(0.75, 1.0, t)}
	var x := -4
	while x < w + 6:
		MiniArt.far_pine(im, x, 134 + rng.randi_range(-2, 3), rng.randi_range(18, 40), rng, pal, 0.25)
		x += rng.randi_range(7, 13)
	# the lake, holding the sky and the wall
	for y in range(134, h):
		for xx in w:
			var src := im.get_pixel(clampi(xx + int(sin(y * 0.9) * 2.0), 0, w - 1), clampi(268 - y, 0, h - 1))
			var col := src.lerp(Color("2a4a60").lerp(Color("5a88a8"), t), 0.45)
			if y % 5 == 0 and P.noise(xx / 9, y, 4) > 0.6:
				col = col.lightened(0.2)
			im.set_pixel(xx, y, col)
	return im


static func pal_air(t: float) -> Color:
	return Color("8a8aa0").lerp(Color("f2c070"), t)


## One bin on the counter, 92 x 60: a wooden tray with its food.
func _paint_bin(id: String) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var im := P.make(int(BIN_W - 8) * 2, 60)
	var w := im.get_width()
	_board(im, Rect2i(1, 1, w - 2, 58), PLANK_HI, rng)
	P.rect(im, 6, 6, w - 12, 48, OUTLINE)
	P.rect(im, 7, 7, w - 14, 46, Color("4a321e"))
	P.rect(im, 7, 7, w - 14, 5, Color("3a2616"))
	var c: Color = FOOD[id]
	match id:
		"wheat", "sourdough":
			for k in 3:
				_slice(im, 12 + k * 22, 12 + (k % 2) * 3, c, rng)
		"pbj":
			_jar(im, 16, 12, Color("8a2a4a"), Color("d8d0c0"))
			_jar(im, 50, 12, Color("b07a3c"), Color("c83030"))
		"mustard":
			P.rect(im, 34, 17, 24, 36, OUTLINE)
			P.rect(im, 36, 19, 20, 32, c)
			P.rect(im, 38, 19, 4, 32, c.lightened(0.3))
			P.rect(im, 36, 32, 20, 10, Color("f2ede0"))
			P.rect(im, 40, 35, 12, 3, Color("8a6038"))
			P.rect(im, 41, 9, 10, 10, OUTLINE)
			P.rect(im, 43, 11, 6, 8, Color("c83030"))
		"bag":
			for k in 4:
				P.rect(im, 18 + k * 6, 10 + k * 3, 44, 36, OUTLINE)
				P.rect(im, 19 + k * 6, 11 + k * 3, 42, 34, c.darkened(0.12 - k * 0.04))
				P.rect(im, 19 + k * 6, 11 + k * 3, 42, 4, c.lightened(0.22))
		"turkey":
			for i in 11:
				var at := Vector2(rng.randi_range(20, w - 20), rng.randi_range(20, 42))
				P.ellipse(im, at.x, at.y, 14.0, 9.0, c.darkened(0.45))
				P.ellipse(im, at.x, at.y - 1, 13.0, 8.0, c)
				P.ellipse(im, at.x - 3, at.y - 3, 6.0, 3.0, c.lightened(0.22))
		"cheese":
			for i in 9:
				var x := 12 + (i % 3) * 22 + rng.randi_range(0, 4)
				var y := 12 + (i / 3) * 12 + rng.randi_range(-1, 2)
				P.rect(im, x, y, 22, 16, c.darkened(0.45))
				P.rect(im, x + 1, y + 1, 20, 14, c)
				P.rect(im, x + 1, y + 1, 20, 3, c.lightened(0.25))
				P.ellipse(im, x + 7, y + 9, 2.4, 2.0, c.darkened(0.25))
				P.ellipse(im, x + 15, y + 6, 1.6, 1.4, c.darkened(0.25))
		_:
			# greens, with tomato rounds
			for i in 40:
				var at := Vector2(rng.randi_range(15, w - 15), rng.randi_range(17, 45))
				P.ellipse(im, at.x, at.y, 8.0, 5.0, c.darkened(0.5))
				P.ellipse(im, at.x, at.y - 1, 7.0, 4.0, c.darkened(rng.randf_range(-0.15, 0.25)))
				P.line(im, at + Vector2(-4, 0), at + Vector2(4, -2), c.lightened(0.3))
			for i in 4:
				var at2 := Vector2(18 + i * 18, 24 + (i % 2) * 14)
				P.ellipse(im, at2.x, at2.y, 8.0, 7.0, Color("7a1a14"))
				P.ellipse(im, at2.x, at2.y, 7.0, 6.0, Color("d8483a"))
				for k in 4:
					P.rect(im, int(at2.x) + [-3, 2, -3, 2][k], int(at2.y) + [-3, -3, 2, 2][k], 2, 2, Color("f2b8a0"))
	return im


## A slice of bread standing in its tray.
func _slice(im: Image, x: int, y: int, c: Color, rng: RandomNumberGenerator) -> void:
	P.ellipse(im, x + 12, y + 8, 13.0, 9.0, OUTLINE)
	P.rect(im, x + 1, y + 6, 22, 32, OUTLINE)
	P.ellipse(im, x + 12, y + 8, 12.0, 8.0, c.darkened(0.35))
	P.rect(im, x + 2, y + 7, 20, 30, c.darkened(0.35))
	P.ellipse(im, x + 12, y + 9, 9.0, 6.0, c)
	P.rect(im, x + 4, y + 9, 16, 26, c)
	for i in 22:
		P.rect(im, x + rng.randi_range(5, 17), y + rng.randi_range(8, 32), 2, 1, c.darkened(0.18) if i % 2 else c.lightened(0.18))


## A jar with its lid and label.
func _jar(im: Image, x: int, y: int, fill: Color, lid: Color) -> void:
	P.rect(im, x, y + 7, 26, 34, OUTLINE)
	P.rect(im, x + 2, y + 9, 22, 30, fill)
	P.rect(im, x + 4, y + 9, 3, 30, fill.lightened(0.35))
	P.rect(im, x + 2, y + 18, 22, 12, Color("f2ede0"))
	P.rect(im, x + 6, y + 22, 14, 2, Color("47301f"))
	P.rect(im, x + 8, y + 26, 10, 1, Color("8a6038"))
	P.rect(im, x + 1, y, 24, 9, OUTLINE)
	P.rect(im, x + 2, y + 1, 22, 7, lid)
	P.rect(im, x + 2, y + 1, 22, 2, lid.lightened(0.3))


## One layer of the sandwich on the board, 96 x 14.
func _paint_layer(id: String) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) + 3
	var c: Color = FOOD[id]
	var bread := id in ["wheat", "sourdough"]
	var h := 12 if bread else 8
	var im := P.make(100, h + 4)
	for x in range(2, 98):
		var wavy := 0 if bread else int(P.smooth_noise(x * 0.16, 0.0, id.length()) * 4.0)
		var round_end := 3 if bread and (x < 5 or x > 94) else (1 if bread and (x < 9 or x > 90) else 0)
		P.rect(im, x, 1 + round_end, 1, h - round_end + wavy / 2 + 2, OUTLINE)
		P.rect(im, x, 2 + round_end, 1, h - round_end + wavy / 2, c)
		P.rect(im, x, 2 + round_end, 1, 2, c.lightened(0.25))
		if bread:
			P.rect(im, x, h, 1, 2, c.darkened(0.3))
	for i in 46:
		P.rect(im, rng.randi_range(6, 92), rng.randi_range(4, h), 2, 1, c.darkened(0.2) if i % 2 else c.lightened(0.2))
	return im


## A bagged lunch on the shelf, 36 x 42, its top folded and a name in marker.
func _paint_bag() -> Image:
	var c: Color = FOOD.bag
	var im := P.make(36, 42)
	P.rect(im, 1, 4, 34, 38, OUTLINE)
	P.rect(im, 2, 5, 32, 36, c)
	P.rect(im, 26, 5, 8, 36, c.darkened(0.14))
	for x in range(2, 34):
		P.rect(im, x, 2 + (x / 4) % 2, 1, 4, c.lightened(0.18))
		P.px(im, x, 1 + (x / 4) % 2, OUTLINE)
	P.rect(im, 2, 10, 32, 2, c.darkened(0.25))
	for k in 5:
		P.line(im, Vector2(7 + k * 4, 24 + (k % 2) * 2), Vector2(10 + k * 4, 21 + (k % 3)), OUTLINE)
	P.rect(im, 8, 29, 16, 1, OUTLINE)
	P.line(im, Vector2(12, 12), Vector2(10, 40), c.darkened(0.12))
	return im


func _draw_bins(ci: CanvasItem) -> void:
	for i in SandwichLine.BINS.size():
		var bin: Array = SandwichLine.BINS[i]
		var x := BIN_X + i * BIN_W
		var r := Rect2(x, COUNTER_Y + 10, BIN_W - 8, 30)
		var selected := i == line.cursor
		ci.draw_texture(_bins[bin[0]], r.position)
		var w := UI.text_width(bin[1], 8)
		MiniArt.box(ci, Rect2(r.get_center().x - w / 2.0 - 3, r.end.y + 2, w + 6, 10.5), UiInk.PAPER)
		UI.ink(ci, Vector2(r.get_center().x, r.end.y + 10), bin[1], UiInk.HEADING if selected else UiInk.DIM, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		if selected:
			var bob := roundf(sin(_time * 6.0) * 3.0) / 2.0
			ci.draw_rect(r.grow(2.25), OUTLINE, false, 0.5)
			ci.draw_rect(r.grow(1.5), UI.GOLD, false, 1.0)
			var tip := Vector2(r.get_center().x, r.position.y - 4 + bob)
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-5, -6), tip + Vector2(5, -6), tip]), OUTLINE)
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-3.5, -5), tip + Vector2(3.5, -5), tip + Vector2(0, -1)]), UI.GOLD)


## The ticket being made, pinned on the rail with the next ones behind it.
func _draw_ticket(ci: CanvasItem) -> void:
	for k in range(mini(3, line.tickets.size() - line.current - 1), 0, -1):
		var back := Rect2(30 + k * 52, 24, 44, 30)
		MiniArt.box(ci, back, Color("d4ccb8"), OUTLINE)
		ci.draw_rect(Rect2(back.end.x - 14, back.position.y + 6, 10, 0.5), Color("8a8272"))
		ci.draw_rect(Rect2(back.end.x - 18, back.position.y + 10, 14, 0.5), Color("8a8272"))
	var t := line.ticket()
	if t.is_empty():
		return
	var r := Rect2(20, 24, 190, 62)
	ci.draw_rect(Rect2(r.position + Vector2(1.5, 2), r.size), Color(0.08, 0.06, 0.09, 0.3))
	MiniArt.box(ci, r, Color("f8f3e6"), OUTLINE)
	for k in 3:
		ci.draw_rect(Rect2(r.position.x + 4, r.position.y + 20 + k * 14, r.size.x - 8, 0.5), Color("c8d4d8"))
	MiniArt.box(ci, Rect2(r.get_center().x - 3, r.position.y - 4, 6, 7), Color("c9a878"), OUTLINE)
	ci.draw_rect(Rect2(r.get_center().x - 0.5, r.position.y - 3, 1, 6), Color("8a6a44"))
	UI.ink(ci, r.position + Vector2(8, 14), "Tent %d  ·  %s" % [t.tent, t.guest], Color("2a1b14"), 9)
	UI.ink(ci, r.position + Vector2(8, 32), SandwichLine.describe(t), Color("47301f"), 10, r.size.x - 16.0)
	var steps := SandwichLine.recipe(t)
	for k in steps.size():
		var done := k < line.stack.size()
		var at := r.position + Vector2(8 + k * 22, 44)
		var fill: Color = FOOD[steps[k]] if done else Color("d4ccb8")
		MiniArt.box(ci, Rect2(at, Vector2(16, 12)), fill, OUTLINE)
		ci.draw_rect(Rect2(at, Vector2(16, 1)), fill.lightened(0.25))
		if done:
			ci.draw_polyline(PackedVector2Array([at + Vector2(4, 6), at + Vector2(7, 9), at + Vector2(12, 3)]), OUTLINE, 1.0)
	UI.ink(ci, Vector2(r.end.x - 8, r.end.y - 6), "%d of %d" % [line.current + 1, line.tickets.size()], Color("6a5a48"), 8, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)


## The sandwich on the board: the layers so far.
func _draw_bread(ci: CanvasItem) -> void:
	var base := Vector2(240, COUNTER_Y - 6)
	MiniArt.box(ci, Rect2(base.x - 33, base.y - 1, 66, 5), PLANK_HI, OUTLINE)
	ci.draw_rect(Rect2(base.x - 33, base.y - 1, 66, 1), PLANK_HI.lightened(0.25))
	var y := base.y - 1
	for id: String in line.stack:
		if id == "bag":
			continue
		var h := 6.0 if id in ["wheat", "sourdough"] else 4.0
		ci.draw_texture(_layers[id], Vector2(base.x - 25, y - h - 1))
		y -= h


## The bags made, on the shelf, names in marker.
func _draw_bags(ci: CanvasItem) -> void:
	for k in line.made:
		ci.draw_texture(_bag, Vector2(18 + k * 22, 99))


func _draw_hud(ci: CanvasItem) -> void:
	var card := Rect2(300, 116, 150, 54)
	MiniArt.panel(ci, card)
	var bell := CrewTraditions._clock_text(_bell_minutes)
	UI.ink(ci, card.position + Vector2(8, 15), "Bell at %s" % bell, UiInk.DIM, 8)
	UI.ink(ci, card.position + Vector2(8, 31), "Lunches: %d of %d" % [line.made, line.tickets.size()], UiInk.TEXT, 10)
	var left := line.time_left / _seconds
	MiniArt.bar(ci, Rect2(card.position + Vector2(8, 40), Vector2(card.size.x - 16, 6)), left, UI.GOLD if left > 0.25 else UI.WARN)
	if _shout.age < 1.4 and _shout.text != "":
		UI.outlined(ci, Vector2(240, 150 - _shout.age * 10.0), "Cass: " + _shout.text, UI.GOLD if _shout.good else UI.CREAM, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	if line.is_over():
		var c := Rect2(150, 60, 180, 70)
		MiniArt.panel(ci, c)
		var all := line.made >= line.tickets.size()
		UI.ink(ci, Vector2(c.get_center().x, c.position.y + 22), "EVERY LUNCH BAGGED!" if all else "THE BELL!", UiInk.HEADING if all else UiInk.TEXT, 12, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.get_center().x, c.position.y + 40), "%d of %d on the table" % [line.made, line.tickets.size()], UiInk.TEXT, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.get_center().x, c.position.y + 58), "%s: done" % _use_button(), UiInk.DIM, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var hint := "[%s] Move   [%s] Add   [%s] Leave" % [UI.button(ci, "Left/Right", "Stick"), _use_button(), UI.button(ci, "Esc", "B")]
	MiniArt.hint(ci, Vector2(SCREEN.x / 2.0, SCREEN.y - 11.5), hint)


func _use_button() -> String:
	var hud := get_tree().get_first_node_in_group("hud") if is_inside_tree() else null
	return hud.interact_button() if hud and hud.has_method("interact_button") else "E"
