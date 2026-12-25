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
## ambience on its own in between. It rests in the rain, comes in softer
## indoors, and fades out when the time of day or the season calls for a
## different piece. The title screen's theme loops. On a roped climb the wall
## has music of its own (ClimbMusic), built from how high, how scared and how
## near the top you are.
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
## The outside world's beds and calls, sent into Ambience through a low-pass:
## open outdoors, closing down indoors so the birds, the wind and the rain
## are heard through the walls instead of cut off, and a little in deep snow,
## which soaks up the bright edge of everything.
const BUS_OUTDOORS := &"Outdoors"
## Cutoff (Hz) and level of the outside, by the kind of room you're in
## (room_kind): log walls, and a cave's rock.
const ROOM_MUFFLE := {"cabin": [800.0, 0.35], "cave": [400.0, 0.12]}
## The room's own quiet (amb_room) by kind.
const ROOM_TONE := {"cabin": 0.3, "cave": 0.2}
## Fully open: the beds are 22 kHz files, so above this the filter is off.
const OPEN_HZ := 10000.0
## Deep lying snow brings the outside down to this.
const SNOW_HZ := 5500.0
## And having your head under water to this.
const UNDER_HZ := 300.0
## Seconds for the cutoff to ease most of the way to a new one.
const MUFFLE_FADE := 0.4
## Rooms where people gather, by region id, and what they're there for: the
## hours it's busy and how loud its voices get (CROWD_HOURS).
const ROOM_CROWD := {
	"ahwahnee_dining_room": "dining", "wawona_hotel_dining": "dining", "degnans": "dining",
	"curry_pavilion": "dining", "tuolumne_lodge": "dining",
	"village_store_inside": "shop", "curry_store": "shop", "curry_mountain_shop": "shop",
	"tuolumne_store": "shop", "wawona_store": "shop", "el_portal_market": "shop", "glacier_snack_stand": "shop",
	"ahwahnee_lobby": "lobby", "ahwahnee_great_lounge": "lobby", "valley_lodge_lobby": "lobby",
	"wawona_hotel_lobby": "lobby", "yosemite_view_lodge": "lobby", "welcome_center": "lobby",
	"tuolumne_visitor_center": "lobby", "curry_registration": "lobby",
}
## [from hour, to hour, loudness] for each kind of room; quiet outside them.
const CROWD_HOURS := {
	"dining": [[7.0, 10.0, 0.8], [10.0, 11.5, 0.2], [11.5, 14.0, 0.85], [14.0, 17.0, 0.2], [17.0, 21.0, 1.0]],
	"shop": [[9.0, 19.0, 0.55]],
	"lobby": [[7.0, 9.0, 0.25], [9.0, 17.0, 0.4], [17.0, 22.0, 0.55]],
}
## Seconds between plates and cups set down in a dining room at a meal.
const CLINK_GAP := Vector2(3.0, 9.0)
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
## Seconds a piece takes to come in, so none starts at full level.
const MUSIC_FADE_IN := 1.2
## Seconds to fade out when a story scene calls for its own piece.
const SCORE_FADE := 0.4
## A story sting or a reward chime (play) ducks the music this far
## (dB), easing down over DUCK_ATTACK, holding for the sting's length and
## coming back over DUCK_RELEASE.
const DUCKS := ["story_sting", "quest_done", "item_get", "heart", "discover", "climb_topout", "slack_medal", "sleep"]
const DUCK_DB := -8.0
const DUCK_ATTACK := 0.15
const DUCK_RELEASE := 1.2
## A kind of place with a piece of its own, played in its place for one
## time of day ("window", the piece music_choice picks): the high country's
## mornings and a camp's evenings. Which plays is settled as a piece starts,
## so walking out of the area doesn't cut it off mid-phrase.
const AREA_MUSIC := {
	"music_high": {"window": "season_morning", "zone": "subalpine"},
	"music_camp": {"window": DUSK_MUSIC, "camp": true},
}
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
const VARIANTS := {"hoof": 3, "camp_laugh": 2, "camp_clink": 2, "creak": 2, "snow_slump": 2, "drip": 2,
	"step_dirt": 3, "step_snow": 3, "step_wood": 3, "step_wet": 3, "climb_move": 3,
	"step_rock": 3, "step_grass": 3, "step_gravel": 3, "step_paved": 3, "step_splash": 3,
	"call_chickadee": 2, "call_jay": 2, "call_robin": 2, "call_warbler": 2, "call_woodpecker": 2,
	"call_raven": 2, "call_owl": 2, "call_frogs": 2, "call_swift": 2, "call_coyote": 2, "thunder": 2,
	"call_nutcracker": 2, "call_pika": 2, "call_canyon_wren": 2, "call_marmot": 2, "call_toad": 2,
	"slack_creak": 3, "slack_step": 3, "slack_breath": 2, "plop": 2, "splash": 2,
	"bear_huff": 2, "deer_snort": 2, "bird_dive": 2, "ball_hit": 3,
	"paddle": 3, "raft_bump": 2, "raft_scrape": 2, "call_kingfisher": 2}
## Seconds between wildlife calls, at random in this range (a dawn chorus
## comes faster, night calls slower), and how far to the side they come from
## (pixels from the middle of the view, so they pan left or right).
const CALL_GAP := Vector2(4.0, 11.0)
const CALL_SPREAD := Vector2(160.0, 520.0)
## Rain this hard brings thunder now and then.
const THUNDER_RAIN := 0.75
const CALL_VOICES := 3
## Voices for things in the world you hear only near them (play_at): other
## people's footsteps, a pack string's hooves and bell. Busy, the newest
## sound waits its turn (it's dropped).
const NEAR_VOICES := 5
const BEDS := ["amb_day", "amb_night", "amb_wind", "amb_rain", "amb_high", "amb_room", "amb_murmur"]
## Beds of the world outside (on the Outdoors bus); the rest are the room's.
const OUTDOOR_BEDS := ["amb_day", "amb_night", "amb_wind", "amb_rain", "amb_high"]
## Seconds for a bed to fade most of the way to its new level, and slower
## for the high country's air, so walking over a seam never pops it in.
const BED_FADE := 1.5
const BED_FADES := {"amb_high": 4.0}
## The high country's thin air (amb_high) by zone, and never quieter than
## HIGH_FLOOR where it plays at all: dead silence up there reads as a bug.
const ZONE_HIGH := {"montane": 0.25, "subalpine": 0.7}
const HIGH_FLOOR := 0.12
## The beds by how high you are (Climate.zone): how loud the birds by day
## and the crickets at night are against the Valley floor's, and how much
## the wind is up. Above the oaks the wind is always about, and up in the
## high country it's mostly wind.
const ZONE_BIRDS := {"foothill": 1.0, "valley": 1.0, "montane": 0.85, "subalpine": 0.6}
const ZONE_CRICKETS := {"foothill": 1.0, "valley": 1.0, "montane": 0.6, "subalpine": 0.3}
const ZONE_WIND := {"foothill": 0.0, "valley": 0.0, "montane": 0.2, "subalpine": 0.15}
## Areas with canyon walls close by, where the canyon wren's falling song
## carries (it sings round the Valley's talus too, less often).
## Where pikas and marmots live in the high country, so their calls come
## from the talus they really live in (not the rim's fir forest), and where
## Yosemite toads trill over the snowmelt meadows in early summer.
const PIKA_PLACES := ["tuolumne_meadows", "cathedral_lakes", "vogelsang", "donohue_pass", "gaylor_lakes", "mono_pass",
	"tioga_pass", "may_lake", "ten_lakes", "lyell_canyon", "clouds_rest", "sunrise_lakes", "sunrise_camp"]
const TOAD_PLACES := ["tuolumne_meadows", "lyell_canyon", "tioga_pass", "gaylor_lakes", "sunrise_camp", "vogelsang"]
const CANYON_WREN_PLACES := ["hetch_hetchy", "el_portal", "tunnel_view", "bridalveil_fall", "mirror_lake", "tenaya_canyon", "snow_creek"]
const POOL_SIZE := 14
## A camp's busyness by the hour (0-23), against its loudest: nobody up
## before six, breakfast, quiet midday, the evening round the fires.
const CAMP_HOURS := [0, 0, 0, 0, 0, 0, 0.3, 1, 1, 1, 0.45, 0.45, 0.45, 0.45, 0.45, 0.45, 0.45,
	1, 1, 1, 1, 1, 0.5, 0.15]
## Seconds between the odd sound from a camp you can hear (a laugh, a pot
## lid, someone splitting kindling, a car door), and the least it must be
## heard at to send one.
const CAMP_LIFE_GAP := Vector2(12.0, 40.0)
const CAMP_LIFE_HEARD := 0.08
## Seconds between a room's creaks (or a cave's drips).
const ROOM_GAP := {"cabin": Vector2(25.0, 80.0), "cave": Vector2(3.0, 9.0)}
## Snow lying this deep in the trees slides off a branch now and then.
const SNOW_SLUMP_COVER := 0.5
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
## The sounds being read in the background, by id (see _read_ahead).
var _reading := {}
var _music: AudioStreamPlayer
## The wall's own music, on a roped climb.
var climb_music: ClimbMusic
## The piece being crossfaded out when the time of day changes (see
## _update_music), its level now, and the seconds the new piece takes to come in.
var _music_out: AudioStreamPlayer
var _out_level := 0.0
var _fade_in := MUSIC_FADE_IN
var _score := ""
## The piece playing (or due next), and the seconds until it starts.
var _music_id := ""
var _music_wait := MUSIC_START
var _calls: Array[AudioStreamPlayer2D] = []
var _near: Array[AudioStreamPlayer2D] = []
var _next_call := 0
var _call_wait := 2.0
## The last call played, so the same bird doesn't answer itself.
var _last_call := ""
## Copies of the place sounds left behind, fading out: [player, fade per second].
var _tails: Array = []
## True while your head's under water (SwimRide).
var head_under := false
var _outdoors_lp: AudioEffectLowPassFilter
var _cutoff := OPEN_HZ
## The music's duck: its level now (1 = none), and seconds left to hold it.
var _duck := 1.0
var _duck_hold := 0.0
## The time of day's piece (music_choice) that the playing piece stands for:
## the area's own piece stands for its window (AREA_MUSIC).
var _music_window := ""
## True while a piece fades out quickly for a story scene's piece.
var _score_cut := false
var _camp_wait := 8.0
## The playing piece's own fade, before the duck.
var _level := 0.0
var _room_wait := 6.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in [BUS_EFFECTS, BUS_AMBIENCE, BUS_MUSIC, BUS_OUTDOORS]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var index := AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus)
			AudioServer.set_bus_send(index, BUS_AMBIENCE if bus == BUS_OUTDOORS else &"Master")
	var outdoors := AudioServer.get_bus_index(BUS_OUTDOORS)
	if AudioServer.get_bus_effect_count(outdoors) == 0:
		_outdoors_lp = AudioEffectLowPassFilter.new()
		_outdoors_lp.cutoff_hz = OPEN_HZ
		AudioServer.add_bus_effect(outdoors, _outdoors_lp)
		AudioServer.set_bus_effect_enabled(outdoors, 0, false)
	else:
		_outdoors_lp = AudioServer.get_bus_effect(outdoors, 0) as AudioEffectLowPassFilter
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = BUS_EFFECTS
		add_child(player)
		_pool.append(player)
	for bed: String in BEDS:
		var player := AudioStreamPlayer.new()
		player.bus = BUS_OUTDOORS if bed in OUTDOOR_BEDS else BUS_AMBIENCE
		player.stream = loop_stream(bed)
		player.volume_linear = 0.0
		add_child(player)
		_beds[bed] = player
	for i in CALL_VOICES:
		var call := AudioStreamPlayer2D.new()
		call.bus = BUS_OUTDOORS
		# Calls are heard from wherever they're placed: they pan, but they don't
		# fade out the way a campfire does when you walk away.
		call.max_distance = 4000.0
		call.attenuation = 0.4
		call.panning_strength = 0.8
		add_child(call)
		_calls.append(call)
	for i in NEAR_VOICES:
		var near := AudioStreamPlayer2D.new()
		near.bus = BUS_OUTDOORS
		near.attenuation = 1.4
		near.panning_strength = 0.7
		add_child(near)
		_near.append(near)
	add_child(Captions.new())
	_music = AudioStreamPlayer.new()
	_music.bus = BUS_MUSIC
	add_child(_music)
	_music.finished.connect(_on_music_finished.bind(_music))
	_music_out = AudioStreamPlayer.new()
	_music_out.bus = BUS_MUSIC
	add_child(_music_out)
	_music_out.finished.connect(_on_music_finished.bind(_music_out))
	climb_music = ClimbMusic.new(BUS_MUSIC)
	add_child(climb_music)
	GameClock.day_started.connect(_on_day_started.unbind(3))
	Settings.ensure_loaded()
	apply_volumes()


func _exit_tree() -> void:
	# Let go of every stream on quit, so none is still playing at exit.
	for player: AudioStreamPlayer in _pool + _beds.values() + [_music, _music_out]:
		player.stop()
		player.stream = null
	climb_music.release()
	for call in _calls + _near:
		call.stop()
		call.stream = null
	for tail: Array in _tails:
		(tail[0] as AudioStreamPlayer).stop()
		(tail[0] as AudioStreamPlayer).stream = null
	_tails.clear()
	for path: String in _reading.values():
		ResourceLoader.load_threaded_get(path)
	_reading.clear()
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
		# every voice busy: cut the one closest to finished (a tail, not a
		# fresh hit), so a pile-up never chops a sound off at its start
		var best := -1.0
		for i in _pool.size():
			var voice := _pool[i]
			var length := maxf(voice.stream.get_length(), 0.01) if voice.stream else 0.01
			var done := voice.get_playback_position() / length
			if done > best:
				best = done
				player = voice
				_next = (i + 1) % _pool.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch * (1.0 + randf_range(-jitter, jitter))
	player.play()
	Captions.note(id)
	if id in DUCKS:
		duck(stream.get_length())


## Ducks the music under a sting for [param seconds] (DUCK_DB), easing back
## after (DUCK_RELEASE).
func duck(seconds: float) -> void:
	_duck_hold = maxf(_duck_hold, seconds)


## The music's duck now, 1 for none (for tests).
func ducked() -> float:
	return _duck


## Plays [param id] at [param at] (global pixels) in the world, heard only
## within [param reach] pixels of the middle of the view and fading with
## distance: someone else's footsteps, a mule's hooves. Returns the player,
## or null if it was too far to hear or every voice was busy.
func play_at(id: String, at: Vector2, volume_db := 0.0, reach := 320.0, jitter := 0.06) -> AudioStreamPlayer2D:
	if _listener_center().distance_to(at) > reach:
		return null
	var stream := _stream(_pick(id))
	if stream == null:
		return null
	for near in _near:
		if near.playing:
			continue
		near.stream = stream
		near.global_position = at
		near.max_distance = reach
		near.volume_db = volume_db
		near.pitch_scale = 1.0 + randf_range(-jitter, jitter)
		near.play()
		Captions.note(id)
		return near
	return null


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
	var targets := {}
	for bed: String in BEDS:
		targets[bed] = 0.0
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
			var falling: float = screen.rain() if screen and screen.has_method("rain") else 0.0
			if falling > 0.0:
				targets.amb_rain = 0.35 + 0.5 * falling
				targets.amb_day *= 1.0 - 0.8 * falling
		"world":
			_world_targets(targets)
	return targets


func _world_targets(targets: Dictionary) -> void:
	var world := get_tree().get_first_node_in_group("world")
	var region: Region = world.region if world else null
	var weather := Weather.today()
	var rain := clampf(Weather.rain_now(), 0.0, 1.0)
	var winter := GameClock.season == GameClock.Season.WINTER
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
	var thin: float = ZONE_HIGH.get(zone, 0.0)
	if thin > 0.0:
		targets.amb_high = maxf(thin * (1.0 - 0.4 * rain), HIGH_FLOOR)
	var room := room_kind(region)
	if room != "":
		# Indoors the outside goes on through the walls, quieter and dulled
		# (the Outdoors bus's low-pass), the rain loudest of it on the roof.
		var through: float = ROOM_MUFFLE[room][1]
		for bed: String in OUTDOOR_BEDS:
			targets[bed] *= through
		targets.amb_rain = (0.6 if room == "cabin" else 0.25) * rain
		targets.amb_room = ROOM_TONE[room]
		targets.amb_murmur = crowd_level(region.region_id)


## How loud the voices are in [param region_id] now, 0 to 1 (ROOM_CROWD):
## by the hour, and thinner in winter. 0 where people don't gather.
static func crowd_level(region_id: String) -> float:
	var hour := GameClock.hour + GameClock.minute / 60.0
	for span: Array in CROWD_HOURS.get(ROOM_CROWD.get(region_id, ""), []):
		if hour >= float(span[0]) and hour < float(span[1]):
			return float(span[2]) * (0.6 if GameClock.season == GameClock.Season.WINTER else 1.0)
	return 0.0


## The kind of room [param region] is, for how the outside is heard from it:
## "cabin" (any building), "cave", or "" outdoors.
static func room_kind(region: Region) -> String:
	if region == null or not region.indoors:
		return ""
	return "cave" if region.region_id.contains("cave") else "cabin"


## How busy a camp of [param kind] in [param region_id] is now, 0 to 1
## (SoundEmitter.attach_camps): by the hour (CAMP_HOURS), quieter in winter
## and in the rain, and a High Sierra Camp is empty while it's closed.
static func camp_activity(kind: String, region_id := "") -> float:
	var hour := GameClock.hour
	var t := GameClock.minute / 60.0
	var level := lerpf(float(CAMP_HOURS[hour % 24]), float(CAMP_HOURS[(hour + 1) % 24]), t)
	if kind == "hsc" and not HighSierraCamps.is_open_on(GameClock.season, GameClock.day, HighSierraCamps.camp_in(region_id)):
		return 0.0
	if GameClock.season == GameClock.Season.WINTER:
		level *= 0.4
	return level * (1.0 - 0.5 * clampf(Weather.rain_now(), 0.0, 1.0))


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
		# a scene cuts, it doesn't wait out a fade: a quick one, never a click
		_score_cut = _music.playing and _music_id != id
	_music_id = ""
	_music_window = ""


## The scene's piece (see score), or "".
func scored() -> String:
	return _score


## The piece that fits now (or at [param hour], the way things are now), or ""
## for quiet.
func music_choice(hour := GameClock.hour) -> String:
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
			if hour >= NIGHT_FROM or hour < NIGHT_UNTIL:
				return NIGHT_MUSIC
			if hour < DAWN_UNTIL:
				return DAWN_MUSIC
			if hour >= EVENING_FROM:
				return DUSK_MUSIC
			if hour >= AFTERNOON_FROM:
				return SEASON_MUSIC_AFTERNOON[GameClock.season]
			return SEASON_MUSIC[GameClock.season]
	return ""


## How the roped climb you're on is going (ClimbLookLive.climb_mood), or {}
## off the wall, in a story scene, and on a screen with no such thing (the
## boulders, the ski runs).
func climb_mood() -> Dictionary:
	if _score != "" or _mode != "world":
		return {}
	for screen in get_tree().get_nodes_in_group("climb_screen"):
		if screen.has_method("climb_mood"):
			return screen.climb_mood()
	return {}


func _music_level() -> float:
	if _score != "":
		return 1.0
	var world := get_tree().get_first_node_in_group("world")
	var region: Region = world.region if world else null
	return MUSIC_INDOORS if region and region.indoors else 1.0


func _update_music(delta: float) -> void:
	var want := music_choice()
	# under a sting the music dips, then comes back
	if _duck_hold > 0.0:
		_duck_hold -= delta
		_duck = move_toward(_duck, db_to_linear(DUCK_DB), delta / DUCK_ATTACK)
	else:
		_duck = move_toward(_duck, 1.0, delta / DUCK_RELEASE)
	# the piece that was handed over to a crossfade fades out on its own
	if _music_out.playing:
		_out_level = move_toward(_out_level, 0.0, delta / MUSIC_FADE)
		_music_out.volume_linear = _out_level * _duck
		if _out_level <= 0.0:
			_music_out.stop()
	if _music.playing and want != _music_window and want != "" and _score == "" and not _score_cut and not _music_out.playing:
		# the time of day moved on to another piece: it comes in as the old
		# one goes out, with no silence between (a piece that ends by itself
		# still rests, see MUSIC_REST)
		var gone := _music
		_music = _music_out
		_music_out = gone
		_out_level = _level
		_level = 0.0
		_music_window = want
		_music_wait = 0.0
		_fade_in = MUSIC_FADE
	# the next hour's piece takes over from this one at once: it's read by then
	if GameClock.minute >= 60 - GameClock.MINUTES_PER_TICK:
		var next := music_choice((GameClock.hour + 1) % 24)
		if next != "":
			_read_ahead(area_piece(next))
	if _music.playing:
		var fits := want == _music_window
		var target := _music_level() if fits else 0.0
		# a piece comes in over MUSIC_FADE_IN, goes over MUSIC_FADE (or
		# SCORE_FADE when a scene wants its own)
		var rate := 1.0 / (_fade_in if fits else (SCORE_FADE if _score_cut else MUSIC_FADE))
		_level = move_toward(_level, target, delta * rate)
		_music.volume_linear = _level * _duck
		if target <= 0.0 and _level <= 0.0:
			_music.stop()
			_music_wait = _music_wait if _score_cut else MUSIC_START
			_score_cut = false
		return
	if want != _music_window:
		_music_window = want
		_music_wait = minf(_music_wait, MUSIC_START)
	if want == "":
		return
	_music_wait -= delta
	if _music_wait > 0.0:
		if _music_wait < MUSIC_START:
			_read_ahead(area_piece(want))
		return
	var piece := area_piece(want)
	_music.stream = loop_stream(piece) if piece in LOOPED else _stream(piece)
	if _music.stream == null:
		_music_wait = MUSIC_REST.y
		return
	_music_id = piece
	_level = 0.0
	_music.volume_linear = 0.0
	_music.play()
	if _music_out.playing:
		_music_out.volume_linear = _out_level * _duck
	_fade_in = MUSIC_FADE if _out_level > 0.0 else MUSIC_FADE_IN


## The piece to play for the time of day's [param window] here: the area's
## own (AREA_MUSIC) where it has one, else the window's.
func area_piece(window: String) -> String:
	if _score != "" or _mode != "world":
		return window
	var world := get_tree().get_first_node_in_group("world")
	var region: Region = world.region if world else null
	if region == null or region.indoors:
		return window
	for piece: String in AREA_MUSIC:
		var spec: Dictionary = AREA_MUSIC[piece]
		var slot: String = spec.window
		if slot == "season_morning":
			slot = SEASON_MUSIC[GameClock.season]
		if slot != window:
			continue
		if spec.has("zone") and _zone(region) == spec.zone:
			return piece
		if spec.get("camp", false) and near_camp() > 0.0:
			return piece
	return window


## How well you hear the nearest camp (attach_camps), 0 to 1 before its
## hour's busyness: a camp's evening has its own piece within earshot.
func near_camp() -> float:
	var here := _listener_center()
	var best := 0.0
	for node in get_tree().get_nodes_in_group("camp_sound"):
		var emitter := node as SoundEmitter
		if emitter == null or not emitter.is_inside_tree() or Region.staged(emitter):
			continue
		var near := clampf(1.0 - emitter.global_position.distance_to(here) / maxf(emitter.max_distance, 1.0), 0.0, 1.0)
		best = maxf(best, pow(near, emitter.attenuation))
	return best


func _on_music_finished(player: AudioStreamPlayer) -> void:
	if player != _music:
		return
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
			var zone := _zone(region)
			if room_kind(region) == "cave":
				return {}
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
	if _mode == "world" and _indoors():
		gap *= 2.0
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
	if rain >= THUNDER_RAIN and randf() < 0.35:
		id = "thunder"
	elif _mode == "world" and _storm_near() and randf() < 0.45:
		id = "thunder"
	elif _mode == "world" and _snow_in_trees() and randf() < 0.25:
		id = "snow_slump"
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
	Captions.note(id, int(side))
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


## True where snow lies deep in the trees outside (not up on the bare
## rock), so it slides off a branch now and then.
func _snow_in_trees() -> bool:
	if _indoors() or Seasons.snow_cover() < SNOW_SLUMP_COVER:
		return false
	var world := get_tree().get_first_node_in_group("world")
	return _zone(world.region if world else null) in ["valley", "montane", "subalpine"]


## How far the outside is dulled now (Hz): by the room you're in, by the
## river over your head, or a little by deep snow lying outdoors.
func muffle_target() -> float:
	if _mode != "world":
		return OPEN_HZ
	if head_under:
		return UNDER_HZ
	var world := get_tree().get_first_node_in_group("world")
	var room := room_kind(world.region if world else null)
	if room != "":
		return ROOM_MUFFLE[room][0]
	if get_tree().get_first_node_in_group("climb_screen"):
		return OPEN_HZ
	var snow := clampf((Seasons.snow_cover() - 0.3) / 0.6, 0.0, 1.0)
	return exp(lerpf(log(OPEN_HZ), log(SNOW_HZ), snow))


## The Outdoors bus's cutoff now (for tests).
func muffle() -> float:
	return _cutoff


func _update_muffle(delta: float) -> void:
	if _outdoors_lp == null:
		return
	var k := 1.0 - exp(-delta * 3.0 / MUFFLE_FADE)
	_cutoff = exp(lerpf(log(_cutoff), log(muffle_target()), k))
	var index := AudioServer.get_bus_index(BUS_OUTDOORS)
	var open := _cutoff >= OPEN_HZ * 0.98
	if index >= 0 and AudioServer.is_bus_effect_enabled(index, 0) == open:
		AudioServer.set_bus_effect_enabled(index, 0, not open)
	_outdoors_lp.cutoff_hz = _cutoff


## The odd sound from a camp you can hear (attach_camps): a laugh, a pot
## lid, kindling split, a car door from its lot, from the camp's side.
func _update_camp_life(delta: float) -> void:
	_camp_wait -= delta
	if _camp_wait > 0.0:
		return
	_camp_wait = randf_range(CAMP_LIFE_GAP.x, CAMP_LIFE_GAP.y)
	if _mode != "world" or get_tree().get_first_node_in_group("climb_screen"):
		return
	var here := _listener_center()
	var best: SoundEmitter = null
	var heard := 0.0
	for node in get_tree().get_nodes_in_group("camp_sound"):
		var emitter := node as SoundEmitter
		if emitter == null or not emitter.is_inside_tree() or Region.staged(emitter):
			continue
		var near := clampf(1.0 - emitter.global_position.distance_to(here) / maxf(emitter.max_distance, 1.0), 0.0, 1.0)
		var gain := emitter.target_volume() * pow(near, emitter.attenuation)
		if gain > heard:
			heard = gain
			best = emitter
	if best == null or heard < CAMP_LIFE_HEARD:
		return
	var choices := {"camp_laugh": 3, "camp_clink": 4, "camp_chop": 2 if best.camp_kind != "village" else 0,
		"car_door": 2 if best.camp_kind in ["campground", "village"] else 0}
	var id := _pick_call(choices)
	var call := _calls[_next_call]
	_next_call = (_next_call + 1) % _calls.size()
	var stream := _stream(_pick(id))
	if stream == null:
		return
	call.stream = stream
	call.global_position = best.global_position + Vector2(randf_range(-160.0, 160.0), randf_range(-60.0, 60.0))
	call.volume_db = linear_to_db(clampf(heard / SoundEmitter.CAMP_LEVEL, 0.05, 1.0))
	call.pitch_scale = 1.0 + randf_range(-0.05, 0.05)
	call.play()


## A room's timbers creak now and then; a cave drips.
func _update_room(delta: float) -> void:
	_room_wait -= delta
	if _room_wait > 0.0:
		return
	var world := get_tree().get_first_node_in_group("world") if _mode == "world" else null
	var room := room_kind(world.region if world else null)
	if room == "":
		_room_wait = 4.0
		return
	var id: String = world.region.region_id
	if ROOM_CROWD.get(id, "") == "dining" and crowd_level(id) >= 0.5:
		_room_wait = randf_range(CLINK_GAP.x, CLINK_GAP.y)
		play("camp_clink", randf_range(-4.0, 0.0), 0.1)
		return
	var gap: Vector2 = ROOM_GAP[room]
	_room_wait = randf_range(gap.x, gap.y)
	play("creak" if room == "cabin" else "drip", randf_range(-6.0, 0.0), 0.08)


func _process(delta: float) -> void:
	_update_music(delta)
	climb_music.step(delta, climb_mood(), _duck, loop_stream)
	_update_calls(delta)
	_update_camp_life(delta)
	_update_room(delta)
	_update_muffle(delta)
	_fade_tails(delta)
	var targets := bed_targets()
	for bed: String in BEDS:
		var player: AudioStreamPlayer = _beds[bed]
		if player.stream == null:
			continue
		var target: float = targets[bed]
		var k := 1.0 - exp(-delta * 3.0 / float(BED_FADES.get(bed, BED_FADE)))
		player.volume_linear = lerpf(player.volume_linear, target, k)
		if player.volume_linear > 0.002 and not player.playing:
			player.play(randf() * player.stream.get_length())
		elif player.volume_linear <= 0.002 and target <= 0.0 and player.playing:
			player.stop()


func _pick(id: String) -> String:
	var takes: int = VARIANTS.get(id, 0)
	return "%s_%d" % [id, randi_range(1, takes)] if takes > 0 else id


## Reads sound [param id] in the background, for soon: a piece of music is some
## 3 MB, and held the frame it was first played in for 5 to 15 ms.
func _read_ahead(id: String) -> void:
	var path := DIR + id + ".wav"
	if not (_streams.has(id) or _reading.has(id)) and ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path) == OK:
		_reading[id] = path


func _stream(id: String) -> AudioStreamWAV:
	if not _streams.has(id):
		var path := DIR + id + ".wav"
		if _reading.erase(id):
			_streams[id] = ResourceLoader.load_threaded_get(path)
		else:
			_streams[id] = load(path) if ResourceLoader.exists(path) else null
		if _streams[id] == null:
			push_warning("No sound named %s" % id)
	return _streams[id]
