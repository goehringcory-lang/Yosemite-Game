class_name BikeVoice
extends Node
## What riding sounds like: the tires humming on the road (or rumbling over
## bridge planks), the chain as you pedal, the freewheel ticking as you coast,
## the wind in your ears, the brakes taking hold, and the bell. The loops
## follow the speed; the sounds are made by tools/audio/build_bike_sounds.gd.

## Each loop: its sound, the bus it plays on and how loud it gets (dB).
const LOOPS := {
	"tires": ["bike_tires", &"Effects", -9.0],
	"planks": ["bike_planks", &"Effects", -8.0],
	"chain": ["bike_chain", &"Effects", -17.0],
	"freewheel": ["bike_freewheel", &"Effects", -13.0],
	"wind": ["bike_wind", &"Outdoors", -8.0],
}
## Below this a loop is stopped rather than played at nothing.
const QUIET := 0.02
## Seconds for a loop to come most of the way to a new level.
const FADE := 0.12
## The brakes are heard taking hold from this speed up.
const BRAKES_AT := 120.0

var _players: Dictionary = {}
var _levels: Dictionary = {}
var _rang := -10.0
var _braking := false


func _ready() -> void:
	for id: String in LOOPS:
		var spec: Array = LOOPS[id]
		var player := AudioStreamPlayer.new()
		player.name = id.capitalize()
		player.stream = Sound.loop_stream(spec[0])
		player.bus = spec[1]
		player.volume_db = -80.0
		add_child(player)
		_players[id] = player
		_levels[id] = 0.0


## How loud each loop is now (0 to 1), riding [param ride] over boards or not.
static func levels(ride: BikeRide, boards: bool) -> Dictionary:
	var fast := clampf(ride.speed / BikeRide.PUSH, 0.0, 1.0)
	var rolling := sqrt(fast)
	return {
		"tires": 0.0 if boards else rolling,
		"planks": rolling if boards else 0.0,
		"chain": clampf(fast * 1.4, 0.3, 1.0) if ride.pedaling and ride.speed > 10.0 else 0.0,
		"freewheel": rolling if not ride.pedaling and ride.speed > 14.0 else 0.0,
		"wind": pow(fast, 2.2),
	}


func follow(ride: BikeRide, delta: float) -> void:
	var boards := BikeGround.on_boards(ride._world, ride.player.global_position)
	var want := BikeVoice.levels(ride, boards)
	var fast := clampf(ride.speed / BikeRide.PUSH, 0.0, 1.2)
	var pitch := {"tires": 0.75 + 0.45 * fast, "planks": 0.55 + 0.7 * fast, "chain": 0.8 + 0.4 * fast,
		"freewheel": 0.3 + 1.2 * fast, "wind": 0.8 + 0.35 * fast}
	for id: String in LOOPS:
		var player: AudioStreamPlayer = _players[id]
		_levels[id] = lerpf(_levels[id], want[id], 1.0 - exp(-delta / FADE))
		var level: float = _levels[id]
		if level < QUIET:
			if player.playing and want[id] < QUIET:
				player.stop()
			continue
		if not player.playing and player.stream:
			player.play(randf() * player.stream.get_length())
		player.pitch_scale = pitch[id]
		player.volume_db = linear_to_db(level) + float(LOOPS[id][2])
	if ride.braking and not _braking and ride.speed > BRAKES_AT:
		Sound.play("bike_brake", -7.0, 0.06)
	_braking = ride.braking


## The bell, no quicker than a thumb can ring it.
func ring() -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _rang < 0.35:
		return false
	_rang = now
	Sound.play("bike_bell", -3.0, 0.02)
	return true
