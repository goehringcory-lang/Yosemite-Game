class_name CablesMinigame
extends CanvasLayer
## Up the cables on the back of Half Dome: two steel cables strung on posts
## up 400 feet of granite at about 45 degrees, with a wooden board across
## the rock at each pair of posts. You haul yourself up from board to board.
##
## Each pull is a stop on a timing meter, like a cast or a crux: stop the
## marker in the green and you reach the next board. A perfect stop (the
## green's bright middle) is a clean pull, and you get your breath back on
## the board; a good one costs a little grip; a miss skates your boots on
## the polished rock and costs a lot, and you don't move. Run out of grip and
## you back down to the foot. Reach the last board and you're on top.
##
## How busy the cables are depends on the hour (crowd_for): at dawn you have
## them to yourself and the green is wide; on a summer afternoon there's a
## line of hikers on them, you pull when they move, and the green is narrow
## and quick.
##
## The rules are in [method step] and [method press], so tests can play it
## without the keyboard. HalfDomeCables opens one and waits for finished.

signal finished(made_it: bool)

## Pulls from the foot of the cables to the top.
const BOARDS := 10
const PERFECT_SHARE := 0.4
## The crowd on the cables: the green's width, the marker's speed (bar
## lengths a second), and the line shown on the card.
const CROWDS := {
	"dawn": {"window": 0.32, "speed": 0.9, "note": "First light, and the cables to yourself"},
	"quiet": {"window": 0.25, "speed": 1.05, "note": "A quiet hour on the cables"},
	"crowded": {"window": 0.17, "speed": 1.35, "note": "A line of hikers on the cables: pull when they move"},
}
## Grip, from 1 (fresh) to 0 (spent): what each kind of stop does to it.
const GRIP := {"perfect": 0.04, "good": -0.07, "miss": -0.3}
## Sweeps across the bar before you have to move, which counts as a miss.
const MAX_PASSES := 6
const GRACE := 0.35
## How the card sits on screen, in UI pixels.
const CARD := Rect2(110, 46, 260, 150)
const ROCK := Color("b8a890")
const ROCK_DARK := Color("6e6458")
const CABLE := Color("c8ccd4")
const BOARD_WOOD := Color("8a6a44")

## "dawn", "quiet" or "crowded".
var crowd := "quiet"
## Boards climbed so far, and grip left.
var board := 0
var grip := 1.0
## How it ended: "summit", "backed_down" or "gave_up" ("" until it does).
var outcome := ""
var meter_pos := 0.0
var meter_dir := 1.0
var meter_center := 0.5
var meter_passes := 0
var last_stop := ""

var _grace := 0.0
var _flash := ""
var _flash_age := 9.0
var _rng := RandomNumberGenerator.new()
var _canvas: Control
var _slope: Texture2D
var _hiker: Texture2D
var _you: Texture2D


## How busy the cables are at [param hour] in [param season] (GameClock):
## nobody at dawn, a line on late-spring and summer middays, quiet otherwise.
static func crowd_for(hour: float, season: int) -> String:
	if hour < 8.0:
		return "dawn"
	if season in [GameClock.Season.SPRING, GameClock.Season.SUMMER] and hour >= 10.0 and hour < 15.0:
		return "crowded"
	return "quiet"


func _ready() -> void:
	layer = 18
	UiScale.layer(self)
	_canvas = Control.new()
	UiScale.fit(_canvas)
	UiText.keep_plain(_canvas)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_canvas)


## Starts at the foot with [param how_busy] (a key of CROWDS). [param seed]
## fixes where the green falls.
func start(how_busy: String, seed := -1) -> void:
	crowd = how_busy if CROWDS.has(how_busy) else "quiet"
	if seed >= 0:
		_rng.seed = seed
	else:
		_rng.randomize()
	board = 0
	grip = 1.0
	outcome = ""
	_begin_pull()


func window() -> float:
	return minf(0.9, float(CROWDS[crowd].window) * Settings.room())


## What a stop at [param pos] is: "perfect", "good" or "miss".
func judge(pos: float) -> String:
	var off := absf(pos - meter_center)
	var half := window() / 2.0
	if off <= half * PERFECT_SHARE:
		return "perfect"
	return "good" if off <= half else "miss"


## Stops the meter where the marker is now (a pull). Does nothing once it's
## over, or while the meter is still opening.
func press() -> void:
	if outcome != "" or _grace > 0.0:
		return
	_stop(judge(meter_pos))


## Moves the meter on by [param delta] seconds.
func step(delta: float) -> void:
	_flash_age += delta
	if outcome == "":
		if _grace > 0.0:
			_grace -= delta
		else:
			meter_pos += meter_dir * float(CROWDS[crowd].speed) * Settings.pace() * delta
			if meter_pos >= 1.0 or meter_pos <= 0.0:
				meter_pos = clampf(meter_pos, 0.0, 1.0)
				meter_dir = -meter_dir
				meter_passes += 1
				if meter_passes >= MAX_PASSES:
					_stop("miss")
	if _canvas:
		_canvas.queue_redraw()


func give_up() -> void:
	if outcome == "":
		_end("gave_up")


func _begin_pull() -> void:
	_grace = GRACE
	meter_pos = 0.0
	meter_dir = 1.0
	meter_passes = 0
	var half := window() / 2.0
	meter_center = _rng.randf_range(0.2 + half, 0.8 - half) if half < 0.3 else 0.5


func _stop(result: String) -> void:
	last_stop = result
	grip = clampf(grip + float(GRIP[result]), 0.0, 1.0)
	_flash = {"perfect": "Clean pull!", "good": "Up a board", "miss": "Slipped!"}[result]
	_flash_age = 0.0
	Sound.play("item_get" if result == "perfect" else ("climb_move" if result == "good" else "ui_back"), -4.0, 0.08)
	if result != "miss":
		board += 1
		Lessons.did("cables", "pull")
	if result == "perfect":
		Lessons.did("cables", "perfect")
	if board >= BOARDS:
		_end("summit")
	elif grip <= 0.0:
		_end("backed_down")
	else:
		_begin_pull()


func _end(how: String) -> void:
	outcome = how
	if _canvas:
		_canvas.queue_redraw()
	finished.emit(how == "summit")


func _process(delta: float) -> void:
	if outcome == "":
		step(delta)


func _input(event: InputEvent) -> void:
	if outcome != "":
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		give_up()
	elif event.is_action("interact") or event.is_action("use_tool"):
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("interact") or event.is_action_pressed("use_tool"):
			press()


func _use_button() -> String:
	var hud := get_tree().get_first_node_in_group("hud") if is_inside_tree() else null
	return hud.interact_button() if hud and hud.has_method("interact_button") else "E"


## The card: the slope of the Dome on the left with its posts, boards and
## you on them, and on the right the grip left and the meter.
func _draw() -> void:
	var ci := _canvas
	MiniArt.panel(ci, CARD)
	ClimbUI.ink(ci, Vector2(CARD.position.x + CARD.size.x / 2, CARD.position.y + 16), "THE CABLES", UiInk.HEADING, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	ClimbUI.ink(ci, Vector2(CARD.position.x + CARD.size.x / 2, CARD.position.y + 30), CROWDS[crowd].note, UiInk.DIM, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_slope(Rect2(CARD.position.x + 12, CARD.position.y + 38, 92, 100))
	var right := CARD.position.x + 116
	var width := CARD.end.x - right - 12
	ClimbUI.ink(ci, Vector2(right, CARD.position.y + 50), "Board %d of %d" % [board, BOARDS], UiInk.TEXT, 9)
	ClimbUI.ink(ci, Vector2(right, CARD.position.y + 66), "Grip", UiInk.DIM, 8)
	MiniArt.bar(ci, Rect2(right + 26, CARD.position.y + 60, width - 26, 7), grip, ClimbUI.GOOD if grip > 0.35 else ClimbUI.WARN)
	var bar := Rect2(right, CARD.position.y + 84, width, 12)
	MiniArt.timing(ci, bar, meter_center, window(), PERFECT_SHARE, meter_pos)
	ClimbUI.ink(ci, Vector2(bar.position.x + bar.size.x / 2, bar.end.y + 14), "%s: pull in the green" % _use_button(), UiInk.DIM, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	ClimbUI.ink(ci, Vector2(bar.position.x + bar.size.x / 2, bar.end.y + 28), "Esc: climb back down", UiInk.DIM, 8, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	if _flash_age < 1.1 and _flash != "":
		var col: Color = {"Clean pull!": ClimbUI.GOLD, "Up a board": ClimbUI.CREAM}.get(_flash, ClimbUI.WARN)
		ClimbUI.outlined(ci, Vector2(CARD.position.x + CARD.size.x / 2, CARD.end.y + 18 - _flash_age * 12.0), _flash, col, 14, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


## The back of the Dome rising left to right in [param r], the two cables
## on their posts, a board at each pair, the hikers ahead if it's busy, and
## you on the board you've reached.
func _draw_slope(r: Rect2) -> void:
	var ci := _canvas
	var foot := Vector2(8, r.size.y - 8)
	var top := Vector2(r.size.x - 6, 10)
	if _slope == null:
		_slope = MiniArt.texture(_paint_slope(Vector2i(r.size * 2.0), foot * 2.0, top * 2.0))
		_hiker = MiniArt.texture(_paint_hiker(Color("3a4466"), Color("6a7a4a")))
		_you = MiniArt.texture(_paint_hiker(PlayerLook.tint("top", "b3362b"), Color("e8b040")))
	MiniArt.box(ci, r, Color("7aa8c8"))
	ci.draw_texture(_slope, r.position)
	var at := func(i: float) -> Vector2: return r.position + foot.lerp(top, i / BOARDS)
	if crowd == "crowded":
		for i in [board + 1.5, board + 3.0, board + 4.5]:
			if i < BOARDS:
				ci.draw_texture(_hiker, MiniArt.snap(Rect2(at.call(i) - Vector2(3, 10), Vector2.ZERO)).position)
	ci.draw_texture(_you, MiniArt.snap(Rect2(at.call(float(board)) - Vector2(3, 10), Vector2.ZERO)).position)


## Sky, the polished granite shoulder of the Dome, the posts, boards and
## cables, at full size.
func _paint_slope(size: Vector2i, foot: Vector2, top: Vector2) -> Image:
	var P := preload("res://scripts/climb/art/climb_paint.gd")
	var im := P.make(size.x, size.y)
	for y in size.y:
		for x in size.x:
			var q: float = y / float(size.y) * 6.0 + (P.BAYER[y % 4][x % 4] / 16.0 - 0.5) * 0.9
			im.set_pixel(x, y, Color("4a78a8").lerp(Color("c8dce8"), clampf(floorf(q) / 5.0, 0.0, 1.0)))
	var slope := (top.y - foot.y) / (top.x - foot.x)
	for x in size.x:
		# the line of the rock under the cables, rounding off at the top
		var edge := foot.y + (x - foot.x) * slope + 3.0 + pow(maxf(x - top.x + 16.0, 0.0), 2.0) * 0.012
		for y in range(maxi(int(edge), 0), size.y):
			var depth := y - edge
			var n := P.smooth_noise((x + y * 0.7) * 0.05, (y - x * slope) * 0.2, 17) + (P.noise(x, y, 3) - 0.5) * 0.35
			var col := ROCK
			if n < 0.36:
				col = ROCK.darkened(0.14)
			elif n > 0.66:
				col = ROCK.lightened(0.14)
			if depth < 3.0:
				col = Color("e8dcc4")
			elif depth > 60.0 + P.noise(x / 3, 0, 5) * 8.0:
				col = col.darkened(0.18)
			im.set_pixel(x, y, col)
		P.px(im, x, int(edge) - 1, ROCK_DARK)
	# water streaks down the face
	for i in 9:
		var x := 20 + i * (size.x - 30) / 9
		var y0 := int(foot.y + (x - foot.x) * slope) + 14
		for y in range(maxi(y0, 0), size.y):
			if P.noise(x, y / 3, 11) > 0.3:
				P.px(im, x + int(sin(y * 0.11) * 2.0), y, ROCK_DARK.lightened(0.1))
	for i in BOARDS + 1:
		var p := foot.lerp(top, i / float(BOARDS)).round()
		var px := int(p.x)
		var py := int(p.y)
		P.rect(im, px - 2, py - 15, 4, 16, Color("2a1b14"))
		P.rect(im, px - 1, py - 14, 2, 14, Color("b4aaa2"))
		P.rect(im, px - 7, py - 1, 15, 4, Color("2a1b14"))
		P.rect(im, px - 6, py, 13, 2, BOARD_WOOD)
		P.rect(im, px - 6, py, 13, 1, BOARD_WOOD.lightened(0.3))
	for off: Array in [[Vector2(-2, -14), CABLE], [Vector2(2, -11), CABLE.darkened(0.25)]]:
		var from: Vector2 = foot + off[0]
		for i in BOARDS:
			var a := from + (top - foot) * (i / float(BOARDS))
			var b := from + (top - foot) * ((i + 1) / float(BOARDS))
			var mid := a.lerp(b, 0.5) + Vector2(0, 2)
			P.line(im, a, mid, off[1])
			P.line(im, mid, b, off[1])
			P.line(im, a + Vector2(0, 1), mid + Vector2(0, 1), Color("4a4a58"))
			P.line(im, mid + Vector2(0, 1), b + Vector2(0, 1), Color("4a4a58"))
	return im


## A hiker leaning into the pull, 12 x 22: hat, pack and a [param shirt].
func _paint_hiker(shirt: Color, pack: Color) -> Image:
	var P := preload("res://scripts/climb/art/climb_paint.gd")
	var im := P.make(12, 22)
	var skin := PlayerLook.tint("skin", "f0c088")
	P.rect(im, 3, 14, 3, 7, Color("4a4038"))
	P.rect(im, 7, 13, 3, 7, Color("3a3028"))
	P.rect(im, 3, 20, 4, 2, Color("2a1b14"))
	P.rect(im, 7, 19, 4, 2, Color("2a1b14"))
	P.rect(im, 3, 8, 6, 7, shirt)
	P.rect(im, 3, 8, 2, 7, shirt.lightened(0.2))
	P.rect(im, 1, 8, 3, 6, pack)
	P.rect(im, 4, 3, 5, 5, skin)
	P.px(im, 7, 5, Color("2a1b14"))
	P.rect(im, 3, 2, 7, 2, Color("8a5a2a"))
	P.rect(im, 4, 1, 4, 2, Color("8a5a2a"))
	P.rect(im, 8, 9, 3, 2, shirt)
	P.rect(im, 10, 8, 2, 2, skin)
	P.outline(im, Color("2a1b14"))
	return im
