extends SceneTree
## Synthesizes every sound in the game into assets/audio/ as 16-bit mono WAVs:
## the ambience beds, the campfire and waterfall loops, footsteps, climbing
## and menu sounds. Nothing is recorded or downloaded, so there is nothing to
## license. Each sound has a fixed seed, so a rebuild gives the same files.
##
##   godot --headless --path . -s res://tools/audio/build_sounds.gd
##   godot --headless --path . -s res://tools/audio/build_sounds.gd -- axe_chop
##                                        # only these sounds
##   godot --headless --path . --import
##
## Loops are built a little long and their tail is crossfaded into their head,
## so they repeat without a click. Sound (scripts/autoload/sound.gd) plays them.

const OUT := "res://assets/audio/"
## Samples a second: ambience is soft and low, so it keeps to 22 kHz; short
## sounds with sharp clicks and chimes get 32 kHz.
const RATE_BED := 22050
const RATE_FX := 32000

var _rng := RandomNumberGenerator.new()
## Sounds to write (all when empty), from the command line after "--".
var _only := OS.get_cmdline_user_args()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	# Ambience beds and positional loops.
	_save("amb_day", _amb_day(), RATE_BED, -11.0)
	_save("amb_night", _amb_night(), RATE_BED, -12.0)
	_save("amb_wind", _amb_wind(), RATE_BED, -11.0)
	_save("amb_rain", _amb_rain(), RATE_BED, -11.0)
	_save("waterfall", _waterfall(), RATE_BED, -8.0)
	_save("campfire", _campfire(), RATE_BED, -9.0)
	# Footsteps, three of each so steps don't sound stamped.
	for i in 3:
		_save("step_dirt_%d" % (i + 1), _step_dirt(10 + i), RATE_FX, -6.0)
		_save("step_snow_%d" % (i + 1), _step_snow(20 + i), RATE_FX, -6.0)
		_save("step_wood_%d" % (i + 1), _step_wood(30 + i), RATE_FX, -6.0)
		_save("step_wet_%d" % (i + 1), _step_wet(40 + i), RATE_FX, -6.0)
		_save("climb_move_%d" % (i + 1), _climb_move(50 + i), RATE_FX, -8.0)
	# Climbing.
	_save("climb_clip", _clip(60), RATE_FX, -4.0)
	_save("climb_cam", _cam(61), RATE_FX, -4.0)
	_save("climb_chalk", _chalk(62), RATE_FX, -10.0)
	_save("climb_eat", _eat(63), RATE_FX, -6.0)
	_save("climb_fall", _fall(64), RATE_FX, -3.0)
	_save("climb_jug", _ratchet(65, 3), RATE_FX, -6.0)
	_save("climb_crux", _chime([76, 83], 0.09, 0.5), RATE_FX, -6.0)
	_save("climb_topout", _chime([67, 71, 74, 79, 83], 0.11, 1.4), RATE_FX, -4.0)
	# Menus.
	_save("ui_move", _tick(1250.0, 0.03), RATE_FX, -14.0)
	_save("ui_select", _knock(660.0, 0.11), RATE_FX, -10.0)
	_save("ui_back", _knock(440.0, 0.1), RATE_FX, -12.0)
	_save("ui_open", _swish(70, true), RATE_FX, -13.0)
	_save("ui_close", _swish(71, false), RATE_FX, -14.0)
	# Getting things, and talking.
	_save("pickup", _pickup(), RATE_FX, -9.0)
	_save("item_get", _chime([72, 76, 79, 84], 0.07, 0.9), RATE_FX, -7.0)
	_save("quest_done", _chime([67, 72, 76, 79, 76, 84], 0.1, 1.2), RATE_FX, -6.0)
	_save("talk", _talk(), RATE_FX, -15.0)
	_save("flutter", _flutter(72), RATE_FX, -12.0)
	_save("rustle", _rustle(73), RATE_FX, -14.0)
	_save("heart", _chime([76, 81, 88], 0.09, 1.0), RATE_FX, -8.0)
	# The Camp 4 slackline (last, so the sounds above keep their random takes).
	_save("slack_twang", _twang(80), RATE_FX, -7.0)
	_save("slack_gust", _gust(81), RATE_FX, -9.0)
	_save("slack_cheer", _cheer(82), RATE_FX, -8.0)
	_save("slack_medal", _chime([72, 76, 79, 84, 88], 0.08, 1.3), RATE_FX, -5.0)
	# Rivers, and the story's moments (after the rest, for the same reason).
	_save("river", _river(), RATE_BED, -11.0)
	_save("story_sting", _sting(), RATE_FX, -7.0)
	# The camera's shutter. It and everything after it start from a seed of
	# their own, so it changes nothing else.
	_save("shutter", _shutter(140), RATE_FX, -8.0)
	# Wildlife calls, played now and then over the beds (Sound._update_calls),
	# so the birds and the owl never come round on a loop. Two takes of each.
	for i in 2:
		var take := "_%d" % (i + 1)
		_save("call_chickadee" + take, _call_chickadee(100 + i), RATE_FX, -13.0)
		_save("call_jay" + take, _call_jay(102 + i), RATE_FX, -14.0)
		_save("call_robin" + take, _call_robin(104 + i), RATE_FX, -14.0)
		_save("call_warbler" + take, _call_warbler(106 + i), RATE_FX, -16.0)
		_save("call_woodpecker" + take, _call_woodpecker(108 + i), RATE_FX, -11.0)
		_save("call_raven" + take, _call_raven(110 + i), RATE_FX, -14.0)
		_save("call_owl" + take, _call_owl(112 + i), RATE_FX, -14.0)
		_save("call_frogs" + take, _call_frogs(114 + i), RATE_FX, -13.0)
		_save("call_swift" + take, _call_swift(116 + i), RATE_FX, -16.0)
		_save("call_coyote" + take, _call_coyote(118 + i), RATE_FX, -17.0)
		_save("thunder" + take, _thunder(120 + i), RATE_BED, -7.0)
		_save("call_nutcracker" + take, _call_nutcracker(160 + i), RATE_FX, -14.0)
		_save("call_pika" + take, _call_pika(162 + i), RATE_FX, -16.0)
		_save("call_canyon_wren" + take, _call_canyon_wren(164 + i), RATE_FX, -15.0)
		_save("call_marmot" + take, _call_marmot(166 + i), RATE_FX, -15.0)
	# Nailing a piton on an aid move (last, so the sounds above keep their
	# random takes). The screen plays it higher as the pin seats.
	_save("climb_pin", _pin(130), RATE_FX, -5.0)
	# HUFF late-night forest party speakers: a seamless 120 BPM loop.
	_save("huff_party", _huff_party(150), RATE_BED, -7.0)
	# Footsteps by the ground underfoot (Footfall._surface), each from a seed
	# of its own, so they change nothing above: bare granite, meadow grass,
	# granite sand and gravel, the road and paved paths, a splash through a
	# shallow creek. Boards (bridges, floors) and snow are the takes above.
	for i in 3:
		_save("step_rock_%d" % (i + 1), _step_rock(170 + i), RATE_FX, -5.0)
		_save("step_grass_%d" % (i + 1), _step_grass(175 + i), RATE_FX, -8.0)
		_save("step_gravel_%d" % (i + 1), _step_gravel(180 + i), RATE_FX, -7.0)
		_save("step_paved_%d" % (i + 1), _step_paved(185 + i), RATE_FX, -7.0)
		_save("step_splash_%d" % (i + 1), _step_splash(190 + i), RATE_FX, -6.0)
	# Still water lapping at a lake's shore (SoundEmitter.attach_lakes).
	_save("lake", _lake(), RATE_BED, -11.0)
	# A door going in or out of a building, the night's lullaby as you drop
	# off to sleep, and the clink of a trade made at a counter.
	_save("door", _door(195), RATE_FX, -9.0)
	_save("sleep", _chime([79, 76, 72, 67, 64], 0.3, 2.2), RATE_FX, -10.0)
	_save("trade", _clink(196), RATE_FX, -9.0)
	# Something new found out in the park, the same three notes for all of it:
	# a plant pressed, an animal logged, a rock note, a hidden find.
	_save("discover", _chime([67, 74, 79], 0.16, 1.8), RATE_FX, -9.0)
	# The Yosemite toad's trill over a snowmelt meadow (Sound._day_calls), from
	# seeds of its own, so it changes nothing above.
	for i in 2:
		_save("call_toad_%d" % (i + 1), _call_toad(200 + i), RATE_FX, -16.0)
	# A wax box going up on a High Sierra Camp's fire (WaxBoxFire): the roar
	# as it catches, then the deep whoomp of the fireball.
	_save("fire_roar", _fire_roar(197), RATE_BED, -7.0)
	_save("fire_whoomp", _fire_whoomp(198), RATE_FX, -3.0)
	# A grease bomb on the same fires (GreaseBomb), from seeds of their own,
	# so they change nothing above: the fat hissing and spitting on the
	# coals, then the deep boom and long rushing roar as it goes up.
	_save("grease_sizzle", _grease_sizzle(740), RATE_FX, -6.0)
	_save("grease_whoosh", _grease_whoosh(741), RATE_FX, -1.5)
	# Three little tunes picked out on a lobby piano (RoomFixture). Chimes,
	# with no seed, so they change nothing above.
	_save("piano_1", _chime([67, 71, 74, 72, 71, 67], 0.22, 1.4), RATE_FX, -9.0)
	_save("piano_2", _chime([64, 67, 72, 71, 69, 67, 64], 0.2, 1.6), RATE_FX, -9.0)
	_save("piano_3", _chime([60, 64, 67, 72, 67, 64, 60], 0.18, 1.6), RATE_FX, -9.0)
	# How each area sounds (the deeper soundscape pass), from seeds of their
	# own, so they change nothing above: a room's quiet, a camp's talk heard
	# through the trees and the odd thing that happens in it, the thin air of
	# the high country, a pack string going by, snow sliding off a branch,
	# and water dripping in a cave. The beds are only texture; anything you
	# could learn by ear (a laugh, a creak) is a one-shot Sound places.
	_save("amb_room", _amb_room(210), RATE_BED, -16.0)
	_save("camp", _camp(211), RATE_BED, -14.0)
	_save("amb_high", _amb_high(212), RATE_BED, -11.0)
	for i in 3:
		_save("hoof_%d" % (i + 1), _hoof(213 + i), RATE_FX, -8.0)
	for i in 2:
		_save("camp_laugh_%d" % (i + 1), _camp_laugh(223 + i), RATE_FX, -16.0)
		_save("camp_clink_%d" % (i + 1), _camp_clink(225 + i), RATE_FX, -18.0)
		_save("creak_%d" % (i + 1), _creak(227 + i), RATE_FX, -20.0)
		_save("snow_slump_%d" % (i + 1), _snow_slump(220 + i), RATE_FX, -13.0)
		_save("drip_%d" % (i + 1), _drip(229 + i), RATE_FX, -16.0)
	_save("camp_chop", _camp_chop(231), RATE_FX, -16.0)
	_save("axe_chop", _axe_chop(232), RATE_FX, -10.0)
	_save("car_door", _car_door(232), RATE_FX, -18.0)
	_save("pack_bell", _pack_bell(219), RATE_FX, -12.0)
	# Your headlamp's button (PlayerHeadlamp): a small plastic switch pressed
	# and let go, on as dark falls and off at dawn.
	_save("headlamp_click", _headlamp_click(233), RATE_FX, -11.0)
	# The slackline's own feel (SlacklineFeel): webbing creaking under load, a
	# hum that builds with the tension, footfalls on the line, breath, the
	# ratchet, a landing, and pines. From seeds of their own (700+).
	_save("slack_hum", _slack_hum(700), RATE_BED, -12.0)
	_save("slack_pines", _slack_pines(701), RATE_BED, -13.0)
	_save("slack_ratchet", _slack_ratchet(702), RATE_FX, -9.0)
	_save("slack_thud", _slack_thud(703), RATE_FX, -6.0)
	_save("slack_save", _slack_save(704), RATE_FX, -9.0)
	_save("slack_stick", _slack_stick(705), RATE_FX, -9.0)
	for i in 3:
		_save("slack_creak_%d" % (i + 1), _slack_creak(710 + i), RATE_FX, -14.0)
		_save("slack_step_%d" % (i + 1), _slack_step(715 + i), RATE_FX, -12.0)
	for i in 2:
		_save("slack_breath_%d" % (i + 1), _slack_breath(720 + i), RATE_FX, -17.0)
	# Water you make: a fly or a line landing (plop), a fish leaving the
	# water or ice breaking over a hole (splash), and two stones knocked
	# together on a cairn. Seeds of their own (800+).
	for i in 2:
		_save("plop_%d" % (i + 1), _plop(800 + i), RATE_FX, -9.0)
		_save("splash_%d" % (i + 1), _splash(810 + i), RATE_FX, -6.0)
	_save("cairn", _cairn(820), RATE_FX, -10.0)
	# Moments that were still quiet: a bear's huff and a deer's snort as they
	# notice you, a dipper or kingfisher going under, voices in a busy room,
	# the volleyball, the disc, a tent going up and a pot on the boil. Seeds
	# of their own (900+).
	for i in 2:
		var take := "_%d" % (i + 1)
		_save("bear_huff" + take, _bear_huff(900 + i), RATE_FX, -8.0)
		_save("deer_snort" + take, _deer_snort(902 + i), RATE_FX, -13.0)
		_save("bird_dive" + take, _bird_dive(904 + i), RATE_FX, -12.0)
	_save("amb_murmur", _amb_murmur(906), RATE_BED, -16.0)
	for i in 3:
		_save("ball_hit_%d" % (i + 1), _ball_hit(907 + i), RATE_FX, -8.0)
	_save("disc_catch", _disc_catch(910), RATE_FX, -10.0)
	_save("tent_pitch", _tent_pitch(911), RATE_FX, -10.0)
	_save("pot_boil", _pot_boil(912), RATE_FX, -11.0)
	# Down the Merced (scripts/raft): a paddle's pull, rubber against rock and
	# over sand, the rope thrown at the landing, the punch on the River Card,
	# the kingfisher, and the water under the raft. Seeds of their own (950+).
	for i in 3:
		_save("paddle_%d" % (i + 1), _paddle(950 + i), RATE_FX, -10.0)
	for i in 2:
		_save("raft_bump_%d" % (i + 1), _raft_bump(953 + i), RATE_FX, -6.0)
		_save("raft_scrape_%d" % (i + 1), _raft_scrape(955 + i), RATE_FX, -10.0)
		_save("call_kingfisher_%d" % (i + 1), _call_kingfisher(957 + i), RATE_FX, -12.0)
	_save("rope_throw", _rope_throw(959), RATE_FX, -10.0)
	_save("card_punch", _card_punch(960), RATE_FX, -9.0)
	_save("raft_water", _raft_water(961), RATE_BED, -12.0)
	print("Sounds written to %s. Run godot --headless --path . --import next." % OUT)
	quit()


# ------------------------------------------------------------------ output

## Normalizes [param buf] to [param peak_db] and writes it as OUT/<name>.wav.
## A sound that isn't a loop gets a short fade at its end, so it never stops
## on a click.
func _save(sound_name: String, buf: PackedFloat32Array, rate: int, peak_db: float) -> void:
	if not _only.is_empty() and sound_name not in _only:
		return
	if not (sound_name.begins_with("amb_") or sound_name in ["waterfall", "campfire", "river", "lake", "huff_party", "camp", "raft_water"]):
		var tail := mini(int(0.008 * rate), buf.size())
		for i in tail:
			buf[buf.size() - 1 - i] *= float(i) / tail
		_fade_head(buf, rate)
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
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	var err := wav.save_to_wav(OUT + sound_name + ".wav")
	if err != OK:
		push_error("Could not write %s: %s" % [sound_name, error_string(err)])


## A sound that starts on a sample far from zero clicks as it begins (the
## speaker cone jumps): ease the first [constant HEAD_FADE] seconds in. It is
## too short to soften a knock or a slap, only the jump.
const HEAD_FADE := 0.0015


func _fade_head(buf: PackedFloat32Array, rate: int) -> void:
	var head := mini(int(HEAD_FADE * rate), buf.size())
	for i in head:
		buf[i] *= float(i) / head


# ------------------------------------------------------------------ building blocks

func _buf(seconds: float, rate: int) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(int(seconds * rate))
	return buf


## [param seconds] of loop, built [param fade] seconds long and folded so the
## tail fades into the head. [param fill] writes the raw sound into the array.
func _loop(seconds: float, fade: float, rate: int, fill: Callable) -> PackedFloat32Array:
	var n := int(seconds * rate)
	var f := int(fade * rate)
	var raw := _buf(seconds + fade, rate)
	fill.call(raw, rate)
	var out := raw.slice(0, n)
	for i in f:
		var t := float(i) / f
		# Equal-power crossfade: the extra tail fades out over the head.
		out[i] = raw[i] * sin(t * PI / 2.0) + raw[n + i] * cos(t * PI / 2.0)
	return out


## Adds white noise shaped by a two-pole low-pass (cutoff [param lp] Hz) and,
## if [param hp] > 0, a one-pole high-pass, scaled by [param amp].
func _add_noise(buf: PackedFloat32Array, rate: int, amp: float, lp: float, hp := 0.0, from := 0, to := -1) -> void:
	if to < 0:
		to = buf.size()
	var a := _one_pole(lp, rate)
	var b := _one_pole(hp, rate) if hp > 0.0 else 0.0
	var low := 0.0
	var low2 := 0.0
	var high_low := 0.0
	# Two poles fall off at 12 dB an octave, so the cutoff really is the top.
	# The gain keeps the level about the same whatever the cutoff.
	var level := 1.0 / sqrt(maxf(a, 0.0001))
	for i in range(from, to):
		low += a * (_rng.randf_range(-1.0, 1.0) - low)
		low2 += a * (low - low2)
		var v := low2 * level
		if hp > 0.0:
			high_low += b * (v - high_low)
			v -= high_low
		buf[i] += v * amp


func _one_pole(cutoff: float, rate: int) -> float:
	return 1.0 - exp(-TAU * cutoff / rate)


## A slow random swell between [param lo] and [param hi], one value a sample,
## that wanders about every [param period] seconds.
func _wander(n: int, rate: int, period: float, lo: float, hi: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var step := int(period * rate)
	var a := _rng.randf()
	var b := _rng.randf()
	for i in n:
		if i % step == 0:
			a = b
			b = _rng.randf()
		var t := float(i % step) / step
		t = t * t * (3.0 - 2.0 * t)
		out[i] = lerpf(lo, hi, lerpf(a, b, t))
	return out


## Band-passed noise through a state-variable filter whose center follows
## [param center] (Hz, per sample). [param q] is the resonance.
func _add_band_noise(buf: PackedFloat32Array, rate: int, center: PackedFloat32Array, q: float, gain: PackedFloat32Array) -> void:
	var low := 0.0
	var band := 0.0
	for i in buf.size():
		var f := 2.0 * sin(PI * minf(center[i], rate / 6.0) / rate)
		var high := _rng.randf_range(-1.0, 1.0) - low - band / q
		band += f * high
		low += f * band
		buf[i] += band * gain[i]


## A short tone at [param at] seconds: frequency sweeps from [param f0] to
## [param f1] Hz over [param dur] seconds under a soft envelope.
func _add_tone(buf: PackedFloat32Array, rate: int, at: float, dur: float, f0: float, f1: float, amp: float, harmonics := 0.0) -> void:
	var start := int(at * rate)
	var n := int(dur * rate)
	var phase := 0.0
	for i in n:
		if start + i >= buf.size():
			break
		var t := float(i) / n
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / rate
		var env := sin(PI * t) * sin(PI * t)
		buf[start + i] += (sin(phase) + harmonics * sin(phase * 2.0)) * env * amp


## A struck-metal or wood "tink": a few inharmonic partials that ring and die.
func _add_ping(buf: PackedFloat32Array, rate: int, at: float, partials: Array, decay: float, amp: float) -> void:
	var start := int(at * rate)
	var n := int(decay * 6.0 * rate)
	for i in n:
		if start + i >= buf.size():
			break
		var t := float(i) / rate
		var v := 0.0
		for k in partials.size():
			var p: Array = partials[k]
			v += sin(TAU * float(p[0]) * t) * float(p[1]) * exp(-t / (decay / (1.0 + k * 0.6)))
		buf[start + i] += v * amp


## A click: a few milliseconds of bright noise.
func _add_click(buf: PackedFloat32Array, rate: int, at: float, length: float, amp: float, lp := 6000.0) -> void:
	var start := int(at * rate)
	var n := maxi(int(length * rate), 2)
	var a := _one_pole(lp, rate)
	var low := 0.0
	for i in n:
		if start + i >= buf.size():
			break
		low += a * (_rng.randf_range(-1.0, 1.0) - low)
		buf[start + i] += low * amp * exp(-float(i) / n * 5.0)


func _envelope(buf: PackedFloat32Array, attack: float, rate: int) -> void:
	var a := int(attack * rate)
	for i in buf.size():
		var t := float(i) / buf.size()
		var env := minf(float(i) / maxf(a, 1), 1.0) * pow(1.0 - t, 2.0)
		buf[i] *= env


## [param n] samples of noise through [method _add_noise]'s filters, on their
## own so a layer can be shaped by a swell before it is mixed in.
func _noise(n: int, rate: int, lp: float, hp := 0.0) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	_add_noise(out, rate, 1.0, lp, hp)
	return out


## How hard the wind blows, one value a sample, about 0 to 1: a slow swell
## times a quicker flutter, raised to a power so most of the time is a lull
## and the gusts stand out. [param floor] is the lull's level.
func _gusts(n: int, rate: int, period: float, floor: float) -> PackedFloat32Array:
	var slow := _wander(n, rate, period, 0.0, 1.0)
	var quick := _wander(n, rate, period * 0.31, 0.5, 1.0)
	for i in n:
		slow[i] = lerpf(floor, 1.0, pow(slow[i] * quick[i], 1.5))
	return slow


## Wind following [param gust]: the air's low rush ([param air]), and a hush
## in the needles ([param needles]) that only opens up near a gust's top and
## brightens from [param lo] towards [param lo] + [param span] Hz as it does.
func _add_breeze(buf: PackedFloat32Array, rate: int, gust: PackedFloat32Array, air: float, needles: float, lo: float, span: float) -> void:
	var n := buf.size()
	var rush := _noise(n, rate, 350.0, 40.0)
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(n)
	gain.resize(n)
	for i in n:
		var g := gust[i]
		buf[i] += rush[i] * air * g
		center[i] = lo + span * g
		gain[i] = needles * g * g * g
	_add_band_noise(buf, rate, center, 0.9, gain)


## Leaves rustling as [param gust] moves them: little runs of short, airy
## grains, often when the wind is up and hardly at all in a lull.
## [param busy] is how often a run starts at the top of a gust.
func _add_leaves(buf: PackedFloat32Array, rate: int, gust: PackedFloat32Array, busy: float, amp: float) -> void:
	var seconds := float(buf.size()) / rate
	var t := 0.0
	while t < seconds - 0.2:
		var g := gust[int(t * rate)]
		if _rng.randf() < busy * g * g:
			var at := t
			for k in _rng.randi_range(2, 6):
				_add_grain(buf, rate, at, _rng.randf_range(0.012, 0.05), _rng.randf_range(2200.0, 4800.0), amp * g * _rng.randf_range(0.4, 1.0))
				at += _rng.randf_range(0.015, 0.05)
		t += _rng.randf_range(0.05, 0.16)


## A rustle: a few milliseconds of band-passed noise around [param center] Hz,
## quick to start and quick to die.
func _add_grain(buf: PackedFloat32Array, rate: int, at: float, length: float, center: float, amp: float) -> void:
	var start := int(at * rate)
	var n := int(length * rate)
	var f := 2.0 * sin(PI * minf(center, rate / 6.0) / rate)
	var low := 0.0
	var band := 0.0
	for i in n:
		if start + i >= buf.size():
			break
		var high := _rng.randf_range(-1.0, 1.0) - low - band / 1.5
		band += f * high
		low += f * band
		var t := float(i) / n
		buf[start + i] += band * amp * minf(t * 8.0, 1.0) * (1.0 - t) * (1.0 - t)


## One bubble ringing as it forms in running water: a sine at [param freq] Hz
## that rises as it dies away over about [param decay] seconds.
func _add_bubble(buf: PackedFloat32Array, rate: int, at: float, freq: float, decay: float, amp: float) -> void:
	var start := int(at * rate)
	var n := int(decay * 5.0 * rate)
	var phase := 0.0
	for i in n:
		if start + i >= buf.size():
			break
		var t := float(i) / rate
		phase += TAU * freq * (1.0 + t / decay * 0.25) / rate
		buf[start + i] += sin(phase) * amp * exp(-t / decay) * minf(i / (0.0008 * rate), 1.0)


## A raindrop striking a leaf close by: a tap and a tiny ringing splash.
func _add_drop(buf: PackedFloat32Array, rate: int, at: float, amp: float) -> void:
	_add_click(buf, rate, at, 0.003, amp, 3500.0)
	_add_bubble(buf, rate, at + 0.002, _rng.randf_range(1200.0, 2600.0), 0.006, amp * 0.35)


# ------------------------------------------------------------------ ambience

## A light breeze in the pines. Wind isn't a steady hiss: it comes in gusts
## with near-quiet lulls between, and only a gust is strong enough to sound in
## the needles and set the leaves rustling. So everything here rides one gust
## swell: a low, soft rush of air, a hush in the needles that brightens as the
## gust builds, and little rustles of leaves, more of them the harder it blows.
## The birds sing over it on their own (the call_* sounds), so the loop has
## nothing in it to recognize.
func _amb_day() -> PackedFloat32Array:
	_rng.seed = 1
	return _loop(32.0, 3.0, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var n := buf.size()
		var gust := _gusts(n, rate, 6.5, 0.06)
		_add_breeze(buf, rate, gust, 0.35, 0.08, 650.0, 1300.0)
		_add_leaves(buf, rate, gust, 0.9, 0.05)
		# Insects far off in the grass: a faint, slow-beating shimmer.
		var hum := _wander(n, rate, 4.0, 0.0, 0.006)
		var phase := 0.0
		for i in n:
			phase += TAU * 2900.0 / rate
			buf[i] += sin(phase) * hum[i] * (0.6 + 0.4 * sin(TAU * 7.0 * i / rate))
		)


## Crickets in the meadow grass and the night air barely moving. The owls,
## frogs and coyotes call over it on their own.
func _amb_night() -> PackedFloat32Array:
	_rng.seed = 2
	return _loop(20.0, 1.5, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var n := buf.size()
		_add_breeze(buf, rate, _gusts(n, rate, 8.0, 0.1), 0.12, 0.012, 500.0, 800.0)
		# Each cricket chirps in bursts of pulses at its own pitch and pace.
		var crickets := [[4300.0, 0.62, 0.11], [4700.0, 0.55, 0.07], [3900.0, 0.8, 0.05], [5100.0, 0.47, 0.035]]
		for c: Array in crickets:
			var freq: float = c[0]
			var every: float = c[1]
			var amp: float = c[2]
			var t := _rng.randf() * every
			while t < float(n) / rate:
				for p in 3:
					_add_tone(buf, rate, t + p * 0.035, 0.025, freq, freq, amp)
				t += every * _rng.randf_range(0.95, 1.05)
		)


## Wind over granite and through the high country's lodgepole pines: stronger
## gusts than the valley's, a low moan where it pours over the rock, and the
## needles roaring at the top of each gust.
func _amb_wind() -> PackedFloat32Array:
	_rng.seed = 3
	return _loop(30.0, 3.0, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var n := buf.size()
		var gust := _gusts(n, rate, 5.0, 0.15)
		_add_breeze(buf, rate, gust, 0.6, 0.07, 500.0, 1100.0)
		# The moan over the rock: a narrow band that slides up as a gust builds.
		var center := PackedFloat32Array()
		var gain := PackedFloat32Array()
		center.resize(n)
		gain.resize(n)
		for i in n:
			center[i] = 180.0 + 260.0 * gust[i]
			gain[i] = 0.012 * gust[i] * gust[i]
		_add_band_noise(buf, rate, center, 6.0, gain)
		_add_leaves(buf, rate, gust, 0.5, 0.035)
		)


## Steady rain on leaves and the ground: a soft wash, and drops, near and far,
## doing most of the work (a wash alone sounds like a radio between stations).
func _amb_rain() -> PackedFloat32Array:
	_rng.seed = 4
	return _loop(10.0, 1.0, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var n := buf.size()
		var wash := _wander(n, rate, 1.6, 0.75, 1.0)
		var hiss := _noise(n, rate, 2800.0, 500.0)
		var low := _noise(n, rate, 500.0)
		for i in n:
			buf[i] += (hiss[i] * 0.28 + low[i] * 0.3) * wash[i]
		var t := 0.0
		while t < float(n) / rate:
			# Mostly small far drops; now and then a big one close by.
			if _rng.randf() < 0.12:
				_add_drop(buf, rate, t, _rng.randf_range(0.25, 0.6))
			else:
				_add_click(buf, rate, t, 0.004, _rng.randf_range(0.1, 0.4), _rng.randf_range(1800.0, 4500.0))
			t += _rng.randf_range(0.004, 0.04)
		)


## A waterfall's roar: deep rumble from the plunge pool and a bright hiss of
## spray, rising and falling a little as gusts move it.
func _waterfall() -> PackedFloat32Array:
	_rng.seed = 5
	return _loop(8.0, 1.5, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var n := buf.size()
		_add_noise(buf, rate, 1.0, 160.0)
		_add_noise(buf, rate, 0.45, 700.0, 120.0)
		_add_noise(buf, rate, 0.12, 2600.0, 600.0)
		_add_band_noise(buf, rate, _wander(n, rate, 1.4, 900.0, 1800.0), 1.2, _wander(n, rate, 1.1, 0.04, 0.12))
		var swell := _wander(n, rate, 1.7, 0.8, 1.0)
		for i in n:
			buf[i] *= swell[i]
		)


## A river running over cobbles. What makes water sound like water and not
## noise is its bubbles: each one rings as it forms, a little tone that rises
## and dies in a few milliseconds, and thousands of them make the burble. So
## this is a low rush under a dense spray of bubbles, the near ones bigger and
## lower, coming in little runs where the current breaks over a stone.
func _river() -> PackedFloat32Array:
	_rng.seed = 7
	return _loop(12.0, 1.5, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var n := buf.size()
		var flow := _wander(n, rate, 1.3, 0.7, 1.0)
		var rush := _noise(n, rate, 320.0, 60.0)
		var spray := _noise(n, rate, 1600.0, 600.0)
		for i in n:
			buf[i] += (rush[i] * 0.2 + spray[i] * 0.012) * flow[i]
		var t := 0.0
		while t < float(n) / rate - 0.05:
			var f := _rng.randf_range(250.0, 1400.0)
			# Small bubbles ring higher, shorter and quieter.
			var size := 1.0 - (f - 250.0) / 1150.0
			_add_bubble(buf, rate, t, f, lerpf(0.004, 0.018, size), lerpf(0.04, 0.14, size) * flow[int(t * rate)])
			t += _rng.randf_range(0.004, 0.04) if _rng.randf() < 0.8 else _rng.randf_range(0.05, 0.15)
		)


## Still water at a lake's edge. A lake doesn't rush like a river, and a
## steady wash of noise is what reads as static: so this is only wavelets,
## one after another at uneven gaps with near-quiet between, each a soft low
## slosh as it runs up the stones and a few gurgles as it draws back (every
## third or so comes in as a pair). Nothing above 1 kHz but the bubbles'
## ring. 17 seconds, so it never falls into step with the river's 12.
func _lake() -> PackedFloat32Array:
	_rng.seed = 9
	return _loop(17.0, 1.5, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var t := 0.1
		var end := float(buf.size()) / rate - 1.0
		while t < end:
			var amp := _rng.randf_range(0.55, 1.0)
			_add_lap(buf, rate, t, amp)
			if _rng.randf() < 0.33:
				_add_lap(buf, rate, t + _rng.randf_range(0.35, 0.55), amp * 0.6)
			t += _rng.randf_range(1.2, 3.2)
		)


## One wavelet lapping at [param at]: band-passed water noise whose pitch
## glides up from 250 to 600 Hz as it runs up the shore over a quarter
## second and drains away over half a second, then 2 to 4 gurgles on its
## back edge.
func _add_lap(buf: PackedFloat32Array, rate: int, at: float, amp: float) -> void:
	var rise := _rng.randf_range(0.2, 0.3)
	var fall := _rng.randf_range(0.4, 0.6)
	var start := int(at * rate)
	var n := mini(int((rise + fall) * rate), buf.size() - start)
	if n <= 0:
		return
	var part := PackedFloat32Array()
	part.resize(n)
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(n)
	gain.resize(n)
	for i in n:
		var t := float(i) / rate
		center[i] = lerpf(250.0, 600.0, minf(t / (rise + fall * 0.5), 1.0))
		gain[i] = (smoothstep(0.0, rise, t) if t < rise else pow(1.0 - (t - rise) / fall, 2.0)) * 0.35 * amp
	_add_band_noise(part, rate, center, 2.0, gain)
	for i in n:
		buf[start + i] += part[i]
	var g := at + rise + _rng.randf_range(0.05, 0.15)
	for k in _rng.randi_range(2, 4):
		_add_bubble(buf, rate, g, _rng.randf_range(300.0, 800.0), _rng.randf_range(0.008, 0.018), _rng.randf_range(0.05, 0.11) * amp)
		g += _rng.randf_range(0.04, 0.12)


## A story moment opening: a warm chord swelling up under a high chime, the
## way a scene in a film begins.
func _sting() -> PackedFloat32Array:
	_rng.seed = 9
	var buf := _buf(3.6, RATE_FX)
	# D, A, F#, E: open and a little wistful
	for k in 4:
		var f := 440.0 * pow(2.0, (float([50, 57, 66, 64][k]) - 69.0) / 12.0)
		_add_tone(buf, RATE_FX, 0.05 + k * 0.06, 3.4, f, f, 0.16, 0.25)
	for k in 3:
		var f := 440.0 * pow(2.0, (float([81, 86, 88][k]) - 69.0) / 12.0)
		_add_ping(buf, RATE_FX, 0.35 + k * 0.22, [[f, 1.0], [f * 2.0, 0.2]], 0.5, 0.22)
	return buf


## A campfire: a low breathy roar, constant small crackles, and pops.
func _campfire() -> PackedFloat32Array:
	_rng.seed = 6
	return _loop(9.0, 1.0, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var n := buf.size()
		_add_band_noise(buf, rate, _wander(n, rate, 0.9, 150.0, 300.0), 0.9, _wander(n, rate, 0.7, 0.3, 0.6))
		_add_noise(buf, rate, 0.08, 500.0)
		var t := 0.0
		while t < float(n) / rate:
			_add_click(buf, rate, t, _rng.randf_range(0.002, 0.008), _rng.randf_range(0.15, 0.5), _rng.randf_range(2000.0, 6000.0))
			t += _rng.randf_range(0.01, 0.16)
		t = 0.4
		while t < float(n) / rate:
			_add_click(buf, rate, t, _rng.randf_range(0.01, 0.025), _rng.randf_range(0.7, 1.0), 4000.0)
			t += _rng.randf_range(0.6, 2.2)
		)


## A wax box catching: a crackle under it, then a breathy roar swelling up
## over a second and a half and easing off.
func _fire_roar(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var rate := RATE_BED
	var buf := _buf(4.2, rate)
	var n := buf.size()
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(n)
	gain.resize(n)
	for i in n:
		var t := float(i) / rate
		var swell := clampf((t - 0.6) / 0.6, 0.0, 1.0)
		var fade := 1.0 - clampf((t - 2.0) / 2.2, 0.0, 1.0)
		center[i] = 140.0 + 260.0 * swell * fade
		gain[i] = (0.15 + 0.85 * swell) * fade
	_add_band_noise(buf, rate, center, 0.8, gain)
	var t := 0.0
	while t < 4.0:
		var busy := 0.3 if t < 0.6 else 1.0
		_add_click(buf, rate, t, _rng.randf_range(0.002, 0.01), _rng.randf_range(0.2, 0.6) * busy, _rng.randf_range(2500.0, 6000.0))
		t += _rng.randf_range(0.01, 0.09) / busy
	return buf


## The fireball going up: a deep thump falling in pitch, a burst of air,
## and crackles tailing off after it.
func _fire_whoomp(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(2.2, RATE_FX)
	_add_ping(buf, RATE_FX, 0.0, [[62.0, 1.0], [124.0, 0.3]], 0.35, 1.0)
	_add_tone(buf, RATE_FX, 0.0, 0.7, 95.0, 38.0, 0.6, 0.3)
	_add_noise(buf, RATE_FX, 0.9, 900.0, 60.0, 0, int(0.5 * RATE_FX))
	_add_noise(buf, RATE_FX, 0.35, 2500.0, 400.0, int(0.02 * RATE_FX), int(0.9 * RATE_FX))
	var t := 0.15
	while t < 2.1:
		var tail := 1.0 - t / 2.2
		_add_click(buf, RATE_FX, t, _rng.randf_range(0.003, 0.012), _rng.randf_range(0.15, 0.5) * tail, _rng.randf_range(2000.0, 5000.0))
		t += _rng.randf_range(0.02, 0.12)
	_envelope(buf, 0.004, RATE_FX)
	return buf


## Hot fat hitting the coals: a bright hiss that swells in a blink, and
## spitting pops all through it.
func _grease_sizzle(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var rate := RATE_FX
	var buf := _buf(1.1, rate)
	var n := buf.size()
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(n)
	gain.resize(n)
	var wobble := _wander(n, rate, 0.06, 0.6, 1.0)
	for i in n:
		var t := float(i) / rate
		center[i] = 4200.0 + 1800.0 * wobble[i]
		gain[i] = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.55, 1.1, t)) * wobble[i] * 0.5
	_add_band_noise(buf, rate, center, 0.7, gain)
	_add_noise(buf, rate, 0.12, 9000.0, 2500.0, 0, int(0.8 * rate))
	var t := 0.01
	while t < 1.0:
		var busy := 1.0 - smoothstep(0.6, 1.0, t)
		_add_click(buf, rate, t, _rng.randf_range(0.001, 0.005), _rng.randf_range(0.3, 0.9) * busy, _rng.randf_range(3000.0, 8000.0))
		t += _rng.randf_range(0.004, 0.03)
	return buf


## The grease going up: a deep boom you feel, a rush of air as the pillar
## shoots up, a rolling roar under the fireball, and the fire crackling on
## long after.
func _grease_whoosh(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var rate := RATE_FX
	var buf := _buf(5.5, rate)
	var n := buf.size()
	# the boom
	_add_ping(buf, rate, 0.0, [[46.0, 1.0], [92.0, 0.35], [71.0, 0.25]], 0.45, 1.1)
	_add_tone(buf, rate, 0.0, 1.1, 85.0, 28.0, 0.7, 0.35)
	_add_noise(buf, rate, 0.8, 700.0, 40.0, 0, int(0.35 * rate))
	# the rush, its pitch climbing as the pillar does, then falling away
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(n)
	gain.resize(n)
	var roll := _wander(n, rate, 0.35, 0.65, 1.0)
	for i in n:
		var t := float(i) / rate
		var up := smoothstep(0.0, 0.07, t)
		center[i] = 260.0 + 900.0 * smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(0.5, 2.4, t)) + 120.0 * roll[i]
		gain[i] = up * (1.0 - smoothstep(0.3, 3.4, t)) * roll[i] * 0.9
	_add_band_noise(buf, rate, center, 0.6, gain)
	# the low roar under the fireball
	var low := PackedFloat32Array()
	var low_gain := PackedFloat32Array()
	low.resize(n)
	low_gain.resize(n)
	var churn := _wander(n, rate, 0.22, 0.5, 1.0)
	for i in n:
		var t := float(i) / rate
		low[i] = 110.0 + 90.0 * churn[i]
		low_gain[i] = smoothstep(0.05, 0.4, t) * (1.0 - smoothstep(1.4, 4.6, t)) * churn[i] * 1.1
	_add_band_noise(buf, rate, low, 0.9, low_gain)
	# crackles, thick at first and thinning out
	var t := 0.05
	while t < 5.4:
		var tail := 1.0 - t / 5.5
		_add_click(buf, rate, t, _rng.randf_range(0.002, 0.014), _rng.randf_range(0.2, 0.7) * tail, _rng.randf_range(1800.0, 6000.0))
		t += _rng.randf_range(0.01, 0.05) / maxf(tail, 0.25)
	# a few big pops as pockets of fat go
	for k in 5:
		_add_click(buf, rate, _rng.randf_range(0.6, 3.0), 0.02, _rng.randf_range(0.6, 1.0), 3000.0)
	_envelope(buf, 0.003, rate)
	return buf


# ------------------------------------------------------------------ footsteps

## Boot on packed dirt and duff: a soft heel thud and a scuff.
func _step_dirt(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.16, RATE_FX)
	_add_ping(buf, RATE_FX, 0.0, [[_rng.randf_range(85.0, 110.0), 1.0]], 0.02, 0.6)
	_add_noise(buf, RATE_FX, 0.5, _rng.randf_range(500.0, 700.0), 60.0, 0, int(0.07 * RATE_FX))
	_add_noise(buf, RATE_FX, 0.12, 1600.0, 300.0, int(0.035 * RATE_FX), int(0.13 * RATE_FX))
	_envelope(buf, 0.003, RATE_FX)
	return buf


## Snow: a squeaky, granular crunch.
func _step_snow(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.22, RATE_FX)
	var t := 0.0
	while t < 0.17:
		_add_click(buf, RATE_FX, t, 0.003, _rng.randf_range(0.3, 1.0), _rng.randf_range(2500.0, 6000.0))
		t += _rng.randf_range(0.002, 0.012)
	_add_noise(buf, RATE_FX, 0.2, 700.0, 100.0)
	_envelope(buf, 0.01, RATE_FX)
	return buf


## A boot on a wooden floor: a hollow knock.
func _step_wood(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.18, RATE_FX)
	var f := _rng.randf_range(150.0, 190.0)
	_add_ping(buf, RATE_FX, 0.0, [[f, 1.0], [f * 2.3, 0.4], [f * 4.1, 0.15]], 0.025, 0.8)
	_add_click(buf, RATE_FX, 0.0, 0.012, 0.6, 2500.0)
	return buf


## Wet ground: a thud with a short squelch.
func _step_wet(seed_value: int) -> PackedFloat32Array:
	var buf := _step_dirt(seed_value)
	_add_tone(buf, RATE_FX, 0.03, 0.08, _rng.randf_range(600.0, 800.0), 1300.0, 0.12)
	_add_noise(buf, RATE_FX, 0.1, 3000.0, 1200.0, int(0.03 * RATE_FX), int(0.1 * RATE_FX))
	return buf


## Bare granite: short and dry, a hard heel tap with a bright edge and no
## give, a quick thump of the slab, and a little grit ground under the sole.
func _step_rock(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.14, RATE_FX)
	_add_click(buf, RATE_FX, 0.0, 0.004, 1.0, 3500.0)
	_add_ping(buf, RATE_FX, 0.0, [[_rng.randf_range(180.0, 240.0), 1.0], [_rng.randf_range(520.0, 600.0), 0.25]], 0.006, 0.25)
	var t := _rng.randf_range(0.012, 0.02)
	for i in 6:
		_add_grain(buf, RATE_FX, t, 0.004, _rng.randf_range(1500.0, 3000.0), _rng.randf_range(0.35, 0.6))
		t += _rng.randf_range(0.004, 0.008)
	_envelope(buf, 0.001, RATE_FX)
	return buf


## Meadow grass and lawn: no thump, the turf takes it; only the blades
## brushing the boot, two airy swishes that overlap and fall away.
func _step_grass(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.14, RATE_FX)
	var n := buf.size()
	for k in 2:
		var center := PackedFloat32Array()
		var gain := PackedFloat32Array()
		center.resize(n)
		gain.resize(n)
		var from := int((0.0 if k == 0 else _rng.randf_range(0.02, 0.035)) * RATE_FX)
		var length := int(0.09 * RATE_FX)
		var top := _rng.randf_range(1800.0, 3000.0)
		for i in n:
			var t := float(i - from) / length
			if t < 0.0 or t > 1.0:
				continue
			center[i] = lerpf(top, top * 0.75, t)
			gain[i] = (0.5 if k == 0 else 0.35) * smoothstep(0.0, 0.28, t) * pow(1.0 - t, 1.5)
		_add_band_noise(buf, RATE_FX, center, 1.2, gain)
	return buf


## Granite sand, gravel and scree: a scatter of little crunches as the
## grains shift under the boot, over a faint dull thump.
func _step_gravel(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.13, RATE_FX)
	_add_ping(buf, RATE_FX, 0.0, [[_rng.randf_range(190.0, 215.0), 1.0]], 0.008, 0.2)
	var t := 0.002
	for i in _rng.randi_range(6, 9):
		var near := 1.0 - t / 0.1
		_add_grain(buf, RATE_FX, t, _rng.randf_range(0.004, 0.008), _rng.randf_range(1200.0, 4000.0), _rng.randf_range(0.5, 0.9) * near)
		t += _rng.randf_range(0.006, 0.013)
	return buf


## The road, a parking lot, a paved path: a firm flat heel strike, duller
## than granite, then the toe coming down a moment after.
func _step_paved(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.12, RATE_FX)
	_add_click(buf, RATE_FX, 0.0, 0.005, 0.9, 2000.0)
	_add_ping(buf, RATE_FX, 0.0, [[_rng.randf_range(130.0, 150.0), 1.0]], 0.008, 0.25)
	_add_noise(buf, RATE_FX, 0.25, 2500.0, 900.0, int(0.004 * RATE_FX), int(0.03 * RATE_FX))
	var toe := _rng.randf_range(0.04, 0.05)
	_add_click(buf, RATE_FX, toe, 0.004, 0.45, 2200.0)
	_add_ping(buf, RATE_FX, toe, [[_rng.randf_range(150.0, 170.0), 1.0]], 0.005, 0.15)
	_envelope(buf, 0.001, RATE_FX)
	return buf


## Wading a shallow creek: the boot breaks the surface, a slap of spray, and
## the water closing over it in a rush of little bubbles.
func _step_splash(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.28, RATE_FX)
	_add_ping(buf, RATE_FX, 0.0, [[_rng.randf_range(80.0, 100.0), 1.0]], 0.02, 0.35)
	_add_noise(buf, RATE_FX, 0.22, 4200.0, 900.0, 0, int(0.06 * RATE_FX))
	var t := 0.01
	while t < 0.22:
		var f := _rng.randf_range(350.0, 1300.0)
		var size := 1.0 - (f - 350.0) / 950.0
		_add_bubble(buf, RATE_FX, t, f, lerpf(0.004, 0.012, size), lerpf(0.06, 0.18, size) * (1.0 - t / 0.25))
		t += _rng.randf_range(0.006, 0.025)
	_envelope(buf, 0.002, RATE_FX)
	return buf


# ------------------------------------------------------------------ climbing

## A hand and shoe finding the next hold: a gritty scrape on granite.
func _climb_move(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.2, RATE_FX)
	_add_noise(buf, RATE_FX, 1.0, 2200.0, 400.0)
	for i in buf.size():
		var t := float(i) / buf.size()
		buf[i] *= sin(PI * t) * (0.6 + 0.4 * sin(t * 40.0 + seed_value))
	_add_click(buf, RATE_FX, 0.13, 0.01, 0.6, 1500.0)
	return buf


## Clipping the rope: the gate opening, then snapping shut.
func _clip(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.35, RATE_FX)
	var metal := [[2350.0, 1.0], [3720.0, 0.6], [5480.0, 0.4], [8100.0, 0.25]]
	_add_ping(buf, RATE_FX, 0.0, metal, 0.012, 0.35)
	_add_click(buf, RATE_FX, 0.0, 0.004, 0.4)
	_add_ping(buf, RATE_FX, 0.09, metal, 0.03, 0.9)
	_add_click(buf, RATE_FX, 0.09, 0.005, 0.8)
	return buf


## A hammer striking a piton: the thud of the hammer's head, a sharp click,
## and the steel's bright ring dying away.
func _pin(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.45, RATE_FX)
	_add_tone(buf, RATE_FX, 0.0, 0.05, 190.0, 120.0, 0.5)
	_add_click(buf, RATE_FX, 0.0, 0.006, 0.9, 9000.0)
	_add_ping(buf, RATE_FX, 0.002, [[1480.0, 1.0], [2470.0, 0.7], [3910.0, 0.45], [5630.0, 0.3]], 0.055, 0.8)
	return buf


## A cam going into a crack: trigger clicks, then a clink as it seats.
func _cam(seed_value: int) -> PackedFloat32Array:
	var buf := _ratchet(seed_value, 3)
	_add_ping(buf, RATE_FX, 0.2, [[1850.0, 1.0], [3100.0, 0.7], [4650.0, 0.4]], 0.05, 0.8)
	return buf


## Quick ratcheting clicks (an ascender biting, a cam's trigger).
func _ratchet(seed_value: int, clicks: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.45, RATE_FX)
	for k in clicks:
		var at := 0.02 + k * 0.05
		_add_click(buf, RATE_FX, at, 0.004, 0.9, 7000.0)
		_add_ping(buf, RATE_FX, at, [[4200.0, 1.0], [6300.0, 0.5]], 0.006, 0.4)
	return buf


## A dip into the chalk bag: a soft dusty puff.
func _chalk(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.4, RATE_FX)
	_add_noise(buf, RATE_FX, 1.0, 1000.0, 150.0)
	for i in buf.size():
		var t := float(i) / buf.size()
		buf[i] *= sin(PI * pow(t, 0.6))
	return buf


## A bite of something crunchy, three chews.
func _eat(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.6, RATE_FX)
	for k in 3:
		var at := k * 0.18
		var t := 0.0
		while t < 0.07:
			_add_click(buf, RATE_FX, at + t, 0.003, _rng.randf_range(0.3, 1.0), 3500.0)
			t += _rng.randf_range(0.003, 0.01)
	return buf


## Falling: air rushing, then the rope coming tight with a thump and a creak.
func _fall(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.9, RATE_FX)
	var n := buf.size()
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(n)
	gain.resize(n)
	for i in n:
		var t := float(i) / RATE_FX
		center[i] = 300.0 + t * 2600.0
		gain[i] = 0.25 * clampf(t / 0.35, 0.0, 1.0) if t < 0.45 else 0.0
	_add_band_noise(buf, RATE_FX, center, 1.5, gain)
	_add_ping(buf, RATE_FX, 0.45, [[70.0, 1.0], [140.0, 0.4]], 0.06, 1.0)
	_add_click(buf, RATE_FX, 0.45, 0.03, 0.8, 800.0)
	_add_tone(buf, RATE_FX, 0.5, 0.3, 180.0, 140.0, 0.25, 0.6)
	return buf


## A small bell melody (MIDI note numbers), each note [param gap] seconds after
## the last and ringing [param ring] seconds.
func _chime(notes: Array, gap: float, ring: float) -> PackedFloat32Array:
	var buf := _buf(gap * notes.size() + ring, RATE_FX)
	for k in notes.size():
		var f := 440.0 * pow(2.0, (float(notes[k]) - 69.0) / 12.0)
		_add_ping(buf, RATE_FX, k * gap, [[f, 1.0], [f * 2.0, 0.3], [f * 3.01, 0.1]], ring / 5.0, 0.5)
	return buf


## The slackline bucking under you: a low thrum of webbing, plucked, with
## the slap of a foot.
func _twang(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.5, RATE_FX)
	_add_ping(buf, RATE_FX, 0.0, [[73.0, 1.0], [146.0, 0.55], [221.0, 0.25], [297.0, 0.1]], 0.07, 1.0)
	_add_click(buf, RATE_FX, 0.0, 0.012, 0.5, 1800.0)
	return buf


## Wind coming off the wall: a long swell of band noise that rises and falls.
func _gust(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.6, RATE_FX)
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(buf.size())
	gain.resize(buf.size())
	for i in buf.size():
		var t := float(i) / buf.size()
		center[i] = 380.0 + sin(PI * t) * 900.0
		gain[i] = pow(sin(PI * t), 1.6) * 0.32
	_add_band_noise(buf, RATE_FX, center, 1.1, gain)
	_add_noise(buf, RATE_FX, 0.05, 900.0, 120.0)
	_envelope(buf, 0.35, RATE_FX)
	return buf


## A few climbers cheering from the boulders: rising "whoo"s and claps.
func _cheer(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.3, RATE_FX)
	for k in 4:
		var at := _rng.randf_range(0.0, 0.25)
		var f := _rng.randf_range(260.0, 420.0)
		_add_tone(buf, RATE_FX, at, _rng.randf_range(0.45, 0.7), f, f * _rng.randf_range(1.35, 1.6), 0.22, 0.45)
	for k in 14:
		_add_click(buf, RATE_FX, 0.1 + k * 0.075 + _rng.randf_range(-0.02, 0.02), 0.01, _rng.randf_range(0.5, 0.9), 2600.0)
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(buf.size())
	gain.resize(buf.size())
	for i in buf.size():
		var t := float(i) / buf.size()
		center[i] = 1100.0
		gain[i] = 0.12 * sin(PI * minf(t * 1.6, 1.0))
	_add_band_noise(buf, RATE_FX, center, 0.9, gain)
	return buf


# ------------------------------------------------------------------ menus

func _tick(freq: float, length: float) -> PackedFloat32Array:
	var buf := _buf(length, RATE_FX)
	_add_ping(buf, RATE_FX, 0.0, [[freq, 1.0], [freq * 2.7, 0.3]], length / 4.0, 1.0)
	return buf


## A box camera's shutter: the lever's click, the leaf snapping across, and
## a duller clack as it comes to rest.
func _shutter(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.22, RATE_FX)
	var tin := [[1450.0, 1.0], [2380.0, 0.5], [3900.0, 0.3]]
	_add_click(buf, RATE_FX, 0.0, 0.004, 0.6)
	_add_ping(buf, RATE_FX, 0.0, tin, 0.01, 0.4)
	_add_click(buf, RATE_FX, 0.055, 0.007, 1.0)
	_add_ping(buf, RATE_FX, 0.055, [[820.0, 1.0], [1640.0, 0.4]], 0.018, 0.7)
	return buf


## A soft page-turn swish: a puff of band noise that rises (opening) or
## falls (closing).
func _swish(seed_value: int, rising: bool) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.16, RATE_FX)
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(buf.size())
	gain.resize(buf.size())
	for i in buf.size():
		var t := float(i) / buf.size()
		center[i] = lerpf(900.0, 3200.0, t if rising else 1.0 - t)
		gain[i] = sin(PI * t) * 0.5
	_add_band_noise(buf, RATE_FX, center, 1.4, gain)
	return buf


## A round, bubbly pop for picking something up: two quick rising blips.
func _pickup() -> PackedFloat32Array:
	var buf := _buf(0.16, RATE_FX)
	_add_tone(buf, RATE_FX, 0.0, 0.07, 520.0, 980.0, 0.8, 0.15)
	_add_tone(buf, RATE_FX, 0.055, 0.09, 780.0, 1480.0, 0.6, 0.1)
	return buf


## One syllable of the talking blip: a short, soft, slightly reedy tone.
## Sound.play pitches it per speaker, so each person has their own voice.
func _talk() -> PackedFloat32Array:
	var buf := _buf(0.05, RATE_FX)
	var phase := 0.0
	for i in buf.size():
		var t := float(i) / buf.size()
		phase += TAU * lerpf(330.0, 300.0, t) / RATE_FX
		var env := minf(t * 12.0, 1.0) * pow(1.0 - t, 1.5)
		buf[i] = (sin(phase) + 0.35 * sin(phase * 2.0) + 0.12 * sin(phase * 3.0)) * env
	return buf


## Wings taking off: a quick run of soft feathery beats.
func _flutter(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.42, RATE_FX)
	for k in 7:
		var at := k * 0.055 * (1.0 + k * 0.04)
		var start := int(at * RATE_FX)
		_add_noise(buf, RATE_FX, 0.6 * pow(0.85, k), 2400.0, 500.0, start, mini(start + int(0.035 * RATE_FX), buf.size()))
	return buf


## Leaves brushed aside: a short, airy swish with a few crackles in it.
func _rustle(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.24, RATE_FX)
	_add_noise(buf, RATE_FX, 0.5, 5200.0, 1400.0)
	for k in 5:
		_add_click(buf, RATE_FX, _rng.randf_range(0.01, 0.16), 0.004, 0.5, 7000.0)
	_envelope(buf, 0.02, RATE_FX)
	return buf


## A wooden knock, like tapping the timber frame of the menus.
func _knock(freq: float, length: float) -> PackedFloat32Array:
	var buf := _buf(length, RATE_FX)
	_add_ping(buf, RATE_FX, 0.0, [[freq, 1.0], [freq * 2.4, 0.5], [freq * 3.9, 0.2]], length / 5.0, 1.0)
	_add_click(buf, RATE_FX, 0.0, 0.006, 0.4, 3000.0)
	return buf


## A wooden door: the latch lifting, a short creak of the hinge, and the
## door's soft thump against its frame.
func _door(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.5, RATE_FX)
	_add_ping(buf, RATE_FX, 0.0, [[_rng.randf_range(1700.0, 1900.0), 1.0], [2650.0, 0.5], [4100.0, 0.2]], 0.01, 0.35)
	_add_click(buf, RATE_FX, 0.0, 0.004, 0.4, 4000.0)
	var f := _rng.randf_range(280.0, 330.0)
	_add_tone(buf, RATE_FX, 0.06, 0.22, f, f * 1.35, 0.12, 0.6)
	_add_noise(buf, RATE_FX, 0.04, 1400.0, 400.0, int(0.06 * RATE_FX), int(0.28 * RATE_FX))
	_add_ping(buf, RATE_FX, 0.3, [[_rng.randf_range(120.0, 140.0), 1.0], [310.0, 0.35]], 0.03, 0.7)
	_add_click(buf, RATE_FX, 0.3, 0.008, 0.35, 1800.0)
	return buf


## Two goods changing hands over a counter: a bright double clink, like a
## tin cup set down against another.
func _clink(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.6, RATE_FX)
	for k in 2:
		var f := _rng.randf_range(2300.0, 2600.0) * (1.0 if k == 0 else 1.12)
		_add_ping(buf, RATE_FX, k * 0.075, [[f, 1.0], [f * 1.48, 0.45], [f * 2.03, 0.25], [f * 0.52, 0.2]], 0.07, 0.5 if k == 0 else 0.4)
	return buf


# ------------------------------------------------------------------ wildlife calls

## A voice for a call: a tone sweeping [param f0] to [param f1] Hz over
## [param dur] seconds, with [param partials] (multiples of the tone, and
## their levels), a flutter of [param am_hz] at [param am_depth], and a
## breath of noise for a rough throat. [param bend] curves the sweep: below 1
## it moves early, above 1 late.
func _add_voice(buf: PackedFloat32Array, rate: int, at: float, dur: float, f0: float, f1: float, amp: float,
		partials := [[1.0, 1.0]], am_hz := 0.0, am_depth := 0.0, noise := 0.0, bend := 1.0) -> void:
	var start := int(at * rate)
	var n := int(dur * rate)
	var phase := 0.0
	var low := 0.0
	var a := _one_pole(3000.0, rate)
	for i in n:
		if start + i >= buf.size():
			break
		var t := float(i) / n
		var freq := lerpf(f0, f1, pow(t, bend))
		phase += TAU * freq / rate
		# A quick start and a softer end, like a bird's note.
		var env := minf(t * 14.0, 1.0) * pow(1.0 - t, 0.8)
		var v := 0.0
		for p: Array in partials:
			v += sin(phase * float(p[0])) * float(p[1])
		if am_hz > 0.0:
			v *= 1.0 - am_depth * (0.5 + 0.5 * sin(TAU * am_hz * float(i) / rate))
		if noise > 0.0:
			low += a * (_rng.randf_range(-1.0, 1.0) - low)
			v += low * noise * 3.0
		buf[start + i] += v * env * amp


## Softens a call heard from farther off: a one-pole low-pass at [param cutoff].
func _distance(buf: PackedFloat32Array, rate: int, cutoff: float) -> void:
	var a := _one_pole(cutoff, rate)
	var low := 0.0
	for i in buf.size():
		low += a * (buf[i] - low)
		buf[i] = low


## A mountain chickadee: "fee-bee-bee", a clear whistle and two lower notes.
func _call_chickadee(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.6, RATE_FX)
	var f := _rng.randf_range(3600.0, 4100.0)
	var at := 0.05
	_add_voice(buf, RATE_FX, at, 0.34, f, f * 0.985, 0.3)
	at += 0.42
	for k in _rng.randi_range(1, 2):
		_add_voice(buf, RATE_FX, at, 0.22, f * 0.85, f * 0.83, 0.26)
		at += 0.3
	if _rng.randf() < 0.5:
		# and a "chick-a-dee-dee" buzz after it
		_add_voice(buf, RATE_FX, at + 0.05, 0.06, 5200.0, 4200.0, 0.12)
		for k in 2:
			_add_voice(buf, RATE_FX, at + 0.14 + k * 0.13, 0.11, 3200.0, 3000.0, 0.15, [[1.0, 1.0], [2.0, 0.3]], 90.0, 0.7)
	return buf


## A Steller's jay: three to five harsh "shook" calls.
func _call_jay(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.4, RATE_FX)
	var f := _rng.randf_range(1900.0, 2300.0)
	var calls := _rng.randi_range(3, 5)
	for k in calls:
		_add_voice(buf, RATE_FX, 0.04 + k * _rng.randf_range(0.17, 0.21), 0.12, f, f * 0.72, 0.35,
			[[1.0, 1.0], [2.0, 0.6], [3.0, 0.4], [4.0, 0.2]], 75.0, 0.6, 0.12, 0.6)
	return buf


## An American robin caroling: "cheerily, cheer-up, cheerio", slurred
## phrases rising and falling.
func _call_robin(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(2.6, RATE_FX)
	var at := 0.05
	for phrase in _rng.randi_range(3, 5):
		var base := _rng.randf_range(2100.0, 2700.0)
		for note in _rng.randi_range(2, 3):
			var lo := base * _rng.randf_range(0.85, 1.0)
			var hi := base * _rng.randf_range(1.12, 1.3)
			var up := _rng.randf() < 0.5
			_add_voice(buf, RATE_FX, at, _rng.randf_range(0.09, 0.14), lo if up else hi, hi if up else lo, 0.3, [[1.0, 1.0], [2.0, 0.12]])
			at += _rng.randf_range(0.11, 0.15)
		at += _rng.randf_range(0.18, 0.32)
	return buf


## A warbler's song: a quick trill of falling notes, then a flourish.
func _call_warbler(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.3, RATE_FX)
	var f := _rng.randf_range(5000.0, 5600.0)
	var notes := _rng.randi_range(8, 11)
	for k in notes:
		var top := f - k * 110.0
		_add_voice(buf, RATE_FX, 0.04 + k * 0.07, 0.055, top, top - 900.0, 0.3)
	var end := 0.04 + notes * 0.07
	_add_voice(buf, RATE_FX, end + 0.05, 0.14, 3800.0, 5600.0, 0.3, [[1.0, 1.0]], 0.0, 0.0, 0.0, 2.0)
	return buf


## A woodpecker drumming on a dead snag: a fast roll that slows a little
## and fades, from a little way off.
func _call_woodpecker(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.4, RATE_FX)
	var wood := _rng.randf_range(700.0, 1000.0)
	var at := 0.02
	var gap := _rng.randf_range(0.045, 0.055)
	for k in _rng.randi_range(14, 20):
		var amp := 0.9 * pow(0.95, k)
		_add_ping(buf, RATE_FX, at, [[wood, 1.0], [wood * 2.3, 0.45], [wood * 3.7, 0.2]], 0.008, amp)
		_add_click(buf, RATE_FX, at, 0.003, amp * 0.7, 3500.0)
		at += gap
		gap *= 1.012
	_distance(buf, RATE_FX, 4000.0)
	return buf


## A common raven: one to three deep, rough croaks, sometimes a "tok".
func _call_raven(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.8, RATE_FX)
	var f := _rng.randf_range(380.0, 460.0)
	var at := 0.05
	for k in _rng.randi_range(1, 3):
		_add_voice(buf, RATE_FX, at, 0.34, f * 1.05, f * 0.88, 0.32,
			[[1.0, 0.8], [2.0, 1.0], [3.0, 0.8], [4.0, 0.5], [5.0, 0.35], [6.0, 0.2]], 34.0, 0.55, 0.2, 0.5)
		at += _rng.randf_range(0.45, 0.6)
	if _rng.randf() < 0.5:
		_add_ping(buf, RATE_FX, at, [[1150.0, 1.0], [2300.0, 0.4]], 0.012, 0.6)
	_distance(buf, RATE_FX, 3500.0)
	return buf


## A great horned owl: "hoo, h-hoo, hoo, hoo", low and soft.
func _call_owl(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(3.0, RATE_FX)
	var f := _rng.randf_range(300.0, 340.0)
	var notes := [[0.0, 0.45], [0.75, 0.16], [0.95, 0.4], [1.55, 0.4], [2.15, 0.45]]
	if _rng.randf() < 0.5:
		notes = [[0.0, 0.5], [0.7, 0.14], [0.88, 0.38], [1.5, 0.5]]
	for note: Array in notes:
		_add_voice(buf, RATE_FX, 0.05 + float(note[0]), float(note[1]), f, f * 0.9, 0.4, [[1.0, 1.0], [2.0, 0.18]], 0.0, 0.0, 0.03)
	_distance(buf, RATE_FX, 1500.0)
	return buf


## Pacific chorus frogs by the water: a few "rib-bit"s at different pitches,
## two pulsed buzzes each.
func _call_frogs(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(3.2, RATE_FX)
	for frog in 3:
		var f := _rng.randf_range(1700.0, 2400.0)
		var amp := _rng.randf_range(0.18, 0.32)
		var at := _rng.randf_range(0.05, 0.6)
		while at < 2.7:
			_add_voice(buf, RATE_FX, at, 0.07, f * 0.9, f, amp, [[1.0, 1.0], [2.0, 0.4]], 110.0, 0.9)
			_add_voice(buf, RATE_FX, at + 0.1, 0.12, f, f * 1.08, amp, [[1.0, 1.0], [2.0, 0.4]], 120.0, 0.9)
			at += _rng.randf_range(0.5, 0.9)
	_distance(buf, RATE_FX, 3800.0)
	return buf


## White-throated swifts screaming past the wall: a high, falling twitter.
func _call_swift(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.2, RATE_FX)
	var f := _rng.randf_range(5800.0, 6400.0)
	var notes := _rng.randi_range(9, 13)
	for k in notes:
		var top := f * pow(0.965, k)
		_add_voice(buf, RATE_FX, 0.03 + k * 0.065, 0.05, top, top * 0.9, 0.3 * (1.0 - 0.4 * float(k) / notes))
	return buf


## Coyotes far off across the meadow: yips, then a howl that rises, holds
## and falls, and a second one joining in.
func _call_coyote(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(3.6, RATE_FX)
	var at := 0.05
	for k in _rng.randi_range(3, 5):
		var f := _rng.randf_range(800.0, 1000.0)
		_add_voice(buf, RATE_FX, at, 0.09, f, f * 1.35, 0.25, [[1.0, 1.0], [2.0, 0.3]], 0.0, 0.0, 0.02, 0.5)
		at += _rng.randf_range(0.13, 0.2)
	for voice in 2:
		var f := _rng.randf_range(520.0, 620.0) * (1.0 + voice * 0.18)
		var start := at + 0.1 + voice * 0.6
		var dur := _rng.randf_range(1.4, 1.9)
		# rise, hold with a waver, then fall away
		var n := int(dur * RATE_FX)
		var s0 := int(start * RATE_FX)
		var phase := 0.0
		for i in n:
			if s0 + i >= buf.size():
				break
			var t := float(i) / n
			var shape := smoothstep(0.0, 0.25, t) * (1.0 - 0.35 * smoothstep(0.7, 1.0, t))
			var freq := f * (1.0 + 0.9 * shape) * (1.0 + 0.012 * sin(TAU * 5.5 * float(i) / RATE_FX))
			phase += TAU * freq / RATE_FX
			var env := minf(t * 8.0, 1.0) * pow(1.0 - t, 1.2)
			buf[s0 + i] += (sin(phase) + 0.25 * sin(phase * 2.0)) * env * 0.25
	_distance(buf, RATE_FX, 2000.0)
	return buf


## A Clark's nutcracker: one to three grating, nasal "kraaa"s, rougher
## than the jay's, from a whitebark pine up the slope.
func _call_nutcracker(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.4, RATE_FX)
	var f := _rng.randf_range(1300.0, 1600.0)
	var at := 0.05
	for k in _rng.randi_range(1, 3):
		_add_voice(buf, RATE_FX, at, _rng.randf_range(0.32, 0.38), f * 1.1, f * 0.85, 0.33,
			[[1.0, 0.8], [2.0, 1.0], [3.0, 0.9], [4.0, 0.6], [5.0, 0.4], [6.0, 0.25]], 95.0, 0.7, 0.14, 0.7)
		at += _rng.randf_range(0.42, 0.52)
	_distance(buf, RATE_FX, 3800.0)
	return buf


## An American pika in the talus: a short, high, nasal "eeenk", sometimes
## twice, far off.
func _call_pika(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.7, RATE_FX)
	var f := _rng.randf_range(3000.0, 3600.0)
	var at := 0.05
	for k in _rng.randi_range(1, 2):
		var dur := _rng.randf_range(0.13, 0.19)
		_add_voice(buf, RATE_FX, at, dur, f * 1.08, f * 0.82, 0.3, [[1.0, 1.0], [2.0, 0.35]], 60.0, 0.25, 0.0, 0.7)
		at += dur + _rng.randf_range(0.12, 0.2)
	_distance(buf, RATE_FX, 3500.0)
	return buf


## A canyon wren's song: a cascade of clear whistles falling from high to
## low, quickest in the middle, ending on a few lower buzzy notes, with
## the canyon's echo behind it.
func _call_canyon_wren(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(3.0, RATE_FX)
	var notes := _rng.randi_range(8, 12)
	var top := _rng.randf_range(3500.0, 3900.0)
	var low := _rng.randf_range(1500.0, 1700.0)
	var at := 0.05
	for k in notes:
		var t := float(k) / (notes - 1)
		var f := top * pow(low / top, t)
		# quick through the middle, slower at the ends
		var gap := lerpf(0.12, 0.065, sin(PI * t))
		_add_voice(buf, RATE_FX, at, gap * 0.85, f * 1.04, f * 0.93, 0.3, [[1.0, 1.0], [2.0, 0.08]], 0.0, 0.0, 0.0, 0.8)
		at += gap * _rng.randf_range(0.95, 1.05)
	at += 0.04
	for k in _rng.randi_range(2, 3):
		_add_voice(buf, RATE_FX, at, 0.11, low * 0.8, low * 0.7, 0.3, [[1.0, 1.0], [2.0, 0.5], [3.0, 0.3]], 70.0, 0.6)
		at += 0.14
	# the canyon answering: two soft, darker echoes
	var dry := buf.duplicate()
	var echo := _distance_copy(dry, 2600.0)
	for e in 2:
		var delay := int((0.24 + e * 0.22) * RATE_FX)
		var gain := 0.32 * pow(0.5, e)
		for i in buf.size() - delay:
			buf[i + delay] += echo[i] * gain
	_distance(buf, RATE_FX, 4500.0)
	return buf


func _distance_copy(buf: PackedFloat32Array, cutoff: float) -> PackedFloat32Array:
	var out := buf.duplicate()
	_distance(out, RATE_FX, cutoff)
	return out


## A Yosemite toad's song over a flooded high meadow: a long, sweet trill,
## a dozen-odd pulses a second for one to three seconds, far off.
func _call_toad(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var span := _rng.randf_range(1.2, 2.6)
	var buf := _buf(span + 0.4, RATE_FX)
	var f := _rng.randf_range(1350.0, 1650.0)
	var rate := _rng.randf_range(13.0, 17.0)
	var at := 0.05
	while at < span:
		var t := at / span
		_add_voice(buf, RATE_FX, at, 0.045, f * 1.02, f * 0.98, 0.25 * sin(PI * minf(t * 1.6, 1.0)), [[1.0, 1.0], [2.0, 0.15]], 0.0, 0.0, 0.02, 0.6)
		at += 1.0 / rate
	_distance(buf, RATE_FX, 3200.0)
	return buf


## A yellow-bellied marmot's alarm: two to four sharp, short whistles
## "chk!" with uneven gaps, across the talus.
func _call_marmot(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.4, RATE_FX)
	var f := _rng.randf_range(2200.0, 2800.0)
	var at := 0.05
	for k in _rng.randi_range(2, 4):
		var dur := _rng.randf_range(0.08, 0.14)
		_add_voice(buf, RATE_FX, at, dur, f * 1.12, f * 0.9, 0.32, [[1.0, 1.0], [2.0, 0.3]], 0.0, 0.0, 0.06, 0.5)
		_add_click(buf, RATE_FX, at, 0.003, 0.15, 3000.0)
		at += dur + _rng.randf_range(0.14, 0.4)
	_distance(buf, RATE_FX, 4000.0)
	return buf


## Thunder rolling down the Valley: sometimes a crack first, then a long,
## lumpy rumble off the walls.
func _thunder(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(6.5, RATE_BED)
	var n := buf.size()
	var near := seed_value % 2 == 0
	if near:
		_add_noise(buf, RATE_BED, 0.9, 1400.0, 80.0, 0, int(0.25 * RATE_BED))
	var from := int(0.15 * RATE_BED)
	_add_noise(buf, RATE_BED, 1.0, 110.0, 0.0, from, n)
	_add_noise(buf, RATE_BED, 0.3, 380.0, 60.0, from, n)
	var swell := _wander(n, RATE_BED, 0.45, 0.2, 1.0)
	for i in range(from, n):
		var t := float(i - from) / (n - from)
		buf[i] *= swell[i] * minf(t * 6.0, 1.0) * pow(1.0 - t, 1.6)
	return buf


## HUFF late-night forest party speakers: 8 seconds (4 bars at 120 BPM) of
## muffled four-on-the-floor kick, warm sub-bass groove, crisp off-beat hats
## and a dreamy synth chord stab, as heard echoing through pine trees.
func _huff_party(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	return _loop(8.0, 0.25, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var beat := 0.5 # 120 BPM
		var total_beats := int(ceilf(float(buf.size()) / rate / beat)) + 1
		# Warm bass progression (Hz) per bar: A1, F1, G1, E1
		var bass_notes := [55.0, 43.65, 49.0, 41.2]
		# Dreamy minor/7th synth chord stabs per bar (Hz)
		var chords := [
			[220.0, 261.63, 329.63, 392.0],
			[174.61, 220.0, 261.63, 329.63],
			[196.0, 246.94, 293.66, 392.0],
			[164.81, 196.0, 246.94, 329.63],
		]
		for b in total_beats:
			var t0 := b * beat
			var bar := (b / 4) % 4
			# Kick drum on every beat: punchy pitch drop from 135 Hz to 46 Hz.
			var k_start := int(t0 * rate)
			var k_len := int(0.22 * rate)
			var k_phase := 0.0
			for i in k_len:
				if k_start + i >= buf.size():
					break
				var dt := float(i) / rate
				var f := 46.0 + 92.0 * exp(-dt * 28.0)
				k_phase += TAU * f / rate
				var env := minf(dt * 250.0, 1.0) * exp(-dt * 11.0)
				buf[k_start + i] += sin(k_phase) * env * 0.95
			# Warm pumping bass on the off-beat (sidechained feel).
			var bf: float = bass_notes[bar]
			var b_start := int((t0 + beat * 0.48) * rate)
			var b_len := int(0.24 * rate)
			var b_phase := 0.0
			for i in b_len:
				if b_start + i >= buf.size():
					break
				var dt := float(i) / rate
				b_phase += TAU * bf / rate
				var env := minf(dt * 40.0, 1.0) * exp(-dt * 7.5)
				buf[b_start + i] += (sin(b_phase) + 0.35 * sin(b_phase * 2.0)) * env * 0.5
			# Soft clap/snare on beats 2 and 4.
			if b % 2 == 1:
				_add_click(buf, rate, t0, 0.09, 0.28, 2200.0)
			# Crisp off-beat hi-hat tick.
			_add_click(buf, rate, t0 + beat * 0.5, 0.035, 0.14, 5200.0)
			# Dreamy warm synth chord stab on beats 1 and 3.5 of each bar.
			if b % 4 == 0 or b % 4 == 2:
				var c_at := t0 + (0.0 if b % 4 == 0 else beat * 0.5)
				var c_start := int(c_at * rate)
				var c_len := int(0.45 * rate)
				var chord: Array = chords[bar]
				for i in c_len:
					if c_start + i >= buf.size():
						break
					var dt := float(i) / rate
					var env := minf(dt * 35.0, 1.0) * exp(-dt * 4.2)
					var s := 0.0
					for freq in chord:
						s += sin(TAU * float(freq) * dt)
					buf[c_start + i] += (s / chord.size()) * env * 0.28
		# Soft forest-air low-pass so it sounds like speakers through pine trees.
		var a := _one_pole(1800.0, rate)
		var low := 0.0
		for i in buf.size():
			low += a * (buf[i] - low)
			buf[i] = low * 1.15
	)



# ------------------------------------------------------------------ places

## A room's own quiet: still, low air (brown noise) and a faint warm band
## that drifts, nothing you could learn by ear. Creaks of the timbers come as
## one-shots (creak), placed by Sound.
func _amb_room(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	return _loop(26.0, 2.5, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var n := buf.size()
		var air := _noise(n, rate, 120.0, 25.0)
		var swell := _wander(n, rate, 6.0, 0.55, 1.0)
		for i in n:
			buf[i] += air[i] * 0.5 * swell[i]
		_add_band_noise(buf, rate, _wander(n, rate, 8.0, 250.0, 400.0), 3.0, _wander(n, rate, 5.0, 0.002, 0.008))
		)


## A camp's talk heard from a little way off: six people in twos and
## threes (no words, only the rise and fall of voices, dulled by the trees)
## over a faint wash. Voices come in phrases with gaps, the way talk does.
## Played by SoundEmitter at each camp Place (attach_camps), louder at
## breakfast and round the evening fires; the laughs, clinks and the axe are
## one-shots (Sound._update_camp_life).
func _camp(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	return _loop(44.0, 3.0, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var seconds := float(buf.size()) / rate
		var talkers := [[100.0, 0.9], [118.0, 0.8], [132.0, 0.7], [180.0, 0.7], [205.0, 0.6], [228.0, 0.55]]
		for talker: Array in talkers:
			var t := _rng.randf_range(0.0, 4.0)
			while t < seconds - 0.5:
				var phrase := _rng.randf_range(1.0, 3.0)
				_add_babble(buf, rate, t, phrase, float(talker[0]) * _rng.randf_range(0.9, 1.1), 0.16 * float(talker[1]))
				t += phrase + _rng.randf_range(1.0, 6.0)
		var n := buf.size()
		_add_band_noise(buf, rate, _wander(n, rate, 4.0, 400.0, 900.0), 1.2, _wander(n, rate, 3.0, 0.004, 0.012))
		_distance(buf, rate, 1000.0)
		)


## A talker's phrase of [param dur] seconds at about [param f0] Hz: a buzzy
## voice through two moving formants (vowels), cut into syllables at 3 to 5
## a second, its pitch wandering and falling at the phrase's end as speech
## does. [param formants] fixes the vowel (a laugh's open "ha").
func _add_babble(buf: PackedFloat32Array, rate: int, at: float, dur: float, f0: float, amp: float, formants := [], syl := Vector2(0.2, 0.33)) -> void:
	var start := int(at * rate)
	var n := int(dur * rate)
	var syllable := 0.0
	var syl_len := _rng.randf_range(syl.x, syl.y)
	var f1 := 500.0
	var f2 := 1300.0
	var want1 := f1
	var want2 := f2
	var phase := 0.0
	var lo1 := 0.0
	var bd1 := 0.0
	var lo2 := 0.0
	var bd2 := 0.0
	var lift := _rng.randf_range(-0.12, 0.12)
	var ease := _one_pole(30.0, rate)
	for i in n:
		if start + i >= buf.size():
			break
		var t := float(i) / n
		syllable += 1.0 / rate
		if syllable >= syl_len:
			syllable = 0.0
			syl_len = _rng.randf_range(syl.x, syl.y)
			want1 = float(formants[0]) if not formants.is_empty() else _rng.randf_range(350.0, 750.0)
			want2 = float(formants[1]) if not formants.is_empty() else _rng.randf_range(900.0, 1800.0)
		f1 += ease * (want1 - f1)
		f2 += ease * (want2 - f2)
		var pitch := f0 * (1.0 + lift * sin(PI * minf(t * 1.6, 1.0)) - 0.12 * t * t)
		phase = fmod(phase + pitch / rate, 1.0)
		var src := (2.0 * phase - 1.0) * 0.6 + _rng.randf_range(-0.08, 0.08)
		var g1 := 2.0 * sin(PI * f1 / rate)
		var g2 := 2.0 * sin(PI * f2 / rate)
		var h1 := src - lo1 - bd1 / 5.0
		bd1 += g1 * h1
		lo1 += g1 * bd1
		var h2 := src - lo2 - bd2 / 5.0
		bd2 += g2 * h2
		lo2 += g2 * bd2
		var s := syllable / syl_len
		var env := sin(PI * s) * minf(t * 12.0, 1.0) * minf((1.0 - t) * 6.0, 1.0)
		buf[start + i] += (bd1 * 0.6 + bd2 * 0.3) * env * amp


## Someone laughing across the camp: five falling "ha"s, dulled by distance.
func _camp_laugh(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.4, RATE_FX)
	var f := _rng.randf_range(170.0, 250.0)
	for h in 5:
		_add_babble(buf, RATE_FX, h * 0.2, 0.15, f * (1.0 - h * 0.05), 0.5, [700.0, 1200.0], Vector2(0.15, 0.16))
	_distance(buf, RATE_FX, 1200.0)
	return buf


## A pot lid or a tin cup set down, across the camp.
func _camp_clink(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.5, RATE_FX)
	var f := _rng.randf_range(1900.0, 2600.0)
	_add_ping(buf, RATE_FX, 0.0, [[f, 1.0], [f * 1.47, 0.5], [f * 2.3, 0.2]], 0.03, 0.6)
	if _rng.randf() < 0.7:
		_add_ping(buf, RATE_FX, _rng.randf_range(0.08, 0.15), [[f * 1.1, 0.7], [f * 1.6, 0.3]], 0.025, 0.4)
	_distance(buf, RATE_FX, 3500.0)
	return buf


## Kindling split on a block, three strokes.
func _camp_chop(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(3.6, RATE_FX)
	var at := 0.0
	for k in 3:
		_add_click(buf, RATE_FX, at, 0.01, 0.6, 1400.0)
		_add_ping(buf, RATE_FX, at, [[_rng.randf_range(260.0, 330.0), 1.0], [720.0, 0.3]], 0.02, 0.5)
		at += _rng.randf_range(1.0, 1.4)
	_distance(buf, RATE_FX, 2000.0)
	return buf


## One stroke of an axe into a round close by (NPC woodcutters): a sharp
## bite and the knock of the round, with a little split crackle after.
func _axe_chop(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.5, RATE_FX)
	_add_click(buf, RATE_FX, 0.0, 0.008, 0.8, 1800.0)
	_add_ping(buf, RATE_FX, 0.0, [[_rng.randf_range(180.0, 220.0), 1.0], [470.0, 0.35], [910.0, 0.12]], 0.015, 0.25)
	_add_click(buf, RATE_FX, 0.07, 0.004, 0.25, 2600.0)
	_distance(buf, RATE_FX, 6000.0)
	return buf


## A headlamp's rubber-capped switch close by: the press and the snap
## back a breath later, each a tiny dry tick with a short plastic ring.
func _headlamp_click(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.16, RATE_FX)
	var f := _rng.randf_range(3100.0, 3400.0)
	_add_click(buf, RATE_FX, 0.0, 0.0025, 0.9, 7000.0)
	_add_ping(buf, RATE_FX, 0.0, [[f, 1.0], [f * 1.63, 0.4], [f * 0.5, 0.25]], 0.004, 0.35)
	_add_click(buf, RATE_FX, 0.045, 0.002, 0.55, 5200.0)
	_add_ping(buf, RATE_FX, 0.045, [[f * 0.86, 1.0], [f * 1.4, 0.3]], 0.003, 0.22)
	return buf


## A car door shut in a far-off parking lot.
func _car_door(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.4, RATE_FX)
	_add_ping(buf, RATE_FX, 0.0, [[90.0, 1.0], [216.0, 0.4], [350.0, 0.15]], 0.03, 0.9)
	_add_click(buf, RATE_FX, 0.0, 0.006, 0.5, 1500.0)
	_distance(buf, RATE_FX, 900.0)
	return buf


## A timber settling: a narrow band sliding up over a third of a second,
## stuttering like a slow hinge.
func _creak(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.45, RATE_FX)
	var n := buf.size()
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(n)
	gain.resize(n)
	var lo := _rng.randf_range(280.0, 320.0)
	var hi := _rng.randf_range(400.0, 440.0)
	var stutter := _rng.randf_range(24.0, 34.0)
	for i in n:
		var t := float(i) / n
		center[i] = lerpf(lo, hi, t)
		gain[i] = sin(PI * t) * (0.5 + 0.5 * sin(TAU * stutter * float(i) / RATE_FX)) * 0.4
	_add_band_noise(buf, RATE_FX, center, 12.0, gain)
	return buf


## A drop of water falling into a pool in a cave: a plink that rises.
func _drip(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.5, RATE_FX)
	_add_click(buf, RATE_FX, 0.0, 0.002, 0.3, 3000.0)
	_add_bubble(buf, RATE_FX, 0.001, _rng.randf_range(900.0, 1500.0), 0.03, 0.8)
	# the cave answers: a quieter copy a little later
	_add_bubble(buf, RATE_FX, 0.09, _rng.randf_range(900.0, 1500.0), 0.04, 0.2)
	return buf


## The high country's thin air: long, slow swells of wind that come over the
## ridges from far off, a deep roar under them, and near-silence between,
## with only a faint hush in the few trees. Over 7,000 feet it stands in for
## most of the Valley's breeze (Sound bed_targets).
func _amb_high(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	return _loop(40.0, 4.0, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var n := buf.size()
		var gust := _gusts(n, rate, 9.0, 0.05)
		_add_breeze(buf, rate, gust, 0.28, 0.035, 420.0, 700.0)
		# far off on the ridges: a low roar that swells a beat ahead of the gust here
		var center := PackedFloat32Array()
		var gain := PackedFloat32Array()
		center.resize(n)
		gain.resize(n)
		var ahead := int(1.5 * rate)
		for i in n:
			var g := gust[(i + ahead) % n]
			center[i] = 110.0 + 140.0 * g
			gain[i] = 0.02 * (0.15 + g * g)
		_add_band_noise(buf, rate, center, 2.0, gain)
		)


## A hoof on a dirt trail: a dull, hollow clop and a little grit.
func _hoof(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.16, RATE_FX)
	var f := _rng.randf_range(260.0, 340.0)
	_add_ping(buf, RATE_FX, 0.0, [[f, 1.0], [f * 2.6, 0.35], [f * 0.5, 0.5]], 0.018, 0.7)
	_add_click(buf, RATE_FX, 0.0, 0.006, 0.5, 2200.0)
	_add_noise(buf, RATE_FX, 0.15, 1200.0, 200.0, int(0.01 * RATE_FX), int(0.06 * RATE_FX))
	_envelope(buf, 0.002, RATE_FX)
	return buf


## The bell on a pack string's lead mule: a small, dull brass clank.
func _pack_bell(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.9, RATE_FX)
	var f := 820.0
	_add_ping(buf, RATE_FX, 0.0, [[f, 1.0], [f * 2.21, 0.6], [f * 3.37, 0.3], [f * 4.9, 0.12]], 0.12, 0.5)
	_add_ping(buf, RATE_FX, 0.11, [[f, 0.7], [f * 2.21, 0.4], [f * 3.37, 0.2]], 0.1, 0.3)
	_add_click(buf, RATE_FX, 0.0, 0.004, 0.3, 3000.0)
	return buf


## Snow sliding off a loaded branch: a soft whump into the drift and a
## powdery sift after it.
func _snow_slump(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.1, RATE_FX)
	_add_noise(buf, RATE_FX, 0.25, 1800.0, 300.0, 0, int(0.25 * RATE_FX))
	var at := _rng.randf_range(0.18, 0.28)
	_add_ping(buf, RATE_FX, at, [[_rng.randf_range(55.0, 70.0), 1.0]], 0.05, 0.8)
	_add_noise(buf, RATE_FX, 0.6, 380.0, 40.0, int(at * RATE_FX), int((at + 0.12) * RATE_FX))
	var tail := PackedFloat32Array()
	tail.resize(buf.size())
	_add_noise(tail, RATE_FX, 0.12, 2400.0, 700.0, int((at + 0.05) * RATE_FX))
	for i in buf.size():
		var t := float(i) / RATE_FX - at
		buf[i] += tail[i] * (exp(-t / 0.25) if t > 0.0 else 0.0)
	_distance(buf, RATE_FX, 2200.0)
	return buf


# ------------------------------------------------------------------ slackline feel

## Webbing stretching and settling under a body: a stick-slip squeal (a tone
## that jitters as the strap grabs and lets go) over a soft rub of noise.
func _slack_creak(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var dur := _rng.randf_range(0.38, 0.55)
	var buf := _buf(dur, RATE_FX)
	var f0 := _rng.randf_range(150.0, 230.0)
	var phase := 0.0
	var jitter := 0.0
	for i in buf.size():
		var t := float(i) / buf.size()
		if i % 220 == 0:
			jitter = _rng.randf_range(-0.12, 0.12)
		var freq := lerpf(f0, f0 * 1.35, t) * (1.0 + jitter)
		phase += TAU * freq / RATE_FX
		var env := sin(PI * t) * (0.6 + 0.4 * sin(t * 37.0))
		var saw := fmod(phase / TAU, 1.0) * 2.0 - 1.0
		buf[i] += (saw * 0.5 + sin(phase * 3.0) * 0.25) * env * 0.35
	_add_noise(buf, RATE_FX, 0.04, 1400.0, 200.0)
	_envelope(buf, 0.03, RATE_FX)
	return buf


## The webbing humming under load: a low drone with a slow flutter, seamless.
## The screen raises its volume and pitch with the lean.
func _slack_hum(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	return _loop(4.0, 0.5, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		for i in buf.size():
			var t := float(i) / rate
			var flutter := 1.0 + 0.04 * sin(TAU * 5.0 * t)
			buf[i] += (sin(TAU * 98.0 * t) * 0.5 + sin(TAU * 196.0 * flutter * t) * 0.3 + sin(TAU * 294.0 * t) * 0.12) * (0.8 + 0.2 * sin(TAU * 0.5 * t))
		_add_noise(buf, rate, 0.015, 500.0, 60.0)
		)


## Wind high in the pines over the clearing: slow swells with a needly hiss.
func _slack_pines(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	return _loop(24.0, 2.5, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var gust := _gusts(buf.size(), rate, 4.0, 0.2)
		_add_breeze(buf, rate, gust, 0.5, 0.09, 900.0, 1300.0)
		_add_leaves(buf, rate, gust, 0.3, 0.02)
		)


## A foot set down on webbing: a dull pat and the strap taking the weight.
func _slack_step(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.3, RATE_FX)
	_add_ping(buf, RATE_FX, 0.0, [[96.0 * _rng.randf_range(0.92, 1.1), 1.0], [192.0, 0.4]], 0.05, 0.9)
	_add_click(buf, RATE_FX, 0.0, 0.01, 0.35, 900.0)
	_add_ping(buf, RATE_FX, 0.01, [[232.0, 0.5], [350.0, 0.2]], 0.06, 0.18)
	return buf


## A breath in through the nose and a long breath out.
func _slack_breath(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.1, RATE_FX)
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(buf.size())
	gain.resize(buf.size())
	for i in buf.size():
		var t := float(i) / buf.size()
		var inhale := sin(PI * clampf(t / 0.35, 0.0, 1.0)) if t < 0.35 else 0.0
		var exhale := sin(PI * clampf((t - 0.4) / 0.6, 0.0, 1.0)) if t >= 0.4 else 0.0
		center[i] = 1300.0 if t < 0.35 else 800.0
		gain[i] = inhale * 0.18 + exhale * 0.3
	_add_band_noise(buf, RATE_FX, center, 0.8, gain)
	return buf


## The ratchet cranking the webbing tight: clicks that slow as the tension
## rises, with the steel ringing a little.
func _slack_ratchet(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.9, RATE_FX)
	var at := 0.02
	var gap := 0.07
	for k in 8:
		_add_click(buf, RATE_FX, at, 0.006, 0.9, 5200.0)
		_add_ping(buf, RATE_FX, at, [[1900.0, 0.5], [3100.0, 0.25]], 0.008, 0.35)
		at += gap
		gap *= 1.16
	_add_ping(buf, RATE_FX, at, [[110.0, 1.0], [220.0, 0.4]], 0.08, 0.7)
	return buf


## Landing in the dirt off the line: a body thump, a scuff of dust, and the
## webbing swinging back.
func _slack_thud(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.6, RATE_FX)
	_add_ping(buf, RATE_FX, 0.0, [[58.0, 1.0], [96.0, 0.5]], 0.07, 1.0)
	_add_noise(buf, RATE_FX, 0.2, 700.0, 80.0, 0, int(0.18 * RATE_FX))
	_add_click(buf, RATE_FX, 0.0, 0.015, 0.6, 1200.0)
	_add_ping(buf, RATE_FX, 0.12, [[73.0, 0.6], [146.0, 0.3]], 0.1, 0.5)
	return buf


## Catching yourself at the edge: a sharp breath in, the webbing groaning back.
func _slack_save(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.55, RATE_FX)
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(buf.size())
	gain.resize(buf.size())
	for i in buf.size():
		var t := float(i) / buf.size()
		center[i] = lerpf(1800.0, 700.0, t)
		gain[i] = sin(PI * minf(t * 1.8, 1.0)) * 0.3 * (1.0 - t)
	_add_band_noise(buf, RATE_FX, center, 0.9, gain)
	_add_tone(buf, RATE_FX, 0.04, 0.4, 190.0, 125.0, 0.22, 0.6)
	return buf


## A trick stuck: a firm pat on the line and a bright little ring.
func _slack_stick(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.5, RATE_FX)
	_add_ping(buf, RATE_FX, 0.0, [[104.0, 1.0], [208.0, 0.4]], 0.06, 0.8)
	_add_click(buf, RATE_FX, 0.0, 0.008, 0.4, 1600.0)
	_add_ping(buf, RATE_FX, 0.03, [[880.0, 0.5], [1320.0, 0.3], [1760.0, 0.15]], 0.12, 0.35)
	return buf


# ------------------------------------------------------------------ water you make

## A fly or sinker dropping onto still water: a thin line hiss as it flies,
## then a small hollow "bloop" with a ring of bubbles.
func _plop(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.7, RATE_FX)
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(buf.size())
	gain.resize(buf.size())
	var fly := int(0.22 * RATE_FX)
	for i in buf.size():
		var t := float(i) / fly
		center[i] = lerpf(3200.0, 1400.0, clampf(t, 0.0, 1.0))
		gain[i] = sin(PI * clampf(t, 0.0, 1.0)) * 0.16 if i < fly else 0.0
	_add_band_noise(buf, RATE_FX, center, 1.6, gain)
	var land := 0.24
	_add_bubble(buf, RATE_FX, land, _rng.randf_range(300.0, 380.0), 0.035, 0.7)
	_add_noise(buf, RATE_FX, 0.12, 3000.0, 700.0, int(land * RATE_FX), int((land + 0.05) * RATE_FX))
	var t := land + 0.05
	while t < land + 0.3:
		_add_bubble(buf, RATE_FX, t, _rng.randf_range(700.0, 1500.0), 0.008, 0.1 * (1.0 - (t - land) / 0.35))
		t += _rng.randf_range(0.02, 0.05)
	_envelope(buf, 0.002, RATE_FX)
	return buf


## Water thrown up and falling back: a deep thump, a burst of spray, then
## droplets pattering down.
func _splash(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.9, RATE_FX)
	_add_bubble(buf, RATE_FX, 0.0, _rng.randf_range(150.0, 190.0), 0.05, 0.8)
	_add_noise(buf, RATE_FX, 0.35, 4500.0, 600.0, 0, int(0.1 * RATE_FX))
	_add_noise(buf, RATE_FX, 0.12, 2800.0, 500.0, int(0.1 * RATE_FX), int(0.3 * RATE_FX))
	var t := 0.05
	while t < 0.75:
		var f := _rng.randf_range(500.0, 1900.0)
		_add_bubble(buf, RATE_FX, t, f, _rng.randf_range(0.004, 0.012), 0.2 * (1.0 - t / 0.85))
		t += _rng.randf_range(0.015, 0.06)
	_envelope(buf, 0.002, RATE_FX)
	return buf


## Two stones set one on the other: a dry, short clack and a duller settle.
func _cairn(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.4, RATE_FX)
	_add_click(buf, RATE_FX, 0.0, 0.004, 0.9, 5000.0)
	_add_ping(buf, RATE_FX, 0.0, [[1150.0, 1.0], [2300.0, 0.4]], 0.03, 0.4)
	_add_click(buf, RATE_FX, 0.16, 0.004, 0.6, 3500.0)
	_add_ping(buf, RATE_FX, 0.16, [[820.0, 1.0], [1640.0, 0.3]], 0.025, 0.3)
	_envelope(buf, 0.001, RATE_FX)
	return buf


# ------------------------------------------------------------------ quiet moments

## One puff of band-passed air from [param at]: the band slides [param f0] to
## [param f1] Hz, rising fast and dying away.
func _add_puff(buf: PackedFloat32Array, rate: int, at: float, dur: float, f0: float, f1: float, q: float, amp: float) -> void:
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(buf.size())
	gain.resize(buf.size())
	var start := int(at * rate)
	var n := int(dur * rate)
	for i in buf.size():
		var t := clampf(float(i - start) / n, 0.0, 1.0)
		center[i] = lerpf(f0, f1, t)
		gain[i] = minf(t * 10.0, 1.0) * pow(1.0 - t, 1.6) * amp if i >= start and i < start + n else 0.0
	_add_band_noise(buf, rate, center, q, gain)


## A black bear blowing through its nose and mouth: two deep "whuffs", the
## second shorter, each with a low chesty grunt under the air, and a soft
## clack of the jaw after.
func _bear_huff(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.95, RATE_FX)
	var f := _rng.randf_range(85.0, 105.0)
	var at := 0.0
	for k in 2:
		var dur := 0.3 if k == 0 else 0.22
		_add_puff(buf, RATE_FX, at, dur, 520.0, 240.0, 1.8, 0.7)
		_add_voice(buf, RATE_FX, at, dur * 0.8, f * 1.2, f * 0.75, 0.3, [[1.0, 1.0], [2.0, 0.5], [3.0, 0.25]], 28.0, 0.5, 0.2)
		at += _rng.randf_range(0.36, 0.44)
	_add_click(buf, RATE_FX, at + 0.02, 0.008, 0.18, 1500.0)
	_distance(buf, RATE_FX, 3000.0)
	return buf


## A mule deer's alarm blow: a short hard snort through the nose, sometimes
## twice.
func _deer_snort(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.6, RATE_FX)
	_add_puff(buf, RATE_FX, 0.0, 0.18, 1500.0, 800.0, 2.0, 0.8)
	_add_voice(buf, RATE_FX, 0.0, 0.09, 320.0, 220.0, 0.12, [[1.0, 1.0], [2.0, 0.6]], 45.0, 0.8, 0.3)
	if _rng.randf() < 0.6:
		_add_puff(buf, RATE_FX, 0.26, 0.12, 1300.0, 850.0, 2.0, 0.45)
	return buf


## A small bird plunging in: a light "plip", a little spray and two or three
## drops falling back.
func _bird_dive(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.55, RATE_FX)
	_add_bubble(buf, RATE_FX, 0.0, _rng.randf_range(480.0, 600.0), 0.022, 0.8)
	_add_noise(buf, RATE_FX, 0.16, 4200.0, 1200.0, 0, int(0.06 * RATE_FX))
	var t := 0.06
	while t < 0.4:
		_add_bubble(buf, RATE_FX, t, _rng.randf_range(900.0, 2100.0), 0.007, 0.18 * (1.0 - t / 0.5))
		t += _rng.randf_range(0.03, 0.09)
	_envelope(buf, 0.002, RATE_FX)
	return buf


## Voices in a busy room, heard as one low murmur: five people talking in
## phrases with gaps between, no words and no steady wash under them.
func _amb_murmur(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	return _loop(38.0, 3.0, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var seconds := float(buf.size()) / rate
		for talker: Array in [[105.0, 0.9], [125.0, 0.7], [190.0, 0.75], [215.0, 0.6], [150.0, 0.5]]:
			var t := _rng.randf_range(0.0, 3.0)
			while t < seconds - 0.5:
				var phrase := _rng.randf_range(0.8, 2.6)
				_add_babble(buf, rate, t, phrase, float(talker[0]) * _rng.randf_range(0.9, 1.1), 0.16 * float(talker[1]))
				t += phrase + _rng.randf_range(0.8, 4.5)
		_distance(buf, rate, 1300.0)
		)


## A hand meeting a volleyball: a hollow leather "pock".
func _ball_hit(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.25, RATE_FX)
	var f := _rng.randf_range(170.0, 220.0)
	_add_click(buf, RATE_FX, 0.0, 0.006, 0.8, 2600.0)
	_add_ping(buf, RATE_FX, 0.0, [[f, 1.0], [f * 2.4, 0.4], [f * 3.9, 0.15]], 0.028, 0.7)
	return buf


## A flying disc slapped into two hands.
func _disc_catch(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.22, RATE_FX)
	_add_click(buf, RATE_FX, 0.0, 0.005, 0.9, 4200.0)
	_add_ping(buf, RATE_FX, 0.0, [[620.0, 1.0], [1380.0, 0.35]], 0.016, 0.35)
	_add_click(buf, RATE_FX, 0.035, 0.004, 0.3, 2400.0)
	return buf


## A tent going up: the fly shaken out twice, then three stakes tapped in.
func _tent_pitch(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(2.0, RATE_FX)
	for flap: Array in [[0.0, 0.32], [0.45, 0.26]]:
		_add_puff(buf, RATE_FX, flap[0], flap[1], 700.0, 300.0, 1.1, 0.55)
		for k in 5:
			_add_click(buf, RATE_FX, float(flap[0]) + k * 0.035, 0.008, 0.16 * (1.0 - k / 6.0), 1800.0)
	var t := 1.05
	for k in 3:
		_add_click(buf, RATE_FX, t, 0.005, 0.6, 3200.0)
		_add_ping(buf, RATE_FX, t, [[_rng.randf_range(820.0, 900.0), 1.0], [2210.0, 0.3]], 0.03, 0.4)
		t += _rng.randf_range(0.24, 0.3)
	return buf


## A pot coming to the boil: bubbles bursting thick and fast, and the lid
## chattering once.
func _pot_boil(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.8, RATE_FX)
	var t := 0.0
	while t < 1.6:
		var swell := sin(PI * t / 1.7)
		_add_bubble(buf, RATE_FX, t, _rng.randf_range(220.0, 640.0), 0.014, 0.35 * swell + 0.05)
		t += _rng.randf_range(0.012, 0.055)
	for k in 3:
		_add_ping(buf, RATE_FX, 1.0 + k * 0.07, [[2100.0, 1.0], [3150.0, 0.35]], 0.018, 0.12)
	_envelope(buf, 0.002, RATE_FX)
	return buf


# ------------------------------------------------------------------ on the river

## One pull of a paddle: the blade slipping in, water folding round it as it's
## drawn back, and a few drops off it as it lifts out.
func _paddle(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.75, RATE_FX)
	_add_bubble(buf, RATE_FX, 0.01, _rng.randf_range(210.0, 260.0), 0.03, 0.42)
	_add_puff(buf, RATE_FX, 0.0, 0.07, 1500.0, 700.0, 1.2, 0.3)
	_add_puff(buf, RATE_FX, 0.05, _rng.randf_range(0.3, 0.38), _rng.randf_range(380.0, 460.0), _rng.randf_range(760.0, 900.0), 1.7, 0.55)
	var t := 0.08
	while t < 0.36:
		var f := _rng.randf_range(300.0, 900.0)
		_add_bubble(buf, RATE_FX, t, f, lerpf(0.016, 0.006, (f - 300.0) / 600.0), _rng.randf_range(0.05, 0.13))
		t += _rng.randf_range(0.02, 0.05)
	t = 0.42
	for k in _rng.randi_range(3, 5):
		_add_bubble(buf, RATE_FX, t, _rng.randf_range(900.0, 1700.0), 0.007, 0.13 * (1.0 - k * 0.15))
		t += _rng.randf_range(0.035, 0.08)
	return buf


## A raft's tube against a rock or a log: a soft, hollow thump that gives and
## comes back, and a short squeak of wet rubber.
func _raft_bump(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.6, RATE_FX)
	var f := _rng.randf_range(92.0, 112.0)
	_add_click(buf, RATE_FX, 0.0, 0.012, 0.35, 900.0)
	_add_tone(buf, RATE_FX, 0.0, 0.3, f * 1.5, f, 0.9, 0.25)
	_add_ping(buf, RATE_FX, 0.004, [[f * 2.1, 1.0], [f * 3.3, 0.4]], 0.035, 0.4)
	_add_voice(buf, RATE_FX, 0.07, _rng.randf_range(0.1, 0.14), _rng.randf_range(430.0, 520.0), _rng.randf_range(620.0, 740.0), 0.12,
		[[1.0, 1.0], [2.0, 0.5], [3.0, 0.3]], 62.0, 0.6, 0.05)
	_add_puff(buf, RATE_FX, 0.05, 0.3, 600.0, 300.0, 1.3, 0.22)
	return buf


## A rubber floor sliding up a beach: sand and small gravel rubbing past under
## it, slower and slower, then still.
func _raft_scrape(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var dur := _rng.randf_range(0.8, 0.95)
	var buf := _buf(dur, RATE_FX)
	var center := PackedFloat32Array()
	var gain := PackedFloat32Array()
	center.resize(buf.size())
	gain.resize(buf.size())
	var rough := _wander(buf.size(), RATE_FX, 0.05, 0.45, 1.0)
	for i in buf.size():
		var t := float(i) / buf.size()
		center[i] = lerpf(1500.0, 800.0, t)
		gain[i] = 0.3 * minf(t * 9.0, 1.0) * pow(1.0 - t, 1.2) * rough[i]
	_add_band_noise(buf, RATE_FX, center, 0.8, gain)
	var at := 0.03
	while at < dur - 0.12:
		var slow := at / dur
		_add_grain(buf, RATE_FX, at, _rng.randf_range(0.004, 0.012), _rng.randf_range(1400.0, 3200.0), 0.5 * (1.0 - slow))
		at += _rng.randf_range(0.004, 0.02) * (1.0 + slow * 3.0)
	_add_tone(buf, RATE_FX, 0.02, dur * 0.7, 130.0, 84.0, 0.16)
	return buf


## A throw rope: the bag slung out, the line hissing off its coils, and the
## far end slapping down on the water.
func _rope_throw(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.05, RATE_FX)
	_add_puff(buf, RATE_FX, 0.0, 0.26, 500.0, 1500.0, 1.4, 0.55)
	var t := 0.12
	while t < 0.62:
		var way := (t - 0.12) / 0.5
		_add_grain(buf, RATE_FX, t, 0.014, lerpf(2100.0, 3200.0, way), 0.32 * (1.0 - way * 0.5))
		t += _rng.randf_range(0.016, 0.028)
	_add_click(buf, RATE_FX, 0.68, 0.006, 0.45, 3200.0)
	_add_bubble(buf, RATE_FX, 0.685, _rng.randf_range(300.0, 360.0), 0.026, 0.4)
	t = 0.72
	while t < 0.95:
		_add_bubble(buf, RATE_FX, t, _rng.randf_range(700.0, 1500.0), 0.007, 0.16 * (1.0 - (t - 0.72) / 0.28))
		t += _rng.randf_range(0.018, 0.045)
	return buf


## A conductor's punch through stiff card: the jaws closing, the bite, and the
## spring letting them open again.
func _card_punch(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(0.3, RATE_FX)
	_add_click(buf, RATE_FX, 0.0, 0.004, 0.3, 3600.0)
	_add_click(buf, RATE_FX, 0.045, 0.008, 1.0, 4200.0)
	_add_ping(buf, RATE_FX, 0.045, [[940.0, 1.0], [2350.0, 0.5], [3870.0, 0.25]], 0.014, 0.5)
	_add_grain(buf, RATE_FX, 0.048, 0.03, 2300.0, 0.5)
	_add_click(buf, RATE_FX, 0.15, 0.004, 0.4, 5000.0)
	_add_ping(buf, RATE_FX, 0.15, [[1480.0, 1.0], [3100.0, 0.4]], 0.02, 0.18)
	return buf


## A belted kingfisher: a long dry rattle, thrown out all along the river.
func _call_kingfisher(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	var buf := _buf(1.9, RATE_FX)
	var f := _rng.randf_range(3300.0, 3700.0)
	var at := 0.03
	var long := _rng.randf_range(1.3, 1.6)
	while at < long:
		var way := at / long
		var swell := sin(PI * clampf(way * 0.9 + 0.08, 0.0, 1.0))
		_add_voice(buf, RATE_FX, at, 0.024, f * 1.16, f * 0.84, 0.32 * swell * _rng.randf_range(0.75, 1.0),
			[[1.0, 1.0], [1.52, 0.45], [2.0, 0.2]], 0.0, 0.0, 0.16)
		at += lerpf(0.038, 0.047, way) * _rng.randf_range(0.92, 1.08)
	_distance(buf, RATE_FX, 5200.0)
	return buf


## What you hear with your ear a foot off the water: the river's low rush kept
## well down, slaps and gurgles where it turns under the tubes, and long quiet
## stretches in between. Nothing in it comes round evenly.
func _raft_water(seed_value: int) -> PackedFloat32Array:
	_rng.seed = seed_value
	return _loop(15.0, 1.5, RATE_BED, func(buf: PackedFloat32Array, rate: int) -> void:
		var n := buf.size()
		var flow := _wander(n, rate, 1.9, 0.55, 1.0)
		var rush := _noise(n, rate, 260.0, 60.0)
		for i in n:
			buf[i] += rush[i] * 0.09 * flow[i]
		var seconds := float(n) / rate
		var t := 0.2
		while t < seconds - 0.8:
			# a slap under the tube, then the water running out along it
			_add_lap(buf, rate, t, _rng.randf_range(0.45, 0.9))
			_add_bubble(buf, rate, t, _rng.randf_range(150.0, 220.0), 0.03, _rng.randf_range(0.1, 0.22))
			var run := t + 0.2
			for k in _rng.randi_range(3, 8):
				_add_bubble(buf, rate, run, _rng.randf_range(280.0, 950.0), _rng.randf_range(0.006, 0.016), _rng.randf_range(0.04, 0.11))
				run += _rng.randf_range(0.02, 0.09)
			t += _rng.randf_range(0.55, 1.9)
		)
