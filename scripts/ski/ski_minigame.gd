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
var _hill_tex: Texture2D
## The park's own pictures and painted skiers, made once (see _plant, _sheet).
var _art := {}
## Cards and words sit above the palette snap, so they stay crisp.
var _hud: Control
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
	_hud = Control.new()
	UiScale.fit(_hud)
	UiText.keep_plain(_hud)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hud.draw.connect(_draw_hud)
	add_child(_hud)
	if _seed >= 0:
		_rng.seed = _seed
	else:
		_rng.randomize()
	_start_minutes = GameClock.minutes
	_pal = ClimbSky.palette(GameClock.minutes / 60.0)
	_sky_tex = MiniArt.texture(_paint_distance())
	_hill_tex = MiniArt.texture(_paint_slope())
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
	_hud.queue_redraw()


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


## Everything said and counted, over the picture.
func _draw_hud() -> void:
	var ci := _hud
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


# ------------------------------------------------------------- the painting

## The sky for the hour, the Clark Range white on top and the red fir forest
## between here and there, at full size.
func _paint_distance() -> Image:
	var im := MiniArt.sky(_pal)
	var air := (_pal.low as Color).lerp(_pal.mid, 0.45)
	var rock := ClimbProps._lit(Color("6a6f8a"), _pal).lerp(air, 0.45)
	var rock_dk := rock.darkened(0.14)
	var white := ClimbProps._lit(Color("d6f1ee"), _pal).lerp(air, 0.2)
	for x in 960:
		var i := x / 40.0
		var top := 240.0 - absf(sin(i * 1.7)) * 52.0 - absf(sin(i * 0.6)) * 28.0 + (ClimbPaint.smooth_noise(x * 0.06, 0.0, 3) - 0.5) * 14.0
		var cap := 18.0 + ClimbPaint.smooth_noise(x * 0.11, 2.0, 7) * 26.0
		for y in range(int(top), 340):
			var d := y - top
			var face := ClimbPaint.smooth_noise((x + y * 0.7) * 0.05, y * 0.015, 11)
			var c := rock_dk if face < 0.42 else rock
			if d < cap and (d < cap * 0.5 or ClimbPaint.dither(x, y, 1.0 - d / cap)) and face > 0.3:
				c = white
			im.set_pixel(x, y, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for row in 3:
		var base := 306 + row * 22
		var x := rng.randi_range(-10, 10)
		while x < 970:
			MiniArt.far_pine(im, x, base + rng.randi_range(-6, 8), rng.randi_range(34, 60) + row * 6, rng, _pal, 0.45 - row * 0.12, true)
			x += rng.randi_range(12, 26)
		ClimbPaint.rect(im, 0, base, 960, 540 - base, ClimbProps._lit(Color("1f3a2c"), _pal).lerp(air, 0.45 - row * 0.12))
	return im


## The snow slope under the chair, rising to the right (menu y = 250 - 0.42x).
func _paint_slope() -> Image:
	var im := Image.create_empty(960, 540, false, Image.FORMAT_RGBA8)
	var snow := ClimbProps._lit(SNOW, _pal)
	var shade := ClimbProps._lit(SNOW_SHADE, _pal)
	var deep := ClimbProps._lit(Color("a9bccd"), _pal)
	for x in 960:
		var top := 500.0 - x * 0.42 + sin(x / 38.0) * 5.0 + (ClimbPaint.smooth_noise(x * 0.04, 0.0, 9) - 0.5) * 10.0
		for y in range(maxi(int(top), 0), 540):
			var d := y - top
			var n := ClimbPaint.smooth_noise((x * 0.9 + y * 0.4) * 0.018, (y + x * 0.42) * 0.07, 21)
			var c := snow
			if d < 1.5:
				c = deep
			elif n < 0.36 or (n < 0.42 and ClimbPaint.dither(x, y, 0.5)):
				c = shade
			elif ClimbPaint.noise(x, y, 17) > 0.996:
				c = deep
			im.set_pixel(x, y, c)
	return im


## A park sprite as it is (the hill tints it for the hour as it draws).
func _plant(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = MiniArt.texture(MiniArt.sprite(path))
	return _art[path]


## A park sprite in the light of the hour, for the ride up.
func _lit_plant(path: String) -> Texture2D:
	var key := "lit:" + path
	if not _art.has(key):
		_art[key] = MiniArt.texture(MiniArt.lit(MiniArt.sprite(path), _pal))
	return _art[key]


static func _fir_path(name: String) -> String:
	return "ahwahnee/seasons/tree_%s_winter.png" % name


## Draws [param tex] with the middle of its foot at [param at].
func _stand(ci: CanvasItem, tex: Texture2D, at: Vector2, tint := Color.WHITE) -> void:
	var size := tex.get_size()
	ci.draw_texture(tex, ((at - Vector2(size.x / 2.0, size.y - 1.0)) * 2.0).round() / 2.0, tint)


# ------------------------------------------------ the ride up (from the side)

## The Eagle chair from the side: the sky for the hour, the far ridge, the
## hill rising to the right under its firs, the cable and the chairs, and you
## on one of them.
func _draw_lift(ci: CanvasItem) -> void:
	ci.draw_texture_rect(_sky_tex, Rect2(Vector2.ZERO, SCREEN), false)
	var slide := _lift_t * 120.0
	ci.draw_texture_rect(_hill_tex, Rect2(Vector2(0, roundf(slide) * 0.5), SCREEN), false)
	# firs on the hill, scrolling down past as you rise
	var kinds := ["lodgepole_sapling_1", "hemlock_c", "lodgepole_sapling_2", "red_fir_c", "lodgepole_c"]
	var firs: Array[Vector3] = []
	for i in 14:
		var x := fposmod(i * 57.0 - slide * 1.6, SCREEN.x + 80.0) - 40.0
		firs.append(Vector3(x, 250.0 - x * 0.42 + slide * 0.5 + 8.0 + (i % 3) * 14.0, i % kinds.size()))
	firs.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.y < q.y)
	for f in firs:
		_stand(ci, _lit_plant(_fir_path(kinds[int(f.z)])), Vector2(f.x, f.y))
	# the cable, the towers and the chairs
	var a := Vector2(-20, 210)
	var b := Vector2(SCREEN.x + 20, 40)
	ci.draw_line(a, b, OUTLINE, 1.0)
	ci.draw_line(a - Vector2(0, 0.5), b - Vector2(0, 0.5), STEEL, 0.5)
	for i in 3:
		var t := fposmod(i * 0.42 - _lift_t * 0.9, 1.2) - 0.1
		var top := ((a.lerp(b, t)) * 2.0).round() / 2.0
		MiniArt.box(ci, Rect2(top.x - 1.5, top.y, 3, 90), STEEL.darkened(0.2), OUTLINE)
		ci.draw_rect(Rect2(top.x - 1, top.y, 0.5, 90), STEEL.lightened(0.25))
		for k in 8:
			ci.draw_rect(Rect2(top.x - 0.5, top.y + 6 + k * 10, 1.5, 0.5), OUTLINE)
		MiniArt.box(ci, Rect2(top.x - 9, top.y - 2.5, 18, 2.5), STEEL, OUTLINE)
		for wx: float in [-7.0, -2.0, 3.0]:
			MiniArt.box(ci, Rect2(top.x + wx, top.y - 1, 3, 2), Color("23567a"), OUTLINE)
	for i in 6:
		var t := fposmod(i * 0.19 - _lift_t * 0.9, 1.14)
		if absf(t - 0.5) < 0.05:
			continue
		_chair(ci, a.lerp(b, t), false)
	_chair(ci, a.lerp(b, 0.5), true)


## A chair hanging off the cable at [param grip]: with you on it (skis
## dangling, a little swing), or empty.
func _chair(ci: CanvasItem, grip: Vector2, you: bool) -> void:
	grip = (grip * 2.0).round() / 2.0
	var swing := roundf(sin(_time * 1.6 + grip.x * 0.05) * 3.0) / 2.0
	var seat := grip + Vector2(swing, 22)
	MiniArt.box(ci, Rect2(grip.x - 2, grip.y - 1, 4, 3), STEEL, OUTLINE)
	ci.draw_line(grip, seat + Vector2(-5, -9), OUTLINE, 1.5)
	ci.draw_line(grip, seat + Vector2(-5, -9), STEEL, 0.5)
	MiniArt.box(ci, Rect2(seat.x - 10.5, seat.y - 11, 3, 12), Color("23567a"), OUTLINE)
	ci.draw_rect(Rect2(seat.x - 10, seat.y - 10.5, 0.5, 11), Color("3a86a8"))
	if you:
		var sheet := _sheet(-1)
		# you, in profile: the head and coat off your own sheet, legs out ahead
		var at := seat + Vector2(-11, -24.5)
		ci.draw_texture_rect_region(sheet, Rect2(at, Vector2(16, 17)), Rect2(0, 3 * 48, 32, 34))
		var legs := PlayerLook.look()
		var cloth := Color(str(legs.get("bottom", "3b4660")))
		MiniArt.box(ci, Rect2(seat.x - 4, seat.y - 8, 11, 4.5), cloth, OUTLINE)
		MiniArt.box(ci, Rect2(seat.x + 4.5, seat.y - 4, 4, 11), cloth.darkened(0.12), OUTLINE)
		ci.draw_rect(Rect2(seat.x - 3.5, seat.y - 7.5, 10, 0.5), cloth.lightened(0.3))
		MiniArt.box(ci, Rect2(seat.x + 4.5, seat.y + 6, 6, 3), Color("3a2a20"), OUTLINE)
		var tip := roundf(swing) * 0.5
		ci.draw_line(seat + Vector2(-4, 12), seat + Vector2(21, 8 + tip), OUTLINE, 2.5)
		ci.draw_line(seat + Vector2(-4, 12), seat + Vector2(21, 8 + tip), SKI_COL.lightened(0.15), 1.0)
		ci.draw_line(seat + Vector2(21, 8 + tip), seat + Vector2(23, 5 + tip), Color("e8c040"), 1.0)
		ci.draw_line(seat + Vector2(-8, -5), seat + Vector2(14, -9), OUTLINE, 1.5)
		ci.draw_line(seat + Vector2(-8, -5), seat + Vector2(14, -9), STEEL.lightened(0.3), 0.5)
	MiniArt.box(ci, Rect2(seat.x - 10, seat.y, 19, 3), Color("23567a"), OUTLINE)
	ci.draw_rect(Rect2(seat.x - 9.5, seat.y + 0.5, 18, 0.5), Color("3a86a8"))
	ci.draw_line(seat + Vector2(-10, -13), seat + Vector2(9, -13), OUTLINE, 1.5) # the safety bar
	ci.draw_line(seat + Vector2(-10, -13), seat + Vector2(9, -13), STEEL, 0.5)


func _draw_lift_card(ci: CanvasItem) -> void:
	var r := Rect2(16, SCREEN.y - 74, SCREEN.x - 32, 58)
	MiniArt.panel(ci, r)
	UI.ink(ci, r.position + Vector2(10, 14), "Eagle chair, up to the top of the ridge", UiInk.HEADING, 10)
	var lines := UI.wrap_lines(LIFT_NOTES[_lift_note], r.size.x - 20, 9)
	for i in mini(lines.size(), 3):
		UI.ink(ci, r.position + Vector2(10, 27 + i * 11), lines[i], UiInk.TEXT, 9)
	MiniArt.bar(ci, Rect2(r.end.x - 90, r.position.y + 8, 80, 5), _lift_t, UI.GOOD_DARK)
	UI.keys(ci, Vector2(r.end.x - 10, r.end.y - 6), "[%s] Hurry up" % _button("E", "A"), UiInk.DIM, 9, HORIZONTAL_ALIGNMENT_RIGHT)


## The top: pick a run.
func _draw_top_card(ci: CanvasItem) -> void:
	var r := Rect2(70, 34, SCREEN.x - 140, 194)
	MiniArt.panel(ci, r)
	UI.ink(ci, Vector2(r.get_center().x, r.position.y + 18), "Top of Eagle: pick a way down", UiInk.HEADING, 11, -1, HORIZONTAL_ALIGNMENT_CENTER)
	var y := r.position.y + 30
	for i in SkiState.RUNS.size():
		var run: Dictionary = SkiState.RUNS[i]
		var row := Rect2(r.position.x + 8, y, r.size.x - 16, 44)
		if i == _chosen:
			MiniArt.box(ci, row, UiInk.CARD, UiInk.OAK_SHADE)
		# the trail-map sign: a green circle, a blue square or a black diamond
		var at := row.position + Vector2(12, 13)
		match str(run.id):
			"green":
				ci.draw_circle(at, 5.0, OUTLINE)
				ci.draw_circle(at, 4.5, run.color)
				ci.draw_circle(at - Vector2(1.5, 1.5), 1.0, (run.color as Color).lightened(0.4))
			"blue":
				MiniArt.box(ci, Rect2(at - Vector2(4.5, 4.5), Vector2(9, 9)), run.color, OUTLINE)
				ci.draw_rect(Rect2(at - Vector2(4.5, 4.5), Vector2(9, 0.5)), (run.color as Color).lightened(0.4))
			_:
				ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(6, 0), at + Vector2(0, 6), at + Vector2(-6, 0)]), Color("101014"))
				ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -4), at + Vector2(4, 0), at + Vector2(0, 4), at + Vector2(-4, 0)]), Color("3a3a44"))
		UI.ink(ci, row.position + Vector2(24, 15), run.name, UiInk.HEADING if i == _chosen else UiInk.TEXT, 10)
		HUD.medal(ci, Vector2(row.end.x - 10, row.position.y + 12), medal_for(run.id))
		var best := best_for(run.id)
		if best > 0:
			UI.ink(ci, Vector2(row.end.x - 20, row.position.y + 15), "best %d" % best, UiInk.DIM, 9, -1, HORIZONTAL_ALIGNMENT_RIGHT)
		var blurb := UI.wrap_lines(run.blurb, row.size.x - 30, 8)
		for k in mini(blurb.size(), 2):
			UI.ink(ci, row.position + Vector2(24, 27 + k * 9), blurb[k], UiInk.DIM, 8)
		y += 48
	var keys := "[%s] Ski it    [%s] Ride back down" % [_button("E", "A"), _button("Esc", "B")]
	UI.keys(ci, Vector2(r.get_center().x, r.end.y - 8), keys, UiInk.TEXT, 10, HORIZONTAL_ALIGNMENT_CENTER)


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
	# the groomed run with soft edges, and corduroy from the groomer
	var top_m := _cam.y - SKIER_AT.y / PX
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for sy in range(-6, int(SCREEN.y) + 12, 6):
		var wy := top_m + sy / PX
		var c := state.center(wy)
		var hw := state.half_width(wy)
		left.append(Vector2(_to_screen(Vector2(c - hw, wy)).x, sy))
		right.append(Vector2(_to_screen(Vector2(c + hw, wy)).x, sy))
	var run_poly := left.duplicate()
	var back := right.duplicate()
	back.reverse()
	run_poly.append_array(back)
	ci.draw_colored_polygon(run_poly, SNOW * tint)
	for side: PackedVector2Array in [left, right]:
		ci.draw_polyline(side, SNOW_SHADE * tint, 2.0)
	for k in range(-10, 11):
		var pts := PackedVector2Array()
		for sy in range(0, int(SCREEN.y) + 9, 9):
			var wy := top_m + sy / PX
			pts.append(Vector2(_to_screen(Vector2(state.center(wy) + k * 2.0, wy)).x, sy))
		ci.draw_polyline(pts, Color(SNOW_SHADE.r, SNOW_SHADE.g, SNOW_SHADE.b, 0.45) * tint, 0.5)
	_draw_sparkle(ci, tint)
	# the base area and the lodge's sundeck at the bottom of the run
	var bottom := _to_screen(Vector2(state.center(state.run.length), state.run.length + 6.0))
	if bottom.y < SCREEN.y + 60:
		_stand(ci, _plant("badger_pass/seasons/badger_lodge_snow.png"), bottom + Vector2(0, 64), tint)
	# ski tracks behind you
	_draw_tracks(ci)
	# the forest along both sides
	_draw_edge_woods(ci, top_m, lum)
	# what's on the run, back to front
	var on_screen: Array[Dictionary] = []
	for t in state.things:
		var p := _to_screen(Vector2(t.x, t.y))
		if p.y > -40 and p.y < SCREEN.y + 60:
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


## Glints and little pocks in the snow, fixed to the hill.
func _draw_sparkle(ci: CanvasItem, tint: Color) -> void:
	var from := (_cam - SKIER_AT / PX) / 3.0
	for gy in range(int(floor(from.y)), int(floor(from.y)) + 17):
		for gx in range(int(floor(from.x)), int(floor(from.x)) + 28):
			var h := _hash(gx * 911 + gy * 3571)
			if h > 0.45:
				continue
			var p := _to_screen(Vector2(gx + _hash(gx * 37 + gy), gy + _hash(gy * 53 + gx)) * 3.0)
			p = (p * 2.0).round() / 2.0
			if h < 0.08:
				ci.draw_rect(Rect2(p, Vector2(0.5, 0.5)), Color.WHITE * tint)
				ci.draw_rect(Rect2(p + Vector2(0, 0.5), Vector2(0.5, 0.5)), SNOW_SHADE * tint)
			else:
				ci.draw_rect(Rect2(p, Vector2(1.5 if h < 0.2 else 0.5, 0.5)), SNOW_SHADE * tint)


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
		left.append(p + Vector2(-2.5, 0))
		right.append(p + Vector2(2.5, 0))
	var skier := _skier_screen()
	left.append(skier + Vector2(-2.5, 0))
	right.append(skier + Vector2(2.5, 0))
	if left.size() >= 2:
		for line: PackedVector2Array in [left, right]:
			ci.draw_polyline(line, Color("b8c8d8"), 1.0)
			ci.draw_polyline(Transform2D(0.0, Vector2(1.0, 0)) * line, Color("f5fafc"), 0.5)


## A soft oval of shade on the snow.
func _shade(ci: CanvasItem, at: Vector2, rx: float, ry: float) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		pts.append(at + Vector2(cos(i * TAU / 16.0) * rx, sin(i * TAU / 16.0) * ry))
	ci.draw_colored_polygon(pts, Color(0.3, 0.38, 0.5, 0.28))


## Red fir, hemlock and lodgepole crowding the edges of the run.
func _draw_edge_woods(ci: CanvasItem, top_m: float, lum: float) -> void:
	var first := int(floor(top_m / 3.0)) - 2
	var last := int(ceil((top_m + SCREEN.y / PX) / 3.0)) + 12
	var near := ["lodgepole_sapling_1", "lodgepole_sapling_2"]
	var deep := ["hemlock_c", "red_fir_c", "lodgepole_c", "lodgepole_sapling_1"]
	var tint := Color(lum, lum, lum)
	for row in range(first, last):
		var wy := row * 3.0
		if wy > state.run.length - SkiState.RUNOUT + 10.0:
			break
		for side: int in [-1, 1]:
			for k in range(5, -1, -1):
				var h := _hash(row * 13 + k * 7 + (side + 1) * 1001)
				var j := _hash(row * 101 + k * 31 + side * 7 + 5)
				if k > 0 and j < 0.3:
					continue # gaps, so the snow shows between them
				var off := state.half_width(wy) + 3.0 + k * 3.5 + h * 2.0 + (j - 0.6) * (4.0 if k > 0 else 0.0)
				var p := _to_screen(Vector2(state.center(wy) + side * off, wy + h * 3.0))
				if p.x < -30 or p.x > SCREEN.x + 30:
					continue
				var pick := int(j * 997.0)
				var kind: String = near[pick % near.size()] if k == 0 or h < 0.25 else deep[pick % deep.size()]
				_shade(ci, p + Vector2(6, 0), 10.0, 4.0)
				_stand(ci, _plant(_fir_path(kind)), p, tint)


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
	for s: float in [-9.0, 9.0]:
		ci.draw_line(top + Vector2(s, -37), bot + Vector2(s, -37), Color(0.1, 0.1, 0.12, 0.85), 0.5)
		# the cable's shadow on the snow
		ci.draw_line(top + Vector2(s + 8, 4), bot + Vector2(s + 8, 4), Color(0.3, 0.38, 0.5, 0.2), 1.0)
	# chairs going up the right-hand cable, coming down empty on the left
	for i in 12:
		var f := fposmod(i / 12.0 + (_time * 0.03 if i % 2 == 0 else -_time * 0.03), 1.0)
		var p := bot.lerp(top, f) + Vector2(9.0 if i % 2 == 0 else -9.0, -33)
		if p.y < -12 or p.y > SCREEN.y + 12:
			continue
		p = (p * 2.0).round() / 2.0
		ci.draw_rect(Rect2(p.x - 0.5, p.y - 4, 0.5, 6), OUTLINE)
		MiniArt.box(ci, Rect2(p.x - 5, p.y + 2, 10, 3), Color("23567a"), OUTLINE)
		ci.draw_rect(Rect2(p.x - 4.5, p.y + 2.5, 9, 0.5), Color("3a86a8"))


func _draw_thing(ci: CanvasItem, t: Dictionary, lum: float) -> void:
	var p := (_to_screen(Vector2(t.x, t.y)) * 2.0).round() / 2.0
	var tint := Color(lum, lum, lum)
	match str(t.kind):
		"tree":
			var kind := "lodgepole_sapling_2" if float(t.r) < 1.1 else "lodgepole_sapling_1"
			_shade(ci, p + Vector2(5, 1), 9.0, 3.5)
			_stand(ci, _plant(_fir_path(kind)), p + Vector2(0, 3), tint)
		"tower":
			_shade(ci, p + Vector2(10, 1), 12.0, 2.5)
			_stand(ci, _plant("badger_pass/lift_tower.png"), p + Vector2(0, 3), tint)
		"roller":
			# a soft mound: lit on its uphill side, shadowed below
			var w := float(t.r) * PX
			var lit := PackedVector2Array()
			var shade := PackedVector2Array()
			for i in 13:
				var a := PI + i * PI / 12.0
				lit.append(p + Vector2(cos(a) * w, sin(a) * 4.0))
				shade.append(p + Vector2(cos(a) * w, -sin(a) * 4.0 + 1.0))
			ci.draw_colored_polygon(shade, SNOW_SHADE * tint)
			ci.draw_colored_polygon(lit, Color("f5eee0") * tint)
			lit.remove_at(12)
			ci.draw_polyline(lit, Color.WHITE * tint, 0.5)
		"slow_zone":
			var hw := state.half_width(t.y) * PX
			for s: float in [-1.0, 1.0]:
				for k in 5:
					var q := p + Vector2(s * (hw - 6), -60 + k * 30)
					_shade(ci, q + Vector2(3, 0), 4.0, 1.5)
					MiniArt.box(ci, Rect2(q.x - 0.5, q.y - 10, 1.5, 10), Color("e07a20"), OUTLINE)
					var flag := Rect2(q.x + (1.0 if s < 0.0 else -6.5), q.y - 10, 6, 4)
					MiniArt.box(ci, flag, Color("e07a20"), OUTLINE)
					ci.draw_rect(Rect2(flag.position, Vector2(6, 0.5)), Color("f4a850"))
			var sign := p + Vector2(-hw + 2, -70)
			ci.draw_rect(Rect2(sign.x + 13, sign.y + 11, 2, 8), Color("5a3a22"))
			MiniArt.box(ci, Rect2(sign.x, sign.y, 28, 11), Color("e8c040"), OUTLINE)
			ci.draw_rect(Rect2(sign.x + 0.5, sign.y + 0.5, 27, 0.5), Color("f8e090"))
			UI.ink(ci, sign + Vector2(14, 9), "SLOW", Color("1a1a1a"), 8, -1, HORIZONTAL_ALIGNMENT_CENTER)
		"skier":
			var dir := Vector2(cos(float(t.phase)) * 0.8, 1.0).normalized()
			_skis(ci, p, dir, Color("444a52"), false)
			_figure(ci, _sheet(int(t.look) % JACKETS.size()), p, dir, tint)
		"kid":
			# a ski school kid in a bright bib, snowplowing
			var wob := roundf(sin(_time * 3.0 + float(t.k)) * 2.0) / 2.0
			var at := p + Vector2(wob, 0)
			_skis(ci, at, Vector2(0, 1), Color("c8402a"), true)
			_figure(ci, _sheet(KID), at, Vector2(0, 1), tint, 8)


## The other skiers' coats, and the ski school bib.
const JACKETS := ["3a8a4a", "6f5aa6", "d8a63b", "3a86a8", "d9772a", "b3362b"]
const KID := 6


## A walking sheet: yours for -1, else a painted skier in coat [param i].
func _sheet(i: int) -> Texture2D:
	if i < 0:
		return PlayerLook.sheet()
	var key := "skier%d" % i
	if not _art.has(key):
		var look := PlayerLook.look()
		look.erase("glasses")
		look.erase("beard")
		look.erase("top2")
		look["top_style"] = "jacket"
		look["top"] = JACKETS[i] if i < JACKETS.size() else "e07a20"
		look["hat"] = "beanie"
		look["hat_color"] = ["b3362b", "235679", "2c5c37", "6a6a70"][i % 4]
		look["skin"] = ["e0ac7e", "f0c8a0", "c8905e", "a8703f", "7e4c2a"][(i * 3 + 1) % 5]
		look["hair"] = ["5a3a22", "1a1410", "d8b060", "8a4a2a"][i % 4]
		_art[key] = ImageTexture.create_from_image(FigurePainter.paint(look))
	return _art[key]


## A skier off [param sheet] with their feet at [param at], turned the way
## they're heading. [param short] takes rows out of the legs (a kid, a tuck).
func _figure(ci: CanvasItem, sheet: Texture2D, at: Vector2, dir: Vector2, tint: Color, short := 0, crouch := 0) -> void:
	var row := 3 if dir.x > 0.45 else (2 if dir.x < -0.45 else 0)
	var top := ((at + Vector2(-8, -23)) * 2.0).round() / 2.0
	var cut := short + crouch
	# the legs first, so a crouched coat comes down over them
	var legs := 14 - cut
	ci.draw_texture_rect_region(sheet, Rect2(top + Vector2(0, (34 + cut) * 0.5), Vector2(16, legs * 0.5)), Rect2(0, row * 48 + 34 + cut, 32, legs), tint)
	ci.draw_texture_rect_region(sheet, Rect2(top + Vector2(0, cut * 0.5), Vector2(16, 17)), Rect2(0, row * 48, 32, 34), tint)


## Two skis under the feet, pointing downhill (tips together in a plow).
func _skis(ci: CanvasItem, at: Vector2, dir: Vector2, color: Color, plow: bool) -> void:
	var side := Vector2(dir.y, -dir.x)
	_shade(ci, at + Vector2(3, 1), 7.0, 3.0)
	for s: float in [-1.0, 1.0]:
		var base := at + side * s * 3.0
		var d := dir
		if plow:
			d = (dir + side * -s * 0.45).normalized()
		var tail := base - d * 7.0
		var tip := base + d * 10.0
		ci.draw_line(tail, tip, OUTLINE, 2.5)
		ci.draw_line(tail, tip, color, 1.5)
		ci.draw_line(tail, tip, color.lightened(0.35), 0.5)
		ci.draw_line(base + d * 8.5, tip, Color("e8c040"), 1.5)


func _draw_skier(ci: CanvasItem) -> void:
	var at := (_skier_screen() * 2.0).round() / 2.0
	var sheet := _sheet(-1)
	if state.status == SkiState.Status.TUMBLE:
		# sprawled in the snow, skis every which way
		_shade(ci, at + Vector2(2, 3), 13.0, 6.0)
		for pair: Array in [[Vector2(-12, -4), Vector2(10, 8)], [Vector2(-6, 10), Vector2(12, -8)]]:
			ci.draw_line(at + pair[0], at + pair[1], OUTLINE, 2.5)
			ci.draw_line(at + pair[0], at + pair[1], SKI_COL.lightened(0.15), 1.0)
		ci.draw_set_transform(at, PI / 2.0, Vector2.ONE)
		ci.draw_texture_rect_region(sheet, Rect2(-8, -12, 16, 24), Rect2(0, 0, 32, 48))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for k in 9:
			var q := at + Vector2(_hash(k * 17) * 26.0 - 13.0, _hash(k * 29) * 14.0 - 4.0)
			ci.draw_rect(Rect2((q * 2.0).round() / 2.0, Vector2(2.0 - k % 2, 1.5)), Color("f5fafc"))
		return
	var dir := state.heading()
	var side := Vector2(dir.y, -dir.x)
	var lift := 6.0 if state.air > 0.0 else 0.0
	if lift > 0.0:
		_shade(ci, at + Vector2(4, 8), 8.0, 3.5)
	at -= Vector2(0, lift)
	_skis(ci, at, dir, SKI_COL, state.plowing)
	_figure(ci, sheet, at, dir, Color.WHITE, 0, 5 if state.tucked else 0)
	# poles, planted on the inside of a turn
	var inside := side * signf(state.angle) * -1.0 if absf(state.angle) > 0.2 else Vector2.ZERO
	for s: float in [-1.0, 1.0]:
		var hand := at + Vector2(s * 7.0, -8.0 + (2.5 if state.tucked else 0.0))
		var point := at + Vector2(s * 12.0, 3.0) - dir * 4.0 + inside * 3.0
		ci.draw_line(hand, point, OUTLINE, 1.5)
		ci.draw_line(hand, point, STEEL.lightened(0.3), 0.5)
		ci.draw_rect(Rect2(point - Vector2(1.5, 1.5), Vector2(3, 0.5)), OUTLINE)


func _draw_ski_hud(ci: CanvasItem) -> void:
	# the run, top left: its sign, and how far down you are
	var r := Rect2(8, 8, 150, 30)
	MiniArt.panel(ci, r)
	UI.ink(ci, r.position + Vector2(8, 13), state.run.short + " run, Eagle", UiInk.HEADING, 10)
	MiniArt.bar(ci, Rect2(r.position.x + 8, r.position.y + 19, r.size.x - 16, 5), state.progress(), state.run.color)
	# score, flow and speed, top right
	var s := Rect2(SCREEN.x - 118, 8, 110, 30)
	MiniArt.panel(ci, s)
	UI.ink(ci, s.position + Vector2(8, 13), "%d" % state.score, UiInk.HEADING, 11)
	UI.ink(ci, Vector2(s.end.x - 8, s.position.y + 13), "Flow x%d" % state.flow, UiInk.GOOD if state.flow > 1 else UiInk.DIM, 10, -1, HORIZONTAL_ALIGNMENT_RIGHT)
	var mph := state.speed * 2.237
	UI.ink(ci, s.position + Vector2(8, 25), "%d mph" % roundi(mph), UiInk.DIM, 9)
	if state.in_slow_zone():
		UI.ink(ci, Vector2(s.end.x - 8, s.position.y + 25), "SLOW ZONE", UiInk.SHORT, 9, -1, HORIZONTAL_ALIGNMENT_RIGHT)
	# how to ski, for the first few seconds
	var alpha := clampf(1.0 - (_hint_age - 6.0) / 1.0, 0.0, 1.0) if runs == 0 else clampf(1.0 - (_hint_age - 2.5), 0.0, 1.0)
	var hint := "[%s][%s] Turn    [%s] Tuck    [%s] Slow" % [_button("Left", "Left"), _button("Right", "Right"), _button("Up", "Up"), _button("Down", "Down")]
	HUD.hint(ci, hint, SCREEN.y - 26, alpha)


func _draw_speech(ci: CanvasItem) -> void:
	if _speech.text == "" or _speech.age > 1.8:
		return
	var anchor := _skier_screen() if _phase in [Phase.SKI, Phase.RESULT] else SKIER_AT
	MiniArt.bubble(ci, anchor - Vector2(0, 28), _speech.text, SCREEN.x, 44.0)


## A steady pseudo-random 0..1 for [param n] (the woods don't flicker).
static func _hash(n: int) -> float:
	var h := (n * 374761393 + 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h % 10007) / 10007.0
