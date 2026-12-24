extends Node
## Headless test of the sound (scripts/autoload/sound.gd and
## scripts/world/sound_emitter.gd): every sound the game asks for exists, the
## buses follow the volume settings (which save and load), the ambience beds
## follow the hour, season, weather and place, campfires and waterfalls carry
## their loops, and footsteps and the climbing screen make sounds.
## Run: godot --headless --path . res://tests/audio_test.tscn
## Exit code is the number of failed checks. Uses its own save and settings files.
## (Headless runs on the dummy audio driver: this checks what plays, not how
## it sounds. To change the sounds, edit tools/audio/build_sounds.gd.)

const SETTINGS_PATH := "user://audio_test_settings.cfg"
const Terrain := preload("res://scripts/world/terrain.gd")
## Every sound the code plays by name (variants without their number).
const USED := ["amb_day", "amb_night", "amb_wind", "amb_rain", "waterfall", "campfire",
	"step_dirt", "step_snow", "step_wood", "step_wet", "climb_move", "climb_clip", "climb_cam",
	"climb_chalk", "climb_eat", "climb_fall", "climb_jug", "climb_crux", "climb_topout", "climb_pin",
	"ui_move", "ui_select", "ui_back", "slack_twang", "slack_gust", "slack_cheer", "slack_medal",
	"call_chickadee", "call_jay", "call_robin", "call_warbler", "call_woodpecker", "call_raven",
	"call_owl", "call_frogs", "call_swift", "call_coyote", "thunder", "shutter", "huff_party",
	"step_rock", "step_grass", "step_gravel", "step_paved", "step_splash", "lake", "door", "sleep", "trade",
	"bear_huff", "deer_snort", "bird_dive", "amb_murmur", "ball_hit", "disc_catch", "tent_pitch", "pot_boil",
	"bike_bell", "bike_brake", "bike_chain", "bike_freewheel", "bike_lock", "bike_paint", "bike_planks",
	"bike_stand", "bike_tires", "bike_wind"]

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	Settings.path = SETTINGS_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	Settings.load_settings()
	test_files()
	test_volumes()
	SaveManager.save_path = "user://audio_test_save.json"
	SaveManager.delete_save()
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true
	test_world_ambience()
	await test_calls()
	await test_emitters()
	await test_footsteps()
	await test_surfaces()
	await test_lakes()
	await test_climbing()
	world.queue_free()
	await get_tree().process_frame
	SaveManager.delete_save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	Sound.set_ambience("")
	await get_tree().create_timer(0.5).timeout # let the last sounds finish before quitting
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_files() -> void:
	var missing := PackedStringArray()
	for id: String in USED:
		var takes: int = Sound.VARIANTS.get(id, 0)
		var names := [id] if takes == 0 else range(1, takes + 1).map(func(i: int) -> String: return "%s_%d" % [id, i])
		for sound_name: String in names:
			if not ResourceLoader.exists(Sound.DIR + sound_name + ".wav"):
				missing.append(sound_name)
	check(missing.is_empty(), "every sound the game plays is in assets/audio (missing: %s)" % ", ".join(missing))
	var loop := Sound.loop_stream("waterfall")
	check(loop != null and loop.loop_mode == AudioStreamWAV.LOOP_FORWARD and loop.loop_end == roundi(8.0 * loop.mix_rate), "loops repeat over their whole length (the waterfall's 8 seconds: %d samples)" % (loop.loop_end if loop else 0))
	check(Sound.loop_stream("waterfall") != loop, "each emitter gets its own copy of a loop")


func test_volumes() -> void:
	Sound.apply_volumes()
	var music := AudioServer.get_bus_index(Sound.BUS_MUSIC)
	check(is_equal_approx(AudioServer.get_bus_volume_linear(music), float(Settings.music_volume) / Settings.MAX_VOLUME * db_to_linear(Sound.MUSIC_TRIM_DB)),
		"the music sits under its setting, leaving room for the world")
	for bus in [&"Master", Sound.BUS_EFFECTS, Sound.BUS_AMBIENCE]:
		check(AudioServer.get_bus_index(bus) >= 0, "the %s bus exists" % bus)
	check(AudioServer.get_bus_send(AudioServer.get_bus_index(Sound.BUS_EFFECTS)) == &"Master", "the Effects bus feeds Master")
	check(Settings.master_volume == 8 and Settings.effects_volume == 10 and Settings.ambience_volume == 10, "volumes start at 80%, 100%, 100%")
	Settings.master_volume = 5
	Settings.effects_volume = 0
	Settings.ambience_volume = 3
	Settings.save()
	Sound.apply_volumes()
	var effects := AudioServer.get_bus_index(Sound.BUS_EFFECTS)
	var ambience := AudioServer.get_bus_index(Sound.BUS_AMBIENCE)
	check(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.5), "Master follows its setting")
	check(AudioServer.is_bus_mute(effects), "an effects volume of 0 mutes the Effects bus")
	check(is_equal_approx(AudioServer.get_bus_volume_linear(ambience), 0.3) and not AudioServer.is_bus_mute(ambience), "Ambience follows its setting")
	Settings.reset_defaults()
	Settings.load_settings()
	check(Settings.master_volume == 5 and Settings.effects_volume == 0 and Settings.ambience_volume == 3, "volumes save and load back")
	var config := ConfigFile.new()
	config.set_value("audio", "master", 40)
	config.set_value("audio", "effects", -2)
	config.save(SETTINGS_PATH)
	Settings.load_settings()
	check(Settings.master_volume == Settings.MAX_VOLUME and Settings.effects_volume == 0, "out-of-range volumes are clamped")
	check(Settings.ambience_volume == Settings.MAX_VOLUME, "a missing volume keeps its default")
	Settings.reset_defaults()
	Settings.save()
	Sound.apply_volumes()
	var pause := PauseMenu.new()
	add_child(pause)
	pause.change_setting(PauseMenu.Setting.MASTER_VOLUME, -1)
	check(Settings.master_volume == 7 and is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.7), "the pause menu's Volume row turns the game down at once")
	check(pause._setting_value(PauseMenu.Setting.MASTER_VOLUME) == "‹  70%  ›", "and shows it as a percentage")
	for i in 12:
		pause.change_setting(PauseMenu.Setting.EFFECTS_VOLUME, -1)
	check(Settings.effects_volume == 0 and pause._setting_value(PauseMenu.Setting.EFFECTS_VOLUME) == "‹  Off  ›", "Sound effects stops at Off")
	pause.open_settings()
	pause._settings_cursor = PauseMenu.Setting.AMBIENCE_VOLUME
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	pause._settings_input(press)
	check(Settings.ambience_volume == 0, "E on a volume at 100% goes round to Off")
	pause._settings_input(press)
	check(Settings.ambience_volume == 1, "and E steps it up again")
	pause.close()
	pause.free()
	Settings.reset_defaults()
	Settings.save()
	Sound.apply_volumes()


func test_world_ambience() -> void:
	check(Sound.ambience() == "world", "World sets the ambience to follow it")
	world._enter_region("curry_village", "arrival")
	GameClock.season = GameClock.Season.SUMMER
	_clear_weather()
	GameClock.minutes = 12 * 60
	var noon := Sound.bed_targets()
	check(noon.amb_day > 0.9 and noon.amb_night == 0.0, "birds at noon, no crickets")
	GameClock.minutes = 23 * 60
	var night := Sound.bed_targets()
	check(night.amb_night > 0.9 and night.amb_day == 0.0, "crickets at night, no birds")
	GameClock.minutes = int(20.25 * 60)
	var dusk := Sound.bed_targets()
	check(dusk.amb_day > 0.0 and dusk.amb_night > 0.0, "both at dusk, crossing over")
	GameClock.season = GameClock.Season.WINTER
	GameClock.minutes = 23 * 60
	var winter := Sound.bed_targets()
	check(winter.amb_night == 0.0 and winter.amb_wind > noon.amb_wind, "no crickets in winter, and more wind")
	GameClock.season = GameClock.Season.SUMMER
	_set_weather(1.0, 0.0)
	GameClock.minutes = 12 * 60
	var rain := Sound.bed_targets()
	check(rain.amb_rain > 0.5 and rain.amb_day < noon.amb_day, "rain on a rainy day, and fewer birds")
	world._enter_region("curry_store", "")
	var indoors := Sound.bed_targets()
	check(indoors.amb_day < rain.amb_day and indoors.amb_room > 0.0 and indoors.amb_rain < rain.amb_rain, "indoors the outside is quieter (and dulled), with the room's own quiet")
	_clear_weather()
	world._enter_region("glacier_point", "arrival")
	check(Sound.bed_targets().amb_wind > noon.amb_wind, "the wind is up at Glacier Point")
	Sound.set_ambience("")
	var quiet := Sound.bed_targets()
	check(quiet.values().max() == 0.0, "no ambience when it's off")
	Sound.set_ambience("world")
	world._enter_region("curry_village", "arrival")


func test_calls() -> void:
	world._enter_region("curry_village", "arrival")
	_clear_weather()
	GameClock.season = GameClock.Season.SPRING
	GameClock.minutes = 12 * 60
	var spring_noon := _calling(Sound.call_choices())
	check("call_chickadee" in spring_noon and "call_robin" in spring_noon and not "call_owl" in spring_noon, "spring noons have chickadees and robins, no owls (%s)" % ", ".join(spring_noon))
	GameClock.minutes = 23 * 60
	var spring_night := _calling(Sound.call_choices())
	check("call_owl" in spring_night and "call_frogs" in spring_night and not "call_robin" in spring_night, "spring nights have owls and frogs, no robins (%s)" % ", ".join(spring_night))
	GameClock.season = GameClock.Season.WINTER
	var winter_night := _calling(Sound.call_choices())
	check(winter_night == ["call_owl"], "winter nights have only the owl (%s)" % ", ".join(winter_night))
	GameClock.minutes = 12 * 60
	var winter_noon := _calling(Sound.call_choices())
	check(not "call_robin" in winter_noon and not "call_warbler" in winter_noon and "call_raven" in winter_noon, "no robins or warblers in winter, but ravens (%s)" % ", ".join(winter_noon))
	GameClock.season = GameClock.Season.SUMMER
	world._enter_region("glacier_point", "arrival")
	var high := _calling(Sound.call_choices())
	check("call_raven" in high and not "call_robin" in high, "ravens, not robins, up at Glacier Point (%s)" % ", ".join(high))
	world._enter_region("curry_store", "")
	check(not Sound.call_choices().is_empty(), "wildlife calls go on outside, heard through the walls")
	world._enter_region("curry_village", "arrival")
	Sound.set_ambience("")
	check(Sound.call_choices().is_empty(), "no calls when the ambience is off")
	Sound.set_ambience("world")
	# A dawn chorus comes faster than the middle of the day, rain hushes it.
	GameClock.minutes = int(6.5 * 60)
	var dawn := _average_gap()
	GameClock.minutes = 12 * 60
	var noon := _average_gap()
	_set_weather(1.0, 0.0)
	var rainy := _average_gap()
	_clear_weather()
	check(dawn < noon * 0.7, "the dawn chorus calls more often (every %.1f s, against %.1f at noon)" % [dawn, noon])
	check(rainy > noon * 2.0, "and the birds quiet down in the rain (%.1f s)" % rainy)
	# Calls never repeat the same bird twice running when there's another.
	Sound._last_call = "call_jay"
	var repeats := 0
	for i in 200:
		if Sound._pick_call({"call_jay": 5, "call_robin": 1}) == "call_jay":
			repeats += 1
	check(repeats == 0, "a bird doesn't answer itself")
	var call := Sound.play_call("call_robin")
	await get_tree().process_frame
	var center := Sound._listener_center()
	check(call != null and call.bus == Sound.BUS_OUTDOORS and call.stream != null, "a call plays on the Outdoors bus (into Ambience)")
	check(call != null and absf(call.global_position.x - center.x) >= Sound.CALL_SPREAD.x - 1.0, "and comes from off to one side of the view, so it pans")
	check(Sound.play_call("no_such_bird") == null, "an unknown call plays nothing")
	call.stop()


## The calls in [param choices] that can happen (weight above 0), sorted.
func _calling(choices: Dictionary) -> Array:
	var out := choices.keys().filter(func(id: String) -> bool: return float(choices[id]) > 0.0)
	out.sort()
	return out


func _average_gap() -> float:
	seed(7)
	var total := 0.0
	for i in 200:
		total += Sound._call_gap()
	return total / 200.0


func test_emitters() -> void:
	var mist: Array = world.region.find_children("Sound_waterfall", "", true, false)
	check(mist.size() == 1, "Staircase Falls roars from its mist, and only once (%d)" % mist.size())
	world._enter_region("yosemite_village", "arrival")
	var fires := 0
	var crackling := 0
	for fx in world.region.find_children("*", "CPUParticles2D", true, false):
		if fx is AmbientFx and fx.effect == "sparks":
			fires += 1
			if fx.get_node_or_null("Sound_campfire") is SoundEmitter:
				crackling += 1
	check(fires > 0 and crackling == fires, "every Camp 4 fire ring crackles (%d of %d)" % [crackling, fires])
	check(world.region.find_children("Sound_waterfall", "", true, false).size() == 1, "Lower Yosemite Fall roars from its spray, and only once")
	world._enter_region("bridalveil_fall", "east")
	await get_tree().process_frame
	var roars: Array = world.region.find_children("Sound_waterfall", "", true, false)
	check(roars.size() == 1, "Bridalveil Fall roars from its spray, and only once (%d)" % roars.size())
	var emitter: SoundEmitter = roars[0]
	emitter._refresh_level() # the dummy driver can drop a playback that starts on the same frame
	check(emitter.bus == Sound.BUS_AMBIENCE and emitter.stream != null and emitter.playing, "a waterfall plays its loop on the Ambience bus")
	GameClock.season = GameClock.Season.SPRING
	emitter._refresh_level()
	var spring := emitter.target_volume()
	GameClock.season = GameClock.Season.FALL
	emitter._refresh_level()
	check(emitter.target_volume() < spring * 0.5, "falls are loud in spring and quiet in fall (%.2f, %.2f)" % [spring, emitter.target_volume()])
	GameClock.season = GameClock.Season.SUMMER
	world._enter_region("tunnel_view", "arrival")
	await get_tree().process_frame
	var falls := PackedStringArray()
	for place in world.region.get_places():
		if place.get_node_or_null("Sound_waterfall"):
			falls.append(place.display_name)
	check("Bridalveil Fall" in falls, "Bridalveil Fall roars across the view from Tunnel View (%s)" % ", ".join(falls))
	world._enter_region("wawona", "arrival")
	await get_tree().process_frame
	var trailhead: Array = world.region.get_places().filter(func(p: Place) -> bool: return p.display_name.contains("Trailhead") and p.get_node_or_null("Sound_waterfall") != null)
	check(trailhead.is_empty(), "a trailhead named for a fall makes no sound")
	world._enter_region("bridalveil_fall", "east")
	await get_tree().process_frame
	check(emitter.playing, "a waterfall starts again when you come back")


func test_footsteps() -> void:
	world._enter_region("curry_village", "arrival")
	var footfall: Footfall = world.player.find_children("*", "Footfall", true, false)[0]
	var played := _count_playing()
	footfall._step(world.player.global_position)
	check(_count_playing() > played, "a step makes a sound")
	await get_tree().process_frame


## Footsteps follow the ground tile underfoot: granite, grass, gravel, the
## road, boards on a bridge, a splash in a creek; rain turns soft ground to
## a squelch but leaves granite and the road as they are.
func test_surfaces() -> void:
	_clear_weather()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 24 # late summer: the high country's snow has melted out
	var footfall: Footfall = world.player.find_children("*", "Footfall", true, false)[0]
	var want := {Terrain.GRANITE: "step_rock", Terrain.MEADOW: "step_grass", Terrain.SAND: "step_gravel",
		Terrain.SUBALPINE: "step_gravel", Terrain.ROAD: "step_paved", Terrain.PAVED: "step_paved",
		Terrain.BRIDGE: "step_wood", Terrain.CREEK: "step_splash", Terrain.FOREST: "step_dirt", Terrain.TRAIL: "step_dirt"}
	var found := {}
	for id: String in ["curry_village", "yosemite_village", "tuolumne_meadows", "mirror_lake", "may_lake"]:
		world._enter_region(id, "arrival")
		await get_tree().process_frame
		var ground: TileMapLayer = world.region.get_ground()
		if ground == null:
			continue
		for cell in ground.get_used_cells():
			if ground.get_cell_source_id(cell) != ForageSpawner.SOURCE_TERRAIN:
				continue
			var kind := ground.get_cell_atlas_coords(cell).y
			if not want.has(kind) or found.has(kind):
				continue
			var at := ground.to_global(ground.map_to_local(cell))
			found[kind] = [footfall.surface_at(at), at, id]
	var wrong := PackedStringArray()
	for kind: int in found:
		if found[kind][0] != want[kind]:
			wrong.append("%s -> %s" % [Terrain.NAMES[kind], found[kind][0]])
	check(found.size() >= 6 and wrong.is_empty(), "footsteps follow the ground underfoot (%d kinds found, wrong: %s)" % [found.size(), ", ".join(wrong)])
	if found.has(Terrain.GRANITE) and found.has(Terrain.MEADOW):
		_set_weather(0.8, 0.0)
		world._enter_region(found[Terrain.GRANITE][2], "arrival")
		var rock := footfall.surface_at(found[Terrain.GRANITE][1])
		world._enter_region(found[Terrain.MEADOW][2], "arrival")
		var grass := footfall.surface_at(found[Terrain.MEADOW][1])
		check(rock == "step_rock" and grass == "step_wet", "in the rain granite stays granite and grass squelches (%s, %s)" % [rock, grass])
		_clear_weather()
	world._enter_region("curry_village", "arrival")
	await get_tree().process_frame


## Lakes lap at their shores: a few emitters along the edge, not one per
## tile, and still under winter ice.
func test_lakes() -> void:
	world._enter_region("may_lake", "arrival")
	await get_tree().process_frame
	var laps: Array = world.region.find_children("Sound_lake*", "", true, false)
	check(laps.size() >= 1 and laps.size() <= 30, "May Lake laps at its shore (%d spots)" % laps.size())
	world._enter_region("curry_village", "arrival")
	check(world.region.find_children("Sound_lake*", "", true, false).is_empty(), "and a place with no lake has none")
	GameClock.season = GameClock.Season.SUMMER
	check(SoundEmitter.lake_level() > 0.5, "a summer lake laps")
	GameClock.season = GameClock.Season.WINTER
	check(SoundEmitter.lake_level() == 0.0, "a frozen one is still")
	GameClock.season = GameClock.Season.SUMMER
	await get_tree().process_frame


func test_climbing() -> void:
	var route: RouteData = load("res://data/routes/firefall_slab.tres")
	var minigame := ClimbMinigame.new()
	minigame.setup(route, 7)
	get_tree().root.add_child(minigame)
	await get_tree().process_frame
	var low_wind: float = Sound.bed_targets().amb_wind
	check(low_wind >= 0.55, "the wind is up on the climbing screen (%.2f)" % low_wind)
	# ...and rises the higher you climb, as the valley's birds fall away.
	var low_birds: float = Sound.bed_targets().amb_day + Sound.bed_targets().amb_night
	minigame.state.pitch = route.pitches.size() - 1
	minigame.state._start_pitch()
	minigame._new_pitch()
	var high: Dictionary = Sound.bed_targets()
	check(high.amb_wind > low_wind and high.amb_day + high.amb_night < low_birds or low_birds == 0.0,
		"higher up the wind rises (%.2f) and the valley quiets" % high.amb_wind)
	minigame.state.pitch = 0
	minigame.state._start_pitch()
	minigame._new_pitch()
	minigame.skip_intro()
	var played := _count_playing()
	minigame.state.events.append({"type": "clip"})
	minigame._events()
	check(_count_playing() > played, "clipping a bolt makes a sound")
	minigame.queue_free()
	await get_tree().process_frame
	check(Sound.bed_targets().amb_wind < low_wind, "and settles when you leave it")


func _count_playing() -> int:
	var count := 0
	for player in Sound._pool:
		if player.playing:
			count += 1
	return count


func _clear_weather() -> void:
	_set_weather(0.0, 0.0)


## Sets today's weather (Weather.today() keeps one answer a day).
func _set_weather(rain: float, snow: float) -> void:
	Weather.today()
	Weather._today = {"snow": snow, "rain": rain, "clouds": 1.0 if rain + snow > 0.0 else 0.3}
