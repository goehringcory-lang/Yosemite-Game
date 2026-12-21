class_name StoryVista
extends CanvasLayer
## A sighting, seen the way the person who saw it saw it: a few seconds of
## the valley from their side, painted by the climbing screen's sky and
## skyline painters (ClimbSky, ClimbLandscape), with the speck that was you
## somewhere on the granite, and their words under it. StoryMoments plays one
## the first time each sighting comes true (GuardianSearch.SIGHTINGS).
##
##   var vista := StoryVista.new()
##   vista.setup(StoryMoments.MOMENTS["partner_apron"], {"who": "James Lamon", "text": "..."})
##   add_child(vista)
##   await vista.finished
##
## Letterboxed like a film. The view rises slowly (the skyline's layers slide
## at their own speeds, as they do on the wall), the speck catches the light,
## and the witness's portrait and words type out on the band below. Confirm
## shows all the words, then closes; cancel closes at once.
##
## The story's bookends use it in other ways, by keys in the spec:
## [code]lines[/code] (narrator captions typed one after another on the band,
## with no witness: the opening's Tunnel View), [code]seconds[/code] (plays
## that long and closes itself, ignoring the keys: the looking-glass's
## montage), [code]big_title[/code] / [code]big_title_at[/code] (a large
## title that fades in over the view), [code]rise[/code] (seconds to rise),
## [code]quiet[/code] (no sting), and [code]picture_only[/code] (no bars or
## words, under the end credits; [code]layer[/code] sets the canvas layer).

signal finished

const SCREEN := Vector2(480, 270)
const TOP_BAR := 24.0
## The sky picture (VistaArt.sky) is taller than the screen, its horizon at
## the skyline's feet: where its top sits, and its height.
const SKY_TOP := -80
const SKY_H := 330
const BOTTOM_BAR := 66.0
const FADE := 0.6
## How long the view takes to rise, and how long it holds after the words.
const RISE := 9.0
const LINGER := 2.5
const INK := Color("2a1b14")
const GOLD := Color("e8c068")
const PAPER := Color("efe4c8")
const GRAYSCALE := preload("res://assets/shaders/photograph.gdshader")

var spec: Dictionary = {}
var sighting: Dictionary = {}
var _canvas: Control
var _picture: Control
var _veil: ColorRect
var _title: Label
var _who: Label
var _text: Label
var _portrait: TextureRect
var _sky: Texture2D
var _layers: Array[Dictionary] = []
var _time := 0.0
var _fade := 1.0
var _shown := 0.0
var _closing := false
var _figure := Vector2(-100, -100)
var _figure_layer := 1
var _ready_to_draw := false
## Narrator captions (spec.lines) and which one is typing.
var _lines: PackedStringArray = []
var _line := 0
var _line_hold := 0.0
var _big: Control
## Waterfalls painted into the skyline (ClimbLandscape: x, y0, y1, layer),
## drawn brighter on top when spec.bright_falls (snowmelt in spring).
var _falls: Array = []
## The view painted from the real terrain (VistaPicture), when the spec has
## one: [code]painted[/code] is {"view": a folder of assets/vistas, "center":
## the landmark (one of the view's anchors) the camera holds, "rise": [from,
## to] degrees above that landmark the middle of the screen looks as the
## view rises, "pan": degrees to the right of it, "zoom" (a whole number: 1,
## the default, draws a painted texel as big as one of the world's pixels; 2
## as big as one of the menus' pixels; never between, so no texel is drawn
## a pixel wider than its neighbor), "figure": the
## anchor the speck stands at, "sea": degrees above level of the cloud sea's top}.
var _pic: VistaPicture


## [param moment] is one of StoryMoments.MOMENTS; [param words] is
## {"who": display name, "text": what they said}.
func setup(moment: Dictionary, words: Dictionary) -> void:
	spec = moment
	sighting = words


func _ready() -> void:
	layer = int(spec.get("layer", 28))
	_lines = PackedStringArray(spec.get("lines", []))
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiScale.layer(self)
	_canvas = Control.new()
	_canvas.name = "Canvas"
	UiScale.fit(_canvas)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_canvas)
	# back to front: the picture, the letterbox, the words, the fade
	_picture = Control.new()
	_picture.name = "Picture"
	UiScale.fit(_picture)
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.draw.connect(_draw_picture)
	if spec.get("photograph", false):
		var mat := ShaderMaterial.new()
		mat.shader = GRAYSCALE
		_picture.material = mat
	_canvas.add_child(_picture)
	if spec.get("picture_only", false):
		_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_veil = ColorRect.new()
		_veil.name = "Fade"
		UiScale.fit(_veil)
		_veil.color = Color.BLACK
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_canvas.add_child(_veil)
		_text = Label.new() # never shown; keeps is_revealed() simple
		_paint()
		return
	var bars := Control.new()
	bars.name = "Bars"
	UiScale.fit(bars)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.draw.connect(func() -> void:
		bars.draw_rect(Rect2(0, 0, SCREEN.x, TOP_BAR), Color.BLACK)
		bars.draw_rect(Rect2(0, SCREEN.y - BOTTOM_BAR, SCREEN.x, BOTTOM_BAR), Color.BLACK)
		bars.draw_rect(Rect2(0, SCREEN.y - BOTTOM_BAR, SCREEN.x, 1), GOLD.darkened(0.5)))
	_canvas.add_child(bars)
	_build_words()
	_veil = ColorRect.new()
	_veil.name = "Fade"
	UiScale.fit(_veil)
	_veil.color = Color.BLACK
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_veil)
	_paint()
	if not spec.get("quiet", false):
		Sound.play("story_sting", -2.0, 0.0)


## The title on the band above, the witness's face, name and words below.
func _build_words() -> void:
	_title = Label.new()
	_title.name = "Title"
	_title.text = spec.get("title", "")
	_title.position = Vector2(0, 5)
	_title.size = Vector2(SCREEN.x, 14)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", GOLD)
	_canvas.add_child(_title)
	if spec.has("big_title") and spec.big_title == ProjectSettings.get_setting("application/config/name") \
			and ResourceLoader.exists(TitleScreen.LOGO):
		# the game's own name: the drawn logo, as on the title screen
		var logo := TextureRect.new()
		logo.name = "BigTitle"
		logo.texture = FineArt.tex(TitleScreen.LOGO)
		logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		logo.position = Vector2(roundf((SCREEN.x - logo.texture.get_size().x) / 2.0), TOP_BAR + 10)
		_big = logo
		_big.modulate.a = 0.0
	elif spec.has("big_title"):
		var big := Label.new()
		big.name = "BigTitle"
		big.text = spec.big_title
		big.position = Vector2(0, TOP_BAR + 22)
		big.size = Vector2(SCREEN.x, 40)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		big.add_theme_font_size_override("font_size", 30)
		big.add_theme_color_override("font_color", Color(1, 0.831, 0.541))
		big.add_theme_color_override("font_outline_color", INK)
		big.add_theme_constant_override("outline_size", 6)
		_big = big
		_big.modulate.a = 0.0
	if _big:
		_canvas.add_child(_big)
	var band_top := SCREEN.y - BOTTOM_BAR
	_portrait = TextureRect.new()
	_portrait.name = "Portrait"
	_portrait.texture = Portraits.for_speaker(sighting.get("who", ""), spec.get("mood", "surprised"))
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.position = Vector2(14, band_top + 8)
	_portrait.size = Vector2(50, 50)
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.add_child(_portrait)
	var left := 74.0 if _portrait.texture else 16.0
	var width := SCREEN.x - left - 14
	_who = Label.new()
	_who.name = "Who"
	_who.text = "%s, %s" % [sighting.get("who", ""), spec.get("from", "")] if spec.get("from", "") != "" else sighting.get("who", "")
	_who.add_theme_color_override("font_color", GOLD)
	_who.clip_text = true
	_canvas.add_child(_who)
	_who.position = Vector2(left, band_top + 6)
	_who.size = Vector2(width, 12)
	_text = Label.new()
	_text.name = "Words"
	_text.text = sighting.get("text", "")
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_color_override("font_color", PAPER)
	_text.visible_characters = 0
	_canvas.add_child(_text)
	# a wrapping label is sized once it's in the tree, or it grows to fit
	_text.position = Vector2(left, band_top + 20)
	_text.size = Vector2(width, BOTTOM_BAR - 24)
	if not _lines.is_empty() or spec.has("seconds"):
		# the narrator's own words, centred on the band, with no face or name
		_who.visible = false
		_portrait.texture = null
		_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_text.position = Vector2(24, band_top + 12)
		_text.size = Vector2(SCREEN.x - 48, BOTTOM_BAR - 18)
		_text.text = _lines[0] if not _lines.is_empty() else sighting.get("text", "")
		if spec.has("seconds"):
			_text.visible_characters = -1


## Paints the sky and the skyline for the moment's hour, and finds where the
## speck stands: [code]figure[/code] is {"x", "down"}, a column of the
## landmark layer and how far down its face (0 the skyline, 1 its foot).
func _paint() -> void:
	var painted: Dictionary = spec.get("painted", {})
	if not painted.is_empty() and VistaPicture.has_view(str(painted.view)):
		_pic = VistaPicture.new()
		_pic.name = "Vista"
		UiScale.fit(_pic)
		_pic.show_view(str(painted.view))
		_pic.set_light(float(spec.get("hour", 12.0)), int(spec.get("season", VistaArt.SUMMER)), {"clouds": float(spec.get("cover", 0.25))})
		_pic.set_photograph(spec.get("photograph", false))
		_canvas.add_child(_pic)
		_canvas.move_child(_pic, 0)
		_ready_to_draw = true
		return
	# (the vistas' painters, VistaArt: the banded sky with its clouds, the
	# forested ridges, the haze, the Valley floor)
	var hour := float(spec.get("hour", 12.0))
	var pal := VistaArt.enrich(ClimbSky.palette(hour), int(spec.get("season", VistaArt.SUMMER)))
	var seed_value := hash(spec.get("title", ""))
	var day_t := clampf((hour - 5.5) / 15.0, 0.0, 1.0)
	var sun := Vector2i(int(lerpf(440, 330, day_t)), int(150 - sin(day_t * PI) * 120) - SKY_TOP)
	if spec.get("sun_behind", false):
		# the sun's at your back: its warmth on the horizon, no disc
		sun = Vector2i(240, 900)
	_sky = ImageTexture.create_from_image(VistaArt.sky(pal, SCREEN.x, SKY_H, sun, Vector2i(410, 46 - SKY_TOP),
		float(spec.get("cover", 0.25)), seed_value, 0))
	var land := ClimbLandscape.build({"view": spec.get("view", []), "ground": spec.get("ground", "valley_forest"),
		"alpine": spec.get("alpine", false), "rich": true, "vantage": spec.get("vantage", "")}, pal, seed_value)
	_layers.clear()
	_falls = land.get("falls", []).duplicate() if spec.get("bright_falls", false) else []
	for l: Dictionary in land.layers:
		_layers.append({"tex": ImageTexture.create_from_image(l.image), "sink": l.sink, "pad": l.pad, "image": l.image})
	var fig: Dictionary = spec.get("figure", {})
	if not fig.is_empty():
		_figure_layer = int(fig.get("l", 1))
		var im: Image = _layers[_figure_layer].image
		var x := clampi(int(fig.x), 0, im.get_width() - 1)
		var base: int = ClimbLandscape.LAYER_BASE[_figure_layer] + 10 + ClimbLandscape.PAD
		var top: int = base
		for y in range(0, base):
			if im.get_pixel(x, y).a > 0.5:
				top = y
				break
		_figure = Vector2(x, lerpf(top, base, float(fig.get("down", 0.3))))
	# a fall poured down a landmark's face (spec.falls: {"k", "at" across it
	# 0..1, "drop" how far down its face}), where the painter left none
	for want: Dictionary in spec.get("falls", []):
		for peak: Dictionary in land.get("peaks", []):
			if peak.k != want.k:
				continue
			var li := int(peak.layer)
			var im: Image = _layers[li].image
			var fx := clampi(int(lerpf(peak.x0, peak.x1, float(want.get("at", 0.5)))), 0, im.get_width() - 1)
			var base: int = ClimbLandscape.LAYER_BASE[li] + 10 + ClimbLandscape.PAD
			var top := base
			for y in range(0, base):
				if im.get_pixel(fx, y).a > 0.5:
					top = y
					break
			_falls.append({"x": fx, "y0": top + 2, "y1": int(lerpf(top, base, float(want.get("drop", 0.6)))), "layer": li})
	for l: Dictionary in _layers:
		l.erase("image")
	_ready_to_draw = true


## How far the view has risen (0 to 1, eased), as the wall's height does.
func rise() -> float:
	var from: float = spec.get("rise_from", 0.45)
	var to: float = spec.get("rise_to", 0.7)
	var t := clampf(_time / float(spec.get("rise", RISE)), 0.0, 1.0)
	return lerpf(from, to, t * t * (3.0 - 2.0 * t))


func _process(delta: float) -> void:
	_time += delta
	if _closing:
		_fade = minf(_fade + delta / FADE, 1.0)
		if _fade >= 1.0:
			finished.emit()
			queue_free()
	elif spec.has("seconds") or spec.get("picture_only", false):
		_fade = maxf(_fade - delta / float(spec.get("fade", FADE)), 0.0)
		if spec.has("seconds") and _time >= float(spec.seconds):
			close()
	else:
		_fade = maxf(_fade - delta / FADE, 0.0)
		if _fade <= 0.0:
			var cps := Settings.chars_per_second()
			_shown = _shown + delta * cps if cps > 0.0 else float(_text.text.length())
			_text.visible_characters = mini(int(_shown), _text.text.length())
		if not _lines.is_empty():
			_next_line(delta)
		elif _text.visible_characters >= _text.text.length() and _time > RISE + LINGER * 2.0:
			close()
	if _big:
		_big.modulate.a = clampf((_time - float(spec.get("big_title_at", 0.0))) / 2.5, 0.0, 1.0)
	_veil.color.a = _fade
	_picture.queue_redraw()


## Narrator captions: once a line is all out it holds (a beat per few words),
## then the next one types; after the last, the view lingers and closes.
func _next_line(delta: float) -> void:
	if not is_revealed():
		return
	_line_hold += delta
	var hold := LINGER + _text.text.length() / 40.0
	if _line_hold < hold:
		return
	if _line + 1 < _lines.size():
		_line += 1
		_line_hold = 0.0
		_shown = 0.0
		_text.text = _lines[_line]
		_text.visible_characters = 0
	elif _time > float(spec.get("rise", RISE)):
		close()


## Starts the fade back to the world.
func close() -> void:
	_closing = true


## What confirm does: shows all the words, then the next caption, then
## closes. (The opening calls it, holding the keys itself: no_keys.)
func advance() -> void:
	if _closing:
		return
	if not is_revealed():
		_shown = float(_text.text.length())
		_text.visible_characters = -1
	elif not _lines.is_empty() and _line + 1 < _lines.size():
		_line_hold = INF # on to the next caption
	else:
		close()


## True once every word is showing.
func is_revealed() -> bool:
	return _text.visible_characters >= _text.text.length()


func _input(event: InputEvent) -> void:
	if _closing or spec.has("seconds") or spec.get("picture_only", false) or spec.get("no_keys", false):
		return
	if MenuInput.confirm(event):
		get_viewport().set_input_as_handled()
		advance()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## The view: sky, skyline layers (rising), the speck, and what the witness
## stood among in front. (On its own Control, so a photograph can be grey.)
func _draw_picture() -> void:
	var c := _picture
	if not _ready_to_draw:
		c.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color.BLACK)
		return
	if _pic:
		_draw_painted(c)
		return
	c.draw_texture(_sky, Vector2(0, SKY_TOP))
	var h := rise()
	for i in _layers.size():
		var l: Dictionary = _layers[i]
		c.draw_texture(l.tex, Vector2(0, roundf(h * l.sink) - l.pad))
		for f: Dictionary in _falls:
			if int(f.layer) == i:
				_draw_fall(c, f, roundf(h * l.sink) - l.pad)
		if i == _figure_layer and _figure.x >= 0.0 and spec.get("figure_kind", "climber") != "wreck":
			_draw_figure(c, _figure + Vector2(0, roundf(h * l.sink) - l.pad))
	if spec.get("cloud_sea", false):
		_draw_cloud_sea(c, roundf(h * _layers[1].sink) - _layers[1].pad)
	if spec.get("figure_kind", "") == "wreck":
		# the wreck lies in the near grass, in front of everything
		_draw_wreck(c, Vector2(spec.get("wreck_x", 300.0), SCREEN.y - BOTTOM_BAR - 14.0))
	_draw_foreground(c)


## The real view: the camera holds its landmark and rises, the speck stands
## where it really was, and the witness's foreground stays in front.
func _draw_painted(c: CanvasItem) -> void:
	var p: Dictionary = spec.painted
	var m := _pic.meta
	var z := maxf(1.0, roundf(float(p.get("zoom", 1.0))))
	var bare: bool = spec.get("picture_only", false)
	var top := 0.0 if bare else TOP_BAR
	var bottom := SCREEN.y if bare else SCREEN.y - BOTTOM_BAR
	var hold := VistaPicture.anchor_of(m, str(p.get("center", "")))
	if hold == Vector2.INF:
		hold = Vector2(VistaPicture.size_of(m).x * 0.5, VistaPicture.horizon_of(m))
	var span: Array = p.get("rise", [-3.0, 2.0])
	var t := clampf(_time / float(spec.get("rise", RISE)), 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	var up := VistaPicture.up_of(m, hold.y) + lerpf(float(span[0]), float(span[1]), t)
	var look := Vector2(hold.x + float(p.get("pan", 0.0)) * VistaPicture.density_of(m), VistaPicture.y_of(m, up))
	var origin := Vector2(SCREEN.x * 0.5, (top + bottom) * 0.5) - look * z
	var size := VistaPicture.size_of(m) * z
	origin.x = clampf(origin.x, minf(SCREEN.x - size.x, 0.0), 0.0)
	origin.y = maxf(origin.y, bottom - size.y)
	origin = origin.round()
	_pic.set_camera(origin, z)
	var at := VistaPicture.anchor_of(m, str(p.get("figure", "")))
	if at != Vector2.INF and spec.get("figure_kind", "climber") != "wreck":
		_draw_figure(c, origin + (at + Vector2(float(p.get("figure_dx", 0.0)), float(p.get("figure_dy", 0.0)))) * z)
	if spec.get("cloud_sea", false):
		var deck := origin.y + VistaPicture.y_of(m, float(p.get("sea", -7.0))) * z
		_draw_cloud_sea(c, deck - (ClimbLandscape.LAYER_BASE[1] + ClimbLandscape.PAD - 52.0))
	if spec.get("figure_kind", "") == "wreck":
		_draw_wreck(c, Vector2(spec.get("wreck_x", 300.0), bottom - 14.0))
	_draw_foreground(c)


## A waterfall in full spring flow: a bright ribbon down the painted one,
## shimmering, with a puff of mist at its foot.
func _draw_fall(c: CanvasItem, f: Dictionary, shift: float) -> void:
	var x := float(f.x)
	var y0 := float(f.y0) + shift
	var y1 := float(f.y1) + shift
	var y := y0
	while y < y1:
		var t := (y - y0) / maxf(y1 - y0, 1.0)
		var wobble := roundf(sin(y * 0.07) * 0.8)
		var lit := 0.75 + 0.25 * sin(y * 0.5 - _time * 6.0)
		c.draw_rect(Rect2(x + wobble, y, 2.0 + roundf(t * 2.0), 2), Color(0.93, 0.96, 1.0, 0.9 * lit))
		y += 2.0
	var puff := 0.6 + 0.4 * sin(_time * 1.3)
	c.draw_circle(Vector2(x + 1, y1 + 2), 6.0 + puff * 2.0, Color(0.92, 0.95, 1.0, 0.25))
	c.draw_circle(Vector2(x + 1, y1 + 1), 3.5, Color(0.95, 0.97, 1.0, 0.45))


## You, very small: a climber two pixels wide, catching the light, with a
## slow ring of light round them so the eye finds them. At night, a headlamp.
func _draw_figure(c: CanvasItem, at: Vector2) -> void:
	var kind: String = spec.get("figure_kind", "climber")
	var p := at.round()
	if kind == "headlamp":
		for k in 3:
			var on := fmod(_time * (1.3 + k * 0.4) + k, 2.0) < 1.6
			var lamp := p + Vector2(k * 7 - 7, k * 11 - 8)
			if on:
				c.draw_rect(Rect2(lamp - Vector2(2, 2), Vector2(5, 5)), Color(1.0, 0.85, 0.5, 0.25))
				c.draw_rect(Rect2(lamp, Vector2(1, 1)), Color("fff2c0"))
		return
	if kind == "stakes":
		# Muir's stakes in a line across the ice, and the climber beside them
		for k in 5:
			var s := p + Vector2(-26 + k * 11, 4 + k)
			c.draw_rect(Rect2(s, Vector2(1, 4)), Color("3a2a22"))
	var pulse := 0.5 + 0.5 * sin(_time * 2.4)
	# a soft ring of light, so the eye finds the speck
	c.draw_arc(p + Vector2(1, -4), 9.0 + pulse * 3.0, 0.0, TAU, 24, Color(1.0, 0.95, 0.8, 0.35 + 0.35 * pulse), 1.0)
	c.draw_arc(p + Vector2(1, -4), 5.0, 0.0, TAU, 16, Color(1.0, 0.95, 0.8, 0.15), 3.0)
	# the climber: three pixels wide, lit on the sun side
	c.draw_rect(Rect2(p + Vector2(-1, -8), Vector2(4, 8)), Color("1e1614"))
	c.draw_rect(Rect2(p + Vector2(0, -7), Vector2(2, 3)), PlayerLook.tint("top", "b3362b"))
	c.draw_rect(Rect2(p + Vector2(0, -4), Vector2(2, 3)), Color("3a4466"))
	c.draw_rect(Rect2(p + Vector2(0, -9), Vector2(2, 2)), Color("f0c088"))
	c.draw_rect(Rect2(p + Vector2(-2, -8), Vector2(1, 2)), Color("f0c088"))


## A sea of cloud filling the Valley up to the middle layer's feet, lit
## from behind the viewer, and their shadow on it ringed by a glory (the
## round rainbow seen around your own shadow on cloud, with the sun at your
## back). [param shift] is where the middle layer is drawn.
func _draw_cloud_sea(c: CanvasItem, shift: float) -> void:
	var top := ClimbLandscape.LAYER_BASE[1] + ClimbLandscape.PAD - 52.0 + shift
	var bottom := SCREEN.y if spec.get("picture_only", false) else SCREEN.y - BOTTOM_BAR
	var lit := Color("fff4e6")
	var body := Color("e6dce8")
	var shade := Color("b8b0cc")
	# the deck: billows along the top, slowly drifting, shading down
	var step := 4.0
	var x := 0.0
	while x < SCREEN.x:
		var bump := 3.0 * sin(x * 0.045 + _time * 0.15) + 2.0 * sin(x * 0.11 - _time * 0.1) + 1.5 * sin(x * 0.23)
		var y0 := roundf(top + bump)
		c.draw_rect(Rect2(x, y0, step, 2), lit)
		c.draw_rect(Rect2(x, y0 + 2, step, 5), body)
		c.draw_rect(Rect2(x, y0 + 7, step, bottom - y0 - 7), body.lerp(shade, 0.35))
		x += step
	# soft bands of shade in the deck, further down
	for k in 4:
		var y := top + 14.0 + k * 11.0
		for xx in range(0, int(SCREEN.x), 8):
			var w := sin(xx * 0.03 + k * 1.7 + _time * 0.08)
			if w > 0.2:
				c.draw_rect(Rect2(xx, y + roundf(w * 2.0), 8, 2), shade.lerp(body, 0.4))
	# the glory, and your shadow at its middle, thrown long down the cloud
	var g := Vector2(float(spec.get("glory_x", 240.0)), top + 18.0)
	var pulse := 0.85 + 0.15 * sin(_time * 1.2)
	var bands := [Color("6a7ad8"), Color("6ac0a0"), Color("e8d860"), Color("e89a5a"), Color("d0607a")]
	for i in bands.size():
		var col: Color = bands[i]
		col.a = 0.55 * pulse
		c.draw_arc(g, 11.0 + i * 2.0, 0.0, TAU, 40, col, 2.0)
	c.draw_arc(g, 8.0, 0.0, TAU, 32, Color(1, 1, 1, 0.5 * pulse), 4.0)
	var dark := Color(0.32, 0.3, 0.42, 0.75)
	c.draw_rect(Rect2(g + Vector2(-1, -4), Vector2(3, 3)), dark)
	c.draw_rect(Rect2(g + Vector2(-2, -1), Vector2(5, 7)), dark)
	c.draw_colored_polygon(PackedVector2Array([g + Vector2(-2, 6), g + Vector2(3, 6), g + Vector2(6, 26), g + Vector2(-5, 26)]),
		Color(dark, 0.45))


## The old car at El Portal, one axle gone: rust on the gold grass.
func _draw_wreck(c: CanvasItem, p: Vector2) -> void:
	var rust := Color("8a4a2a")
	c.draw_rect(Rect2(p + Vector2(-14, -8), Vector2(28, 6)), rust)
	c.draw_rect(Rect2(p + Vector2(-8, -12), Vector2(14, 4)), rust.darkened(0.2))
	c.draw_rect(Rect2(p + Vector2(-6, -11), Vector2(4, 2)), Color("3a3a40"))
	c.draw_rect(Rect2(p + Vector2(0, -11), Vector2(4, 2)), Color("3a3a40"))
	# one wheel still on; the back sits in the grass where the axle was
	c.draw_circle(p + Vector2(-9, -2), 3.0, Color("2a2a2e"))
	c.draw_rect(Rect2(p + Vector2(6, -3), Vector2(8, 2)), rust.darkened(0.4))
	var pulse := 0.5 + 0.5 * sin(_time * 2.4)
	c.draw_arc(p + Vector2(10, -2), 5.0 + pulse * 2.0, 0.0, TAU, 20, Color(1.0, 0.95, 0.8, 0.2 + 0.25 * pulse), 1.0)


## What the witness was standing among: Lamon's apple trees, Camp Curry's
## tent cabins, a print's white border...
func _draw_foreground(c: CanvasItem) -> void:
	var bottom := SCREEN.y if spec.get("picture_only", false) else SCREEN.y - BOTTOM_BAR
	var dark := Color("14100e")
	match spec.get("foreground", ""):
		"orchard":
			# Lamon's apple trees against the dawn: crooked trunks, low
			# spreading crowns of clumps, a rim of dawn light, blossom
			var leaf := Color("1a1c16")
			var rim := Color("4a3a52")
			for k in 3:
				var x := 40.0 + k * 170.0 + (k % 2) * 30.0
				c.draw_rect(Rect2(x - 2, bottom - 26, 5, 26), dark)
				c.draw_rect(Rect2(x + 2, bottom - 30, 8, 3), dark)
				c.draw_rect(Rect2(x - 9, bottom - 28, 8, 3), dark)
				var clumps := [Vector3(0, -40, 15), Vector3(-17, -33, 12), Vector3(17, -35, 13), Vector3(-8, -50, 11), Vector3(10, -49, 11), Vector3(-27, -27, 8), Vector3(26, -28, 8)]
				for cl: Vector3 in clumps:
					c.draw_circle(Vector2(x + cl.x - 1, bottom + cl.y - 1), cl.z, rim)
				for cl: Vector3 in clumps:
					c.draw_circle(Vector2(x + cl.x, bottom + cl.y), cl.z, leaf)
				for b in 6:
					c.draw_rect(Rect2(x - 22 + b * 9, bottom - 54 + (b * 7) % 24, 2, 2), Color("e8b8c4"))
		"tents":
			for k in 4:
				var x := 20.0 + k * 128.0
				var w := 70.0
				var roof := PackedVector2Array([Vector2(x, bottom), Vector2(x + w / 2.0, bottom - 22), Vector2(x + w, bottom)])
				c.draw_colored_polygon(roof, dark)
				c.draw_rect(Rect2(x + w / 2.0 - 4, bottom - 10, 8, 10), Color(1.0, 0.8, 0.4, 0.5) if k % 2 == 0 else dark)
		"pines":
			# conifers in tiers, drooping at the tips, a trunk at the foot
			for k in 7:
				var x := 10.0 + k * 74.0
				var hgt := 46.0 + (k % 3) * 12.0
				c.draw_rect(Rect2(x - 2, bottom - 8, 4, 8), dark)
				for tier in 4:
					var t := float(tier) / 4.0
					var y0 := bottom - 6 - hgt * t
					var half := 15.0 * (1.0 - t * 0.7)
					c.draw_colored_polygon(PackedVector2Array([Vector2(x - half, y0), Vector2(x, y0 - hgt * 0.38),
						Vector2(x + half, y0), Vector2(x + half * 0.6, y0 + 2), Vector2(x - half * 0.6, y0 + 2)]), dark)
	if spec.get("foreground", "") == "summit_lip":
		# the edge of the summit, granite lit pink by the sun behind you
		var rock := PackedVector2Array([Vector2(0, bottom - 9), Vector2(120, bottom - 12), Vector2(230, bottom - 7),
			Vector2(330, bottom - 11), Vector2(480, bottom - 6), Vector2(480, bottom), Vector2(0, bottom)])
		c.draw_colored_polygon(rock, Color("3a2e34"))
		c.draw_polyline(PackedVector2Array([rock[0], rock[1], rock[2], rock[3], rock[4]]), Color("c89888"), 1.0)
	if spec.get("photograph", false):
		# the white border of the print
		var edge := 10.0
		var mat := Color("e8e4d8")
		c.draw_rect(Rect2(0, TOP_BAR, SCREEN.x, edge), mat)
		c.draw_rect(Rect2(0, bottom - edge, SCREEN.x, edge), mat)
		c.draw_rect(Rect2(0, TOP_BAR, edge, bottom - TOP_BAR), mat)
		c.draw_rect(Rect2(SCREEN.x - edge, TOP_BAR, edge, bottom - TOP_BAR), mat)
