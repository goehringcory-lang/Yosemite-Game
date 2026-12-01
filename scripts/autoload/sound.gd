extends Node
## Plays the game's sounds (autoload "Sound"). The sounds themselves are made
## by tools/audio/build_sounds.gd into assets/audio/.
##
##   Sound.play("climb_clip")           a one-shot on the Effects bus
##   Sound.play("step_dirt")            picks step_dirt_1, _2 or _3
##   Sound.set_ambience("world")        the ambience beds follow the world
##
## Three buses, each with a volume on the pause menu's Settings page: Master,
## Effects (one-shots) and Ambience (the beds, and the campfires and
## waterfalls placed in the world by SoundEmitter).
##
## Music (tools/audio/build_music.gd) plays the way it does in Stardew
## Valley: a piece for the time of day now and then (first light, the
## season's morning and afternoon pieces, the evening, the night), with the
## ambience on its own in between. It rests in the rain and on the wall, comes
## in softer indoors, and fades out when the time of day or the season calls
## for a different piece. The title screen's theme loops.
##
## The beds are four loops (birds by day, crickets at night, wind, rain) that
## fade up and down together. In "world" mode their mix follows the hour, the
## season, the weather, the region (quiet indoors, windy up high), and the
## climbing screen.
##
## Over the beds, wildlife calls now and then from somewhere off to one side
## (call_choices): chickadees, jays, robins and woodpeckers by day, a dawn
## chorus at first light, owls, coyotes and spring frogs at night, ravens and
## swifts on the wall, and thunder on a stormy day. Each is a one-shot with
## two takes, panned and pitched a little differently every time, so the
## soundscape never comes round on a loop you can learn.

## Sent as a wildlife call (not thunder) starts playing, with its sound id
## ("call_pika"): FieldLog logs what you heard if you were standing still.
signal call_played(id: String)

const DIR := "res://assets/audio/"
const BUS_EFFECTS := &"Effects"
const BUS_AMBIENCE := &"Ambience"
const BUS_MUSIC := &"Music"
## The day's piece for each season (GameClock.Season order), and the night's.
const SEASON_MUSIC := ["music_spring", "music_summer", "music_fall", "music_winter"]
## Each season's afternoon piece (from AFTERNOON_FROM), so a day isn't one tune.
const SEASON_MUSIC_AFTERNOON := ["music_spring_b", "music_summer_b", "music_fall_b", "music_winter_b"]
const AFTERNOON_FROM := 13
## First light's piece until this hour, and the evening's from EVENING_FROM.
const DAWN_MUSIC := "music_dawn"
const DAWN_UNTIL := 9
const DUSK_MUSIC := "music_dusk"
const EVENING_FROM := 17
const NIGHT_MUSIC := "music_night"
const TITLE_MUSIC := "music_title"
## The Guardian's theme (tools/audio/build_music.gd): the opening's quiet
## setting, and the full one for the looking-glass and the credits.
const ARRIVAL_MUSIC := "music_arrival"
const GUARDIAN_MUSIC := "music_guardian"
## Pieces built as seamless loops.
const LOOPED := [TITLE_MUSIC, GUARDIAN_MUSIC]
## Seconds of quiet between one piece and the next, at random in this range.
const MUSIC_REST := Vector2(30.0, 75.0)
## Seconds to wait before the first piece, and after a change of piece.
const MUSIC_START := 2.5
## Seconds to fade a piece out when it no longer fits.
const MUSIC_FADE := 2.5
## The music sits this far under its volume setting, so at the same
## setting as the ambience it leaves room for the birds, the water and your
## own footsteps (the pieces are mastered hot, peaking at -2 dB, about 15 dB
## over the ambience beds).
const MUSIC_TRIM_DB := -5.0
## Music level indoors, against 1 outside.
const MUSIC_INDOORS := 0.55
## The night piece plays from this hour until morning.
const NIGHT_FROM := 20
const NIGHT_UNTIL := 6
## Sounds that come in numbered takes (name_1, name_2, ...).
const VARIANTS := {"step_dirt": 3, "step_snow": 3, "step_wood": 3, "step_wet": 3, "climb_move": 3,
	"step_rock": 3, "step_grass": 3, "step_gravel": 3, "step_paved": 3, "step_splash": 3,
	"call_chickadee": 2, "call_jay": 2, "call_robin": 2, "call_warbler": 2, "call_woodpecker": 2,
	"call_raven": 2, "call_owl": 2, "call_frogs": 2, "call_swift": 2, "call_coyote": 2, "thunder": 2,
	"call_nutcracker": 2, "call_pika": 2, "call_canyon_wren": 2, "call_marmot": 2, "call_toad": 2}
## Seconds between wildlife calls, at random in this range (a dawn chorus
## comes faster, night calls slower), and how far to the side they come from
## (pixels from the middle of the view, so they pan left or right).
const CALL_GAP := Vector2(4.0, 11.0)
const CALL_SPREAD := Vector2(160.0, 520.0)
## Rain this hard brings thunder now and then.
const THUNDER_RAIN := 0.75
const CALL_VOICES := 3
const BEDS := ["amb_day", "amb_night", "amb_wind", "amb_rain"]
## Seconds for a bed to fade most of the way to its new level.
const BED_FADE := 1.5
## The beds by how high you are (Climate.zone): how loud the birds by day
## and the crickets at night are against the Valley floor's, and how much
## the wind is up. Above the oaks the wind is always about, and up in the
## high country it's mostly wind.
const ZONE_BIRDS := {"foothill": 1.0, "valley": 1.0, "montane": 0.85, "subalpine": 0.6}
const ZONE_CRICKETS := {"foothill": 1.0, "valley": 1.0, "montane": 0.6, "subalpine": 0.3}
const ZONE_WIND := {"foothill": 0.0, "valley": 0.0, "montane": 0.25, "subalpine": 0.4}
## Areas with canyon walls close by, where the canyon wren's falling song
## carries (it sings round the Valley's talus too, less often).
## Where pikas and marmots live in the high country, so their calls come
## from the talus they really live in (not the rim's fir forest), and where
## Yosemite toads trill over the snowmelt meadows in early summer.
const PIKA_PLACES := ["tuolumne_meadows", "cathedral_lakes", "vogelsang", "donohue_pass", "gaylor_lakes", "mono_pass",
	"tioga_pass", "may_lake", "ten_lakes", "lyell_canyon", "clouds_rest", "sunrise_camp"]
const TOAD_PLACES := ["tuolumne_meadows", "lyell_canyon", "tioga_pass", "gaylor_lakes", "sunrise_camp", "vogelsang"]
const CANYON_WREN_PLACES := ["hetch_hetchy", "el_portal", "tunnel_view", "bridalveil_fall", "mirror_lake", "tenaya_canyon", "snow_creek"]
const POOL_SIZE := 10
## Seconds a fire, fall or river you've just left (by a door, a trip or a
## night's sleep) takes to fade out, instead of stopping dead (let_go).
const TAIL_FADE := 0.6
## Quieter than this where you stood, it just stops.
const TAIL_QUIET := 0.02

var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _beds: Dictionary = {}
var _mode := ""
var _streams: Dictionary = {}
var _music: AudioStreamPlayer
var _score := ""
## The piece playing (or due next), and the seconds until it starts.
var _music_id := ""
var _music_wait := MUSIC_START
var _calls: Array[AudioStreamPlayer2D] = []
var _next_call := 0
var _call_wait := 2.0
## The last call played, so the same bird doesn't answer itself.
var _last_call := ""
## Copies of the place sounds left behind, fading out: [player, fade per second].
var _tails: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in [BUS_EFFECTS, BUS_AMBIENCE, BUS_MUSIC]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, &"Master")
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = BUS_EFFECTS
		add_child(player)
		_pool.append(player)
	for bed: String in BEDS:
		var player := AudioStreamPlayer.new()
		player.bus = BUS_AMBIENCE
		player.stream = loop_stream(bed)
		player.volume_linear = 0.0
		add_child(player)
		_beds[bed] = player
	for i in CALL_VOICES:
		var call := AudioStreamPlayer2D.new()
		call.bus = BUS_AMBIENCE
		# Calls are heard from wherever they're placed: they pan, but they don't
		# fade out the way a campfire does when you walk away.
		call.max_distance = 4000.0
		call.attenuation = 0.4
		call.panning_strength = 0.8
		add_child(call)
		_calls.append(call)
	_music = AudioStreamPlayer.new()
	_music.bus = BUS_MUSIC
	add_child(_music)
	_music.finished.connect(_on_music_finished)
	GameClock.day_started.connect(_on_day_started.unbind(3))
	Settings.ensure_loaded()
	apply_volumes()


func _exit_tree() -> void:
	# Let go of every stream on quit, so none is still playing at exit.
	for player: AudioStreamPlayer in _pool + _beds.values() + [_music]:
		player.stop()
		player.stream = null
	for call in _calls:
		call.stop()
		call.stream = null
	for tail: Array in _tails:
		(tail[0] as AudioStreamPlayer).stop()
		(tail[0] as AudioStreamPlayer).stream = null
	_tails.clear()
	_streams.clear()
	# The audio thread lets go of a stopped sound on its next mix; give it time
	# for one before the engine checks for leaks (40 ms wasn't always enough).
	OS.delay_msec(100)


## Sets each bus to its volume setting (0 to 10; 0 mutes it).
func apply_volumes() -> void:
	Settings.ensure_loaded()
	_set_bus(&"Master", Settings.master_volume)
	_set_bus(BUS_EFFECTS, Settings.effects_volume)
	_set_bus(BUS_AMBIENCE, Settings.ambience_volume)
	_set_bus(BUS_MUSIC, Settings.music_volume)


func _set_bus(bus: StringName, level: int) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, level <= 0)
	var trim := db_to_linear(MUSIC_TRIM_DB) if bus == BUS_MUSIC else 1.0
	AudioServer.set_bus_volume_linear(index, float(level) / Settings.MAX_VOLUME * trim)


## Plays sound [param id] once. [param volume_db] is relative to the sound's
## own level; [param jitter] varies the pitch a little each time so repeats
## don't sound stamped.
## [param pitch] sets the pitch it varies around (a speaker's voice, say).
func play(id: String, volume_db := 0.0, jitter := 0.05, pitch := 1.0) -> void:
	var stream := _stream(_pick(id))
	if stream == null:
		return
	var player: AudioStreamPlayer = null
	for i in _pool.size():
		var idx := (_next + i) % _pool.size()
		if not _pool[idx].playing:
			player = _pool[idx]
			_next = (idx + 1) % _pool.size()
			break
	if player == null:
		player = _pool[_next]
		_next = (_next + 1) % _pool.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch * (1.0 + randf_range(-jitter, jitter))
	player.play()


## The ambience to play: "world" (follows the world), "title", "climb", or ""
## for none.
func set_ambience(mode: String) -> void:
	_mode = mode


func ambience() -> String:
	return _mode


## A looping copy of sound [param id], for the beds and SoundEmitters.
func loop_stream(id: String) -> AudioStreamWAV:
	var stream := _stream(id)
	if stream == null:
		return null
	var looped := stream.duplicate() as AudioStreamWAV
	looped.loop_mode = AudioStreamWAV.LOOP_FORWARD
	looped.loop_begin = 0
	# In samples. The import compresses the data (QOA), so count by length.
	looped.loop_end = roundi(looped.get_length() * looped.mix_rate)
	return looped


## How loud the waterfalls are this season, 0 to 1: full with the late spring
## snowmelt, a whisper by fall (Yosemite Falls often dries up by late summer).
## Falls you can see set their own level from their flow (SeasonalFalls).
static func waterfall_level() -> float:
	return lerpf(0.15, 1.0, Seasons.snowmelt())


## How loud each bed should be now, by name (0 to 1).
func bed_targets() -> Dictionary:
	var targets := {"amb_day": 0.0, "amb_night": 0.0, "amb_wind": 0.0, "amb_rain": 0.0}
	var mode := _mode
	# Up on the wall you hear the wind, whatever the region below.
	if mode == "world" and get_tree().get_first_node_in_group("climb_screen"):
		mode = "climb"
	match mode:
		"title":
			targets.amb_day = 0.6
			targets.amb_wind = 0.25
		"climb":
			# The higher you are, the more it's only the wind: the valley's
			# birds and crickets fall away below you.
			var screen := get_tree().get_first_node_in_group("climb_screen")
			var exposed: float = screen.exposure() if screen and screen.has_method("exposure") else 0.5
			var day := _daylight()
			targets.amb_day = 0.4 * day * (1.0 - 0.8 * exposed)
			targets.amb_night = 0.4 * (1.0 - day) * (1.0 - 0.6 * exposed)
			targets.amb_wind = 0.55 + 0.4 * exposed
		"world":
			_world_targets(targets)
	return targets


func _world_targets(targets: Dictionary) -> void:
	var world := get_tree().get_first_node_in_group("world")
	var region: Region = world.region if world else null
	var weather := Weather.today()
	var rain := clampf(Weather.rain_now(), 0.0, 1.0)
	var winter := GameClock.season == GameClock.Season.WINTER
	if region and region.indoors:
		# Indoors you only hear the rain on the roof.
		targets.amb_rain = 0.25 * rain
		return
	var day := _daylight()
	var zone := _zone(region)
	var high := zone == "subalpine"
	# Up high there are fewer songbirds and the nights are too cold for many
	# crickets; down the canyon the nights are warm and loud.
	var birds: float = ZONE_BIRDS.get(zone, 1.0)
	var crickets: float = ZONE_CRICKETS.get(zone, 1.0)
	targets.amb_day = day * (0.4 if winter else 1.0) * birds * (1.0 - 0.7 * rain)
	# No crickets in the snow.
	var snowy := winter or Seasons.snow_cover() > 0.3
	targets.amb_night = (1.0 - day) * (0.0 if snowy else crickets) * (1.0 - 0.5 * rain)
	targets.amb_wind = clampf(0.2 + ZONE_WIND.get(zone, 0.0) + (0.3 if winter else 0.0) + 0.3 * weather.snow + (0.15 if high else 0.0) * HighCountry.storm_gloom(), 0.0, 1.0)
	targets.amb_rain = 0.8 * rain


## How high the area [param region] is (Climate.zone): "valley" off the map.
static func _zone(region: Region) -> String:
	if region == null:
		return "valley"
	return Climate.zone(region.region_id, region.hub_id)


## 1 by day, 0 at night, easing through dawn (5:30 to 7) and dusk (19:30 to 21).
func _daylight() -> float:
	var hour := GameClock.hour + GameClock.minute / 60.0
	if hour < 12.0:
		return smoothstep(5.5, 7.0, hour)
	return 1.0 - smoothstep(19.5, 21.0, hour)


## Plays [param id] in place of whatever fits now, until score("") gives
## the music back to the time of day: the story's scenes (Opening, the
## looking-glass, the credits) set their own. [param wait] is the seconds of
## quiet before it starts.
func score(id: String, wait := 0.5) -> void:
	if id == _score:
		return
	_score = id
	if id != "":
		_music_wait = wait
		if _music.playing and _music_id != id:
			_music.stop() # a scene cuts, it doesn't wait out a fade
	_music_id = ""


## The scene's piece (see score), or "".
func scored() -> String:
	return _score


## The piece that fits now, or "" for quiet.
func music_choice() -> String:
	if _score != "":
		return _score
	var mode := _mode
	if mode == "world" and get_tree().get_first_node_in_group("climb_screen"):
		return ""
	match mode:
		"title":
			return TITLE_MUSIC
		"world":
			if Weather.today().rain > 0.4:
				return ""
			if GameClock.hour >= NIGHT_FROM or GameClock.hour < NIGHT_UNTIL:
				return NIGHT_MUSIC
			if GameClock.hour < DAWN_UNTIL:
				return DAWN_MUSIC
			if GameClock.hour >= EVENING_FROM:
				return DUSK_MUSIC
			if GameClock.hour >= AFTERNOON_FROM:
				return SEASON_MUSIC_AFTERNOON[GameClock.season]
			return SEASON_MUSIC[GameClock.season]
	return ""


func _music_level() -> float:
	if _score != "":
		return 1.0
	var world := get_tree().get_first_node_in_group("world")
	var region: Region = world.region if world else null
	return MUSIC_INDOORS if region and region.indoors else 1.0


func _update_music(delta: float) -> void:
	var want := music_choice()
	if _music.playing:
		var target := _music_level() if want == _music_id else 0.0
		_music.volume_linear = move_toward(_music.volume_linear, target, delta / MUSIC_FADE)
		if target <= 0.0 and _music.volume_linear <= 0.0:
			_music.stop()
			_music_wait = MUSIC_START
		return
	if want != _music_id:
		_music_id = want
		_music_wait = minf(_music_wait, MUSIC_START)
	if want == "":
		return
	_music_wait -= delta
	if _music_wait > 0.0:
		return
	_music.stream = loop_stream(want) if want in LOOPED else _stream(want)
	if _music.stream == null:
		_music_wait = MUSIC_REST.y
		return
	_music.volume_linear = _music_level()
	_music.play()


func _on_music_finished() -> void:
	_music_wait = randf_range(MUSIC_REST.x, MUSIC_REST.y)


## A new morning starts with music, like the first walk out of the tent.
func _on_day_started() -> void:
	if not _music.playing:
		_music_wait = MUSIC_START


## The wildlife that might call now, as {sound: weight}, from the hour, the
## season, the weather and the place (empty for none: indoors, off, or the
## title screen's quiet moments). Thunder is chosen apart from these.
func call_choices() -> Dictionary:
	var mode := _mode
	if mode == "world" and get_tree().get_first_node_in_group("climb_screen"):
		mode = "climb"
	var day := _daylight()
	var hour := GameClock.hour + GameClock.minute / 60.0
	var season := GameClock.season
	var winter := season == GameClock.Season.WINTER
	match mode:
		"title":
			return {"call_chickadee": 3, "call_jay": 1, "call_robin": 2}
		"climb":
			if day > 0.5:
				return {"call_raven": 2, "call_swift": 0 if winter else 3}
			return {"call_owl": 1}
		"world":
			var world := get_tree().get_first_node_in_group("world")
			var region: Region = world.region if world else null
			if region and region.indoors:
				return {}
			var zone := _zone(region)
			var place := region.region_id if region else ""
			if day > 0.5:
				return _day_calls(zone, place, hour, season)
			return _night_calls(zone, season)
	return {}


## The birds (and, up high, the marmots and pikas) that call by day in
## [param zone] (Climate.zone) at [param place].
func _day_calls(zone: String, place: String, hour: float, season: int) -> Dictionary:
	var winter := season == GameClock.Season.WINTER
	var warm := season in [GameClock.Season.SPRING, GameClock.Season.SUMMER]
	var wren := 0 if winter else (3 if place in CANYON_WREN_PLACES else 1)
	match zone:
		"subalpine":
			# Tuolumne, Tenaya, Glacier Point, the top of Half Dome: Clark's
			# nutcrackers in the whitebark pines, mountain chickadees, ravens
			# on the wind, and from the talus the pika's bleat and the
			# marmot's chirp (both sleep or hide out the winter).
			return {
				"call_nutcracker": 3,
				"call_chickadee": 2 if not winter else 1,
				"call_jay": 1 if not winter else 0,
				"call_raven": 3 if winter else 2,
				"call_woodpecker": 1 if not winter else 0,
				"call_swift": 0 if winter else 1,
				"call_pika": 0 if winter or not place in PIKA_PLACES else 2,
				"call_marmot": 2 if warm and place in PIKA_PLACES else 0,
				"call_toad": 2 if season == GameClock.Season.SUMMER and place in TOAD_PLACES else 0,
			}
		"montane":
			# Crane Flat, Little Yosemite: fir forest, jays and chickadees,
			# the odd nutcracker drifting down.
			return {
				"call_chickadee": 3,
				"call_jay": 3,
				"call_woodpecker": 2 if not winter else 1,
				"call_nutcracker": 1,
				"call_robin": 0 if winter else 1,
				"call_warbler": 1 if warm else 0,
				"call_raven": 2 if winter else 1,
			}
		"foothill":
			# El Portal: oak and chaparral, warm, scrub jays and canyon wrens.
			return {
				"call_jay": 3,
				"call_warbler": 2 if warm else 0,
				"call_woodpecker": 2,
				"call_canyon_wren": wren,
				"call_robin": 0 if winter else 1,
				"call_chickadee": 1,
				"call_raven": 1,
			}
	return {
		"call_chickadee": 3 if warm else 2,
		"call_jay": 3 if season == GameClock.Season.FALL else 2,
		"call_robin": 0 if winter else (4 if hour < 9.0 else 2),
		"call_warbler": 2 if warm else 0,
		"call_woodpecker": 2 if not winter else 1,
		"call_raven": 3 if winter else 1,
		"call_canyon_wren": wren,
	}


## What calls at night in [param zone]: owls everywhere, coyotes, and frogs
## in the warm wet places (down the canyon most of all).
func _night_calls(zone: String, season: int) -> Dictionary:
	if season == GameClock.Season.WINTER:
		return {"call_owl": 1}
	var warm := season in [GameClock.Season.SPRING, GameClock.Season.SUMMER]
	match zone:
		"subalpine":
			return {"call_owl": 2, "call_coyote": 2, "call_frogs": 1 if season == GameClock.Season.SUMMER else 0}
		"montane":
			return {"call_owl": 3, "call_coyote": 1, "call_frogs": 1 if warm else 0}
		"foothill":
			return {"call_owl": 2, "call_frogs": 4 if warm else 1, "call_coyote": 2}
	return {"call_owl": 3, "call_frogs": 3 if warm else 0, "call_coyote": 1}


## Seconds until the next call: a dawn chorus comes thick and fast, night
## calls are few, and birds keep quiet in the rain.
func _call_gap() -> float:
	var hour := GameClock.hour + GameClock.minute / 60.0
	var gap := randf_range(CALL_GAP.x, CALL_GAP.y)
	if _mode == "world" and hour >= 5.5 and hour < 8.0:
		gap *= 0.45
	elif _daylight() < 0.5:
		gap *= 1.8
	if _mode == "title":
		gap *= 1.5
	return gap * (1.0 + 3.0 * clampf(Weather.rain_now(), 0.0, 1.0))


## A weighted pick from [param choices], not the one that just called if
## there's another.
func _pick_call(choices: Dictionary) -> String:
	# "another" has to be one that can call: a choice weighted 0 isn't one
	var others := 0.0
	for id: String in choices:
		if id != _last_call:
			others += float(choices[id])
	var skip := _last_call if others > 0.0 else ""
	var total := 0.0
	for id: String in choices:
		if id != skip:
			total += float(choices[id])
	if total <= 0.0:
		return ""
	var roll := randf() * total
	for id: String in choices:
		if id == skip:
			continue
		roll -= float(choices[id])
		if roll < 0.0:
			return id
	return ""


func _update_calls(delta: float) -> void:
	_call_wait -= delta
	if _call_wait > 0.0:
		return
	_call_wait = _call_gap()
	var id := ""
	var rain: float = Weather.today().rain if _mode == "world" else 0.0
	if rain >= THUNDER_RAIN and randf() < 0.35 and not _indoors():
		id = "thunder"
	elif _mode == "world" and _storm_near() and randf() < 0.45:
		id = "thunder"
	else:
		id = _pick_call(call_choices())
	if id == "":
		return
	_last_call = id
	play_call(id)


## True while the high country's summer afternoon storm is building or
## breaking overhead, and you're up there to hear it (from Glacier Point up;
## indoors you hear it through the walls).
func _storm_near() -> bool:
	if Climate.elevation() < Climate.HIGH_FT:
		return false
	var since := Climate.since_storm()
	return since >= -Climate.SHOWER_THUNDER and since <= Climate.SHOWER_HOURS + 0.5


## Plays wildlife call (or thunder) [param id] from off to one side of the
## view. Returns the player, for tests.
func play_call(id: String) -> AudioStreamPlayer2D:
	var stream := _stream(_pick(id))
	if stream == null:
		return null
	var call := _calls[_next_call]
	_next_call = (_next_call + 1) % _calls.size()
	var side := -1.0 if randf() < 0.5 else 1.0
	var offset := Vector2(side * randf_range(CALL_SPREAD.x, CALL_SPREAD.y), randf_range(-220.0, -40.0))
	call.global_position = _listener_center() + offset
	call.stream = stream
	# Some from nearby, most from farther off.
	call.volume_db = randf_range(-5.0, 0.0)
	call.pitch_scale = 1.0 + randf_range(-0.04, 0.04)
	call.play()
	if id != "thunder":
		call_played.emit(id)
	return call


## Over a seam World moved everything by [param by]: the calls playing now
## move with it, so a bird mid-song doesn't jump to the other ear or fall
## silent (thunder too).
func shift_calls(by: Vector2) -> void:
	for call in _calls:
		if call.playing:
			call.global_position += by


## [param root] (a region) is about to be taken away: each SoundEmitter in it
## you can hear goes on as a copy at the level it had where you stood, and
## fades out over TAIL_FADE, so leaving a campfire or a waterfall by a door
## or a trip doesn't cut it off. Returns how many fade out (for tests).
func let_go(root: Node) -> int:
	if root == null or not root.is_inside_tree() or not is_inside_tree():
		return 0
	var here := _listener_center()
	var count := 0
	for node in root.find_children("Sound_*", "", true, false):
		var emitter := node as SoundEmitter
		if emitter == null or not emitter.playing or emitter.stream == null:
			continue
		var gain := emitter.volume_linear
		if emitter.max_distance > 0.0:
			var near := clampf(1.0 - emitter.global_position.distance_to(here) / emitter.max_distance, 0.0, 1.0)
			gain *= pow(near, emitter.attenuation)
		if gain < TAIL_QUIET:
			continue
		var tail := AudioStreamPlayer.new()
		tail.bus = emitter.bus
		tail.stream = emitter.stream
		tail.volume_linear = gain
		add_child(tail)
		tail.play(emitter.get_playback_position())
		_tails.append([tail, gain / TAIL_FADE])
		count += 1
	return count


func _fade_tails(delta: float) -> void:
	for i in range(_tails.size() - 1, -1, -1):
		var tail: AudioStreamPlayer = _tails[i][0]
		tail.volume_linear = maxf(tail.volume_linear - float(_tails[i][1]) * delta, 0.0)
		if tail.volume_linear <= 0.0:
			tail.stop()
			tail.queue_free()
			_tails.remove_at(i)


## Where the 2D listener is: the middle of what the camera sees.
func _listener_center() -> Vector2:
	var viewport := get_viewport()
	var camera := viewport.get_camera_2d()
	if camera:
		return camera.get_screen_center_position()
	return viewport.get_canvas_transform().affine_inverse() * (viewport.get_visible_rect().size / 2.0)


func _indoors() -> bool:
	var world := get_tree().get_first_node_in_group("world")
	return world != null and world.region != null and world.region.indoors


func _process(delta: float) -> void:
	_update_music(delta)
	_update_calls(delta)
	_fade_tails(delta)
	var targets := bed_targets()
	var k := 1.0 - exp(-delta * 3.0 / BED_FADE)
	for bed: String in BEDS:
		var player: AudioStreamPlayer = _beds[bed]
		if player.stream == null:
			continue
		var target: float = targets[bed]
		player.volume_linear = lerpf(player.volume_linear, target, k)
		if player.volume_linear > 0.002 and not player.playing:
			player.play(randf() * player.stream.get_length())
		elif player.volume_linear <= 0.002 and target <= 0.0 and player.playing:
			player.stop()


func _pick(id: String) -> String:
	var takes: int = VARIANTS.get(id, 0)
	return "%s_%d" % [id, randi_range(1, takes)] if takes > 0 else id


func _stream(id: String) -> AudioStreamWAV:
	if not _streams.has(id):
		var path := DIR + id + ".wav"
		_streams[id] = load(path) if ResourceLoader.exists(path) else null
		if _streams[id] == null:
			push_warning("No sound named %s" % id)
	return _streams[id]
