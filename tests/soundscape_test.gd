extends Node
## Headless test of how each area sounds (the soundscape pass): indoors the
## outside goes on muffled under the room's own quiet, caves drip, the high
## country has its thin air, fires you can see crackle, camps talk by the
## hour, other people's feet and pack strings are heard near, and the music
## fades in, ducks under stings, and plays an area's own piece without
## cutting it off when you walk out of the area.
## Run: godot --headless --path . res://tests/soundscape_test.tscn
## Exit code is the number of failed checks. (The dummy audio driver plays
## nothing aloud: this checks what is asked to play and at what level.)

const NEW_SOUNDS := ["amb_room", "amb_high", "camp", "hoof_1", "hoof_2", "hoof_3", "pack_bell",
	"camp_laugh_1", "camp_clink_1", "camp_chop", "car_door", "creak_1", "drip_1", "snow_slump_1",
	"music_high", "music_camp"]

var failures := 0
var world: Node


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	SaveManager.save_path = "user://soundscape_test_save.json"
	SaveManager.delete_save()
	for id: String in NEW_SOUNDS:
		check(ResourceLoader.exists(Sound.DIR + id + ".wav"), "%s is in assets/audio" % id)
	world = load("res://scenes/world/world.tscn").instantiate()
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 10
	_clear_weather()
	await test_rooms()
	await test_crowds()
	await test_high_country()
	await test_fires()
	await test_camps()
	await test_near()
	await test_music()
	world.queue_free()
	await get_tree().process_frame
	SaveManager.delete_save()
	Sound.set_ambience("")
	await get_tree().create_timer(0.3).timeout
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _settle(seconds := 2.0) -> void:
	for i in int(seconds * 10):
		Sound._process(0.1)


func test_crowds() -> void:
	world._enter_region("ahwahnee_dining_room", "")
	GameClock.minutes = 18 * 60
	_settle()
	check(Sound.bed_targets().amb_murmur > 0.9, "a dining room murmurs at dinner")
	GameClock.minutes = 2 * 60
	check(Sound.bed_targets().amb_murmur == 0.0, "and is silent in the small hours")
	world._enter_region("curry_village", "arrival")
	GameClock.minutes = 18 * 60
	check(Sound.bed_targets().amb_murmur == 0.0, "no room murmur outdoors")
	for id: String in Sound.ROOM_CROWD:
		check(ResourceLoader.exists("res://scenes/regions/%s.tscn" % id), "%s is a room" % id)


func test_rooms() -> void:
	world._enter_region("curry_village", "arrival")
	GameClock.minutes = 12 * 60
	_settle()
	var out: Dictionary = Sound.bed_targets()
	check(Sound.muffle() > Sound.OPEN_HZ * 0.9, "outdoors the outside is heard open (%.0f Hz)" % Sound.muffle())
	check(out.amb_room == 0.0, "no room tone outdoors")
	var lp := AudioServer.get_bus_index(Sound.BUS_OUTDOORS)
	check(lp >= 0 and AudioServer.get_bus_send(lp) == Sound.BUS_AMBIENCE, "the Outdoors bus feeds Ambience, so the Ambience volume covers it")
	check(not AudioServer.is_bus_effect_enabled(lp, 0), "its low-pass is off while it's open")
	world._enter_region("curry_store", "")
	_settle()
	var inside: Dictionary = Sound.bed_targets()
	check(Sound.room_kind(world.region) == "cabin", "a store is a room with walls")
	check(inside.amb_day > 0.0 and inside.amb_day < out.amb_day * 0.5, "indoors the birds and breeze go on, quieter (%.2f, %.2f)" % [inside.amb_day, out.amb_day])
	check(inside.amb_room > 0.0, "and the room has its own quiet")
	check(Sound.muffle() < 1200.0 and AudioServer.is_bus_effect_enabled(lp, 0), "and the outside is dulled by the walls (%.0f Hz)" % Sound.muffle())
	check(Sound._beds["amb_room"].bus == Sound.BUS_AMBIENCE and Sound._beds["amb_day"].bus == Sound.BUS_OUTDOORS, "the room tone isn't muffled; the outside's beds are")
	check(not Sound.call_choices().is_empty(), "birds still call outside, through the walls")
	_set_weather(1.0, 0.0)
	var rain_in: float = Sound.bed_targets().amb_rain
	check(rain_in > 0.4, "rain drums on the roof (%.2f)" % rain_in)
	_clear_weather()
	world._enter_region("guardian_cave", "")
	_settle()
	check(Sound.room_kind(world.region) == "cave", "the Guardian's cave is a cave")
	check(Sound.call_choices().is_empty() and Sound.muffle() < 600.0, "in a cave the birds are gone and the outside far off (%.0f Hz)" % Sound.muffle())
	Sound._room_wait = 0.0
	var before := _effects_playing()
	Sound._update_room(0.1)
	check(_effects_playing() > before, "water drips in the cave")
	world._enter_region("curry_village", "arrival")
	_settle()
	check(Sound.muffle() > Sound.OPEN_HZ * 0.9, "back outside, it opens up again")
	# deep snow dulls the bright edge a little
	GameClock.season = GameClock.Season.WINTER
	GameClock.day = 10
	var snowy: float = Sound.muffle_target()
	GameClock.season = GameClock.Season.SUMMER
	check(Seasons.snow_cover() < 0.3 or snowy < Sound.OPEN_HZ, "lying snow softens the outside (%.0f Hz)" % snowy)
	await get_tree().process_frame


func test_high_country() -> void:
	world._enter_region("curry_village", "arrival")
	GameClock.minutes = 12 * 60
	check(Sound.bed_targets().amb_high == 0.0, "no high-country air on the Valley floor")
	world._enter_region("tuolumne_meadows", "arrival")
	var high: Dictionary = Sound.bed_targets()
	check(high.amb_high >= Sound.HIGH_FLOOR and high.amb_high > high.amb_day * 0.5, "the high country has its thin air (%.2f, birds %.2f)" % [high.amb_high, high.amb_day])
	_set_weather(1.0, 0.0)
	check(Sound.bed_targets().amb_high >= Sound.HIGH_FLOOR, "and never goes dead silent")
	_clear_weather()
	await get_tree().process_frame


func test_fires() -> void:
	var silent := PackedStringArray()
	var crackles := 0
	for id: String in ["yosemite_village", "ahwahnee_great_lounge", "parsons_lodge", "valley_lodge_lobby", "curry_pavilion", "may_lake", "lamon_homestead"]:
		world._enter_region(id, "arrival")
		await get_tree().process_frame
		crackles += world.region.find_children("Sound_fire_*", "", true, false).size()
		for sprite in SoundEmitter.silent_fires(world.region):
			silent.append("%s: %s" % [id, sprite.texture.resource_path.get_file()])
	check(crackles >= 4, "hearths and fire rings got crackles (%d)" % crackles)
	check(silent.is_empty(), "every fire you can see crackles (silent: %s)" % ", ".join(silent))
	world._enter_region("may_lake", "arrival")
	await get_tree().process_frame
	var fires: Array = world.region.find_children("WaxBoxFire", "", true, false)
	if not fires.is_empty():
		var crackle := fires[0].get_node_or_null("Sound_campfire") as SoundEmitter
		check(crackle != null, "a High Sierra Camp's evening fire crackles")
		if crackle:
			GameClock.minutes = 12 * 60
			crackle._refresh_level()
			var noon := crackle.target_volume()
			GameClock.minutes = 21 * 60
			crackle._refresh_level()
			check(noon == 0.0 and crackle.target_volume() > 0.0, "but only while it's lit (noon %.2f, 9 pm %.2f)" % [noon, crackle.target_volume()])
	GameClock.minutes = 12 * 60


func test_camps() -> void:
	world._enter_region("yosemite_village", "arrival")
	await get_tree().process_frame
	var camps: Array = world.region.find_children("Sound_talk_*", "", true, false)
	check(not camps.is_empty(), "Camp 4 and the Village talk (%d)" % camps.size())
	var hours := {}
	for h in [3, 8, 13, 19]:
		GameClock.minutes = h * 60
		hours[h] = Sound.camp_activity("campground")
	check(hours[3] == 0.0 and hours[8] > hours[13] and hours[19] > hours[13], "busy at breakfast and round the evening fires, quiet midday, asleep at 3 (%s)" % str(hours))
	GameClock.minutes = 19 * 60
	var summer: float = Sound.camp_activity("hsc", "may_lake")
	GameClock.season = GameClock.Season.WINTER
	check(summer > 0.0 and Sound.camp_activity("hsc", "may_lake") == 0.0, "a High Sierra Camp is empty while it's closed")
	check(Sound.camp_activity("campground") < hours[19], "and the campgrounds are quieter in winter")
	GameClock.season = GameClock.Season.SUMMER
	world._enter_region("glacier_point", "arrival")
	await get_tree().process_frame
	check(world.region.find_children("Sound_talk_*", "", true, false).is_empty(), "Curry Village far below Glacier Point isn't heard talking at the rim")
	# the odd laugh or clink from a camp you're beside
	world._enter_region("yosemite_village", "arrival")
	await get_tree().process_frame
	var camp := world.region.find_children("Sound_talk_*", "", true, false)[0] as SoundEmitter
	camp._refresh_level()
	world.player.global_position = camp.global_position + Vector2(40, 0)
	world._settle_view()
	await get_tree().process_frame
	await get_tree().process_frame
	# a bird call fired in the frames before can hold the call voice the
	# camp's laugh goes to next (three voices, taken in turn), and a call
	# replacing a playing one adds nothing to the count: start with all quiet
	for call: AudioStreamPlayer2D in Sound._calls:
		call.stop()
	Sound._camp_wait = 0.0
	var before := _calls_playing()
	Sound._update_camp_life(0.1)
	check(_calls_playing() > before, "something happens now and then in a camp you're beside")
	GameClock.minutes = 12 * 60


func test_near() -> void:
	world._enter_region("curry_village", "arrival")
	await get_tree().process_frame
	var here: Vector2 = Sound._listener_center()
	check(Sound.play_at("hoof", here + Vector2(80, 0), 0.0, 300.0) != null, "a hoof close by is heard")
	check(Sound.play_at("hoof", here + Vector2(900, 0), 0.0, 300.0) == null, "one far off isn't")
	var npc_steps: Array = world.region.find_children("*", "Footfall", true, false).filter(func(f: Footfall) -> bool: return f.quiet)
	if not npc_steps.is_empty():
		for near in Sound._near:
			near.stop()
		var foot: Footfall = npc_steps[0]
		foot._step(here + Vector2(30, 0))
		check(Sound._near.any(func(p: AudioStreamPlayer2D) -> bool: return p.playing), "someone walking by close is heard, softly")


func test_music() -> void:
	world._enter_region("curry_village", "arrival")
	GameClock.minutes = 10 * 60
	Sound._duck_hold = 0.0
	Sound._duck = 1.0
	Sound._music.stop()
	Sound._music_out.stop()
	Sound._out_level = 0.0
	Sound._music_window = ""
	Sound._music_wait = 0.0
	Sound._update_music(0.05)
	Sound._update_music(0.05)
	check(Sound._music.playing and Sound._music.volume_linear < 0.2, "a piece starts softly, not at full (%.2f)" % Sound._music.volume_linear)
	for i in 20:
		Sound._update_music(0.1)
	var full: float = Sound._music.volume_linear
	check(full > 0.9, "and is fully in after a second or so (%.2f)" % full)
	Sound.play("quest_done")
	for i in 4:
		Sound._update_music(0.1)
	check(Sound._music.volume_linear < full * 0.6, "a quest's chime ducks the music (%.2f)" % Sound._music.volume_linear)
	for i in 50:
		Sound._update_music(0.1)
	check(Sound._music.volume_linear > 0.9, "and it comes back after")
	# the high country's morning piece, kept when you walk down out of it
	world._enter_region("tuolumne_meadows", "arrival")
	check(Sound.area_piece(Sound.SEASON_MUSIC[GameClock.season]) == "music_high", "high-country mornings have their own piece")
	check(Sound.area_piece(Sound.NIGHT_MUSIC) == Sound.NIGHT_MUSIC, "but not their nights")
	Sound._music.stop()
	Sound._music_out.stop()
	Sound._out_level = 0.0
	Sound._music_window = ""
	Sound._music_wait = 0.0
	Sound._update_music(0.05)
	Sound._update_music(0.05)
	check(Sound._music_id == "music_high", "and it plays (%s)" % Sound._music_id)
	world._enter_region("curry_village", "arrival")
	for i in 30:
		Sound._update_music(0.1)
	check(Sound._music.playing and Sound._music_id == "music_high" and Sound._music.volume_linear > 0.9, "walking out of the high country doesn't cut it off")
	# a new time of day crossfades: the old piece goes out as the new one
	# comes in, with no silence between
	Sound._music_out.stop()
	Sound._out_level = 0.0
	var before := Sound._music
	var old_id: String = Sound._music_id
	GameClock.minutes = 21 * 60
	Sound._update_music(0.1)
	check(Sound._music != before and Sound._music.playing and before.playing, "a new time of day starts its piece while the old one fades out")
	check(Sound._music_id == Sound.NIGHT_MUSIC and Sound._music_id != old_id, "and it is the night's (%s)" % Sound._music_id)
	for i in 5:
		Sound._update_music(0.1)
	check(Sound._music.volume_linear > 0.0 and before.volume_linear > 0.0, "both are heard during the handover")
	for i in 40:
		Sound._update_music(0.1)
	check(not before.playing and Sound._music.volume_linear > 0.9, "the old one is gone and the new one is full")
	GameClock.minutes = 10 * 60
	Sound._music.stop()
	Sound._music_out.stop()
	Sound._out_level = 0.0
	Sound._music_window = ""
	Sound._music_wait = 0.0
	Sound._update_music(0.05)
	Sound._update_music(0.05)
	for i in 20:
		Sound._update_music(0.1)
	# a camp's evening
	world._enter_region("yosemite_village", "arrival")
	await get_tree().process_frame
	var camp := world.region.find_children("Sound_talk_*", "", true, false)[0] as SoundEmitter
	world.player.global_position = camp.global_position
	world._settle_view()
	await get_tree().process_frame
	await get_tree().process_frame
	check(Sound.area_piece(Sound.DUSK_MUSIC) == "music_camp", "a camp's evening has its own piece")
	# a story scene's piece takes over with a quick fade, not a click
	Sound.score(Sound.GUARDIAN_MUSIC, 0.2)
	Sound._update_music(0.1)
	check(Sound._music.playing and Sound._music.volume_linear > 0.0, "a scene's piece fades the last one out quickly instead of stopping it dead")
	for i in 10:
		Sound._update_music(0.1)
	check(Sound._music_id == Sound.GUARDIAN_MUSIC and Sound._music.playing, "then its own piece starts (%s)" % Sound._music_id)
	Sound.score("")


func _effects_playing() -> int:
	return Sound._pool.filter(func(p: AudioStreamPlayer) -> bool: return p.playing).size()


func _calls_playing() -> int:
	return Sound._calls.filter(func(p: AudioStreamPlayer2D) -> bool: return p.playing).size()


func _clear_weather() -> void:
	_set_weather(0.0, 0.0)


func _set_weather(rain: float, snow: float) -> void:
	Weather.today()
	Weather._today = {"snow": snow, "rain": rain, "clouds": 1.0 if rain + snow > 0.0 else 0.3}
