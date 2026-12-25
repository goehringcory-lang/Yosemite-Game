class_name StoryVista
extends CanvasLayer
## A sighting, seen the way the person who saw it saw it: a few seconds of
## the valley from their side, painted from the real terrain (VistaPicture),
## with the speck that was you somewhere on the granite, what the witness stood
## among in front of it, and their words under it. StoryMoments plays one the
## first time each sighting comes true (GuardianSearch.SIGHTINGS).
##
##   var vista := StoryVista.new()
##   vista.setup(StoryMoments.MOMENTS["partner_apron"], {"who": "James Lamon", "text": "..."})
##   add_child(vista)
##   await vista.finished
##
## Letterboxed like a film. The view tips up slowly, what stands close by
## sinking out of it, the speck catches the light, and the witness's portrait
## and words type out on the band below. Confirm shows all the words, then
## closes; cancel closes at once.
##
## The picture is [code]painted[/code]: {"view": a folder of assets/vistas,
## "center": the landmark (one of the view's anchors) the camera holds, "rise":
## [from, to] degrees above that landmark the middle of the screen looks as the
## view rises, "pan": degrees to the right of it, "zoom" (a whole number: 1,
## the default, draws a painted texel as big as one of the world's pixels; 2
## as big as one of the menus' pixels; never between, so no texel is drawn a
## pixel wider than its neighbor), "figure": the anchor the speck stands at,
## "figure_dx" / "figure_dy": how far from it (menu pixels), "glory": [bearing,
## degrees above level] of your shadow on a sea of cloud}. In front of it stands
## [code]foreground[/code], a strip of assets/vistas/near (tools/vistas/near.py),
## with [code]foreground_sun[/code] (0..1, all of it unless given) of the hour's
## sun on it, and [code]mark[/code] rings a spot on the strip (pixels from its
## left and above its foot). [code]dry[/code] stops the falls that quit by the
## end of summer.
##
## The story's bookends use it in other ways, by keys in the spec:
## [code]lines[/code] (narrator captions typed one after another on the band,
## with no witness: the opening's Tunnel View), [code]seconds[/code] (plays
## that long and closes itself, ignoring the keys: the looking-glass's
## montage), [code]big_title[/code] / [code]big_title_at[/code] (a large
## title that fades in over the view), [code]rise[/code] (seconds to rise),
## [code]risen[/code] (how far up it starts, 0..1), [code]quiet[/code] (no
## sting), and [code]picture_only[/code] (no bars or words, under the end
## credits; [code]layer[/code] sets the canvas layer).

signal finished

const SCREEN := Vector2(480, 270)
const TOP_BAR := 24.0
const BOTTOM_BAR := 66.0
const FADE := 0.6
## How long the view takes to rise, and how long it holds after the words.
const RISE := 9.0
const LINGER := 2.5
const INK := Color("2a1b14")
const GOLD := Color("e8c068")
const PAPER := Color("efe4c8")
const GRAYSCALE := preload("res://assets/shaders/photograph.gdshader")
const NEAR := "res://assets/vistas/near/%s.webp"
## You, very small, from behind: a climber on the rock with one arm up. (h the
## hat, f skin, t your top, p trousers, b boots, k the dark round you.)
const SPECK := [
	"....kkk.",
	".kkkkfk.",
	".khhkfk.",
	"khhhhtk.",
	".kffktk.",
	".kttttk.",
	"kttttk..",
	"ktttttk.",
	"kfktttk.",
	"kfkpppk.",
	".kkpppk.",
	".kppkpk.",
	".kpk.kpk",
	"kppk.kpk",
	"kbk..kbk",
	"kkk..kkk",
]
const SPECK_COLORS := {"h": Color("6a4a30"), "f": Color("f0c088"), "t": Color("b3362b"), "p": Color("3f4a70"), "b": Color("5a3a28"), "k": Color("1c1518")}
## The lamps strung up the wall at night, from where the figure stands.
const LAMPS := [Vector2(-1, -16), Vector2(0, 4), Vector2(-3, 26)]

var spec: Dictionary = {}
var sighting: Dictionary = {}
var _canvas: Control
var _picture: Control
var _veil: ColorRect
var _title: Label
var _who: Label
var _text: Label
var _portrait: TextureRect
var _time := 0.0
var _fade := 1.0
var _shown := 0.0
var _closing := false
## Narrator captions (spec.lines) and which one is typing.
var _lines: PackedStringArray = []
var _line := 0
var _line_hold := 0.0
var _big: Control
## The view painted from the real terrain.
var _pic: VistaPicture
## What stands close by, and the hour's light on it.
var _near: Texture2D
var _near_light := Color.WHITE
static var _glory: Texture2D
## The speck's colors: your own.
var _speck := {}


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
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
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


## Lights the view for the moment's hour, and stands what's close by in front.
func _paint() -> void:
	var hour := float(spec.get("hour", 12.0))
	var view := str((spec.get("painted", {}) as Dictionary).get("view", ""))
	if VistaPicture.has_view(view):
		_pic = VistaPicture.new()
		_pic.name = "Vista"
		UiScale.fit(_pic)
		_pic.show_view(view)
		_pic.set_light(hour, int(spec.get("season", GameClock.Season.SUMMER)), {"clouds": float(spec.get("cover", 0.25))})
		if spec.get("dry", false):
			_pic.dry_falls()
		_pic.set_photograph(spec.get("photograph", false))
		_canvas.add_child(_pic)
		_canvas.move_child(_pic, 0)
	var strip := NEAR % spec.get("foreground", "")
	if ResourceLoader.exists(strip):
		_near = load(strip)
		_near_light = near_light(hour, float(spec.get("foreground_sun", 1.0)))
	_speck = SPECK_COLORS.duplicate()
	var mine := PlayerLook.climb_colors()
	if not mine.is_empty():
		_speck.merge({"h": mine.hair if mine.hat_kind == "none" else mine.hat, "f": mine.skin, "t": mine.shirt, "p": mine.pants}, true)


## The colour that turns noon's light on a painted thing into [param hour]'s,
## with [param sun] (0..1) of its sun or moon reaching it.
static func near_light(hour: float, sun: float) -> Color:
	var seen := func(l: Dictionary, share: float) -> Vector3:
		var w: Vector4 = l.w
		var light: Vector3 = l.amb * 0.95 + l.sun * (w.x + w.y + w.z + w.w) * 1.2 * share
		# (as the view's shader tones a middling colour)
		return Vector3.ONE - Vector3(exp(-0.61 * light.x), exp(-0.61 * light.y), exp(-0.61 * light.z))
	var c: Vector3 = seen.call(VistaPicture.light(hour), sun) / seen.call(VistaPicture.light(12.0), 1.0)
	return Color(minf(c.x, 1.0), minf(c.y, 1.0), minf(c.z, 1.0))


## How far the view has risen (0 to 1, eased).
func rise() -> float:
	return lerpf(float(spec.get("risen", 0.0)), 1.0, smoothstep(0.0, 1.0, _time / float(spec.get("rise", RISE))))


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


## The bottom of the picture on the screen: the words' band, or the screen's foot.
func _foot() -> float:
	return SCREEN.y if spec.get("picture_only", false) else SCREEN.y - BOTTOM_BAR


## Where the panorama's top left sits once the view has risen [param t] of the
## way: its landmark held in the middle, the view tipping up past it.
func _origin(t: float) -> Vector2:
	var p: Dictionary = spec.painted
	var m := _pic.meta
	var z := maxf(1.0, roundf(float(p.get("zoom", 1.0))))
	var top := 0.0 if spec.get("picture_only", false) else TOP_BAR
	var hold := VistaPicture.anchor_of(m, str(p.get("center", "")))
	if hold == Vector2.INF:
		hold = Vector2(VistaPicture.size_of(m).x * 0.5, VistaPicture.horizon_of(m))
	var span: Array = p.get("rise", [-3.0, 2.0])
	var up := VistaPicture.up_of(m, hold.y) + lerpf(float(span[0]), float(span[1]), t)
	var look := Vector2(hold.x + float(p.get("pan", 0.0)) * VistaPicture.density_of(m), VistaPicture.y_of(m, up))
	var origin := Vector2(SCREEN.x * 0.5, (top + _foot()) * 0.5) - look * z
	var size := VistaPicture.size_of(m) * z
	origin.x = clampf(origin.x, minf(SCREEN.x - size.x, 0.0), 0.0)
	origin.y = maxf(origin.y, _foot() - size.y)
	return origin.snappedf(1.0 / VistaPicture.TEXELS)


## The view: the camera holds its landmark and rises, the speck stands where
## it really was, and what the witness stood among sinks out of the way in
## front. (On its own Control, so a photograph can be grey.)
func _draw_picture() -> void:
	var c := _picture
	if _pic == null:
		c.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color.BLACK)
		return
	var p: Dictionary = spec.painted
	var m := _pic.meta
	var z := maxf(1.0, roundf(float(p.get("zoom", 1.0))))
	var origin := _origin(rise())
	_pic.set_camera(origin, z)
	var at := figure_at(p, m)
	if at != Vector2.INF:
		_draw_figure(c, origin + at * z)
	if p.has("glory"):
		_draw_glory(c, origin + Vector2(VistaPicture.x_of(m, float(p.glory[0])), VistaPicture.y_of(m, float(p.glory[1]))) * z)
	_draw_near(c, origin.y - _origin(0.0).y)
	if spec.get("photograph", false):
		# the white border of the print
		var edge := 10.0
		var mat := Color("e8e4d8")
		var foot := _foot()
		c.draw_rect(Rect2(0, TOP_BAR, SCREEN.x, edge), mat)
		c.draw_rect(Rect2(0, foot - edge, SCREEN.x, edge), mat)
		c.draw_rect(Rect2(0, TOP_BAR, edge, foot - TOP_BAR), mat)
		c.draw_rect(Rect2(SCREEN.x - edge, TOP_BAR, edge, foot - TOP_BAR), mat)


## Where the speck's feet are in the view [param m] (VistaPicture.facts), in
## menu pixels, or Vector2.INF when [param p] (a spec's painted) has none.
static func figure_at(p: Dictionary, m: Dictionary) -> Vector2:
	var at := VistaPicture.anchor_of(m, str(p.get("figure", "")))
	return at if at == Vector2.INF else at + Vector2(float(p.get("figure_dx", 0.0)), float(p.get("figure_dy", 0.0)))


## The trees, tents or grass the witness stood among, [param sunk] below where
## they stood when the view began to rise.
func _draw_near(c: CanvasItem, sunk: float) -> void:
	if _near == null:
		return
	var size := _near.get_size() / VistaPicture.TEXELS
	c.draw_texture_rect(_near, Rect2(Vector2(0.0, _foot() - size.y + sunk), size), false, _near_light)
	if spec.has("mark"):
		var mark: Array = spec.mark
		_draw_ring(c, Vector2(float(mark[0]) / VistaPicture.TEXELS, _foot() - float(mark[1]) / VistaPicture.TEXELS + sunk), 7.0)


## A soft ring of light, so the eye finds the spot (dark at its edge, so it
## shows on snow too).
func _draw_ring(c: CanvasItem, at: Vector2, radius: float) -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 2.4)
	var wide := radius + pulse * 2.5
	c.draw_arc(at, wide + 0.5, 0.0, TAU, 32, Color(0.16, 0.12, 0.26, 0.12 + 0.2 * pulse), 0.5)
	c.draw_arc(at, wide, 0.0, TAU, 32, Color(1.0, 0.95, 0.8, 0.35 + 0.35 * pulse), 0.5)
	c.draw_arc(at, radius * 0.75, 0.0, TAU, 24, Color(1.0, 0.95, 0.8, 0.1), 2.5)


## You, very small on the rock, in a slow ring of light. At night, the lamps of
## the party on the wall.
func _draw_figure(c: CanvasItem, at: Vector2) -> void:
	var kind: String = spec.get("figure_kind", "climber")
	var px := 1.0 / VistaPicture.TEXELS
	var p := at.snappedf(px)
	if kind == "headlamp":
		for k in LAMPS.size():
			if fmod(_time * (0.5 + k * 0.17) + k, 2.0) < 1.7:
				var lamp: Vector2 = p + LAMPS[k]
				for glow: Array in [[5.0, 0.10], [3.0, 0.16], [1.5, 0.35]]:
					c.draw_circle(lamp, glow[0], Color(1.0, 0.86, 0.55, glow[1]))
				c.draw_rect(Rect2(lamp - Vector2(px, px), Vector2(1, 1)), Color("fff6d8"))
		return
	if kind == "stakes":
		# Muir's stakes in a line across the ice, and the climber beside them
		for k in 5:
			var s := p + Vector2(-26 + k * 10, 1.5 + k * 0.5)
			c.draw_rect(Rect2(s + Vector2(px, -px), Vector2(3, px)), Color(0.45, 0.5, 0.7, 0.4))
			c.draw_rect(Rect2(s - Vector2(0, 4), Vector2(1, 4)), Color("4a342a"))
			c.draw_rect(Rect2(s - Vector2(0, 4), Vector2(px, 4)), Color("a07a50"))
	_draw_ring(c, p + Vector2(0, -4), 9.0)
	var corner := p - Vector2(SPECK[0].length() * 0.5, SPECK.size()) * px
	for y in SPECK.size():
		for x in (SPECK[y] as String).length():
			var ch: String = SPECK[y][x]
			if ch != ".":
				c.draw_rect(Rect2(corner + Vector2(x, y) * px, Vector2(px, px)), _speck[ch])


## Your shadow on the sea of cloud, ringed by a glory: the round rainbow seen
## about the shadow of your own head, with the sun at your back.
func _draw_glory(c: CanvasItem, at: Vector2) -> void:
	if _glory == null:
		_glory = ImageTexture.create_from_image(glory_image())
	var size := _glory.get_size() / VistaPicture.TEXELS
	var breath := 0.86 + 0.14 * sin(_time * 0.9)
	c.draw_texture_rect(_glory, Rect2((at - Vector2(size.x * 0.5, size.x * 0.5)).snappedf(0.5), size), false, Color(1, 1, 1, breath))


## The glory and the shadow in it, painted a pixel at a time: the middle of its
## width is the shadow of your head.
static func glory_image() -> Image:
	var wide := 112
	var tall := 150
	var im := Image.create(wide, tall, false, Image.FORMAT_RGBA8)
	# from the middle out: a pale core, then two rings, violet inside to red outside
	var bands := Gradient.new()
	bands.offsets = PackedFloat32Array([0.0, 0.22, 0.34, 0.42, 0.5, 0.58, 0.66, 0.74, 0.82, 0.9, 1.0])
	bands.colors = PackedColorArray([Color(1, 0.98, 0.9, 0.75), Color(1, 0.95, 0.8, 0.7), Color(1, 0.8, 0.55, 0.62), Color(0.95, 0.5, 0.45, 0.55),
		Color(0.55, 0.5, 0.9, 0.5), Color(0.45, 0.72, 0.95, 0.5), Color(0.5, 0.88, 0.65, 0.5), Color(0.96, 0.9, 0.5, 0.48),
		Color(1, 0.68, 0.42, 0.42), Color(0.95, 0.42, 0.45, 0.28), Color(0.9, 0.4, 0.5, 0.0)])
	var middle := Vector2(wide, wide) * 0.5
	for y in tall:
		for x in wide:
			var at := Vector2(x + 0.5, y + 0.5) - middle
			var far := at.length() / (wide * 0.5)
			var grain := (((x & 1) * 2 + (y & 1) * 3) % 4) / 4.0 - 0.375
			var col := bands.sample(clampf(far + grain * 0.035, 0.0, 1.0)) if far < 1.0 else Color(0, 0, 0, 0)
			if _shadow_covers(at):
				# (long and soft toward your feet, a long way down on the cloud)
				var dark := lerpf(0.74, 0.0, clampf((at.y - 10.0) / (tall - wide * 0.5 - 12.0), 0.0, 1.0))
				dark = clampf(roundf((dark + grain * 0.1) * 8.0) / 8.0, 0.0, 1.0)
				var shade := Color(0.33, 0.33, 0.52)
				col = Color(shade.lerp(col, (1.0 - dark) * col.a), maxf(dark, col.a * (1.0 - dark * 0.5)))
			im.set_pixel(x, y, col)
	return im


## Whether your shadow lies at [param at], pixels from the middle of the glory:
## a hat and a head, shoulders with a pack over them, arms hanging a little
## clear, and legs that spread as the shadow runs down toward you.
static func _shadow_covers(at: Vector2) -> bool:
	var x := absf(at.x)
	var y := at.y
	if y < -9.0:
		return false
	if y < -4.0: # the crown of the hat
		return x < 4.6 - maxf(0.0, -7.0 - y)
	if y < -2.0: # its brim
		return x < 8.5
	if y < 4.0: # the head
		return x < 4.2 - maxf(0.0, y - 2.0) * 0.6
	if y < 6.0: # the neck
		return x < 2.6
	if y < 40.0:
		# shoulders, and the body tapering to the hips
		var t := y - 6.0
		var body := minf(4.0 + t * 2.4, 11.5 - t * 0.05)
		if x < minf(body, 8.6 + t * 0.03) or (t < 5.0 and x < body):
			return true
		# the arms, clear of it below the armpits
		var arm := 11.0 + t * 0.17
		return absf(x - arm) < 2.0 and t < 31.0
	# the legs
	var stride := (y - 40.0) * 0.11
	return x > stride and x < 9.6 + (y - 40.0) * 0.2
