class_name RescueLower
extends CanvasLayer
## Lowering someone off a climb on a rescue (Rescues): you're at the anchor
## and they hang on the rope below you, clipped in, all the way to the
## ground. Hold use to let the rope run through the brake and they go down,
## faster the longer you hold; let go to brake. The face has flakes and roofs
## on it (SNAGS): ease them past one slowly, or they bump into it and you
## have to stop and let them push off. Run the rope too fast for too long and
## the brake gets hot (HEAT) and locks until it cools.
##
## Nobody falls: a lower always reaches the ground, and how smooth it was
## ([member bumps]) is what you're told after. Cancel hands the rope to the
## team, who finish it.
##
## Painted at full size for the hour (MiniArt): the route's granite with the
## valley beyond, you braced on the ledge feeding rope through the brake, and
## them sitting in their harness on the rope, the view following them down
## past the flakes to the ground. The speed and brake gauges stand at the
## right on cream paper.
##
## The rules are in [method step], so tests can lower without the keyboard.

signal finished

## How far down they are (0 at the anchor, 1 on the ground) a second, at
## most, and how quickly the speed builds while you hold and drops when you
## let go.
const MAX_SPEED := 0.16
const ACCEL := 0.22
const BRAKE := 0.5
## Over a snag, faster than this is a bump.
const SAFE_SPEED := 0.06
## Seconds stopped after a bump, while they push off the rock.
const BUMP_STOP := 0.9
## Above HOT_SPEED the brake heats up this much a second; below it, it cools.
## Full heat locks the rope for LOCK_TIME.
const HOT_SPEED := 0.12
const HEAT_RATE := 0.45
const COOL_RATE := 0.35
const LOCK_TIME := 1.4
## The face's snags, as [top, bottom] down the rope (0 to 1).
const SNAGS := [[0.22, 0.3], [0.48, 0.56], [0.74, 0.82]]
const L := preload("res://scripts/climb/art/climb_layout.gd")
const P := preload("res://scripts/climb/art/climb_paint.gd")
const SCREEN := Vector2(480, 270)
## The rope hangs down this line of the wall (screen x), and the view keeps
## them this far down the screen as they go.
const ROPE_X := 172.0
const FOLLOW_Y := 120.0
## The gauges: speed and brake heat, upright at the right.
const SPEED_BAR := Rect2(424, 92, 12, 116)
const HEAT_BAR := Rect2(454, 92, 12, 116)
const ROPE := Color("b3362b")
const ROPE_LIT := Color("d9772a")
const OUTLINE := Color("15141c")
const STEEL := Color("bdb8ae")
## How far a snag stands out from the face (picture px), and how wide it is.
const SNAG_W := 70
const SNAG_LIP := 9

## How far down they are, and how fast they're going.
var depth := 0.0
var speed := 0.0
var heat := 0.0
## Seconds the rope has run, for the lesson (Lessons "lower"), and how many
## teach letting it run.
var _ran := 0.0
const LESSON_RUN := 1.5
const YOU_LOOK := {"id": "player", "skin": "f0c088", "hair": "6a4428", "hat": "8a5a2a", "hat_kind": "fedora", "top": "b3362b", "bottom": "3a4466"}
## Bumps into the rock so far.
var bumps := 0
var done := false
## True if you handed the rope to the team.
var handed_off := false
var route_name := ""

var _stopped := 0.0
var _locked := 0.0
## Snags already passed or bumped, so each one counts once.
var _cleared: Array[int] = []
var _flash := ""
var _flash_age := 9.0
var _canvas: Control
## The painted scene (see _paint), all at full size: sky, the valley's
## layers, clouds, the wall, and where the anchor ledge and the ground are on
## the wall picture (menu units).
var _pal := {}
var _sky_tex: Texture2D
var _layers: Array[Texture2D] = []
var _clouds: Array[Texture2D] = []
var _wall_tex: Texture2D
var _anchor_y := 0.0
var _ground_y := 0.0
## You at the anchor and them on the rope.
var _people: MiniPeople
var _kit := {}
var _time := 0.0
var _feed := 0.0


func _ready() -> void:
	layer = 18
	UiScale.layer(self)
	_canvas = Control.new()
	UiScale.fit(_canvas)
	UiText.keep_plain(_canvas)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw)
	add_child(_canvas)
	_people = MiniPeople.new()
	add_child(_people)


## Starts lowering from the top of [param route] (the scene is painted for
## it; with none, the rock is plain), with [param who] on the rope: their
## sprite sheet (CharacterSheet), for the colors they're wearing.
func start(route: RouteData = null, who: Texture2D = null) -> void:
	route_name = route.display_name if route else ""
	if route:
		_paint(route, who)
	depth = 0.0
	speed = 0.0
	heat = 0.0
	bumps = 0
	done = false
	handed_off = false
	_cleared = []
	Sound.play("climb_clip", -4.0, 0.1)


## Moves the lower on by [param delta] seconds, with use held or not.
func step(delta: float, holding: bool) -> void:
	if done:
		return
	_flash_age += delta
	_stopped = maxf(_stopped - delta, 0.0)
	_locked = maxf(_locked - delta, 0.0)
	var running := holding and _stopped <= 0.0 and _locked <= 0.0
	if running:
		speed = minf(speed + ACCEL * delta, MAX_SPEED)
		_ran += delta
		if _ran >= LESSON_RUN:
			Lessons.did("lower", "run")
	else:
		if not holding and speed > 0.0 and _ran >= LESSON_RUN:
			Lessons.did("lower", "brake")
		speed = maxf(speed - BRAKE * delta, 0.0)
	heat = clampf(heat + (HEAT_RATE if speed > HOT_SPEED else -COOL_RATE) * delta, 0.0, 1.0)
	if heat >= 1.0 and _locked <= 0.0:
		_locked = LOCK_TIME
		speed = 0.0
		_say("Brake's hot!")
		Sound.play("ui_back", -4.0, 0.05)
	depth = minf(depth + speed * delta, 1.0)
	var snag := snag_at(depth)
	if snag >= 0 and not snag in _cleared:
		if speed > SAFE_SPEED:
			_cleared.append(snag)
			bumps += 1
			speed = 0.0
			_stopped = BUMP_STOP
			_say("Bump!")
			Sound.play("climb_move", -2.0, 0.1)
		elif depth >= SNAGS[snag][1] - 0.02:
			_cleared.append(snag)
			_say("Clean")
			Sound.play("item_get", -8.0, 0.08)
	if depth >= 1.0:
		_end()
	if _canvas:
		_canvas.queue_redraw()


## The snag at [param at] (an index into SNAGS), or -1.
static func snag_at(at: float) -> int:
	for i in SNAGS.size():
		if at >= SNAGS[i][0] and at <= SNAGS[i][1]:
			return i
	return -1


## Hands the rope to the team, who finish the lower.
func hand_off() -> void:
	if done:
		return
	handed_off = true
	_end()


## What's said after: how it went.
func outcome_text() -> String:
	if handed_off:
		return "The team took the rope and finished the lower. Everyone's down safe."
	match bumps:
		0:
			return "A perfect lower: not one bump. Down safe on the ground."
		1:
			return "Down safe, with one bump on the way."
	return "Down safe, a little bruised from %d bumps on the way." % bumps


func _end() -> void:
	done = true
	finished.emit()


func _say(text: String) -> void:
	_flash = text
	_flash_age = 0.0


func _process(delta: float) -> void:
	_time += delta
	# your brake hand pays the rope out while it runs
	_feed += delta * speed * 40.0
	step(delta, Input.is_action_pressed("interact") or Input.is_action_pressed("use_tool"))


func _input(event: InputEvent) -> void:
	if done:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		hand_off()
	elif event.is_action("interact") or event.is_action("use_tool"):
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- the scene

## Paints the scene for [param route] at this hour: the sky and the valley's
## skyline, and the route's first pitch of granite (its foot is the ground
## they're lowered to), with the flakes they have to get past as bulges
## across the rope's line. One art pixel to the game pixel throughout.
func _paint(route: RouteData, who: Texture2D) -> void:
	var profile := ClimbProfiles.get_profile(route.id)
	_pal = ClimbSky.palette(GameClock.minutes / 60.0)
	var seed_value := hash(route.id)
	_sky_tex = MiniArt.texture(MiniArt.sky(_pal))
	_layers.clear()
	for layer: Image in MiniArt.skyline(_pal, profile.get("view", []), seed_value):
		_layers.append(MiniArt.texture(layer))
	_clouds.clear()
	for i in 3:
		_clouds.append(MiniArt.texture(MiniArt.cloud(_pal, seed_value + i)))
	# the climbing screen's own wall gives the shape of the face
	var state := ClimbState.new(route, 0, absi(seed_value))
	var rock: String = profile.get("rock", "apron")
	var shape: Image = ClimbRock.paint(state, rock, _pal, seed_value + 31).image
	_anchor_y = L.wall_px(state.top_row, state.top_row, 0).y + 7.0
	_ground_y = L.wall_px(state.top_row, 0, 0).y + 7.0
	var colors := ClimbRock.colors(rock, _pal)
	var face := _paint_face(shape, colors, seed_value + 31)
	var im := Image.create_empty(maxi(face.get_width(), 960), face.get_height(), false, Image.FORMAT_RGBA8)
	_paint_valley(im, int(_ground_y * 2.0), seed_value)
	im.blend_rect(face, Rect2i(Vector2i.ZERO, face.get_size()), Vector2i.ZERO)
	_paint_ledge(im, colors, int(_anchor_y * 2.0), seed_value)
	for i in SNAGS.size():
		_paint_snag(im, colors, int(_rope_y(SNAGS[i][0]) * 2.0), int((_rope_y(SNAGS[i][1]) - _rope_y(SNAGS[i][0])) * 2.0), seed_value + i)
	_paint_floor(im, int(_ground_y * 2.0), seed_value)
	_wall_tex = MiniArt.texture(im)
	_people.add("you", PlayerLook.belayer_look(YOU_LOOK))
	var them := _look_of(who)
	them["id"] = "lowered"
	_people.add("them", them)
	_kit = Gear.carried_all()


static func _noise(size: Vector2i, seed_value: int, freq: float) -> PackedByteArray:
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = freq
	return n.get_image(size.x, size.y, false, false, false).get_data()


## The granite, inside [param shape]'s outline (the menu grid's): flat planes
## lit and shaded, water streaks, grain, cracks and ledges.
func _paint_face(shape: Image, c: Dictionary, seed_value: int) -> Image:
	var size := shape.get_size() * 2
	var im := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var plane := _noise(size, seed_value, 0.011)
	var streak := _noise(Vector2i(size.x, size.y / 9 + 1), seed_value + 1, 0.045)
	var mottle := _noise(size, seed_value + 2, 0.07)
	var tones: Array[Color] = []
	for i in 17:
		tones.append(ClimbRock.tone(c, i * 0.25))
	for y in size.y:
		for x in size.x:
			# a ragged edge one pixel fine, not the outline's 2 px steps
			var sx := clampi((x + int(mottle[y * size.x + x] > 128)) / 2, 0, shape.get_width() - 1)
			if shape.get_pixel(sx, y / 2).a < 0.5:
				continue
			var at := y * size.x + x
			# planes: flat steps of tone, a lit lip where one breaks into the next
			var p: int = (plane[at] + (mottle[at] - 128) / 6) / 22
			var v := 2.0 + float(p % 3 - 1) * 0.35
			if y > 2 and (plane[at - size.x * 2] + (mottle[at - size.x * 2] - 128) / 6) / 22 < p:
				v += 0.75
			var w: int = streak[(y / 9) * size.x + x]
			if w < 84:
				v -= 0.6 if w < 64 or (x + y) % 2 == 0 else 0.0
			var g := P.noise(x, y, seed_value)
			if g > 0.93:
				v += 0.5
			elif g < 0.07:
				v -= 0.55
			im.set_pixel(x, y, tones[clampi(int(roundf(v * 4.0)), 0, 16)])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	# cracks, wandering up the face, a lit edge on their right
	for i in 16:
		var x := rng.randi_range(16, size.x - 24)
		var y := rng.randi_range(0, size.y - 1)
		for k in rng.randi_range(40, 190):
			if rng.randf() < 0.28:
				x += rng.randi_range(-1, 1)
			if y - k < 0 or x < 1 or x >= size.x - 3 or im.get_pixel(x, y - k).a < 0.5:
				break
			im.set_pixel(x, y - k, c.seam)
			if (k / 23) % 3 == 0:
				im.set_pixel(x + 1, y - k, c.seam)
			im.set_pixel(x + 2, y - k, tones[14])
	# little ledges: a lit top and the shadow under it
	for i in size.y / 14:
		var x := rng.randi_range(0, size.x - 40)
		var y := rng.randi_range(8, size.y - 12)
		var wide := rng.randi_range(9, 34)
		for k in wide:
			if im.get_pixel(x + k, y).a < 0.5:
				continue
			var dip := int(sin(float(k) / wide * PI) * 2.0)
			im.set_pixel(x + k, y - dip, tones[15])
			im.set_pixel(x + k, y - dip + 1, tones[12])
			for d in range(2, 4 + dip):
				if y - dip + d < size.y:
					im.set_pixel(x + k, y - dip + d, tones[2 if d == 2 else 5])
	return im


## A bulge of rock across the rope's line, [param tall] px high from [param
## top] (game pixels): lit along its top, its underside in shadow, a dark seam
## where it leaves the face and a shadow cast on the wall under it.
func _paint_snag(im: Image, c: Dictionary, top: int, tall: int, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var wide := SNAG_W * 2
	var left := int(ROPE_X * 2.0) - wide / 2 + rng.randi_range(-12, 12)
	var lip := SNAG_LIP * 2
	for x in wide:
		# a rounded outline: thin at the ends, standing out most in the middle
		var t := float(x) / (wide - 1)
		var stand := int(roundf(sin(t * PI) * lip + P.smooth_noise(x * 0.11, 0.0, seed_value) * 5.0)) - 2
		var y0 := top + lip - stand
		var y1 := top + tall + int(P.smooth_noise(x * 0.09, 3.0, seed_value) * 4.0)
		# a dark seam where it parts from the face above, a lit crest, then
		# its body turning from the light into shade underneath
		P.rect(im, left + x, y0 - 2, 1, 2, c.seam)
		P.rect(im, left + x, y0, 1, 2, ClimbRock.tone(c, 3.8 - t * 0.6))
		var body := maxi(y1 - y0 - 2, 1)
		for k in body:
			var f := float(k) / body
			var v := lerpf(2.9, 0.9, f) - t * 0.5 + (0.5 if P.noise(left + x, k, seed_value) > 0.9 else 0.0)
			P.px(im, left + x, y0 + 2 + k, ClimbRock.tone(c, floorf(v * 3.0) / 3.0))
		P.rect(im, left + x, y1, 1, 2, c.deep)
		# the shadow it throws on the face below, longer under the middle
		var drop := maxi(stand, 0) + 6
		for k in drop:
			var at := Vector2i(left + x, y1 + 2 + k)
			if at.y < im.get_height() and im.get_pixelv(at).a > 0.5:
				im.set_pixelv(at, im.get_pixelv(at).darkened(0.45 * (1.0 - float(k) / drop)))
	# cracks where it's come away a little from the wall
	for i in 2:
		var cx := left + rng.randi_range(16, wide - 16)
		P.rect(im, cx, top + lip, 1, maxi(tall - lip - 6, 1), c.seam)


## The meadow and the far pines beyond the face, down to the ground.
func _paint_valley(im: Image, ground: int, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 3
	var air := (_pal.low as Color).lerp(_pal.mid, 0.45)
	var grass: Array[Color] = []
	for hex: String in ["3f7a3a", "55904a", "74a858"]:
		grass.append(ClimbProps._lit(Color(hex), _pal).lerp(air, 0.2))
	var top := ground - 130
	for y in range(maxi(top, 0), mini(ground + 8, im.get_height())):
		for x in range(400, im.get_width()):
			var n := P.smooth_noise(x * 0.025, y * 0.12, seed_value) + (P.noise(x, y, 7) - 0.5) * 0.2
			im.set_pixel(x, y, grass[0] if n < 0.36 else (grass[2] if n > 0.7 else grass[1]))
	for row in 2:
		var x := 400 + rng.randi_range(0, 10)
		while x < im.get_width() + 8:
			MiniArt.far_pine(im, x, top + 14 + row * 46 + rng.randi_range(-8, 8), rng.randi_range(34, 62) + row * 18, rng, _pal, 0.4 - row * 0.2)
			x += rng.randi_range(14, 30) + row * 22


## The ledge you're braced on, at row [param y] (game pixels).
func _paint_ledge(im: Image, c: Dictionary, y: int, seed_value: int) -> void:
	var left := int(ROPE_X * 2.0) - 40
	var wide := 148
	for x in wide:
		var t := float(x) / (wide - 1)
		var top := y - 6 + int(P.smooth_noise(x * 0.14, 9.0, seed_value) * 3.0)
		var deep := int(8.0 + sin(t * PI) * 10.0 + P.smooth_noise(x * 0.1, 5.0, seed_value) * 8.0)
		P.rect(im, left + x, top, 1, 2, ClimbRock.tone(c, 4.0))
		for k in deep:
			var v := lerpf(3.0, 0.8, float(k) / deep) + (0.5 if P.noise(x, k, seed_value) > 0.9 else 0.0)
			P.px(im, left + x, top + 2 + k, ClimbRock.tone(c, floorf(v * 3.0) / 3.0))
		P.rect(im, left + x, top + 2 + deep, 1, 2, c.deep)
		for k in 6:
			var at := Vector2i(left + x, top + 4 + deep + k)
			if im.get_pixelv(at).a > 0.5:
				im.set_pixelv(at, im.get_pixelv(at).darkened(0.4 * (1.0 - k / 6.0)))


## The forest floor at the foot (from row [param ground], game pixels): duff
## and needles, talus blocks, and the park's own trees and ferns at the sides.
func _paint_floor(im: Image, ground: int, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 9
	var cols: Array[Color] = []
	for hex: String in ["5e4a2a", "7a6236", "96804a", "3a5a30"]:
		cols.append(ClimbProps._lit(Color(hex), _pal))
	for x in im.get_width():
		var edge := ground + int(P.smooth_noise(x * 0.05, 0.0, seed_value) * 6.0)
		for y in range(edge, im.get_height()):
			var n := P.smooth_noise(x * 0.05, y * 0.11, seed_value + 1) + (P.noise(x, y, 4) - 0.5) * 0.3
			im.set_pixel(x, y, cols[0] if n < 0.34 or y - edge < 2 else (cols[2] if n > 0.72 else cols[1]))
	for i in 500:
		var y := ground + 4 + rng.randi_range(0, maxi(im.get_height() - ground - 6, 1))
		var x := rng.randi_range(0, im.get_width() - 6)
		P.rect(im, x, y, rng.randi_range(2, 4), 1, cols[0] if i % 3 != 0 else cols[3])
	var deep := im.get_height() - ground
	for i in 9:
		MiniArt.stamp(im, "ahwahnee/rock_granite_%s.png" % ["a", "b", "c", "d"][i % 4], rng.randi_range(20, im.get_width() - 20),
				ground + rng.randi_range(6, maxi(deep - 6, 8)), _pal)
	for at: Array in [[36, "tree_incense_cedar_a"], [104, "tree_ponderosa_b"], [900, "tree_ponderosa_c"], [770, "tree_incense_cedar_a"], [590, "tree_ponderosa_a"], [648, "tree_incense_cedar_b"]]:
		MiniArt.stamp(im, "ahwahnee/%s.png" % at[1], at[0], ground + rng.randi_range(12, maxi(deep - 4, 16)), _pal)


## A look for the climbing screen's figure painter from someone's sprite
## sheet: the skin, shirt and trousers they're wearing, read off their
## standing frame.
static func _look_of(sheet: Texture2D) -> Dictionary:
	var look := {"id": "", "skin": "e0ac7e", "hair": "5a3a22", "hat": "", "top": "d9772a", "bottom": "4a4a58"}
	if sheet == null:
		return look
	var im := sheet.get_image()
	if im == null or im.get_width() < 32 or im.get_height() < 48:
		return look
	if im.is_compressed():
		im.decompress()
	look["skin"] = im.get_pixel(14, 18).to_html(false)
	look["top"] = im.get_pixel(14, 28).to_html(false)
	look["bottom"] = im.get_pixel(13, 38).to_html(false)
	look["hair"] = im.get_pixel(16, 5).to_html(false)
	return look


## Height on the wall picture of the rope [param at] (0 at the anchor, 1 on
## the ground), in menu units.
func _rope_y(at: float) -> float:
	return lerpf(_anchor_y + 10.0, _ground_y - 22.0, at)


## Screen y of the wall picture's top: the view follows them down.
func _view_top() -> float:
	var h := float(_wall_tex.get_height()) if _wall_tex else SCREEN.y
	return -clampf(_rope_y(depth) - FOLLOW_Y, 0.0, maxf(h - SCREEN.y, 0.0))


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var ci := _canvas
	if _wall_tex == null:
		_draw_plain()
	else:
		ci.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color("1d3f2b"))
		var top := _view_top()
		var height := clampf(-top / maxf(float(_wall_tex.get_height()) - SCREEN.y, 1.0), 0.0, 1.0)
		ci.draw_texture(_sky_tex, Vector2.ZERO)
		for i in _clouds.size():
			var x := fposmod(160.0 + i * 151.0 + _time * (3.0 + i * 1.7), SCREEN.x + 140.0) - 70.0
			ci.draw_texture(_clouds[i], Vector2(roundf(x * 2.0) / 2.0, 24.0 + i * 29.0 + roundf(height * 10.0)), Color(1, 1, 1, 0.35 if _pal.get("night", false) else 0.95))
		for i in _layers.size():
			# the nearer the layer, the further it sinks as you look down less
			ci.draw_texture(_layers[i], Vector2(0, roundf((1.0 - height) * (8.0 + i * 8.0) * 2.0) / 2.0))
		ci.draw_texture(_wall_tex, Vector2(0, roundf(top * 2.0) / 2.0))
		# the forest floor under the foot of the picture
		var bottom := roundf(top) + _wall_tex.get_height()
		if bottom < SCREEN.y:
			ci.draw_rect(Rect2(0, bottom, SCREEN.x, SCREEN.y - bottom), Color("1d3f2b"))
		_draw_snag_warnings(top)
		_draw_anchor(top)
		_draw_them(top)
		_draw_rope(top)
	_draw_hud()


## With no route to paint (tests), plain granite and the ground.
func _draw_plain() -> void:
	var ci := _canvas
	ci.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color("7c7884"))
	ci.draw_rect(Rect2(0, SCREEN.y - 12, SCREEN.x, 12), Color("437f45"))
	var y := lerpf(30.0, SCREEN.y - 30.0, depth)
	ci.draw_line(Vector2(ROPE_X, 20), Vector2(ROPE_X, y), ROPE, 1.0)
	ci.draw_rect(Rect2(ROPE_X - 3, y, 6, 8), ClimbUI.WARN)


## The flake coming up under them glows a warning while it's still to pass.
func _draw_snag_warnings(top: float) -> void:
	for i in SNAGS.size():
		if i in _cleared or absf(depth - SNAGS[i][0]) > 0.1:
			continue
		var y0 := top + _rope_y(SNAGS[i][0])
		var y1 := top + _rope_y(SNAGS[i][1])
		var pulse := 0.35 + 0.25 * sin(_time * 8.0)
		_canvas.draw_rect(MiniArt.snap(Rect2(ROPE_X - SNAG_W / 2.0 - 3, y0 - 1, SNAG_W + 6, y1 - y0 + 2)), Color(ClimbUI.WARN, pulse), false, 1.0)


## You at the anchor on the ledge: bolts with the rescue rope through a
## brake, your guide hand up on the rope and your brake hand paying it out.
func _draw_anchor(top: float) -> void:
	var ledge := roundf((top + _anchor_y) * 2.0) / 2.0
	if ledge < -60.0:
		return
	var bolt := Vector2(ROPE_X, ledge - 30.0)
	for dx: float in [-6.0, 6.0]:
		MiniArt.box(_canvas, Rect2(bolt + Vector2(dx - 2, -2), Vector2(4, 4)), STEEL, OUTLINE)
		_canvas.draw_rect(Rect2(bolt + Vector2(dx - 1, -1), Vector2(1.5, 1.5)), OUTLINE)
		_canvas.draw_line(bolt + Vector2(dx, 1), bolt + Vector2(0, 7), OUTLINE, 1.5)
		_canvas.draw_line(bolt + Vector2(dx, 1), bolt + Vector2(0, 7), STEEL, 0.5)
	var feed := roundf(sin(_feed) * 4.0) / 2.0 if speed > 0.0 else 0.0
	_people.show_pose("you", SlackPose.make({"yaw": -0.6, "drop": 3.0, "torso": 0.1,
			"foot_l": Vector2(-7.0, 0.0), "foot_r": Vector2(5.0, 0.0), "knee_l": 0.4, "knee_r": 0.4,
			"hand_l": Vector2(-13.0, -30.0), "hand_r": Vector2(9.0, -15.0 + feed * 2.0), "gaze": Vector2(-0.8, 0.6)}))
	var you := Vector2(ROPE_X + 16.0, ledge - 2.5)
	_people.draw(_canvas, "you", you)
	# your rack: a few pieces on the harness
	var pieces := 0
	for k in _kit:
		pieces += int(_kit[k]) if k != "rope" else 0
	for i in mini(pieces, 4):
		MiniArt.box(_canvas, Rect2(you + Vector2(-5.0 + i * 2.5, -8.0), Vector2(1, 3)), [Color("e8c040"), Color("3a86a8"), Color("b3362b"), STEEL][i], OUTLINE)
	# the rope from your brake hand up through the anchor
	_sag(you + Vector2(4.5, -7.5 + feed), bolt + Vector2(0, 7), 0.05)


## The rope from the anchor down to their harness (in front of them, to
## where they're tied in).
func _draw_rope(top: float) -> void:
	var from := Vector2(ROPE_X, top + _anchor_y - 23.0)
	_sag(from, _harness(top), 0.0)


## Them, sitting in their harness on the rope, swinging a little while the
## rope runs and pushing off the rock with a bump.
func _draw_them(top: float) -> void:
	var at := _harness(top)
	if _people.has("them"):
		var kick := 4.0 if _stopped > 0.0 else 0.0
		_people.show_pose("them", SlackPose.make({"yaw": -0.7, "drop": 9.0, "torso": 0.12,
				"foot_l": Vector2(-13.0 + kick, -3.0), "foot_r": Vector2(-10.0 + kick, 1.0),
				"knee_l": 0.3, "knee_r": 0.3, "hand_l": Vector2(-1.0, -24.0), "hand_r": Vector2(2.0, -21.0),
				"gaze": Vector2(-0.6, 0.5)}))
		_people.draw(_canvas, "them", at + Vector2(1.5, 7.0))
		# the harness: a waist loop and the knot they're tied in by
		MiniArt.box(_canvas, Rect2(at + Vector2(-3.0, -0.5), Vector2(8, 2)), Color("2a2a34"), OUTLINE)
		MiniArt.box(_canvas, Rect2(at + Vector2(-1.0, -1.0), Vector2(2, 2)), ROPE, OUTLINE)
	else:
		_canvas.draw_rect(Rect2(at.x - 3, at.y, 6, 8), ClimbUI.WARN)
	if _flash_age < 1.0 and _flash != "":
		var col: Color = ClimbUI.GOOD if _flash == "Clean" else ClimbUI.WARN
		ClimbUI.outlined(_canvas, Vector2(at.x + 34.0, at.y - 16.0 - _flash_age * 10.0), _flash, col, 12, -1.0, HORIZONTAL_ALIGNMENT_LEFT)


## Where the rope meets their harness on screen.
func _harness(top: float) -> Vector2:
	var swing := sin(_time * 4.2) * 2.5 * minf(speed / MAX_SPEED, 1.0)
	if _stopped > 0.0:
		swing = sin(_stopped * 14.0) * 3.0
	return (Vector2(ROPE_X + swing, top + _rope_y(depth)) * 2.0).round() / 2.0


## One span of rope, as the climbing screen draws it: a dark edge, the red
## sheath and a lit thread, hanging in a slight curve.
func _sag(a: Vector2, b: Vector2, amount: float) -> void:
	var length := a.distance_to(b)
	var mid := (a + b) / 2.0 + Vector2(length * amount * 0.5, length * amount * 0.6)
	var pts := PackedVector2Array()
	var n := clampi(int(length / 3.0), 4, 64)
	for i in n + 1:
		var t := i / float(n)
		pts.append((a.lerp(mid, t).lerp(mid.lerp(b, t), t) * 2.0).round() / 2.0)
	_canvas.draw_polyline(pts, OUTLINE, 2.0)
	_canvas.draw_polyline(pts, ROPE, 1.5)
	var lit := PackedVector2Array()
	for p in pts:
		lit.append(p + Vector2(-0.25, -0.5))
	_canvas.draw_polyline(lit, ROPE_LIT, 0.5)


## The plate at the top left (who, where, how far to go), the gauges at the
## right, and the keys at the foot, on cream paper.
func _draw_hud() -> void:
	var ci := _canvas
	MiniArt.panel(ci, Rect2(6, 6, 170, 34))
	ClimbUI.ink(ci, Vector2(14, 20), "Lowering on %s" % route_name if route_name != "" else "Lowering", UiInk.HEADING, 10, 156)
	var left := "Bumps: %d" % bumps if bumps > 0 else "No bumps yet"
	ClimbUI.ink(ci, Vector2(14, 32), "%d%% of the way down  ·  %s" % [roundi(depth * 100.0), left], UiInk.DIM, 10, 156)
	MiniArt.panel(ci, Rect2(410, 80, 68, 150))
	_gauge(SPEED_BAR, speed / MAX_SPEED, ClimbUI.GOOD_DARK if speed <= SAFE_SPEED else (ClimbUI.GOLD if speed <= HOT_SPEED else ClimbUI.WARN), "speed", SAFE_SPEED / MAX_SPEED)
	_gauge(HEAT_BAR, heat, Color("b3362b") if _locked > 0.0 else ClimbUI.WARN, "brake", -1.0)
	var hint := "Hold [%s] Let the rope run  ·  Let go to brake  ·  [%s] Hand it to the team" % [_use_button(), ClimbUI.button(ci, "Esc", "B")]
	MiniArt.hint(ci, Vector2(SCREEN.x / 2.0, SCREEN.y - 22), hint, 10)


## An upright gauge, filled [param frac] from the bottom, labeled under, with
## a dark tick at [param mark] (negative: none).
func _gauge(r: Rect2, frac: float, fill: Color, label: String, mark: float) -> void:
	var ci := _canvas
	MiniArt.trough(ci, r)
	var h := roundf(r.size.y * clampf(frac, 0.0, 1.0) * 2.0) / 2.0
	if h > 0.0:
		ci.draw_rect(Rect2(r.position.x, r.end.y - h, r.size.x, h), fill)
		ci.draw_rect(Rect2(r.position.x, r.end.y - h, r.size.x, 0.5), fill.lightened(0.4))
		ci.draw_rect(Rect2(r.position.x, r.end.y - h, 1.0, h), fill.lightened(0.25))
		ci.draw_rect(Rect2(r.end.x - 1.0, r.end.y - h, 1.0, h), fill.darkened(0.2))
	if mark >= 0.0:
		var y := roundf((r.end.y - r.size.y * mark) * 2.0) / 2.0
		MiniArt.box(ci, Rect2(r.position.x - 3, y, r.size.x + 6, 0.5), UiInk.PAPER)
	ClimbUI.ink(ci, Vector2(r.position.x + r.size.x / 2.0, r.end.y + 14), label, UiInk.TEXT, 9, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


func _use_button() -> String:
	var hud := get_tree().get_first_node_in_group("hud") if is_inside_tree() else null
	return hud.interact_button() if hud and hud.has_method("interact_button") else "E"
