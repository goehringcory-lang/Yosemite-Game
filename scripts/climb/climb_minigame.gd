class_name ClimbMinigame
extends CanvasLayer
## The climbing screen. The rules live in ClimbState; this draws them and turns
## input into moves.
##
## The view is a granite wall seen face-on, its ragged right edge against the
## sky, with the real skyline of the route behind it. The climber works up the
## face on a rope that runs down through every quickdraw, cam or old piton to
## the belayer on the ledge. The wall scrolls as you climb, the far ridges
## sink as you gain height, and the light follows the time of day.
##
## Before the climb a route card shows the line, the gear and the food. At a
## crux there's a short skill check (miss it and you eat before you try again); at a belay you can eat; on a wall, nights
## are spent on a ledge or a portaledge.
##
## Some cruxes are longer games with rules of their own (ClimbCheck): the King
## Swing, a layback up a flake; and on a big wall an aid move means nailing
## a pin (NailCheck), and each belay hauling the bag (HaulCheck). They play
## in the crux phase too. Moves are played on the wall with the climber's own
## body (ClimbCruxStage); work with gear has a panel (ClimbCheckHud).
##
## The wall is alive (WallMoments): stones, gusts, loose holds, and company
## in the cracks. Hold Down to tuck in. When you come off you get one chance a
## pitch to hang on (SaveCheck), and Shift + an arrow throws for a hold two
## rows up (ThrowCheck).
##
## Controls: arrows climb (up = straight up, left/right = up-left/up-right).
## A move is a reach (ClimbReach): hold the arrow and the hand goes for the
## hold, let go to grab it. Left reaches with the left hand, right with the
## right, and up brings the low hand up to match; alternate hands for a
## clean sequence. The Climbing moves assist (Settings) makes it two taps,
## or a plain press;
## use tool = clip a bolt or place a cam; interact = eat (at a belay ledge),
## shake out (on a jug, when pumped) or chalk up (on the wall); Shift + an arrow = aid a hard move or jug a fixed
## rope (when you have the gear), or throw; Down = tuck in, or read the line;
## cancel = retreat (asks first).

## Emitted when the player leaves the screen after topping out or retreating.
signal finished(success: bool, minutes: int)

const Stage := preload("res://scripts/climb/art/climb_crux_stage.gd")
const L := preload("res://scripts/climb/art/climb_layout.gd")
const UI := preload("res://scripts/climb/art/climb_ui.gd")

enum Phase { INTRO, CLIMB, CRUX, NIGHT, PAUSE, RESULT }

const SCREEN := Vector2(480, 270)
## A crux check ignores input for this long when it starts.
const CRUX_GRACE := 0.35
## ...but a slip gives you no such time.
const SAVE_GRACE := 0.12
## On a swing (SwingCheck) the climber hangs this far below the pivot.
const SWING_RADIUS := 60.0
## A haul bag starts this far below where it hangs from the anchor.
const HAUL_DROP := 64.0
## A dyno's fill rises this fraction as fast as the timing marker moves:
## you're reading one rise, not a sweep you can watch go by.
const DYNO_SPEED := 0.7
## Seconds a perfect crux holds still, and the run of perfects that has the
## belayer call out the flow.
const HITSTOP := 0.08
## The first pitch's look up the line: wait, rise, hold, come back (seconds).
const SCOUT_TIMES := [0.5, 1.3, 0.9, 1.0]
## How long the topo sketch takes to draw itself, and when it fades.
const TOPO_DRAW := 1.2
const TOPO_FADE := Vector2(3.5, 5.0)
## Feet of height at which the altimeter calls out a mark at a belay.
const HEIGHT_MARK_FT := 500
## The feet at which the wall feels fully exposed (wind up, valley quiet).
const EXPOSED_FT := 1500.0
## The view past the wall sinks with the square root of your height in feet,
## all the way at this many: the first hundred feet drop the valley floor
## fast, and the Nose's upper pitches look down on the whole Valley.
const VIEW_FT := 3000.0
## After the top-out vista, any key brings the result card after this long;
## it comes up on its own after the longer one.
const SUMMIT_SKIP := 1.8
const SUMMIT_HOLD := 9.0
## The hour a night on the wall is drawn at, and how high the Valley's floor
## lies (metres above the sea), where its campfires burn.
const NIGHT_HOUR := 22.0
const VALLEY_FLOOR_M := 1212.0
## How often (s) the country beside the wall draws again for its clouds, its
## water and its stars alone.
const COUNTRY_TICK := 1.0 / 15.0
## The part of the 960x540 screen on the route card's postcard, and how far
## below the top it is taken from (0 the top, 1 the foot).
const CARD_SHOT := Rect2i(528, 28, 432, 244)
const CARD_BELOW := 0.65
const FLOW_CALL := 3
## The top of the gear tray along the bottom. A belayer whose feet sink below
## this is off the bottom of the picture, not half hidden behind the tray.
const TRAY_TOP := 237.0

const ROPE := Color("b3362b")
const ROPE_LIT := Color("d9772a")
const ROPE_DARK := Color("b3362b")
const STEEL := Color("bdb8ae")
const STEEL_DARK := Color("6a6a70")
const OUTLINE := Color("15141c")

var state: ClimbState
var route: RouteData
var profile: Dictionary
var belayer_look: Dictionary

var _canvas: Control
## On High graphics the sky and the wall are drawn on canvas items of their
## own under _canvas, so real light (ClimbLight) falls on the wall alone.
var _back: Control
var _wall_view: Control
## The country beside the wall, painted from the real terrain at the foot of
## this climb (tools/vistas/bake.py "wall_<route>"), when there is one. It
## falls away below you as you go up; without one ClimbVista paints the view.
## It draws in a viewport of its own, a pixel to a pixel, and only as often as
## it changes: finding what's in sight from part of the way up is slow work,
## too slow to do over at every pixel of a big window.
var _country: VistaPicture
var _country_shot: SubViewport
var _country_view: TextureRect
## Where it was last drawn from ({lower, origin}), and how long ago.
var _country_from := {}
var _country_age := 0.0
## The light it was last put in: the hour, and how much of a storm is on it.
var _country_hour := -1.0
var _country_storm := -1.0
var _light: ClimbLight
var _phase := Phase.INTRO
var _pal: Dictionary
var _sky_tex: Texture2D
var _clouds: Array[Texture2D] = []
## The route card's picture of the view: painted, or the real view laid over
## the card (see _add_postcard).
var _postcard: Texture2D
var _card_view: TextureRect
var _layers: Array[Dictionary] = []
var _falls: Array[Dictionary] = []
var _wall_tex: Texture2D
var _wall_edge := PackedInt32Array()
## The wall's outer outline against the view: past the front arete, the
## turned side face (ClimbRock._side_face).
var _wall_outline := PackedInt32Array()
var _wall_gap := Rect2i()
var _wall_pitch := -1
var _fx := ClimbFx.new()
## The row the view is centered on; eases toward the climber.
var _view_row := 0.0
## The climber's drawn position in (column, row), easing between holds.
var _shown := Vector2.ZERO
var _from := Vector2.ZERO
var _move_t := 1.0
var _move_dur := MOVE_TIME
var _reach := 0
var _step := 0
var _time := 0.0
var _fade := 0.0
var _start_minutes := 0
## The route card's food to bring (see _recommended_food), -1 until worked out.
var _food_to_bring := -1
## Storm rain: drops a second (as 5 a frame was at 60 fps), and those owed.
const RAIN_PER_SECOND := 300.0
var _rain_due := 0.0
var _kit := {}
var _pose_mode := "wall"
var _act_t := 1.0
var _act_kind := ""
var _card_age := 0.0
var _result_age := 0.0
var _result_delay := -1.0
var _toast_text := ""
var _toast_age := 99.0
var _banner_age := 99.0
const BANNER_LEAVE := 3.35 ## where pitch_banner starts sliding out (it ends at 3.6)
var _speech_text := ""
var _speech_age := 99.0
var _stamina_flash := 0.0
var _shake := 0.0
var _crux := {}
var _crux_grace := 0.0
var _crux_result := ""
var _crux_result_age := 99.0
var _night := {}
var _night_age := 0.0
## The Valley's campfires below you that night (menu pixels), on the real view.
var _fires := PackedVector2Array()
var _lightning := 0.0
var _next_lightning := 4.0
var _bird_phase := 0.0
## A peregrine falcon stooping past a big wall now and then: seconds until
## the next, and how far through its dive one is (below 0 when none is).
var _falcon_wait := 0.0
var _falcon_t := -1.0
var _falcon_from := Vector2.ZERO
var _won_line := ""
## Perfect cruxes in a row ("Flow"), and the longest run this climb.
var flow := 0
var best_flow := 0
## The move being reached for, or null (see ClimbReach).
var reaching: ClimbReach
## How the last move was grabbed: "perfect", "good" or "sloppy" ("" before
## the first). The climber's poses read it, with reach_hand/reach_progress.
var last_grab := ""
## Clean moves in a row (not sloppy, not a bump); every FLOW_EASE eases the
## pump, and from FLOW_EASE on the next crux's green is a little wider.
var move_flow := 0
var best_move_flow := 0
var _grab_age := 99.0
var _grab_at := Vector2.ZERO
var _reach_action := ""
var _reach_taught := false
## What the wall is doing around you (stones, gusts, company).
var moments := WallMoments.new()
## Down is held with something on its way: you're tucked in against the rock.
var tucked := false
## How far the crux being played has moved your body (ClimbCruxStage.body).
var _stage_off := Vector2.ZERO
## Seconds since a throw landed (the feet swing back in), and its way.
var _land_age := 99.0
var _land_side := 0
## The way a leap in the air is going, or 0 straight up.
var _leap_side := 0
var _leapt := false
var _knock := 0.0
var _heart_wait := 0.0
var _breath_wait := 1.0
const FLOW_EASE := 5
const FLOW_CRUX_WINDOW := 0.02
## A beat's pause on a perfect crux: the climber and the sparks hold still.
var _hitstop := 0.0
## Reading the line: 0 with the view on the climber, 1 looking up the pitch
## to its anchor. Hold Down to look; the first pitch looks once on its own.
var _look := 0.0
## Seconds into the first pitch's look up the line, or -1.
var _scout_t := -1.0
## Seconds since this pitch started, for the topo sketch drawing itself in.
var _pitch_age := 99.0
## The rope's bounce after a fall, 1 fading to 0.
var _twang := 0.0
## Seconds since topping out (the vista), or -1.
var _summit_age := -1.0
## The real view from the top of this climb, painted from the park's terrain
## (tools/vistas/bake.py "topout_<route>"), when there is one; and the layer
## that draws you, the words and the cards over it.
var _summit_pic: VistaPicture
var _front: Control
## Where the painted view starts and ends its slow pan (panorama art pixels).
var _summit_pan := Vector2.ZERO
var _summit_lit := false
## The painted row (art pixels) to hold a third of the way down the screen.
var _summit_peak := 0.0
var _summit_cam := Vector2.ZERO
## Where you and your partner stand in the painted view (panorama art pixels).
var _summit_spots: Array[Vector2] = []
## A height reached at a belay ("1,000 ft"), and how long it's shown.
var _height_mark := ""
var _height_mark_age := 99.0
## The route's record before this climb (Achievements.sends), for "New best"
## on the result card.
var _record_before := {}
var _seed := -1
## True while a roof pitch is showing: the picture runs sideways.
var _roof := false
var _roof_info := {}


## Call before adding the node to the tree.
func setup(p_route: RouteData, seed := -1) -> void:
	route = p_route
	_seed = seed
	_kit = Gear.carried_all()
	state = ClimbState.new(route, Gear.carried("cam"), seed, _kit)
	state.smearing = Wardrobe.perk("smear")
	state.interactive = true
	state.live = true
	# Your real rack, size by size, and any booty still stuck on this route.
	state.set_rack(ClimbRack.from_gear())
	state.set_booty(WallBooty.waiting(route.id))
	state.conditions = WallWeather.today(route.id)
	_record_before = Achievements.sends.get(route.id, {}).duplicate()


func _ready() -> void:
	layer = 20
	UiScale.layer(self)
	add_to_group("climb_screen") # Sound plays the wind while it's up
	profile = ClimbProfiles.get_profile(route.id)
	belayer_look = ClimbProfiles.belayer_look(route)
	# The wall draws on its own canvas item with its own shader on every
	# setting: on High the sun and the headlamp light it (ClimbLight); on
	# both it carves the stone's fine relief along its granite ramp.
	_add_country()
	_back = _screen_item(_draw_back)
	_wall_view = _screen_item(_draw_wall_view)
	if LitSprites.active():
		_light = ClimbLight.new()
		_wall_view.material = _light.wall_material
		_wall_view.light_mask = LitSprites.LIT_LAYER
	else:
		_wall_view.material = ShaderMaterial.new()
		(_wall_view.material as ShaderMaterial).shader = ClimbLight.SHADER
	_canvas = _screen_item(_draw_screen)
	if _light:
		_canvas.add_child(_light)
	_add_summit_view()
	_add_postcard()
	_start_minutes = GameClock.minutes
	state.start_minutes = _start_minutes
	_paint_scenery()
	_shown = Vector2(state.col, state.row)
	_from = _shown
	_view_row = state.row
	_events()


func _screen_item(painter: Callable) -> Control:
	var item := Control.new()
	UiScale.fit(item)
	UiText.keep_plain(item)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	item.draw.connect(painter)
	add_child(item)
	return item


## For tools and tests: go straight to the climb.
func skip_intro() -> void:
	if _phase == Phase.INTRO:
		_phase = Phase.CLIMB
		_banner_age = 0.0
		_pitch_age = 0.0
		_plan_moments()
		_speak("start")
		var note := state.crack_note()
		if note != "":
			_toast(note)
		if not route.boulder and state.pitch == 0:
			_scout_t = 0.0


func _process(delta: float) -> void:
	_time += delta
	_card_age += delta
	_toast_age += delta
	_banner_age += delta
	_speech_age += delta
	_crux_result_age += delta
	_grab_age += delta
	_bird_phase += delta
	_update_falcon(delta)
	_stamina_flash = maxf(_stamina_flash - delta * 3.0, 0.0)
	_shake = maxf(_shake - delta * 18.0, 0.0)
	_act_t = minf(_act_t + delta / 0.35, 1.0)
	_lightning = maxf(_lightning - delta * 5.0, 0.0)
	# The hit-stop: a perfect crux holds the moment for a beat.
	var anim_delta := delta
	if _hitstop > 0.0:
		_hitstop -= delta
		anim_delta = 0.0
	if _move_t < 1.0:
		_move_t = minf(_move_t + anim_delta / _move_dur, 1.0)
		_shown = _move_at(_move_t)
		if _move_t >= 1.0 and _move_kind == "leap":
			_land()
	else:
		_shown = Vector2(state.col, state.row)
	_ease_lift(anim_delta)
	_land_age += anim_delta
	_knock = maxf(_knock - delta * 4.0, 0.0)
	_ease_stage(anim_delta)
	_replay_buffer(delta)
	_update_moments(anim_delta)
	_body_sounds(delta)
	_update_look(delta)
	_pitch_age += delta
	_height_mark_age += delta
	_twang = maxf(_twang - delta * 1.1, 0.0)
	if _summit_age >= 0.0:
		_summit_age += delta
	# The view drops with a fall, but once the rope has caught it holds on
	# the catch, so the bounce plays in a still frame.
	var follow_y := float(state.row) if _move_kind == "fall" and _caught and _move_t < 1.0 else _shown.y
	var look_row := lerpf(follow_y, _look_row(), _look * _look * (3.0 - 2.0 * _look))
	_view_row = lerpf(_view_row, look_row, minf(delta * 6.0, 1.0)) if _phase != Phase.NIGHT else _camp_row()
	_fade = maxf(_fade - delta * 2.5, 0.0)
	if _phase == Phase.CRUX:
		_update_crux(delta)
	if reaching and _phase == Phase.CLIMB and reaching.update(anim_delta):
		_grab() # held on too long: the hand slaps onto the hold
	if _phase == Phase.NIGHT:
		_night_age += delta
	if _result_delay >= 0.0:
		_result_delay -= delta
		if _result_delay < 0.0:
			_phase = Phase.RESULT
			_result_age = 0.0
	if _phase == Phase.RESULT:
		_result_age += delta
	_weather(delta)
	_fx.update(anim_delta)
	# Low stamina: the climber sweats.
	if _phase == Phase.CLIMB and state.stamina <= 25 and state.status == ClimbState.Status.CLIMBING and fmod(_time, 0.9) < delta:
		_fx.sweat(_torso() + Vector2(4, -16))
	_canvas.queue_redraw()
	_back.queue_redraw()
	_update_country(delta)
	if _card_view and _phase != Phase.INTRO:
		# (the card is put away for good, and its little viewport with it)
		_card_view.queue_free()
		_card_view = null
	_wall_view.queue_redraw()
	if _front:
		_front.queue_redraw()
		_update_summit_view()
	if _light:
		# (at camp the headlamps shine on the stove between you)
		var lamp := ClimbNight.camp_at(_camp_row() > 0.0, true) - Vector2(0, 18) if _camped() else _torso() + Vector2(0, -14)
		_light.update(fmod(_hour(), 24.0), _pal.night and (_phase != Phase.NIGHT or _camped()), lamp, 1.0 if state.is_stormy() else 0.0)


# ---------------------------------------------------------------- input

## True when [param event] lets go of [param action]. A stick at rest sends
## motion events under its deadzone, and each of those reads as a release of
## every action on that axis, so a wobble in the left stick grabbed early or
## let a dyno go while the d-pad or a button was still held: the action has to
## be up as well.
func _let_go(event: InputEvent, action: String) -> bool:
	return event.is_action_released(action) and not Input.is_action_pressed(action)


func _input(event: InputEvent) -> void:
	var is_press := false
	# A stick past its deadzone sends a press with every motion event, so a
	# held or wobbling stick counts once, as it crosses (MenuInput.pressed).
	for a in ["move_up", "move_left", "move_right", "move_down", "use_tool", "interact", "ui_cancel"]:
		if MenuInput.pressed(event, a):
			is_press = true
	# Letting go of the arrow is the grab when reaching for a hold.
	if reaching and _phase == Phase.CLIMB and Settings.climb_moves == Settings.ClimbMoves.REACH \
			and not event.is_echo() and _let_go(event, _reach_action):
		get_viewport().set_input_as_handled()
		_grab()
		return
	# Letting go is the leap on a throw: the arrow that started it.
	if _phase == Phase.CRUX and _crux.get("kind", "") == "throw" and Settings.climb_moves == Settings.ClimbMoves.REACH \
			and not event.is_echo() and _let_go(event, _reach_action):
		get_viewport().set_input_as_handled()
		_leap_now()
		return
	# Letting go is the move on a dyno, so its release gets through too.
	if _phase == Phase.CRUX and _crux.get("holding", false) and not event.is_echo():
		for a in ["move_up", "use_tool", "interact"]:
			if _let_go(event, a):
				_crux_input(event)
				return
	if not is_press or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	# The top-out and the retreat play out before the result card comes up;
	# on top, once the view has opened up, any key brings it.
	if _result_delay >= 0.0:
		if _summit_age >= SUMMIT_SKIP:
			_result_delay = 0.0001
		return
	var cancel := event.is_action_pressed("ui_cancel")
	# E and Space both confirm on the cards, like the other screens.
	var interact := event.is_action_pressed("interact") or (event.is_action_pressed("use_tool") and _phase in [Phase.INTRO, Phase.RESULT])
	match _phase:
		Phase.INTRO:
			if interact:
				if ClimbState.starts_too_late(route, _start_minutes, ClimbState.estimate_minutes(route)):
					return # the card says why
				skip_intro()
				_card_age = 0.0
			elif cancel:
				finished.emit(false, 0)
				queue_free()
		Phase.CLIMB:
			_climb_input(event)
		Phase.CRUX:
			_crux_input(event)
		Phase.NIGHT:
			if _night_age > 0.8 and (interact or event.is_action_pressed("use_tool")):
				_end_night()
		Phase.PAUSE:
			# Esc backs out of the question, so a second tap doesn't retreat.
			if interact:
				_phase = Phase.CLIMB
				state.retreat()
				_events()
				_after_action(Vector3i(state.col, state.row, state.pitch))
			elif cancel:
				_phase = Phase.CLIMB
		Phase.RESULT:
			if _result_age > 0.5 and (interact or cancel):
				finished.emit(state.status == ClimbState.Status.TOPPED_OUT, state.minutes)
				queue_free()


func _climb_input(event: InputEvent, buffered_dx := 99) -> void:
	# Climbing on stops the look up the line (the view eases back).
	_scout_t = -1.0
	if state.status != ClimbState.Status.CLIMBING or _move_t < MOVE_LOCK:
		if event.is_action_pressed("ui_cancel") and state.status == ClimbState.Status.CLIMBING:
			_phase = Phase.PAUSE
		elif state.status == ClimbState.Status.CLIMBING and _move_kind == "move":
			# Pressed a beat early, while the body is still coming up: it
			# isn't lost, it goes as soon as the body is set (_replay_buffer).
			for pair in [["move_up", 0], ["move_left", -1], ["move_right", 1]]:
				if MenuInput.pressed(event, pair[0]):
					_buffered = {"event": event, "action": pair[0], "dx": pair[1], "age": 0.0}
		return
	var before := Vector3i(state.col, state.row, state.pitch)
	var dx := buffered_dx
	if dx == 99:
		if MenuInput.pressed(event, "move_up"):
			dx = 0
		elif MenuInput.pressed(event, "move_left"):
			dx = -1
		elif MenuInput.pressed(event, "move_right"):
			dx = 1
	var assist := Input.is_action_pressed("assist")
	# Tap twice: the second tap of any arrow grabs.
	if reaching:
		if dx != 99 and Settings.climb_moves == Settings.ClimbMoves.TWO_TAPS:
			_grab()
		elif event.is_action_pressed("ui_cancel"):
			reaching = null
			_phase = Phase.PAUSE
		elif MenuInput.pressed(event, "move_down"):
			reaching = null # Down: bring the hand back
		return
	if dx != 99 and not assist and Settings.climb_moves != Settings.ClimbMoves.SIMPLE and start_reach(dx):
		return
	if dx != 99:
		if assist and state.can_jug(dx):
			state.jug(dx)
		elif assist and state.can_aid(dx):
			state.aid_step(dx)
		elif assist and state.can_throw(dx):
			_reach_action = {-1: "move_left", 0: "move_up", 1: "move_right"}[dx]
			state.start_throw(dx)
		elif assist:
			state.message = "Nothing to throw for that way. %s leaps to a hold two rows up." % _button("Shift + an arrow", "Y + the stick")
			_toast(state.message)
		else:
			state.move(dx)
	elif event.is_action_pressed("use_tool"):
		if state.protect():
			_act_t = 0.0
			_act_kind = "protect"
	elif event.is_action_pressed("interact"):
		# On a boulder's pad, E chalks up once you're fed.
		if state.is_at_belay() and (not route.boulder or state.can_eat()):
			eat_next()
		elif state.can_shake():
			state.shake_out()
		else:
			state.chalk_up()
	elif event.is_action_pressed("ui_cancel"):
		_phase = Phase.PAUSE
		return
	_after_action(before)


## Starts reaching for the hold up and [param dx] (see ClimbReach). Ledges,
## kicked steps and moves that can't be made go straight through (false).
func start_reach(dx: int) -> bool:
	var r := state.row + 1
	var c := state.col + dx
	if state.status != ClimbState.Status.CLIMBING or not state.pending.is_empty() or state.hold_at(r, c).is_empty():
		return false
	var technique := state.technique_at(r, c)
	if technique == "step":
		return false
	reaching = ClimbReach.new(dx, technique, state.sequence_for(dx), state.pump, Settings.room(), Settings.pace())
	_reach_action = {-1: "move_left", 0: "move_up", 1: "move_right"}[dx]
	# The last grab's word, and a gear or crux stamp, give way to this reach.
	_grab_age = 99.0
	if _phase == Phase.CLIMB:
		_crux_result_age = maxf(_crux_result_age, 1.2)
	return true


## Lets go of the reach: the hand grabs the hold, and the move is made with
## how it landed.
func _grab() -> void:
	if reaching == null:
		return
	var reach := reaching
	reaching = null
	var result := reach.release()
	if result == "cancel":
		return # a slip of the finger: the hand comes back
	last_grab = result
	var clean := result != "sloppy" and reach.sequence != "bump"
	if clean:
		move_flow += 1
		best_move_flow = maxi(best_move_flow, move_flow)
		_flow_note()
	else:
		move_flow = 0
	# A flow of clean moves carries into the next crux.
	state.flow_window = FLOW_CRUX_WINDOW if move_flow >= FLOW_EASE else 0.0
	var before := Vector3i(state.col, state.row, state.pitch)
	var falls := state.falls
	_grab_at = _screen(state.row + 1, state.col + reach.dx)
	_grab_age = 0.0
	state.move(reach.dx, result)
	# The hand hits the hold: a beat of stillness on a clean grab.
	if state.falls == falls and result in ["perfect", "good"]:
		_hitstop = maxf(_hitstop, GRAB_STOP.x if result == "perfect" else GRAB_STOP.y)
	if state.falls != falls:
		move_flow = 0
		state.flow_window = 0.0
	elif clean and move_flow % FLOW_EASE == 0 and state.status == ClimbState.Status.CLIMBING:
		state.ease_pump()
		_fx.dust(_grab_at, UI.GOOD, 3)
		Sound.play("climb_crux", -12.0, 0.0, 1.3 + 0.05 * mini(move_flow / FLOW_EASE, 6))
	match result:
		"perfect":
			Sound.play("climb_move", -6.0, 0.0, 1.3)
			_fx.dust(_grab_at, _dust_color(), 2)
		"sloppy":
			_shake = maxf(_shake, 1.5)
			_fx.dust(_grab_at + Vector2(0, 6), _dust_color(), 4)
			if not _reach_taught and state.status == ClimbState.Status.CLIMBING:
				_reach_taught = true
				state.message = _reach_lesson(reach)
	_after_action(before)


## The first sloppy grab of a climb says what went wrong.
func _reach_lesson(reach: ClimbReach) -> String:
	var how := "Let go as the ring closes on the hold." if Settings.climb_moves == Settings.ClimbMoves.REACH else "Tap again as the ring closes on the hold."
	if reach.sequence == "bump":
		return "Same hand twice: that's a bump, and it's harder. Alternate hands (left, right) for a clean sequence."
	if reach.progress() < reach.center:
		return "Too early: the hand slaps on short. %s" % how
	return "Too late: you overreach and slap on. %s" % how


## The hand that's reaching ("left", "right", or "match" for straight up),
## or "" when nothing is.
func reach_hand() -> String:
	return reaching.hand if reaching else ""


## How far the reaching hand has gone: 0 as it leaves, 1 on the hold (more
## when overreaching), or 0 when nothing is reaching.
func reach_progress() -> float:
	return reaching.progress() if reaching else 0.0


## Eats the smallest food that will spoil soonest, keeping a real meal for
## each night on the wall.
func eat_next() -> void:
	var id := state.next_food()
	if id == "":
		state.message = "You have nothing to eat."
		return
	state.eat(id)


## Starts the move animation, and repaints the wall on a new pitch.
func _after_action(before: Vector3i) -> void:
	_events()
	if before.z != state.pitch and state.status == ClimbState.Status.CLIMBING and _phase != Phase.NIGHT:
		_new_pitch()
	elif before.x != state.col or before.y != state.row:
		# Where every hand and foot is now, on the rock, before the body moves
		# (_pinned_limbs keeps them there until each one moves).
		_limb_start = _limbs_on_wall()
		var before_shown := _shown - Vector2(0, _stage_off.y / L.ROW_H)
		# A reach has already pulled the body up toward the hold: the move
		# carries on from there instead of starting over.
		_from = _shown + _lift_cells()
		_lift = Vector2.ZERO
		_move_t = 0.0
		# The pitch card has done its job once you are on the move: slide it
		# away (the banner's last 0.25 s) instead of leaving it over the wall.
		if _banner_age > 0.8 and _banner_age < BANNER_LEAVE:
			_banner_age = BANNER_LEAVE
		_move_kind = "fall" if _fell else ("leap" if _leapt else "move")
		_move_dur = MOVE_TIME
		if _leapt and not _fell:
			_from = before_shown
			_move_dur = LEAP_TIME
			_leap_side = signi(state.col - before.x)
		if _fell:
			_start_fall()
		_reach = state.col - before.x if before.y < state.row else 0
		_step += 1
		_belay_frame = 2 if _fell else 1
		_belay_frame_t = 0.3
		if _fell:
			_pose_mode = "fall"
		else:
			_pose_mode = "wall"
			if _leapt:
				Sound.play("climb2_whoosh", -8.0, 0.05, 1.25)
				_fx.dust(_torso() + Vector2(0, 22), _dust_color(), 7)
			else:
				Sound.play("climb_move", -2.0, 0.08)
			if state.style() == "slab" or state.style() == "dike":
				_fx.dust(_torso() + Vector2(0, 22), _dust_color(), 3)
	elif _fell:
		# Caught where you are (a top rope): the weight still lands.
		_catch(0.0)
	var climbed := not _fell and before.z == state.pitch and state.row > before.y
	_fell = false
	_leapt = false
	if climbed and _phase == Phase.CLIMB:
		moments.arrive(state)
		_moment_events()
	if state.message != "" and _toast_text != state.message:
		_toast(state.message)
	if not state.pending.is_empty() and _phase == Phase.CLIMB:
		_start_crux()


var _fell := false


# ---------------------------------------------------------------- moving the body
#
# A move has three beats. While the arrow is held, the hand travels to the
# real hold and the body starts to stand up toward it (_lift). On the grab,
# the body comes up the rest of the way, quick then settling (ease-out), while
# the hands and feet stay where they are on the rock until each one moves:
# the grabbing hand is already there, the trailing hand lets go and follows,
# and the feet step up one after the other (_pinned_limbs). A fall drops
# freely, the rope comes tight past the catch, and the climber bounces and
# settles on it (_fall_at, _catch).

## Seconds for a whole move (the body is up by about two-thirds of it; the
## trailing hand and the second foot finish it).
const MOVE_TIME := 0.22
## Input is taken again once this much of a move has played; a press before
## it waits (BUFFER_TIME at most) and goes then.
const MOVE_LOCK := 0.5
const BUFFER_TIME := 0.15
## How far the body stands up toward the hold during a reach, at full reach
## (screen px, before any sideways lean).
const REACH_LIFT := 4.0
const REACH_LEAN := 2.0
## A fall drops under GRAVITY (screen px/s/s), between FALL_FREE seconds;
## then the catch: the rope stretches past the stopping point (STRETCH px,
## more for a longer fall, at most STRETCH_MAX) and the climber bounces up on
## it, BOUNCE_FREQ rad/s, dying away at BOUNCE_DAMP per second, settled by
## FALL_CATCH seconds.
const GRAVITY := 900.0
const FALL_FREE := Vector2(0.22, 0.6)
const FALL_CATCH := 0.5
const STRETCH := 4.0
const STRETCH_PER_PX := 0.08
const STRETCH_MAX := 10.0
const BOUNCE_FREQ := 20.0
const BOUNCE_DAMP := 7.0
## Hit-stops (seconds): the catch (a long one for four rows or more), a
## grab (perfect, good), the top-out.
const CATCH_STOP := 0.07
const CATCH_STOP_LONG := 0.1
const GRAB_STOP := Vector2(0.05, 0.03)
const TOPOUT_STOP := 0.1

## "move" or "fall": what the body is doing while _move_t runs.
var _move_kind := "move"
## The body's stand toward the hold during a reach, in screen px (y up is -).
var _lift := Vector2.ZERO
## Where each hand and foot was on the wall when the move began.
var _limb_start := {}
## What was last drawn, to know where the limbs are (wall px; see _wall_off).
var _drawn_torso := Vector2.ZERO
var _drawn_pose := {}
## A press that came during a move's lockout: {event, action, age}.
var _buffered := {}
## This fall: freefall seconds, rows of rope stretch, and whether the catch
## has landed yet.
var _fall_free := 0.3
var _fall_stretch := 0.0
var _caught := true


## A throw's time in the air, and how far over the hold the body rises (rows)
## before it settles onto it.
const LEAP_TIME := 0.42
const LEAP_OVER := 0.3
const LAND_SWING := 0.7


func _ease_out(t: float) -> float:
	var u := 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - u * u * u


func _smooth(t: float) -> float:
	var u := clampf(t, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


## The body's spot (col, row) [param t] of the way through the move.
func _move_at(t: float) -> Vector2:
	var to := Vector2(state.col, state.row)
	if _move_kind == "fall":
		return _fall_at(t * _move_dur)
	if _move_kind == "leap":
		var u := clampf(t, 0.0, 1.0)
		return Vector2(lerpf(_from.x, to.x, _smooth(u)), lerpf(_from.y, to.y, _ease_out(u * 0.85) / _ease_out(0.85)) + sin(u * PI) * LEAP_OVER)
	# Up most of the way in the first two-thirds: a pull, then the settle.
	return _from.lerp(to, _ease_out(t / 0.7))


## Screen px from the wall's own px (which don't scroll with the view).
func _wall_off() -> Vector2:
	return Vector2(0, _view_row * L.ROW_H)


## The reach's lift, in rows and columns, for carrying it into the move.
func _lift_cells() -> Vector2:
	if _roof or state.style() == "chimney":
		return Vector2.ZERO
	return Vector2(_lift.x / L.COL_W, -_lift.y / L.ROW_H)


## Eases the body up toward the hold while a hand reaches, and back down
## when the reach is let go of without a move.
func _ease_lift(delta: float) -> void:
	var goal := Vector2.ZERO
	if reaching and _move_t >= 1.0 and not _roof and state.style() != "chimney" and _phase == Phase.CLIMB:
		var p := _ease_out(minf(reaching.progress() / maxf(reaching.center, 0.1), 1.0))
		goal = Vector2(reaching.dx * REACH_LEAN, -REACH_LIFT) * p
		# Hanging on past the hold: the arm starts to give.
		if reaching.progress() > reaching.center + reaching.good:
			goal.y += 1.0
		_lift = goal
		return
	_lift = _lift.move_toward(goal, delta * 60.0)


## Plays a direction pressed during a move's lockout, once the body is set:
## a held arrow starts its reach, as if pressed now; a quick tap moves.
func _replay_buffer(delta: float) -> void:
	if _buffered.is_empty():
		return
	_buffered.age = float(_buffered.age) + delta
	if float(_buffered.age) > BUFFER_TIME or _phase != Phase.CLIMB or state.status != ClimbState.Status.CLIMBING or reaching:
		_buffered = {}
		return
	if _move_t < MOVE_LOCK:
		return
	var event: InputEvent = _buffered.event
	var action: String = _buffered.action
	var dx := int(_buffered.get("dx", 99))
	_buffered = {}
	if Settings.climb_moves == Settings.ClimbMoves.REACH and not Input.is_action_pressed(action):
		# Let go already: in hold-to-reach a tap would only bring the hand
		# back, so it's dropped rather than spent.
		return
	_climb_input(event, dx)


## Starts a fall's freefall from where the body was.
func _start_fall() -> void:
	var rows := absf(_from.y - state.row)
	var px := rows * L.ROW_H
	_fall_free = clampf(sqrt(2.0 * px / GRAVITY), FALL_FREE.x, FALL_FREE.y)
	_fall_stretch = 0.0
	if not route.boulder and not route.top_rope and not state.is_snow() and rows > 0.5:
		_fall_stretch = minf(STRETCH + STRETCH_PER_PX * px, STRETCH_MAX) / L.ROW_H
	_move_dur = _fall_free + FALL_CATCH
	_caught = false
	if rows >= 4.0:
		Sound.play("climb2_whoosh", -6.0, 0.05)


## The body's spot [param s] seconds into a fall: dropping ever faster, the
## rope stretching past the catch, then bouncing up on it and settling.
func _fall_at(s: float) -> Vector2:
	var to := Vector2(state.col, state.row)
	var low := to.y - _fall_stretch
	if s < _fall_free:
		var u := s / _fall_free
		# Sideways it swings in under the gear as it drops.
		return Vector2(lerpf(_from.x, to.x, _smooth(u)), lerpf(_from.y, low, u * u))
	if not _caught:
		_catch(absf(_from.y - to.y))
	var c := s - _fall_free
	return Vector2(to.x, to.y - _fall_stretch * exp(-BOUNCE_DAMP * c) * cos(BOUNCE_FREQ * c))


## The rope comes tight (or the pad, or the ice axe, takes you): the weight
## lands, with a beat of stillness, a jolt, a thud and the rope bouncing.
func _catch(rows: float) -> void:
	_caught = true
	if rows > 0.5:
		_hitstop = maxf(_hitstop, CATCH_STOP_LONG if rows >= 4.0 else CATCH_STOP)
	_shake = maxf(_shake, minf(3.0 + rows, 7.0))
	_twang = 1.0
	_belay_frame = 2
	_belay_frame_t = 0.4
	Sound.play("climb2_catch", -3.0 if rows > 3.0 else -6.0, 0.05, 1.0 if rows > 3.0 else 1.15)
	Rumble.play("fall")
	_fx.dust(_harness(), _dust_color(), 4)


## Where each hand and foot is on the wall now (wall px).
func _limbs_on_wall() -> Dictionary:
	var out := {}
	if _drawn_pose.is_empty() or _drawn_pose.get("mode", "wall") == "chimney" or _roof:
		return out
	var lean := float(_drawn_pose.get("lean", 0))
	for k in ["hr", "hl", "fr", "fl"]:
		out[k] = _drawn_torso + (_drawn_pose.get(k, Vector2.ZERO) as Vector2) + _lean_shift(k, lean)
	return out


## How far the climber's painter (ClimberHD) moves a hand or foot sideways
## for the body's lean, so a limb pinned on the rock can take it back off.
func _lean_shift(k: String, lean: float) -> Vector2:
	return Vector2(roundf(lean) * (0.4 if k.begins_with("h") else 0.3), 0)


## The limbs of [param a] (the pose the move ends in) as they are [param t]
## of the way through a move: each one held where it was on the rock until
## it moves, so nothing slides. [param high] is the hand that grabbed.
func _pinned_limbs(a: Dictionary, t: float, high: String) -> void:
	if _limb_start.is_empty():
		return
	var torso_now := _torso() - _wall_off()
	var torso_end := _torso_at(Vector2(state.col, state.row)) - _wall_off()
	var low := "hl" if high == "hr" else "hr"
	# The foot on the grabbing hand's side steps first.
	var first := "fr" if high == "hr" else "fl"
	var second := "fl" if first == "fr" else "fr"
	var timing := {high: Vector2(0.0, 0.15), low: Vector2(0.35, 0.5), first: Vector2(0.25, 0.35), second: Vector2(0.5, 0.45)}
	for k: String in timing:
		if not _limb_start.has(k):
			continue
		var span: Vector2 = timing[k]
		var u := _smooth((t - span.x) / span.y)
		var start: Vector2 = _limb_start[k]
		var end: Vector2 = torso_end + (a.get(k, Vector2.ZERO) as Vector2)
		var p := start.lerp(end, u)
		# A hand or foot in the air lifts off the rock a little as it goes.
		if k != high:
			p.y -= sin(u * PI) * (3.0 if k.begins_with("f") else 4.0)
		a[k] = p - torso_now - _lean_shift(k, float(a.get("lean", 0)))


func _new_pitch() -> void:
	_paint_scenery()
	_fade = 1.0
	_from = Vector2(state.col, state.row)
	_shown = _from
	_view_row = 0.0
	_move_t = 1.0
	_move_kind = "move"
	_lift = Vector2.ZERO
	_buffered = {}
	_banner_age = 0.0
	_pitch_age = 0.0
	_look = 0.0
	_scout_t = -1.0
	_pose_mode = "wall"
	_stage_off = Vector2.ZERO
	_plan_moments()


## Eases the view up the pitch and back: on its own the first time, and
## while Down is held.
func _update_look(delta: float) -> void:
	if _scout_t >= 0.0:
		_scout_t += delta
		var t := _scout_t - SCOUT_TIMES[0]
		if t < 0.0:
			_look = 0.0
		elif t < SCOUT_TIMES[1]:
			_look = t / SCOUT_TIMES[1]
		elif t < SCOUT_TIMES[1] + SCOUT_TIMES[2]:
			_look = 1.0
		elif t < SCOUT_TIMES[1] + SCOUT_TIMES[2] + SCOUT_TIMES[3]:
			_look = 1.0 - (t - SCOUT_TIMES[1] - SCOUT_TIMES[2]) / SCOUT_TIMES[3]
		else:
			_look = 0.0
			_scout_t = -1.0
		return
	var want := 1.0 if reading_line() else 0.0
	_look = move_toward(_look, want, delta * 1.6)


## True while the player holds Down to read the pitch above.
func reading_line() -> bool:
	# (While reaching for a hold, Down brings the hand back instead.)
	# (With stones or a gust on the way, it tucks you in.)
	return _phase == Phase.CLIMB and state.status == ClimbState.Status.CLIMBING and not route.boulder \
		and not moments.is_danger() and reaching == null and Input.is_action_pressed("move_down")


## The row the view centres on when looking up the pitch: the anchor near
## the top of the screen (along a roof, near its right edge).
func _look_row() -> float:
	var ahead := 7.0 if _roof else 4.5
	return maxf(_shown.y, float(state.top_row) - ahead)


## How exposed the climber is, 0 on the ground to 1 at [constant EXPOSED_FT]
## and above. The wind rises with it and the valley's sounds fall away
## (Sound reads it), and the air moving up the face shows.
func exposure() -> float:
	if route == null or route.boulder or state == null:
		return 0.0
	return clampf(_progress() * route.total_height_ft() / EXPOSED_FT, 0.0, 1.0)


## At a belay, the altimeter calls out each 500 ft passed.
func _mark_height(pitch: int) -> void:
	if route.boulder or pitch <= 0:
		return
	var total := float(route.total_height_ft())
	var n := float(route.pitches.size())
	var was := int(total * (pitch - 1) / n) / HEIGHT_MARK_FT
	var now := int(total * pitch / n)
	if now / HEIGHT_MARK_FT > was and now >= HEIGHT_MARK_FT:
		_height_mark = "%s ft up" % _thousands(now / HEIGHT_MARK_FT * HEIGHT_MARK_FT)
		_height_mark_age = 0.0
		Sound.play("climb_crux", -16.0, 0.0, 0.5)


static func _thousands(n: int) -> String:
	return "%d,%03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)


func _toast(text: String) -> void:
	_toast_text = text
	_toast_age = 0.0


func _speak(event: String) -> void:
	var line := ClimbProfiles.banter(route, event)
	if line != "":
		_speech_text = line
		_speech_age = -2.5 if event == "start" else 0.0


## Reacts to what the rules reported: effects, speech, the crux, nights.
func _events() -> void:
	for e in state.take_events():
		match e.type:
			"pitch_start":
				_banner_age = 0.0
				if e.pitch == 0:
					_speak("start")
				_mark_height(int(e.pitch))
			"clip":
				Sound.play("climb_clip")
				Rumble.play("clip")
				_fx.sparks(_torso() + Vector2(8, -10), 8)
				if randf() < 0.5:
					_speak("clip")
			"cam":
				var quality: String = e.get("quality", "good")
				Sound.play("climb_cam", -2.0 if quality == "solid" else -5.0, 0.04, 1.15 if quality == "solid" else (0.8 if quality == "marginal" else 1.0))
				Rumble.play("clip")
				_fx.sparks(_torso() + Vector2(8, -6), 10 if quality == "solid" else (2 if quality == "marginal" else 6))
				if quality == "solid":
					_crux_result = "place_solid"
					_crux_result_age = 0.0
				elif quality == "marginal":
					_crux_result = "slip_tipped"
					_crux_result_age = 0.0
			"rip":
				# A piece pulls out of the rock as the rope comes tight.
				Sound.play("climb_pin", 0.0, 0.0, 0.6)
				Rumble.play("fall")
				_shake = maxf(_shake, 8.0)
				_crux_result = "slip_rip"
				_crux_result_age = 0.0
				var ripped: Dictionary = e.piece
				_fx.sparks((_screen(ripped.cell.y, ripped.cell.x) + Vector2(4, -4)).round(), 12)
				_fx.dust((_screen(ripped.cell.y, ripped.cell.x) + Vector2(4, 0)).round(), _dust_color(), 8)
			"fumble":
				Sound.play("climb_clip", -8.0, 0.0, 0.7)
				Rumble.play("miss")
				_shake = maxf(_shake, 1.5)
			"booty":
				# Stuck gear, worked free: it's yours for good.
				WallBooty.take(e.booty)
				Sound.play("climb_crux", -2.0, 0.0, 1.2)
				Rumble.play("crux")
				_fx.sparks(_torso() + Vector2(8, -10), 18)
				_crux_result = "booty"
				_crux_result_age = 0.0
			"booty_stuck":
				Rumble.play("miss")
			"chalk":
				Sound.play("climb_chalk")
				_fx.chalk(_torso() + Vector2(0, 2), 16)
				_act_t = 0.0
				_act_kind = "chalk"
			"save_start":
				# The feet cut loose: a scrape, a jolt, and one hand left on.
				Sound.play("climb2_skate", -2.0, 0.05)
				Rumble.play("miss")
				_shake = maxf(_shake, 4.0)
				_hitstop = maxf(_hitstop, HITSTOP)
				_fx.dust(_torso() + Vector2(0, 20), _dust_color(), 10)
				_crux_result_age = 99.0 # nothing over the arrows
				move_flow = 0
				state.flow_window = 0.0
			"saved":
				Sound.play("climb2_slap", 0.0, 0.03)
				Rumble.play("crux")
				_stamp("save_" + String(e.result))
				_fx.chalk(_torso() + Vector2(0, -18), 14)
				_hitstop = maxf(_hitstop, HITSTOP)
				_speak("save")
			"throw_start":
				Sound.play("climb2_breath", -8.0)
			"throw":
				if e.result != "slip":
					_leapt = true
					_stamp("throw_" + String(e.result), -LEAP_TIME)
					if e.result == "perfect":
						_speak("throw")
				else:
					_shake = maxf(_shake, 2.0)
					Sound.play("climb2_whoosh", -10.0, 0.05, 1.4)
			"eat":
				Sound.play("climb_eat")
				_act_t = 0.0
				_act_kind = "eat"
				_stamina_flash = 1.0
			"rest":
				_stamina_flash = 0.7
				if randf() < 0.5:
					_speak("rest")
			"shake":
				Sound.play("climb_chalk", -6.0)
				_act_t = -0.6 # held a little longer than the other actions
				_act_kind = "shake"
				if randf() < 0.4:
					_speak("rest")
			"fall":
				flow = 0
				# The hold goes: a scrape and a puff of dust where the hands
				# were. The weight lands later, when the rope comes tight
				# (_catch).
				Sound.play("climb_fall", 0.0, 0.03)
				_fell = true
				_shake = maxf(_shake, 1.5)
				_speak("fall")
				_fx.dust(_torso() + Vector2(0, -18), _dust_color(), 8)
			"crux":
				_crux_result = e.result
				_crux_result_age = 0.0
				match e.result:
					"perfect":
						flow += 1
						best_flow = maxi(best_flow, flow)
						# Each perfect in a row rings a little higher.
						Sound.play("climb_crux", 0.0, 0.0, 1.0 + 0.06 * mini(flow - 1, 6))
						Rumble.play("crux")
						_fx.sparks(_torso() + Vector2(0, -16), 16 + 4 * mini(flow - 1, 4))
						_hitstop = HITSTOP
						_shake = maxf(_shake, 1.5)
						_speak("flow" if flow == FLOW_CALL else "crux")
					"good":
						flow = 0
						Sound.play("climb_crux", -9.0, 0.0, 0.8)
						_fx.sparks(_torso() + Vector2(0, -16), 5)
					_:
						flow = 0
						Rumble.play("miss")
						Sound.play("climb_move", 0.0, 0.0, 0.55)
						Sound.play("climb_fall", -14.0, 0.0, 1.5)
						_shake = maxf(_shake, 3.0)
						_fx.dust(_torso() + Vector2(0, 20), _dust_color(), 6)
			"aid", "jug":
				Sound.play("climb_jug")
				_fx.sparks(_torso() + Vector2(6, -14), 6)
			"nail", "haul":
				# A piton or a haul: how it went, on the banner.
				_crux_result = "%s_%s" % [e.type, e.result]
				_crux_result_age = 0.0
				if e.result in ["slip", "over"]:
					Rumble.play("miss")
				elif e.result == "perfect":
					Sound.play("climb_crux", -4.0, 0.0)
			"bivy":
				_night = e
				_night_age = 0.0
				_phase = Phase.NIGHT
				_make_camp()
			"topout":
				Sound.play("climb_topout", 0.0, 0.0)
				Rumble.play("top")
				# The last pull onto the top: a beat held, then the view opens.
				_hitstop = maxf(_hitstop, TOPOUT_STOP)
				_shake = maxf(_shake, 2.0)
				_fx.confetti(_torso() + Vector2(0, -20))
				_pose_mode = "cheer"
				if route.boulder:
					_result_delay = 1.6
				else:
					_result_delay = SUMMIT_HOLD
					_summit_age = 0.0
				_won_line = ClimbProfiles.banter(route, "top")
				_speak("top")
			"storm":
				_lightning = 0.8
				_next_lightning = randf_range(3.0, 6.0)
				_shake = 2.0
			"lightning":
				_lightning = 1.0
				_shake = 8.0
			"retreat":
				_result_delay = 0.9


## Stamps [param what] (ClimbHud.RESULT_TEXT) over the climber, after a wait
## when [param age] is below 0.
func _stamp(what: String, age := 0.0) -> void:
	_crux_result = what
	_crux_result_age = age


# ---------------------------------------------------------------- the wall's moments

func _plan_moments() -> void:
	var seed := _seed if _seed >= 0 else randi() % 100000
	moments.plan_pitch(state, seed, GameClock.season, bool(_pal.get("night", false)))


## Runs whatever the wall is up to, while you're free to answer it: not in a
## crux, a card, or the look up the first pitch.
func _update_moments(delta: float) -> void:
	var free := _phase == Phase.CLIMB and state.status == ClimbState.Status.CLIMBING and _scout_t < 0.0
	tucked = free and moments.is_danger() and reaching == null and _move_t >= 1.0 and Input.is_action_pressed("move_down")
	if not free or moments.active.is_empty():
		return
	var before := Vector3i(state.col, state.row, state.pitch)
	moments.step(delta, tucked, _shown.x, state, Settings.climb_moves == Settings.ClimbMoves.SIMPLE)
	_moment_events()
	if not state.events.is_empty() or not state.pending.is_empty():
		reaching = null
		_after_action(before)


## Hears and shows what the moments reported.
func _moment_events() -> void:
	for e in moments.take_events():
		match String(e.type):
			"warn":
				match String(e.kind):
					"rock":
						_speak("rock")
						Sound.play("climb_pin", -14.0, 0.1, 0.45)
					"gust":
						Sound.play("slack_gust", -5.0, 0.05)
					"loose":
						Sound.play("climb2_jam", -4.0, 0.05, 0.6)
						_shake = maxf(_shake, 1.0)
					"swifts":
						Sound.play("call_swift", -3.0)
						_shake = maxf(_shake, 1.0)
						if FieldLog.spot("white_throated_swift", true):
							_toast("White-throated swifts! They nest in these cracks. It's in your Wildlife journal.")
					"frog":
						Sound.play("call_frogs", -12.0, 0.05, 1.15)
			"dodged":
				move_flow += 1
				best_move_flow = maxi(best_move_flow, move_flow)
				_stamp("dodge")
				_rocks_land(_screen(_shown.y, _shown.x).x - (30.0 if _shown.x > 2.0 else -30.0))
				Sound.play("climb_crux", -8.0, 0.0, 1.2)
			"tucked":
				if e.kind == "rock":
					_rocks_land(_torso().x)
			"hit":
				_knock = 1.0
				Rumble.play("miss")
				_stamina_flash = 1.0
				move_flow = 0
				state.flow_window = 0.0
				if e.kind == "rock":
					_stamp("slip_hit")
					_shake = maxf(_shake, 6.0)
					_rocks_land(_torso().x)
					Sound.play("climb_fall", -6.0, 0.05, 1.3)
					state.message = "A stone clips you (-%d). Hold %s to tuck in, or climb out of its way." % [WallMoments.ROCK_COST, _button("Down", "the stick down")]
				else:
					_shake = maxf(_shake, 2.0)
					state.message = "The gust drags at you (-%d). Hold %s to tuck in." % [WallMoments.GUST_COST, _button("Down", "the stick down")]
				_toast(state.message)
			"broke":
				var at := _screen(state.row, state.col)
				Sound.play("climb2_pop", 0.0, 0.05, 0.7)
				_shake = maxf(_shake, 4.0)
				for i in 7:
					_fx.spawn(at + Vector2(randf_range(-5, 5), 0), Vector2(randf_range(-35, 35), randf_range(-30, 10)), 1.1, ClimbMomentsArt.STONE, 2 + i % 2, 320.0)
				_fx.dust(at, _dust_color(), 10)
			"off_loose":
				Sound.play("climb2_pop", -12.0, 0.05, 0.9)
			"startled", "friend":
				var frog: bool = e.kind == "frog"
				var at := _screen(float(e.row), float(e.col))
				if frog:
					Sound.play("call_frogs", -6.0 if e.type == "friend" else -9.0, 0.05, 1.0 if e.type == "friend" else 1.4)
				# Away they go, over the edge of the hold.
				if e.type == "startled":
					for i in 5:
						_fx.spawn(at, Vector2(40.0 + i * 6.0, -60.0), 0.7, ClimbMomentsArt.FROG_COLORS.G if frog else ClimbMomentsArt.LIZARD_COLORS.B, 1, 220.0)
				var id := "sierran_treefrog" if frog else "western_fence_lizard"
				var name := "treefrog" if frog else "fence lizard"
				var first: bool = FieldLog.spot(id, true)
				var line := "The %s settles back into its crack and watches you go. Your arms feel lighter." % name if frog else "The fence lizard does a push-up at you as you climb by. Your arms feel lighter."
				if e.type == "startled":
					line = "Your hand lands on a %s. It's off, and so nearly are you (-%d)." % [name, WallMoments.STARTLE_COST]
				_toast(line + (" It's in your Wildlife journal." if first else ""))
				state.message = _toast_text


## Stones hit the wall at [param x] and go on down past you.
func _rocks_land(x: float) -> void:
	var y := _torso().y - 14.0
	Sound.play("climb_pin", -8.0, 0.1, 0.5)
	_shake = maxf(_shake, 2.5)
	for i in 9:
		_fx.spawn(Vector2(x + randf_range(-9, 9), y), Vector2(randf_range(-60, 60), randf_range(-70, 0)), 1.2, ClimbMomentsArt.STONE if i % 2 else ClimbMomentsArt.STONE_LIT, 1 + i % 3, 380.0)
	_fx.dust(Vector2(x, y), _dust_color(), 8)


## The notes a flow of clean moves climbs through, one a move, up a scale
## that can't sound wrong (a major pentatonic), and the gold dust that rises
## off you once it's running.
const FLOW_NOTES := [1.0, 1.125, 1.25, 1.5, 1.667, 2.0]


func _flow_note() -> void:
	if move_flow < 2:
		return
	var n := mini(move_flow - 2, FLOW_NOTES.size() - 1)
	Sound.play("climb_crux", -19.0 + minf(move_flow, 6.0), 0.0, 0.75 * float(FLOW_NOTES[n]))
	if move_flow >= FLOW_EASE:
		for i in 6:
			_fx.spawn(_torso() + Vector2(randf_range(-9, 9), randf_range(-14, 18)), Vector2(randf_range(-8, 8), randf_range(-34, -14)), randf_range(0.5, 0.9), Color(UI.GOLD, 0.9), 1, -10.0)


## Your heart when there's little left in you or it's a long way down to the
## last piece, and your breath when the pump is on.
func _body_sounds(delta: float) -> void:
	if _phase not in [Phase.CLIMB, Phase.CRUX] or state.status != ClimbState.Status.CLIMBING:
		return
	var far := not route.boulder and not route.top_rope and state.runout() >= ClimbState.DANGEROUS_RUNOUT - 1
	_heart_wait -= delta
	if _heart_wait <= 0.0 and (state.stamina <= 22 or far or _crux.get("kind", "") == "save"):
		_heart_wait = 0.5 if _crux.get("kind", "") == "save" else (0.75 if state.stamina <= 12 else 1.0)
		Sound.play("climb2_heartbeat", -9.0, 0.02)
		Rumble.play("pulse")
	_breath_wait -= delta
	if _breath_wait <= 0.0 and state.pump >= ClimbState.PUMP_WARN:
		_breath_wait = 3.4 - 0.35 * state.pump
		Sound.play("climb2_breath", -14.0, 0.06)


## Eases the body to where the crux has it, once the move there has landed.
func _ease_stage(delta: float) -> void:
	var goal := Vector2.ZERO
	if _phase == Phase.CRUX and _move_t >= 1.0:
		goal = Stage.body(_crux, _time)
	_stage_off = _stage_off.lerp(goal, 1.0 - exp(-delta * 22.0))
	if goal == Vector2.ZERO and _stage_off.length() < 0.3:
		_stage_off = Vector2.ZERO
	if _crux.has("since"):
		_crux.since = float(_crux.since) + delta


## The hands hit the hold: a slap, a beat held, chalk off it, and the feet
## swinging.
func _land() -> void:
	_move_kind = "move"
	_land_age = 0.0
	_land_side = _leap_side if _leap_side != 0 else (1 if _step % 2 == 0 else -1)
	_hitstop = maxf(_hitstop, HITSTOP)
	_shake = maxf(_shake, 3.0)
	Sound.play("climb2_slap", 0.0, 0.04)
	Rumble.play("land")
	var at := _screen(state.row, state.col)
	_fx.chalk(at, 10)
	_fx.dust(at, _dust_color(), 6)


## The leap goes now, with as much spring as you've loaded.
func _leap_now() -> void:
	var check := _crux.get("check") as ThrowCheck
	if check:
		check.let_go()
		_after_check(check)


## Hangs the night's scene on the wall you've been climbing, under the moon,
## with the real country below (ClimbNight paints its own without one).
func _make_camp() -> void:
	if _country == null or _summit_pic == null:
		return
	_shown = Vector2(state.col, state.row)
	_from = _shown
	_paint_scenery()
	# The belay's own ledge is the one you sleep on; a portaledge hangs from
	# bare rock higher up.
	_view_row = _camp_row()
	var at := _country_at()
	_fires = _country.lights_on(VALLEY_FLOOR_M, at.x, 16)
	for i in _fires.size():
		_fires[i] += Vector2(0.0, at.y).snappedf(MiniArt.PX)


## The row of the pitch the view holds on through a night: its belay ledge, or
## the bare rock between its two for a portaledge.
func _camp_row() -> float:
	return 0.0 if _night.get("place", "ledge") == "ledge" else clampf(state.top_row - 5.2, 2.8, 4.2)


func _end_night() -> void:
	_phase = Phase.CLIMB
	_new_pitch()
	_fade = 1.0
	_toast(state.message)


func _dust_color() -> Color:
	return (_pal.get("lit", Color("e4ddcc")) if _pal.has("lit") else Color(0.741, 0.722, 0.682, 0.8))


# ---------------------------------------------------------------- the crux

func _start_crux() -> void:
	_phase = Phase.CRUX
	_grab_age = 99.0 # the grab's word makes room for the move's name
	_crux_grace = CRUX_GRACE
	tucked = false
	reaching = null
	var kind: String = state.pending.kind
	if kind in ClimbState.CHECK_KINDS:
		# A longer check with rules of its own (ClimbCheck).
		_crux = {"kind": kind, "check": state.make_check(), "hold": 0.0}
		_crux["name"] = _crux_title()
		match kind:
			"throw":
				_crux_grace = 0.0 # you're already crouching: the arrow's down
				var cell: Vector2i = state.pending.cell
				# Where the hands would land, out from the torso.
				_crux["land"] = _screen(cell.y, cell.x) - _torso_at(_shown)
				_crux.name = "" # nothing to read: look where you're going
			"save":
				_crux_grace = SAVE_GRACE
			"clip":
				_crux["gate"] = state.pending.cell
		return
	match kind:
		"timing":
			_crux = {"kind": kind, "window": state.pending.window,
				"center": randf_range(0.3, 0.7), "pos": 0.0, "dir": 1.0, "speed": state.crux_speed(), "passes": 0}
		"rhythm":
			_crux = {"kind": kind, "need": 8, "done": 0, "left_next": true,
				"time_total": state.crux_seconds(kind), "time_left": state.crux_seconds(kind)}
		"dyno":
			# Hold to sink onto the chicken wing; the fill can't come back
			# down, so let go when it's in the green or go too far and peel.
			var win: float = state.pending.window
			_crux = {"kind": kind, "window": win, "center": minf(randf_range(0.6, 0.78), 0.96 - win / 2.0),
				"charge": 0.0, "holding": false, "speed": state.crux_speed() * DYNO_SPEED,
				"time_total": state.crux_seconds(kind), "time_left": state.crux_seconds(kind)}
		_:
			_crux = {"kind": "mash", "need": int(state.pending.get("need", 0)) if int(state.pending.get("need", 0)) > 0 else 9, "done": 0, "left_next": true,
				"time_total": state.crux_seconds("mash"), "time_left": state.crux_seconds("mash")}
	_crux["name"] = _crux_title()
	_crux["style"] = state.style()
	_crux["right"] = _pose_step() % 2 != 0 # the low hand does the feeling
	_crux["since"] = 9.0


## "The lip (2 of 3)" on a pitch with several crux points, or just the name.
func _crux_title() -> String:
	var count := int(state.pending.get("count", 1))
	var name: String = state.pending.name
	return "%s (%d of %d)" % [name, state.pending.get("index", 1), count] if count > 1 else name


## The keys that load up a dyno.
const DYNO_KEYS := ["use_tool", "interact", "move_up"]


## After a miss: the meter gives way to the pack until you've eaten.
func _start_pumped() -> void:
	_phase = Phase.CRUX
	_crux_grace = CRUX_GRACE
	var id := state.next_food()
	var item := ItemDB.get_item(id)
	_crux = {"kind": "pumped", "name": state.pending.name, "food": item.display_name if item else id,
		"energy": FoodDB.energy(id) + int(Perks.bonus("trail_cook"))}


func _update_crux(delta: float) -> void:
	# The meter waits a moment, so a second tap of the arrow that brought you
	# here doesn't spend the check.
	if _crux_grace > 0.0:
		_crux_grace -= delta
		return
	if _crux.has("check"):
		step_check(delta, {
			"left": Input.is_action_pressed("move_left"),
			"right": Input.is_action_pressed("move_right"),
			"up": Input.is_action_pressed("move_up"),
			"pull": Input.is_action_pressed("use_tool") or Input.is_action_pressed("interact"),
		})
		return
	match _crux.kind:
		"pumped":
			pass
		"timing":
			# In the wind the marker gusts: faster, then slower, the same on average.
			var gust := 1.0 + (0.35 * sin(_time * 2.3) * sin(_time * 0.9 + 1.0) if state.is_windy() else 0.0)
			_crux.pos += _crux.dir * _crux.speed * gust * delta
			if _crux.pos >= 1.0:
				_crux.pos = 1.0
				_crux.dir = -1.0
				_crux.passes += 1
			elif _crux.pos <= 0.0:
				_crux.pos = 0.0
				_crux.dir = 1.0
				_crux.passes += 1
			# Take a few sweeps to read it, but you can't hang on a crux
			# forever: wait too long and it counts as a miss.
			if _crux.passes >= 9:
				_resolve_crux("slip")
		"dyno":
			if _crux.holding:
				_crux.charge += _crux.speed * delta
				if _crux.charge >= 1.0:
					# Sank too far: the wing slips out before you go.
					_crux.charge = 1.0
					_resolve_crux("slip")
			else:
				_crux.time_left -= delta
				if _crux.time_left <= 0.0:
					_resolve_crux("slip")
		_:
			_crux.time_left -= delta
			if _crux.time_left <= 0.0:
				_resolve_crux("good" if _crux.done >= _crux.need * 0.6 else "slip")
			elif Settings.hold_taps:
				var held := Input.is_action_pressed("move_up") if _crux.kind == "mash" \
						else Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right")
				hold_crux(delta, held)


## The Hold to tap assist (Settings): while the crux's key is [param held], it
## counts as a tap every 1 / Settings.HOLD_TAPS_PER_SECOND seconds, so a crux
## of quick taps or of left and right can be done with one long press.
func hold_crux(delta: float, held: bool) -> void:
	if not _crux.get("kind", "") in ["mash", "rhythm"]:
		return
	if not held:
		_crux["hold"] = 0.0
		return
	_crux["hold"] = float(_crux.get("hold", 0.0)) + delta
	while _crux.get("kind", "") in ["mash", "rhythm"] and float(_crux.hold) >= 1.0 / Settings.HOLD_TAPS_PER_SECOND:
		_crux.hold -= 1.0 / Settings.HOLD_TAPS_PER_SECOND
		_crux_tap()


## One tap on a "mash" or "rhythm" crux: fills a cell, and the last one
## finishes the move (perfect with time to spare).
func _crux_tap() -> void:
	_crux.done += 1
	_crux["since"] = 0.0
	if _crux.kind == "rhythm":
		Sound.play("climb2_jam", -8.0, 0.06)
		_fx.dust(_torso() + Vector2(-8 if _crux.left_next else 8, 4), _dust_color(), 2)
		_crux.left_next = not _crux.left_next
	else:
		_fx.dust(_torso() + Vector2(0, -14), _dust_color(), 2)
	if _crux.done >= _crux.need:
		_resolve_crux("perfect" if _crux.time_left > _crux.time_total * 0.4 else "good")


## Coming back from the Paused card: the key you were holding may have been let
## go under it, where this screen never hears of it. A dyno, reach or throw
## nobody is holding any more is taken back, not left to run on by itself.
func _notification(what: int) -> void:
	if what != NOTIFICATION_UNPAUSED or not state:
		return
	if _phase == Phase.CRUX and _crux.get("holding", false) and not DYNO_KEYS.any(func(k: String) -> bool: return Input.is_action_pressed(k)):
		_crux.holding = false
		_crux.charge = 0.0
	var throwing: bool = _phase == Phase.CRUX and _crux.get("kind", "") == "throw"
	if Settings.climb_moves != Settings.ClimbMoves.REACH or not (reaching or throwing) or Input.is_action_pressed(_reach_action):
		return
	reaching = null
	if throwing:
		_resolve_crux("cancel")


func _crux_input(event: InputEvent) -> void:
	if _crux_grace > 0.0:
		return
	# Esc holds the game, as Start does: a crux has no retreat of its own.
	if not _crux.has("check") and event.is_action_pressed("ui_cancel"):
		var look_away := get_tree().get_first_node_in_group("look_away") as LookAway
		if look_away:
			look_away.hold()
		return
	if _crux.has("check"):
		var check: ClimbCheck = _crux.check
		if check is ThrowCheck:
			if MenuInput.pressed(event, "move_down"):
				_resolve_crux("cancel")
			elif Settings.climb_moves != Settings.ClimbMoves.REACH:
				_leap_now()
			return
		for pair in [["move_left", "left"], ["move_right", "right"], ["move_up", "up"], ["use_tool", "tool"], ["interact", "interact"], ["ui_cancel", "cancel"]]:
			if MenuInput.pressed(event, pair[0]):
				check.press(pair[1])
		_after_check(check)
		return
	match _crux.kind:
		"pumped":
			# Only E eats, so a late tap at the meter doesn't spend your food.
			if event.is_action_pressed("interact"):
				eat_next()
				_events()
				_toast(state.message)
				if not state.is_pumped():
					_start_crux()
		"timing":
			if event.is_action_pressed("use_tool") or event.is_action_pressed("interact") or MenuInput.pressed(event, "move_up"):
				var off := absf(_crux.pos - _crux.center)
				var half: float = _crux.window / 2.0
				if off <= half * 0.38:
					_resolve_crux("perfect")
				elif off <= half:
					_resolve_crux("good")
				else:
					_resolve_crux("slip")
		"dyno":
			if not _crux.holding:
				if DYNO_KEYS.any(func(k: String) -> bool: return MenuInput.pressed(event, k)):
					_crux.holding = true
			elif DYNO_KEYS.any(func(k: String) -> bool: return _let_go(event, k)):
				var off := absf(float(_crux.charge) - float(_crux.center))
				var half: float = _crux.window / 2.0
				_fx.dust(_torso() + Vector2(4, -16), _dust_color(), 4)
				_shake = maxf(_shake, 2.0)
				if off <= half * 0.38:
					_resolve_crux("perfect")
				elif off <= half:
					_resolve_crux("good")
				else:
					_resolve_crux("slip")
		"rhythm":
			var left := MenuInput.pressed(event, "move_left")
			var right := MenuInput.pressed(event, "move_right")
			if left or right:
				# With Hold to tap on, either side keeps the rhythm.
				if left == _crux.left_next or Settings.hold_taps:
					_crux_tap()
				else:
					_crux.time_left -= 0.4
		_:
			if MenuInput.pressed(event, "move_up"):
				_crux_tap()


## A frame of a ClimbCheck: [param held] is the keys held down ("left",
## "right", "up", "pull"), as ClimbCheck.step takes them. Tests call it.
func step_check(delta: float, held: Dictionary) -> void:
	var check: ClimbCheck = _crux.get("check")
	if check == null:
		return
	check.step(delta, held)
	if Settings.hold_taps:
		_hold_tap_check(check, delta, held)
	_after_check(check)


## The Hold to tap assist on a ClimbCheck: holding Left or Right wiggles a
## snagged haul bag, a side at a time, and holding Up on a layback steps
## whenever the tension's in the green.
func _hold_tap_check(check: ClimbCheck, delta: float, held: Dictionary) -> void:
	var haul := check as HaulCheck
	var layback := check as LaybackCheck
	var save := check as SaveCheck
	var want: bool = (haul != null and haul.snag >= 0 and (held.get("left", false) or held.get("right", false))) \
		or (layback != null and held.get("up", false) and layback.in_band()) \
		or (save != null and (held.get("left", false) or held.get("right", false) or held.get("up", false)))
	if not want:
		_crux["hold"] = 1.0 / Settings.HOLD_TAPS_PER_SECOND
		return
	_crux["hold"] = float(_crux.get("hold", 0.0)) + delta
	if float(_crux.hold) < 1.0 / Settings.HOLD_TAPS_PER_SECOND:
		return
	_crux.hold = 0.0
	if haul != null:
		haul.press(haul.next_side())
	elif save != null:
		save.press(save.next())
	else:
		layback.step_up()


## After a ClimbCheck has had its frame or its key: its sounds and effects,
## and once it's decided, the result goes to the rules.
func _after_check(check: ClimbCheck) -> void:
	for e in check.take_events():
		match e.type:
			"limb":
				Sound.play("climb2_slap", -4.0, 0.05, 1.1)
				Rumble.play("clip")
				_shake = maxf(_shake, 1.5)
				_fx.dust(_torso() + {"left": Vector2(-7, 20), "right": Vector2(7, 20), "up": Vector2(-6, -20)}[e.limb], _dust_color(), 4)
			"miss":
				Sound.play("climb2_skate", -8.0, 0.08, 1.2)
				Rumble.play("miss")
			"swish":
				Sound.play("climb_move", -10.0, 0.1, 0.7)
			"strike":
				Sound.play("climb_pin", -2.0, 0.02, 0.8 + 0.7 * float(e.depth))
				Rumble.play("clip")
				_act_t = 0.0
				_act_kind = "protect"
				_shake = maxf(_shake, 1.0)
				_fx.sparks(_torso() + Vector2(10, -20), 3)
			"stroke":
				Sound.play("climb_jug", -6.0)
				_act_t = 0.0
				_act_kind = "protect"
			"snag":
				Rumble.play("miss")
				_shake = maxf(_shake, 1.5)
			"wiggle":
				_fx.dust(_torso() + Vector2(-14 + 4 * int(e.side), 50), _dust_color(), 2)
			"free":
				Sound.play("climb_cam", -4.0)
			"step":
				Sound.play("climb_move", -4.0, 0.08)
				_step += 1
				_fx.dust(_torso() + Vector2(6, 22), _dust_color(), 2)
			"pick":
				Sound.play("climb_clip", -14.0, 0.05, 1.4)
			"pull":
				Sound.play("climb_cam", -12.0, 0.03, 1.4)
				_act_t = -0.8
				_act_kind = "protect"
			"clip_try":
				_act_t = 0.0
				_act_kind = "protect"
			"knock":
				Sound.play("climb_pin", -6.0 if e.good else -12.0, 0.03, 1.3 if e.good else 0.7)
				_act_t = 0.0
				_act_kind = "protect"
				if e.good:
					_fx.sparks(_torso() + Vector2(10, -16), 3)
					_shake = maxf(_shake, 0.8)
	if not check.is_done():
		return
	var kind: String = _crux.kind
	var result := check.result
	var detail := check.detail
	_resolve_crux(result)
	# A missed swing or layback says why it went wrong.
	if result == "slip" and kind in ["swing", "layback"]:
		_crux_result = "slip_" + detail


func _resolve_crux(result: String) -> void:
	var before := Vector3i(state.col, state.row, state.pitch)
	state.resolve_crux(result)
	if state.is_pumped():
		# Missed the green: eat before the next try.
		_events()
		_toast(state.message)
		_stamina_flash = 1.0
		_start_pumped()
		return
	_phase = Phase.CLIMB
	_crux = {}
	_after_action(before)


# ---------------------------------------------------------------- scenery

func _hour() -> float:
	if _phase == Phase.NIGHT:
		return NIGHT_HOUR # (the clock has already slept until dawn)
	return (_start_minutes + state.minutes) / 60.0


## Paints the sky, landscape, clouds and this pitch's wall for the current light.
func _paint_scenery() -> void:
	_pal = ClimbSky.palette(_hour())
	var seed_value := hash(route.id)
	if _country and (_summit_pic or route.boulder):
		# The real view is there already, below and from the top (a boulder has
		# no view from its top): only the trees you start among are painted here.
		_paint_wall(seed_value)
		_layers.assign([_near_layer(seed_value)])
		return
	# The valley and the clouds paint on a worker thread while this one paints
	# the wall; both are plain Image work with their own seeds.
	var view := {}
	var pal := ClimbVista.palette(_pal, GameClock.season)
	var land_profile := profile.duplicate(true)
	var task := WorkerThreadPool.add_task(func() -> void:
		view.merge(ClimbVista.build(land_profile, pal, seed_value))
		view["sky"] = ClimbVista.sky(pal, seed_value)
		view["postcard"] = ClimbVista.postcard(view.sky, view.layers)
		view["clouds"] = range(4).map(func(i: int) -> Image: return VistaArt.cloud(pal, seed_value + i)))
	_paint_wall(seed_value)
	var near := _near_layer(seed_value)
	WorkerThreadPool.wait_for_task_completion(task)
	_sky_tex = MiniArt.texture(view.sky)
	_postcard = MiniArt.texture(view.postcard)
	_layers.clear()
	for entry: Dictionary in view.layers:
		_layers.append(_as_layer(entry))
	_layers.append(near)
	_falls = view.falls
	_clouds.clear()
	for im: Image in view.clouds:
		_clouds.append(MiniArt.texture(im))


## A painted layer ({"image", "sink", "pad"}) as the screen draws it, with "tex".
func _as_layer(painted: Dictionary) -> Dictionary:
	var out := painted.duplicate()
	out.erase("image")
	out["tex"] = MiniArt.texture(painted.image)
	return out


func _near_layer(seed_value: int) -> Dictionary:
	return _as_layer(ClimbVista.near_trees(profile.get("ground", ""), _pal, seed_value, 0.3 if _country else 1.0))


## Paints this pitch's wall (or roof) for the current light.
func _paint_wall(seed_value: int) -> void:
	var rock: String = profile.get("rock", "apron")
	_roof = state.style() == "roof"
	if _roof:
		_roof_info = ClimbWall.paint_roof(state, rock, _pal, seed_value + state.pitch * 97, _wetness())
		_wall_tex = MiniArt.texture(_roof_info.image)
		_light_wall(_roof_info.ramp, _roof_info.image.get_size())
		_wall_pitch = state.pitch
		return
	var wall := ClimbWall.paint(state, rock, _pal, seed_value + state.pitch * 97, _wetness())
	var im: Image = wall.image
	_wall_edge = wall.edge
	_wall_outline = wall.outline
	_wall_gap = wall.gap
	if state.pitch == route.pitches.size() - 1:
		ClimbGround.paint_finish(im, profile.get("finish", ""), state, _pal, _wall_outline, wall.ramp, seed_value)
	if state.pitch == 0:
		im = ClimbGround.paint_base(im, profile.get("ground", ""), state, _pal, seed_value, int(SCREEN.x / MiniArt.PX))
	_wall_tex = MiniArt.texture(im)
	_light_wall(wall.ramp, im.get_size())
	_wall_pitch = state.pitch


## Tells the wall's light the granite ramp it is painted in, so the sun moves
## the stone along its own tones. The stone's texture is all in the picture:
## the shader adds no grain of its own.
func _light_wall(ramp: PackedColorArray, size: Vector2i) -> void:
	ClimbLight.set_ramp(_wall_view.material, ramp)
	_wall_view.material.set_shader_parameter("micro", 0.0)
	_wall_view.material.set_shader_parameter("micro_scale", Vector2(size))


## How wet this pitch's rock looks, 0..1: soaked in the rain, wet after it,
## and only the streaks left in the last hour before it's dry.
func _wetness() -> float:
	if not state.is_wet():
		return 0.0
	if state.is_stormy():
		return 1.0
	var left := float(state.conditions.get("dry_hour", 0.0)) - state.hour()
	return clampf(left, 0.0, 1.0)


## Screen position of a (possibly fractional) row and column's hold.
func _screen(r: float, c: float) -> Vector2:
	if _roof:
		return Vector2(L.ROOF_X + (r - _view_row) * L.ROOF_ROW_W, L.ROOF_Y + (c - 2.0) * 4.0 - L.roof_lift(state.top_row, r))
	if state.style() == "chimney":
		return Vector2(L.CHIMNEY_X + (c - 2.0) * 9.0, L.ANCHOR_Y - (r - _view_row) * L.ROW_H)
	return Vector2(L.GRID_X + (c + 0.5) * L.COL_W, L.ANCHOR_Y - (r - _view_row) * L.ROW_H)


func _img_y() -> float:
	return L.ANCHOR_Y + _view_row * L.ROW_H - (state.top_row + L.ROWS_ABOVE - 0.5) * L.ROW_H


## Screen x of the left edge of a roof picture.
func _img_x() -> float:
	return L.ROOF_X - (_view_row + L.ROOF_BEFORE + 0.5) * L.ROOF_ROW_W


## Screen y of the surface of the belay ledge at [param r] (0 or the top row).
func _ledge_y(r: int) -> float:
	if _roof:
		return float(_roof_info.ledge_y) if r == 0 else float(_roof_info.shelf_top)
	return _img_y() + L.wall_px(state.top_row, r, 0).y + 7.0


## How far up the whole route the climber is, 0 at the start, 1 at the top.
func _progress() -> float:
	var total := route.pitches.size()
	var done := float(mini(state.pitch, total))
	if state.pitch < total:
		done += clampf(_shown.y / float(state.top_row), 0.0, 1.0)
	return clampf(done / float(total), 0.0, 1.0)


## How far the view past the wall has sunk, 0..1, from how high you really
## are rather than how far up this route: 1,100 ft up the Nose looks a long
## way down, 50 ft up anything doesn't.
func _view_height() -> float:
	if route.boulder:
		return _progress() * 0.1
	return sqrt(clampf(_progress() * route.total_height_ft() / VIEW_FT, 0.0, 1.0))


func _torso() -> Vector2:
	var t := _torso_at(_shown) + _lift + _stage_off
	var swing := _swing()
	if swing:
		# Out on the rope from the pivot above, rising as you swing wide.
		t += Vector2(sin(swing.angle), -(1.0 - cos(swing.angle))) * SWING_RADIUS
	return t.round()


## The torso for the body at [param at] (col, row), standing on a ledge at
## either end of the pitch.
func _torso_at(at: Vector2) -> Vector2:
	var hold := _screen(at.y, at.x)
	var t := hold + Vector2(0, 24 if _roof else 20)
	if at.y < 0.5:
		var stand := Vector2(hold.x, _ledge_y(0) - 26.0)
		t = stand.lerp(t, clampf(at.y * 2.0, 0.0, 1.0))
	elif at.y > state.top_row - 0.5:
		var stand_top := Vector2(hold.x, _ledge_y(state.top_row) - 26.0)
		t = t.lerp(stand_top, clampf((at.y - (state.top_row - 0.5)) * 2.0, 0.0, 1.0))
	return t


## The swing being played, or null.
func _swing() -> SwingCheck:
	if _phase == Phase.CRUX and _crux.get("kind", "") == "swing":
		return _crux.get("check") as SwingCheck
	return null


func _harness() -> Vector2:
	return _torso() + Vector2(0, 5)


func _belay_spot() -> Vector2:
	if _roof:
		return Vector2(_img_x() + float(_roof_info.wall_x) + 34.0, _ledge_y(0) + 2.0)
	if route.top_rope:
		return Vector2(_screen(0, ClimbState.COLUMNS / 2).x + 10, _ledge_y(state.top_row))
	if route.boulder:
		# The spotter stands beside the pad, under your hips.
		return Vector2(clampf(_torso().x - 22.0, L.GRID_X - 10.0, L.GRID_X + 4.0 * L.COL_W), _ledge_y(0))
	return Vector2(_screen(0, 0).x - 26, _ledge_y(0))


# ---------------------------------------------------------------- drawing

func _draw_screen() -> void:
	if _phase == Phase.NIGHT:
		ClimbNight.draw(_canvas, _night, state, route, profile, _night_age, _time, _kit, _fires if _camped() else null)
		return
	var height := _progress()
	_canvas.draw_set_transform(_shake_offset())
	_draw_wall()
	_draw_line_and_chalk()
	_draw_protection()
	_draw_crack_cues()
	_draw_rope()
	_draw_belayer()
	_draw_climber()
	_draw_loose()
	_draw_reachable()
	_draw_throws()
	_draw_stage()
	ClimbMomentsArt.draw(_canvas, moments, _screen, _torso(), _time, tucked)
	ClimbHud.reach(_canvas, reaching, _reach_target(), _time, last_grab, _grab_at, _grab_age)
	_fx.draw(_canvas)
	_canvas.draw_set_transform(Vector2.ZERO)
	_draw_atmosphere()
	if _summit_age >= 0.0:
		# The wall dips to black, then the view opens out of it. (Blending the
		# snapped wall straight into the sky showed as dither noise.)
		var dip := clampf((_summit_age - 0.15) / 0.7, 0.0, 1.0)
		if dip > 0.0:
			_canvas.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0, 0, 0, dip * dip * (3.0 - 2.0 * dip)))
	# Over a painted summit view, the rest goes on the layer in front of it.
	if _front == null:
		_draw_over(height)


## What stands in front of the top-out view: the summit, the HUD, the fade
## and the cards.
func _draw_over(height: float) -> void:
	if _summit_age >= 0.0:
		_draw_summit()
	_draw_hud(height)
	if _fade > 0.0:
		_canvas.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0, 0, 0, _fade))
	match _phase:
		Phase.INTRO:
			var card := ClimbHud.route_card(_canvas, state, profile, belayer_look, _recommended_food(), _card_age, {"postcard": _postcard, "record": _record_before})
			if _card_view:
				_card_view.position = card.position
				_card_view.visible = true
		Phase.CRUX:
			ClimbHud.crux(_canvas, _crux.kind, _crux.name, _crux, _time)
		Phase.PAUSE:
			ClimbHud.pause_card(_canvas, state)
		Phase.RESULT:
			ClimbHud.result_card(_canvas, state, profile, _won_line, _result_age, state.status == ClimbState.Status.TOPPED_OUT,
				{"record": _record_before, "best_flow": best_flow, "best_move_flow": best_move_flow})


## About how much food energy this route wants, for the route card.
func _recommended_food() -> int:
	# Once: it copies every pitch's spec, and the route card is drawn each frame.
	if _food_to_bring < 0:
		_food_to_bring = ClimbProfiles.recommended_food(route)
	return _food_to_bring


func _draw_clouds(height: float) -> void:
	var tint := Color(1, 1, 1, 0.35 if _pal.night else 0.95)
	var storm: bool = state.is_stormy()
	if storm:
		tint = Color(0.576, 0.569, 0.561, 1)
	for i in _clouds.size():
		var speed := 3.0 + i * 1.7
		var x := fposmod(140.0 + i * 131.0 + _time * speed, SCREEN.x + 140.0) - 70.0
		var y := 22.0 + i * 27.0 + height * (8.0 + i * 3.0)
		_canvas.draw_texture(_clouds[i], Vector2(x, y).snappedf(MiniArt.PX), tint)
		if storm:
			_canvas.draw_texture(_clouds[i], Vector2(x - 40, y - 8).snappedf(MiniArt.PX), tint)


func _draw_layers(height: float) -> void:
	for i in _layers.size():
		var layer: Dictionary = _layers[i]
		_canvas.draw_texture(layer.tex, Vector2(0, ClimbVista.layer_y(layer, height)))
	# Waterfalls shimmer.
	for f: Dictionary in _falls:
		var layer: Dictionary = _layers[f.layer]
		var off := ClimbVista.layer_y(layer, height)
		for y in range(int(f.y0) + 2, int(f.y1), 2):
			var x: float = f.x + 0.5 + snappedf(sin(_time * 3.0 + y * 0.3) * 0.8, MiniArt.PX)
			if fmod(_time * 7.0 + y * 0.21, 3.0) < 1.0:
				_canvas.draw_rect(Rect2(x, y + off, MiniArt.PX, 1.5), Color(0.961, 0.933, 0.878, 0.8))


## Walls at least this tall have peregrines about.
const FALCON_WALL_FT := 400
## Seconds between falcons, and how long a stoop across the screen takes.
const FALCON_EVERY := Vector2(35.0, 80.0)
const FALCON_STOOP := 1.6


## Now and then on a big wall by day, a peregrine falcon comes over high,
## folds its wings and stoops past on the swifts. The first one you see goes
## in your field log (FieldLog).
func _update_falcon(delta: float) -> void:
	if route == null or route.boulder or route.height_ft < FALCON_WALL_FT or _pal.is_empty() or _pal.night:
		return
	if _falcon_t >= 0.0:
		_falcon_t += delta / FALCON_STOOP
		if _falcon_t >= 0.35 and FieldLog.spot("peregrine_falcon", true):
			_toast("A peregrine falcon stoops past the wall! It's in your Wildlife journal.")
		if _falcon_t >= 1.0:
			_falcon_t = -1.0
		return
	if _falcon_wait <= 0.0:
		_falcon_wait = randf_range(FALCON_EVERY.x * 0.4, FALCON_EVERY.y * 0.6)
	_falcon_wait -= delta
	if _falcon_wait <= 0.0:
		_falcon_wait = randf_range(FALCON_EVERY.x, FALCON_EVERY.y)
		_falcon_t = 0.0
		# over the open sky beside the wall, not behind it
		_falcon_from = Vector2(randf_range(SCREEN.x * 0.84, SCREEN.x * 0.97), -8.0)


## Starts a falcon's stoop now (for tests and screenshots).
func send_falcon() -> void:
	_falcon_wait = 0.0001
	_falcon_t = -1.0
	_update_falcon(0.001)


## Where the stooping falcon is [param t] through its dive: in high, then
## down and across, curving out at the bottom.
func _falcon_at(t: float) -> Vector2:
	var drop := Vector2(-SCREEN.x * 0.12, SCREEN.y * 0.9)
	return _falcon_from + Vector2(drop.x * t, drop.y * (t * t * 0.6 + t * 0.4))


func _draw_falcon() -> void:
	if _falcon_t < 0.0:
		return
	var at := _falcon_at(_falcon_t).round()
	var col := Color(0.2, 0.23, 0.28, 0.97)
	var dark := Color(0.1, 0.11, 0.14, 0.97)
	var pale := Color(0.86, 0.84, 0.8, 0.97)
	var c := _canvas
	if _falcon_t < 0.2:
		# still gliding: long pointed wings out, swept back, a dark helmet
		c.draw_rect(Rect2(at + Vector2(-3, 0), Vector2(7, 2)), col)
		c.draw_rect(Rect2(at + Vector2(-5, 0), Vector2(2, 1)), dark)
		c.draw_rect(Rect2(at + Vector2(3, -1), Vector2(2, 2)), dark)
		for i in 5:
			c.draw_rect(Rect2(at + Vector2(1 - i, -1 - i), Vector2(2, 1)), col if i < 4 else dark)
			c.draw_rect(Rect2(at + Vector2(1 - i, 2 + i), Vector2(2, 1)), col if i < 4 else dark)
		return
	# wings folded: a slate teardrop, head first, with a streak of air behind
	var dir := (_falcon_at(minf(_falcon_t + 0.02, 1.0)) - _falcon_at(_falcon_t)).normalized()
	for i in 7:
		var w := 3.0 if i < 3 else (2.0 if i < 5 else 1.0)
		c.draw_rect(Rect2((at - dir * i).round() - Vector2(1, 1), Vector2(w, w)), dark if i == 0 else col)
	c.draw_rect(Rect2((at - dir * 2).round(), Vector2(1, 1)), pale)
	for i in range(9, 22, 3):
		c.draw_rect(Rect2((at - dir * i).round(), Vector2(1, 1)), Color(0.96, 0.95, 0.9, 0.3 - i * 0.012))


const SWIFT := Color(0.15, 0.15, 0.22)


## Swifts darting past the wall.
func _draw_birds() -> void:
	if _pal.night:
		return
	_draw_falcon()
	for i in 3:
		var t := fposmod(_bird_phase * (0.12 + i * 0.03) + i * 0.37, 1.0)
		var x := SCREEN.x + 20 - t * (SCREEN.x * 0.62)
		var y := 60.0 + i * 38.0 + sin(t * 9.0 + i) * 10.0
		# a swift: a dark sickle, its wings beating
		var up: float = [2.0, 0.5, -1.5, 0.5][int(_time * 14.0 + i * 1.3) % 4]
		var at := Vector2(x, y).snappedf(MiniArt.PX)
		_canvas.draw_rect(Rect2(at + Vector2(-1.5, 0), Vector2(3.5, 1)), SWIFT)
		_canvas.draw_rect(Rect2(at + Vector2(2, -0.5), Vector2(1, 0.5)), SWIFT)
		for k in 6:
			var bend := snappedf(up * sin((k + 1) / 6.0 * PI * 0.6), MiniArt.PX)
			_canvas.draw_rect(Rect2(at + Vector2(-0.5 + k * 0.5, -bend), Vector2(0.5, 1 if k < 3 else 0.5)), SWIFT)
			_canvas.draw_rect(Rect2(at + Vector2(0.5 - k * 0.3, bend * 0.6), Vector2(0.5, 0.5)), SWIFT)


func _shake_offset() -> Vector2:
	if not Settings.screen_shake:
		return Vector2.ZERO
	return Vector2(roundf(sin(_time * 80.0) * _shake * 0.35), roundf(cos(_time * 63.0) * _shake * 0.25))


func _draw_sky(height: float) -> void:
	if _country == null:
		_canvas.draw_texture(_sky_tex, Vector2.ZERO)
		_draw_stars()
		_draw_clouds(height)
	_draw_layers(0.5 if _under_the_top() else height)
	_draw_birds()


## The stars twinkling, each one screen pixel.
func _draw_stars() -> void:
	_canvas.draw_set_transform(_shake_offset(), 0.0, Vector2.ONE * MiniArt.PX)
	NightSky.draw(_canvas, _time, ClimbSky.stars(_pal), ClimbVista.HORIZON, 77, ClimbVista.SCREEN.x)
	_canvas.draw_set_transform(_shake_offset())


## The sky behind the wall, on its own canvas item.
func _draw_back() -> void:
	if _phase == Phase.NIGHT and not _camped():
		return
	var front := _canvas
	_canvas = _back
	_canvas.draw_set_transform(_shake_offset())
	_draw_sky(_view_height())
	_canvas = front


## The wall's picture, on its own canvas item with its own shader (and, on
## High, real light).
func _draw_wall_view() -> void:
	if _phase == Phase.NIGHT and not _camped():
		return
	_wall_view.draw_set_transform(_shake_offset())
	_draw_wall_picture(_wall_view)


func _draw_wall_picture(item: CanvasItem) -> void:
	if _roof:
		item.draw_texture(_wall_tex, Vector2(roundf(_img_x()), 0))
	else:
		item.draw_texture(_wall_tex, Vector2(0, roundf(_img_y())))


func _draw_wall() -> void:
	var top := _img_y()
	if _wall_view == null:
		_draw_wall_picture(_canvas)
	if _roof:
		top = SCREEN.y
	# Below the picture: more wall, or the forest floor at the foot of pitch one.
	var bottom := top + (0 if _roof else _wall_tex.get_height())
	if bottom < SCREEN.y and not _roof:
		var ground: Color = Color("1d3f2b") if state.pitch == 0 else (_pal.rock as Color).darkened(0.2)
		_canvas.draw_rect(Rect2(0, bottom, SCREEN.x, SCREEN.y - bottom), ground)
	# Fixed pieces glint until they're clipped.
	for r: int in state.bolts:
		var cell := Vector2i(state.bolts[r], r)
		if cell in state.clipped_bolts:
			continue
		var p := _bolt_pos(cell)
		_canvas.draw_texture(ClimbSprites.hardware(state.bolt_kinds.get(r, "bolt")), p + Vector2(-5, -2))
		if fmod(_time * 1.3 + r * 0.37, 2.0) < 0.25:
			_canvas.draw_rect(Rect2(p + Vector2(-2.5, -0.5), Vector2(6, 0.5)), UI.CREAM)
			_canvas.draw_rect(Rect2(p + Vector2(0, -3), Vector2(0.5, 6)), UI.CREAM)
	# Fixed ropes hang beside the line where there are some.
	for r in range(1, state.top_row):
		for c: int in state.holds.get(r, {}):
			if state.holds[r][c].get("fixed", false):
				var p := _screen(r, c) + Vector2(-12, 0)
				_canvas.draw_rect(Rect2(p + Vector2(-0.5, 0), Vector2(3, L.ROW_H)), OUTLINE)
				_canvas.draw_rect(Rect2(p, Vector2(2, L.ROW_H)), Color("d8a63b"))
				_canvas.draw_rect(Rect2(p, Vector2(0.5, L.ROW_H)), Color("f1cf6a"))
				for y in range(0, int(L.ROW_H), 3):
					_canvas.draw_rect(Rect2(p + Vector2(1, y), Vector2(0.5, 1)), Color("ad7a22"))


## The chalk on the holds ahead, and the topo sketch of the line: drawn in as
## a pitch starts, and again while you hold Down to read it.
func _draw_line_and_chalk() -> void:
	if state.status != ClimbState.Status.CLIMBING or _phase == Phase.NIGHT:
		return
	var at := func(r: float, c: float) -> Vector2: return _screen(r, c)
	ClimbTopo.draw_chalk(_canvas, state, at, ClimbTopo.chalkiness(state, profile))
	var fade := 1.0 - clampf((_pitch_age - TOPO_FADE.x) / (TOPO_FADE.y - TOPO_FADE.x), 0.0, 1.0)
	var alpha := maxf(fade if _phase == Phase.CLIMB else 0.0, _look)
	ClimbTopo.draw_line(_canvas, state, at, alpha * 0.95, maxf(_pitch_age / TOPO_DRAW, _look))


## The top: the wall drops away and the view opens over the whole country,
## with you standing on the rim, before the result card.
func _draw_summit() -> void:
	if _summit_pic:
		_draw_painted_summit()
		return
	var a := clampf((_summit_age - 0.9) / 0.8, 0.0, 1.0)
	if a <= 0.0:
		return
	var ease := a * a * (3.0 - 2.0 * a)
	var tint := Color(1, 1, 1, ease)
	_canvas.draw_texture(_sky_tex, Vector2.ZERO, tint)
	if ease >= 0.99:
		_draw_stars()
	for i in _clouds.size():
		var x := fposmod(140.0 + i * 131.0 + _time * (3.0 + i * 1.7), SCREEN.x + 140.0) - 70.0
		_canvas.draw_texture(_clouds[i], Vector2(x, 30.0 + i * 20.0).round(), Color(1, 1, 1, ease * (0.35 if _pal.night else 0.95)))
	# The country sinks a last little way as the view opens.
	var lift := 1.0 + 0.35 * (1.0 - ease)
	for layer: Dictionary in _layers:
		if layer.get("foreground", false):
			continue
		_canvas.draw_texture(layer.tex, Vector2(0, ClimbVista.layer_y(layer, lift)), tint)
	# The rim you stand on, lit along its edge.
	var rock: Color = _pal.get("rock", Color("8a8780"))
	var lit: Color = _pal.get("lit", Color("e4ddcc"))
	var rise := (1.0 - ease) * 30.0
	var rim := PackedVector2Array([Vector2(0, 238 + rise), Vector2(36, 231 + rise), Vector2(84, 227 + rise), Vector2(130, 228 + rise),
		Vector2(168, 234 + rise), Vector2(200, 246 + rise), Vector2(222, 270 + rise), Vector2(0, 270 + rise)])
	_canvas.draw_colored_polygon(rim, Color(rock.darkened(0.4), ease))
	for i in rim.size() - 3:
		_canvas.draw_line(rim[i], rim[i + 1], Color(lit, 0.8 * ease), 1.0)
	# Granite grain on the summit slab.
	for i in 60:
		var h := hash(i * 7919)
		var gp := Vector2(float(h % 200), 240.0 + float((h >> 8) % 30) + rise)
		if gp.x < 200.0 - (gp.y - 240.0 - rise) * 0.2:
			_canvas.draw_rect(Rect2(gp, Vector2(1, 1)), Color(rock.darkened(0.65) if h % 3 else lit.darkened(0.3), 0.7 * ease))
	# You, arms up; and your partner, sitting on the rope.
	var you := Vector2(104, 227 + rise).round()
	var ink := Color(0.082, 0.078, 0.11, ease)
	_canvas.draw_rect(Rect2(you + Vector2(-2, -15), Vector2(4, 8)), ink)
	_canvas.draw_rect(Rect2(you + Vector2(-1, -19), Vector2(3, 3)), ink)
	_canvas.draw_rect(Rect2(you + Vector2(-2, -7), Vector2(1, 7)), ink)
	_canvas.draw_rect(Rect2(you + Vector2(1, -7), Vector2(1, 7)), ink)
	var wave := 1.0 if fmod(_time, 0.8) < 0.4 else 0.0
	_canvas.draw_rect(Rect2(you + Vector2(-4, -21 - wave), Vector2(1, 7)), ink)
	_canvas.draw_rect(Rect2(you + Vector2(3, -21 - wave), Vector2(1, 7)), ink)
	if not route.top_rope:
		var mate := Vector2(62, 230 + rise).round()
		_canvas.draw_rect(Rect2(mate + Vector2(-2, -9), Vector2(5, 6)), ink)
		_canvas.draw_rect(Rect2(mate + Vector2(-1, -12), Vector2(3, 3)), ink)
		_canvas.draw_rect(Rect2(mate + Vector2(-3, -3), Vector2(8, 2)), ink)
		_canvas.draw_line(mate + Vector2(3, -5), you + Vector2(0, -8), Color(ROPE, ease), 1.0)
	_draw_summit_words()


## "You topped out", the route, its height, and the key to carry on.
func _draw_summit_words() -> void:
	var w := clampf((_summit_age - 1.8) * 1.6, 0.0, 1.0)
	if w > 0.0:
		UI.outlined(_canvas, Vector2(SCREEN.x * 0.5, 62), "You topped out", UI.GOLD, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER, w)
		UI.outlined(_canvas, Vector2(SCREEN.x * 0.5, 82), route.display_name, UI.CREAM, 16, -1.0, HORIZONTAL_ALIGNMENT_CENTER, w)
		var days := "" if state.nights_spent <= 0 else ("  ·  %d nights on the wall" % state.nights_spent if state.nights_spent > 1 else "  ·  a night on the wall")
		UI.outlined(_canvas, Vector2(SCREEN.x * 0.5, 98), "%s ft%s" % [_thousands(route.total_height_ft()), days], UI.CREAM, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER, w)
	if _summit_age >= SUMMIT_SKIP + 0.6 and _phase != Phase.RESULT:
		UI.keys(_canvas, Vector2(SCREEN.x - 12, SCREEN.y - 10), "[%s] Carry on" % _button("E", "A"), UI.CREAM, 10, HORIZONTAL_ALIGNMENT_RIGHT)


# ---------------------------------------------------------------- the country

## Sets up the real view beside this climb, if it has one, behind the wall.
func _add_country() -> void:
	var id := "wall_" + route.id
	if not VistaPicture.has_view(id):
		return
	_country_shot = SubViewport.new()
	_country_shot.size = Vector2i(SCREEN * VistaPicture.TEXELS)
	_country_shot.disable_3d = true
	_country_shot.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_country = VistaPicture.new()
	_country.size = _country_shot.size
	_country_shot.add_child(_country)
	_country.show_view(id)
	_country_view = TextureRect.new()
	_country_view.texture = _country_shot.get_texture()
	_country_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_country_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_country_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiScale.fit(_country_view)
	_country_view.add_child(_country_shot)
	add_child(_country_view)


## The route card's picture of the real view, from part of the way up: drawn
## at twice the size of the card's frame and shown at half, so it's as fine as
## a photograph.
func _add_postcard() -> void:
	if _country == null:
		return
	var shot := SubViewport.new()
	shot.size = CARD_SHOT.size
	shot.disable_3d = true
	shot.render_target_update_mode = SubViewport.UPDATE_ONCE
	var pic := VistaPicture.new()
	pic.size = CARD_SHOT.size
	shot.add_child(pic)
	pic.show_view("wall_" + route.id)
	pic.set_light(fmod(GameClock.minutes / 60.0, 24.0), GameClock.season, Weather.today())
	var meta := pic.meta
	pic.set_lower(CARD_BELOW * float(meta.climb_m))
	var level := lerpf(float(meta.level[0]), float(meta.level[1]), sqrt(1.0 - CARD_BELOW))
	pic.set_camera(Vector2(0.0, (level - VistaPicture.horizon_of(meta)) * VistaPicture.TEXELS).round() - Vector2(CARD_SHOT.position), VistaPicture.TEXELS)
	_card_view = TextureRect.new()
	_card_view.texture = shot.get_texture()
	_card_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_card_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_view.size = Vector2(CARD_SHOT.size) / 4.0
	_card_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_view.visible = false
	_card_view.add_child(shot)
	add_child(_card_view)


## Looks out from as high as you are, in the light of the hour: at the foot
## of the route the level line stands low, with the far walls over you, and it
## rises up the screen as the Valley opens out below.
func _update_country(delta: float) -> void:
	if _country == null:
		return
	_country_view.visible = (_phase != Phase.NIGHT or _camped()) and (_summit_pic == null or _summit_age < 0.0 or _summit_open() < 1.0)
	if not _country_view.visible:
		return
	var hour := fmod(_hour(), 24.0)
	var storm := 1.0 if state.is_stormy() else 0.0
	storm = storm if _country_storm < 0.0 else move_toward(_country_storm, storm, delta * 0.5)
	_country_age += delta
	if hour != _country_hour or storm != _country_storm:
		_country_age = COUNTRY_TICK
		_country_hour = hour
		_country_storm = storm
		var weather := Weather.today().duplicate()
		weather["clouds"] = lerpf(weather.get("clouds", 0.3), 0.9, storm)
		weather["rain"] = 0.6 * storm
		weather["snow"] = 0.0
		_country.set_light(hour, GameClock.season, weather)
		_country.set_moonlight(2.8)
	var at := _country_at()
	var from := {"lower": at.x, "origin": ((Vector2(0.0, at.y) + _shake_offset()) * VistaPicture.TEXELS).round()}
	if from == _country_from and _country_age < COUNTRY_TICK:
		return
	_country_from = from
	_country_age = 0.0
	_country.set_lower(from.lower)
	_country.set_camera(from.origin, VistaPicture.TEXELS)
	_country_shot.render_target_update_mode = SubViewport.UPDATE_ONCE


## Where the view beside the wall looks from now: how far below the top (m),
## and where the picture's top edge goes on the screen.
func _country_at() -> Vector2:
	var up := 1.0 if _under_the_top() else _progress()
	var meta := _country.meta
	var level := lerpf(float(meta.level[0]), float(meta.level[1]), sqrt(up))
	return Vector2((1.0 - up) * float(meta.climb_m), level - VistaPicture.horizon_of(meta))


## True on a route that is all one roof: you cross under the rim, and the view
## keeps to one height. (The Nose's roof is only one pitch on the way up.)
func _under_the_top() -> bool:
	return _roof and route.pitches.size() == 1


## True through a night spent with the real country below.
func _camped() -> bool:
	return _phase == Phase.NIGHT and _country != null and _summit_pic != null


# ---------------------------------------------------------------- the top

## Sets up the painted view from the top of this climb, if it has one: the
## picture over the wall, and a layer in front of it for you and the cards.
func _add_summit_view() -> void:
	var id := "topout_" + route.id
	if route.boulder or not VistaPicture.has_view(id):
		return
	_summit_pic = VistaPicture.new()
	UiScale.fit(_summit_pic)
	_summit_pic.visible = false
	add_child(_summit_pic)
	_summit_pic.show_view(id)
	_front = _screen_item(_draw_front)


## The layer in front of the painted view.
func _draw_front() -> void:
	if _phase == Phase.NIGHT:
		return
	var back := _canvas
	_canvas = _front
	_draw_over(_progress())
	_canvas = back


## How much of the painted view shows, 0..1, as it opens out of the dip.
func _summit_open() -> float:
	var a := clampf((_summit_age - 0.9) / 0.8, 0.0, 1.0)
	return a * a * (3.0 - 2.0 * a)


## The painted view's zoom: it fills the screen's height.
func _summit_zoom() -> float:
	var h := VistaPicture.size_of(_summit_pic.meta).y
	return maxf(1.0, SCREEN.y / h)


## Lights the painted view for the hour you topped out at and frames it: the
## first landmark's top a third of the way down, a little right of middle,
## then a slow pan right across the country while it holds.
func _update_summit_view() -> void:
	var open := _summit_open() if _summit_age >= 0.0 else 0.0
	_summit_pic.visible = open > 0.0
	if open <= 0.0:
		return
	var meta := _summit_pic.meta
	var z := _summit_zoom()
	var size := VistaPicture.size_of(meta)
	if not _summit_lit:
		_summit_lit = true
		var weather := Weather.today()
		if state.is_stormy():
			weather = weather.duplicate()
			weather["clouds"] = 0.9
			weather["rain"] = 0.6
		_summit_pic.set_light(fmod(_hour(), 24.0), GameClock.season, weather)
		var mid := size.x * 0.5
		_summit_peak = VistaPicture.horizon_of(meta)
		var anchors: Dictionary = meta.get("anchors", {})
		for k: String in anchors:
			var an: Array = anchors[k]
			if an.size() >= 5 and int(an[4]) == 0:
				mid = float(an[0]) / VistaPicture.TEXELS
				_summit_peak = minf(_summit_peak, float(an[1]) / VistaPicture.TEXELS)
				break
		var room := maxf(size.x - SCREEN.x / z, 0.0)
		var from := clampf(mid - SCREEN.x * 0.5 / z - 26.0, 0.0, room)
		_summit_pan = Vector2(from, minf(from + 52.0, room))
	var t := clampf((_summit_age - 0.9) / SUMMIT_HOLD, 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	var x := lerpf(_summit_pan.x, _summit_pan.y, t)
	# The landmark's top (or the level line, if it stands lower) a third of
	# the way down, with the sky above it and the drop below.
	var y := clampf(SCREEN.y * 0.32 - _summit_peak * z, SCREEN.y - size.y * z, 0.0)
	# The country rises the last little way into place as it opens.
	y += (1.0 - open) * 14.0
	_summit_cam = Vector2(-x * z, y).round()
	_summit_pic.set_camera(_summit_cam, z)
	_summit_pic.modulate = Color(1, 1, 1, open)
	if _summit_spots.is_empty():
		var you := _summit_stand(0.36, 30)
		# Your partner a few steps off, on the side with more screen.
		var you_x := you.x * z + _summit_cam.x
		var side := -1.0 if you_x > SCREEN.x * 0.3 else 1.0
		_summit_spots = [you, _summit_stand((you_x + side * 46.0) / SCREEN.x, 4)]


## A spot near [param frac] of the way across the screen, on the bottom edge,
## where the painted view shows the rock you stand on (not the drop), so
## nobody stands in the air. In panorama art pixels: it pans with the view.
func _summit_stand(frac: float, steps: int) -> Vector2:
	var tex: Texture2D = load(VistaPicture.DIR + _summit_pic.view_id + "/terrain.webp")
	var aux := tex.get_image() if tex else null
	if aux and aux.is_compressed():
		aux.decompress()
	var z := _summit_zoom()
	var y := SCREEN.y - 6.0
	var spot := Vector2(SCREEN.x * frac, y)
	if aux:
		var found := false
		for step in steps:
			for side in [1.0, -1.0]:
				var x: float = SCREEN.x * frac + side * step * 8.0
				if found or x < 16.0 or x > SCREEN.x - 16.0:
					continue
				var tx := (Vector2(x, y) - _summit_cam) * VistaPicture.TEXELS / z
				if tx.x < 0 or tx.y < 0 or tx.x >= aux.get_width() or tx.y >= aux.get_height():
					continue
				# green: sqrt(distance / 120 km); 0.03 is about 100 m away
				if aux.get_pixelv(Vector2i(tx)).g < 0.03:
					spot.x = x
					found = true
	return ((spot - _summit_cam) / z).round()


## A panorama spot (art pixels) on screen.
func _summit_screen(spot: Vector2) -> Vector2:
	return (spot * _summit_zoom() + _summit_cam).round()


## You on the top with your arms up, your partner cheering by the anchor, in
## front of the painted view.
func _draw_painted_summit() -> void:
	var ease := _summit_open()
	if ease <= 0.0 or _summit_spots.size() < 2:
		return
	var shade := Color(0.082, 0.078, 0.11, 0.35 * ease)
	var you := _summit_screen(_summit_spots[0])
	var tint := Color(1, 1, 1, ease)
	if not route.top_rope:
		var tex := ClimbSprites.belayer(belayer_look, "cheer", int(_time * 2.0) % 3)
		var sz := tex.get_size()
		var mate := _summit_screen(_summit_spots[1])
		_canvas.draw_rect(Rect2(mate + Vector2(-10, -2), Vector2(20, 2)), shade)
		_canvas.draw_line(mate + Vector2(4, -14), you + Vector2(0, -30), Color(ROPE, ease), 1.0)
		_canvas.draw_texture(tex, (mate - Vector2(sz.x * 0.5, sz.y - 2)).round(), tint)
	var flags := {}
	var sun := _sun_on_you()
	flags.merge({"rim": sun.rim, "rim_side": sun.side, "rim_amount": sun.amount, "rim_night": sun.get("night", false)})
	var me := ClimbSprites.climber(ClimbSprites.cheer_pose(), _kit, flags)
	_canvas.draw_rect(Rect2(you + Vector2(-9, -2), Vector2(18, 2)), shade)
	var bob := 1.0 if fmod(_time, 0.8) < 0.4 else 0.0
	_canvas.draw_texture(me, (you - ClimbSprites.ORIGIN - Vector2(0, 24 + bob)).round(), tint)
	_draw_summit_words()


func _bolt_pos(cell: Vector2i) -> Vector2:
	return (_screen(cell.y, cell.x) + Vector2(10, -5)).round()


## Quickdraws hanging from clipped bolts, and cams in their cracks.
func _draw_protection() -> void:
	var cams := 0
	for piece: Dictionary in state.protection:
		var cell: Vector2i = piece.cell
		if piece.kind == "draw":
			var p := _bolt_pos(cell)
			var tex := ClimbSprites.hardware("pin_draw" if piece.get("hw", "bolt") == "pin" else "draw")
			_canvas.draw_texture(tex, p + Vector2(-5, -2))
		else:
			var p := (_screen(cell.y, cell.x) + Vector2(4, -4)).round()
			if piece.get("hw", "cam") == "pin":
				# A piton nailed for an aid move (NailCheck), with a draw on it.
				_canvas.draw_texture(ClimbSprites.hardware("pin_draw"), p + Vector2(-6, -4))
				continue
			if piece.has("quality"):
				# a cam, nut or sling from your rack, in its size's color (ClimbGearArt)
				ClimbGearArt.placed(_canvas, p + Vector2(0, -3), piece, _time)
			else:
				# cams go in in rack order, so each shows its size's color (CamSizes)
				_canvas.draw_texture(ClimbSprites.hardware("cam", CamSizes.size_of(cams)), p + Vector2(-6, -4))
			cams += 1


## The width of every crack near you, a tick in the color of the cam that
## fits it; the one you're on is named. Booty glints.
func _draw_crack_cues() -> void:
	if route.boulder or route.top_rope or state.status != ClimbState.Status.CLIMBING or _phase == Phase.INTRO:
		return
	for r in range(maxi(state.row - 1, 1), mini(state.row + 3, state.top_row)):
		for c: int in state.holds.get(r, {}):
			var hold: Dictionary = state.holds[r][c]
			if not hold.get("crack", false):
				continue
			var p := (_screen(r, c) + Vector2(-9, 0)).round()
			var here := r == state.row and c == state.col and _move_t >= 1.0
			ClimbGearArt.crack_tick(_canvas, p, int(hold.get("width", 4)), here and state.can_place_cam() and _phase == Phase.CLIMB)
			if hold.has("booty"):
				var twinkle := 0.5 + 0.5 * sin(_time * 4.0 + r)
				_canvas.draw_rect(Rect2(p + Vector2(10, -8), Vector2(2, 2)), Color(UI.CREAM, twinkle))
				_canvas.draw_rect(Rect2(p + Vector2(9, -7), Vector2(4, 0.5 + twinkle)), Color(Color("9fd8ff"), twinkle))


## Where the rope leaves each piece of protection.
func _rope_point(piece: Dictionary) -> Vector2:
	var cell: Vector2i = piece.cell
	if piece.kind == "draw":
		return _bolt_pos(cell) + Vector2(0, 12)
	return (_screen(cell.y, cell.x) + Vector2(4, 10)).round()


## The rope: from the belayer up through every piece to the climber's harness
## (a top rope runs up to the anchor and back), with a little sag between.
func _draw_rope() -> void:
	if route.boulder:
		return
	var points: Array[Vector2] = [_belay_spot() + Vector2(8, -22)]
	if route.top_rope:
		var anchor := Vector2(_screen(0, ClimbState.COLUMNS / 2).x + 6, _ledge_y(state.top_row) - 6)
		points.append(anchor)
		points.append(_harness() + Vector2(0, -2))
	else:
		for piece in state.protection:
			points.append(_rope_point(piece))
		points.append(_harness())
	var falling := _move_kind == "fall" and _move_t < 1.0 and not _caught
	for i in points.size() - 1:
		var sag := 0.07 if i == 0 else 0.06
		if route.top_rope:
			sag = 0.0 if i == 0 else 0.01
		elif i == points.size() - 2:
			# The last span: slack loops in the air while you drop, snaps
			# straight as it catches, and slackens again as it settles.
			if falling:
				sag = 0.14
			elif _twang > 0.0:
				sag *= 1.0 - _twang
		_sag(points[i], points[i + 1], sag)
	if not route.top_rope:
		# The tail piled below the belayer.
		if _belayer_in_view():
			_coil(points[0] + Vector2(-4, 22))


## One span of rope between two points, hanging in a curve that sways (more
## in the wind). Drawn at screen resolution: a 3 px rope with a dark edge and
## a lit thread, its sheath flecked every few pixels.
func _sag(a: Vector2, b: Vector2, amount: float) -> void:
	var length := a.distance_to(b)
	var sway := sin(_time * 1.6 + a.y * 0.02) * (4.0 if state.is_windy() else 1.5)
	# After a fall the rope bounces as it takes the weight and settles.
	sway += sin(_time * 24.0) * _twang * _twang * minf(length * 0.08, 7.0)
	var mid := (a + b) / 2.0 + Vector2(length * amount * 0.5 + sway, length * amount * 0.6 - cos(_time * 24.0) * _twang * _twang * 3.0)
	var pts := PackedVector2Array()
	var n := clampi(int(length / 3.0), 8, 48)
	for i in n + 1:
		var t := i / float(n)
		pts.append((a.lerp(mid, t).lerp(mid.lerp(b, t), t) * 2.0).round() / 2.0)
	# A full screen pixel of dark edge each side, so the red rope holds up
	# against dusk-orange and lamplit rock instead of melting into it.
	_canvas.draw_polyline(pts, OUTLINE, 2.5)
	_canvas.draw_polyline(pts, ROPE, 1.5)
	# A lit thread and the sheath's pattern.
	var lit := PackedVector2Array()
	for p in pts:
		lit.append(p + Vector2(-0.25, -0.5))
	_canvas.draw_polyline(lit, ROPE_LIT, 0.5)
	for i in range(1, pts.size(), 3):
		_canvas.draw_rect(Rect2(pts[i], Vector2(0.5, 0.5)), ROPE_DARK.darkened(0.3))


func _coil(p: Vector2) -> void:
	_canvas.draw_texture(ClimbGearArt.rope_pile(ROPE, ROPE_LIT, ROPE_DARK), (p + Vector2(-9, -5)).round())


var _belay_frame := 0
var _belay_frame_t := 0.0


## False once the belay ledge has sunk below the gear tray as you climb.
func _belayer_in_view() -> bool:
	var p := _belay_spot()
	return p.y >= -30 and p.y <= TRAY_TOP + 6.0


func _draw_belayer() -> void:
	var p := _belay_spot()
	if not _belayer_in_view():
		return
	var mode := "belay"
	if route.top_rope or (state.pitch > 0 and route.pitches.size() >= 5) or _roof:
		mode = "anchor"
	elif state.row > 0 and state.status == ClimbState.Status.CLIMBING:
		mode = "look_up"
	if route.boulder:
		mode = "spot"
	# A pay-out hop when you move, a quick take-in on a catch.
	var frame := 0
	if _belay_frame_t > 0.0:
		frame = _belay_frame
		_belay_frame_t -= get_process_delta_time()
	if state.status == ClimbState.Status.TOPPED_OUT:
		mode = "cheer"
		frame = int(_time * 2.0) % 3
	var tex := ClimbSprites.belayer(belayer_look, mode, frame)
	var sz := tex.get_size()
	var pos := Vector2(p.x - sz.x * 0.5, p.y - sz.y + 4 + (2 if mode == "anchor" else 0))
	# A soft shadow on the ledge.
	_canvas.draw_rect(Rect2(p + Vector2(-9, 0), Vector2(18, 2)), Color(0.082, 0.078, 0.11, 0.25))
	_canvas.draw_texture(tex, pos.round())
	ClimbHud.speech(_canvas, p + Vector2(0, -26), _speech_text, belayer_look.get("name", ""), _speech_age,
		Rect2(_torso() + Vector2(-40, -62), Vector2(80, 116)))


## The climber, with their gear.
func _draw_climber() -> void:
	var pose := _pose()
	_drawn_pose = pose
	_drawn_torso = _torso() - _wall_off()
	var flags := {"portaledge": route.nights > 0 and state.has_portaledge, "aiders": state.has_aiders and bool(state.spec.get("hard_aid", false)),
		"snow": state.is_snow()}
	var sun := _sun_on_you()
	if pose.get("mode", "") != "chimney":
		flags.merge({"rim": sun.rim, "rim_side": sun.side, "rim_amount": sun.amount, "rim_night": sun.get("night", false)})
	var tex := ClimbSprites.climber(pose, _kit, flags)
	var o := ClimbSprites.ORIGIN
	var torso := _torso()
	var swing := _swing()
	if swing:
		# The rope you're swinging on, from the piece above where you hung.
		var pivot := torso - Vector2(sin(swing.angle), cos(swing.angle)) * SWING_RADIUS
		_canvas.draw_line(pivot, _harness(), OUTLINE, 2.0)
		_canvas.draw_line(pivot, _harness(), ROPE, 1.0)
		_canvas.draw_texture(ClimbSprites.hardware("cam", 0), (pivot + Vector2(-6, -10)).round())
	if pose.get("mode", "") == "chimney":
		torso.x = roundf(L.CHIMNEY_X + int(pose.side) * 6.0)
	var pos := torso - o + Vector2(_wind_sway(), 0)
	if not _roof and not swing and pose.get("mode", "") != "chimney" and _shown.y > 0.45 and sun.shadow_a > 0.0:
		# Your shadow on the rock, thrown away from the sun: long and to one
		# side early and late, short and straight down at midday. It seats
		# you on the face rather than floating over it.
		_canvas.draw_texture(tex, ((pos + sun.shadow) * 2.0).round() / 2.0, Color(0.06, 0.05, 0.1, sun.shadow_a))
	# Half a menu pixel is one screen pixel: the climber sways that finely.
	_canvas.draw_texture(tex, (pos * 2.0).round() / 2.0)
	# The haul bag swings below on a big wall.
	if route.nights > 0 and state.has_haul_bag and _shown.y > 0.5:
		var hp := torso + Vector2(-14, 46 + sin(_time * 1.3) * 2.0)
		if _phase == Phase.CRUX and _crux.get("kind", "") == "haul":
			# Coming up the haul line, a stroke at a time.
			hp.y += (1.0 - float(_crux.check.height)) * HAUL_DROP
			if _crux.check.snag >= 0:
				hp.x += sin(_time * 30.0)
		_canvas.draw_line(torso + Vector2(-2, 6), hp + Vector2(0, -4), ROPE_DARK, 2.0)
		_canvas.draw_texture(UI.icon_texture("haul_bag"), (hp + Vector2(-8, -6)).round())
	# Headlamp glow after dark (on High, ClimbLight's real headlamp).
	if _pal.night and _light == null:
		for i in 6:
			_canvas.draw_circle(torso + Vector2(0, -14), 52.0 - i * 8.0, Color(1, 0.831, 0.541, 0.045))


## How the light falls on you at this hour: the rim colour on the side it
## comes from (ClimberHD.rim_light), and where your shadow lies on the rock
## and how dark. The sun crosses from the east (screen right, the way
## ClimbLight lights the wall) to the west.
func _sun_on_you() -> Dictionary:
	var hour := fposmod(_hour(), 24.0)
	if _pal.is_empty() or _pal.night:
		return {"rim": "9fc4ff", "side": 0, "amount": 0.6, "shadow": Vector2.ZERO, "shadow_a": 0.0, "night": true}
	var day := Sun.daylight(hour) * (0.3 if state.is_stormy() else 1.0)
	if day < 0.3:
		# Dusk and first light: a soft rose rim from the sky, no shadow.
		return {"rim": "e89890", "side": 0, "amount": 0.6, "shadow": Vector2.ZERO, "shadow_a": 0.0}
	var toward := Sun.direction(hour)
	var gold := Sun.golden(hour)
	var side := 1 if toward.x > 0.3 else (-1 if toward.x < -0.3 else 0)
	var rim := "ffe9b0"
	var amount := 0.7
	if gold > 0.3:
		rim = "ffc070"
		amount = 0.85
	# 3 px out at midday to 10 px early and late, always a little below.
	var shadow := Vector2(-toward.x * (3.0 + 7.0 * gold), 2.0 + 1.0 * gold)
	return {"rim": rim, "side": side, "amount": amount, "shadow": shadow, "shadow_a": 0.42 * day}


## The step the pose is drawn for: even with the right hand high, odd with
## the left. It follows the hand that made the last move (Left reaches with
## the left hand, Right with the right); a match keeps alternating.
func _pose_step() -> int:
	match state.last_hand:
		"right":
			return _step - posmod(_step, 2)
		"left":
			return _step - posmod(_step, 2) + 1
	return _step


## The pose to draw now: a stance that eases into the next one while a move
## plays, with the special poses (fall, hang, cheer, chalk, protect, eat,
## roof, chimney) from ClimbSprites.
func _pose() -> Dictionary:
	var step := _pose_step()
	var a := ClimbSprites.style_pose(state.style(), step)
	if _roof:
		a = ClimbSprites.roof_pose(step)
	elif state.style() == "chimney":
		a = ClimbSprites.chimney_pose(-1 if step % 2 == 0 else 1)
	if _move_t < 1.0:
		var b: Dictionary = ClimbSprites.style_pose(state.style(), step - 1)
		if _roof:
			b = ClimbSprites.roof_pose(step - 1)
		elif state.style() == "chimney":
			b = ClimbSprites.chimney_pose(-1 if (step - 1) % 2 == 0 else 1)
		var t := _move_t * _move_t * (3.0 - 2.0 * _move_t)
		var lean_move := _reach * sin(t * PI) * 2.0
		if a.get("mode", "") == "chimney":
			# Hop across the slot: the pose flips at the halfway point.
			a = a if t > 0.5 else b
		elif _move_kind == "move" and not _roof and not _limb_start.is_empty():
			# Each hand and foot stays on the rock until it moves.
			a["lean"] = float(a.get("lean", 0)) + roundf(_reach * sin(_ease_out(_move_t / 0.7) * PI) * 1.5)
			_pinned_limbs(a, _move_t, "hr" if (step % 2) == 0 else "hl")
		else:
			a = ClimbSprites.blend_pose(b, a, t)
			# The hand that's reaching goes up over the next hold first.
			var arc := sin(t * PI) * 5.0
			if not _roof:
				a["hr" if (step % 2) == 0 else "hl"] += Vector2(0, -arc)
			a["lean"] = float(a.get("lean", 0)) + lean_move
	elif a.get("mode", "") != "chimney":
		a["lean"] = float(a.get("lean", 0)) + roundf(sin(_time * 2.0) * 0.6) + (1.0 if state.stamina <= 25 and fmod(_time, 1.2) < 0.15 else 0.0)
	var mode := _pose_mode
	# The last move onto a ledge is a mantel.
	if not _roof and a.get("mode", "") != "chimney" and _move_t < 1.0 and state.row == state.top_row and _pose_mode == "wall":
		a = ClimbSprites.blend_pose(a, ClimbSprites.mantle_pose(), sin(_move_t * PI))
	var on_ledge := _shown.y < 0.45 or _shown.y > state.top_row - 0.45
	if on_ledge and mode == "wall" and state.status == ClimbState.Status.CLIMBING:
		mode = "stand"
	match mode:
		"stand":
			a = ClimbSprites.stand_pose()
		"fall":
			if _move_kind == "fall" and _caught and _move_t < 1.0 and not route.boulder:
				# On the rope: jerked upright at the catch, legs swinging
				# with the bounce.
				a = ClimbSprites.hang_pose()
				var s := (_move_t * _move_dur - _fall_free)
				var swing := exp(-BOUNCE_DAMP * s) * sin(BOUNCE_FREQ * s)
				a["fr"] += Vector2(roundf(swing * 3.0), roundf(-swing * 2.0))
				a["fl"] += Vector2(roundf(swing * 3.0), roundf(-swing * 2.0))
				a["tilt"] = roundf(2.0 - swing * 2.0)
			else:
				a = ClimbSprites.fall_pose()
				a["hr"] += Vector2(0, sin(_time * 30.0) * 2.0)
			if _move_t >= 1.0:
				# Off a boulder you land on your feet on the pad.
				_pose_mode = "wall" if route.boulder else "hang"
		"hang":
			a = ClimbSprites.hang_pose()
			if _move_t >= 1.0 and fmod(_time, 2.5) > 2.45:
				_pose_mode = "wall"
		"cheer":
			a = ClimbSprites.cheer_pose()
			a["lean"] = roundf(sin(_time * 9.0))
	# Other short actions.
	if _act_t < 1.0 and mode in ["wall", "stand", "hang"] and a.get("mode", "") != "chimney":
		match _act_kind:
			"chalk":
				a = ClimbSprites.chalk_pose(step)
			"protect":
				a = ClimbSprites.protect_pose(step)
			"eat":
				a = ClimbSprites.eat_pose()
			"shake":
				a = ClimbSprites.rest_pose()
				a["hl"] += Vector2(sin(_time * 40.0) * 1.5, 0)
	if mode == "wall" and a.get("mode", "") != "chimney" and not _roof:
		if _move_kind == "leap" and _move_t < 1.0:
			return Stage.leap(_move_t, _leap_side)
		if _land_age < LAND_SWING and _move_t >= 1.0 and _phase == Phase.CLIMB and not reaching:
			return Stage.catch_swing(_land_age / LAND_SWING, _land_side)
		if tucked:
			a = Stage.tuck()
		elif _knock > 0.0:
			a["lean"] = float(a.get("lean", 0)) + roundf(sin(_time * 40.0) * 3.0 * _knock)
	if _phase == Phase.CRUX and _move_t >= 1.0 and Stage.has(_crux.get("kind", "")) and (a.get("mode", "") != "chimney" or _crux.kind == "save"):
		var staged := Stage.pose(_stage_data(), a, _stage_off, _time)
		if not staged.is_empty():
			if state.chalk_moves > 0:
				staged["chalk"] = true
			return staged
	if _phase == Phase.CRUX and _crux.get("kind", "") == "dyno":
		a = ClimbSprites.chicken_wing_pose(_crux.charge if _crux.holding else 0.0)
	var swing := _swing()
	if swing:
		# Hanging on the rope, legs running across the face.
		a = ClimbSprites.hang_pose()
		a["tilt"] = int(clampf(-swing.angle * 3.0, -3.0, 3.0))
		if absf(swing.speed) > 0.3:
			var run := sin(_time * 16.0) * 3.0
			a["fr"] += Vector2(run, 0)
			a["fl"] -= Vector2(run, 0)
	elif _phase == Phase.CRUX and _crux.get("kind", "") == "layback":
		# Hands on the flake, feet on the wall: the harder you pull, the more you lean out.
		a = ClimbSprites.style_pose("flake", step)
		a["lean"] = float(a.get("lean", 0)) - roundf(2.0 * float(_crux.check.tension))
	if state.chalk_moves > 0:
		a["chalk"] = true
	if mode == "wall" and a.get("mode", "") != "chimney" and not swing:
		_grip_pose(a, step)
	return a


## Puts each hand's shape and each foot's technique on [param a] (see
## HoldShape, ClimberHD): the hand that went up last is on the hold you're
## on, the other is still on the one you came from, and a reaching hand is
## open until it lands. On a sidepull or a gaston the other leg flags out.
func _grip_pose(a: Dictionary, step: int) -> void:
	var here := state.hold_at(state.row, state.col)
	var below := state.hold_at(roundi(_from.y), roundi(_from.x))
	if below.is_empty() or _from.y >= state.row:
		below = here
	var high := "gr" if step % 2 == 0 else "gl"
	var low := "gl" if high == "gr" else "gr"
	# The grabbing hand is on its hold from early in the move; the trailing
	# one lets go of the hold below, and is open in the air until it lands.
	a[high] = "" if _move_t < 0.25 else str(here.get("shape", "jug"))
	a[low] = "" if _move_t > 0.35 and _move_t < 0.85 else str(below.get("shape", "jug"))
	var foot := str(here.get("foot", "edge"))
	a["ftr"] = foot
	a["ftl"] = foot
	if _move_t >= 1.0 and a[high] in ["sidepull", "gaston"]:
		var side := -1.0 if high == "gr" else 1.0
		a["fl" if side < 0 else "fr"] = Vector2(side * 15.0, 13.0)
	# A hand reaching for the next hold (ClimbReach) lets go and rises
	# toward it, open, as the ring closes; past the hold it overreaches.
	if reaching and _move_t >= 1.0:
		var grip_key := low
		if reaching.hand == "right":
			grip_key = "gr"
		elif reaching.hand == "left":
			grip_key = "gl"
		var hand_key := "hr" if grip_key == "gr" else "hl"
		var side_x := 1.0 if hand_key == "hr" else -1.0
		var p := clampf(reaching.progress(), 0.0, 1.2)
		if _roof or a.get("mode", "") == "chimney":
			var goal := Vector2(side_x * 5.0 + reaching.dx * 9.0, -27.0)
			a[hand_key] = (a[hand_key] as Vector2).lerp(goal, p * 0.85)
			a["lean"] = float(a.get("lean", 0)) + reaching.dx * p * 1.5
		else:
			# The hand goes for the real hold: where it will grip once the
			# move is made. The arm is shorter than the gap, so it stretches
			# out at full length toward it, and the body stands up to meet it
			# (_lift); the grab snaps it on.
			var end := ClimbSprites.style_pose(state.style(), 0 if hand_key == "hr" else 1)
			var target := _torso_at(Vector2(state.col + reaching.dx, state.row + 1)) + (end[hand_key] as Vector2)
			var torso_now := _torso()
			var lean := float(a.get("lean", 0))
			var goal := target - torso_now - _lean_shift(hand_key, lean)
			var u := _ease_out(p / maxf(reaching.center, 0.1))
			# Hanging on past the hold, the hand trembles over it.
			var tremble := Vector2.ZERO
			if p > reaching.center:
				tremble = Vector2(roundf(sin(_time * TAU * 12.0)), 0)
			a[hand_key] = (a[hand_key] as Vector2).lerp(goal, u) + tremble
			# The rest stays on the rock while the body stands up.
			for k in ["hr", "hl", "fr", "fl"]:
				if k != hand_key:
					a[k] = (a.get(k, Vector2.ZERO) as Vector2) - _lift
		a[grip_key] = ""
	# A sloppy grab: the feet cut loose for a moment and swing back in.
	if last_grab == "sloppy" and _move_t < 1.0:
		var cut := sin(_move_t * PI) * 5.0
		a["fr"] = (a.get("fr", Vector2(5, 18)) as Vector2) + Vector2(2, cut)
		a["fl"] = (a.get("fl", Vector2(-5, 18)) as Vector2) + Vector2(-2, cut)
		a["ftr"] = "step"
		a["ftl"] = "step"


## The crux being played, on the wall round the climber (ClimbCruxStage).
func _draw_stage() -> void:
	if _phase != Phase.CRUX or _move_t < 1.0 or not Stage.has(_crux.get("kind", "")):
		return
	# A second try's name waits for the first one's "Missed!" to clear.
	Stage.draw(_canvas, _stage_data(), _crux.name if _crux_result_age > 1.2 else "", _torso_at(_shown).round(), _torso(), _time)


## The crux for ClimbCruxStage, with the bolt you're clipping (if it is one)
## as a spot out from the torso.
func _stage_data() -> Dictionary:
	if not (_crux.get("gate") is Vector2i):
		return _crux
	var data := _crux.duplicate()
	data["gate"] = _bolt_pos(_crux.gate) + Vector2(0, 8) - _torso()
	return data


## Holds that are coming off, for anyone who looks before they grab: cracked
## through and dribbling grit.
func _draw_loose() -> void:
	if state.status != ClimbState.Status.CLIMBING:
		return
	for r in range(state.row, mini(state.row + 6, state.top_row)):
		for c: int in state.holds.get(r, {}):
			if state.holds[r][c].get("loose", false) and not (moments.active.get("kind", "") == "loose" and r == state.row and c == state.col):
				ClimbMomentsArt.crumble(_canvas, _screen(r, c), 0.0)


## With Shift down, the holds you could throw for: a dotted leap to each.
func _draw_throws() -> void:
	if _phase != Phase.CLIMB or _move_t < 1.0 or reaching or not Input.is_action_pressed("assist"):
		return
	var hands := _torso() + Vector2(0, -20)
	for dx in [-1, 0, 1]:
		if state.can_jug(dx) or state.can_aid(dx) or not state.can_throw(dx):
			continue
		var cell := state.throw_target(dx)
		var p := _screen(cell.y, cell.x).round()
		for i in range(1, 9):
			var u := i / 9.0
			var q := hands.lerp(p, u) + Vector2(0, -sin(u * PI) * 10.0)
			_canvas.draw_rect(Rect2(q.round() - Vector2(1, 1), Vector2(2, 2)), Color(UI.GOLD, 0.35 + 0.5 * fposmod(_time * 1.5 - u, 1.0)))
		_canvas.draw_arc(p, 8.0, 0, TAU, 20, Color(UI.SHADOW, 0.8), 3.0)
		_canvas.draw_arc(p, 8.0, 0, TAU, 20, UI.GOLD, 1.5)
		UI.tag(_canvas, p + Vector2(0, -13), "-%d" % state.throw_cost(dx), UI.GOLD, 10, HORIZONTAL_ALIGNMENT_CENTER)


## True when Shift and an arrow would throw, whichever way.
func _throws_open() -> bool:
	for dx in [-1, 0, 1]:
		if not state.can_jug(dx) and not state.can_aid(dx) and state.can_throw(dx):
			return true
	return false


## [param keyboard] or [param gamepad], for the device in use (MenuInput.button).
func _button(keyboard: String, gamepad: String) -> String:
	return MenuInput.button(get_tree() if is_inside_tree() else null, keyboard, gamepad)


## The key hints under the toolbar. [param usable] is this frame's
## [method _usable], whose "eat" it reuses: can_eat looks through and sorts
## the pack's food each time, and this ran it twice a frame more at a belay.
func _hint(usable: Dictionary) -> String:
	if state.status != ClimbState.Status.CLIMBING:
		return ""
	if state.is_pumped():
		return "[%s] Eat, then try the move again" % _button("E", "A")
	var parts: Array[String] = []
	if Input.is_action_pressed("assist") and _throws_open():
		return "[%s] Throw for a far hold" % _button("Arrows", "Stick")
	if state.can_take_booty():
		parts.append("[%s] Work the stuck gear free" % _button("Space", "X"))
	elif state.can_clip():
		parts.append("[%s] %s" % [_button("Space", "X"), "Clip the bolt" if state.bolt_kinds.get(state.row, "bolt") == "bolt" else "Clip the old piton"])
	elif state.can_place_cam():
		var width := state.crack_width(state.row, state.col)
		parts.append("[%s] Place gear (%s)" % [_button("Space", "X"), ClimbRack.width_size(width) if state.has_fit(width) else "nothing fits"])
	var eat: bool = usable.get("eat", false)
	if state.is_at_belay() and (not route.boulder or eat):
		if eat:
			parts.append("[%s] Eat" % _button("E", "A"))
	elif state.can_shake():
		parts.append("[%s] Shake out" % _button("E", "A"))
	elif state.can_chalk():
		parts.append("[%s] Chalk up" % _button("E", "A"))
	for dx in [-1, 0, 1]:
		if state.can_jug(dx):
			parts.append("[%s]+[%s] Jug" % [_button("Shift", "Y"), _button("Arrows", "Stick")])
			break
	for dx in [-1, 0, 1]:
		if state.can_aid(dx):
			parts.append("[%s]+[%s] Aid" % [_button("Shift", "Y"), _button("Arrows", "Stick")])
			break
	if parts.is_empty() and state.throws < 3 and _pitch_age > 6.0:
		for dx in [-1, 0, 1]:
			if state.can_throw(dx):
				parts.append("[%s]+[%s] Throw for a far hold" % [_button("Shift", "Y"), _button("Arrows", "Stick")])
				break
	if not route.boulder and _pitch_age < 8.0 and parts.size() < 2 and not moments.is_danger():
		parts.append("[%s] Read the line" % _button("Down", "Stick"))
	if parts.is_empty():
		# The reminder is for the first minute; after that it just covers the wall.
		if _time < 40.0 and state.pitch == 0:
			var climb := "Climb"
			match Settings.climb_moves:
				Settings.ClimbMoves.REACH:
					climb = "Hold to reach, let go to grab"
				Settings.ClimbMoves.TWO_TAPS:
					climb = "Tap to reach, tap to grab"
			return "[%s] %s    [%s] Retreat" % [_button("Arrows", "Stick"), climb, _button("Esc", "B")]
		return ""
	return "    ".join(parts)


func _usable() -> Dictionary:
	var out := {}
	if state.status != ClimbState.Status.CLIMBING:
		return out
	out["cam"] = state.can_place_cam() and not state.can_clip()
	out["clip"] = state.can_clip()
	out["chalk"] = state.can_chalk() and not state.can_shake()
	out["eat"] = state.can_eat()
	for dx in [-1, 0, 1]:
		out["jug"] = out.get("jug", false) or state.can_jug(dx)
		out["aid"] = out.get("aid", false) or state.can_aid(dx)
	return out


## Rings round the holds you can reach, with what each move costs.
## Screen point of the hold being reached for.
func _reach_target() -> Vector2:
	if reaching == null:
		return Vector2.ZERO
	return _screen(state.row + 1, state.col + reaching.dx).round()


func _draw_reachable() -> void:
	if state.status != ClimbState.Status.CLIMBING or _move_t < 1.0 or _phase != Phase.CLIMB or reaching:
		return
	var pulse := 0.8 + 0.2 * sin(_time * 5.0)
	for dx in [-1, 0, 1]:
		var r := state.row + 1
		var c: int = state.col + dx
		if state.hold_at(r, c).is_empty():
			continue
		var p := _screen(r, c).round()
		var hold := state.hold_at(r, c)
		var cost := state.move_cost(r, c)
		if r == state.top_row:
			_canvas.draw_texture(ClimbGearArt.ring(), p - Vector2(9, 9), Color(UI.GOOD, pulse))
			if dx == 0 or state.hold_at(r, state.col).is_empty():
				UI.tag(_canvas, p + Vector2(-12, -12), "ledge", UI.GOOD)
			continue
		var color := _cost_color(cost)
		if hold.get("rest", false):
			color = UI.GOOD
		var technique := state.technique_at(r, c)
		if state.sequence_for(dx) == "bump" and Settings.climb_moves != Settings.ClimbMoves.SIMPLE:
			# Same hand again: a broken ring.
			_canvas.draw_texture(ClimbGearArt.ring(true), p - Vector2(9, 9), Color(color, pulse))
		else:
			_canvas.draw_texture(ClimbGearArt.ring(), p - Vector2(9, 9), Color(color, pulse))
		_chevron(p, dx, Color(color, pulse))
		# what the move costs, in energy
		var label := "-%d" % cost
		if hold.get("crux", false):
			label += " crux"
		elif hold.get("rest", false):
			label += " rest"
		elif hold.get("fixed", false):
			label += " fixed"
		elif technique in ["jug", "crimp", "jam", "sloper"]:
			label += " " + technique
		# the number in cream (the ring's colour says how hard; a green "-1"
		# read as a gain), unless it's a rest or crux, which keep their colour
		var ink: Color = color if hold.get("rest", false) or hold.get("crux", false) else UI.CREAM
		# Left ring's label goes left, the middle one above, the right one
		# right. Under a roof the three rings sit almost on top of each other,
		# so their labels stack in a list beside them instead.
		if _roof:
			UI.tag(_canvas, p + Vector2(10, -7 + (dx + 1) * 12), label, ink, 10)
		else:
			match dx:
				-1:
					UI.tag(_canvas, p + Vector2(-10, -1), label, ink, 10, HORIZONTAL_ALIGNMENT_RIGHT)
				0:
					UI.tag(_canvas, p + Vector2(0, -12), label, ink, 10, HORIZONTAL_ALIGNMENT_CENTER)
				_:
					UI.tag(_canvas, p + Vector2(10, -1), label, ink, 10)
		if state.stamina - cost <= 0 and not hold.get("crux", false):
			UI.tag(_canvas, p + Vector2(0, 19), "fall!", UI.WARN, 10, HORIZONTAL_ALIGNMENT_CENTER)


## A small arrow inside a hold's ring, pointing the way that move goes:
## up-left, up, or up-right.
func _chevron(at: Vector2, dx: int, color: Color) -> void:
	var dir := Vector2(dx, -1.0).normalized()
	var side := Vector2(-dir.y, dir.x)
	var tip := at.round() + dir * 3.5
	var back := at.round() - dir * 1.5
	var arrow := PackedVector2Array([tip, back + side * 3.0, back - side * 3.0])
	_canvas.draw_colored_polygon(arrow, Color(UI.SHADOW, color.a))
	_canvas.draw_colored_polygon(PackedVector2Array([tip - dir * 0.8, back + side * 2.0, back - side * 2.0]), color)


func _cost_color(cost: int) -> Color:
	var base := 2 + roundi(int(state.spec.diff) * ClimbState.COST_PER_GRADE)
	return UI.GOOD if cost <= base else (UI.GOLD if cost <= base + 2 else UI.WARN)


## How far the wind pushes the climber sideways now, in menu pixels.
func _wind_sway() -> float:
	if not state.is_windy() or _phase == Phase.NIGHT:
		return 0.0
	return sin(_time * 1.7) * 1.2 + sin(_time * 4.3 + 0.7) * 0.5


## Weather and the dark: rain, wind, drips off wet rock, lightning.
func _weather(delta: float) -> void:
	if _phase not in [Phase.CLIMB, Phase.CRUX]:
		return
	var wind := -90.0 if state.is_windy() else -50.0
	if state.is_stormy():
		# So many drops a second, not a frame (it was 5 a frame): ClimbFx
		# keeps 400 bits, which a fast screen filled with drops that vanished
		# halfway down, taking the chalk and dust with them.
		_rain_due += minf(delta, 0.1) * RAIN_PER_SECOND
		while _rain_due >= 1.0:
			_rain_due -= 1.0
			_fx.spawn(Vector2(randf_range(0, SCREEN.x + 90), -4), Vector2(wind, 240), 1.2, Color(0.839, 0.945, 0.933, 0.85), 1, 0.0, true)
		# The storm's own lightning: in the high country only once it has
		# built, and a long way off on a rainy day in the Valley.
		_next_lightning -= delta
		if _next_lightning <= 0.0 and (state.is_alpine_storm() or randf() < 0.3):
			_lightning = 1.0 if state.is_alpine_storm() else 0.4
			_next_lightning = randf_range(5.0, 11.0)
		elif _next_lightning <= 0.0:
			_next_lightning = randf_range(5.0, 11.0)
	elif state.is_wet() and randf() < delta * 6.0:
		# Water still running off the rock: a drop falls from a ledge or a crack.
		var x := randf_range(L.GRID_X - 60.0, L.GRID_X + L.WALL_W - 140.0)
		_fx.spawn(Vector2(x, randf_range(10.0, 160.0)), Vector2(0, 30), 1.0, Color(0.78, 0.86, 0.98, 0.8), 0, 160.0)
	if state.is_windy() and randf() < delta * 10.0:
		# Grit and a pine needle or two blown across the face.
		_fx.spawn(Vector2(SCREEN.x + 4, randf_range(20.0, SCREEN.y - 40.0)), Vector2(randf_range(-260.0, -180.0), randf_range(-12.0, 12.0)),
			2.4, Color(0.961, 0.933, 0.878, 0.45), 0, 0.0)
	var ex := exposure()
	if ex > 0.2 and not state.is_stormy() and randf() < delta * 7.0 * ex:
		# High up, the air moving up the face carries specks past you: dust,
		# a seed, a bit of lichen, rising and drifting off the edge.
		_fx.spawn(Vector2(randf_range(L.GRID_X - 40.0, SCREEN.x), SCREEN.y + 4), Vector2(randf_range(-30.0, 20.0), randf_range(-70.0, -40.0)),
			4.0, Color(0.961, 0.933, 0.878, 0.25 + 0.3 * ex), 0, 0.0)
	if state.is_hot() and randf() < delta * 5.0:
		# Heat coming off the rock.
		_fx.spawn(Vector2(randf_range(L.GRID_X, L.GRID_X + 200.0), randf_range(120.0, 230.0)), Vector2(0, -14), 1.6, Color(1.0, 0.93, 0.75, 0.35), 0, -4.0)


func _draw_atmosphere() -> void:
	for wash: Color in _washes():
		_canvas.draw_rect(Rect2(Vector2.ZERO, SCREEN), wash)
	if _lightning > 0.0:
		_canvas.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(1, 1, 1, 0.5 * _lightning))


## The washes laid over the whole scene, in order: a storm's gloom or the
## midday glare, and the dark of night.
func _washes() -> Array[Color]:
	var out: Array[Color] = []
	if state.is_stormy():
		out.append(Color(0.082, 0.078, 0.11, 0.36 if state.is_alpine_storm() else 0.24))
	elif state.is_hot():
		# The midday glare off a sunny face.
		out.append(Color(1.0, 0.86, 0.55, 0.07))
	if not _pal.is_empty() and _pal.night:
		out.append(Color(0.082, 0.078, 0.11, 0.18))
	return out


func _draw_hud(height: float) -> void:
	var feet := int(round(height * route.total_height_ft()))
	# The cards stand alone: no plate, bars or toolbar peeking out behind them.
	if _phase == Phase.INTRO or _phase == Phase.RESULT or _summit_age > 0.6:
		return
	ClimbHud.route_plate(_canvas, state, feet)
	if _height_mark_age < 4.0:
		var a := clampf(_height_mark_age * 4.0, 0.0, 1.0) * clampf((4.0 - _height_mark_age) * 2.0, 0.0, 1.0)
		UI.outlined(_canvas, Vector2(72, 56), _height_mark, UI.GOLD, 10, -1.0, HORIZONTAL_ALIGNMENT_LEFT, a)
	ClimbHud.topo_bar(_canvas, state, height)
	ClimbHud.stamina(_canvas, state, _stamina_flash, 0.0)
	ClimbHud.pump(_canvas, state, _time)
	ClimbHud.boosts(_canvas, state)
	if _phase == Phase.CLIMB or _phase == Phase.PAUSE:
		var usable := _usable()
		var toolbar_end := ClimbHud.toolbar(_canvas, state, _time, usable)
		if not state.rack.is_empty() and not route.top_rope and not route.boulder:
			var on_crack: bool = state.hold_at(state.row, state.col).get("crack", false)
			ClimbGearArt.rack_strip(_canvas, state, Vector2(10, SCREEN.y - 44), state.crack_width(state.row, state.col) if on_crack else -1)
		ClimbHud.hints(_canvas, _hint(usable), toolbar_end + 6.0)
	elif _phase == Phase.CRUX and Stage.has(_crux.get("kind", "")):
		ClimbHud.hints(_canvas, Stage.hint(_canvas, _crux), 12.0)
	if _phase == Phase.CLIMB:
		if move_flow >= 3 and state.status == ClimbState.Status.CLIMBING:
			# The flow of clean moves, under the height (not by the climber,
			# where the reach's and the grab's words are).
			UI.outlined(_canvas, Vector2(12, 74), "flow x%d" % move_flow, UI.GOOD if move_flow >= FLOW_EASE else UI.CREAM, 10)
		ClimbHud.toast(_canvas, _toast_text, _toast_age)
		ClimbHud.pitch_banner(_canvas, state, _banner_age)
	if _crux_result_age >= 0.0 and _crux_result_age < 1.4:
		ClimbHud.crux_result(_canvas, _crux_result, _crux_result_age, _torso() + _shake_offset(), flow)
