class_name ClimbMusic
extends Node
## The music on the wall: the Guardian's theme in four layers
## (tools/audio/build_music.gd's music_climb_* pieces, loops of the same
## length that always run in step), each with a volume of its own that
## follows the climb:
##
##   base    a held chord and a few harp notes, from the first move
##   height  a guitar and a bass, coming in as the ground falls away
##   tune    the theme itself, at a belay, near the top and after a send
##   fear    a heartbeat over a low drone, when you're run out and shaking;
##           the guitar and the tune draw back to leave you alone with it
##
## Sound owns it and calls [method step] each frame with the climbing
## screen's climb_mood() ({} when nobody's climbing, and it fades away).
## After PLAY_FOR it rests for a while, so an hour on the wall isn't one loop.

const LAYERS := ["base", "height", "tune", "fear"]
## Seconds the music waits as the climb opens, then takes to come in and go.
const WAIT := 2.0
const FADE_IN := 4.0
const FADE_OUT := 2.0
## Seconds each layer takes to go from silent to full.
const EASE := {"base": 4.0, "height": 6.0, "tune": 4.0, "fear": 2.0}
## Seconds it plays (two times round) and then rests. Fear, a belay and the
## top cut a rest short.
const PLAY_FOR := 128.0
const REST_FOR := 40.0
## Exposure (0 at the foot, 1 high on the wall) where the guitar starts and
## is fully in, and the same for fear.
const HEIGHT_FROM := 0.06
const HEIGHT_FULL := 0.55
const FEAR_FROM := 0.35
const FEAR_FULL := 0.85
## How far fear pulls the guitar and the tune down.
const FEAR_HUSH := 0.75
const SILENT_DB := -60.0

var player := AudioStreamPlayer.new()
## Layer -> its level now, 0..1.
var levels := {"base": 0.0, "height": 0.0, "tune": 0.0, "fear": 0.0}
## The whole mix's level now, 0..1, before the duck.
var level := 0.0

var _mix: AudioStreamSynchronized
var _wait := WAIT
var _age := 0.0
var _rest := 0.0


func _init(bus := &"Music") -> void:
	player.bus = bus
	add_child(player)


## What each layer should be at for [param mood]: {exposure, fear, finale}
## (each 0..1). Pure.
static func targets(mood: Dictionary) -> Dictionary:
	if mood.is_empty():
		return {"base": 0.0, "height": 0.0, "tune": 0.0, "fear": 0.0}
	var fear := smoothstep(FEAR_FROM, FEAR_FULL, float(mood.get("fear", 0.0)))
	var calm := 1.0 - FEAR_HUSH * fear
	return {
		"base": 1.0,
		"height": smoothstep(HEIGHT_FROM, HEIGHT_FULL, float(mood.get("exposure", 0.0))) * calm,
		"tune": clampf(float(mood.get("finale", 0.0)), 0.0, 1.0) * calm,
		"fear": fear,
	}


## True while the music is out for a breather.
func resting() -> bool:
	return _rest > 0.0


## One frame. [param stream_of] gives the looping stream for a sound id;
## [param duck] is the music's duck under a sting (1 = none).
func step(delta: float, mood: Dictionary, duck: float, stream_of: Callable) -> void:
	if mood.is_empty():
		_wait = WAIT
		_rest = 0.0
		_age = 0.0
		level = move_toward(level, 0.0, delta / FADE_OUT)
		if level <= 0.0:
			if player.playing:
				player.stop()
			return
	elif not player.playing:
		_wait -= delta
		if _wait > 0.0 or not _start(stream_of):
			return
	else:
		_breathe(delta, mood)
		level = move_toward(level, 0.0 if resting() else 1.0, delta / FADE_IN)
	if not mood.is_empty():
		var want := targets(mood)
		for layer: String in LAYERS:
			levels[layer] = move_toward(float(levels[layer]), float(want[layer]), delta / float(EASE[layer]))
	for i in LAYERS.size():
		_mix.set_sync_stream_volume(i, maxf(linear_to_db(float(levels[LAYERS[i]])), SILENT_DB))
	player.volume_linear = level * duck


## Plays a while, rests a while; what matters most on a climb wakes it.
func _breathe(delta: float, mood: Dictionary) -> void:
	if resting():
		_rest -= delta
		if float(mood.get("finale", 0.0)) > 0.5 or float(mood.get("fear", 0.0)) > FEAR_FROM + 0.1:
			_rest = 0.0
		if _rest <= 0.0:
			_age = 0.0
		return
	_age += delta
	if _age > PLAY_FOR and float(mood.get("finale", 0.0)) <= 0.5 and float(mood.get("fear", 0.0)) <= FEAR_FROM:
		_rest = REST_FOR


func _start(stream_of: Callable) -> bool:
	if _mix == null:
		_mix = AudioStreamSynchronized.new()
		_mix.stream_count = LAYERS.size()
		for i in LAYERS.size():
			var stream: AudioStream = stream_of.call("music_climb_" + LAYERS[i])
			if stream == null:
				_mix = null
				_wait = 60.0
				return false
			_mix.set_sync_stream(i, stream)
			_mix.set_sync_stream_volume(i, SILENT_DB)
	for layer: String in LAYERS:
		levels[layer] = 0.0
	level = 0.0
	_age = 0.0
	player.stream = _mix
	player.volume_linear = 0.0
	player.play()
	return true


## Lets go of the streams (Sound, as the game quits).
func release() -> void:
	player.stop()
	player.stream = null
	_mix = null
