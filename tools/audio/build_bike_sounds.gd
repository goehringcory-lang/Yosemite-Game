extends SceneTree
## Synthesizes the sounds of riding a bike into assets/audio/ as 16-bit mono
## WAVs, beside the ones tools/audio/build_sounds.gd makes: the bell, the
## kickstand and the wheel lock, the brakes, and the loops BikeVoice pitches
## and fades with the speed (tires on the road, tires over bridge planks, the
## chain, the freewheel ticking as you coast, and the wind in your ears). And
## the brush, for painting your own bike at the cabin.
## Nothing is recorded or downloaded; each sound has a fixed seed, so a
## rebuild gives the same files.
##
##   godot --headless --path . -s res://tools/audio/build_bike_sounds.gd
##   godot --headless --path . --import

const OUT := "res://assets/audio/"
const RATE := 32000

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_save("bike_bell", _bell(501), -7.0)
	_save("bike_stand", _stand(502), -10.0)
	_save("bike_lock", _lock(503), -10.0)
	_save("bike_brake", _brake(504), -14.0)
	_save("bike_paint", _paint(510), -13.0)
	_save("bike_tires", _tires(505), -14.0, true)
	_save("bike_planks", _planks(506), -12.0, true)
	_save("bike_chain", _chain(507), -16.0, true)
	_save("bike_freewheel", _freewheel(508), -14.0, true)
	_save("bike_wind", _wind(509), -12.0, true)
	print("Bike sounds written to %s. Run godot --headless --path . --import next." % OUT)
	quit()


## Normalizes [param buf] to [param peak_db] and writes OUT/<name>.wav. All
## but a [param loop] ease in over 1.5 ms and out over the last 30.
func _save(sound_name: String, buf: PackedFloat32Array, peak_db: float, loop := false) -> void:
	if not loop:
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


## Struck metal: inharmonic partials [[Hz, level], ...] that ring and die,
## the higher ones sooner. Laid round the end of [param buf] when it's a
## [param loop], so nothing is cut off where the loop closes.
func _ping(buf: PackedFloat32Array, at: float, partials: Array, decay: float, amp: float, loop := false) -> void:
	var start := int(at * RATE)
	for i in int(decay * 6.0 * RATE):
		var to := start + i
		if to >= buf.size():
			if not loop:
				break
			to %= buf.size()
		var t := float(i) / RATE
		var v := 0.0
		for k in partials.size():
			var p: Array = partials[k]
			v += sin(TAU * float(p[0]) * t) * float(p[1]) * exp(-t / (decay / (1.0 + k * 0.6)))
		buf[to] += v * amp


## A few milliseconds of noise through a low-pass (see [method _ping] for
## [param loop]).
func _click(buf: PackedFloat32Array, at: float, length: float, amp: float, lp: float, loop := false) -> void:
	var start := int(at * RATE)
	var n := maxi(int(length * RATE), 2)
	var a := _one_pole(lp)
	var low := 0.0
	for i in n:
		var to := start + i
		if to >= buf.size():
			if not loop:
				break
			to %= buf.size()
		low += a * (_rng.randf_range(-1.0, 1.0) - low)
		buf[to] += low * amp * exp(-float(i) / n * 5.0)


## Noise between [param hp] and [param lp] Hz, two poles each way so the
## band has real edges.
func _band(n: int, hp: float, lp: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var a := _one_pole(lp)
	var b := _one_pole(hp)
	var low := 0.0
	var low2 := 0.0
	var under := 0.0
	var under2 := 0.0
	for i in n:
		low += a * (_rng.randf_range(-1.0, 1.0) - low)
		low2 += a * (low - low2)
		under += b * (low2 - under)
		var v := low2 - under
		under2 += b * (v - under2)
		out[i] = v - under2
	return out


## [param raw], longer than [param seconds] by [param fade], folded so its
## tail fades into its head at equal power: a loop with no join.
func _fold(raw: PackedFloat32Array, seconds: float, fade: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var f := int(fade * RATE)
	var out := raw.slice(0, n)
	for i in f:
		var t := float(i) / f
		out[i] = raw[i] * sin(t * PI / 2.0) + raw[n + i] * cos(t * PI / 2.0)
	return out


## A swell from [param lo] to [param hi] that comes round with the loop:
## a few slow sines, each a whole number of turns in it.
func _swell(n: int, turns: Array, lo: float, hi: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var phases: Array = []
	for k in turns.size():
		phases.append(_rng.randf() * TAU)
	for i in n:
		var v := 0.0
		for k in turns.size():
			v += sin(TAU * float(turns[k]) * i / n + float(phases[k]))
		out[i] = lerpf(lo, hi, clampf(0.5 + 0.5 * v / turns.size() * 1.4, 0.0, 1.0))
	return out


# ------------------------------------------------------------------ the sounds

## The bell on the bars: a thumb lever, so it strikes twice, "ding-ding".
func _bell(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.5)
	var f := 2150.0
	# a small steel dome: two close modes that beat against each other, and the
	# brighter ones that go first
	var dome := [[f, 1.0], [f * 1.004, 0.55], [f * 2.03, 0.42], [f * 2.74, 0.3], [f * 4.12, 0.12]]
	_ping(buf, 0.0, dome, 0.3, 0.75)
	_click(buf, 0.0, 0.003, 0.35, 6000.0)
	_ping(buf, 0.15, dome, 0.34, 1.0)
	_click(buf, 0.15, 0.003, 0.4, 6000.0)
	return buf


## The kickstand: its spring lets go, and the leg snaps home and rings.
func _stand(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.42)
	_click(buf, 0.0, 0.006, 0.35, 3000.0)
	_ping(buf, 0.0, [[610.0, 0.5], [1480.0, 0.3]], 0.02, 0.4)
	_click(buf, 0.09, 0.008, 0.9, 2600.0)
	_ping(buf, 0.09, [[340.0, 1.0], [905.0, 0.6], [2240.0, 0.35]], 0.035, 0.9)
	_ping(buf, 0.09, [[128.0, 1.0]], 0.03, 0.5)
	_click(buf, 0.2, 0.004, 0.18, 3000.0)
	return buf


## The ring lock on the back wheel drawing its bolt: a ratchet, and a clack.
func _lock(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.4)
	for k in 4:
		_click(buf, 0.03 * k, 0.003, 0.3, 5000.0)
		_ping(buf, 0.03 * k, [[1900.0 + k * 70.0, 0.4]], 0.006, 0.3)
	_click(buf, 0.15, 0.007, 1.0, 3200.0)
	_ping(buf, 0.15, [[420.0, 0.9], [1130.0, 0.6], [2750.0, 0.3]], 0.03, 0.8)
	return buf


## Braking: the pads take hold with a soft scrub that falls as you slow.
func _brake(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.6)
	var scrub := _band(buf.size(), 500.0, 2100.0)
	var phase := 0.0
	for i in buf.size():
		var t := float(i) / buf.size()
		phase += TAU * lerpf(46.0, 16.0, t) / RATE
		buf[i] = scrub[i] * minf(t * 14.0, 1.0) * pow(1.0 - t, 1.3) * (0.7 + 0.3 * sin(phase))
	return buf


## A paint brush: two soft strokes along a steel tube, there and back.
func _paint(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.62)
	var bristles := _band(buf.size(), 900.0, 3800.0)
	for stroke: Array in [[0.0, 0.26, 1.0], [0.31, 0.29, 0.75]]:
		var from := int(stroke[0] * RATE)
		var n := int(stroke[1] * RATE)
		for i in n:
			var t := float(i) / n
			buf[from + i] += bristles[from + i] * stroke[2] * pow(sin(PI * pow(t, 0.7)), 1.4)
	return buf


## Tires on pavement: a low, even hum, with the grain of the road in it.
func _tires(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var seconds := 2.4
	var n := ceili((seconds + 0.3) * RATE) + 1
	var hum := _band(n, 90.0, 420.0)
	var grain := _band(n, 700.0, 2600.0)
	var raw := PackedFloat32Array()
	raw.resize(n)
	for i in n:
		raw[i] = hum[i] * 1.6 + grain[i] * 0.55
	var out := _fold(raw, seconds, 0.3)
	# the tread turns under you, once each wheel's turn
	var lift := _swell(out.size(), [9, 10, 3], 0.72, 1.0)
	for i in out.size():
		out[i] *= lift[i]
	# and now and then a bit of grit
	for k in 26:
		_click(out, _rng.randf() * seconds, 0.003, _rng.randf_range(0.05, 0.14), 4200.0, true)
	return out


## Tires over a bridge's planks: a quick, hollow knocking, front wheel and
## back, no two boards quite alike.
func _planks(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var boards := 26
	var gap := 0.085
	var out := _buf(boards * gap)
	for k in boards:
		var at := k * gap + _rng.randf_range(0.0, 0.006)
		var f := _rng.randf_range(118.0, 172.0)
		for wheel in 2:
			var level := (1.0 if wheel == 0 else 0.62) * _rng.randf_range(0.75, 1.0)
			_ping(out, at + wheel * gap * 0.47, [[f, 1.0], [f * 2.35, 0.45], [f * 4.1, 0.16]], 0.022, level, true)
			_click(out, at + wheel * gap * 0.47, 0.005, level * 0.45, 1500.0, true)
	return out


## The chain running over its teeth as you pedal: a light, dry whirr.
func _chain(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var links := 60
	var gap := 0.03
	var out := _buf(links * gap)
	for k in links:
		# a little louder on the down stroke of each foot
		var push := 0.65 + 0.35 * absf(sin(PI * k / 15.0))
		var at := k * gap + _rng.randf_range(0.0, 0.003)
		_click(out, at, 0.006, push * _rng.randf_range(0.6, 1.0), 2400.0, true)
		_ping(out, at, [[_rng.randf_range(1500.0, 1750.0), 0.3], [3100.0, 0.12]], 0.004, push * 0.5, true)
	return out


## The freewheel ticking as you coast: the sound of not having to pedal.
func _freewheel(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var ticks := 54
	var gap := 0.04
	var out := _buf(ticks * gap)
	for k in ticks:
		# two pawls fall almost together, one a hair late
		var level := _rng.randf_range(0.8, 1.0)
		_ping(out, k * gap, [[2650.0, 0.7], [4180.0, 0.45], [6100.0, 0.2]], 0.005, level, true)
		_click(out, k * gap, 0.002, level * 0.55, 6500.0, true)
		_click(out, k * gap + 0.0042, 0.0015, level * 0.3, 6500.0, true)
	return out


## The wind you make yourself, in your ears: a soft rush that flutters.
func _wind(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var seconds := 4.8
	var n := ceili((seconds + 0.6) * RATE) + 1
	var rush := _band(n, 60.0, 520.0)
	var air := _band(n, 500.0, 1700.0)
	var raw := PackedFloat32Array()
	raw.resize(n)
	for i in n:
		raw[i] = rush[i]
	var out := _fold(raw, seconds, 0.6)
	var high := _fold(air, seconds, 0.6)
	var slow := _swell(out.size(), [2, 3, 5], 0.45, 1.0)
	var flutter := _swell(out.size(), [23, 31, 38], 0.75, 1.0)
	for i in out.size():
		out[i] = (out[i] * 1.5 + high[i] * 0.8 * slow[i]) * slow[i] * flutter[i]
	return out
