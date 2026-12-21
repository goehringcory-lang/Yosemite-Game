extends Node
## Headless test of the partner and the music on the new climbing (v2):
##   - every roped route has its own partner, by name and with a face, and
##     they have their own words for the climb; the shared lines fill in;
##   - whoever is on belay, a line takes one draw from the falls stream, so
##     the partner never changes how a climb goes, and no line repeats until
##     the rest have been said;
##   - John Salathé never contracts, the lines keep the house style, and the
##     warnings still say what to do;
##   - the partner is drawn at the belay with the rope running from them, is
##     lifted by a catch, climbs up to you and cheers at the top;
##   - the music's layers follow height, fear and the top, wait and rest,
##     run in step and stop off the wall.
## Run: godot --headless --path . res://tests/climb_v2_partner_test.tscn
## Exit code is the number of failed checks.

const OWN := [&"start", &"crux", &"flavour", &"caught", &"back_on", &"belay_clean", &"belay_fell", &"top"]
const LEADING := [&"runout", &"scared", &"junk", &"caught_big"]

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	GameClock.paused = true
	var saved_gear: Dictionary = Gear.owned.duplicate(true)
	var saved_items: Dictionary = Inventory.items.duplicate(true)
	test_who()
	test_lines()
	test_draws()
	test_on_the_climb()
	await test_figure()
	test_music_targets()
	await test_music()
	Gear.owned = saved_gear
	Inventory.items = saved_items
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


func _routes() -> Array[RouteData]:
	var out: Array[RouteData] = []
	for id: String in ClimbProfiles.PROFILES:
		var route := load("res://data/routes/%s.tres" % id) as RouteData
		if not route.boulder:
			out.append(route)
	return out


func test_who() -> void:
	var missing: Array[String] = []
	for route in _routes():
		var d := ClimbDirector.new()
		d.setup(route, 5)
		d.start()
		var look := ClimbProfiles.belayer_look(route)
		var n := d.session.note(&"falls")
		if str(look.name) == "" or n.partner != look.name or n.partner_id != look.id:
			missing.append(route.id)
		if Portraits.for_id(str(look.id)) == null:
			missing.append(route.id + " (no face)")
		if not ClimberStyle.PEOPLE.has(look.id):
			missing.append(route.id + " (no clothes)")
	check(missing.is_empty(), "every roped route's own partner is on belay, with a face (%s)" % str(missing))


func test_lines() -> void:
	var gaps: Array[String] = []
	var style: Array[String] = []
	for route in _routes():
		var who := str(ClimbProfiles.belayer_look(route).id)
		var keys: Array = OWN + ([] if route.top_rope else LEADING)
		for key: StringName in keys:
			if PartnerVoices.lines(who, key).size() < 2:
				gaps.append("%s.%s" % [who, key])
	for who: String in PartnerVoices.VOICES:
		for key: StringName in PartnerVoices.VOICES[who]:
			if not PartnerLines.LINES.has(key):
				gaps.append("%s.%s is never said" % [who, key])
			for line: String in PartnerVoices.VOICES[who][key]:
				if line.length() > 90 or line.contains("—") or line.contains("–") or line.contains("{"):
					style.append(line)
			if key == &"scared":
				for line: String in PartnerVoices.VOICES[who][key]:
					var low := line.to_lower()
					if not (low.contains("breath") and ["piece", "clip", "gear", "rope to the rock", "plug", "bolt"].any(func(w: String) -> bool: return low.contains(w))):
						style.append("no advice: " + line)
	check(gaps.is_empty(), "each partner has at least two lines of their own for every moment of a climb (%s)" % str(gaps))
	check(style.is_empty(), "their lines are short, and a scared climber is told to get gear in and breathe (%s)" % str(style))
	var short := RegEx.create_from_string("[A-Za-z]'(t|s|re|ve|ll|d|m)\\b")
	var contracted: Array[String] = []
	for key: StringName in PartnerLines.LINES:
		for line: String in PartnerLines.options(key, "john_salathe"):
			contracted.append_array(_contractions(line, short))
	var rng := RandomNumberGenerator.new()
	for grade: StringName in PartnerLines.GRADE_LINES:
		for kind: StringName in PartnerLines.GRADE_LINES[grade]:
			for i in 6:
				contracted.append_array(_contractions(PartnerLines.grade_line(grade, kind, rng, {}, "john_salathe"), short))
	for line: String in ClimbDirector.ENDINGS.values() + [ClimbDirector.STORM_WARNING, ClimbDirector.EMPTY_LINE_FOOD, ClimbDirector.EMPTY_LINE_NONE]:
		contracted.append_array(_contractions(PartnerVoices.in_voice(line, "john_salathe"), short))
	check(contracted.is_empty(), "John Salathé never contracts, even in the shared lines (%s)" % str(contracted))
	check(PartnerLines.options(&"cause_pump", "wren_alvarez") == PartnerLines.LINES[&"cause_pump"], "why you fell is said the same way by everyone")
	check(PartnerLines.options(&"flavour", "nobody") == PartnerLines.LINES[&"flavour"], "someone with no lines of their own uses the shared ones")


## Contractions in [param line] ("piece's" and other possessives are fine).
func _contractions(line: String, short: RegEx) -> Array[String]:
	var out: Array[String] = []
	for m in short.search_all(line):
		var word := line.substr(line.rfind(" ", m.get_start()) + 1, 12)
		if not word.begins_with("piece's"):
			out.append(line)
	return out


func test_draws() -> void:
	var same := true
	for who: String in PartnerVoices.VOICES.keys() + [""]:
		var a := RandomNumberGenerator.new()
		var b := RandomNumberGenerator.new()
		a.seed = 9
		b.seed = 9
		var said := {}
		for key: StringName in PartnerLines.LINES:
			PartnerLines.pick(key, a, {}, who, said)
			b.randi()
		same = same and a.state == b.state
	check(same, "a line is one draw, whoever says it")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var said := {}
	var heard := {}
	var all := PartnerLines.options(&"flavour", "john_muir")
	for i in all.size():
		heard[PartnerLines.pick(&"flavour", rng, {}, "john_muir", said)] = true
	check(heard.size() == all.size(), "nothing is said twice until everything has been said (%d of %d)" % [heard.size(), all.size()])


func test_on_the_climb() -> void:
	var route := load("res://data/routes/the_nose.tres") as RouteData
	ClimbV2LeaderBot.kit_up(route)
	var d := ClimbDirector.new()
	d.setup(route, 5)
	var said: Array[String] = []
	d.session.bus.partner_said.connect(func(line: String) -> void: said.append(line))
	d.start()
	check(said.is_empty(), "nobody talks while you read the pitch")
	d.handle_verb(&"commit", true)
	check(said.size() == 1 and said[0] in PartnerVoices.VOICES.warren_harding[&"start"], "Harding has you on belay as you leave the ground (%s)" % str(said))
	d.hang_at(d.session.wall.top - Vector2(0, 0.9))
	d.go(&"belay")
	check(said[1] in PartnerVoices.VOICES.warren_harding[&"belay_clean"], "and has a word at the belay (%s)" % said[1])
	d._begin_pitch(1)
	d.handle_verb(&"commit", true)
	check(said.filter(func(l: String) -> bool: return l in PartnerVoices.VOICES.warren_harding[&"start"]).size() == 1, "he says it once, not every pitch")
	d._begin_pitch(d.pitch_count() - 1)
	d.handle_verb(&"commit", true)
	d.go(&"belay")
	check(said.any(func(l: String) -> bool: return l in PartnerVoices.VOICES.warren_harding[&"top"]), "the last anchor gets a top-out line")


func test_figure() -> void:
	var route := load("res://data/routes/nutcracker.tres") as RouteData
	ClimbV2LeaderBot.kit_up(route)
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(route, 3)
	screen.auto_close = false
	add_child(screen)
	await _frames(3)
	var d := screen.director
	var art := screen.find_children("*", "ClimberArt", true, false)
	check(art.size() == 1, "the climber's art is up")
	if art.is_empty():
		return
	var climber := art[0] as ClimberArt
	var mate := climber.partner
	check(mate.present() and mate.look.id == "royal_robbins" and mate.visible, "Royal Robbins stands at the foot of the Nutcracker")
	d.handle_verb(&"commit", true)
	for i in 30:
		climber._step(0.05)
	var feet: Vector2 = mate.rig.tip[&"lf"]
	check(absf(feet.y - d.session.wall.start.y) < 0.1 and absf(mate.rig.hip.x - d.session.pose.hip.x) > 0.5, "on the ground, beside you (feet at %.2f m)" % feet.y)
	var off := {}
	for l: StringName in V2Pose.LIMBS:
		off[l] = snappedf((mate.rig.tip[l] as Vector2).distance_to(mate.rig.ends[l]), 0.001)
	check(mate.rig.contacts_met(0.06), "hands and feet where they should be (off by %s)" % str(off))
	check(mate.rope_from().size() == 2 and mate.rope_from()[0].distance_to(mate.rig.hip) < 0.2, "the rope runs from their belt through their hand")
	var before := var_to_str(d.session.pose.to_dict())
	var low := mate.rig.hip.y
	var fall := V2Fall.new()
	fall.drop_m = 5.0
	d.session.bus.send(&"fall_caught", [fall])
	var high := low
	# Through the whole fall (the lift comes with the catch) and a bit past it.
	for i in ceili((FallClock.catch_time(fall.drop_m) + 1.0) / 0.02):
		climber._step(0.02)
		high = maxf(high, mate.rig.hip.y)
	check(high > low + 0.2, "a catch lifts them off their feet (%.2f m)" % (high - low))
	for i in 60:
		climber._step(0.05)
	check(absf(mate.rig.hip.y - low) < 0.05, "and lets them down again")
	check(var_to_str(d.session.pose.to_dict()) == before, "none of it touches the climb")
	d._begin_pitch(d.pitch_count() - 1)
	d.handle_verb(&"commit", true)
	climber._step(0.05)
	check(mate.stance().y == d.session.wall.start.y and mate._stance != "ground", "a pitch up they belay from the anchor (%s)" % mate._stance)
	d.hang_at(d.session.wall.top - Vector2(0, 0.9))
	d.go(&"belay")
	climber._step(0.05)
	check(mate.mode == &"follow" and mate.rig.hip.y < d.session.pose.hip.y - 1.5, "at the belay they climb up to you from below")
	for i in 80:
		climber._step(0.05)
	check(mate.mode == &"cheer" and absf(mate.rig.hip.y - d.session.pose.hip.y) < 0.2, "and at the top they cheer beside you")
	screen.queue_free()
	await _frames(2)
	var boulder := load("res://data/routes/midnight_lightning.tres") as RouteData
	var bare := ClimbPartnerView.new()
	var s := ClimbSession.new()
	s.route = boulder
	bare.bind(s)
	check(not bare.present() and bare.rope_from().is_empty(), "a boulder has no belayer on the wall")
	bare.free()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


# ---------------------------------------------------------------- the music

func test_music_targets() -> void:
	var foot := ClimbMusic.targets({"exposure": 0.0, "fear": 0.0, "finale": 0.0})
	var high := ClimbMusic.targets({"exposure": 0.9, "fear": 0.0, "finale": 0.0})
	var scared := ClimbMusic.targets({"exposure": 0.9, "fear": 1.0, "finale": 0.0})
	var top := ClimbMusic.targets({"exposure": 0.9, "fear": 0.0, "finale": 1.0})
	check(foot.base == 1.0 and foot.height == 0.0 and foot.tune == 0.0 and foot.fear == 0.0, "at the foot only the quiet layer plays")
	check(high.height == 1.0 and high.fear == 0.0, "high up, the guitar is in")
	check(scared.fear == 1.0 and scared.height < 0.5, "run out and shaking, the heartbeat takes over")
	check(top.tune == 1.0, "the theme comes in at the top")
	check(ClimbMusic.targets({}).values().max() == 0.0, "and off the wall there's none of it")


func test_music() -> void:
	var lengths := {}
	for layer: String in ClimbMusic.LAYERS:
		var stream := Sound.loop_stream("music_climb_" + layer)
		lengths[layer] = [stream.loop_end, stream.mix_rate] if stream else null
	check(lengths.values().all(func(v: Variant) -> bool: return v != null and v == lengths.base), "the four layers are loops of one length (%s)" % str(lengths))
	var music := ClimbMusic.new()
	add_child(music)
	var get_stream := Sound.loop_stream
	var calm := {"exposure": 0.0, "fear": 0.0, "finale": 0.0}
	music.step(0.5, {}, 1.0, get_stream)
	check(not music.player.playing, "nothing plays off the wall")
	music.step(0.5, calm, 1.0, get_stream)
	check(not music.player.playing, "it waits a moment as the climb opens")
	for i in 80:
		music.step(0.1, calm, 1.0, get_stream)
	check(music.player.playing and music.level > 0.95 and music.levels.base > 0.95 and music.levels.height == 0.0, "then the quiet layer comes in")
	music.step(0.1, calm, 0.4, get_stream)
	check(music.player.volume_linear < 0.45, "a sting ducks it")
	for i in 100:
		music.step(0.1, {"exposure": 1.0, "fear": 1.0, "finale": 0.0}, 1.0, get_stream)
	check(music.levels.fear > 0.95 and music.levels.height < 0.5, "fear brings the heartbeat up")
	for i in 1400:
		music.step(0.1, calm, 1.0, get_stream)
	check(music.resting() and music.level < 0.05, "after a couple of rounds it rests")
	music.step(0.1, {"exposure": 1.0, "fear": 0.0, "finale": 1.0}, 1.0, get_stream)
	check(not music.resting(), "and the top wakes it")
	for i in 30:
		music.step(0.1, {}, 1.0, get_stream)
	check(not music.player.playing, "it fades out when the climb is over")
	music.release()
	music.queue_free()
	# The real screen tells Sound how the climb is going.
	var route := load("res://data/routes/snake_dike.tres") as RouteData
	ClimbV2LeaderBot.kit_up(route)
	var screen: ClimbScreenV2 = load("res://scenes/climb/climb_screen_v2.tscn").instantiate()
	screen.setup(route, 3)
	screen.auto_close = false
	add_child(screen)
	await _frames(3)
	var mode := Sound.ambience()
	Sound.set_ambience("world")
	var mood := Sound.climb_mood()
	check(mood.has("exposure") and mood.has("fear") and float(mood.exposure) < 0.1, "at the foot of a climb Sound hears how it's going (%s)" % str(mood))
	check(Sound.music_choice() == "", "and the day's music stays off the wall")
	screen.director._begin_pitch(4)
	screen.director.handle_verb(&"commit", true)
	screen.director.hang_at(screen.session.wall.top - Vector2(0, 0.9))
	await _frames(2)
	mood = Sound.climb_mood()
	check(float(mood.exposure) > 0.5 and float(mood.finale) > 0.9, "near the top of the last pitch it's high, and nearly over (%s)" % str(mood))
	screen.queue_free()
	await _frames(2)
	check(Sound.climb_mood().is_empty(), "off the wall there's nothing to hear")
	Sound.set_ambience(mode)
