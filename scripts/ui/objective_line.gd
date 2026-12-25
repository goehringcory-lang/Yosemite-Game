class_name ObjectiveLine
extends PanelContainer
## Briefly show the followed quest under the clock on load and whenever
## its objective changes. If no quest is followed, use the main story.
##
## The first day's own card (FirstDay) sits in the same corner while it
## teaches, so this one waits until that card is gone. When the step
## changes the card flashes its gold rule once, so a new objective is seen.
## It hides under menus and conversations like the rest of the HUD and
## follows the Signposts setting (Settings.wayfinding).

## Seconds between looks at the quest log.
const REFRESH := 0.25
## Seconds of reading time while the corner is clear.
const HOLD := 7.0
## The objective wraps past this width (UI pixels).
const LINE_WIDTH := 168.0
const HEADING := UiInk.HEADING
const PRESS := UiInk.GREEN
const SIDE := UiInk.BLUE
const GOLD := Color("ee9a2c")
## Seconds the gold rule glows after the objective changes.
const FLASH := 1.2

var _title: Label
var _line: Label
var _wait := 0.0
var _text := ""
var _remaining := 0.0
var _flash := 0.0
var _hud: Node
var _world: Node
var _first_day: Node


func _ready() -> void:
	name = "ObjectiveLine"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiInk.on_paper(self)
	# signposts and the pointer card keep off it (Wayfinding, Tracker)
	add_to_group("hud_keep_clear")
	add_theme_stylebox_override("panel", MenuInput.float_card_style(7, 7, 4, 4))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	add_child(rows)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 8)
	_title.add_theme_color_override("font_color", HEADING)
	rows.add_child(_title)
	_line = Label.new()
	_line.add_theme_font_size_override("font_size", 10)
	rows.add_child(_line)
	modulate.a = 0.0
	QuestLog.changed.connect(_soon)
	MapFog.tracked_changed.connect(_soon)


func _soon() -> void:
	_wait = 0.0


func _process(delta: float) -> void:
	if not is_instance_valid(_hud):
		_hud = get_tree().get_first_node_in_group("hud")
	if not is_instance_valid(_world):
		_world = get_tree().get_first_node_in_group("world")
	_wait -= delta
	if _wait <= 0.0:
		_wait = REFRESH
		_refresh()
	var shown := _remaining > 0.0 and _may_show()
	if shown:
		_remaining = maxf(0.0, _remaining - delta)
	var goal := 1.0 if shown else 0.0
	if modulate.a != goal:
		modulate.a = move_toward(modulate.a, goal, delta * 5.0)
	if shown and _flash > 0.0:
		_flash = maxf(0.0, _flash - delta)
		queue_redraw()


## True while nothing else has the corner or the screen.
func _may_show() -> bool:
	if not Settings.wayfinding or _hud == null or _world == null or _hud.guidance_blocked():
		return false
	if not is_visible_in_tree() or _hud.fade.color.a > 0.05 or _world.get("player") == null:
		return false
	if Rafting.aboard:
		return false # the river and whoever's along have the screen
	if not is_instance_valid(_first_day):
		var found := _world.find_children("*", "FirstDay", false, false)
		_first_day = found[0] if not found.is_empty() else null
	# the first day's card teaches in this corner until it's done
	if _first_day and _first_day.get("_card") and (_first_day._card as CanvasItem).modulate.a > 0.0:
		return false
	return not _corner_taken()


## True while another card (a lesson's tip, say) is up where this one sits:
## one card at a time in the corner, and this one waits.
func _corner_taken() -> bool:
	var mine := Rect2(position, size)
	# (a lesson's card is on a layer of its own, over the activity screens)
	for card: Node in get_parent().get_children() + get_tree().get_nodes_in_group("hud_keep_clear"):
		if card == self or not (card is PanelContainer):
			continue
		var other := card as Control
		if other.visible and other.modulate.a > 0.05 and other.get_global_rect().intersects(mine):
			return true
	return false


## What the card says now: {title, line, color}, or {} for nothing.
static func content() -> Dictionary:
	var quest: QuestData = null
	if str(MapFog.tracked.get("kind", "")) == "quest":
		quest = QuestLog.get_quest(str(MapFog.tracked.get("id", "")))
		if quest and not QuestLog.active.has(quest.id):
			quest = null
	if quest == null:
		# the main story: its step, or who to see before its next quest
		var main := QuestLog.main_objective()
		if not main.is_empty() and str(main.objective) != "":
			return {"title": main.quest.title, "line": str(main.objective), "color": HEADING}
		var line := HUD.objective_text()
		return {} if line == "" else {"title": "Next", "line": line, "color": HEADING}
	var color := HEADING if quest.main_line else PRESS if quest.press_line else SIDE
	return {"title": quest.title, "line": QuestLog.objective_text(quest), "color": color}


func _refresh() -> void:
	var now := content()
	var text := "%s\n%s" % [now.get("title", ""), now.get("line", "")] if not now.is_empty() else ""
	if text == _text:
		if _remaining > 0.0:
			_place()
		return
	# Only a new objective gets fresh reading time, even if the log signals again.
	_remaining = HOLD if text != "" else 0.0
	_flash = FLASH if _text != "" and text != "" else 0.0
	_text = text
	if now.is_empty():
		return
	_title.text = str(now.title)
	_title.add_theme_color_override("font_color", now.color)
	_line.text = str(now.line)
	_line.autowrap_mode = TextServer.AUTOWRAP_OFF
	_line.custom_minimum_size.x = 0.0
	if _line.get_minimum_size().x > LINE_WIDTH:
		_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_line.custom_minimum_size.x = LINE_WIDTH
	size = Vector2.ZERO
	_place()


## Top right, under the clock, as the first day's card was.
func _place() -> void:
	# A wrapped line can be measured once at a too-narrow width (one word a
	# row) and leave the card hundreds of pixels tall; settle it back to the
	# size its text needs now.
	if not size.is_equal_approx(get_combined_minimum_size()):
		size = Vector2.ZERO
	var width := get_combined_minimum_size().x
	var below := 40.0
	if _hud and _hud.get("clock_panel"):
		below = (_hud.clock_panel as Control).get_rect().end.y + 3.0
	position = Vector2(UiScale.SCREEN.x - 4.0 - width, below).round()


func _draw() -> void:
	if _flash <= 0.0:
		return
	var a := clampf(_flash / FLASH, 0.0, 1.0)
	draw_rect(Rect2(Vector2(3, 1), Vector2(size.x - 6, 1)), Color(GOLD, a))
	draw_rect(Rect2(Vector2(3, size.y - 2), Vector2(size.x - 6, 1)), Color(GOLD, a * 0.6))
