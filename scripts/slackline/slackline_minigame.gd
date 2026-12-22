class_name SlacklineMinigame
extends CanvasLayer
## The Camp 4 slacklines, seen from the side: webbing strung between pines in
## the campground, the walls across the Valley behind, climbers watching from
## the boulders, and a six-pack of King Cobra on the stump at the end of the
## Camp 4 line for whoever walks it first. The rules live in SlacklineState,
## the pictures in SlacklineArt and the overlays in SlacklineHud; this runs
## the screen and turns the keys into a push.
##
## Pick a line (three, each harder, the last unlocked by walking the Camp 4
## line), step on, and walk. Left/Right lean you back the other way; interact
## does a trick when you're steady. Each crossing wins a medal by score, and
## the best score and medal for each line are kept (Perks.record).
##
## Controls: Up/Down pick a line, interact walks it (and does tricks on it),
## cancel steps off, goes back to the lines, or leaves.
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
const RIG := preload("res://scripts/slackline/slackline_rig.gd")

enum Phase { SELECT, READY, WALK, FALL, RESULT }

const SCREEN := Vector2(480, 270)
## The results ignore keys for this long (seconds), so a trick or a save
## pressed as the walk ends doesn't skip them.
const RESULT_GRACE := 0.4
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
const OUTLINE := Color("15141c")
const WEB := Color("d8a63b")
const WEB_LIT := Color("f1cf6a")
const WEB_DARK := Color("ad7a22")
const PAD := Color("437f45")
const STEEL := Color("bdb8ae")
## What the climbers watching call out. Keys are SlacklineState events and
## the screen's own moments.
const BANTER := {
	"start": ["Eyes on the far tree!", "Soft knees. Breathe.", "Don't look at your feet!", "Arms up, shoulders loose!"],
	"halfway": ["Halfway! Smooth!", "That's the saggy bit. Easy now!", "Keep it going!"],
	"close_call": ["Whoa! Saved it!", "How are you still on?!", "Nice save!"],
	"trick": ["Yeah! %s!", "Style! %s!", "Do it again!"],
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

## The backdrop, trees, line and people (so the camera can move them) and the
## HUD over it (which stays put).
var _world: Control
var _canvas: Control
var _feel: SlacklineFeel
var _phase := Phase.SELECT
var _seed := -1
var _time := 0.0
var _phase_age := 0.0
var _chosen := 1
var _push := 0.0
var _ghost := 0.0
var _bounce := 0.0
## How the webbing hangs and moves, and the hardware and trees it is strung to.
var _rig := RIG.new()
var _last_quiver := 0.0
var _quiver := 0.0
var _shake := 0.0
var _fall_t := 0.0
## The edges of balance (SlacklineEdges): seconds since you came off, how, and
## what has already been felt (the landing); seconds since a close call; the
## webbing's dip where you left it.
var _fall_age := 0.0
var _fall_ctx := {}
var _stepped_off := false
var _landed := false
var _catch_age := 99.0
var _slapped := false
## How much of your weight is on the line while you step up (0..1).
var _weight := 0.0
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
var _back_tex: Texture2D
## The painted setting (SlacklineScenery.build) and where it is.
var _scene := {}
## What moves in it (SlacklineLife).
var _life: SlacklineLife
var region_id := ""
var hub_id := ""
var _clouds: Array[Texture2D] = []
var _trees := {}
var _stump_tex: Texture2D
var _stump_taken_tex: Texture2D
var _crowd: Array[Dictionary] = []
var _speech := {"text": "", "who": 0, "age": 99.0}
var _leaf_wait := 0.0
var _kit := {}
## The person: a posed, painted skeleton (scripts/slackline/rig), and the
## balance motion that moves it.
var _figure := SlackFigure.new()
## The Camp 4 crowd.
var _people := MiniPeople.new()
var _balance := SlackBalance.new()
## Seconds Down has been held on the line; past DOWN_HOLD you walk back.
var _down_held := 0.0
const DOWN_HOLD := 0.3
## HUD bookkeeping for the walk: tricks landed in a row without bailing, how
## many of each, the line's best score from before this walk.
var _streak := 0
var _streak_age := 9.0
var _trick_log := {}
var _best_before := 0


## Call before adding the node to the tree. A [param seed] of 0 or more makes
## the lines buck the same way every time (for tests). [param travel_line]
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
	_world = Control.new()
	UiScale.fit(_world)
	UiText.keep_plain(_world)
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_world.draw.connect(_draw_world)
	add_child(_world)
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
	walked = QuestLog.is_unlocked(WON)
	# a gold won before the quest that asks for one still counts
	if not QuestLog.is_unlocked(GOLD) and SlacklineState.LINES.any(func(l: Dictionary) -> bool: return medal_for(l.id) >= 3):
		QuestLog.unlocks.append(GOLD)
		QuestLog.changed.emit()
	_kit = {"climbing_shoes": Gear.carried("climbing_shoes"), "chalk_bag": Gear.carried("chalk_bag")}
	add_child(_figure)
	_paint()
	for i in ART.CROWD.size():
		_crowd.append({"cheer": 0.0, "gasp": 0.0})
	_chosen = _first_choice()
	line_id = SlacklineState.LINES[_chosen].id
	state = SlacklineState.new(_seed, line_id)
	_rig_update(0.0)
	Sound.play("ui_open")
	_feel = FEEL.new()
	add_child(_feel)
	_feel.start(self)
	if is_travel():
		begin(SlacklineState.TRAVEL)


## True when walking your own rigged line rather than a Camp 4 one.
func is_travel() -> bool:
	return not travel.is_empty()


## Paints the backdrop, trees and stump for the hour.
func _paint() -> void:
	_pal = ClimbSky.palette(GameClock.minutes / 60.0)
	_light = LIGHT.new(_pal)
	var snow := Seasons.snow_cover(-1, -1, -1, region_id if region_id != "" else "_here", hub_id)
	var prof := SCENERY.profile_for(region_id, hub_id)
	_scene = SCENERY.build(_pal, prof, 4, not is_travel(), snow)
	_life = LIFE.new()
	if is_travel():
		_life.trunks.assign([float(travel.span.x), float(travel.span.y)])
	_life.setup(prof, _scene, _pal, _seed, is_travel(), GameClock.season, snow)
	_clouds.clear()
	for i in 3:
		_clouds.append(MiniArt.texture(MiniArt.cloud(_pal, 40 + i)))
	var kinds: Array = travel.get("trees", [])
	for young in [false, true]:
		for side in 2:
			var kind: String = String(kinds[side]) if kinds.size() > side else ""
			var t := SCENERY.tree(_pal, kind, young, 9 + side * 31 + (5 if young else 0), GameClock.season, snow)
			_trees["%s%d" % [young, side]] = {"tex": MiniArt.texture(t.image), "foot": t.foot, "half": t.half}
	_stump_tex = MiniArt.texture(ART.stump(_pal, false))
	_stump_taken_tex = MiniArt.texture(ART.stump(_pal, true))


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
	_quiver = 0.0
	_last_quiver = 0.0
	_rig.snap()
	_fall_t = 0.0
	_fall_age = 0.0
	_stepped_off = false
	_down_held = 0.0
	_landed = false
	_slapped = false
	_catch_age = 99.0
	_shown_score = 0.0
	_ghost = state.lean
	_popups.clear()
	new_best = false
	last_medal = 0
	prize_now = false
	_streak = 0
	_streak_age = 9.0
	_trick_log = {}
	_best_before = best_for(line_id)
	_set_phase(Phase.READY)
	_rig_update(0.0)
	Sound.play("ui_select")
	Sound.play("slack_twang", -6.0, 0.05, 1.2)
	_feel.on_begin()
	if attempts == 1 or _rng.randf() < 0.4:
		_say("start")
	# the first visits, a card names the lean and the trick (Lessons)
	Lessons.begin("slackline")
	Lessons.wait(true)
	_was_tipping = false
	return true


## Skips the "Ready... Walk!" beat (tests, and a second press of interact).
func go() -> void:
	if _phase == Phase.READY:
		_set_phase(Phase.WALK)


## Leaned past steady this walk (the lesson waits to see you come back).
var _was_tipping := false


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
	_streak_age += delta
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
	_feel.apply(_world)
	match _phase:
		Phase.READY:
			if _phase_age >= READY_TIME:
				_set_phase(Phase.WALK)
		Phase.WALK:
			_walk(delta)
		Phase.FALL:
			_fall_t = minf(1.0, _fall_t + delta * 2.4)
			_quiver = maxf(0.0, _quiver - delta * 1.5)
			if _phase_age > SlacklineEdges.FALL_CARD_DELAY:
				_show_result()
		Phase.RESULT:
			_tally()
	_edges_clock(delta)
	_rig_update(delta)
	_shown_score = move_toward(_shown_score, float(state.score), maxf(400.0, absf(state.score - _shown_score) * 6.0) * delta)
	_world.queue_redraw()
	_canvas.queue_redraw()


## Times the edge moments: the person's recovery after coming off (it goes on
## under the results card), the landing thud, a close call's flourish, and
## the slap on the far tree.
func _edges_clock(delta: float) -> void:
	_catch_age += delta
	_weight = SlacklineEdges.mount(_phase_age).weight if _phase == Phase.READY else 0.0
	var fell := _phase == Phase.FALL or (_phase == Phase.RESULT and state.status == SlacklineState.Status.FELL)
	if fell:
		_fall_age += delta
		var f := SlacklineEdges.fall(_fall_age, _fall_ctx)
		if not _landed and _fall_age >= float(f.land):
			_landed = true
			var at := Vector2(feet().x + float(f.offset.x), ART.GROUND_Y + 6.0)
			_fx.dust(at, Color(0.839, 0.741, 0.533, 0.9), 6 if not _stepped_off else 3)
			Sound.play("step_wood", -4.0 if not _stepped_off else -10.0, 0.1, 0.8)
			if not _stepped_off:
				_shake = maxf(_shake, 0.35)
	elif _phase == Phase.RESULT and state.status == SlacklineState.Status.WALKED and not _slapped:
		if _phase_age >= SlacklineEdges.SLAP_TIME:
			_slapped = true
			Sound.play("step_wood", -4.0, 0.05, 0.7)
			_shake = maxf(_shake, 0.3)
			_fx.dust(feet() + Vector2(8, -28), Color(0.62, 0.45, 0.28, 0.9), 5)


func _walk(delta: float) -> void:
	_push = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	# right at the edge, time slows so there's a moment to save it
	var target := EDGE_SLOWMO if absf(state.lean) > SlacklineState.EDGE else 1.0
	_slowmo = move_toward(_slowmo, target, delta * 4.0)
	# the Timing assist (Settings) slows the whole walk, sway and all
	var dt := delta * _slowmo * Settings.pace() * _feel.time_scale()
	var before := state.progress
	# Down shares two jobs: tapped, it picks the next trick (like Up); held, you
	# walk backwards (SlackGait), so a pick waits to see which it is
	var down := Input.is_action_pressed("move_down") or Input.is_action_pressed("ui_down")
	if down:
		_down_held += delta
	elif _down_held > 0.0:
		if _down_held < DOWN_HOLD and not state.bounce.active and state.trick.is_empty() and state.status == SlacklineState.Status.WALKING:
			state.pick_trick(1)
			Sound.play("ui_move", -8.0)
		_down_held = 0.0
	state.step(dt, _push, _down_held >= DOWN_HOLD and not state.bounce.active)
	_balance.step(dt, state.lean, _push)
	if Lessons.current() == "slackline":
		var tip := absf(state.lean)
		if tip >= SlacklineState.STEADY_LEAN:
			_was_tipping = true
		elif _was_tipping and tip < SlacklineState.CENTER or state.progress > 0.35:
			Lessons.did("slackline", "lean")
		# Only invite a trick when the input would work.
		Lessons.wait(Lessons.step() == "trick" and not state.can_trick() and not Lessons.knows("slackline"))
	_ghost = lerpf(_ghost, state.lean, minf(1.0, delta * 6.0))
	# the line gives a little under each foot as it takes your weight
	for g in state.gait.take_events():
		if g.kind == "plant":
			_bounce = 1.0
			_rig.pluck(state.progress, 0.18, 0.1)
			_feel.on_step()
	_bounce = maxf(0.0, _bounce - delta * 5.0)
	_quiver = maxf(0.0, _quiver - delta * 2.0)
	for e in state.take_events():
		_on_event(e)


## Reacts to what happened on the line: sounds, shakes, callouts and the
## crowd.
func _on_event(e: Dictionary) -> void:
	var at := feet() + Vector2(0, -52)
	_feel.on_event(e)
	match str(e.kind):
		"buck":
			_quiver = 1.0
			_balance.kick(0.5 + float(e.kick) * 0.6)
			_shake = maxf(_shake, 0.6 + float(e.kick) * 0.4)
			Sound.play("slack_twang", -4.0 + float(e.kick) * 3.0, 0.08)
			Rumble.play("buck", 0.6 + float(e.kick) * 0.4)
			_fx.dust(feet() + Vector2(0, 1), Color(0.839, 0.741, 0.533, 0.8), 3)
		"gust":
			Sound.play("slack_gust", -2.0)
			Rumble.play("gust")
			if _rng.randf() < 0.6:
				_say("gust")
		"wobble":
			_streak = 0
			for c in _crowd:
				c.gasp = 0.6
		"close_call":
			_catch_age = 0.0
			_popup("Close call! +%d" % SlacklineState.CLOSE_CALL_POINTS, UI.WARN, _feel.to_screen(at), false)
			_score_pulse = 1.0
			Sound.play("climb_crux", -6.0, 0.02, 0.9)
			_cheer(0.9)
			_say("close_call")
		"flow":
			_popup("Flow x%d" % e.flow, UI.GOOD_DARK if e.flow == 2 else UI.GOLD, Vector2(SCREEN.x - 68, 52), false)
			_score_pulse = 1.0
			Sound.play("ui_select", -8.0, 0.0, 1.0 + 0.15 * e.flow)
		"trick":
			Lessons.did("slackline", "trick")
			_streak += 1
			_streak_age = 0.0
			_trick_log[str(e.name)] = int(_trick_log.get(str(e.name), 0)) + 1
			_popup("%s!" % e.name + (" x%d combo" % e.combo if int(e.get("combo", 0)) > 1 else ""), UI.GOLD, _feel.to_screen(at), true)
			_popup("+%d" % e.points if int(e.points) > 0 else "Walk on for more points", UI.CREAM, _feel.to_screen(at + Vector2(0, 14)), false)
			_score_pulse = 1.0
			_fx.chalk(feet() + Vector2(0, -20), 10)
			Sound.play("climb_crux", -3.0)
			_cheer(1.2)
			_say("trick", e.name)
		"trick_fail":
			_popup("Bailed the %s" % str(e.name).to_lower(), UI.CREAM_SOFT, _feel.to_screen(at), false)
			_streak = 0
		"milestone":
			if int(e.quarter) == 2:
				# The crowd still cheers when a lesson occupies the callout space.
				if not _lesson_active():
					_popup("Halfway!", UI.CREAM, Vector2(SCREEN.x / 2.0, 70), true)
				_say("halfway")
				_cheer(0.8)
			Sound.play("ui_move", -6.0)
		"fell":
			_fall_ctx = {"side": state.fell_to if state.fell_to != 0 else 1, "stepped": _stepped_off,
				"speed": clampf(absf(state.lean_speed) / 2.0, 0.0, 1.0),
				"height": maxf(ART.GROUND_Y + 6.0 - feet().y, 14.0)}
			_fall_age = 0.0
			_landed = false
			_set_phase(Phase.FALL)
			_fall_t = 0.0
			_quiver = 1.0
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
			_quiver = maxf(_quiver, impact * 0.7)
			_balance.kick(0.3 + impact * 0.8)
			_fx.dust(feet() + Vector2(0, 1), Color(0.839, 0.741, 0.533, 0.6), 2 + int(impact * 3.0))
			Sound.play("step_wood", -12.0 + impact * 8.0, 0.1, 0.8 + impact * 0.2)
			if impact > 0.6:
				Sound.play("slack_twang", -10.0, 0.08)
				Rumble.play("buck", 0.3 + impact * 0.3)
		"big_air":
			_popup("Big air!" + (" +%d" % int(e.points) if int(e.points) > 0 else ""), UI.GOLD, _feel.to_screen(at), false)
			_score_pulse = 1.0
		"too_low":
			_popup("Too low for a %s" % str(e.name).to_lower(), UI.CREAM_SOFT, _feel.to_screen(at), false)


## The far tree: the line's walked. Scores it, and the first time on the
## Camp 4 line the six-pack is yours.
func _finish_walk() -> void:
	_slowmo = 1.0
	if line_id == PRIZE_LINE and not QuestLog.is_unlocked(WON):
		QuestLog.unlocks.append(WON)
		Inventory.add(PRIZE, PRIZE_COUNT)
		won_prize = true
		prize_now = true
		QuestLog.changed.emit()
	if line_id == PRIZE_LINE:
		walked = true
	Perks.note("slackline_crossings")
	Sound.play("climb_topout")
	Rumble.play("top")
	_fx.confetti(feet() + Vector2(0, -30), 50)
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
	if state.tricks_landed > 0:
		rows.append(["Tricks x%d" % state.tricks_landed, state.trick_points])
	if state.close_calls > 0:
		rows.append(["Close calls x%d" % state.close_calls, state.close_calls * SlacklineState.CLOSE_CALL_POINTS])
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
			note = "Gold at %d. Land your tricks with flow up for the big points." % l.gold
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
		note = "You stepped off %s. Hold the key away from the way you're tipping, and watch for the arrows: they show which way the next buck will throw you." % where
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
			if vertical != 0 and state.bounce.active:
				pass # up and down are the air tricks' stick while you bounce
			elif vertical > 0:
				pass # Down: a tap picks the next trick, a hold walks you back (_walk)
			elif vertical != 0:
				# up and down choose the trick; E does it
				if state.trick.is_empty() and state.status == SlacklineState.Status.WALKING:
					state.pick_trick(vertical)
					Sound.play("ui_move", -8.0)
			elif back:
				# stepping off on purpose: down you hop
				_stepped_off = true
				state.status = SlacklineState.Status.FELL
				state.fell_to = -1 if state.lean < 0.0 else 1
				_on_event({"kind": "fell", "side": state.fell_to})
			elif go_key and state.bounce.active:
				var stick := int(signf(Input.get_action_strength("move_down") - Input.get_action_strength("move_up")))
				if state.dynamic_trick(stick):
					Sound.play("ui_select", -6.0)
			elif go_key and state.start_trick():
				Sound.play("ui_select", -6.0)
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
	_speech = {"text": text, "who": _rng.randi() % ART.CROWD.size(), "age": 0.0}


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
	if not is_travel() and _rng.randf() < delta * (4.0 if ClimbProps.night_amount(_pal) > 0.4 else 1.5):
		_fx.spawn(ART.FIRE + Vector2(_rng.randf_range(-3, 3), -6), Vector2(_rng.randf_range(-4, 4), _rng.randf_range(-26, -14)), _rng.randf_range(0.6, 1.2), Color(0.969, 0.651, 0.29, 0.9), 1, -4.0)


# ---------------------------------------------------------------- drawing

## The line on screen: tree x positions, anchors, height and sag.
func _line() -> Dictionary:
	return state.line if _phase != Phase.SELECT else SlacklineState.LINES[_chosen]


func _anchors(l: Dictionary) -> Array[Vector2]:
	var young := _young(l)
	var left: Dictionary = _trees.get("%s0" % young, {})
	var right: Dictionary = _trees.get("%s1" % young, {})
	var inset_l := float(left.get("half", 5.0 if young else 10.0))
	var inset_r := float(right.get("half", 5.0 if young else 10.0))
	return [Vector2(float(l.span.x) + inset_l + _rig.anchor_dx(0), l.line_y), Vector2(float(l.span.y) - inset_r - _rig.anchor_dx(1), l.line_y)]


## Where the walker stands, in screen pixels (their feet on the line).
func feet() -> Vector2:
	var a := _anchors(state.line)
	var x := lerpf(a[0].x, a[1].x, state.progress)
	return Vector2(x, float(state.line.line_y) + _rig.dip_at(state.progress) - 1.0)


## How far below the anchors the walker's feet press the line (px), before
## the webbing's own ripples move it.
func _foot_dip() -> float:
	return float(state.line.sag) * state.sag() + 3.0 + _bounce * 2.0 * state.sag() + state.bounce.dip + _weight * 3.0


## True while somebody stands on the line (or just finished it).
func _on_line() -> bool:
	return _phase in [Phase.READY, Phase.WALK] or (_phase == Phase.RESULT and state.status == SlacklineState.Status.WALKED)


## Moves the webbing: it holds its shape, and ripples run along it from the
## walker's steps, a buck or a landing, and settle.
func _rig_update(delta: float) -> void:
	var l := _line()
	var on_line := _on_line()
	# a quiver that has just been set is a knock on the line at the walker
	if _quiver > _last_quiver + 0.05:
		_rig.pluck(state.progress, 1.0)
		_rig.sway(0.6)
	_last_quiver = _quiver
	_rig.anchor_h = float(ART.GROUND_Y) - float(l.line_y)
	var wind := 1.0 if _phase == Phase.WALK and state.gusting() else 0.0
	_rig.update(delta, float(l.sag), state.progress, _foot_dip() + 1.0 if on_line else 0.0, on_line, wind, state.sag() if on_line else 0.0)


## The painted scene: backdrop, trees, line, walker, crowd and weather. It is
## the Control the camera (SlacklineFeel) moves.
func _draw_world() -> void:
	var ci := _world
	ci.draw_set_transform(_shake_offset(), 0.0, Vector2.ONE)
	ci.draw_texture(_scene.sky, Vector2.ZERO)
	_draw_clouds(ci)
	_light.sky(ci, _time)
	_draw_layers(ci)
	_life.draw_back(ci, _slide() * SCENERY.PARALLAX.mid * SCENERY.MARGIN)
	var l := _line()
	_light_ground(ci, l)
	var anchors := _anchors(l)
	_rig.draw_shadow(ci, anchors[0], anchors[1], ART.GROUND_Y, _pal)
	if not is_travel():
		_draw_fire(ci)
		_draw_crowd(ci)
	_draw_trees(ci, l)
	if l.id != "long" and l.id != SlacklineState.TRAVEL:
		ci.draw_texture(_stump_tex if not walked else _stump_taken_tex, Vector2(ART.STUMP_X - 16, ART.GROUND_Y - 36))
	var on_line := _on_line()
	_draw_webbing(ci, l, on_line)
	if _phase == Phase.SELECT:
		pass
	elif _phase == Phase.FALL or (_phase == Phase.RESULT and state.status == SlacklineState.Status.FELL):
		_draw_fallen(ci)
	else:
		_draw_walker(ci)
	_draw_front(ci)
	_fx.draw(ci)
	_draw_wind(ci)
	_draw_night(ci)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_speech(ci)


## The overlays: callouts, the meter and plates, and the cards.
func _draw_screen() -> void:
	var ci := _canvas
	if _phase != Phase.SELECT:
		HUD.popups(ci, _popups)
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


## How far along the walk, -1 (first tree) to 1 (far tree): the layers slide
## against each other by it.
func _slide() -> float:
	if state == null or _phase == Phase.SELECT:
		return 0.0
	return clampf(state.progress * 2.0 - 1.0, -1.0, 1.0)


## The skyline, woods and ground, each sliding a little against the others.
func _draw_layers(ci: CanvasItem) -> void:
	var s := _slide()
	for layer: Dictionary in _scene.layers:
		var x := roundf(-SCENERY.MARGIN + s * float(layer.par) * SCENERY.MARGIN) if float(layer.par) != 0.0 or (layer.tex as Texture2D).get_width() > 480 else 0.0
		ci.draw_texture(layer.tex, Vector2(x, 0))


## The grass and ferns close to you, over the walker.
func _draw_front(ci: CanvasItem) -> void:
	var f: Dictionary = _scene.front
	ci.draw_texture(f.tex, Vector2(roundf(-SCENERY.MARGIN + _slide() * float(f.par) * SCENERY.MARGIN), 0))
	_life.draw_front(ci, _slide() * float(f.par) * SCENERY.MARGIN)


func _draw_walk_hud(ci: CanvasItem) -> void:
	if _phase == Phase.WALK:
		HUD.edge_tint(ci, state.lean)
		HUD.body_cue(ci, feet(), state.lean, _time)
	HUD.meter(ci, state, _ghost, _time, _shake * 0.6 if Settings.screen_shake else 0.0)
	HUD.plate(ci, state.line, state, medal_for(line_id) if not is_travel() else 0)
	HUD.score_box(ci, state, int(_shown_score), _score_pulse, _best_before)
	HUD.streak(ci, _streak, _streak_age)
	HUD.assist_tag(ci)
	if _phase == Phase.WALK:
		# Keep the body cue and meter visible. The lesson owns the words until
		# it finishes, unless the player starts a trick or bounce themselves.
		if state.bounce.active:
			_draw_bounce_hint(ci)
		elif not state.trick.is_empty() or _offer_trick():
			HUD.trick_prompt(ci, state, _button("E", "A"), _time)
			_draw_bounce_hint(ci)


func _offer_trick() -> bool:
	return state.can_trick() and not _lesson_active()


func _lesson_active() -> bool:
	return Settings.tips and Lessons.current() == "slackline"


## What the jump key does: a nudge to bounce, then the air tricks while you do.
func _draw_bounce_hint(ci: CanvasItem) -> void:
	var b := state.bounce
	var jump := _button("Space", "X")
	var e := _button("E", "A")
	if b.active:
		if b.air:
			HUD.hint(ci, "[%s] Jump 180    [Down+%s] Butt bounce    [Up+%s] Chest bounce" % [e, e, e], SCREEN.y - 48, 1.0)
		else:
			HUD.hint(ci, "[%s] Pump at the bottom    [%s] Surf" % [jump, e], SCREEN.y - 48, 1.0)
	elif state.tricks_landed == 0 and state.progress > 0.1 and state.progress < 0.9 and state.can_trick():
		HUD.hint(ci, "[%s] Bounce" % jump, SCREEN.y - 48, 0.7)


## "Drop knee x3 · Sit down x2": what you landed, for the results card.
func _trick_summary() -> String:
	var parts: PackedStringArray = []
	for t: Dictionary in SlacklineState.TRICKS:
		var n := int(_trick_log.get(str(t.name), 0))
		if n > 0:
			parts.append("%s x%d" % [t.name, n])
	for name in _trick_log:
		if not SlacklineState.TRICKS.any(func(t: Dictionary) -> bool: return t.name == name):
			parts.append("%s x%d" % [name, _trick_log[name]])
	return " · ".join(parts)


func _select_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for l: Dictionary in SlacklineState.LINES:
		rows.append({"line": l, "open": is_open(l.id), "medal": medal_for(l.id), "best": best_for(l.id)})
	return rows


func _draw_clouds(ci: CanvasItem) -> void:
	var tint := Color(1, 1, 1, 0.35 if _pal.night else 0.9)
	for i in _clouds.size():
		var x := fposmod(60.0 + i * 170.0 + _time * (2.5 + i * 1.3), SCREEN.x + 140.0) - 70.0
		ci.draw_texture(_clouds[i], Vector2(x, 14.0 + i * 22.0).round(), tint)


## The campfire: flickering flames in the ring, and their glow after dark.
func _draw_fire(ci: CanvasItem) -> void:
	var f := ART.FIRE
	var night := ClimbProps.night_amount(_pal)
	if night > 0.1:
		for k in 3:
			var r := 26.0 - k * 7.0 + sin(_time * 9.0) * 1.5
			ci.draw_circle(f + Vector2(0, -4), r, Color(0.969, 0.651, 0.29, 0.06 * night * (k + 1)))
	for i in 5:
		var h := 4.0 + absf(sin(_time * (7.0 + i * 1.7) + i * 2.1)) * (6.0 + night * 3.0)
		var x := f.x - 5 + i * 2.5
		ci.draw_rect(Rect2(x - 1, f.y - 1 - h, 3, h), Color("d9772a"))
		ci.draw_rect(Rect2(x, f.y - 1 - h * 0.6, 1, h * 0.6), Color("f1cf6a"))


## Climbers watching: sitting until something happens, then up and cheering
## (or wincing).
func _draw_crowd(ci: CanvasItem) -> void:
	for i in ART.CROWD.size():
		var spec: Dictionary = ART.CROWD[i]
		var c: Dictionary = _crowd[i]
		var mode := "sit" if spec.sit else "look_up"
		if c.cheer > 0.0:
			mode = "cheer"
		elif c.gasp > 0.0:
			mode = "look_up"
		var at: Vector2 = spec.at
		var facing := signf(240.0 - at.x)
		_people.show_pose(spec.look, MiniPeople.pose(mode, _time + i * 1.7, facing))
		ci.draw_rect(Rect2(at + Vector2(-10, -1), Vector2(20, 2)), Color(0.082, 0.078, 0.11, 0.25))
		if spec.sit:
			_draw_seat(ci, at)
		_people.draw(ci, spec.look, at)


## A round of log to sit on.
func _draw_seat(ci: CanvasItem, at: Vector2) -> void:
	var r := Rect2(at + Vector2(-7, -11), Vector2(14, 11))
	MiniArt.box(ci, r, Color("6b4829"))
	ci.draw_rect(Rect2(r.position, Vector2(3, r.size.y)), Color("92693d"))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 2.5)), Color("d6bd88"))
	ci.draw_rect(Rect2(r.position + Vector2(4, 0.5), Vector2(6, 1)), Color("ad7a22"))


## True for a line strung between slim young trees (the short line, or a
## short rig of your own).
func _young(l: Dictionary) -> bool:
	return l.get("young", l.id == "short")


func _draw_trees(ci: CanvasItem, l: Dictionary) -> void:
	var young := _young(l)
	for side in 2:
		var t: Dictionary = _trees["%s%d" % [young, side]]
		var x: float = l.span.x if side == 0 else l.span.y
		_rig.draw_tree(ci, t.tex, t.foot, Vector2(x, ART.GROUND_Y), side, _light.tree_sway(_time, x, 2.2 if young else 3.4))


## The webbing and the hardware at each tree (SlacklineRig): the line hangs in
## a V under the walker's feet, or a gentle curve when nobody's on it, and a
## buck sends a ripple down it ahead of the shove.
func _draw_webbing(ci: CanvasItem, l: Dictionary, _on_line_now: bool) -> void:
	var a := _anchors(l)
	var small := _young(l)
	var trunk := float(_trees.get("%s0" % small, {}).get("half", 5.0 if small else 10.0))
	var bump := {}
	var w := state.warning() if _phase == Phase.WALK else {}
	if not w.is_empty() and w.kind == "buck":
		var from := 0.0 if state.progress > 0.5 else 1.0
		bump = {"u": lerpf(from, state.progress, float(w.t)), "amp": 2.5}
	var tx0: float = float(l.span.x) + _rig.anchor_dx(0)
	var tx1: float = float(l.span.y) - _rig.anchor_dx(1)
	var x_from := _rig.draw_anchor(ci, 0, tx0, trunk, a[0], _pal, small)
	var x_to := _rig.draw_anchor(ci, 1, tx1, trunk, a[1], _pal, small)
	_rig.draw_web(ci, a[0], a[1], x_from, x_to, _pal, bump)


## The pose for this moment on the line (a SlackPose): the balancing body, with
## a trick's pose laid over it, arms up at the end.
func _pose() -> Dictionary:
	if state.status == SlacklineState.Status.WALKED:
		var t := clampf(_phase_age / 0.5, 0.0, 1.0)
		return SlackPose.blend(_balance.pose(), SlackPose.make({"yaw": 0.0, "arm_l": 2.8, "arm_r": 2.8, "fore_l": 0.3, "fore_r": 0.3,
			"head": 0.0, "lean": 0.0, "torso": 0.0, "sway": 0.0, "drop": 0.0, "flex": 0.0}), t)
	var pose := _balance.pose()
	pose = _with_steps(pose)
	if state.bounce.active or state.bounce.surfing():
		return SlackDynamicPoses.apply(pose, state.bounce, _time)
	if not state.trick.is_empty():
		# the trick's own pose, eased in from the balancing body and out again
		var t := clampf(state.trick_age / float(state.trick.time), 0.0, 1.0)
		var held := SlackTrickPoses.held(str(state.trick.id), t, _time)
		if not held.is_empty():
			if not held.has("torso"):
				held["torso"] = pose.torso
			pose = SlackPose.blend(pose, SlackPose.make(held), SlackTrickPoses.envelope(t))
	return pose


## Feet along the line, from the walk's own footwork (SlackGait): one foot
## swings through low and reaches toe-first for the webbing while the other
## carries you, a foot hovers when you stall, and the hips dip a little as
## the weight rolls over. Figure px per metre of stride is kept small so a
## step reads heel-to-toe on the line.
const GAIT_PX_PER_M := 14.0
const GAIT_LIFT_PX := 3.5

func _with_steps(pose: Dictionary) -> Dictionary:
	var g := state.gait
	pose = pose.duplicate()
	var feet_px: Array[Vector2] = []
	for i in 2:
		var f := g.foot(i)
		var x := clampf(float(f.along) * GAIT_PX_PER_M, -8.0, 8.0)
		feet_px.append(Vector2(x, -float(f.lift) * GAIT_LIFT_PX))
	pose.foot_l = feet_px[0]
	pose.foot_r = feet_px[1]
	# weight sinks onto the stance leg mid-swing and rolls up at the plant
	var swing_lift := float(g.foot(g.swing).lift)
	pose.drop = float(pose.drop) + 0.4 + 0.7 * swing_lift
	return pose


func _draw_walker(ci: CanvasItem) -> void:
	var at := feet()
	var pose: Dictionary
	var offset := Vector2.ZERO
	var angle := 0.0
	if state.status == SlacklineState.Status.WALKED:
		# the far tree: a slap on the bark, a breather, then arms up
		var fin := SlacklineEdges.finish(_phase_age)
		pose = fin.pose
		offset = fin.offset
	elif _phase == Phase.READY:
		# stepping up from the ground beside the tree and finding your feet
		var m := SlacklineEdges.mount(_phase_age)
		pose = m.pose
		offset = m.offset
	else:
		pose = _pose()
		var reach := SlacklineEdges.reach_layer(state.progress)
		pose = SlacklineEdges.overlay(pose, reach.pose, reach.w)
		var save := SlacklineEdges.save_layer(state.lean, state.lean_speed, _time)
		pose = SlacklineEdges.overlay(pose, save.pose, save.w)
		var flourish := SlacklineEdges.catch_layer(_catch_age)
		pose = SlacklineEdges.overlay(pose, flourish.pose, flourish.w)
	_shadow(ci, at.x, absf(ART.GROUND_Y - at.y - offset.y))
	at.y -= state.bounce.lift()
	_figure.show_pose(pose)
	ci.draw_set_transform((at + offset).round() + _shake_offset(), angle, Vector2.ONE)
	var box := _figure.rect_at(Vector2.ZERO)
	_light.rim_under_sil(ci, _figure.silhouette(), box)
	_figure.draw_at(ci, Vector2.ZERO)
	_light.tint_over_sil(ci, _figure.silhouette(), box, _time, at.x)
	ci.draw_set_transform(_shake_offset(), 0.0, Vector2.ONE)
	var head := at + offset + Vector2(float(pose.sway) * 0.5, -(SlackRig.STAND_H + SlackRig.TORSO + 4.0) + float(pose.drop))
	_headlamp(ci, head, -1.0 if state.bounce.facing < 0 or state.backing else 1.0)


func _shake_offset() -> Vector2:
	if not Settings.screen_shake:
		return Vector2.ZERO
	return (Vector2(sin(_time * 53.0), cos(_time * 41.0)) * _shake * 1.5).round()


## A soft shadow on the dirt under the walker, smaller the higher they are.
func _shadow(ci: CanvasItem, x: float, height: float) -> void:
	var w := clampf(22.0 - height * 0.12, 8.0, 22.0)
	ci.draw_rect(Rect2(x - w / 2.0, ART.GROUND_Y + 3, w, 2), Color(0.082, 0.078, 0.11, 0.28))
	ci.draw_rect(Rect2(x - w / 4.0, ART.GROUND_Y + 3, w / 2.0, 2), Color(0.082, 0.078, 0.11, 0.2))


## After dark, a headlamp that lights the line ahead (see SlacklineLight).
func _headlamp(ci: CanvasItem, head: Vector2, facing := 1.0) -> void:
	_light.headlamp(ci, head, float(state.line.line_y), signf(facing), _time)


## Streaks of wind across the screen while a gust blows.
func _draw_wind(ci: CanvasItem) -> void:
	if _phase != Phase.WALK or not state.gusting():
		return
	var side := float(state.warning().get("side", 1))
	for i in 10:
		var speed := 260.0 + (i % 3) * 70.0
		var x := fposmod(i * 97.0 + _time * speed * side, SCREEN.x + 60.0) - 30.0
		var y := 30.0 + fposmod(i * 53.0, 190.0) + sin(_time * 3.0 + i) * 3.0
		ci.draw_rect(Rect2(x, y, 16 + (i % 3) * 6, 1), Color(0.961, 0.933, 0.878, 0.45))


## The weather in front of everything, then the colour of the hour over it.
func _draw_night(ci: CanvasItem) -> void:
	_light.weather(ci, _time, ART.GROUND_Y)
	_light.grade(ci)


## What the light puts on the dirt: the trees' and the walker's shadows and
## the sun dappling through the canopy.
func _light_ground(ci: CanvasItem, l: Dictionary) -> void:
	var trunk := float(_trees.get("%s0" % _young(l), {}).get("half", 5.0 if _young(l) else 10.0))
	var tall := 150.0 if _young(l) else 330.0
	var trees := [{"x": l.span.x, "half": trunk, "height": tall}, {"x": l.span.y, "half": trunk, "height": tall}]
	var walker := Vector2.ZERO
	var stand := 1.0
	if _phase in [Phase.READY, Phase.WALK] or (_phase == Phase.RESULT and state.status == SlacklineState.Status.WALKED):
		walker = feet()
		stand = 1.0 - clampf(float(_figure.pose.get("drop", 0.0)) / 40.0, 0.0, 0.6)
	_light.ground(ci, _time, float(ART.GROUND_Y), trees, _anchors(l), walker, stand)


## Off the line: a quick tip to one side, then dusting off in the dirt.
func _draw_fallen(ci: CanvasItem) -> void:
	var start := feet()
	var ground := ART.GROUND_Y + 6.0
	var f := SlacklineEdges.fall(_fall_age, _fall_ctx)
	var at := start + Vector2(f.offset)
	at.y = minf(at.y, ground)
	_shadow(ci, at.x, ground - at.y)
	_figure.show_pose(f.pose)
	ci.draw_set_transform(at.round() + _shake_offset(), float(f.angle), Vector2.ONE)
	_figure.draw_at(ci, Vector2.ZERO)
	ci.draw_set_transform(_shake_offset(), 0.0, Vector2.ONE)


func _draw_speech(ci: CanvasItem) -> void:
	if _speech.text == "" or _phase == Phase.SELECT or is_travel():
		return
	var spec: Dictionary = ART.CROWD[_speech.who]
	ClimbHud.speech(ci, spec.at + Vector2(0, -8), _speech.text, "", _speech.age)


func _button(keyboard: String, gamepad: String) -> String:
	return MenuInput.button(get_tree(), keyboard, gamepad)
