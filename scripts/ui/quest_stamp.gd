class_name QuestStamp
extends Control
## "Quest complete" stamped across the top of the screen: a light card that
## lands a little big and settles, a gold rule drawn out under the quest's
## name, a few warm motes off its corners, then it fades. It waits while a
## conversation, a menu or a region's title card is up (the quest's own talk
## comes first), so it plays where you can see it. The HUD adds one and calls
## queue_stamp() when a quest is done. Drawn in the HUD's 480x270 UI pixels
## (see UiScale). Never takes input.

const TOP := 46.0
const HEADING_SIZE := 8
const TITLE_SIZE := 10
const MAX_TITLE := 300.0
const CREAM := Color("f5eee0")
const GOLD := Color("f1cf6a")
const DARK := Color("2a1b14")
## The stamp lands at this size and settles to whole pixels.
const LAND_SCALE := 1.3
const LAND_TIME := 0.10
const HOLD := 1.6
const FADE_OUT := 0.3
## After a cover lifts, a beat before the stamp lands.
const AFTER_COVER := 0.3

## Set by the HUD: its region title card, which the stamp waits out.
var arrival: ArrivalTitle
var _pending: PackedStringArray = []
var _title := ""
var _rule := 0.0: # 0..1 how far the gold rule has grown
	set(value):
		_rule = value
		queue_redraw()
var _covered := false
var _clear_for := 0.0
var _showing := false
var _tween: Tween
var _card: StyleBox


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	visible = false
	modulate.a = 0.0
	_card = MenuInput.card_style(8.0, 8.0, 3.0, 3.0)


## A quest done: its stamp shows as soon as the screen is clear.
func queue_stamp(title: String) -> void:
	if title == "":
		return
	_pending.append(title)
	_clear_for = 0.0


## True while a stamp is on screen or waiting for its turn.
func is_busy() -> bool:
	return _showing or not _pending.is_empty()


## Hides the stamp without ending it while a menu or conversation covers the HUD.
## A stamp showing holds where it is until the cover lifts.
func set_covered(covered: bool) -> void:
	if covered == _covered:
		return
	_covered = covered
	visible = _showing and not covered
	_clear_for = 0.0
	if _tween and _tween.is_valid():
		if covered:
			_tween.pause()
		else:
			_tween.play()


func _process(delta: float) -> void:
	if _showing:
		return
	if _pending.is_empty():
		return
	if _covered or (arrival and arrival.is_showing()):
		_clear_for = 0.0
		return
	_clear_for += delta
	if _clear_for >= AFTER_COVER:
		var title := _pending[0]
		_pending.remove_at(0)
		_stamp(title)


func _stamp(title: String) -> void:
	_title = title
	var font := get_theme_default_font()
	var heading_w := font.get_string_size("Quest complete", HORIZONTAL_ALIGNMENT_LEFT, -1, HEADING_SIZE).x
	var title_w := minf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x, MAX_TITLE)
	var w := ceilf(maxf(heading_w, title_w) + 20.0)
	var h := ceilf(font.get_height(HEADING_SIZE) + font.get_height(TITLE_SIZE) + 10.0)
	size = Vector2(w, h)
	position = Vector2(floorf((UiScale.SCREEN.x - w) / 2.0), TOP)
	pivot_offset = (size / 2.0).floor()
	_rule = 0.0
	_showing = true
	visible = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if Settings.low():
		# Low: no landing or motes, it fades in
		scale = Vector2.ONE
		modulate.a = 0.0
		_rule = 1.0
		_tween.tween_property(self, "modulate:a", 1.0, 0.2)
	else:
		scale = Vector2.ONE * LAND_SCALE
		modulate.a = 1.0
		_tween.tween_property(self, "scale", Vector2.ONE, LAND_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tween.tween_callback(_motes)
		_tween.tween_property(self, "_rule", 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# quests done together don't keep you waiting on each one
	_tween.tween_interval(HOLD if _pending.is_empty() else HOLD * 0.5)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_OUT)
	_tween.tween_callback(_finish)
	queue_redraw()


## Warm motes off the card's top corners as it lands.
func _motes() -> void:
	if _covered:
		return
	var at := global_position
	Sparkle.burst(self, at + Vector2(2, 2), Sparkle.GLOW)
	Sparkle.burst(self, at + Vector2(size.x - 2.0, 2), Sparkle.GLOW)


func _finish() -> void:
	_showing = false
	visible = false
	scale = Vector2.ONE


func _draw() -> void:
	if not _showing:
		return
	var font := get_theme_default_font()
	_card.draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
	var y := 4.0
	_centered(font, "Quest complete", y, HEADING_SIZE, GOLD)
	y += font.get_height(HEADING_SIZE)
	var w := _centered(font, _title, y, TITLE_SIZE, CREAM)
	var rule_y := floorf(y + font.get_height(TITLE_SIZE))
	var half := floorf(minf(w, MAX_TITLE) / 2.0 * _rule)
	if half >= 1.0:
		var cx := floorf(size.x / 2.0)
		draw_rect(Rect2(cx - half, rule_y, half * 2.0, 1.0), GOLD)


func _centered(font: Font, text: String, y: float, fsize: int, color: Color) -> float:
	var w := minf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x, MAX_TITLE)
	var x := floorf((size.x - w) / 2.0)
	var base := floorf(y + font.get_ascent(fsize))
	draw_string_outline(font, Vector2(x, base), text, HORIZONTAL_ALIGNMENT_LEFT, MAX_TITLE, fsize, 2, DARK)
	draw_string(font, Vector2(x, base), text, HORIZONTAL_ALIGNMENT_LEFT, MAX_TITLE, fsize, color)
	return w
