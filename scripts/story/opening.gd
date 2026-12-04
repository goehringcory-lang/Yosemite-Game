class_name Opening
extends CanvasLayer
## The opening: arriving in Yosemite Valley the evening before day one.
## World plays it once, on a new game (never on a loaded save), after the
## character screen.
##
##   1. Black, and a few words: spring, the first year, the Wawona Road.
##   2. Tunnel View at the end of the day (a StoryVista panorama): El
##      Capitan, Bridalveil Fall, Half Dome holding the last sun. The
##      Guardian's theme comes in on the music box, only its first half
##      (Sound.ARRIVAL_MUSIC): it isn't finished until the looking-glass.
##      The game's name fades in over the view.
##   3. Lamon's homestead at dusk, letterboxed: you walk in from the road,
##      past somebody's empty camp under the apple trees, to the cabin door.
##   4. Inside, too dark to read the paper tacked to the wall. You roll out
##      your bedroll on the floor.
##   5. "Day 1", and morning: you wake in the cabin, the light comes through
##      the boards, and Lamon's note opens by itself. The guided first day
##      (FirstDay) takes it from there.
##
## Esc (B) skips straight to step 5, leaving everything as watching it would.
## Confirm hurries the words. It plays only on a New Game from the title
## screen (or when [member force] is set), never in the tests.

signal finished

const SCREEN := Vector2(480, 270)
const BAR := 30.0
const INK := Color("2a1b14")
const GOLD := Color("e8c068")
const PAPER := Color("efe4c8")
const DIM := Color(0.937, 0.894, 0.784, 0.5)

## The words on black, before anything is seen.
const ON_BLACK := [
	"Spring, the first year.",
	"You came in by the Wawona Road late in the day, with a pack, a bedroll, and a pair of approach shoes.",
]
## Tunnel View at the end of the day: the sun is behind you, so the whole
## valley is lit. Spring, so Bridalveil is loud with snowmelt.
const TUNNEL_VIEW := {
	"title": "Tunnel View", "hour": 18.4, "sun_behind": true, "ground": "valley_forest", "season": 0, "vantage": "tunnel_view",
	"view": [{"k": "half_dome", "x": 262, "s": 0.85, "l": 0}, {"k": "el_capitan", "x": 95, "s": 1.3, "l": 2},
		{"k": "cathedral_rocks", "x": 430, "s": 1.15, "l": 2}],
	# Bridalveil pours off the hanging valley beside Cathedral Rocks
	"bright_falls": true, "falls": [{"k": "cathedral_rocks", "at": 0.3, "drop": 0.7}],
	"rise_from": 0.3, "rise_to": 0.62, "rise": 22.0,
	"painted": {"view": "vista_tunnel_view", "center": "half_dome", "rise": [-3.0, 3.0], "pan": 4.0},
	"big_title": "Valley Days", "big_title_at": 13.0, "quiet": true, "no_keys": true,
	"lines": [
		"The road comes out of the rock, and there it all is.",
		"El Capitan on the left. Bridalveil Fall on the right, loud with snowmelt. Half Dome at the far end, holding the last of the sun.",
	],
}
## The walk in, at dusk.
const DUSK_MINUTES := 19 * 60
const ROAD_SPAWN := "gate"
## Where the walk goes, from the road to the cabin door (homestead map).
const WALK := [Vector2(250, 440), Vector2(420, 452), Vector2(600, 400), Vector2(752, 336), Vector2(752, 318)]
const WALK_WORDS := [
	"There was an empty cabin past the old orchard, they said. Nobody would mind.",
	"Under the apple trees beside it, somebody's camp, swept and tidy. Nobody home.",
]
const DOOR_SPAWN := "door"
const INSIDE_WORDS := [
	"There's a paper tacked to the wall. It's too dark to read. It'll keep till morning.",
	"You roll out your bedroll on the floor, and lie listening to the creek.",
]
## Seconds the "Day 1" card holds.
const DAY_CARD := 3.5

## Plays even when headless (a test or the shot tool).
static var force := false
## Never plays (shot tools that start a new game for something else).
static var off := false
## Set by the title screen when New Game goes into the World; the World
## clears it when it starts the opening.
static var from_title := false

var _world: Node
var _player: Player
var _veil: ColorRect
var _bars: Control
var _bar_amount := 0.0
var _words: Label
var _caption: Label
var _hint: ButtonHints
var _vista: StoryVista
var _skipped := false
var _done := false
var _hurry := false
var _hud_was := true
var _hidden: Array[Node] = []


## Whether a new game should open with it: only one started from the title
## screen's New Game (TitleScreen sets [member from_title]), so the tests and
## the shot tools, which make a World of their own, start as before; or when
## forced. A loaded save never gets here (World plays it on the new-game
## path only).
static func should_play() -> bool:
	return not off and (force or from_title)


func _ready() -> void:
	name = "Opening"
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("opening")
	UiScale.layer(self)
	_world = get_tree().get_first_node_in_group("world")
	_player = _world.player if _world else null
	_bars = Control.new()
	_bars.name = "Bars"
	UiScale.fit(_bars)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_bars)
	add_child(_bars)
	_caption = _label(Vector2(24, SCREEN.y - BAR + 4), Vector2(SCREEN.x - 48, BAR - 6), PAPER)
	_caption.name = "Caption"
	_veil = ColorRect.new()
	_veil.name = "Veil"
	UiScale.fit(_veil)
	_veil.color = Color.BLACK
	_veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_veil)
	_words = _label(Vector2(60, 110), Vector2(SCREEN.x - 120, 60), PAPER)
	_words.name = "Words"
	_hint = ButtonHints.new()
	_hint.add_theme_color_override("font_color", DIM)
	_hint.text = "[%s] Skip" % MenuInput.button(get_tree(), "Esc", "B")
	_hint.position = Vector2(SCREEN.x - 64, SCREEN.y - 14)
	_hint.modulate.a = 0.0
	add_child(_hint)
	_hint.create_tween().tween_property(_hint, "modulate:a", 1.0, 1.0).set_delay(1.5)
	_hold_world(true)
	play()


func _label(at: Vector2, size: Vector2, color: Color) -> Label:
	var label := Label.new()
	label.position = at
	label.size = size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 2)
	label.visible_characters = 0
	add_child(label)
	return label


func _draw_bars() -> void:
	var h := roundf(BAR * _bar_amount)
	if h <= 0.0:
		return
	_bars.draw_rect(Rect2(0, 0, SCREEN.x, h), Color.BLACK)
	_bars.draw_rect(Rect2(0, SCREEN.y - h, SCREEN.x, h), Color.BLACK)


## The player held, the clock stopped, the HUD away, the Valley quiet.
func _hold_world(hold: bool) -> void:
	if _player:
		_player.can_act = not hold
		_player.steer = Vector2.ZERO
	GameClock.paused = hold
	var hud: CanvasLayer = _world.get("hud") if _world else null
	if hud:
		if hold:
			_hud_was = hud.visible
		hud.visible = _hud_was if not hold else false
	Sound.set_ambience("" if hold else "world")


## The whole opening, step by step. Every wait comes back early once skipped.
func play() -> void:
	await _wait(0.8)
	for text: String in ON_BLACK:
		await _type(_words, text)
		await _wait(1.6)
		await _fade_label(_words)
	if _skipped:
		return
	await _tunnel_view()
	if _skipped:
		return
	await _walk_in()
	if _skipped:
		return
	await _inside()
	if _skipped:
		return
	await _morning()


func _tunnel_view() -> void:
	Sound.score(Sound.ARRIVAL_MUSIC, 0.6)
	Sound.set_ambience("title") # birds and a little wind at the overlook
	_vista = StoryVista.new()
	_vista.setup(TUNNEL_VIEW, {})
	add_child(_vista)
	_veil.color.a = 0.0 # the view fades in from its own black
	_vista.finished.connect(func() -> void: _veil.color.a = 1.0)
	# set the homestead up at dusk behind the view, while it plays
	_set_clock(DUSK_MINUTES)
	if _world:
		await _world.place_player(Park.HOME_REGION, ROAD_SPAWN)
	if is_instance_valid(_vista):
		await _vista.finished
	_vista = null


func _walk_in() -> void:
	Sound.set_ambience("world")
	_hide_people(true)
	_set_bars(1.0, 0.0)
	await _tween(_veil, "color:a", 0.0, 1.6)
	var words := WALK_WORDS.duplicate()
	_caption_line(words.pop_front())
	var point := 0
	for target: Vector2 in WALK:
		await _walk_to(target)
		point += 1
		if point == 2 and not words.is_empty():
			_caption_line(words.pop_front())
		if _skipped:
			return
	_player.facing = Vector2i.UP
	await _wait(0.6)
	if _skipped or _world == null:
		return
	await _world.go_to_region(Cabin.ROOM_REGION, DOOR_SPAWN)


func _inside() -> void:
	_caption_line(INSIDE_WORDS[0])
	await _wait(1.0)
	var bed: Marker2D = _world.region.get_spawn(CabinRoom.BED_SPOT) if _world else null
	if bed:
		await _walk_to(bed.global_position)
	await _wait(2.4)
	_caption_line(INSIDE_WORDS[1])
	if _player and not _skipped:
		_player.lie_down(true)
	await _wait(4.0)
	if _skipped:
		return
	await _tween(_veil, "color:a", 1.0, 1.4)
	_caption.visible_characters = 0
	_set_bars(0.0, 0.0)
	Sound.score("")
	_words.add_theme_font_size_override("font_size", 16)
	_words.add_theme_color_override("font_color", GOLD)
	await _type(_words, "Day 1")
	await _wait(DAY_CARD)
	await _fade_label(_words)


## Morning in the cabin: everything as if you'd watched it all.
func _morning() -> void:
	if _done:
		return
	_done = true
	if is_instance_valid(_vista):
		_vista.queue_free()
	_veil.color.a = 1.0
	# a door or trip still under way finishes first
	while _world and _world.is_busy():
		await get_tree().process_frame
	_set_clock(GameClock.DAY_START_HOUR * 60)
	if _world:
		await _world.place_player(Cabin.ROOM_REGION, CabinRoom.BED_SPOT)
	if _player:
		_player.steer = Vector2.ZERO
		_player.lie_down(false)
		_player.facing = Vector2i.DOWN
	Sound.score("")
	_hide_people(false)
	_hold_world(false)
	if _player:
		_player.can_act = false # until the light is up
	_set_bars(0.0, 0.0)
	_caption.visible_characters = 0
	_hint.visible = false
	await _tween(_veil, "color:a", 0.0, 1.6, true)
	if _player:
		_player.can_act = true
	# the lessons start from here: nothing walked in the opening counts
	var first_day: FirstDay = get_tree().get_first_node_in_group("first_day")
	if first_day:
		first_day.start_new_game()
	read_note(get_tree())
	finished.emit()
	queue_free()


## Lamon's note, opened by itself the first morning (it was too dark the
## night before). CabinPiece leaves it alone while the opening plays.
static func read_note(tree: SceneTree) -> void:
	if Camp.note_read:
		return
	Camp.note_read = true
	tree.call_group("hud", "show_info", Camp.LAMON_NOTE_TITLE, Camp.LAMON_NOTE_TEXT)


## Skips to the morning.
func skip() -> void:
	if _skipped or _done:
		return
	_skipped = true
	Sound.score("")
	_morning()


func is_playing() -> bool:
	return not _done


# ------------------------------------------------------------ pieces

## Sets the clock (stopped while the opening plays), and tells the HUD.
static func _set_clock(minutes: int) -> void:
	GameClock.minutes = minutes
	GameClock.time_changed.emit(GameClock.hour, GameClock.minute)


## Nobody about on the walk in (Clark comes by in the morning): the people
## in the homestead are hidden until then.
func _hide_people(hide: bool) -> void:
	if _world == null or _world.region == null:
		return
	if hide:
		for npc in _world.region.find_children("*", "NPC", true, false):
			if npc.visible:
				npc.visible = false
				_hidden.append(npc)
	else:
		for npc in _hidden:
			if is_instance_valid(npc):
				npc.visible = true
		_hidden.clear()

func _caption_line(text: String) -> void:
	_caption.text = text
	_caption.visible_characters = 0
	_type(_caption, text)


## Types [param text] into [param label] at the reading speed (Settings).
func _type(label: Label, text: String) -> void:
	label.text = text
	label.visible_characters = 0
	label.modulate.a = 1.0
	var cps := Settings.chars_per_second()
	if cps <= 0.0:
		label.visible_characters = -1
		return
	var shown := 0.0
	while shown < text.length() and not _skipped and label.text == text:
		if _hurry:
			_hurry = false
			break
		shown += get_process_delta_time() * cps
		label.visible_characters = int(shown)
		await get_tree().process_frame
	if label.text == text:
		label.visible_characters = -1


func _fade_label(label: Label) -> void:
	await _tween(label, "modulate:a", 0.0, 0.6)
	label.visible_characters = 0
	label.modulate.a = 1.0


## Waits [param seconds], or less once skipped (confirm cuts a wait short).
func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not _skipped:
		if _hurry:
			_hurry = false
			return
		left -= get_process_delta_time()
		await get_tree().process_frame


func _tween(node: Object, property: String, to: float, seconds: float, even_skipped := false) -> void:
	if _skipped and not even_skipped:
		node.set_indexed(property, to)
		return
	var tween := create_tween()
	tween.tween_property(node, property, to, seconds)
	await tween.finished


func _set_bars(to: float, seconds: float) -> void:
	if seconds <= 0.0:
		_bar_amount = to
		_bars.queue_redraw()
		return
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void:
		_bar_amount = v
		_bars.queue_redraw(), _bar_amount, to, seconds)


## Walks the player to [param target] (global): steered like a stick held
## that way, at a walk. Gives up and puts them there if something's in the
## way for too long.
func _walk_to(target: Vector2) -> void:
	if _player == null:
		return
	var stuck := 0.0
	var last := _player.global_position
	var limit := _player.global_position.distance_to(target) / Player.SPEED + 2.5
	while not _skipped:
		var to := target - _player.global_position
		if to.length() < 6.0:
			break
		_player.steer = to.normalized()
		await get_tree().physics_frame
		var step := get_physics_process_delta_time()
		limit -= step
		stuck = stuck + step if _player.global_position.distance_to(last) < 0.5 else 0.0
		last = _player.global_position
		if stuck > 0.6 or limit <= 0.0:
			_player.global_position = target
			break
	_player.steer = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if _done:
		return
	# the game waits under the opening: nothing else gets the keys
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		skip()
	elif MenuInput.confirm(event):
		_hurry = true
		if is_instance_valid(_vista):
			_vista.advance()
