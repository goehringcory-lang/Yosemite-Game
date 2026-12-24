class_name SlacklineMinigame
extends CanvasLayer
## The Camp 4 slacklines, seen from behind the walker: webbing running away
## from you to a big pine across the campground, the walls of the Valley behind
## it, climbers watching from beside the line, and a six-pack of King Cobra on
## the stump at the end of the Camp 4 line for whoever walks it first. The
## rules live in SlacklineState, the world in SlackStage and SlackWebbing, the
## body in SlackBalance and the pose files, and the overlays in SlacklineHud;
## this runs the screen and turns the keys into a push.
##
## Pick a line (three, each harder, the last unlocked by walking the Camp 4
## line), get on, and walk. Each crossing wins a medal by score, and the best
## score and medal for each line are kept (Perks.record).
##
## Controls on the line: Left and Right shift your weight; hold Up to step
## along; hold Down for soft knees, which calm the line; interact strikes a
## pose and, once it sticks, pushes it further, and a press of Up stands you up
## out of it with the points; the jump key bounces; cancel steps off. Come off
## and, once a walk, a quick press of Down catches the line. In the
## list, Up and Down pick a line and interact walks it.
##
## The same screen walks the slackline you carry (TravelSlackline), rigged
## between two trees anywhere in the park: give [method setup] the line, and
## there's no choosing, no crowd and no campfire, just you and the trees.

## Emitted when the player leaves the screen. [param walked] is true if they
## have ever walked the Camp 4 line end to end.
signal finished(walked: bool)

const UI := preload("res://scripts/climb/art/climb_ui.gd")
const HUD := preload("res://scripts/slackline/slackline_hud.gd")
const SCENERY := preload("res://scripts/slackline/slackline_scenery.gd")
const LIFE := preload("res://scripts/slackline/slackline_life.gd")
const ART := preload("res://scripts/slackline/slackline_art.gd")
const FEEL := preload("res://scripts/slackline/slackline_feel.gd")
const LIGHT := preload("res://scripts/slackline/slackline_light.gd")

enum Phase { SELECT, READY, WALK, FALL, RESULT }

const SCREEN := Vector2(480, 270)
## The results ignore keys for this long (seconds), so a trick or a save
## pressed as the walk ends doesn't skip them.
const RESULT_GRACE := 0.3
## The prize, the line it's on, and the unlock that marks it as won (so it's
## given once; it also opens the long line).
const PRIZE := "king_cobra"
const PRIZE_COUNT := 6
const PRIZE_LINE := "camp4"
const WON := "slackline_walked"
## Gold on every line.
const LEGEND := "slackline_legend"
## Gold on any one of the Camp 4 lines (Wren's quest, wren_slackline, asks
## for it).
const GOLD := "slackline_gold"
const GOLD_QUEST := "wren_slackline"
## Game minutes each walk takes, warm-up and all.
const MINUTES_PER_WALK := 10
## Seconds from stepping onto the line to walking.
const READY_TIME := SlacklineEdges.MOUNT_TIME
## Time runs this much slower while you're right at the edge, so a quick
## hand can still save it.
const EDGE_SLOWMO := 0.55
## And slower still in the moment you have to catch the line.
const SLIP_SLOWMO := 0.42
## How far over the stick must be before it counts as up or down.
const STICK_HALF := 0.5
## The most the walker's picture ever has to grow (the camera leaning in).
const ROOM := 2.15
## Seconds something said stays up.
const SPEECH_TIME := 2.6
## Seconds one pose takes to ease into the next.
const EASE := 0.3
## Figure pixels a second metre of webbing is long, for things measured in
## SlackBounce's old screen pixels.
const BOUNCE_PX := 23.0
## Frames between one painting of somebody watching and the next.
const CROWD_TURNS := 3
## Dust off the webbing and the dirt.
const DUST := Color(0.839, 0.741, 0.533, 0.8)
## What the climbers watching call out. Keys are SlacklineState events and
## the screen's own moments.
const BANTER := {
	"bet": ["%s"],
	"start": ["Eyes on the far tree!", "Soft knees. Breathe.", "Don't look at your feet!", "Arms up, shoulders loose!"],
	"halfway": ["Halfway! Smooth!", "That's the saggy bit. Easy now!", "Keep it going!"],
	"close_call": ["Whoa! Saved it!", "How are you still on?!", "Nice save!"],
	"caught": ["What a catch!", "Hang on! Hang on!", "Caught the line! Get up!"],
	"dare": ["All right, a Cobra's yours!", "Pay up, everybody!", "I should've known better!"],
	"trick": ["Yeah! %s!", "Style! %s!", "Do it again!"],
	"deep": ["Hold it... hold it...", "No way.", "Look at that!"],
	"gust": ["Watch the wind!", "Here comes a gust!"],
	"fell_early": ["Shake it off. Again!", "Everybody falls at first.", "The line wins that one."],
	"fell_late": ["So close!", "Ooh! Almost had it!", "Next time, for sure."],
	"walked": ["All the way! Yeah!", "Sent it!", "Look at that!"],
	"prize": ["That six-pack's yours!"],
}

## The line being walked (or last walked).
var state: SlacklineState
## The id of the line picked (see SlacklineState.LINES).
var line_id := "camp4"
## True once the Camp 4 line has been walked end to end (this visit or before).
var walked := false
## True if this visit won the six-pack.
var won_prize := false
## Walks started this visit.
var attempts := 0
## The last walk's medal (0 none .. 3 gold) and whether it set a best score.
var last_medal := 0
var new_best := false
## True on the walk that won the six-pack.
var prize_now := false
## The line you carry, rigged somewhere (SlacklineState.travel_line), or
## empty at Camp 4.
var travel: Dictionary = {}

## The bet on this walk (SlackDares).
var dares := SlackDares.new()

## The world (SlackStage), and the HUD over it (which stays put).
var _stage: SlackStage
var _canvas: Control
var _feel: SlacklineFeel
var _web := SlackWebbing.new()
var _phase := Phase.SELECT
var _seed := -1
var _time := 0.0
var _phase_age := 0.0
var _chosen := 1
var _push := 0.0
var _up_was := false
var _down_was := false
## The give of the line under a step, and under your weight as you get on
## (0..1).
var _bounce := 0.0
var _weight := 0.0
var _shake := 0.0
## The edges of the walk (SlacklineEdges): seconds since you came off, how, and
## what has already been felt (the landing); seconds since a close call.
var _fall_age := 0.0
var _fall_ctx := {}
var _stepped_off := false
var _landed := false
var _catch_age := 99.0
var _slapped := false
## Seconds the results card waits before it comes up (see [method _card_age]).
var _card_hold := 0.0
var _shown_score := 0.0
var _score_pulse := 0.0
var _slowmo := 1.0
var _popups: Array[Dictionary] = []
var _result := {}
## Rows of the results card counted so far, and whether its medal has landed.
var _tallied := 0
var _stamped := false
var _fx := ClimbFx.new()
var _rng := RandomNumberGenerator.new()
var _pal: Dictionary
var _light: SlacklineLight
## What moves in the setting (SlacklineLife).
var _life: SlacklineLife
var region_id := ""
var hub_id := ""
var _crowd: Array[Dictionary] = []
var _crowd_turn := 0
var _speech := {"text": "", "who": 0, "age": 99.0}
var _leaf_wait := 0.0
## The person: a posed, painted skeleton (scripts/slackline/rig), the balance
## motion that moves it, and where it is from its spot on the line (figure
## pixels).
var _figure := SlackFigure.new()
var _balance := SlackBalance.new()
var _offset := Vector2.ZERO
## Easing from one pose to the next: what they're doing, the pose they were in,
## and seconds since it changed.
var _doing := ""
var _pose_from := {}
var _pose_now := {}
var _pose_age := 9.0
## Everybody watching.
var _people := MiniPeople.new()
## How many of each trick landed on this walk, and the line's best score from
## before it.
var _trick_log := {}
var _best_before := 0
## What the first-walk lesson is waiting to see (seconds of each).
var _was_tipping := false
var _did_push := 0.0
var _did_walk := 0.0
var _did_settle := 0.0


## Call before adding the node to the tree. A [param seed] of 0 or more makes
## the walk go the same way every time (for tests). [param travel_line]
## walks your own rigged line instead of the Camp 4 ones.
func setup(seed := -1, travel_line := {}, region := "", hub := "") -> void:
	_seed = seed
	travel = travel_line
	region_id = region if region != "" else String(travel_line.get("region", ""))
	hub_id = hub if hub != "" else String(travel_line.get("hub", ""))


func _ready() -> void:
	layer = 20
	UiScale.layer(self)
	add_to_group("climb_screen") # Sound treats it like the climbing screen
	add_child(_people)
	for spec: Dictionary in ART.CROWD:
		var look: Dictionary = ClimbProfiles.BELAYERS[spec.look].duplicate()
		look["id"] = spec.look
		_people.add(spec.look, look)
	for look: Dictionary in SlacklineLife.HIKER_LOOKS:
		_people.add(look.id, look)
	_stage = SlackStage.new()
	add_child(_stage)
	_stage.back_drawn.connect(_draw_back)
	_stage.floor_drawn.connect(_draw_shadows)
	_stage.people.connect(_draw_people)
	_stage.walker.connect(_draw_line_and_walker)
	_stage.air.connect(_draw_air)
	_canvas = Control.new()
	UiScale.fit(_canvas)
	UiText.keep_plain(_canvas)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	if _seed >= 0:
		_rng.seed = _seed
	else:
		_rng.randomize()
	walked = QuestLog.is_unlocked(WON)
	# a gold won before the quest that asks for one still counts
	if not QuestLog.is_unlocked(GOLD) and SlacklineState.LINES.any(func(l: Dictionary) -> bool: return medal_for(l.id) >= 3):
		QuestLog.unlocks.append(GOLD)
		QuestLog.changed.emit()
	# the sun stands to the right of the line (SlacklineLight), so they're lit from there
	for fig: SlackFigure in _people.figures() + [_figure]:
		fig.painter.light_dir = Vector2(0.6, -0.8)
	_figure.painter.kit = {"chalk": Gear.carried("chalk_bag")}
	add_child(_figure)
	_paint()
	for i in ART.CROWD.size():
		_crowd.append({"cheer": 0.0, "gasp": 0.0})
	_chosen = _first_choice()
	line_id = SlacklineState.LINES[_chosen].id
	state = SlacklineState.new(_seed, line_id)
	_set_out()
	Sound.play("ui_open")
	_feel = FEEL.new()
	add_child(_feel)
	_feel.start(self)
	if is_travel():
		begin(SlacklineState.TRAVEL)
	_move(0.0)


## True when walking your own rigged line rather than a Camp 4 one.
func is_travel() -> bool:
	return not travel.is_empty()


## Paints the setting for the hour.
func _paint() -> void:
	_pal = ClimbSky.palette(GameClock.minutes / 60.0)
	_light = LIGHT.new(_pal)
	var snow := Seasons.snow_cover(-1, -1, -1, region_id if region_id != "" else "_here", hub_id)
	var prof := SCENERY.profile_for(region_id, hub_id)
	_stage.paint(_pal, prof, _light, snow)
	_life = LIFE.new()
	if is_travel():
		_life.meters = float(travel.meters)
	_life.setup(prof, _stage.scene, _pal, _seed, is_travel(), GameClock.season, snow)


## Sets out the trees, tents and stones along the line that's picked.
func _set_out() -> void:
	var l := _line()
	var kinds: Array = travel.get("trees", [])
	var kind := String(kinds[1]) if kinds.size() > 1 else "ponderosa pine"
	_stage.set_out(l, kind, not is_travel(), ART.stump(_pal, walked) if l.id == PRIZE_LINE else null)


## The line to offer first: the first one you can walk that you haven't
## crossed yet, or the Camp 4 line.
func _first_choice() -> int:
	for i in SlacklineState.LINES.size():
		var l: Dictionary = SlacklineState.LINES[i]
		if is_open(l.id) and medal_for(l.id) == 0:
			return i
	return 1


## True if the line can be walked (the long line waits for the Camp 4 line).
static func is_open(id: String) -> bool:
	var needs: String = SlacklineState.line_by_id(id).needs
	return needs == "" or QuestLog.is_unlocked(needs)


## The best medal won on a line (0 if none), and its best score.
static func medal_for(id: String) -> int:
	return Perks.stat("slackline_medal_" + id)


static func best_for(id: String) -> int:
	return Perks.stat("slackline_best_" + id)


## Starts a walk on [param id] (the chosen line if empty). Returns false if
## that line isn't open yet.
func begin(id := "") -> bool:
	if id == "":
		id = SlacklineState.TRAVEL if is_travel() else SlacklineState.LINES[_chosen].id
	if id == SlacklineState.TRAVEL and not is_travel():
		return false
	if id != SlacklineState.TRAVEL and not is_open(id):
		return false
	line_id = id
	for i in SlacklineState.LINES.size():
		if SlacklineState.LINES[i].id == id:
			_chosen = i
	attempts += 1
	state = SlacklineState.new(_seed + attempts if _seed >= 0 else -1, line_id, travel if id == SlacklineState.TRAVEL else {})
	_bounce = 0.0
	_fall_age = 0.0
	_stepped_off = false
	_landed = false
	_slapped = false
	_catch_age = 99.0
	_balance = SlackBalance.new()
	_doing = ""
	_pose_from = {}
	_pose_age = 9.0
	_shown_score = 0.0
	_popups.clear()
	new_best = false
	last_medal = 0
	prize_now = false
	_trick_log = {}
	_best_before = best_for(line_id)
	_set_phase(Phase.READY)
	_set_out()
	_move(0.0)
	Sound.play("ui_select")
	Sound.play("slack_twang", -6.0, 0.05, 1.2)
	_feel.on_begin()
	# once you know the ropes, somebody bets you a can you can't do something
	dares = SlackDares.new()
	if not is_travel() and Perks.stat("slackline_crossings") > 0:
		dares.offer(line_id)
	if not dares.dare.is_empty():
		_say("bet", dares.dare.say)
	elif attempts == 1 or _rng.randf() < 0.4:
		_say("start")
	# the first visits, a card names one thing to do at a time (Lessons)
	Lessons.begin("slackline")
	Lessons.wait(true)
	_was_tipping = false
	_did_push = 0.0
	_did_walk = 0.0
	_did_settle = 0.0
	return true


## Skips the "Ready... Walk!" beat (tests, and a second press of interact).
func go() -> void:
	if _phase == Phase.READY:
		_set_phase(Phase.WALK)


func _set_phase(phase: Phase) -> void:
	_phase = phase
	# the card only while you're on the line
	if Lessons.current() == "slackline":
		Lessons.wait(phase != Phase.WALK)
	_phase_age = 0.0


func _process(delta: float) -> void:
	_time += delta
	_phase_age += delta
	_fx.update(delta)
	_shake = maxf(0.0, _shake - delta * 6.0)
	_score_pulse = maxf(0.0, _score_pulse - delta * 3.0)
	_speech.age += delta
	for p in _popups:
		p.age += delta
	_popups.assign(_popups.filter(func(p: Dictionary) -> bool: return p.age < 1.6))
	for c in _crowd:
		c.cheer = maxf(0.0, c.cheer - delta)
		c.gasp = maxf(0.0, c.gasp - delta)
	_light.update(delta, _phase == Phase.WALK and state.gusting())
	_ambient(delta)
	_feel.update(delta)
	match _phase:
		Phase.READY:
			if _phase_age >= READY_TIME:
				_set_phase(Phase.WALK)
		Phase.WALK:
			_walk(delta)
		Phase.FALL:
			if _phase_age > SlacklineEdges.FALL_CARD_DELAY:
				_show_result()
		Phase.RESULT:
			_tally()
	_edges_clock(delta)
	_move(delta)
	_shown_score = move_toward(_shown_score, float(state.score), maxf(400.0, absf(state.score - _shown_score) * 6.0) * delta)
	_canvas.queue_redraw()


## Times the edge moments: the person's recovery after coming off (it goes on
## under the results card), the landing thud, a close call's flourish, and
## the slap on the far tree.
func _edges_clock(delta: float) -> void:
	_catch_age += delta
	_weight = float(SlacklineEdges.mount(_phase_age, _line_height()).weight) if _phase == Phase.READY else 0.0
	if _is_off():
		_fall_age += delta
		var f := SlacklineEdges.fall(_fall_age, _fall_ctx)
		if not _landed and _fall_age >= float(f.land):
			_landed = true
			_fx.dust(feet() + Vector2(f.offset) * _body_scale(), DUST, 8 if not _stepped_off else 3)
			Sound.play("step_wood", -4.0 if not _stepped_off else -10.0, 0.1, 0.8)
			_feel.on_landed()
			if not _stepped_off:
				_shake = maxf(_shake, 0.5)
	elif _phase == Phase.RESULT and not _slapped and _phase_age >= SlacklineEdges.SLAP_TIME:
		_slapped = true
		Sound.play("step_wood", -4.0, 0.05, 0.7)
		_shake = maxf(_shake, 0.3)
		_fx.dust(feet() + Vector2(6, -58), Color(0.62, 0.45, 0.28, 0.9), 6)


## True once you've come off the line on this walk.
func _is_off() -> bool:
	return _phase == Phase.FALL or (_phase == Phase.RESULT and state.status == SlacklineState.Status.FELL)


## True while [param action] (up or down) is really meant: the stick that
## balances you wanders up and down a little, so it has to be half way over.
static func _held(action: String) -> bool:
	return Input.get_action_raw_strength(action) >= STICK_HALF


func _walk(delta: float) -> void:
	_push = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var down := _held("move_down")
	var up := _held("move_up")
	var on := 1.0 if up and not down else 0.0
	if down and not _down_was:
		state.catch_line()
	_down_was = down
	if up and not _up_was:
		# a fresh press of Up stands you up out of a pose
		state.stand_up()
	_up_was = up
	# right at the edge, time slows so there's a moment to save it
	var target := SLIP_SLOWMO if state.slip > 0.0 else EDGE_SLOWMO if absf(state.lean) > SlacklineState.EDGE else 1.0
	_slowmo = move_toward(_slowmo, target, delta * 4.0)
	# the Timing assist (Settings) slows the whole walk, sway and all
	var dt := delta * _slowmo * Settings.pace() * _feel.time_scale()
	state.step(dt, _push, on, down)
	_balance.step(dt, state, _ahead())
	if Lessons.current() == "slackline":
		_teach(delta)
	for e in state.take_events():
		_on_event(e)


## Ticks off the first-walk lesson as you do each thing, or as the walk goes
## by without it.
func _teach(delta: float) -> void:
	var tip := absf(state.lean)
	if _push != 0.0:
		_did_push += delta
	if state.walking:
		_did_walk += delta
	if state.sink > 0.7:
		_did_settle += delta
	match Lessons.step():
		"lean":
			if tip >= SlacklineState.STEADY_LEAN:
				_was_tipping = true
			elif tip < SlacklineState.CENTER and (_was_tipping or _did_push > 0.5) or state.progress > 0.35:
				Lessons.did("slackline", "lean")
		"walk":
			if _did_walk > 1.0:
				Lessons.did("slackline", "walk")
		"settle":
			if _did_settle > 0.6 or state.progress > 0.6:
				Lessons.did("slackline", "settle")
	# Only invite a trick when the input would work.
	Lessons.wait(Lessons.step() == "trick" and not state.can_trick() and not Lessons.knows("slackline"))


## Reacts to what happened on the line: sounds, shakes, callouts and the
## crowd.
func _on_event(e: Dictionary) -> void:
	var at := feet() + Vector2(0, -104)
	_feel.on_event(e)
	if dares.see(e, state):
		_win_dare(at)
	match str(e.kind):
		"step":
			# the line gives under each foot as it takes your weight
			_bounce = 1.0
			_web.pluck((-0.035 if int(e.foot) == 0 else 0.035) * float(state.line.live), 0.012)
			_feel.on_step(e.get("quiet", false))
			if e.get("quiet", false) and state.sag() > 0.3:
				# landed against the swing, and it went still
				_fx.dust(feet() + Vector2(0, 1), Color(DUST, 0.7), 3)
		"slip":
			_web.pluck(0.09 * int(e.side), 0.05)
			for c in _crowd:
				c.gasp = 1.2
			_life.react("gasp")
		"caught":
			_doing = ""
			_web.pluck(-0.12 * int(e.side), 0.16)
			_bounce = 1.0
			_balance.kick(1.0)
			_fx.chalk(feet() + Vector2(0, -12), 10)
			_shake = maxf(_shake, 0.5)
			_cheer(1.4)
			_say("caught")
		"gust":
			Sound.play("slack_gust", -2.0)
			Rumble.play("gust")
			if _rng.randf() < 0.6:
				_say("gust")
		"wobble":
			for c in _crowd:
				c.gasp = 0.6
		"close_call":
			_catch_age = 0.0
			_popup("Close call! +%d" % SlacklineState.CLOSE_CALL_POINTS, UI.WARN, at, false)
			_score_pulse = 1.0
			Sound.play("climb_crux", -6.0, 0.02, 0.9)
			_cheer(0.9)
			_say("close_call")
		"flow":
			_popup("Flow x%d" % e.flow, UI.GOOD_DARK if e.flow == 2 else UI.GOLD, Vector2(SCREEN.x - 68, 52), false)
			_score_pulse = 1.0
			Sound.play("ui_select", -8.0, 0.0, 1.0 + 0.15 * e.flow)
		"ride":
			_popup("Riding it! +%d" % e.points, Color("9fd8d9"), at, false)
			_score_pulse = 1.0
			Sound.play("ui_select", -9.0, 0.0, 1.0 + 0.06 * int(e.count))
		"pose":
			_web.pluck(0.05, 0.03)
			Sound.play("ui_select", -6.0, 0.0, 1.0 + 0.08 * int(e.step))
		"stuck":
			_fx.chalk(feet() + Vector2(0, -30), 6)
			if int(SlacklineState.trick_by_id(e.id).step) >= 2:
				_cheer(0.6)
				_say("deep")
		"trick":
			Lessons.did("slackline", "trick")
			var poses: Array = e.get("poses", [e.id])
			for id: String in poses:
				var title := str(SlacklineState.trick_by_id(id).name)
				_trick_log[title] = int(_trick_log.get(title, 0)) + 1
			var extra := " x%d combo" % e.combo if int(e.get("combo", 0)) > 1 else (" x%d" % poses.size() if poses.size() > 1 else "")
			_popup("%s!%s" % [e.name, extra], UI.GOLD, at, true)
			_popup("+%d" % e.points if int(e.points) > 0 else "Walk on for more points", UI.CREAM, at + Vector2(0, 15), false)
			_score_pulse = 1.0
			_fx.chalk(feet() + Vector2(0, -34), 10)
			Sound.play("climb_crux", -3.0)
			_cheer(1.2)
			_say("trick", e.name)
		"trick_fail":
			var lost := int(e.get("lost", 0))
			_popup("Lost it! %d gone" % lost if lost > 0 else "Out of the %s" % str(e.name).to_lower(), UI.WARN if lost > 0 else UI.CREAM_SOFT, at, false)
		"milestone":
			if int(e.quarter) == 2:
				# The crowd still cheers when a lesson occupies the callout space.
				if not _lesson_active():
					_popup("Halfway!", UI.CREAM, Vector2(SCREEN.x / 2.0, 62), true)
				_say("halfway")
				_cheer(0.8)
			Sound.play("ui_move", -6.0)
		"fell":
			_fall_ctx = {"side": state.fell_to if state.fell_to != 0 else 1, "stepped": _stepped_off,
				"speed": clampf(absf(state.lean_speed) / 2.0, 0.0, 1.0),
				"height": _line_height(), "front": state.facing < 0}
			_fall_age = 0.0
			_landed = false
			_set_phase(Phase.FALL)
			_web.let_go()
			_slowmo = 1.0
			Sound.play("climb_fall", -2.0, 0.03)
			Rumble.play("fall", 0.7)
			for c in _crowd:
				c.gasp = 1.0
			_life.react("gasp")
			_say("fell_late" if state.progress > 0.7 else "fell_early")
		"walked":
			_finish_walk()
		"bounce_start", "takeoff":
			_bounce = 1.0
		"land":
			var impact := clampf(float(e.impact) / 80.0, 0.0, 1.0)
			_bounce = 1.0
			_web.pluck((-0.05 if _rng.randf() < 0.5 else 0.05) * impact, 0.12 * impact)
			_balance.kick(0.3 + impact * 0.8)
			_fx.dust(feet() + Vector2(0, 1), Color(DUST, 0.6), 2 + int(impact * 3.0))
			Sound.play("step_wood", -12.0 + impact * 8.0, 0.1, 0.8 + impact * 0.2)
			if impact > 0.6:
				Sound.play("slack_twang", -10.0, 0.08)
				Rumble.play("buck", 0.3 + impact * 0.3)
		"big_air":
			_popup("Big air! +%d" % int(e.points), UI.GOLD, at, false)
			_score_pulse = 1.0
		"too_low":
			_popup("Too low for a %s" % str(e.name).to_lower(), UI.CREAM_SOFT, at, false)


## Somebody owes you a can.
func _win_dare(at: Vector2) -> void:
	dares.keep()
	Inventory.add(SlackDares.STAKE, 1)
	_popup("Bet won! King Cobra +1", UI.GOLD, at + Vector2(0, -16), false)
	Sound.play("slack_medal", -8.0, 0.0, 1.2)
	_cheer(1.6)
	_say("dare")


## The far tree: the line's walked. Scores it, and the first time on the
## Camp 4 line the six-pack is yours.
func _finish_walk() -> void:
	_slowmo = 1.0
	if line_id == PRIZE_LINE and not QuestLog.is_unlocked(WON):
		QuestLog.unlocks.append(WON)
		Inventory.add(PRIZE, PRIZE_COUNT)
		won_prize = true
		prize_now = true
		_stage.set_prize(ART.stump(_pal, true))
		QuestLog.changed.emit()
	if line_id == PRIZE_LINE:
		walked = true
	Perks.note("slackline_crossings")
	Sound.play("climb_topout")
	Rumble.play("top")
	_fx.confetti(feet() + Vector2(0, -50), 50)
	_cheer(2.5)
	_say("prize" if prize_now else "walked")
	_show_result()


## Scores the walk (best score, medal, a first gold, Camp 4 Legend) and opens
## the results card.
func _show_result() -> void:
	var crossed := state.status == SlacklineState.Status.WALKED
	last_medal = state.medal()
	new_best = crossed and Perks.record("slackline_best_" + line_id, state.score)
	Perks.record("slackline_medal_" + line_id, last_medal)
	var first_gold := false
	if last_medal >= 3 and not is_travel() and not QuestLog.is_unlocked(GOLD):
		QuestLog.unlocks.append(GOLD)
		first_gold = true
		QuestLog.changed.emit()
	if not QuestLog.is_unlocked(LEGEND) and SlacklineState.LINES.all(func(l: Dictionary) -> bool: return medal_for(l.id) >= 3):
		QuestLog.unlocks.append(LEGEND)
		QuestLog.changed.emit()
	var rows: Array = []
	rows.append(["Distance (%d of %d m)" % [int(roundf(state.progress * float(state.line.meters))), state.line.meters], int(state.distance_points)])
	if state.trick_points > 0:
		rows.append(["Tricks x%d" % state.tricks_landed if state.tricks_landed > 0 else "Riding the swing", state.trick_points])
	if state.close_calls > 0:
		rows.append(["Close calls x%d" % state.close_calls, state.close_calls * SlacklineState.CLOSE_CALL_POINTS])
	if state.caught > 0:
		rows.append(["Caught the line", "x%d" % state.caught])
	rows.append(["Best flow", "x%d" % state.best_flow])
	rows.append(["Time on the line", "%d:%02d" % [int(state.time) / 60, int(state.time) % 60]])
	if crossed:
		rows.append(["Reached the far tree", state.finish_points])
	var note := ""
	if crossed:
		var l := state.line
		if last_medal < 2:
			note = "Silver at %d, gold at %d. Steady walking builds flow, and flow multiplies everything." % [l.silver, l.gold]
		elif last_medal < 3:
			note = "Gold at %d. Push a pose further before you stand up, with flow up, for the big points." % l.gold
		elif is_travel():
			note = "Gold, with nobody watching but the jays."
		else:
			note = "Gold. Camp 4 will be talking about that one."
		if first_gold and QuestLog.active.has(GOLD_QUEST):
			note += " Wren will want to hear about this. She's at the foot of Firefall Slab in Curry Village."
		if prize_now:
			note = "You touch the far pine, and the six-pack of King Cobra on the stump is yours. " + note
	else:
		var where := "halfway" if state.percent() >= 45 and state.percent() <= 55 else "%d%% of the way across" % state.percent()
		if _stepped_off:
			note = "You stepped off %s." % where
		else:
			note = "You came off %s. Steer the hollow bead on the arc: it's where your lean is taking you. And when the line swings, stop and soften your knees till it's quiet." % where
	if dares.won:
		note = "You won the bet (%s), and a can of King Cobra. %s" % [dares.dare.text.to_lower(), note]
	var prize: Texture2D = null
	if prize_now:
		var item := ItemDB.get_item(PRIZE)
		prize = item.icon if item else null
	_result = {
		"title": "You walked the line!" if crossed else "Off the line",
		"line": "%s · %d m" % [state.line.name, state.line.meters],
		"rows": rows, "total": state.score, "medal": last_medal, "new_best": new_best, "best_before": _best_before,
		"detail": _trick_summary(),
		"prize": prize, "prize_text": "King Cobra x%d" % PRIZE_COUNT, "note": note,
	}
	_tallied = 0
	_stamped = false
	# after a crossing the card waits while you slap the tree and turn round
	_card_hold = SlacklineEdges.FINISH_CARD_DELAY if crossed else 0.0
	_set_phase(Phase.RESULT)


## Seconds the results card has been up (negative while it waits for the
## finish at the far tree).
func _card_age() -> float:
	return _phase_age - _card_hold


## The results card's sounds: a tick as each row counts up, then the medal
## landing (with confetti for gold).
func _tally() -> void:
	var rows: int = _result.rows.size()
	var shown := clampi(int(floor((_card_age() - 0.35) / 0.28)) + 1, 0, rows)
	if shown > _tallied:
		_tallied = shown
		Sound.play("ui_move", -8.0, 0.0, 1.0 + 0.08 * shown)
	if not _stamped and _card_age() >= HUD.tally_time(rows):
		_stamped = true
		if last_medal > 0:
			Sound.play("slack_medal")
			_shake = 0.8
			if last_medal >= 3:
				_fx.confetti(Vector2(SCREEN.x / 2.0 + 116, 60), 60)


func _input(event: InputEvent) -> void:
	var go_key := MenuInput.confirm(event)
	var back := event.is_action_pressed("ui_cancel")
	var vertical := MenuInput.vertical(event) if _phase == Phase.SELECT or _phase == Phase.WALK else 0
	var jump_key := event.is_action_pressed("slack_jump") and (_phase == Phase.READY or _phase == Phase.WALK)
	if (not go_key and not back and vertical == 0 and not jump_key) or event.is_echo():
		return
	if jump_key:
		get_viewport().set_input_as_handled()
		_jump()
		return
	get_viewport().set_input_as_handled()
	match _phase:
		Phase.SELECT:
			if vertical != 0:
				_chosen = wrapi(_chosen + vertical, 0, SlacklineState.LINES.size())
				_set_out()
				Sound.play("ui_move")
			elif go_key:
				if not begin():
					Sound.play("ui_back")
					_shake = 1.0
			else:
				leave()
		Phase.READY:
			if back and is_travel():
				leave()
			elif back:
				_to_select()
			elif go_key:
				go()
		Phase.WALK:
			if state.slip > 0.0 and (go_key or vertical > 0 and event is not InputEventJoypadMotion):
				state.catch_line()
			elif state.slip > 0.0:
				pass
			elif vertical < 0 and event is not InputEventJoypadMotion:
				# a fresh press of Up stands you up out of a pose (for the stick,
				# see _walk)
				state.stand_up()
			elif vertical != 0:
				pass # held to step, or for soft knees (see _walk)
			elif back:
				# stepping off on purpose: down you hop
				_stepped_off = true
				state.status = SlacklineState.Status.FELL
				state.fell_to = -1 if state.lean < 0.0 else 1
				_on_event({"kind": "fell", "side": state.fell_to})
			elif state.bounce.active:
				if state.dynamic_trick(int(_held("move_down")) - int(_held("move_up"))):
					Sound.play("ui_select", -6.0)
			elif state.posing():
				state.push_on()
			else:
				state.start_trick(SlacklineState.chain_for(float(_held("move_up")), _held("move_down")))
		Phase.RESULT:
			if _phase_age < RESULT_GRACE:
				return # still the last press of the walk
			if _card_age() < HUD.tally_time(_result.rows.size()):
				# skip the finish and the count-up
				_phase_age = _card_hold + HUD.tally_time(_result.rows.size())
				return
			if go_key:
				_result = {}
				begin(line_id)
			elif is_travel():
				leave()
			else:
				_to_select()


## The jump key: before the walk, a jump mount; on the line, start or pump a
## bounce.
func _jump() -> void:
	if _phase == Phase.READY:
		go()
		if state.jump_mount():
			Sound.play("step_wood", -10.0, 0.1)
		return
	if state.jump():
		var q := state.bounce.pump_quality
		if state.bounce.air or q <= 0.0:
			return
		Sound.play("ui_select", -14.0, 0.0, 0.9 + 0.3 * q)


func _to_select() -> void:
	_result = {}
	_set_phase(Phase.SELECT)
	Sound.play("ui_back")


## Closes the screen. Each walk out takes a little time (see [method minutes]).
func leave() -> void:
	Lessons.stop("slackline")
	set_process(false)
	set_process_input(false)
	Sound.play("ui_close")
	finished.emit(walked)
	queue_free()


## Game minutes spent on the lines this visit.
func minutes() -> int:
	return attempts * MINUTES_PER_WALK


## A callout at [param at] that pops and floats up.
func _popup(text: String, color: Color, at: Vector2, big: bool) -> void:
	_popups.append({"text": text, "color": color, "age": 0.0, "at": at, "big": big})


## The crowd cheers for [param seconds] (nobody's there on your own line).
func _cheer(seconds: float) -> void:
	_life.react("cheer")
	if is_travel():
		return
	for c in _crowd:
		c.cheer = seconds * _rng.randf_range(0.7, 1.0)
		c.gasp = 0.0
	Sound.play("slack_cheer", -6.0 if seconds < 2.0 else -2.0, 0.08)


## Someone in the crowd calls out (see BANTER).
func _say(kind: String, arg := "") -> void:
	var lines: Array = BANTER.get(kind, [])
	if lines.is_empty() or is_travel():
		return
	var text: String = lines[_rng.randi() % lines.size()]
	if "%s" in text:
		text = text % arg
	# somebody near enough to see says it
	var near: Array[int] = []
	for i in ART.CROWD.size():
		var off := absf(_spot(ART.CROWD[i]).x - 240.0)
		if off > 55.0 and off < 215.0:
			near.append(i)
	if not near.is_empty():
		_speech = {"text": text, "who": near[_rng.randi() % near.size()], "age": 0.0}


## Leaves drifting down, more in a gust; sparks off the fire.
func _ambient(delta: float) -> void:
	_life.update(delta)
	_leaf_wait -= delta
	var gust := _phase == Phase.WALK and state.gusting()
	if _leaf_wait <= 0.0:
		_leaf_wait = _rng.randf_range(0.05, 0.12) if gust else _rng.randf_range(0.5, 1.4)
		var side := float(state.warning().get("side", 1)) if gust else 1.0
		var x := -4.0 if side > 0 else SCREEN.x + 4.0
		if not gust:
			x = _rng.randf_range(0, SCREEN.x)
		var col := Color("84b04a") if _rng.randf() < 0.5 else Color("d8a63b")
		_fx.spawn(Vector2(x, _rng.randf_range(10, 200 if gust else 120)), Vector2(side * (_rng.randf_range(90, 160) if gust else _rng.randf_range(4, 14)), _rng.randf_range(6, 16)), _rng.randf_range(3.0, 6.0), col, 2, 2.0)

# ---------------------------------------------------------------- drawing

## The line you're on, or the one picked in the list.
func _line() -> Dictionary:
	return state.line if _phase != Phase.SELECT or is_travel() else SlacklineState.LINES[_chosen]


## Where the walker stands, in menu units (their feet on the line).
func feet() -> Vector2:
	return _web.point(_stage.view, _stage.view.walker_z())


## Menu units to a figure pixel for somebody on the line.
func _body_scale() -> float:
	return _stage.view.walker_scale() / SlackView.BODY


## The line's height off the ground where they stand, in figure pixels.
func _line_height() -> float:
	return -_stage.view.ground() * SlackView.BODY


## Where a point a metre further along the line is from the walker's feet, in
## figure pixels.
func _ahead() -> Vector2:
	var v := _stage.view
	var z := v.walker_z()
	return (v.at(0.0, 0.0, z + 0.3) - v.at(0.0, 0.0, z)) / 0.3 / _body_scale()


## True while somebody stands on the line (or just finished it).
func _on_line() -> bool:
	return _phase in [Phase.READY, Phase.WALK] or (_phase == Phase.RESULT and state.status == SlacklineState.Status.WALKED)


## Moves the camera, the webbing and the walker to this moment.
func _move(delta: float) -> void:
	_bounce = maxf(0.0, _bounce - delta * 5.0)
	var v := _stage.view
	v.set_line(_line())
	v.progress = state.progress if _phase != Phase.SELECT else 0.0
	v.zoom = _feel.zoom
	_web.update(delta)
	_web.loaded = _on_line() and (_phase != Phase.READY or _weight > 0.3)
	_web.push = state.sway * SlacklineState.SWAY_M if _on_line() else 0.0
	_web.dip = (_bounce * 0.018 * state.sag() + state.bounce.dip / BOUNCE_PX + _weight * 0.06) if _on_line() else 0.0
	_stage.shake = _shake_offset()
	_pose_walker(delta)
	_stage.update(delta)


## Works out the pose for this moment, and shows it.
func _pose_walker(delta: float) -> void:
	_offset = Vector2.ZERO
	var pose: Dictionary
	if _phase == Phase.SELECT:
		return
	if _is_off():
		var f := SlacklineEdges.fall(_fall_age, _fall_ctx)
		pose = f.pose
		_offset = f.offset
	elif _phase == Phase.RESULT:
		var fin := SlacklineEdges.finish(_phase_age, state.facing > 0)
		pose = fin.pose
		_offset = fin.offset
	elif _phase == Phase.READY:
		var m := SlacklineEdges.mount(_phase_age, _line_height())
		pose = m.pose
		_offset = m.offset
	else:
		pose = _on_the_line(delta)
		_offset = Vector2(0, -state.bounce.lift() * SlackView.BODY / BOUNCE_PX)
	_pose_now = pose
	_figure.set_zoom(_body_scale(), ROOM)
	_figure.show_pose(pose)


## The walking body, or the pose or jump laid over it, eased from whatever they
## were doing before.
func _on_the_line(delta: float) -> Dictionary:
	var pose := _balance.pose()
	var doing := ""
	if state.bounce.active:
		pose = SlackDynamicPoses.apply(pose, state.bounce)
		doing = "bounce"
	elif state.slip > 0.0:
		# arms round like a windmill, and going
		doing = "slip"
		pose = SlacklineEdges.overlay(pose, SlacklineEdges.slip(1.0 - state.slip / SlacklineState.SLIP_TIME, int(signf(state.lean))), 1.0)
	elif state.posing():
		doing = str(state.trick.id)
		var burn := clampf((state.trick_age - float(state.trick.time)) * 0.25, 0.0, 1.0) if state.stuck else 0.2
		pose = SlackTrickPoses.held(doing, state.trick_age, _time, pose, burn)
	else:
		var save := SlacklineEdges.catch_layer(_catch_age)
		pose = SlacklineEdges.overlay(pose, save.pose, save.w)
	if doing != _doing:
		# out of a handstand you come down through a crouch
		_pose_from = SlackTrickPoses.held("handstand", 0.0, _time, _balance.pose()) if _doing == "handstand" else _pose_now
		_pose_age = 0.0 if doing != "bounce" else EASE
		_doing = doing
	_pose_age += delta
	if _pose_age >= EASE or _pose_from.is_empty() or pose.has("plant"):
		return pose
	return SlackPose.blend(_with_hands(_pose_from), _with_hands(pose), smoothstep(0.0, EASE, _pose_age))


## [param pose] with its hands pinned where they are, so two poses blend hand
## to hand whether or not either aimed them.
func _with_hands(pose: Dictionary) -> Dictionary:
	var j := SlackRig.solve(pose)
	var out := pose.duplicate()
	out["hand_l"] = j.wrist_l
	out["hand_r"] = j.wrist_r
	return out


## The overlays: callouts, the balance arc and plates, and the cards.
func _draw_screen() -> void:
	var ci := _canvas
	if _phase != Phase.SELECT:
		HUD.popups(ci, _popups)
		_draw_speech(ci)
	match _phase:
		Phase.SELECT:
			HUD.select_card(ci, _select_rows(), _chosen, _phase_age, "[%s] Choose    [%s] Walk    [%s] Leave" % [_button("Up/Down", "D-pad"), _button("E", "A"), _button("Esc", "B")], QuestLog.is_unlocked(LEGEND))
		Phase.READY:
			_draw_walk_hud(ci)
			HUD.countdown(ci, _phase_age, READY_TIME)
			if attempts == 1:
				HUD.hint(ci, "[%s] Step off" % _button("Esc", "B"), SCREEN.y - 24, 1.0)
		Phase.WALK, Phase.FALL:
			_draw_walk_hud(ci)
		Phase.RESULT:
			_draw_walk_hud(ci)
			var keys := "[%s] %s    [%s] %s" % [_button("E", "A"), "Walk again" if state.status == SlacklineState.Status.WALKED else "Try again", _button("Esc", "B"), "Leave" if is_travel() else "Lines"]
			if _card_age() >= 0.0:
				HUD.result_card(ci, _result, _card_age(), keys)


func _draw_walk_hud(ci: CanvasItem) -> void:
	if _phase == Phase.WALK or _phase == Phase.READY:
		HUD.dare(ci, dares, _phase_age if _phase == Phase.WALK else 0.0)
	if _phase == Phase.WALK:
		HUD.edge_tint(ci, state.lean)
		HUD.arc(ci, state, feet(), _time)
	HUD.plate(ci, state.line, state, medal_for(line_id) if not is_travel() else 0)
	HUD.score_box(ci, state, int(_shown_score), _score_pulse, _best_before)
	HUD.assist_tag(ci)
	if _phase != Phase.WALK:
		return
	# the lesson owns the words until it finishes, unless the player starts a
	# trick or a bounce themselves
	if state.slip > 0.0:
		HUD.slip_card(ci, _key("down", "Down"), state.slip / SlacklineState.SLIP_TIME)
	elif state.bounce.active:
		_draw_bounce_hint(ci)
	elif state.posing():
		HUD.pose_card(ci, state, _button("E", "A"), _key("up", "Up"), _time, 5.0 if _lesson_active() else 60.0)
	elif _offer_trick():
		_draw_offer(ci)


func _offer_trick() -> bool:
	return state.can_trick() and not _lesson_active()


func _lesson_active() -> bool:
	return Settings.tips and Lessons.current() == "slackline"


## The poses E would strike: from what you're doing now, and with your knees
## soft.
func _draw_offer(ci: CanvasItem) -> void:
	var e := _button("E", "A")
	var down := _held("move_down")
	var now := state.offer(float(_held("move_up")), down)
	var text := "[%s] %s" % [e, now.name]
	if not down:
		text += "    [%s]+[%s] %s" % [_key("down", "Down"), e, state.offer(0.0, true).name]
	if state.tricks_landed > 0:
		text += "    [%s] Bounce" % _button("Space", "X")
	HUD.hint(ci, text, SCREEN.y - 22, 0.9)


## What the keys do while you bounce.
func _draw_bounce_hint(ci: CanvasItem) -> void:
	var e := _button("E", "A")
	if state.bounce.air:
		HUD.hint(ci, "[%s] Jump 180    [%s]+[%s] Tuck grab    [%s]+[%s] Butt bounce" % [e, _key("up", "Up"), e, _key("down", "Down"), e], SCREEN.y - 22, 1.0)
	else:
		HUD.hint(ci, "[%s] Pump at the bottom" % _button("Space", "X"), SCREEN.y - 22, 1.0)


## "Drop knee x3 · Sit down x2": what you landed, for the results card.
func _trick_summary() -> String:
	var parts: PackedStringArray = []
	for t: Dictionary in SlacklineState.TRICKS:
		var n := int(_trick_log.get(str(t.name), 0))
		if n > 0:
			parts.append("%s x%d" % [t.name, n])
	return " · ".join(parts)


func _select_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for l: Dictionary in SlacklineState.LINES:
		rows.append({"line": l, "open": is_open(l.id), "medal": medal_for(l.id), "best": best_for(l.id), "dares": SlackDares.count(l.id)})
	return rows


# ------------------------------------------------------------- in the world

## Birds, the far trail and the water, behind the clearing.
func _draw_back(ci: CanvasItem) -> void:
	_life.draw_back(ci, 0.0, _stage.view)


## The shadows of the line and the walker on the ground, and the pool of the
## headlamp after dark.
func _draw_shadows(ci: CanvasItem) -> void:
	var v := _stage.view
	var sh := _stage.shadow_color()
	var run := _stage.shadow_run()
	_web.draw_shadow(ci, v, run, Color(sh, sh.a * 0.8))
	if _phase == Phase.SELECT:
		return
	var g := v.ground()
	var z := v.walker_z()
	var x := _web.push + _offset.x / SlackView.BODY
	var high := maxf(-g - _offset.y / SlackView.BODY, 0.0)
	_draw_body_shadow(ci, x, high, sh)
	var tilt := float(_pose_now.get("lean", 0.0))
	if state.facing > 0 and not _is_off():
		_light.headlamp(ci, v.at(x + sin(tilt) * 1.5, g, z + 3.2), 48.0, _time)


## The walker's own shape laid along the ground away from the sun, [param high]
## metres under their feet and [param x] to the side: cut in strips, so it
## narrows with distance as the ground does.
func _draw_body_shadow(ci: CanvasItem, x: float, high: float, col: Color) -> void:
	var sil := _figure.silhouette()
	if sil == null:
		return
	var v := _stage.view
	var u := v.walker_scale()
	var box := _figure.rect_at(Vector2.ZERO)
	var run := _stage.shadow_run() * 0.62
	var away := 0.34 + absf(run) * 0.2
	var strips := 6
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in strips + 1:
		var t := float(i) / strips
		# metres above the ground at this row of the picture
		var h := maxf(high - lerpf(box.position.y, box.end.y, t) / u, 0.0)
		var z := v.walker_z() + h * away
		for s in 2:
			pts.append(v.at(x + (box.position.x + box.size.x * s) / u + h * run, v.ground(), z))
			uvs.append(Vector2(s, t))
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k + 1, k - 2, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, PackedColorArray([col]), uvs, PackedInt32Array(), PackedFloat32Array(), sil.get_rid())


## Where somebody in the crowd stands, in menu units, and how far off.
func _spot(spec: Dictionary) -> Vector2:
	var v := _stage.view
	var z := v.z_of(float(spec.along) * v.meters + float(spec.past))
	return v.at(float(spec.x), v.ground(), z) if z > 1.0 else Vector2(-999, 0)


## Climbers watching: sitting until something happens, then up and cheering
## (or wincing), and anybody who's stopped to watch your own line.
func _draw_people(ci: CanvasItem) -> void:
	var v := _stage.view
	var list: Array[Dictionary] = []
	if is_travel():
		for w in _life.watchers:
			var there: bool = is_equal_approx(w.x, w.to)
			list.append({"id": w.look.id, "x": w.x, "along": w.along, "facing": -signf(float(w.x)),
				"mode": "cheer" if w.cheer > 0.0 else ("look_up" if there else "run")})
	else:
		for i in ART.CROWD.size():
			var spec: Dictionary = ART.CROWD[i]
			var c: Dictionary = _crowd[i]
			var mode := "cheer" if c.cheer > 0.0 else ("look_up" if c.gasp > 0.0 or not spec.sit else "sit")
			list.append({"id": spec.look, "x": spec.x, "along": float(spec.along) * v.meters + float(spec.past), "facing": -signf(float(spec.x)), "mode": mode, "seat": spec.sit})
	_life.draw_deer(ci, v)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.along > b.along)
	_crowd_turn += 1
	for i in list.size():
		var p := list[i]
		var z := v.z_of(float(p.along))
		if z < 1.2:
			continue
		var at := v.at(float(p.x), v.ground(), z)
		var units := minf(v.scale_at(z), ROOM * SlackView.BODY)
		if absf(at.x - 240.0) > 240.0 + units:
			continue
		SlackStage.oval(ci, at, units * 0.34, units * 0.07, _stage.shadow_color())
		if p.get("seat", false):
			_draw_seat(ci, at, units)
		# painting somebody afresh is work, and twenty times a second is plenty
		# for people sitting about: they take turns
		var big := units / SlackView.BODY
		var was: SlackFigure = _people.figure(p.id)
		if (_crowd_turn + i) % CROWD_TURNS != 0 and not was.joints.is_empty() and absf(was.zoom - big) < big * 0.03:
			_people.draw(ci, p.id, at)
			continue
		was.set_zoom(big, ROOM)
		var pose := MiniPeople.pose(p.mode, _time * (0.6 if p.mode == "run" else 1.0) + float(p.along), p.facing)
		if p.mode in ["cheer", "look_up"]:
			# standing square on the ground, big enough here to see it
			pose.merge({"foot_l": Vector2(3.2, 0.0), "foot_r": Vector2(-3.2, 0.0)}, true)
		_people.show_pose(p.id, pose)
		_people.draw(ci, p.id, at)


## A round of log to sit on, [param u] menu units to a metre.
func _draw_seat(ci: CanvasItem, at: Vector2, u: float) -> void:
	var ink := Color("2a1b14")
	var px := 0.5
	var r := MiniArt.snap(Rect2(at + Vector2(-0.29, -0.42) * u, Vector2(0.58, 0.42) * u))
	var top := Vector2(r.get_center().x, r.position.y)
	var rx := r.size.x * 0.5
	var ry := maxf(u * 0.09, 1.0)
	SlackStage.oval(ci, Vector2(top.x, r.end.y), rx + px, ry + px, ink)
	ci.draw_rect(r.grow_individual(px, 0, px, 0), ink)
	SlackStage.oval(ci, Vector2(top.x, r.end.y), rx, ry, Color("6b4829"))
	ci.draw_rect(r, Color("6b4829"))
	# bark, lit from the right
	ci.draw_rect(MiniArt.snap(Rect2(r.end.x - rx * 0.5, r.position.y, rx * 0.5, r.size.y)), Color("92693d"))
	for i in 4:
		var x := r.position.x + rx * (0.3 + i * 0.42)
		ci.draw_rect(MiniArt.snap(Rect2(x, r.position.y + ry + fmod(i * 1.7, 2.0), px, r.size.y * (0.5 + 0.12 * (i % 3)))), Color("47301f"))
	# the sawn top and its rings
	SlackStage.oval(ci, top, rx + px, ry + px, ink)
	SlackStage.oval(ci, top, rx, ry, Color("d6bd88"))
	if u > 18.0:
		SlackStage.oval(ci, top, rx * 0.6, ry * 0.6, Color("b0925f"))
		SlackStage.oval(ci, top, rx * 0.45, ry * 0.45, Color("d6bd88"))


## The webbing from under the camera to the far tree, and whoever's on it.
func _draw_line_and_walker(ci: CanvasItem) -> void:
	_web.draw_anchor(ci, _stage.view, _stage.far_half(), _pal)
	_web.draw(ci, _stage.view, _pal)
	if _phase == Phase.SELECT:
		return
	var at := ((feet() + _offset * _body_scale()) * 2.0).round() * 0.5
	var box := _figure.rect_at(at)
	_light.rim_under_sil(ci, _figure.silhouette(), box)
	_figure.draw_at(ci, at)
	_light.tint_over_sil(ci, _figure.silhouette(), box, _time, state.progress * _stage.view.meters)
	if state.facing < 0 and not _figure.joints.is_empty():
		_light.lamp(ci, at + ((_figure.joints.head as Vector2) + Vector2(0, -2)) * _body_scale())


## What's in the air in front of everything, then the colour of the hour.
func _draw_air(ci: CanvasItem) -> void:
	_life.draw_front(ci, 0.0)
	_fx.draw(ci)
	_draw_wind(ci)
	_light.weather(ci, _time, 216.0)
	_light.grade(ci)


func _shake_offset() -> Vector2:
	if not Settings.screen_shake:
		return Vector2.ZERO
	return (Vector2(sin(_time * 53.0), cos(_time * 41.0)) * _shake * 1.5).round()


## Streaks of wind across the screen while a gust blows.
func _draw_wind(ci: CanvasItem) -> void:
	if _phase != Phase.WALK or not state.gusting():
		return
	var side := float(state.warning().get("side", 1))
	for i in 12:
		var speed := 260.0 + (i % 3) * 70.0
		var x := fposmod(i * 97.0 + _time * speed * side, SCREEN.x + 60.0) - 30.0
		var y := 40.0 + fposmod(i * 53.0, 200.0) + sin(_time * 3.0 + i) * 3.0
		ci.draw_rect(MiniArt.snap(Rect2(x, y, 16 + (i % 3) * 6, 0.5)), Color(0.961, 0.933, 0.878, 0.55))


func _draw_speech(ci: CanvasItem) -> void:
	if _speech.text == "" or is_travel():
		return
	var spec: Dictionary = ART.CROWD[_speech.who]
	var c: Dictionary = _crowd[_speech.who]
	var at := _spot(spec)
	if absf(at.x - 240.0) > 236.0 or _speech.age > SPEECH_TIME:
		return
	var v := _stage.view
	var tall := v.scale_at(v.z_of(float(spec.along) * v.meters + float(spec.past))) * (1.45 if spec.sit and c.cheer <= 0.0 and c.gasp <= 0.0 else 2.05)
	# out to their side, off the walker
	var out := signf(at.x - 240.0) * maxf(0.0, 104.0 - absf(at.x - 240.0))
	MiniArt.bubble(ci, at + Vector2(out, -tall - 3.0), _speech.text, SCREEN.x, 38.0)


func _button(keyboard: String, gamepad: String) -> String:
	return MenuInput.button(get_tree(), keyboard, gamepad)


## The name of a direction ("up", "down"): the key it's bound to, or the pad's.
func _key(id: String, pad: String) -> String:
	return _button(Settings.key_label(Settings.key_for(id)), pad)
