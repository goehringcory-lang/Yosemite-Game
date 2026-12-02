extends SceneTree
## Synthesizes the sounds of setting off and arriving on a trip into
## assets/audio/ as 16-bit mono WAVs, beside the ones tools/audio/build_sounds.gd
## makes: a car door and the engine starting, tyres rolling to a stop on
## gravel, the Valley shuttle's air doors and its chime. Nothing is recorded
## or downloaded; each sound has a fixed seed, so a rebuild gives the same
## files. On foot, the trip plays the footstep takes (see TripSounds).
##
##   godot --headless --path . -s res://tools/audio/build_trip_sounds.gd
##   godot --headless --path . --import

const OUT := "res://assets/audio/"
const RATE := 32000

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_save("trip_car_off", _car_off(401), -8.0)
	_save("trip_car_in", _car_in(402), -8.0)
	_save("trip_shuttle_off", _shuttle_off(403), -9.0)
	_save("trip_shuttle_in", _shuttle_in(404), -9.0)
	print("Trip sounds written to %s. Run godot --headless --path . --import next." % OUT)
	quit()


## Normalizes [param buf] to [param peak_db], eases its first 1.5 ms and its
## last 30 ms, and writes OUT/<name>.wav.
func _save(sound_name: String, buf: PackedFloat32Array, peak_db: float) -> void:
	var head := mini(int(0.0015 * RATE), buf.size())
	for i in head:
		buf[i] *= float(i) / head
	var tail := mini(int(0.03 * RATE), buf.size())
	for i in tail:
		buf[buf.size() - 1 - i] *= float(i) / tail
	var peak := 0.0
	for v in buf:
		peak = maxf(peak, absf(v))
	var gain := db_to_linear(peak_db) / maxf(peak, 0.000001)
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, clampi(int(roundf(buf[i] * gain * 32767.0)), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	var err := wav.save_to_wav(OUT + sound_name + ".wav")
	if err != OK:
		push_error("Could not write %s: %s" % [sound_name, error_string(err)])


# ------------------------------------------------------------------ building blocks

func _buf(seconds: float) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(int(seconds * RATE))
	return buf


func _one_pole(cutoff: float) -> float:
	return 1.0 - exp(-TAU * cutoff / RATE)


## Struck wood or metal: inharmonic partials [[Hz, level], ...] that ring and die.
func _ping(buf: PackedFloat32Array, at: float, partials: Array, decay: float, amp: float) -> void:
	var start := int(at * RATE)
	for i in int(decay * 6.0 * RATE):
		if start + i >= buf.size():
			break
		var t := float(i) / RATE
		var v := 0.0
		for k in partials.size():
			var p: Array = partials[k]
			v += sin(TAU * float(p[0]) * t) * float(p[1]) * exp(-t / (decay / (1.0 + k * 0.6)))
		buf[start + i] += v * amp


## A few milliseconds of noise through a low-pass.
func _click(buf: PackedFloat32Array, at: float, length: float, amp: float, lp: float) -> void:
	var start := int(at * RATE)
	var n := maxi(int(length * RATE), 2)
	var a := _one_pole(lp)
	var low := 0.0
	for i in n:
		if start + i >= buf.size():
			break
		low += a * (_rng.randf_range(-1.0, 1.0) - low)
		buf[start + i] += low * amp * exp(-float(i) / n * 5.0)


## A car's door shutting: a dull thump of the panel and the latch's click.
func _door_thunk(buf: PackedFloat32Array, at: float, amp: float) -> void:
	_ping(buf, at, [[_rng.randf_range(88.0, 100.0), 1.0], [_rng.randf_range(205.0, 225.0), 0.5], [410.0, 0.15]], 0.045, amp)
	_click(buf, at, 0.012, amp * 0.8, 1600.0)
	_click(buf, at + 0.004, 0.004, amp * 0.35, 5000.0)


## An engine running from [param at] for [param dur] seconds: firing pulses
## at [param f0] to [param f1] Hz (a low, rounded throb with a few harmonics)
## and a breath of low noise, under the level curve [param level] (0..1 at
## each end and the middle).
func _engine(buf: PackedFloat32Array, at: float, dur: float, f0: float, f1: float, amp: float, level: Vector3) -> void:
	var start := int(at * RATE)
	var n := int(dur * RATE)
	var phase := 0.0
	var a := _one_pole(260.0)
	var low := 0.0
	var low2 := 0.0
	for i in n:
		if start + i >= buf.size():
			break
		var t := float(i) / n
		var f := lerpf(f0, f1, 1.0 - pow(1.0 - t, 2.0)) * (1.0 + 0.015 * sin(TAU * 5.3 * t * dur))
		phase += TAU * f / RATE
		var env := lerpf(level.x, level.y, t * 2.0) if t < 0.5 else lerpf(level.y, level.z, t * 2.0 - 1.0)
		var throb := sin(phase) * 0.8 + sin(phase * 2.0) * 0.55 + sin(phase * 3.0) * 0.3 + sin(phase * 5.0) * 0.12
		low += a * (_rng.randf_range(-1.0, 1.0) - low)
		low2 += a * (low - low2)
		buf[start + i] += (throb * (0.75 + 0.25 * sin(phase * 0.5)) + low2 * 6.0) * env * amp


## Air let out of a brake or a door: hissing noise with a soft attack.
func _hiss(buf: PackedFloat32Array, at: float, dur: float, amp: float) -> void:
	var start := int(at * RATE)
	var n := int(dur * RATE)
	var a := _one_pole(7000.0)
	var b := _one_pole(1800.0)
	var low := 0.0
	var high_low := 0.0
	for i in n:
		if start + i >= buf.size():
			break
		var t := float(i) / n
		low += a * (_rng.randf_range(-1.0, 1.0) - low)
		high_low += b * (low - high_low)
		var env := minf(t * 12.0, 1.0) * pow(1.0 - t, 1.6)
		buf[start + i] += (low - high_low) * env * amp


## Gravel under rolling tyres: many little grains, thinning as the wheels
## slow from [param at] over [param dur] seconds.
func _gravel(buf: PackedFloat32Array, at: float, dur: float, amp: float) -> void:
	var t := 0.0
	while t < dur:
		var slow := t / dur
		var gap := lerpf(0.004, 0.03, slow * slow)
		var level := amp * (1.0 - slow * 0.7) * _rng.randf_range(0.4, 1.0)
		_click(buf, at + t, _rng.randf_range(0.002, 0.006), level, _rng.randf_range(2500.0, 6000.0))
		t += gap * _rng.randf_range(0.5, 1.5)
	# and the low roll of the tyres under it
	var start := int(at * RATE)
	var n := int(dur * RATE)
	var a := _one_pole(180.0)
	var low := 0.0
	for i in n:
		if start + i >= buf.size():
			break
		low += a * (_rng.randf_range(-1.0, 1.0) - low)
		buf[start + i] += low * amp * 3.0 * (1.0 - float(i) / n)


## Two soft bell tones, high then low (MIDI notes), the bus's "doors open".
func _chime(buf: PackedFloat32Array, at: float, notes: Array, gap: float, amp: float) -> void:
	for k in notes.size():
		var f := 440.0 * pow(2.0, (float(notes[k]) - 69.0) / 12.0)
		_ping(buf, at + k * gap, [[f, 1.0], [f * 2.0, 0.25], [f * 3.01, 0.08]], 0.28, amp)


# ------------------------------------------------------------------ the sounds

## Setting off by car: the door shuts, the starter turns over, the engine
## catches and pulls away into the distance.
func _car_off(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.9)
	_door_thunk(buf, 0.0, 1.0)
	# the starter: a quick whirr, three turns
	for k in 3:
		_engine(buf, 0.32 + k * 0.07, 0.07, 14.0, 18.0, 0.25, Vector3(0.4, 1.0, 0.5))
	_click(buf, 0.32, 0.2, 0.08, 900.0)
	# it catches with a rev, settles, and moves off
	_engine(buf, 0.52, 1.38, 30.0, 44.0, 0.55, Vector3(1.0, 0.75, 0.0))
	return buf


## Arriving by car: tyres crunch to a stop on a gravel lot, the engine
## dies, a door opens and shuts.
func _car_in(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.5)
	_engine(buf, 0.0, 0.85, 40.0, 26.0, 0.45, Vector3(0.0, 0.8, 0.0))
	_gravel(buf, 0.05, 0.75, 0.35)
	_door_thunk(buf, 1.05, 0.9)
	return buf


## Boarding the Valley shuttle: its doors fold shut on a hiss of air and it
## grinds away in low gear.
func _shuttle_off(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.9)
	_hiss(buf, 0.0, 0.45, 0.6)
	_ping(buf, 0.42, [[70.0, 1.0], [160.0, 0.4]], 0.05, 0.6)
	_click(buf, 0.42, 0.015, 0.5, 1200.0)
	_engine(buf, 0.55, 1.35, 22.0, 34.0, 0.6, Vector3(0.6, 0.8, 0.0))
	return buf


## Off the shuttle: the air brakes sigh, the bell goes, the doors fold open.
func _shuttle_in(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.6)
	_engine(buf, 0.0, 0.5, 30.0, 22.0, 0.45, Vector3(0.0, 0.7, 0.0))
	_hiss(buf, 0.3, 0.6, 0.7)
	_chime(buf, 0.55, [76, 72], 0.28, 0.35)
	_click(buf, 0.95, 0.02, 0.35, 1400.0)
	return buf
