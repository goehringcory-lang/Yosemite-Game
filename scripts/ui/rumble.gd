class_name Rumble
extends RefCounted
## Controller rumble for the moments you'd feel: a fall, a crux stuck, a fish
## on the line, a gust on the slackline, a quest done. It only plays on the
## gamepad you're holding (the last device you pressed something on), and the
## Vibration setting turns it off.
##
##   Rumble.play("fall")
##   Rumble.stop()            # the menu opened, or you looked away
##
## The HUD tells it which device is in use with [method note].

## cue -> [weak motor, strong motor, seconds]. The weak motor is the light
## buzz, the strong one the heavy thump. Kept short and soft: a nudge, not a
## jolt.
const CUES := {
	"fall": [0.5, 0.9, 0.35],
	"crux": [0.5, 0.2, 0.12],
	"miss": [0.0, 0.4, 0.1],
	"clip": [0.3, 0.0, 0.06],
	"top": [0.6, 0.5, 0.4],
	# picking holds on the wall: a tick for each hold or hip step you try, a
	# shiver for one you'd barely stay on, a click when the hips turn it solid,
	# a dull knock when it can't go, and the hand landing
	"aim": [0.14, 0.0, 0.03],
	"barely": [0.3, 0.12, 0.12],
	"solid": [0.2, 0.18, 0.05],
	"refuse": [0.0, 0.3, 0.07],
	"latch": [0.2, 0.3, 0.07],
	"bite": [0.7, 0.3, 0.15],
	# your own heart, spent or a long way out from the last piece
	"pulse": [0.0, 0.16, 0.06],
	"landed": [0.4, 0.5, 0.3],
	"gust": [0.35, 0.0, 0.25],
	"buck": [0.2, 0.35, 0.1],
	"quest": [0.4, 0.3, 0.25],
	# a find going into the pack, and a plant going into the press book
	"pick": [0.18, 0.0, 0.04],
	"press": [0.3, 0.15, 0.1],
	"heart": [0.3, 0.0, 0.15],
	"flare": [0.3, 0.6, 0.35],
	"thunder": [0.15, 0.35, 0.5],
	# the slackline: a shiver while you tip, a catch, a landing, a trick stuck
	"wobble": [0.3, 0.1, 0.1],
	"save": [0.35, 0.55, 0.2],
	"land": [0.4, 0.7, 0.25],
	"stuck": [0.25, 0.3, 0.1],
}

## The gamepad in use, or -1 while the keyboard or mouse is.
static var pad := -1
## The last cue that played, and how many have (for tests).
static var last := ""
static var count := 0
## When the cue playing now is over (msec).
static var _until := 0


## Call with every input event, so rumble goes to the pad in the player's
## hands and stays quiet while they're on the keyboard.
static func note(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		pad = event.device
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = -1


## True when [method play] would shake a controller.
static func active() -> bool:
	Settings.ensure_loaded()
	return Settings.vibration and pad >= 0


## Plays [param cue] (a key of CUES), [param scale] times as strong.
static func play(cue: String, scale := 1.0) -> void:
	if not active() or not CUES.has(cue):
		return
	var c: Array = CUES[cue]
	var now := Time.get_ticks_msec()
	if cue == "pulse" and now < _until:
		return # a heartbeat doesn't cut a fall or a landing short
	_until = now + int(float(c[2]) * 1000.0)
	last = cue
	count += 1
	Input.start_joy_vibration(pad, clampf(c[0] * scale, 0.0, 1.0), clampf(c[1] * scale, 0.0, 1.0), c[2])


static func stop() -> void:
	if pad >= 0:
		Input.stop_joy_vibration(pad)
