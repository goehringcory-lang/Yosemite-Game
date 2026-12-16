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
const SCREEN := Vector2(480, 270)
const OUTLINE := Color("2a1b14")
const PLANK := Color("8a6038")
const PLANK_DK := Color("6a4a2c")
const PLANK_HI := Color("a8784a")
const WALL := Color("5a3e28")
const COUNTER_Y := 200.0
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
	ci.draw_rect(Rect2(Vector2.ZERO, SCREEN), WALL)
	for y in range(0, int(COUNTER_Y), 18):
		ci.draw_rect(Rect2(0, y, SCREEN.x, 1), WALL.darkened(0.25))
	# the window: grey dawn to gold
	var t := 1.0 - (line.time_left / _seconds if line and _seconds > 0.0 else 1.0)
	var win := Rect2(300, 24, 150, 84)
	ci.draw_rect(win.grow(3), OUTLINE)
	ci.draw_rect(win.grow(2), PLANK_HI)
	var sky_top := Color("4a5a78").lerp(Color("7aa0c8"), t)
	var sky_low := Color("8a8aa0").lerp(Color("f2c070"), t)
	for y in int(win.size.y):
		ci.draw_rect(Rect2(win.position.x, win.position.y + y, win.size.x, 1), sky_top.lerp(sky_low, y / win.size.y))
	# the Merced's canyon wall across the lake, and the lake
	var rock := Color("5a5a68").lerp(Color("a89080"), t)
	ci.draw_colored_polygon(PackedVector2Array([win.position + Vector2(0, 50), win.position + Vector2(40, 30),
		win.position + Vector2(70, 40), win.position + Vector2(110, 22), win.position + Vector2(150, 38),
		win.position + Vector2(150, 66), win.position + Vector2(0, 66)]), rock)
	ci.draw_rect(Rect2(win.position.x, win.position.y + 66, win.size.x, 18), Color("3a5a70").lerp(Color("6a90b0"), t))
	ci.draw_rect(Rect2(win.position.x + 74, win.position.y, 2, win.size.y), PLANK_HI)
	ci.draw_rect(Rect2(win.position.x, win.position.y + 42, win.size.x, 2), PLANK_HI)
	# the counter
	ci.draw_rect(Rect2(0, COUNTER_Y - 4, SCREEN.x, 4), OUTLINE)
	ci.draw_rect(Rect2(0, COUNTER_Y, SCREEN.x, SCREEN.y - COUNTER_Y), PLANK)
	for y in range(int(COUNTER_Y), int(SCREEN.y), 12):
		ci.draw_rect(Rect2(0, y, SCREEN.x, 1), PLANK_DK)
	ci.draw_rect(Rect2(0, COUNTER_Y, SCREEN.x, 1), PLANK_HI)


func _draw_bins(ci: CanvasItem) -> void:
	for i in SandwichLine.BINS.size():
		var bin: Array = SandwichLine.BINS[i]
		var x := BIN_X + i * BIN_W
		var r := Rect2(x, COUNTER_Y + 10, BIN_W - 8, 30)
		var selected := i == line.cursor
		ci.draw_rect(r.grow(1), OUTLINE)
		ci.draw_rect(r, Color("e8e2d0") if bin[0] != "bag" else Color("c8a878"))
		_food_in_bin(ci, bin[0], r)
		UI.ink(ci, Vector2(r.position.x + r.size.x / 2.0, r.end.y + 12), bin[1], UI.CREAM if selected else UI.INK_SOFT, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		if selected:
			var bob := roundf(sin(_time * 6.0) * 1.5)
			ci.draw_rect(r.grow(3), Color(UI.GOLD, 0.9), false, 1.0)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + r.size.x / 2.0 - 4, r.position.y - 9 + bob),
				Vector2(r.position.x + r.size.x / 2.0 + 4, r.position.y - 9 + bob), Vector2(r.position.x + r.size.x / 2.0, r.position.y - 4 + bob)]), UI.GOLD)


func _food_in_bin(ci: CanvasItem, id: String, r: Rect2) -> void:
	var c: Color = FOOD[id]
	var mid := r.get_center()
	match id:
		"wheat", "sourdough":
			for k in 3:
				ci.draw_rect(Rect2(mid.x - 14 + k * 9, mid.y - 6, 8, 12), OUTLINE)
				ci.draw_rect(Rect2(mid.x - 13 + k * 9, mid.y - 5, 6, 10), c)
				ci.draw_rect(Rect2(mid.x - 13 + k * 9, mid.y - 5, 6, 2), c.darkened(0.3))
		"pbj":
			ci.draw_rect(Rect2(mid.x - 10, mid.y - 8, 9, 14), OUTLINE)
			ci.draw_rect(Rect2(mid.x - 9, mid.y - 6, 7, 11), c)
			ci.draw_rect(Rect2(mid.x + 1, mid.y - 8, 9, 14), OUTLINE)
			ci.draw_rect(Rect2(mid.x + 2, mid.y - 6, 7, 11), Color("b07a3c"))
		"mustard":
			ci.draw_rect(Rect2(mid.x - 5, mid.y - 9, 10, 17), OUTLINE)
			ci.draw_rect(Rect2(mid.x - 4, mid.y - 6, 8, 13), c)
			ci.draw_rect(Rect2(mid.x - 2, mid.y - 9, 4, 3), Color("c83030"))
		"bag":
			ci.draw_rect(Rect2(mid.x - 9, mid.y - 9, 18, 18), OUTLINE)
			ci.draw_rect(Rect2(mid.x - 8, mid.y - 8, 16, 16), c)
			ci.draw_rect(Rect2(mid.x - 8, mid.y - 8, 16, 3), c.lightened(0.2))
			ci.draw_rect(Rect2(mid.x - 5, mid.y, 10, 1), OUTLINE)
		_:
			for k in 5:
				var p := Vector2(mid.x - 14 + (k % 3) * 11, mid.y - 6 + (k / 3) * 7)
				ci.draw_rect(Rect2(p, Vector2(9, 6)), OUTLINE)
				ci.draw_rect(Rect2(p + Vector2(1, 1), Vector2(7, 4)), c)


## The ticket being made, pinned on the rail with the next ones behind it.
func _draw_ticket(ci: CanvasItem) -> void:
	ci.draw_line(Vector2(14, 22), Vector2(270, 22), Color("2a2420"), 1.0)
	for k in range(mini(3, line.tickets.size() - line.current - 1), 0, -1):
		var back := Rect2(30 + k * 52, 24, 44, 30)
		ci.draw_rect(back.grow(1), OUTLINE)
		ci.draw_rect(back, Color("d4ccb8"))
	var t := line.ticket()
	if t.is_empty():
		return
	var r := Rect2(20, 24, 190, 62)
	ci.draw_rect(r.grow(1), OUTLINE)
	ci.draw_rect(r, Color("f2ede0"))
	ci.draw_rect(Rect2(r.position.x + r.size.x / 2.0 - 2, r.position.y - 4, 4, 6), Color("a8784a"))
	UI.ink(ci, r.position + Vector2(8, 14), "Tent %d  ·  %s" % [t.tent, t.guest], Color("2a1b14"), 9)
	UI.ink(ci, r.position + Vector2(8, 32), SandwichLine.describe(t), Color("47301f"), 10, r.size.x - 16.0)
	var steps := SandwichLine.recipe(t)
	for k in steps.size():
		var done := k < line.stack.size()
		var at := r.position + Vector2(8 + k * 22, 44)
		ci.draw_rect(Rect2(at, Vector2(16, 12)), OUTLINE)
		ci.draw_rect(Rect2(at + Vector2(1, 1), Vector2(14, 10)), FOOD[steps[k]] if done else Color("d4ccb8"))
	UI.ink(ci, Vector2(r.end.x - 8, r.end.y - 6), "%d of %d" % [line.current + 1, line.tickets.size()], Color("6a5a48"), 8, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)


## The sandwich on the board: the layers so far.
func _draw_bread(ci: CanvasItem) -> void:
	var base := Vector2(240, COUNTER_Y - 6)
	ci.draw_rect(Rect2(base.x - 34, base.y - 2, 68, 6), OUTLINE)
	ci.draw_rect(Rect2(base.x - 33, base.y - 1, 66, 4), PLANK_HI)
	var y := base.y - 2
	for id: String in line.stack:
		if id == "bag":
			continue
		var c: Color = FOOD[id]
		var h := 6.0 if id in ["wheat", "sourdough"] else 4.0
		ci.draw_rect(Rect2(base.x - 24, y - h - 1, 48, h + 1), OUTLINE)
		ci.draw_rect(Rect2(base.x - 23, y - h, 46, h), c)
		ci.draw_rect(Rect2(base.x - 23, y - h, 46, 1), c.lightened(0.2))
		y -= h


## The bags made, on the shelf, names in marker.
func _draw_bags(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(14, 120, 272, 3), OUTLINE)
	ci.draw_rect(Rect2(14, 120, 272, 2), PLANK_HI)
	for k in line.made:
		var x := 18 + k * 22
		ci.draw_rect(Rect2(x, 100, 18, 20), OUTLINE)
		ci.draw_rect(Rect2(x + 1, 101, 16, 19), Color("c8a878"))
		ci.draw_rect(Rect2(x + 1, 101, 16, 3), Color("e0c898"))
		ci.draw_rect(Rect2(x + 4, 110, 10, 1), Color("2a1b14"))


func _draw_hud(ci: CanvasItem) -> void:
	var card := Rect2(300, 116, 150, 54)
	UI.panel(ci, card)
	var bell := CrewTraditions._clock_text(_bell_minutes)
	UI.ink(ci, card.position + Vector2(8, 15), "Bell at %s" % bell, UI.INK_SOFT, 8)
	UI.ink(ci, card.position + Vector2(8, 31), "Lunches: %d of %d" % [line.made, line.tickets.size()], UI.CREAM, 10)
	UI.bar(ci, Rect2(card.position + Vector2(8, 40), Vector2(card.size.x - 16, 5)), line.time_left / _seconds, UI.GOLD, UI.WARN)
	if _shout.age < 1.4 and _shout.text != "":
		UI.outlined(ci, Vector2(240, 150 - _shout.age * 10.0), "Cass: " + _shout.text, UI.GOLD if _shout.good else UI.CREAM, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	if line.is_over():
		var c := Rect2(150, 60, 180, 70)
		UI.panel(ci, c)
		var all := line.made >= line.tickets.size()
		UI.ink(ci, Vector2(c.get_center().x, c.position.y + 22), "EVERY LUNCH BAGGED!" if all else "THE BELL!", UI.GOLD if all else UI.CREAM, 12, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.get_center().x, c.position.y + 40), "%d of %d on the table" % [line.made, line.tickets.size()], UI.CREAM, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		UI.ink(ci, Vector2(c.get_center().x, c.position.y + 58), "%s: done" % _use_button(), UI.INK_SOFT, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var hint := "[%s] Move   [%s] Add   [%s] Leave" % [UI.button(ci, "Left/Right", "Stick"), _use_button(), UI.button(ci, "Esc", "B")]
	var w := UI.keys_width(hint, 8)
	var at := Vector2(SCREEN.x / 2.0 - w / 2.0, SCREEN.y - 13).round()
	ci.draw_rect(Rect2(at - Vector2(5, 2), Vector2(w + 10, 13)), Color(OUTLINE, 0.7))
	ButtonHints.draw_hint(ci, UI.font(), 8, hint, at, UI.CREAM)


func _use_button() -> String:
	var hud := get_tree().get_first_node_in_group("hud") if is_inside_tree() else null
	return hud.interact_button() if hud and hud.has_method("interact_button") else "E"
