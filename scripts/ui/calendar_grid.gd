class_name CalendarGrid
extends Control
## One season of the calendar as a month grid (4 weeks of 7 days), drawn for
## the Journal's Calendar chapter: each day's number, a mark for a one-day
## event, thin bars along the bottom for the spans running that day, a faint
## tint for a run of sky shows, the moon full and new, today ringed, and the
## days gone by this season dimmed.

const COLUMNS := 7
const CELL := Vector2(55, 18)
const GAP := 1.0
const HEADER := 11.0
const FONT_SIZE := 8
const CELL_BACK := Color(0.165, 0.106, 0.078, 0.55)
const CELL_PAST := Color(0.165, 0.106, 0.078, 0.25)
const NUMBER := Color(0.961, 0.933, 0.878, 0.9)
const NUMBER_PAST := Color(0.961, 0.933, 0.878, 0.35)
const TODAY := Color(1, 0.831, 0.541)
const MOON := Color(0.93, 0.93, 0.86)
const BAR_HEIGHT := 2.0
const MAX_BARS := 3

## One dictionary per day (index 0 is day 1): {marks: [Color], bars: [Color],
## tint: Color (alpha 0 for none)}.
var days: Array = []
## Today's day in this season (1-28), or 0 when today isn't in it.
var today := 0
## Days before this one are past (this year).
var past_before := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rows := ceili(GameClock.DAYS_PER_SEASON / float(COLUMNS))
	custom_minimum_size = Vector2(COLUMNS * (CELL.x + GAP), _header() + rows * (_cell().y + GAP))


## The weekday line and each day's cell are taller for bigger letters (the
## number sits over the bars).
static func _header() -> float:
	return UiText.px(HEADER)


static func _cell() -> Vector2:
	return Vector2(CELL.x, CELL.y + UiText.px(9.0) - 9.0)


func _draw() -> void:
	var font := get_theme_default_font()
	var cell := _cell()
	for column in COLUMNS:
		var x := column * (cell.x + GAP)
		draw_string(font, Vector2(x + 2, _header() - 3), GameClock.WEEKDAY_NAMES[column], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, NUMBER_PAST)
	for i in GameClock.DAYS_PER_SEASON:
		var day := i + 1
		var at := Vector2((i % COLUMNS) * (cell.x + GAP), _header() + floori(i / float(COLUMNS)) * (cell.y + GAP))
		var rect := Rect2(at, cell)
		var past := day < past_before
		draw_rect(rect, CELL_PAST if past else CELL_BACK)
		var info: Dictionary = days[i] if i < days.size() else {}
		var tint: Color = info.get("tint", Color(0, 0, 0, 0))
		if tint.a > 0.0:
			draw_rect(rect, Color(tint, tint.a * (0.5 if past else 1.0)))
		draw_string(font, at + Vector2(3, UiText.px(9.0)), str(day), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, NUMBER_PAST if past else NUMBER)
		# one-day events: a small diamond each, from the right
		var marks: Array = info.get("marks", [])
		for m in marks.size():
			var c: Color = marks[m]
			var centre := at + Vector2(cell.x - 6 - m * 8, 6)
			_diamond(centre, 3.5, Color(c, 0.45 if past else 1.0))
		# the moon, full and new
		if day == GameClock.FULL_MOON_DAY:
			draw_circle(at + Vector2(UiText.px(16.0), 6), 2.5, Color(MOON, 0.4 if past else 0.95))
		elif day == GameClock.DAYS_PER_SEASON:
			draw_arc(at + Vector2(UiText.px(16.0), 6), 2.2, 0, TAU, 12, Color(MOON, 0.3 if past else 0.7), 1.0)
		# spans: bars along the bottom
		var bars: Array = info.get("bars", [])
		for b in mini(bars.size(), MAX_BARS):
			var c: Color = bars[b]
			draw_rect(Rect2(at + Vector2(1, cell.y - (b + 1) * (BAR_HEIGHT + 1)), Vector2(cell.x - 2, BAR_HEIGHT)), Color(c, 0.4 if past else 0.95))
		if day == today:
			draw_rect(rect.grow(-0.5), TODAY, false, 1.0)


func _diamond(centre: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([centre + Vector2(0, -r), centre + Vector2(r, 0), centre + Vector2(0, r), centre + Vector2(-r, 0)]), color)
