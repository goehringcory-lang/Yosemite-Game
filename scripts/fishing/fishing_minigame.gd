class_name FishingMinigame
extends CanvasLayer
## Fly fishing, in two parts: the cast, then the fish.
##
## The cast is two stops on a timing meter, like a crux on the climbing
## screen: a marker sweeps a bar and you stop it in the green, once for the
## back cast and once for the forward cast. Each stop is perfect (the green's
## bright middle), good (the rest of the green) or a miss. A missed back cast
## hangs the fly in the willows behind you; a missed forward cast slaps the
## line down in a heap and spooks the pool. Otherwise the two stops decide
## whether anything rises: two perfect casts always bring a fish up, and set
## the hook hard, so the line starts well along; two good ones only
## sometimes do (BITE_CHANCE). The fly you have tied on (Fishing.FLIES)
## widens the green, brings fish up more often and sets the hook harder.
##
## Then, if a fish takes the fly, you play it in as in Stardew Valley: a tall
## bar of river beside you, the fish darting up and down it, and your rod's
## green band, which rises while you hold use and sinks when you let go. Keep
## the fish in the band and the line fills; let it slip and the line runs
## out. Fill it and the fish is yours; run it dry and it's gone. Cancel gives
## up at any point.
##
## The first time, a lesson card (Lessons "fishing") names each part as it
## comes, and while it's up the meter goes easy: slower (LESSON_PACE) with
## a wider green (LESSON_ROOM).
##
## The rules are in [method step] and [method press], so tests can play it
## without the keyboard. Fishing opens one and waits for finished, then reads
## [member outcome] to say what happened.

signal finished(caught: bool)
## A fish took the fly: the reel begins.
signal bitten

enum Phase { BACK_CAST, FORWARD_CAST, WAIT, REEL, DONE }

## The cast meter: the green's width (a share of the bar), the share of the
## green in the middle that's perfect, and how fast the marker sweeps (bar
## lengths a second) on the back cast and on the quicker forward cast.
const WINDOW := 0.26
const PERFECT_SHARE := 0.4
const BACK_SPEED := 1.05
const FORWARD_SPEED := 1.35
## Sweeps across the bar before the line drops, which counts as a miss.
const MAX_PASSES := 6
## Seconds the meter waits when it opens, and while the line unrolls behind
## you before the forward cast, so one press can't spend two stops.
const GRACE := 0.3
const UNROLL := 0.45
## Points for a stop.
const POINTS := {"perfect": 2, "good": 1, "miss": 0}
## The chance something rises, by the two casts' points added up (0 to 4).
## A missed stop never gets this far.
const BITE_CHANCE := [0.0, 0.0, 0.4, 0.7, 1.0]
## How much line is out when the hook sets, by the casts' points: a clean
## cast sets it hard and the reel starts well along.
const HOOK_SET := [0.3, 0.3, 0.3, 0.42, 0.55]
## Seconds before a fish takes the fly (a perfect pair of casts, sooner), and
## how long the fly drifts before you give up on a cast nothing rose to.
const BITE_WAIT := Vector2(1.2, 3.2)
const DRIFT := 2.4
## Through the ice: how often a fish comes to the hole, and how much longer
## the wait is.
const ICE_BITE := 0.8
const ICE_WAIT := 1.4
## The band's height, as a share of the bar.
const BAND := 0.3
## How fast holding lifts the band, and how fast it falls.
const LIFT := 2.6
const GRAVITY := 2.0
## The line fills this much a second with the fish in the band, and runs out
## this much a second without.
const GAIN := 0.32
const LOSS := 0.22
## While the lesson card is up: the marker's speed and the green's width.
const LESSON_PACE := 0.75
const LESSON_ROOM := 1.5
## Seconds with the fish in the band that teach the reel.
const LESSON_REEL := 2.0
## The line's last stretch: below this share the meter flashes a warning.
const LOW_LINE := 0.2
## How long the result ("LANDED!") stays on screen after it ends.
const RESULT_TIME := 0.9
## The reel's bar on screen, in UI pixels, and the cast meter's card.
const BAR := Rect2(372, 66, 22, 136)
const CARD := Rect2(130, 52, 220, 78)
const FRAME := Color("47301f")
const WOOD := Color("8a6a44")
const WATER_TOP := Color("4f8fa8")
const WATER_DEEP := Color("1f4a63")
const BAND_COLOR := Color(0.55, 0.85, 0.4, 0.75)
const LINE_COLOR := Color("f5d36a")
const FISH_COLOR := Color("d8c9a8")
const FLY_COLOR := Color("c8502e")
const TEXT := Color("f5eee0")

var phase := Phase.BACK_CAST
## The fish that will rise to a good cast (a Fishing.FISH entry), and the fly
## tied on (a Fishing.FLIES entry, or {} for the rod's plain fly).
var fish: Dictionary = {}
var fly: Dictionary = {}
## How the two stops went: "perfect", "good" or "miss" ("" until made).
var back_cast := ""
var forward_cast := ""
## Whether a fish rises to this cast (decided on the forward cast).
var rises := false
## True for a line down an ice hole (start_ice).
var ice := false
## How it ended: "caught", "lost" (it threw the hook), "snagged" (a missed
## back cast), "spooked" (a missed forward cast), "no_rise" or "gave_up".
var outcome := ""
## The cast meter: where the marker is (0 to 1), which way it's going, the
## middle of the green, and how many times it has crossed the bar.
var meter_pos := 0.0
var meter_dir := 1.0
var meter_center := 0.5
var meter_passes := 0
## Positions from 0 (bottom) to 1 (top): the band's bottom edge, the fish.
var band := 0.0
var band_speed := 0.0
var fish_at := 0.5
var line := 0.3

var _grace := 0.0
var _wait := 2.0
var _target := 0.5
var _retarget := 0.0
## The word that pops up over the meter after a stop ("PERFECT!"), and its age.
var _flash := ""
var _flash_age := 9.0
## Seconds since the fish took the fly (the bar jolts for a moment), and how
## long the line has been running dangerously low.
var _strike_age := 9.0
var _slip_age := 0.0
## Whether the fish was in the band last step (a tick sounds when it slips out).
var _was_inside := false
var _rng := RandomNumberGenerator.new()
var _canvas: Control
var _river: Texture2D
var _hole: Texture2D
var _trout: Texture2D
var _angler: Texture2D
var _label: Label
var _in_band := 0.0


func _ready() -> void:
	layer = 18
	# Start pauses the cast under the Paused card (LookAway)
	add_to_group(LookAway.GAME_SCREEN)
	UiScale.layer(self)
	_canvas = Control.new()
	UiScale.fit(_canvas)
	UiText.keep_plain(_canvas)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_canvas)
	_river = MiniArt.texture(_paint_river(false))
	_hole = MiniArt.texture(_paint_river(true))
	_trout = MiniArt.texture(_paint_trout())
	_angler = PlayerLook.sheet()
	_label = ButtonHints.new()
	_label.position = Vector2(BAR.position.x - 70, BAR.end.y + 8)
	_label.custom_minimum_size = Vector2(162, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_color", UiInk.TEXT)
	# dark words on paper take no drop shadow or outline
	_label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	_label.add_theme_constant_override("outline_size", 0)
	var card := StyleBoxFlat.new()
	card.bg_color = UiInk.PAPER
	card.border_color = UiInk.OAK
	card.set_border_width_all(1)
	card.set_corner_radius_all(2)
	card.set_content_margin_all(3)
	_label.add_theme_stylebox_override("normal", card)
	_canvas.add_child(_label)
	_show_label()


## Casts for [param caught_fish] with [param tied_fly] on. [param seed] fixes
## the meter, the rise and the fish's moves.
func start(caught_fish: Dictionary, seed := -1, tied_fly := {}) -> void:
	fish = caught_fish
	fly = tied_fly
	if seed >= 0:
		_rng.seed = seed
	else:
		_rng.randomize()
	back_cast = ""
	forward_cast = ""
	rises = false
	ice = false
	outcome = ""
	band = 0.0
	band_speed = 0.0
	fish_at = 0.3
	_target = 0.5
	_begin_cast(Phase.BACK_CAST)
	Sound.play("slack_twang", -8.0, 0.1)


## Drops a line down a chopped ice hole for [param caught_fish]: no cast to
## time, just the wait (a little longer than on open water) and then the
## reel. Brook trout under the ice are slow and don't always rise.
func start_ice(caught_fish: Dictionary, tied_fly := {}) -> void:
	start(caught_fish, -1, tied_fly)
	ice = true
	back_cast = ""
	forward_cast = ""
	rises = _rng.randf() < ICE_BITE
	phase = Phase.WAIT
	_wait = _rng.randf_range(BITE_WAIT.x, BITE_WAIT.y) * ICE_WAIT if rises else DRIFT * ICE_WAIT
	_show_label()


## The green's width with the fly tied on, wider under the Timing assist
## (Settings).
func window() -> float:
	var lesson := LESSON_ROOM if Lessons.teaching("fishing") else 1.0
	return minf(0.9, (WINDOW + float(fly.get("window", 0.0))) * Settings.room() * lesson)


## Points for the two casts so far (0 to 4).
func cast_points() -> int:
	return int(POINTS.get(back_cast, 0)) + int(POINTS.get(forward_cast, 0))


## The chance something rises to a cast worth [param points], with the fly.
func bite_chance(points: int) -> float:
	var chance: float = BITE_CHANCE[clampi(points, 0, 4)]
	if chance <= 0.0:
		return 0.0
	return minf(1.0, chance + float(fly.get("bite", 0.0)))


## What a stop at [param pos] is: "perfect", "good" or "miss".
func judge(pos: float) -> String:
	var off := absf(pos - meter_center)
	var half := window() / 2.0
	if off <= half * PERFECT_SHARE:
		return "perfect"
	return "good" if off <= half else "miss"


## Stops the cast meter where the marker is now. Does nothing outside the
## cast, or while the meter is still opening.
func press() -> void:
	if (phase != Phase.BACK_CAST and phase != Phase.FORWARD_CAST) or _grace > 0.0:
		return
	_stop(judge(meter_pos))


## Moves everything on by [param delta] seconds, with the use button held
## or not. Returns the phase it ends in.
func step(delta: float, holding: bool) -> Phase:
	_flash_age += delta
	_strike_age += delta
	match phase:
		Phase.BACK_CAST, Phase.FORWARD_CAST:
			if _grace > 0.0:
				_grace -= delta
			else:
				_sweep(delta)
		Phase.WAIT:
			_wait -= delta
			if _wait <= 0.0:
				if rises:
					phase = Phase.REEL
					line = minf(0.9, HOOK_SET[cast_points()] + float(fly.get("hook", 0.0)))
					Sound.play("climb_clip", 0.0, 0.1)
					Rumble.play("bite")
					# the take: a "!" over the bar and a jolt, so it can't be missed
					_flash = "FISH ON!"
					_flash_age = 0.0
					_strike_age = 0.0
					bitten.emit()
				else:
					_end("no_rise", false)
				_show_label()
		Phase.REEL:
			_move_band(delta, holding)
			_move_fish(delta)
			var inside := fish_at >= band and fish_at <= band + BAND
			line = clampf(line + (GAIN if inside else -LOSS) * delta, 0.0, 1.0)
			if _was_inside and not inside:
				# the fish slips out of the band: a little tick of slack
				Sound.play("climb_move", -12.0, 0.1, 0.8)
			elif inside and not _was_inside and _slip_age > 0.0:
				Sound.play("climb_clip", -10.0, 0.05, 1.2)
			_was_inside = inside
			# the line running low: a warning pulse before it's gone
			_slip_age = _slip_age + delta if line < LOW_LINE else 0.0
			if line < LOW_LINE and fmod(_slip_age, 0.45) < delta:
				Sound.play("ui_back", -14.0, 0.05, 1.4)
				Rumble.play("bite", 0.25)
			if inside:
				_in_band += delta
				if _in_band >= LESSON_REEL:
					Lessons.did("fishing", "reel")
			if line >= 1.0 or line <= 0.0:
				_end("caught" if line >= 1.0 else "lost", line >= 1.0)
	if _canvas:
		_canvas.queue_redraw()
	return phase


func _begin_cast(which: Phase) -> void:
	phase = which
	_grace = GRACE if which == Phase.BACK_CAST else UNROLL
	meter_pos = 0.0
	meter_dir = 1.0
	meter_passes = 0
	# the green sits somewhere new each time, never hard against an end
	var half := window() / 2.0
	meter_center = _rng.randf_range(0.2 + half, 0.8 - half) if half < 0.3 else 0.5
	_show_label()


func _sweep(delta: float) -> void:
	var speed := BACK_SPEED if phase == Phase.BACK_CAST else FORWARD_SPEED
	if Lessons.teaching("fishing"):
		speed *= LESSON_PACE
	meter_pos += meter_dir * speed * Settings.pace() * delta
	if meter_pos >= 1.0 or meter_pos <= 0.0:
		meter_pos = clampf(meter_pos, 0.0, 1.0)
		meter_dir = -meter_dir
		meter_passes += 1
		# you can't hold a loop of line in the air all day
		if meter_passes >= MAX_PASSES:
			_stop("miss")


func _stop(result: String) -> void:
	_flash = {"perfect": "PERFECT!", "good": "Good", "miss": "Missed!"}[result]
	_flash_age = 0.0
	Sound.play("item_get" if result == "perfect" else ("climb_move" if result == "good" else "ui_back"), -4.0, 0.08)
	if result != "miss":
		Lessons.did("fishing", "back" if phase == Phase.BACK_CAST else "forward")
	if phase == Phase.BACK_CAST:
		back_cast = result
		if result == "miss":
			_end("snagged", false)
		else:
			_begin_cast(Phase.FORWARD_CAST)
		return
	forward_cast = result
	if result == "miss":
		_end("spooked", false)
		return
	var points := cast_points()
	rises = _rng.randf() < bite_chance(points)
	phase = Phase.WAIT
	if rises:
		# a fish already looking up takes a clean cast quickly
		_wait = _rng.randf_range(BITE_WAIT.x, BITE_WAIT.y) * (0.5 if points >= 4 else 1.0)
	else:
		_wait = DRIFT
	Sound.play("slack_twang", -8.0, 0.1)
	_show_label()


func _end(how: String, caught: bool) -> void:
	if caught:
		Lessons.did("fishing", "reel")
	outcome = how
	phase = Phase.DONE
	if how != "gave_up":
		_flash = "LANDED!" if caught else {"lost": "It got away...", "snagged": "Snagged!", "spooked": "Spooked!", "no_rise": "Nothing biting"}.get(how, "")
		_flash_age = 0.0
	_show_label()
	finished.emit(caught)


func _move_band(delta: float, holding: bool) -> void:
	band_speed += (LIFT if holding else -GRAVITY) * delta
	band_speed = clampf(band_speed, -1.2, 1.2)
	band += band_speed * delta
	if band <= 0.0 or band >= 1.0 - BAND:
		band = clampf(band, 0.0, 1.0 - BAND)
		band_speed *= -0.3


## The fish heads for a new depth every so often; a fighter picks farther
## ones, more often, and gets there faster. Feeling the rod, it pulls away
## from the band, so letting the band rest on the bottom won't land it.
func _move_fish(delta: float) -> void:
	var fight: float = fish.get("fight", 0.5)
	_retarget -= delta
	if _retarget <= 0.0:
		_retarget = _rng.randf_range(0.5, 1.6) * (1.3 - fight)
		var reach := 0.15 + 0.6 * fight
		var step := _rng.randf_range(-reach, reach)
		if fish_at >= band and fish_at <= band + BAND:
			step = absf(step) * (1.0 if fish_at >= band + BAND / 2.0 else -1.0)
			if band <= 0.01:
				step = absf(step) + 0.2
		_target = clampf(fish_at + step, 0.05, 0.95)
	# the Timing assist (Settings) tires the fish: it swims slower
	fish_at = move_toward(fish_at, _target, (0.25 + 0.9 * fight) * Settings.pace() * delta)


func _process(delta: float) -> void:
	if phase != Phase.DONE:
		step(delta, Input.is_action_pressed("interact") or Input.is_action_pressed("use_tool"))
	else:
		# the result word hangs on for a moment
		_flash_age += delta
		_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if phase == Phase.DONE:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		give_up()
	elif event.is_action("interact") or event.is_action("use_tool"):
		# a stop on the meter, or held for the reel; not passed on to the world
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("interact") or event.is_action_pressed("use_tool"):
			press()


func give_up() -> void:
	if phase == Phase.DONE:
		return
	_end("gave_up", false)


func _show_label() -> void:
	if _label == null:
		return
	_label.visible = phase == Phase.WAIT or phase == Phase.REEL
	if phase == Phase.WAIT:
		_label.text = "The line hangs in the dark..." if ice else "The fly drifts..."
	elif phase == Phase.REEL:
		_label.text = "!  Hold [%s] to reel" % _use_button()


func _use_button() -> String:
	var hud := get_tree().get_first_node_in_group("hud") if is_inside_tree() else null
	return hud.interact_button() if hud and hud.has_method("interact_button") else "E"


func _draw() -> void:
	if phase == Phase.BACK_CAST or phase == Phase.FORWARD_CAST:
		_draw_meter()
	elif phase == Phase.WAIT or phase == Phase.REEL:
		_draw_bar()
	_draw_flash()


## The cast card: which cast it is, you with the line laid out behind or
## ahead, and the meter with its green and bright perfect middle.
func _draw_meter() -> void:
	var ci := _canvas
	MiniArt.panel(ci, CARD)
	var back := phase == Phase.BACK_CAST
	var title := "BACK CAST" if back else "FORWARD CAST"
	ClimbUI.ink(ci, Vector2(CARD.position.x + CARD.size.x / 2, CARD.position.y + 16), title, UiInk.HEADING, 10, -1.0, HORIZONTAL_ALIGNMENT_CENTER)
	if not back:
		ClimbUI.ink(ci, Vector2(CARD.end.x - 10, CARD.position.y + 16), "back: " + back_cast, UiInk.DIM, 8, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_caster(Vector2(CARD.position.x + 22, CARD.position.y + 48), back)
	var bar := Rect2(CARD.position.x + 44, CARD.position.y + 30, CARD.size.x - 58, 12)
	MiniArt.timing(ci, bar, meter_center, window(), PERFECT_SHARE, meter_pos)
	var hint := "[%s] Stop in the green" % _use_button()
	if fly.has("name"):
		hint += "  ·  %s" % fly.name
	ClimbUI.keys(ci, Vector2(bar.position.x + bar.size.x / 2, CARD.end.y - 14), hint, UiInk.DIM, 9, HORIZONTAL_ALIGNMENT_CENTER)


## You, side on with the rod up: the line loops out behind on the back cast
## and ahead on the forward cast, unrolling as the marker sweeps.
func _draw_caster(feet: Vector2, back: bool) -> void:
	var ci := _canvas
	ci.draw_rect(Rect2(feet.x - 7, feet.y - 1, 14, 2), Color(0.08, 0.06, 0.09, 0.2))
	# your own sheet, facing the water (the right), one game pixel to a texel
	ci.draw_texture_rect_region(_angler, Rect2(feet - Vector2(8, 23.5), Vector2(16, 24)),
		Rect2(8 * 32, 3 * 48, 32, 48))
	var hand := feet + Vector2(6, -9)
	var tip := hand + (Vector2(-9, -16) if back else Vector2(10, -13))
	ci.draw_line(hand, tip, Color("2a1b14"), 1.5)
	ci.draw_line(hand, tip, Color("c9883a"), 0.5)
	var reach := 6.0 + 10.0 * (meter_pos if meter_dir > 0.0 else 1.0 - meter_pos)
	var end := tip + Vector2(-reach if back else reach, 3.0)
	var mid := tip.lerp(end, 0.5) + Vector2(0, -3)
	ci.draw_polyline(PackedVector2Array([tip, tip.lerp(mid, 0.6), mid, mid.lerp(end, 0.5), end]), Color("a8741a"), 0.5)
	ci.draw_rect(MiniArt.snap(Rect2(end - Vector2(1, 1), Vector2(2, 2))), FLY_COLOR)


## The river (or the dark under the ice) in the reel's bar, 44 x 272.
func _paint_river(frozen: bool) -> Image:
	var w := int(BAR.size.x * 2)
	var h := int(BAR.size.y * 2)
	var P := preload("res://scripts/climb/art/climb_paint.gd")
	var im := P.make(w, h)
	var top := WATER_TOP if not frozen else Color("5a8a9a")
	var deep := WATER_DEEP if not frozen else Color("132c40")
	for y in h:
		for x in w:
			var q: float = y / float(h) * 9.0 + (P.BAYER[y % 4][x % 4] / 16.0 - 0.5) * 0.9
			im.set_pixel(x, y, top.lerp(deep, clampf(floorf(q) / 8.0, 0.0, 1.0)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	# glints near the top, fading with depth
	for i in 90:
		var y := int(pow(rng.randf(), 1.8) * (h - 4))
		var x := rng.randi_range(0, w - 8)
		var col := im.get_pixel(x, y).lightened(0.3 - 0.2 * y / h)
		var run := rng.randi_range(3, 9)
		P.rect(im, x, y, run, 1, col)
		P.rect(im, x + 2, y + 1, run - 2, 1, col.darkened(0.12))
	# gravel and weed on the bed
	for i in 34:
		var x := rng.randi_range(2, w - 4)
		var y := h - rng.randi_range(2, 14)
		P.ellipse(im, x, y, rng.randf_range(2.0, 5.0), 2.4, Color("4a5a58").lerp(deep, 0.3))
		P.rect(im, x - 1, y - 2, 3, 1, Color("8a9a8a").lerp(deep, 0.35))
	for i in 7:
		var x := rng.randi_range(2, w - 4)
		for k in rng.randi_range(10, 34):
			P.px(im, x + int(sin(k * 0.3 + i) * 2.0), h - 4 - k, Color("2c5a3a").lerp(deep, 0.25))
	return im


## A trout, side on, nosing left: 24 x 14.
func _paint_trout() -> Image:
	var P := preload("res://scripts/climb/art/climb_paint.gd")
	var im := P.make(24, 14)
	P.ellipse(im, 9, 7, 8.5, 4.5, FISH_COLOR)
	for k in 6:
		P.rect(im, 15 + k, 7 - 1 - k * 2 / 3, 1, 3 + k * 4 / 3, FISH_COLOR.darkened(0.15))
	P.ellipse(im, 10, 5, 6.5, 2.0, Color("6a7a4a"))
	P.rect(im, 4, 7, 13, 1, Color("d8788a"))
	P.ellipse(im, 9, 9.5, 6.0, 1.6, Color("f5eee0"))
	for at: Vector2i in [Vector2i(7, 4), Vector2i(11, 5), Vector2i(14, 4), Vector2i(9, 6)]:
		P.px(im, at.x, at.y, Color("2a1b14"))
	P.rect(im, 3, 5, 2, 2, Color("15141c"))
	P.px(im, 3, 5, Color.WHITE)
	P.rect(im, 9, 11, 4, 2, FISH_COLOR.darkened(0.2))
	P.outline(im, Color("15141c"))
	return im


## "PERFECT!", "Good" or "Missed!" rising over the card after a stop.
func _draw_flash() -> void:
	if _flash_age > (RESULT_TIME if phase == Phase.DONE else 1.1) or _flash == "":
		return
	var col: Color = {"PERFECT!": ClimbUI.GOLD, "Good": ClimbUI.CREAM, "FISH ON!": ClimbUI.GOLD, "LANDED!": ClimbUI.GOLD}.get(_flash, ClimbUI.WARN)
	var at := Vector2(CARD.position.x + CARD.size.x / 2, CARD.end.y + 18 - _flash_age * 12.0)
	if _flash in ["FISH ON!", "LANDED!", "It got away..."]:
		# over the river bar, where the fight is
		at = Vector2(BAR.position.x + BAR.size.x / 2 - 40, BAR.position.y - 8 - _flash_age * 10.0)
	ClimbUI.outlined(_canvas, at, _flash, col, 14, -1.0, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_bar() -> void:
	var ci := _canvas
	var jolt := Vector2.ZERO
	if _strike_age < 0.35 and phase == Phase.REEL:
		# the take: the whole bar shudders
		jolt = Vector2(sin(_strike_age * 90.0), cos(_strike_age * 70.0)) * 2.0 * (1.0 - _strike_age / 0.35)
	ci.draw_set_transform(jolt)
	MiniArt.panel(ci, BAR.grow(4))
	MiniArt.box(ci, BAR, WATER_DEEP)
	ci.draw_texture(_hole if ice else _river, BAR.position)
	if phase == Phase.WAIT:
		# the fly on the surface, bobbing, and the rings it makes
		var bob := roundf(sin(Time.get_ticks_msec() / 220.0) * 3.0) / 2.0
		var at := Vector2(BAR.position.x + BAR.size.x / 2, BAR.position.y + 6 + bob)
		ci.draw_rect(Rect2(at + Vector2(-5, 2), Vector2(10, 0.5)), Color(1, 1, 1, 0.45))
		MiniArt.box(ci, Rect2(at + Vector2(-2, -1), Vector2(4, 2.5)), FLY_COLOR, Color("15141c"))
		ci.draw_line(at + Vector2(0, -1), at + Vector2(-2, -4), Color("f5eee0"), 0.5)
		ci.draw_line(at + Vector2(1, -1), at + Vector2(2, -4), Color("f5eee0"), 0.5)
		ci.draw_set_transform(Vector2.ZERO)
		return
	var band_rect := MiniArt.snap(Rect2(BAR.position.x + 1, _y(band + BAND), BAR.size.x - 2, BAR.size.y * BAND))
	var held := fish_at >= band and fish_at <= band + BAND
	# the band glows while the fish is in it
	ci.draw_rect(band_rect, BAND_COLOR.lightened(0.25) if held else BAND_COLOR)
	ci.draw_rect(Rect2(band_rect.position, Vector2(band_rect.size.x, 1)), Color(1, 1, 1, 0.6))
	ci.draw_rect(band_rect, Color("15141c"), false, 0.5)
	ClimbUI.zone_ends(ci, band_rect, true)
	var fish_pos := MiniArt.snap(Rect2(BAR.position.x + BAR.size.x / 2 - 6, _y(fish_at) - 3.5, 0, 0)).position
	ci.draw_texture(_trout, fish_pos)
	# how much line is left, beside the bar
	var meter := Rect2(BAR.end.x + 7, BAR.position.y, 6, BAR.size.y)
	MiniArt.trough(ci, meter)
	var pulse := line < LOW_LINE and fmod(_slip_age, 0.45) < 0.22
	var fill := MiniArt.snap(Rect2(meter.position.x + 0.5, meter.end.y - meter.size.y * line, meter.size.x - 1, meter.size.y * line))
	ci.draw_rect(fill, ClimbUI.WARN if pulse else Color("d8a63b"))
	ci.draw_rect(Rect2(fill.position, Vector2(1, fill.size.y)), LINE_COLOR)
	ci.draw_set_transform(Vector2.ZERO)


## Screen y for a position up the bar.
func _y(at: float) -> float:
	return BAR.end.y - BAR.size.y * at
