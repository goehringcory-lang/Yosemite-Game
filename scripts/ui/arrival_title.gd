class_name ArrivalTitle
extends Control
## A Breath-of-the-Wild style region title card: the region's name big across
## the upper screen with a thin gold rule growing out under it and a subtitle
## below, no panel. Fades in, holds, fades out. The HUD adds one and calls
## show_title() the first time you arrive somewhere (see HUD.show_arrival).
## Drawn in the HUD's 480x270 UI pixels (see UiScale). Never takes input.

const TOP := 46.0
const MAX_WIDTH := 440.0
const TITLE_SIZES := [16, 14, 12, 10]
const SUBTITLE_SIZE := 9
const NOTE_SIZE := 7
const CREAM := Color("f5eee0")
const SUB := Color("e4ddcc")
const DARK := Color("2a1b14")
const GOLD := Color("f1cf6a")
const FADE_IN := 0.4
const HOLD := 1.4
const FADE_OUT := 0.6
## A soft dark glow behind the words, reaching this far past them, so they
## read over snow and sunlit granite as well as over shade.
const SHADE_SHADER := preload("res://assets/shaders/soft_shade.gdshader")
const SHADE_PAST := Vector2(110.0, 30.0)
const SHADE := 0.28

var _shade := ColorRect.new()
var _title := ""
var _subtitle := ""
var _note := ""
var _title_size := 16
var _rule := 0.0 # 0..1 how far the gold rule has grown
var _tween: Tween
var _showing := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = UiScale.SCREEN
	visible = false
	modulate.a = 0.0
	var soft := ShaderMaterial.new()
	soft.shader = SHADE_SHADER
	_shade.material = soft
	_shade.color = Color(DARK, SHADE)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.show_behind_parent = true
	add_child(_shade)


## True while a card is on screen.
func is_showing() -> bool:
	return _showing


## Hides the card without ending it while a menu or conversation covers the HUD.
func set_covered(covered: bool) -> void:
	self_modulate.a = 0.0 if covered else 1.0
	_shade.visible = not covered


## [param note] celebrates completing a part of the park.
func show_title(title: String, subtitle: String, note := "") -> void:
	if _tween:
		_tween.kill()
	_title = title
	_subtitle = subtitle
	_note = note
	var font := get_theme_default_font()
	_title_size = TITLE_SIZES[-1]
	for s: int in TITLE_SIZES:
		if font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x <= MAX_WIDTH:
			_title_size = s
			break
	var words := Vector2(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, _title_size).x, font.get_height(_title_size) + 3.0)
	for line: Array in [[subtitle, SUBTITLE_SIZE], [note, NOTE_SIZE]]:
		if line[0] != "":
			words.x = maxf(words.x, font.get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, line[1]).x)
			words.y += font.get_height(line[1]) + 3.0
	_shade.size = (words + SHADE_PAST * 2.0).ceil().min(UiScale.SCREEN)
	_shade.position = Vector2(floorf((UiScale.SCREEN.x - _shade.size.x) / 2.0), TOP - SHADE_PAST.y)
	_rule = 0.0
	_showing = true
	visible = true
	modulate.a = 0.0
	queue_redraw()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE_IN)
	_tween.parallel().tween_property(self, "_rule", 1.0, FADE_IN + 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.tween_interval(HOLD)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_OUT)
	_tween.tween_callback(_finish)


func _finish() -> void:
	_showing = false
	visible = false


func _process(_delta: float) -> void:
	if _showing:
		queue_redraw()


func _draw_centered(font: Font, text: String, y: float, fsize: int, color: Color) -> float:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var x := floorf((UiScale.SCREEN.x - w) / 2.0)
	var base := floorf(y + font.get_ascent(fsize))
	draw_string_outline(font, Vector2(x, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 2, DARK)
	draw_string(font, Vector2(x, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, color)
	return w


func _draw() -> void:
	if not _showing:
		return
	var font := get_theme_default_font()
	var w := _draw_centered(font, _title, TOP, _title_size, CREAM)
	var rule_y := floorf(TOP + font.get_height(_title_size) + 3.0)
	var half := floorf(clampf(w, 40.0, MAX_WIDTH) / 2.0 * _rule)
	var cx := floorf(UiScale.SCREEN.x / 2.0)
	if half >= 1.0:
		draw_rect(Rect2(cx - half - 1.0, rule_y - 1.0, half * 2.0 + 2.0, 3.0), DARK)
		draw_rect(Rect2(cx - half, rule_y, half * 2.0, 1.0), GOLD)
	var y := rule_y + 4.0
	if _subtitle != "":
		_draw_centered(font, _subtitle, y, SUBTITLE_SIZE, SUB)
		y += font.get_height(SUBTITLE_SIZE) + 2.0
	if _note != "":
		_draw_centered(font, _note, y, NOTE_SIZE, Color(GOLD, 0.95))
