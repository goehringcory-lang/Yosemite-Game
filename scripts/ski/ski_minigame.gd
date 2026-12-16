class_name SkiMinigame
extends CanvasLayer
## A day on the lifts at Badger Pass: ride the Eagle chair up over the red
## firs to the top of the ridge, pick a way down (green, blue or black), and
## ski it back to the lodge. The rules live in SkiState; this draws them and
## turns the keys into steering.
##
## The lift ride is seen from the side, the chair climbing its cable over the
## trees with the Clark Range out past the ridge. The run is seen from above,
## downhill toward the bottom of the screen: Left/Right swing your skis
## across the fall line, Up tucks, Down snowplows. Link your turns for flow,
## hop the rollers, keep it slow through the ski school, and don't hug the
## trees. Each run wins a medal by score, and the best score and medal on
## each are kept (Perks.record).
##
## Controls: Up/Down pick a run at the top, interact skis it (and skips the
## ride up), cancel rides the chair back down or leaves.

## Emitted when the player leaves. [param runs] is how many runs they skied.
signal finished(runs: int)

## Prefix of the QuestLog event a finished run marks: "skied_green" and so on.
const SKIED := "skied_"

const UI := preload("res://scripts/climb/art/climb_ui.gd")
const HUD := preload("res://scripts/slackline/slackline_hud.gd")

enum Phase { LIFT, TOP, SKI, RESULT }

const SCREEN := Vector2(480, 270)
## Screen pixels per meter on the hill, and where the skier sits on screen
## (high up, so you see what's coming).
const PX := 6.0
const SKIER_AT := Vector2(240, 84)
## Seconds the ride up takes on screen (interact hurries it).
const LIFT_TIME := 7.0
## Game minutes a lap takes: the ride up, the run down, and the line.
const MINUTES_PER_LAP := 20
## When the last chair goes up (lifts run 9 to 4).
const LAST_CHAIR := 16 * 60
const OUTLINE := Color("15141c")
const SNOW := Color("eef3f6")
const SNOW_SHADE := Color("cdd9e4")
const SNOW_DEEP := Color("dfe8ef")
const FIR := [Color("16271f"), Color("1f3a2c"), Color("2c4f38"), Color("3f6a48")]
const STEEL := Color("6a7078")
const JACKET := Color("c8402a")
const SKI_COL := Color("23567a")
## What you hear and read on the ride up: true things about the place.
const LIFT_NOTES := [
	"Badger Pass opened in 1935 with its lodge, the season the new Glacier Point Road opened. It's California's oldest ski area still running.",
	"In the 1930s the first lift here was the Upski: a sled that hauled six skiers up the hill on a cable. Skiers called it the Queen Mary.",
	"Ten runs and 800 feet of vertical, from 7,200 feet at the lodge. About a third of it is green, half blue, and a little black.",
	"Five lifts: Eagle, the triple, and Red Fox to the top of the ridge, the Badger and Bruin doubles, and the Turtle tow for beginners.",
	"Yosemite's cross-country ski school has taught at Badger Pass since 1970. Its groomed track runs 10.5 miles out to Glacier Point.",
	"The Yosemite Winter Club was founded in 1928, and the park bid for the 1932 Winter Olympics. Lake Placid got them.",
]
const BANTER := {
	"tumble": ["Yard sale!", "You okay? Snow's soft!", "Shake it off!", "Happens to everybody."],
	"too_fast": ["Slow zone! Easy past the kids!", "Pizza! Pizza! ...That means slow down."],
	"air": ["Air!", "Woo!", "Nice hop!"],
	"flow": ["Linking them now!", "Pretty turns!", "Look at that rhythm!"],
	"down": ["Down at the lodge!", "Nice run!", "Hot chocolate's inside."],
}

## The run being skied (or last skied).
var state: SkiState
var run_id := "green"
## Runs finished this visit.
var runs := 0
var last_medal := 0
var new_best := false

var _canvas: Control
var _phase := Phase.LIFT
var _seed := -1
var _time := 0.0
var _phase_age := 0.0
var _lift_t := 0.0
var _lift_note := 0
var _chosen := 0
var _cam := Vector2.ZERO
var _shake := 0.0
var _popups: Array[Dictionary] = []
var _speech := {"text": "", "age": 99.0}
var _result := {}
var _tallied := 0
var _stamped := false
var _fx := ClimbFx.new()
var _rng := RandomNumberGenerator.new()
var _pal: Dictionary
var _sky_tex: Texture2D
var _start_minutes := 0
var _spray := 0.0
var _hint_age := 0.0
var _air_at := -9.0


## Call before adding the node to the tree. A [param seed] of 0 or more lays
## each run out the same way every time (tests).
func setup(seed := -1) -> void:
	_seed = seed


func _ready() -> void:
	layer = 20
	UiScale.layer(self)
	add_to_group("climb_screen") # Sound treats it like the climbing screen
	_canvas = Control.new()
	UiScale.fit(_canvas)
	UiText.keep_plain(_canvas)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	var snap := ColorRect.new()
	UiScale.fit(snap)
	UiText.keep_plain(snap)
	snap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	snap.material = ShaderMaterial.new()
	snap.material.shader = load("res://assets/shaders/palette_snap.gdshader")
	add_child(snap)
	if _seed >= 0:
		_rng.seed = _seed
	else:
		_rng.randomize()
	_start_minutes = GameClock.minutes
	_pal = ClimbSky.palette(GameClock.minutes / 60.0)
	_sky_tex = ImageTexture.create_from_image(ClimbSky.sky(_pal))
	_chosen = _first_choice()
	state = SkiState.new(_seed, SkiState.RUNS[_chosen].id)
	ride_up()
	Sound.play("ui_open")


## The run to offer first: the first one without a medal yet.
func _first_choice() -> int:
	for i in SkiState.RUNS.size():
		if medal_for(SkiState.RUNS[i].id) == 0:
			return i
	return 1


static func medal_for(id: String) -> int:
	return Perks.stat("ski_medal_" + id)


static func best_for(id: String) -> int:
	return Perks.stat("ski_best_" + id)


## Game minutes spent on the hill this visit (a lap for each ride up).
func minutes() -> int:
	return maxi(runs, 1) * MINUTES_PER_LAP


## True if there's time for another chair before the lifts close.
func another_chair() -> bool:
	return _start_minutes + (runs + 1) * MINUTES_PER_LAP <= LAST_CHAIR


## Starts the ride up the Eagle chair.
func ride_up() -> void:
	_lift_t = 0.0
	_lift_note = (runs + _rng.randi()) % LIFT_NOTES.size()
	_result = {}
	_set_phase(Phase.LIFT)
	Sound.play("climb_clip", -6.0)


## Off the chair at the top: pick a run.
func at_top() -> void:
	_set_phase(Phase.TOP)
	Sound.play("ui_select", -4.0)


## Pushes off down [param id] (the chosen run if empty).
func begin(id := "") -> void:
	if id == "":
		id = SkiState.RUNS[_chosen].id
	run_id = id
	for i in SkiState.RUNS.size():
		if SkiState.RUNS[i].id == id:
			_chosen = i
	state = SkiState.new(_seed + runs if _seed >= 0 else -1, run_id)
	_cam = Vector2(state.x, state.y)
	_popups.clear()
	_hint_age = 0.0
	new_best = false
	last_medal = 0
	_set_phase(Phase.SKI)
	Sound.play("step_snow_1", -2.0)
	# the first runs, a card names the turns, the tuck and flow (Lessons)
	Lessons.begin("skiing")
	_turned = 0


## Which ways you've turned this run, for the lesson (1 left, 2 right).
var _turned := 0


func _set_phase(phase: Phase) -> void:
	_phase = phase
	# the card only over the run itself
	if Lessons.current() == "skiing":
		Lessons.wait(phase != Phase.SKI)
	_phase_age = 0.0


func _process(delta: float) -> void:
	_time += delta
	_phase_age += delta
	_hint_age += delta
	_fx.update(delta)
	_shake = maxf(0.0, _shake - delta * 6.0)
	_speech.age += delta
	for p in _popups:
		p.age += delta
	_popups.assign(_popups.filter(func(p: Dictionary) -> bool: return p.age < 1.6))
	match _phase:
		Phase.LIFT:
			var hurry := Input.is_action_pressed("interact")
			_lift_t = minf(1.0, _lift_t + delta / LIFT_TIME * (4.0 if hurry else 1.0) * Settings.pace())
			if _lift_t >= 1.0:
				at_top()
		Phase.SKI:
			_ski(delta)
		Phase.RESULT:
			_tally()
	_canvas.queue_redraw()


func _ski(delta: float) -> void:
	var steer := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var pull := Input.get_action_strength("move_up") - Input.get_action_strength("move_down")
	# the Timing assist (Settings) slows the whole hill down
	step(delta * Settings.pace(), steer, pull)


## Moves the run on (the screen's own clock, and tests).
func step(dt: float, steer: float, pull := 0.0) -> void:
	if _phase != Phase.SKI:
		return
	state.step(dt, steer, pull)
	_teach(steer, pull)
	# the view leads a little in the direction you're going
	var want := Vector2(lerpf(state.x, state.center(state.y), 0.35), state.y)
	_cam.x = lerpf(_cam.x, want.x, minf(1.0, dt * 3.0))
	_cam.y = want.y
	# snow spray off the edges in a hard turn
	_spray -= dt
	if state.status == SkiState.Status.SKIING and absf(steer) > 0.5 and state.speed > 5.0 and _spray <= 0.0 and state.air <= 0.0:
		_spray = 0.05
		var side := -signf(state.angle) if state.angle != 0.0 else 1.0
		_fx.spawn(_skier_screen() + Vector2(side * 4.0, 4.0), Vector2(side * _rng.randf_range(20, 50), _rng.randf_range(-30, 0)), 0.4, SNOW, 1, 60.0)
	for e in state.take_events():
		_on_event(e)


func _on_event(e: Dictionary) -> void:
	var skier := _skier_screen()
	var at := skier + Vector2(0, -22)
	match str(e.kind):
		"turn":
			if int(e.points) > 0 and int(e.flow) >= 3 and _time - _air_at > 0.9:
				_popup("+%d" % e.points, UI.GOLD if int(e.flow) >= 5 else UI.GOOD_DARK, at + Vector2(14, 0), false)
			if int(e.flow) == SkiState.MAX_FLOW and _rng.randf() < 0.15:
				_say("flow")
			Sound.play("step_snow_%d" % (1 + _rng.randi() % 3), -10.0, 0.1, 1.3)
		"air":
			_air_at = _time
			_popup("Air! +%d" % e.points, UI.GOLD, at, true)
			Sound.play("climb2_whoosh", -6.0)
			_say("air")
		"tumble":
			_shake = 1.0
			for i in 3:
				_fx.dust(skier + Vector2(0, 2), SNOW, 6)
			Sound.play("climb_fall", -6.0, 0.05, 1.3)
			Rumble.play("fall", 0.4)
			_say("tumble")
		"up":
			Sound.play("step_snow_2", -6.0)
		"slow_zone":
			_popup("Ski school: slow zone", UI.WARN, Vector2(SCREEN.x / 2.0, 140), true)
		"stalled":
			_popup("Ease off the turn: point downhill", UI.WARN, Vector2(SCREEN.x / 2.0, 120), true)
		"deep_snow":
			_popup("Deep snow! Back to the groomed run", UI.WARN, at, false)
			Sound.play("step_snow_1", -8.0, 0.1, 0.8)
		"trees_close":
			_popup("Trees ahead!", UI.WARN, at + Vector2(0, -10), true)
			Rumble.play("fall", 0.2)
		"too_fast":
			_popup("Too fast! Flow lost", UI.WARN, at, false)
			_say("too_fast")
		"down":
			_finish_run()


## The skiing lesson's steps: a turn each way, a tuck or a check, and a
## flow of three linked turns.
func _teach(steer: float, pull: float) -> void:
	if Lessons.current() != "skiing":
		return
	if absf(steer) > 0.5:
		_turned |= 1 if steer < 0.0 else 2
		if _turned == 3:
			Lessons.did("skiing", "turn")
	if absf(pull) > 0.5:
		Lessons.did("skiing", "speed")
	if state.flow >= 3:
		Lessons.did("skiing", "flow")


## Down at the lodge: scores the run and opens the results card.
func _finish_run() -> void:
	runs += 1
	last_medal = state.medal()
	new_best = Perks.record("ski_best_" + run_id, state.score)
	Perks.record("ski_medal_" + run_id, last_medal)
	Perks.note("ski_runs")
	# Nic Fiore's lesson (fiore_beginners) asks for the green run, top to lodge.
	QuestLog.mark_event(SKIED + run_id)
	Sound.play("climb_topout")
	Rumble.play("top")
	_fx.confetti(_skier_screen() + Vector2(0, -20), 40)
	_say("down")
	var rows: Array = []
	rows.append(["Time", "%d:%02d" % [int(state.time) / 60, int(state.time) % 60]])
	rows.append(["Turns x%d" % state.turns, state.turn_points])
	if state.airs > 0:
		rows.append(["Air x%d" % state.airs, state.air_points])
	rows.append(["Best flow", "x%d" % state.best_flow])
	rows.append(["Down at the lodge", SkiState.FINISH_POINTS])
	if state.tumbles == 0:
		rows.append(["No tumbles", SkiState.CLEAN_POINTS])
	else:
		rows.append(["Tumbles", "%d" % state.tumbles])
	var note := ""
	var r := state.run
	if last_medal < 2:
		note = "Silver at %d, gold at %d. Link your turns in a steady rhythm: flow multiplies every turn, and speed makes each one count." % [r.silver, r.gold]
	elif last_medal < 3:
		note = "Gold at %d. Carry your speed through linked turns, and stay on your feet." % r.gold
	else:
		note = "Gold. They'll be talking about that one on the sundeck."
	if not another_chair():
		note += " That was the last chair: the lifts close at four."
	_result = {
		"title": "Down at the lodge!",
		"line": "%s · top of Eagle" % r.name,
		"rows": rows, "total": state.score, "medal": last_medal, "new_best": new_best,
		"prize": null, "prize_text": "", "note": note,
	}
	_tallied = 0
	_stamped = false
	_set_phase(Phase.RESULT)


func _tally() -> void:
	var rows: int = _result.rows.size()
	var shown := clampi(int(floor((_phase_age - 0.35) / 0.28)) + 1, 0, rows)
	if shown > _tallied:
		_tallied = shown
		Sound.play("ui_move", -8.0, 0.0, 1.0 + 0.08 * shown)
	if not _stamped and _phase_age >= HUD.tally_time(rows):
		_stamped = true
		if last_medal > 0:
			Sound.play("slack_medal")
			_shake = 0.8
			if last_medal >= 3:
				_fx.confetti(Vector2(SCREEN.x / 2.0 + 116, 60), 60)


func _input(event: InputEvent) -> void:
	var go_key := MenuInput.confirm(event)
	var back := event.is_action_pressed("ui_cancel")
	var vertical := MenuInput.vertical(event) if _phase == Phase.TOP else 0
	if (not go_key and not back and vertical == 0) or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	match _phase:
		Phase.LIFT:
			if go_key:
				_lift_t = maxf(_lift_t, 0.85)
		Phase.TOP:
			if vertical != 0:
				_chosen = wrapi(_chosen + vertical, 0, SkiState.RUNS.size())
				Sound.play("ui_move")
			elif go_key:
				begin()
			else:
				# ride the chair back down: allowed, and nobody minds
				leave()
		Phase.SKI:
			# mid-run there's no getting off the hill, but Esc (or B) holds
			# it all still under the Paused card, as Start does
			if back:
				var away := get_tree().get_first_node_in_group("look_away") as LookAway
				if away:
					away.hold()
		Phase.RESULT:
			if _phase_age < HUD.tally_time(_result.rows.size()):
				_phase_age = HUD.tally_time(_result.rows.size())
				return
			if go_key and another_chair():
				ride_up()
			else:
				leave()


## Closes the screen.
func leave() -> void:
	Lessons.stop("skiing")
	set_process(false)
	set_process_input(false)
	Sound.play("ui_close")
	finished.emit(runs)
	queue_free()


func _popup(text: String, color: Color, at: Vector2, big: bool) -> void:
	_popups.append({"text": text, "color": color, "age": 0.0, "at": at, "big": big})


func _say(kind: String) -> void:
	var lines: Array = BANTER.get(kind, [])
	if lines.is_empty():
		return
	_speech = {"text": lines[_rng.randi() % lines.size()], "age": 0.0}


func _button(keyboard: String, gamepad: String) -> String:
	return UI.button(_canvas, keyboard, gamepad)


# ---------------------------------------------------------------- drawing

func _draw_screen() -> void:
	var ci := _canvas
	var shake := Vector2(sin(_time * 53.0), cos(_time * 41.0)) * _shake * 1.5 if Settings.screen_shake else Vector2.ZERO
	ci.draw_set_transform(shake.round(), 0.0, Vector2.ONE)
	match _phase:
		Phase.LIFT, Phase.TOP:
			_draw_lift(ci)
		Phase.SKI, Phase.RESULT:
			_draw_hill(ci)
	_fx.draw(ci)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_speech(ci)
	HUD.popups(ci, _popups)
	match _phase:
		Phase.LIFT:
			_draw_lift_card(ci)
		Phase.TOP:
			_draw_top_card(ci)
		Phase.SKI:
			_draw_ski_hud(ci)
		Phase.RESULT:
			var keys := "[%s] %s    [%s] %s" % [_button("E", "A"), "Ride Eagle again" if another_chair() else "Done", _button("Esc", "B"), "Done for now"]
			HUD.result_card(ci, _result, _phase_age, keys)


# ------------------------------------------------ the ride up (from the side)

## The Eagle chair from the side: the sky for the hour, the far ridge, the
## hill rising to the right under its firs, the cable and the chairs, and you
## on one of them.
func _draw_lift(ci: CanvasItem) -> void:
	ci.draw_texture_rect(_sky_tex, Rect2(Vector2.ZERO, SCREEN), false)
	var lum: float = _pal.lum
	var far := Color("8b9ab4").lerp(_pal.tint, 0.3) * Color(lum, lum, lum * 1.05)
	var near := Color("5e6f86").lerp(_pal.tint, 0.2) * Color(lum, lum, lum)
	# the Clark Range, far off, white on top
	var pts := PackedVector2Array([Vector2(0, 150)])
	for i in 25:
		var x := i * 20.0
		pts.append(Vector2(x, 120.0 - absf(sin(i * 1.7)) * 26.0 - absf(sin(i * 0.6)) * 14.0))
	pts.append(Vector2(SCREEN.x, 150))
	ci.draw_colored_polygon(pts, far)
	# the red fir forest between here and there, a dark band on the slopes
	var woods := PackedVector2Array([Vector2(0, SCREEN.y)])
	for i in 49:
		var x := i * 10.0
		woods.append(Vector2(x, 148.0 - absf(sin(i * 2.3)) * 7.0 - (i % 2) * 3.0))
	woods.append(Vector2(SCREEN.x, SCREEN.y))
	ci.draw_colored_polygon(woods, FIR[1] * Color(lum, lum, lum))
	for i in range(1, 25):
		var p := pts[i]
		ci.draw_line(p, p + Vector2(4, 5), Color(1, 1, 1, 0.6 * lum), 1.0)
	# the hill: rising to the right
	var slide := _lift_t * 120.0
	var hill := PackedVector2Array()
	for i in 13:
		var x := i * 40.0
		hill.append(Vector2(x, minf(250.0 - x * 0.42 + slide * 0.5 + sin(i * 2.1) * 3.0, SCREEN.y - 1.0)))
	hill.append(Vector2(SCREEN.x, SCREEN.y + 2.0))
	hill.append(Vector2(0, SCREEN.y + 2.0))
	ci.draw_colored_polygon(hill, SNOW.lerp(_pal.tint, 0.15) * Color(lum, lum, lum))
	ci.draw_polyline(hill.slice(0, hill.size() - 2), near, 1.0)
	# firs on the hill, scrolling down past as you rise
	for i in 22:
		var x := fposmod(i * 37.0 - slide * 1.6, SCREEN.x + 40.0) - 20.0
		var base := 250.0 - x * 0.42 + slide * 0.5 + 6.0 + (i % 3) * 8.0
		_side_fir(ci, Vector2(x, base), 18.0 + (i * 7) % 12, lum)
	# the cable, the towers and the chairs
	var a := Vector2(-20, 210)
	var b := Vector2(SCREEN.x + 20, 40)
	ci.draw_line(a, b, OUTLINE, 1.0)
	for i in 3:
		var t := fposmod(i * 0.42 - _lift_t * 0.9, 1.2) - 0.1
		var top := a.lerp(b, t)
		ci.draw_rect(Rect2(top.x - 1, top.y, 3, 80), STEEL.darkened(0.2))
		ci.draw_rect(Rect2(top.x - 8, top.y - 2, 17, 2), STEEL)
	for i in 6:
		var t := fposmod(i * 0.19 - _lift_t * 0.9, 1.14)
		if absf(t - 0.5) < 0.05:
			continue
		_chair(ci, a.lerp(b, t), false)
	_chair(ci, a.lerp(b, 0.5), true)


func _side_fir(ci: CanvasItem, foot: Vector2, height: float, lum: float) -> void:
	var dark: Color = FIR[0] * Color(lum, lum, lum)
	var mid: Color = FIR[2] * Color(lum, lum, lum)
	for k in 4:
		var y := foot.y - height * (0.2 + k * 0.22)
		var w := height * (0.42 - k * 0.09)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(foot.x - w, y + height * 0.24), Vector2(foot.x, y - height * 0.1), Vector2(foot.x + w, y + height * 0.24)]), dark if k % 2 == 0 else mid)
		ci.draw_line(Vector2(foot.x - w * 0.7, y + height * 0.2), Vector2(foot.x, y), SNOW * Color(lum, lum, lum), 1.0)
	ci.draw_rect(Rect2(foot.x - 1, foot.y - height * 0.2, 2, height * 0.2), Color("4a3020"))


## A chair hanging off the cable at [param grip]: with you on it (skis
## dangling, a little swing), or empty.
func _chair(ci: CanvasItem, grip: Vector2, you: bool) -> void:
	var swing := sin(_time * 1.6 + grip.x * 0.05) * 1.5
	var seat := grip + Vector2(swing, 22)
	ci.draw_line(grip, seat + Vector2(-4, -8), OUTLINE, 1.0)
	ci.draw_line(seat + Vector2(-4, -8), seat + Vector2(-4, 0), OUTLINE, 1.0)
	ci.draw_rect(Rect2(seat.x - 10, seat.y, 18, 3), Color("23567a"))
	ci.draw_rect(Rect2(seat.x - 10, seat.y - 9, 3, 10), Color("23567a"))
	ci.draw_line(seat + Vector2(-10, -12), seat + Vector2(8, -12), OUTLINE, 1.0) # the safety bar
	if not you:
		return
	# you: sitting, red jacket, poles across the lap, skis hanging
	var lean := sin(_time * 1.1) * 0.5
	ci.draw_rect(Rect2(seat.x - 6, seat.y - 10, 7, 10), JACKET)
	ci.draw_rect(Rect2(seat.x - 6, seat.y - 10, 7, 1), JACKET.lightened(0.3))
	ci.draw_circle(seat + Vector2(-2.5 + lean, -14), 3.5, Color("e0ac7e"))
	ci.draw_rect(Rect2(seat.x - 6 + lean, seat.y - 18, 7, 3), Color("2a6a4a")) # a wool hat
	ci.draw_rect(Rect2(seat.x - 1, seat.y + 1, 7, 3), Color("3b4660"))
	ci.draw_rect(Rect2(seat.x + 5, seat.y + 3, 3, 7), Color("3b4660"))
	ci.draw_line(seat + Vector2(-2, 11), seat + Vector2(18, 7 + swing * 0.5), SKI_COL, 2.0)
	ci.draw_line(seat + Vector2(-10, -3), seat + Vector2(12, -6), STEEL, 1.0)


func _draw_lift_card(ci: CanvasItem) -> void:
	var r := Rect2(16, SCREEN.y - 74, SCREEN.x - 32, 58)
	UI.panel(ci, r)
	UI.outlined(ci, r.position + Vector2(10, 14), "Eagle chair, up to the top of the ridge", UI.GOLD, 10)
	var lines := UI.wrap_lines(LIFT_NOTES[_lift_note], r.size.x - 20, 9)
	for i in mini(lines.size(), 3):
		UI.ink(ci, r.position + Vector2(10, 27 + i * 11), lines[i], UI.INK, 9)
	UI.bar(ci, Rect2(r.end.x - 90, r.position.y + 8, 80, 5), _lift_t, UI.GOOD, UI.GOOD_DARK)
	UI.keys(ci, Vector2(r.end.x - 10, r.end.y - 6), "[%s] Hurry up" % _button("E", "A"), UI.INK_SOFT, 9, HORIZONTAL_ALIGNMENT_RIGHT)


## The top: pick a run.
func _draw_top_card(ci: CanvasItem) -> void:
	var r := Rect2(70, 34, SCREEN.x - 140, 194)
	UI.panel(ci, r)
	UI.outlined(ci, Vector2(r.get_center().x, r.position.y + 18), "Top of Eagle: pick a way down", UI.GOLD, 11, -1, HORIZONTAL_ALIGNMENT_CENTER)
	var y := r.position.y + 30
	for i in SkiState.RUNS.size():
		var run: Dictionary = SkiState.RUNS[i]
		var row := Rect2(r.position.x + 8, y, r.size.x - 16, 44)
		if i == _chosen:
			ci.draw_rect(row, Color(1, 1, 1, 0.08))
			ci.draw_rect(row, UI.GOLD, false, 1.0)
		# the trail-map sign: a green circle, a blue square or a black diamond
		var at := row.position + Vector2(12, 13)
		match str(run.id):
			"green":
				ci.draw_circle(at, 5.0, OUTLINE)
				ci.draw_circle(at, 4.0, run.color)
			"blue":
				ci.draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), OUTLINE)
				ci.draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), run.color)
			_:
				ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(6, 0), at + Vector2(0, 6), at + Vector2(-6, 0)]), Color("101014"))
				ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4), at + Vector2(4, 0), at + Vector2(0, 4), at + Vector2(-4, 0)]), Color("3a3a44"))
		UI.ink(ci, row.position + Vector2(24, 15), run.name, UI.CREAM if i == _chosen else UI.INK, 10)
		HUD.medal(ci, Vector2(row.end.x - 10, row.position.y + 12), medal_for(run.id))
		var best := best_for(run.id)
		if best > 0:
			UI.ink(ci, Vector2(row.end.x - 20, row.position.y + 15), "best %d" % best, UI.INK_SOFT, 9, -1, HORIZONTAL_ALIGNMENT_RIGHT)
		var blurb := UI.wrap_lines(run.blurb, row.size.x - 30, 8)
		for k in mini(blurb.size(), 2):
			UI.ink(ci, row.position + Vector2(24, 27 + k * 9), blurb[k], UI.INK_SOFT, 8)
		y += 48
	var keys := "[%s] Ski it    [%s] Ride back down" % [_button("E", "A"), _button("Esc", "B")]
	UI.keys(ci, Vector2(r.get_center().x, r.end.y - 8), keys, UI.INK_SOFT, 10, HORIZONTAL_ALIGNMENT_CENTER)


# ------------------------------------------------- the run (seen from above)

## Hill meters to screen pixels.
func _to_screen(p: Vector2) -> Vector2:
	return SKIER_AT + (p - _cam) * PX


## Where the skier stands on screen (matches trees, obstacles and tracks).
func _skier_screen() -> Vector2:
	if state == null:
		return SKIER_AT
	return _to_screen(Vector2(state.x, state.y))


func _draw_hill(ci: CanvasItem) -> void:
	var lum: float = clampf(_pal.lum, 0.55, 1.0)
	var tint := Color(lum, lum, lum * 1.03)
	ci.draw_rect(Rect2(Vector2.ZERO, SCREEN), SNOW_DEEP * tint)
	# the groomed run, row by row, with corduroy and soft edges
	var top_m := _cam.y - SKIER_AT.y / PX
	for sy in range(0, int(SCREEN.y), 3):
		var wy := top_m + sy / PX
		var c := state.center(wy)
		var hw := state.half_width(wy)
		var x0 := _to_screen(Vector2(c - hw, wy)).x
		var x1 := _to_screen(Vector2(c + hw, wy)).x
		ci.draw_rect(Rect2(x0, sy, x1 - x0, 3), SNOW * tint)
		ci.draw_rect(Rect2(x0 - 2, sy, 2, 3), SNOW_SHADE * tint)
		ci.draw_rect(Rect2(x1, sy, 2, 3), SNOW_SHADE * tint)
	# corduroy from the groomer: faint lines down the run
	for k in range(-8, 9):
		var pts := PackedVector2Array()
		for sy in range(0, int(SCREEN.y) + 9, 9):
			var wy := top_m + sy / PX
			pts.append(Vector2(_to_screen(Vector2(state.center(wy) + k * 2.5, wy)).x, sy))
		ci.draw_polyline(pts, Color(SNOW_SHADE.r, SNOW_SHADE.g, SNOW_SHADE.b, 0.35) * tint, 1.0)
	# the base area and the lodge's sundeck at the bottom of the run
	var bottom := _to_screen(Vector2(state.center(state.run.length), state.run.length + 6.0))
	if bottom.y < SCREEN.y + 60:
		ci.draw_rect(Rect2(bottom.x - 70, bottom.y, 140, 30), Color("5a3a26"))
		ci.draw_rect(Rect2(bottom.x - 74, bottom.y + 10, 148, 40), Color("3a5640"))
		ci.draw_rect(Rect2(bottom.x - 74, bottom.y + 10, 148, 3), Color("658a64"))
		UI.outlined(ci, Vector2(bottom.x, bottom.y + 26), "BADGER PASS", UI.CREAM, 9, -1, HORIZONTAL_ALIGNMENT_CENTER)
	# ski tracks behind you
	_draw_tracks(ci)
	# the forest along both sides
	_draw_edge_woods(ci, top_m, lum)
	# what's on the run, back to front
	var on_screen: Array[Dictionary] = []
	for t in state.things:
		var p := _to_screen(Vector2(t.x, t.y))
		if p.y > -40 and p.y < SCREEN.y + 40:
			on_screen.append(t)
	for t in on_screen:
		if t.kind == "roller" or t.kind == "slow_zone":
			_draw_thing(ci, t, lum)
	_draw_lift_line(ci, lum)
	on_screen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.y < b.y)
	var drew_you := false
	for t in on_screen:
		if t.kind == "roller" or t.kind == "slow_zone":
			continue
		if not drew_you and float(t.y) > state.y:
			_draw_skier(ci)
			drew_you = true
		_draw_thing(ci, t, lum)
	if not drew_you:
		_draw_skier(ci)


func _draw_tracks(ci: CanvasItem) -> void:
	var n := state.tracks.size()
	if n < 2:
		return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in n:
		var p := _to_screen(state.tracks[i])
		if p.y < -10:
			continue
		left.append(p + Vector2(-1.5, 0))
		right.append(p + Vector2(1.5, 0))
	var skier := _skier_screen()
	left.append(skier + Vector2(-1.5, 0))
	right.append(skier + Vector2(1.5, 0))
	if left.size() >= 2:
		ci.draw_polyline(left, Color("b8c8d8"), 1.0)
		ci.draw_polyline(right, Color("b8c8d8"), 1.0)


## Red fir and lodgepole crowding the edges of the run, seen from above.
func _draw_edge_woods(ci: CanvasItem, top_m: float, lum: float) -> void:
	var first := int(floor(top_m / 3.0)) - 2
	var last := int(ceil((top_m + SCREEN.y / PX) / 3.0)) + 3
	for row in range(first, last):
		var wy := row * 3.0
		if wy > state.run.length - SkiState.RUNOUT + 10.0:
			break
		for side: int in [-1, 1]:
			for k in 6:
				var h := _hash(row * 13 + k * 7 + (side + 1) * 1001)
				var off := state.half_width(wy) + 3.0 + k * 3.5 + h * 2.0
				var p := _to_screen(Vector2(state.center(wy) + side * off, wy + h * 2.0))
				if p.x < -20 or p.x > SCREEN.x + 20:
					continue
				_top_fir(ci, p, 7.0 + h * 5.0, lum, row * 31 + k)


## A fir from above: a dark star of boughs with snow on the upper-left side
## and its shadow off to the lower right.
func _top_fir(ci: CanvasItem, at: Vector2, r: float, lum: float, seed_value: int) -> void:
	at = at.round()
	var t := Color(lum, lum, lum)
	ci.draw_circle(at + Vector2(r * 0.5, r * 0.6), r * 0.95, Color(0.3, 0.38, 0.5, 0.28))
	ci.draw_circle(at, r, FIR[0] * t)
	var pts := PackedVector2Array()
	for i in 16:
		var a := i * TAU / 16.0
		var rr := r * (1.0 if i % 2 == 0 else 0.72) * (0.92 + _hash(seed_value + i) * 0.16)
		pts.append(at + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, FIR[1] * t)
	ci.draw_circle(at + Vector2(-1, -1), r * 0.6, FIR[2] * t)
	# snow caught on the upper-left boughs
	var cap := PackedVector2Array()
	for i in 7:
		var a := PI * 0.95 + i * PI * 0.55 / 6.0
		cap.append(at + Vector2(cos(a), sin(a)) * r * (0.78 + _hash(seed_value * 3 + i) * 0.2))
	for i in 4:
		var a := PI * 1.5 - i * PI * 0.55 / 3.0
		cap.append(at + Vector2(-1, -1) + Vector2(cos(a), sin(a)) * r * 0.35)
	ci.draw_colored_polygon(cap, SNOW * t)


## The Eagle chair's cable and chairs overhead, down the left side of the
## blue run (the towers are things on the hill).
func _draw_lift_line(ci: CanvasItem, _lum: float) -> void:
	var towers: Array[Dictionary] = []
	for t in state.things:
		if t.kind == "tower":
			towers.append(t)
	if towers.size() < 2:
		return
	var top := _to_screen(Vector2(towers[0].x, towers[0].y))
	var bot := _to_screen(Vector2(towers[-1].x, towers[-1].y))
	for s: float in [-4.0, 4.0]:
		ci.draw_line(top + Vector2(s, -14), bot + Vector2(s, -14), Color(0.1, 0.1, 0.12, 0.8), 1.0)
		# the cable's shadow on the snow
		ci.draw_line(top + Vector2(s + 6, 4), bot + Vector2(s + 6, 4), Color(0.3, 0.38, 0.5, 0.18), 1.0)
	# chairs going up the right-hand cable, coming down empty on the left
	for i in 12:
		var f := fposmod(i / 12.0 + (_time * 0.03 if i % 2 == 0 else -_time * 0.03), 1.0)
		var p := bot.lerp(top, f) + Vector2(4.0 if i % 2 == 0 else -4.0, -12)
		if p.y < -10 or p.y > SCREEN.y + 10:
			continue
		ci.draw_rect(Rect2(p.x - 4, p.y, 8, 3), Color("23567a"))
		ci.draw_rect(Rect2(p.x - 4, p.y, 8, 1), Color("3a86a8"))


func _draw_thing(ci: CanvasItem, t: Dictionary, lum: float) -> void:
	var p := _to_screen(Vector2(t.x, t.y)).round()
	match str(t.kind):
		"tree":
			_top_fir(ci, p, float(t.r) * PX * 1.3, lum, int(t.seed) % 997)
		"tower":
			ci.draw_rect(Rect2(p.x + 2, p.y - 1, 14, 4), Color(0.3, 0.38, 0.5, 0.25))
			ci.draw_rect(Rect2(p.x - 3, p.y - 3, 6, 6), Color("e8c040"))
			ci.draw_rect(Rect2(p.x - 3, p.y - 3, 6, 6), OUTLINE, false, 1.0)
			ci.draw_rect(Rect2(p.x - 1, p.y - 14, 3, 12), STEEL)
			ci.draw_rect(Rect2(p.x - 8, p.y - 16, 17, 3), STEEL.lightened(0.2))
		"roller":
			# a soft mound: lit on its uphill side, shadowed below
			var w := float(t.r) * PX
			var lit := PackedVector2Array()
			var shade := PackedVector2Array()
			for i in 13:
				var a := PI + i * PI / 12.0
				lit.append(p + Vector2(cos(a) * w, sin(a) * 4.0))
				shade.append(p + Vector2(cos(a) * w, -sin(a) * 4.0 + 1.0))
			ci.draw_colored_polygon(shade, SNOW_SHADE)
			ci.draw_colored_polygon(lit, Color("f5eee0"))
		"slow_zone":
			var hw := state.half_width(t.y) * PX
			for s: float in [-1.0, 1.0]:
				for k in 5:
					var q := p + Vector2(s * (hw - 6), -60 + k * 30)
					ci.draw_rect(Rect2(q.x - 1, q.y - 8, 2, 9), Color("e07a20"))
					ci.draw_rect(Rect2(q.x - 3, q.y - 9, 6, 3), Color("e07a20"))
			var sign := p + Vector2(-hw + 2, -70)
			ci.draw_rect(Rect2(sign.x, sign.y, 28, 11), Color("e8c040"))
			ci.draw_rect(Rect2(sign.x, sign.y, 28, 11), OUTLINE, false, 1.0)
			UI.ink(ci, sign + Vector2(14, 9), "SLOW", Color("1a1a1a"), 8, -1, HORIZONTAL_ALIGNMENT_CENTER)
		"skier":
			var dir := Vector2(cos(float(t.phase)) * 0.8, 1.0).normalized()
			var cols := [Color("3a8a4a"), Color("8a3ab0"), Color("e8c040"), Color("2a8ab0"), Color("e07a20"), Color("c8402a")]
			_figure(ci, p, dir, cols[int(t.look) % cols.size()], Color("444a52"), false)
		"kid":
			# a ski school kid in a bright bib, snowplowing
			var wob := sin(_time * 3.0 + float(t.k)) * 1.0
			_figure(ci, p + Vector2(wob, 0), Vector2(0, 1), Color("f08a30"), Color("c8402a"), true, 0.75)


## A skier from above at [param at], heading [param dir] down the hill.
func _figure(ci: CanvasItem, at: Vector2, dir: Vector2, jacket: Color, skis: Color, plow := false, size := 1.0) -> void:
	var side := Vector2(dir.y, -dir.x)
	var ski := 6.0 * size
	ci.draw_circle(at + Vector2(3, 3), 3.5 * size, Color(0.3, 0.38, 0.5, 0.3))
	for s: float in [-1.0, 1.0]:
		var base := at + side * s * 1.5 * size
		var d := dir
		if plow:
			d = (dir + side * -s * 0.5).normalized()
		ci.draw_line(base - d * ski * 0.5, base + d * ski * 0.6, skis, 1.0)
	ci.draw_circle(at, 2.5 * size, jacket)
	ci.draw_circle(at - dir * 0.5 * size, 1.6 * size, Color("e0ac7e"))


func _draw_skier(ci: CanvasItem) -> void:
	var at := _skier_screen()
	if state.status == SkiState.Status.TUMBLE:
		# sprawled in the snow, skis every which way
		ci.draw_circle(at + Vector2(2, 3), 6.0, Color(0.3, 0.38, 0.5, 0.3))
		ci.draw_line(at + Vector2(-6, -2), at + Vector2(5, 4), SKI_COL, 2.0)
		ci.draw_line(at + Vector2(-3, 5), at + Vector2(6, -4), SKI_COL, 2.0)
		ci.draw_circle(at, 3.5, JACKET)
		ci.draw_circle(at + Vector2(-3, -2), 2.2, Color("e0ac7e"))
		ci.draw_circle(at + Vector2(1, 1), 4.0, Color(1, 1, 1, 0.6))
		return
	var dir := state.heading()
	var side := Vector2(dir.y, -dir.x)
	var lift := 3.0 if state.air > 0.0 else 0.0
	ci.draw_circle(at + Vector2(3, 4 + lift * 2.0), 5.0, Color(0.3, 0.38, 0.5, 0.3))
	at -= Vector2(0, lift)
	for s: float in [-1.0, 1.0]:
		var base := at + side * s * 2.0
		var d := dir
		if state.plowing:
			d = (dir + side * -s * 0.45).normalized()
		ci.draw_line(base - d * 6.0, base + d * 8.0, OUTLINE, 3.0)
		ci.draw_line(base - d * 6.0, base + d * 8.0, SKI_COL, 1.0)
		ci.draw_line(base + d * 7.0, base + d * 8.0, Color("e8c040"), 1.0)
	# poles, planted on the inside of a turn
	var inside := side * signf(state.angle) * -1.0 if absf(state.angle) > 0.2 else Vector2.ZERO
	for s: float in [-1.0, 1.0]:
		ci.draw_line(at + side * s * 3.5, at + side * s * 6.0 + dir * 4.0 + inside * 2.0, STEEL, 1.0)
	var crouch := 0.8 if state.tucked else 1.0
	ci.draw_circle(at, 4.0 * crouch, OUTLINE)
	ci.draw_circle(at, 3.3 * crouch, JACKET)
	ci.draw_circle(at - Vector2(1, 1), 1.4, JACKET.lightened(0.35))
	ci.draw_circle(at - dir * 0.6, 2.2, Color("2a6a4a")) # the wool hat
	ci.draw_circle(at - dir * 0.6 + Vector2(-0.6, -0.6), 0.8, Color("6aa07a"))


func _draw_ski_hud(ci: CanvasItem) -> void:
	# the run, top left: its sign, and how far down you are
	var r := Rect2(8, 8, 150, 30)
	UI.panel(ci, r)
	UI.ink(ci, r.position + Vector2(8, 13), state.run.short + " run, Eagle", UI.CREAM, 10)
	UI.bar(ci, Rect2(r.position.x + 8, r.position.y + 19, r.size.x - 16, 5), state.progress(), state.run.color.lightened(0.2), state.run.color)
	# score, flow and speed, top right
	var s := Rect2(SCREEN.x - 118, 8, 110, 30)
	UI.panel(ci, s)
	UI.ink(ci, s.position + Vector2(8, 13), "%d" % state.score, UI.GOLD, 11)
	UI.ink(ci, Vector2(s.end.x - 8, s.position.y + 13), "Flow x%d" % state.flow, UI.GOOD_DARK if state.flow > 1 else UI.INK_SOFT, 10, -1, HORIZONTAL_ALIGNMENT_RIGHT)
	var mph := state.speed * 2.237
	UI.ink(ci, s.position + Vector2(8, 25), "%d mph" % roundi(mph), UI.INK_SOFT, 9)
	if state.in_slow_zone():
		UI.ink(ci, Vector2(s.end.x - 8, s.position.y + 25), "SLOW ZONE", UI.WARN, 9, -1, HORIZONTAL_ALIGNMENT_RIGHT)
	# how to ski, for the first few seconds
	var alpha := clampf(1.0 - (_hint_age - 6.0) / 1.0, 0.0, 1.0) if runs == 0 else clampf(1.0 - (_hint_age - 2.5), 0.0, 1.0)
	var hint := "[%s][%s] Turn    [%s] Tuck    [%s] Slow" % [_button("Left", "Left"), _button("Right", "Right"), _button("Up", "Up"), _button("Down", "Down")]
	HUD.hint(ci, hint, SCREEN.y - 26, alpha)


func _draw_speech(ci: CanvasItem) -> void:
	if _speech.text == "" or _speech.age > 1.8:
		return
	var a := clampf(2.0 - _speech.age * 1.1, 0.0, 1.0)
	var w := UI.text_width(_speech.text, 9) + 12
	var anchor := _skier_screen() if _phase in [Phase.SKI, Phase.RESULT] else SKIER_AT
	var x := clampf(anchor.x - w / 2.0, 4.0, SCREEN.x - w - 4.0)
	var r := Rect2(x, anchor.y + 22, w, 15)
	UI.panel(ci, r, UI.PAPER, true, a)
	UI.ink(ci, Vector2(r.get_center().x, r.position.y + 11), _speech.text, UI.CREAM, 9, -1, HORIZONTAL_ALIGNMENT_CENTER, a)


## A steady pseudo-random 0..1 for [param n] (the woods don't flicker).
static func _hash(n: int) -> float:
	var h := (n * 374761393 + 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h % 10007) / 10007.0
