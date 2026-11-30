extends "res://tools/hubs/lyell_art.gd"
## Upper Long Meadow pixel art, in the Tuolumne look (the granite massifs of
## vogelsang_art.gd, the steel signs of lyell_art.gd), seen from the John
## Muir Trail between Cathedral Pass and Sunrise High Sierra Camp:
##  - Tresidder Peak (10,600 ft) on the west, a broad, blocky summit over
##    the pass;
##  - Columbia Finger (about 10,320 ft) south of it, the slim leaning spike
##    every hiker on this stretch looks up at;
##  - Echo Peaks (about 11,000 ft) to the north-east, a cluster of fluted
##    granite teeth;
##  - Matthes Crest beyond Echo Lake to the east, the long, thin serrated
##    fin of granite, a mile and a half of knife edge;
##  - the steel trail sign on the south side of Cathedral Pass.
## Written to assets/sprites/long_meadow/ at 16px scale;
## tools/hubs/rebuild_wilderness.sh moves them onto the 32px grid.

const LM_OUT := "res://assets/sprites/long_meadow/"
## Each peak: [width, height, how far its solid base reaches back from the
## sprite's foot, in px] (the builder lays CLIFF under them).
const LM_PEAKS := {
	"tresidder_peak": Vector3i(380, 250, 90),
	"columbia_finger": Vector3i(240, 300, 70),
	"echo_peaks": Vector3i(420, 270, 90),
	"matthes_crest": Vector3i(560, 190, 60),
}


func save_long_meadow() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LM_OUT))
	_lm_write(tresidder_peak(), "tresidder_peak")
	_lm_write(columbia_finger(), "columbia_finger")
	_lm_write(echo_peaks(), "echo_peaks")
	_lm_write(matthes_crest(), "matthes_crest")
	_lm_write(pass_sign(), "pass_sign")


func _lm_write(im: Image, sprite_name: String) -> void:
	im.save_png(ProjectSettings.globalize_path(LM_OUT + sprite_name + ".png"))


## Tresidder Peak: a broad, blocky summit of granodiorite with a lower
## north shoulder toward Cathedral Pass.
func tresidder_peak() -> Image:
	var size: Vector3i = LM_PEAKS.tresidder_peak
	var towers := [
		[290.0, 70.0, 110.0, 0.3, 0.5, 0.3, 1.2],      # the north shoulder over the pass
		[175.0, 14.0, 165.0, 0.4, 0.42, 0.28, 1.3, 0.12], # the summit block, flat-topped
		[70.0, 90.0, 90.0, 0.3, 0.45, 0.3, 1.2],       # the south ridge toward the Finger
	]
	return _massif(size.x, size.y, 1940, towers, 0.4, 6, 36)


## Columbia Finger: a slim spike leaning a little south on a broad
## shoulder, the spike itself only a few pitches of climbing.
func columbia_finger() -> Image:
	var size: Vector3i = LM_PEAKS.columbia_finger
	var towers := [
		[120.0, 150.0, 115.0, 0.35, 0.45, 0.35, 1.3, 0.06], # the shoulder
		[132.0, 6.0, 34.0, 0.45, 0.35, 0.35, 0.8, 0.03],    # the finger
		[60.0, 190.0, 60.0, 0.3, 0.45, 0.3, 1.2],           # the west buttress
	]
	return _massif(size.x, size.y, 1941, towers, 0.25, 10, 34)


## Echo Peaks: a cluster of fluted granite teeth over the Echo Lake basin.
func echo_peaks() -> Image:
	var size: Vector3i = LM_PEAKS.echo_peaks
	var towers := [
		[210.0, 100.0, 205.0, 0.35, 0.4, 0.4, 1.3, 0.08], # the broad face under the teeth
		[150.0, 10.0, 90.0, 0.42, 0.4, 0.04, 0.9],         # the highest tooth
		[235.0, 34.0, 80.0, 0.42, 0.4, 0.04, 0.9],
		[95.0, 60.0, 70.0, 0.4, 0.42, 0.05, 0.95],
		[315.0, 56.0, 85.0, 0.4, 0.42, 0.05, 0.95],
		[195.0, 48.0, 30.0, 0.45, 0.4, 0.05, 0.8],         # a thin spire between
	]
	return _massif(size.x, size.y, 1942, towers, 0.5, 4, 40)


## Matthes Crest: a long, thin fin, one serration after another along a
## knife edge, low for its length.
func matthes_crest() -> Image:
	var size: Vector3i = LM_PEAKS.matthes_crest
	var towers := []
	var x := 30.0
	var i := 0
	while x < 530.0:
		var top := 10.0 + K.hash2(i, 1, 1943) * 34.0 + absf(x - 230.0) * 0.12
		towers.append([x, top, 26.0 + K.hash2(i, 2, 1943) * 14.0, 0.45, 0.4, 0.04, 0.9])
		x += 22.0 + K.hash2(i, 3, 1943) * 24.0
		i += 1
	towers.append([280.0, 78.0, 278.0, 0.35, 0.4, 0.55, 1.2, 0.03]) # the blade's wall, over the teeth's feet
	return _massif(size.x, size.y, 1943, towers, 0.45, 6, 30)


## The steel sign on the south side of Cathedral Pass.
func pass_sign() -> Image:
	return _steel([["CATHEDRAL PASS", 3, -1], ["TUOLUMNE MDWS 4.5", 11, -1], ["SUNRISE CAMP 3.4", 19, 1], ["JOHN MUIR TRAIL", 27, 1]])
