class_name UiText
extends RefCounted
## Helpers for screens that have to hold up at every Text size (Settings >
## Text size: Normal, Large, Largest). The letters themselves grow on their
## own (Settings.sized_font draws every font size bigger), so a Label only
## needs room. What a screen sized in pixels has to do itself:
##
##   label.custom_minimum_size.x = UiText.px(96)     # a column of words
##   var rows := UiText.rows(13)                     # lines that fit a height
##   UiText.fit(panel)                               # last resort: never off screen
##
## and, if it is on screen while the setting changes (the HUD, the pause
## menu), join the "text_size" group and lay itself out again in
## text_size_changed().

## The group told when the Text size changes (see [method relayout]).
const GROUP := "text_size"


## How much bigger than designed the letters are: 1, 1.15 or 1.3.
static func scale() -> float:
	return Settings.text_scale()


## A length that was chosen to hold words at the Normal size (a column's
## width, a row's height), at the size chosen now, in whole pixels.
static func px(length: float) -> float:
	return roundf(length * scale())


## Like [method px], but never past [param most] (a card that may take only
## so much of the screen).
static func px_up_to(length: float, most: float) -> float:
	return minf(px(length), most)


## How many of [param count] lines, rows or list entries still fit the room
## they were given at the Normal size (at least [param least]).
static func rows(count: int, least := 1) -> int:
	return maxi(least, floori(count / scale() + 0.001))


## Letters that fit where [param count] did at the Normal size.
static func chars(count: int) -> int:
	return maxi(1, floori(count / scale()))


## True at Large and Largest.
static func big() -> bool:
	return scale() > 1.001


## For words in a box that can't grow (a card beside a list, a fixed plate):
## they are drawn at the chosen Text size if that fits [param height] at
## [param width], else a step smaller, but never smaller than the Normal
## size draws them. [param designed] is the label's font size at Normal.
static func fit_label(label: Label, width: float, height: float, designed := 10) -> void:
	var font := label.get_theme_font("font")
	var least := maxi(1, roundi(designed / scale()))
	var size := designed
	while size > least:
		var spacing := label.get_theme_constant("line_spacing")
		var lines := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, width, size, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
		var count := maxf(1.0, roundf(lines.y / font.get_height(size)))
		if lines.y + spacing * (count - 1.0) <= height:
			break
		size -= 1
	if size == designed and not big():
		label.remove_theme_font_size_override("font_size")
	else:
		label.add_theme_font_size_override("font_size", size)


## A line of prompts along the foot of the screen (or of [param within], a
## box in the label's parent's space): it keeps to one line where that
## fits and wraps up onto more lines where it doesn't, so its last line
## stays where the one line was. Call it after the label has its text.
## Returns how tall the words came out.
static func foot(label: Label, within := Rect2(Vector2.ZERO, UiScale.SCREEN), gap := 1.0) -> float:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2.ZERO
	label.size = Vector2(within.size.x, 0.0)
	var tall := label.get_minimum_size().y
	label.size = Vector2(within.size.x, tall)
	label.position = Vector2(within.position.x, within.end.y - gap - tall)
	return tall


## For an activity's own screen (skiing, the slackline, the crew games):
## its plates and gauges are painted to the pixel around their words, so
## everything under [param canvas] keeps the Normal letter size. Lesson
## cards and the HUD over it still follow the Text size.
static func keep_plain(canvas: Control) -> void:
	var theme := Theme.new()
	theme.default_font = Settings.plain_font()
	canvas.theme = theme


## The last resort for a box whose words made it bigger than the menu screen
## (UiScale.SCREEN) at this Text size: it shrinks, about its middle, just
## enough to fit with [param margin] to spare, and is moved back on screen.
## A box that fits is left at full size. Call it after the box has its size.
static func fit(control: Control, margin := 4.0) -> void:
	var room := UiScale.SCREEN - Vector2(margin, margin) * 2.0
	var need := control.size
	var shrink := 1.0
	if need.x > 0.0 and need.y > 0.0:
		shrink = minf(1.0, minf(room.x / need.x, room.y / need.y))
	control.pivot_offset = control.size / 2.0
	control.scale = Vector2(shrink, shrink)
	if shrink < 1.0:
		control.position = ((UiScale.SCREEN - control.size) / 2.0).round()


## Tells every screen in the "text_size" group to lay itself out again
## (their text_size_changed()). The pause menu calls it when the setting
## changes.
static func relayout(tree: SceneTree) -> void:
	if tree:
		tree.call_group(GROUP, "text_size_changed")
