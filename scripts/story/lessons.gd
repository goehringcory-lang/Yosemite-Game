extends Node
## First-try lessons (autoload "Lessons"): the first time you try an activity
## (a cast, a ski run, a slackline, the Half Dome cables, a trade), a small
## card names the one thing to do next, with its button ("[E] Back cast: stop
## in the green"). Do it and the line turns green with a soft chime, and the
## next step slides in; after the last one the card says "Got it!" and that
## lesson never comes back. Nothing waits on the card: the game goes on
## under it, so ignoring it is fine too, and holding [Tab] (the left stick
## click on a pad) puts the whole lesson away for good.
##
## Each activity calls [method begin] when it opens, [method did] as the
## player does each step, and [method stop] when it closes. Steps can be done
## in any order; the card always shows the first one not done yet. A step
## the activity never reports (the player found another way) moves on by
## itself after STEP_TIMEOUT seconds on the card, and a lesson left unfinished
## MAX_TRIES times counts as learned, so it can't nag.
##
## With Tips off (Settings) the card never shows, but steps done still count,
## so turning Tips back on later doesn't lecture someone who already knows.
## Old saves start with every lesson to learn, except the ones whose counter
## (Perks.stat, VETERAN) says you've done that thing a few times already.
##
## While a step is on the card, [method teaching] is true, and an activity
## can go easy for that try (the fishing meter runs slower and its green is
## wider), with rewards the same.
##
## A "situational" lesson (climbing) has no order: the activity calls
## [method focus] with the step that fits the moment ("" for none), the steps
## done are kept in the save, and it never times out or counts tries.
##
## Lessons whose activity is out in the world rather than on its own screen
## ("where": "hud") sit under the clock where the first day's card does, and
## wait while that card is up. The ones about what you come across (a bird
## calling, a gift) don't cut into one about what you're busy doing
## ("busy": true: riding a bike, rafting, swimming). One marked "first" goes
## before the first day's card, which waits for it instead (riding a bike:
## you'll most likely do it on day one, when that card is always up).

signal learned_one(id: String)

## The lessons: a title for the card, where it sits ("top" over a screen of
## its own, "hud" under the clock out in the world), and the steps in order,
## each with the keyboard and the gamepad line. A Perks counter and how
## many of it mean you know this already ("stat", "veteran").
const LESSONS := {
	"fishing": {"title": "Fly fishing", "where": "top", "stat": "casts", "veteran": 3, "y": 20.0, "steps": [
		{"id": "back", "kb": "[E] Back cast: stop in the green", "pad": "[A] Back cast: stop in the green"},
		{"id": "forward", "kb": "[E] Now forward, in the green again", "pad": "[A] Now forward, in the green again"},
		{"id": "reel", "kb": "Hold [E] to keep the green on the fish", "pad": "Hold [A] to keep the green on the fish"},
	]},
	"skiing": {"title": "Skiing", "where": "top", "stat": "ski_runs", "veteran": 2, "y": 20.0, "steps": [
		{"id": "turn", "kb": "[Left] [Right] Carve a turn each way", "pad": "[Stick] Carve a turn each way"},
		{"id": "speed", "kb": "[Up] Tuck to go faster, [Down] to slow", "pad": "[Stick] Up to tuck, down to slow"},
		{"id": "flow", "kb": "Link turns in a rhythm to build flow", "pad": "Link turns in a rhythm to build flow"},
	]},
	"slackline": {"title": "Slackline", "where": "top", "stat": "slackline_crossings", "veteran": 2, "y": 56.0, "steps": [
		{"id": "lean", "kb": "[Left/Right] Shift your weight, stay upright", "pad": "[Stick] Shift your weight, stay upright"},
		{"id": "walk", "kb": "Steady? Hold [Up] to step along the line", "pad": "Steady? Hold [Stick] up to step along"},
		{"id": "settle", "kb": "Line swinging? Hold [Down] for soft knees", "pad": "Line swinging? [Stick] down for soft knees"},
		{"id": "trick", "kb": "[E] Strike a pose. [Up] to stand and keep it", "pad": "[A] Strike a pose. [Stick] up to keep it"},
	]},
	"volleyball": {"title": "Volleyball", "where": "top", "stat": "", "veteran": 0, "y": 40.0, "steps": [
		{"id": "serve", "kb": "[E] Serve it over the net", "pad": "[A] Serve it over the net"},
		{"id": "touch", "kb": "[Left/Right] Get under it, [E] as it drops", "pad": "[Stick] Get under it, [A] as it drops"},
	]},
	"cables": {"title": "The cables", "where": "top", "stat": "", "veteran": 0, "y": 14.0, "steps": [
		{"id": "pull", "kb": "[E] Pull when the marker's in the green", "pad": "[A] Pull when the marker's in the green"},
		{"id": "perfect", "kb": "Hit the bright middle to get grip back", "pad": "Hit the bright middle to get grip back"},
	]},
	"lower": {"title": "Lowering", "where": "top", "stat": "", "veteran": 0, "y": 6.0, "steps": [
		{"id": "run", "kb": "Hold [E] to let the rope run", "pad": "Hold [A] to let the rope run"},
		{"id": "brake", "kb": "Let go to brake by the flakes", "pad": "Let go to brake by the flakes"},
	]},
	"rafting": {"title": "Rafting", "where": "hud", "busy": true, "stat": "raft_floats", "veteran": 1, "steps": [
		{"id": "paddle", "kb": "[Arrows] Paddle, or leave it to the river", "pad": "[Stick] Paddle, or leave it to the river"},
		{"id": "hard", "kb": "Hold [Shift] to dig in past a rock", "pad": "Hold [B] to dig in past a rock"},
		{"id": "land", "kb": "[E] Pull over on sand", "pad": "[A] Pull over on sand"},
	]},
	"swimming": {"title": "Swimming", "where": "hud", "busy": true, "stat": "", "veteran": 0, "steps": [
		{"id": "swim", "kb": "[Arrows] Swim out from the sand", "pad": "[Stick] Swim out from the sand"},
		{"id": "duck", "kb": "Hold [Shift] to duck under", "pad": "Hold [B] to duck under"},
		{"id": "out", "kb": "[E] Get out on the sand", "pad": "[A] Get out on the sand"},
	]},
	"trading": {"title": "Trading", "where": "top", "stat": "", "veteran": 0, "y": 6.0, "steps": [
		{"id": "trade", "kb": "Pick one. Pay with anything you carry", "pad": "Pick one. Pay with anything you carry",
			"note": "Extra goes on your tab for next time"},
	]},
	"listen": {"title": "Field log", "where": "hud", "stat": "", "veteran": 0, "steps": [
		{"id": "still", "kb": "Hear that? Stand still and listen", "pad": "Hear that? Stand still and listen"},
		{"id": "look", "kb": "[N] See who you heard in your field log", "pad": "[Y] then [RB] Wildlife", "tab": "WILDLIFE"},
	]},
	"press": {"title": "Press book", "where": "hud", "stat": "", "veteran": 0, "steps": [
		{"id": "look", "kb": "[P] Have a look in your press book", "pad": "[Y] then [RB] Press Book", "tab": "PRESS"},
	]},
	"gifts": {"title": "Gifts", "where": "hud", "stat": "", "veteran": 0, "steps": [
		{"id": "other", "kb": "[G] Give someone else a gift too", "pad": "[LB] Give someone else a gift too",
			"note": "Each person takes one gift a week"},
	]},
	"spoil": {"title": "Fresh food", "where": "hud", "stat": "", "veteran": 0, "steps": [
		{"id": "look", "kb": "[B] See how long your food keeps", "pad": "[Y] then [RB] Backpack", "tab": "BACKPACK"},
		{"id": "use", "kb": "Eat, cook or trade it before it spoils", "pad": "Eat, cook or trade it before it spoils",
			"note": "Spoiled food is gone by morning"},
	]},
	"dark": {"title": "After dark", "where": "hud", "stat": "", "veteran": 0, "steps": [
		{"id": "look", "kb": "[L] Honors: how to earn a Trail Headlamp", "pad": "[Y] then [RB] Logbook", "tab": "LOGBOOK",
			"note": "The Night Trail perk: see 5 happenings"},
	]},
	"trips": {"title": "Trailheads", "where": "hud", "stat": "", "veteran": 0, "steps": [
		{"id": "go", "kb": "[E] Read a trailhead sign, pick a place", "pad": "[A] Read a trailhead sign, pick a place",
			"note": "Trips cost time. Plan before dark"},
	]},
	"camp": {"title": "Camping out", "where": "hud", "stat": "", "veteran": 0, "steps": [
		{"id": "make", "kb": "[E] Make camp on open ground in the evening", "pad": "[A] Make camp on open ground in the evening",
			"note": "Keep food in the canister, away from water"},
	]},
	"headlamp": {"title": "Trail Headlamp", "where": "hud", "stat": "", "veteran": 0, "steps": [
		{"id": "on", "kb": "Your headlamp clicks on by itself at dusk", "pad": "Your headlamp clicks on by itself at dusk",
			"note": "It goes off indoors and at dawn"},
	]},
	"bike": {"title": "Riding a bike", "where": "hud", "busy": true, "first": true, "stat": "", "veteran": 0, "steps": [
		{"id": "fast", "kb": "Hold [Shift] to pedal hard", "pad": "Hold [B] to pedal hard",
			"note": "Bikes keep to paved paths and roads"},
		{"id": "coast", "kb": "Up to speed? Let go and coast", "pad": "Up to speed? Let go and coast",
			"note": "The bike follows the path by itself"},
		{"id": "bell", "kb": "[G] Ring the bell before you pass", "pad": "[LB] Ring the bell before you pass"},
	]},
	# Situational: the climbing screen says which step fits what's on the rock
	# (focus), a step stays done from one climb to the next, and nothing times
	# out, so it takes as many climbs as it takes.
	"climb_read": {"title": "Climbing", "where": "top", "stat": "", "veteran": 0, "y": 14.0, "situational": true, "steps": [
		{"id": "pick", "kb": "[Arrows] Try a hold. You choose each one", "pad": "[Stick] Try a hold. You choose each one"},
		{"id": "take", "kb": "White ring is solid. [Space] takes it", "pad": "White ring is solid. [X] takes it",
			"note": "Amber is shaky. Red won't go from here"},
		{"id": "hips", "kb": "Amber: [Shift]+[Arrows] move your hips", "pad": "Amber: [B]+[Stick] move your hips",
			"note": "Look for the ring to turn white"},
		{"id": "swap", "kb": "Red: try another hold, or [Z] swaps hands", "pad": "Red: try another hold, or [LB] swaps hands"},
		{"id": "clip", "kb": "[R] Clip the bolt while it's in reach", "pad": "[RB] Clip the bolt while it's in reach",
			"note": "Each clip shortens your next fall"},
		{"id": "gear", "kb": "[T] Place gear in the crack", "pad": "[Back] Place gear in the crack",
			"note": "Only your gear stops a fall here"},
		{"id": "rest", "kb": "[V] Shake out here before you go on", "pad": "[Y] Shake out here before you go on"},
	]},
}
## Seconds a step stays on the card before it moves on by itself.
const STEP_TIMEOUT := 30.0
## Unfinished tries before a lesson counts as learned anyway.
const MAX_TRIES := 4
## Seconds [Tab] is held to put a lesson away.
const SKIP_HOLD := 0.5
## Seconds a finished step stays green, and the last one's "Got it!".
const STEP_HOLD := 0.7
const DONE_HOLD := 1.3
## Widest a line gets before it wraps (UI pixels).
const LINE_WIDTH := 200.0
const HEADING := UiInk.HEADING
const DONE_COLOR := UiInk.GOOD
const NOTE_COLOR := UiInk.DIM
const RING := Color("f7a64a")

## Lessons learned (ids), kept in the save.
var learned: PackedStringArray = PackedStringArray()
## Unfinished tries per lesson.
var tries: Dictionary = {}
## Lessons put back by [method replay]: their veteran counter is ignored, so
## they teach again even to someone who has done the thing a hundred times.
var replayed: PackedStringArray = PackedStringArray()
## Steps done so far of each situational lesson (ids), kept in the save.
var kept: Dictionary = {}

## The lesson under way ("" for none), and the steps of it done.
var _lesson := ""
var _done: PackedStringArray = PackedStringArray()
## The step a situational lesson's activity asked for.
var _focus := ""
## The step showing green, and how long it stays.
var _finishing := ""
var _finish_left := 0.0
var _on_card := ""
var _step_time := 0.0
var _skip_held := 0.0
var _last_text := ""
var _waiting := false

var _layer: CanvasLayer
var _card: PanelContainer
var _title: Label
var _line: ButtonHints
var _note: Label
var _skip: ButtonHints
var _ring: Control


func _ready() -> void:
	add_to_group("persist")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


## A new game: every lesson to learn again.
func start_new_game() -> void:
	learned = PackedStringArray()
	tries = {}
	replayed = PackedStringArray()
	kept = {}
	_end()


## Starts lesson [param id] if it's still to learn. Returns true if its card
## is up (Tips on); with Tips off the lesson runs quietly, counting steps.
func begin(id: String) -> bool:
	if not LESSONS.has(id) or knows(id):
		return false
	if _lesson == id:
		return Settings.tips # already under way (another walk on the line)
	# something out in the world never cuts into an activity's lesson
	if _lesson != "" and not _busy(id) and _busy(_lesson):
		return false
	var stat: String = LESSONS[id].stat
	if stat != "" and not replayed.has(id) and Perks.stat(stat) >= int(LESSONS[id].veteran):
		learn(id) # an old save: you've done this a few times already
		return false
	_lesson = id
	_done = PackedStringArray(kept.get(id, []))
	_focus = ""
	_finishing = ""
	_on_card = ""
	_step_time = 0.0
	_skip_held = 0.0
	_last_text = ""
	_waiting = false
	return Settings.tips


## True for a lesson about something you're in the middle of.
static func _busy(id: String) -> bool:
	return LESSONS[id].where != "hud" or LESSONS[id].get("busy", false)


## Tucks the card away for a moment (between runs, on a menu) without
## ending the lesson; false brings it back.
func wait(on := true) -> void:
	_waiting = on


## Puts step [param step_id] of situational lesson [param id] on the card
## ("" clears it). A step already done shows nothing.
func focus(id: String, step_id: String) -> void:
	if _lesson == id:
		_focus = step_id


## True if step [param step_id] of lesson [param id] has been done.
func has_done(id: String, step_id: String) -> bool:
	if knows(id):
		return true
	var done: Array = Array(_done) if _lesson == id else kept.get(id, [])
	return done.has(step_id)


## True once lesson [param id] is learned.
func knows(id: String) -> bool:
	return learned.has(id)


## The lesson under way ("" for none).
func current() -> String:
	return _lesson


## True while the lesson under way goes before the first day's card.
func goes_first() -> bool:
	return _lesson != "" and not _waiting and LESSONS[_lesson].get("first", false)


## The step on the card now ("" for none).
func step() -> String:
	return _on_card


## True while lesson [param id] is showing its card (with [param step_id],
## while that step is the one on it): the activity can go easy.
func teaching(id: String, step_id := "") -> bool:
	if _lesson != id or _waiting or not Settings.tips or _on_card == "" or _finishing != "":
		return false
	return step_id == "" or _on_card == step_id


## The player did step [param step_id] of lesson [param id].
func did(id: String, step_id: String) -> void:
	if _lesson != id or _done.has(step_id):
		return
	var steps: Array = LESSONS[id].steps
	if not steps.any(func(s: Dictionary) -> bool: return s.id == step_id):
		return
	_done.append(step_id)
	if _situational(id):
		kept[id] = Array(_done)
	var showing := _visible()
	if showing and (step_id == _on_card or _all_done()):
		# the line on the card turns green; the last one says "Got it!"
		_finishing = step_id if step_id == _on_card else _finishing
		if _finishing == "":
			_finishing = step_id
		_finish_left = DONE_HOLD if _all_done() else STEP_HOLD
		Sound.play("ui_select", -4.0, 0.0)
	if _all_done():
		_learned_now()


## Marks lesson [param id] learned without showing anything.
func learn(id: String) -> void:
	if learned.has(id):
		return
	learned.append(id)
	tries.erase(id)
	kept.erase(id)
	replayed.erase(id)
	learned_one.emit(id)


## Puts the lesson under way away for good (holding [Tab]).
func skip() -> void:
	if _lesson == "":
		return
	Sound.play("ui_back", -6.0)
	learn(_lesson)
	_end()


## The activity for lesson [param id] closed. A lesson not finished yet comes
## back next time, from the start (up to MAX_TRIES).
func stop(id: String) -> void:
	if _lesson != id:
		return
	if not knows(id) and not _situational(id):
		tries[id] = int(tries.get(id, 0)) + 1
		if int(tries[id]) >= MAX_TRIES:
			learn(id)
	# a "Got it!" still showing finishes its moment
	if _finishing == "" or not knows(id):
		_end()


## Clears every lesson learned (Settings: Replay lessons), so each one comes
## back the next time you try its activity, whatever your counters say.
func replay() -> void:
	learned = PackedStringArray()
	tries = {}
	replayed = PackedStringArray(LESSONS.keys())
	kept = {}
	_end()


## How many lessons are learned (the Replay lessons row says so).
func learned_count() -> int:
	return learned.size()


func _learned_now() -> void:
	learn(_lesson)
	if _finishing == "":
		_end()


func _situational(id: String) -> bool:
	return bool(LESSONS.get(id, {}).get("situational", false))


func _all_done() -> bool:
	for s: Dictionary in LESSONS[_lesson].steps:
		if not _done.has(s.id):
			return false
	return true


func _end() -> void:
	_lesson = ""
	_done = PackedStringArray()
	_focus = ""
	_finishing = ""
	_on_card = ""
	_skip_held = 0.0
	_waiting = false
	if _card:
		_card.modulate.a = 0.0


## The first step not done yet ("" when all are).
func _next_step() -> String:
	if _lesson == "":
		return ""
	if _situational(_lesson):
		return "" if _done.has(_focus) else _focus
	for s: Dictionary in LESSONS[_lesson].steps:
		if not _done.has(s.id):
			return s.id
	return ""


func _step_data(step_id: String) -> Dictionary:
	for s: Dictionary in LESSONS[_lesson].steps:
		if s.id == step_id:
			return s
	return {}


## The line for a step, with the buttons for the device in use.
func text_for(id: String, step_id: String) -> String:
	for s: Dictionary in LESSONS.get(id, {}).get("steps", []):
		if s.id == step_id:
			var text := MenuInput.button(get_tree(), s.kb, s.pad)
			if id == "slackline" and "[Stick]" not in text:
				# this one names the keys you really hold
				text = text.replace("Left/Right", "%s/%s" % [Settings.key_label(Settings.key_for("left")), Settings.key_label(Settings.key_for("right"))])
				text = text.replace("[Up]", "[%s]" % Settings.key_label(Settings.key_for("up")))
				text = text.replace("[Down]", "[%s]" % Settings.key_label(Settings.key_for("down")))
			return text
	return ""


## The skip hint, for the device in use.
func skip_text() -> String:
	return "Hold [%s] Got it" % MenuInput.button(get_tree(), "Tab", "L3")


func _hud() -> HUD:
	return get_tree().get_first_node_in_group("hud") as HUD


## True when the card may be up: Tips on, in a game, not paused, and for a
## lesson out in the world, nothing covering the screen and the first day's
## card not up.
func _visible() -> bool:
	if _lesson == "" or _waiting or not Settings.tips or get_tree().paused:
		return false
	if LESSONS[_lesson].where == "hud":
		var hud := _hud()
		if hud == null:
			return false
		if hud.guidance_blocked():
			return false
		var first_day := get_tree().get_first_node_in_group("first_day")
		if first_day and first_day.current() != "" and first_day._shown():
			return false
		var world := get_tree().get_first_node_in_group("world")
		if world and "player" in world and world.player and not world.player.can_act:
			return false
	return true


func _process(delta: float) -> void:
	if _card == null:
		return
	if _lesson == "":
		_card.modulate.a = 0.0
		return
	_watch_journal()
	var up := _visible()
	if _finishing != "":
		_finish_left -= delta
		if _finish_left <= 0.0:
			var was_last := knows(_lesson)
			_finishing = ""
			if was_last:
				_end()
				return
	if _finishing == "":
		var next := _next_step()
		if next != _on_card:
			_on_card = next
			_step_time = 0.0
		if up and _on_card != "":
			_step_time += delta
			if _step_time >= STEP_TIMEOUT and not _situational(_lesson):
				did(_lesson, _on_card) # it moves on by itself
				return
	# hold [Tab] to put it away
	if up and Input.is_action_pressed("skip_lesson") and _finishing == "":
		_skip_held += delta
		if _skip_held >= SKIP_HOLD:
			skip()
			return
	else:
		_skip_held = 0.0
	_ring.queue_redraw()
	_show(up, delta)


## A step done by opening a journal tab ("tab": the Journal.Tab name).
func _watch_journal() -> void:
	var journal := get_tree().get_first_node_in_group("journal") as Journal
	if journal == null or not journal.is_open():
		return
	for s: Dictionary in LESSONS[_lesson].steps:
		if s.has("tab") and journal.tab() == Journal.Tab[s.tab]:
			did(_lesson, s.id)


func _show(up: bool, delta: float) -> void:
	var shown := _finishing if _finishing != "" else _on_card
	if up and shown != "":
		var last := _finishing != "" and knows(_lesson)
		var text := "Got it!" if last else text_for(_lesson, shown)
		var note: String = "" if last else str(_step_data(shown).get("note", ""))
		var key := "%s|%s|%s|%s" % [text, note, _finishing, skip_text()]
		if key != _last_text:
			_last_text = key
			_title.text = LESSONS[_lesson].title
			_line.text = text
			_line.add_theme_color_override("font_color", DONE_COLOR if _finishing != "" else UiInk.TEXT)
			_line.autowrap_mode = TextServer.AUTOWRAP_OFF
			_line.custom_minimum_size.x = 0.0
			# (a wider card for bigger letters, so it wraps about where it did)
			var most := UiText.px_up_to(LINE_WIDTH, 300.0)
			if _line.get_minimum_size().x > most:
				_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				_line.custom_minimum_size.x = most
			_note.text = note
			_note.visible = note != ""
			_skip.text = skip_text()
			_skip.visible = _finishing == ""
			# (as wide as their buttons need now, or the card is placed for less)
			_line.fit_now()
			_skip.fit_now()
			_card.size = Vector2.ZERO
			_place()
	var goal := 1.0 if up and shown != "" else 0.0
	if _finishing != "" and _finish_left < 0.25 and knows(_lesson):
		goal = 0.0
	var a := _card.modulate.a
	if a != goal:
		_card.modulate.a = move_toward(a, goal, delta * 6.0)


## True while the card is up over [param rect] (the menus' 480x270 px).
func covers(rect: Rect2) -> bool:
	return _card != null and _card.modulate.a > 0.05 and _card.get_global_rect().intersects(rect)


## Over a screen of its own: centered near the top, at the lesson's height.
## Out in the world: under the clock, where the first day's card goes.
func _place() -> void:
	var size := _card.get_combined_minimum_size()
	var lesson: Dictionary = LESSONS[_lesson]
	if lesson.where == "hud":
		var hud := _hud()
		var below := hud.clock_panel.get_rect().end.y + 3.0 if hud else 40.0
		_card.position = Vector2(UiScale.SCREEN.x - 4.0 - size.x, below).round()
	else:
		_card.position = Vector2((UiScale.SCREEN.x - size.x) / 2.0, float(lesson.get("y", 6.0))).round()


func _build() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "LessonLayer"
	# over the activity screens (18 to 20), under the journal, pause menu and
	# conversations
	_layer.layer = 22
	add_child(_layer)
	UiScale.layer(_layer)
	_card = PanelContainer.new()
	UiInk.on_paper(_card)
	_card.name = "LessonCard"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# signposts and the quest's card keep off it (Wayfinding, ObjectiveLine)
	_card.add_to_group("hud_keep_clear")
	_card.add_theme_stylebox_override("panel", MenuInput.float_card_style(7, 7, 4, 4))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	_card.add_child(rows)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	rows.add_child(head)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 8)
	_title.add_theme_color_override("font_color", HEADING)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_skip = ButtonHints.new()
	_skip.add_theme_font_size_override("font_size", 8)
	_skip.add_theme_color_override("font_color", NOTE_COLOR)
	head.add_child(_skip)
	_line = ButtonHints.new()
	_line.add_theme_font_size_override("font_size", 11)
	rows.add_child(_line)
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", 8)
	_note.add_theme_color_override("font_color", NOTE_COLOR)
	_note.visible = false
	rows.add_child(_note)
	_ring = Control.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	_skip.add_child(_ring)
	_card.modulate.a = 0.0
	var screen := Control.new()
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiScale.fit(screen)
	_layer.add_child(screen)
	screen.add_child(_card)


## A thin bar filling under the skip hint while [Tab] is held.
func _draw_ring() -> void:
	if _skip_held <= 0.0:
		return
	var w := _skip.size.x * clampf(_skip_held / SKIP_HOLD, 0.0, 1.0)
	_ring.draw_rect(Rect2(0, _skip.size.y, w, 1), RING)


func save_data() -> Dictionary:
	return {"learned": Array(learned), "tries": tries, "replayed": Array(replayed), "kept": kept}


func load_data(data: Dictionary) -> void:
	learned = PackedStringArray(data.get("learned", []))
	replayed = PackedStringArray(data.get("replayed", []))
	kept = (data.get("kept", {}) as Dictionary).duplicate(true)
	tries = {}
	var saved: Dictionary = data.get("tries", {})
	for key in saved:
		tries[str(key)] = int(saved[key])
	_end()
