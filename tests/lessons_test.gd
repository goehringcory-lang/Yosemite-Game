extends Node
## Headless test of the first-try lessons (Lessons): a lesson starts the
## first time, its card names the right keys or pad buttons, each step done
## turns green and hands over to the next, the last one marks it learned for
## good, holding the skip button puts it away, an unfinished lesson gives up
## after a few tries, Tips off runs it quietly, a veteran's counter skips it,
## a save keeps what's learned, and the activities report their steps (the
## fishing meter goes easy while its card is up).
## Run: godot --headless --path . res://tests/lessons_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://lessons_test_save.json"
	SaveManager.delete_save()
	Settings.prompts = Settings.Prompts.KEYBOARD
	Settings.tips = true
	Engine.time_scale = 4.0
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await _frames(3)
	# the first day's card would hold back the lessons out in the world
	var guide: FirstDay = world.get_node("FirstDay")
	guide.done = PackedStringArray(FirstDay.LESSONS)

	check(Lessons.learned.is_empty(), "a new game has every lesson to learn")
	for id: String in Lessons.LESSONS:
		for s: Dictionary in Lessons.LESSONS[id].steps:
			var kb: String = s.kb
			var pad: String = s.pad
			check(kb.length() <= 44 and pad.length() <= 44, "%s/%s fits the card (%d)" % [id, s.id, kb.length()])
			check(not ("—" in kb or "–" in kb), "%s/%s has no dashes" % [id, s.id])

	# the world's own dark-evening card would cut into these (no lamp yet)
	Lessons.learn("dark")
	Lessons.learn("headlamp")
	Lessons.learn("trips")
	Lessons.learn("camp")
	# and a bird calling the moment a lesson ends would start its own card, so
	# "then it goes" never saw the screen clear (CI, #587); its turn is below
	Lessons.learn("listen")

	# the card, step by step
	check(Lessons.begin("fishing"), "the first cast starts the fishing lesson")
	check(Lessons.current() == "fishing", "and it's the one under way")
	await _frames(3)
	check(Lessons.step() == "back", "the back cast comes first (got %s)" % Lessons.step())
	check(Lessons.text_for("fishing", "back") == "[E] Back cast: stop in the green", "it names the key")
	Settings.prompts = Settings.Prompts.GAMEPAD
	check(Lessons.text_for("fishing", "back") == "[A] Back cast: stop in the green", "and the pad's button")
	check(Lessons.skip_text() == "Hold [L3] Got it", "and the pad's skip")
	Settings.prompts = Settings.Prompts.KEYBOARD
	check(Lessons.skip_text() == "Hold [Tab] Got it", "Tab puts it away on a keyboard")
	await _seconds(0.3)
	check(Lessons._card.modulate.a > 0.5, "the card is up over the screen")
	check(Lessons.teaching("fishing", "back"), "the activity knows it's teaching the back cast")
	Lessons.did("fishing", "back")
	await _frames(2)
	check(Lessons._line.text == "[E] Back cast: stop in the green" and Lessons._finishing == "back", "the line stays a moment, done (green)")
	check(not Lessons.teaching("fishing"), "and nothing goes easy while it's green")
	await _seconds(1.0)
	check(Lessons.step() == "forward", "then the forward cast (got %s)" % Lessons.step())
	Lessons.did("fishing", "forward")
	Lessons.did("fishing", "reel")
	check(Lessons.knows("fishing"), "every step done: learned")
	await _seconds(0.2)
	check(Lessons._line.text == "Got it!", "the card says so")
	await _until(func() -> bool: return Lessons.current() == "", 4.0)
	check(Lessons.current() == "", "then it goes")
	check(not Lessons.begin("fishing"), "and a learned lesson never comes back")

	# skipping
	check(Lessons.begin("skiing"), "the first run starts the skiing lesson")
	await _seconds(0.2)
	Input.action_press("skip_lesson")
	await _until(func() -> bool: return Lessons.knows("skiing"), 3.0)
	Input.action_release("skip_lesson")
	check(Lessons.knows("skiing") and Lessons.current() == "", "holding the skip button puts it away for good")

	# waiting (between walks) and a lesson left unfinished
	check(Lessons.begin("slackline"), "the slackline lesson starts")
	Lessons.wait(true)
	await _seconds(0.3)
	check(Lessons._card.modulate.a < 0.1 and not Lessons.teaching("slackline"), "waiting tucks the card away")
	Lessons.wait(false)
	for i in Lessons.MAX_TRIES:
		check(not Lessons.knows("slackline"), "not learned after %d unfinished tries" % i)
		Lessons.begin("slackline")
		Lessons.stop("slackline")
	check(Lessons.knows("slackline"), "but %d unfinished tries is enough: it stops asking" % Lessons.MAX_TRIES)

	# steps that just don't get reported move on by themselves
	Lessons.begin("volleyball")
	await _frames(2)
	Lessons._step_time = Lessons.STEP_TIMEOUT
	await _frames(2)
	check("serve" in Lessons._done, "a step left on the card too long moves on")
	Lessons.stop("volleyball")

	# Tips off: no card, but steps still count
	Settings.tips = false
	check(not Lessons.begin("cables"), "with Tips off no card comes up")
	check(Lessons.current() == "cables", "but the lesson runs quietly")
	Lessons.did("cables", "pull")
	Lessons.did("cables", "perfect")
	check(Lessons.knows("cables"), "so doing it still counts")
	Settings.tips = true

	# an old save that's been out on the line before
	Lessons.learned.erase("slackline")
	Perks.note("slackline_crossings", 5)
	check(not Lessons.begin("slackline") and Lessons.knows("slackline"), "a veteran's counter marks it learned without a word")

	# out in the world: the field log, done by opening its tab
	Lessons.learned.erase("listen")
	check(Lessons.begin("listen"), "the field log lesson starts out in the world")
	check(not Lessons.begin("fishing"), "learned lessons don't cut in")
	Lessons.did("listen", "still")
	await _seconds(1.0)
	check(Lessons.step() == "look", "then a look in the field log")
	var journal: Journal = get_tree().get_first_node_in_group("journal")
	journal.open(Journal.Tab.WILDLIFE)
	await _frames(3)
	check(Lessons.knows("listen"), "opening the Wildlife tab finishes it")
	journal.close()
	await _seconds(0.5)
	Lessons.learned.erase("trading")
	Lessons.begin("lower")
	check(not Lessons.begin("press") and Lessons.current() == "lower", "a lesson in the world never cuts into an activity's")
	Lessons.stop("lower")

	# the first ride, most likely on the first day: its tips go before that card
	guide.start_new_game()
	await _until(func() -> bool: return guide.current() != "" and guide._shown(), 3.0)
	check(guide.current() != "" and guide._shown(), "the first day's card is up")
	Lessons.begin("press")
	await _seconds(0.5)
	check(Lessons._card.modulate.a < 0.1, "most lessons wait while it is")
	Lessons.stop("press")
	Lessons.begin("bike")
	await _until(func() -> bool: return Lessons._card.modulate.a > 0.9, 3.0)
	check(Lessons._card.modulate.a > 0.9 and Lessons.step() == "fast" and not guide._shown(), "but on a bike its tips take that place (got '%s')" % Lessons.step())
	Lessons.did("bike", "bell")
	Lessons.did("bike", "fast")
	Lessons.did("bike", "coast")
	await _until(func() -> bool: return guide._shown(), 6.0)
	check(Lessons.knows("bike") and guide._shown(), "and once you've got it, the first day's card is back")
	guide.done = PackedStringArray(FirstDay.LESSONS)
	guide._current = ""
	# and with that card gone for good, the quest's own card gives up the corner
	var quest_card := world.find_child("ObjectiveLine", true, false) as ObjectiveLine
	quest_card._remaining = 30.0
	await _until(func() -> bool: return quest_card.modulate.a > 0.9, 5.0)
	check(quest_card.modulate.a > 0.9, "the quest's card has the corner to itself")
	Lessons.learned.erase("bike")
	Lessons.begin("bike")
	await _until(func() -> bool: return Lessons._card.modulate.a > 0.9 and quest_card.modulate.a < 0.1, 5.0)
	check(Lessons._card.modulate.a > 0.9 and quest_card.modulate.a < 0.1, "until a tip is up there: one card at a time")
	Lessons.skip()
	quest_card._remaining = 0.0

	# the fishing screen reports its steps, and goes easy while teaching
	Lessons.learned.erase("fishing")
	Lessons.begin("fishing")
	await _frames(3)
	var game := FishingMinigame.new()
	get_tree().root.add_child(game)
	game.start({"id": "rainbow_trout", "fight": 0.3}, 7)
	var easy := game.window()
	check(is_equal_approx(easy, FishingMinigame.WINDOW * Settings.room() * FishingMinigame.LESSON_ROOM), "the green is wider on the first cast (%.2f)" % easy)
	game._grace = 0.0
	game.meter_pos = game.meter_center
	game.press()
	check(game.back_cast != "miss" and "back" in Lessons._done, "a back cast in the green ticks the step")
	game.queue_free()
	Lessons.stop("fishing")
	check(not Lessons.knows("fishing") and "fishing" in Lessons.tries, "a cast that ends early counts a try")
	Lessons.learn("fishing")
	var plain := FishingMinigame.new()
	get_tree().root.add_child(plain)
	plain.start({"id": "rainbow_trout", "fight": 0.3}, 7)
	check(is_equal_approx(plain.window(), FishingMinigame.WINDOW * Settings.room()), "once learned, the green is its usual width")
	plain.queue_free()

	# the slackline screen: a walk teaches the lean
	Lessons.learned.erase("slackline")
	Perks.stats.erase("slackline_crossings")
	var line: Node = load("res://scripts/slackline/slackline_minigame.gd").new()
	line.setup(3)
	get_tree().root.add_child(line)
	await _frames(2)
	line.begin(SlacklineState.LINES[0].id)
	check(Lessons.current() == "slackline" and not Lessons.teaching("slackline"), "the slackline lesson waits through the 'Ready'")
	line.go()
	await _frames(2)
	check(Lessons.teaching("slackline", "lean"), "and comes up once you're walking")
	check(Lessons.text_for("slackline", "lean").begins_with("[A/D]"), "the lesson uses the movement keys")
	Settings.set_key("left", KEY_K)
	check(Lessons.text_for("slackline", "lean").begins_with("[K/D]"), "the lesson follows a custom lean key")
	Settings.reset_keys()
	Settings.prompts = Settings.Prompts.GAMEPAD
	check(Lessons.text_for("slackline", "lean").begins_with("[Stick]"), "the lesson switches to the stick")
	check(Lessons.text_for("slackline", "walk").contains("[Stick] up"), "for stepping too")
	Settings.prompts = Settings.Prompts.KEYBOARD
	check(Lessons.text_for("slackline", "walk").contains("[W]") and Lessons.text_for("slackline", "settle").contains("[S]"), "stepping and soft knees name their keys")
	line.state.progress = 0.5
	line.state.lean = 0.0
	check(line.state.can_trick() and not line._offer_trick(), "the balance lesson has priority over tricks")
	Lessons.skip()
	check(line._offer_trick(), "a steady walker can see the trick after the lesson")
	line.state.lean = 0.9
	check(not line._offer_trick(), "a wobble clears the trick suggestion")
	line.leave()
	await _frames(2)
	check(Lessons.current() == "", "leaving the lines ends it for now")

	# the weekly gift limit: a card after the first gift, done by a second person's
	Lessons.learned.erase("gifts")
	Friendship.gifted = {}
	Friendship.gifted["clark"] = Friendship.today()
	GiftGiving._teach_limit("clark")
	check(Lessons.current() == "gifts" and not Lessons.knows("gifts"), "the first gift starts the weekly-limit tip")
	check(Lessons.text_for("gifts", "other") == "[G] Give someone else a gift too", "it names the gift key")
	Settings.prompts = Settings.Prompts.GAMEPAD
	check(Lessons.text_for("gifts", "other") == "[LB] Give someone else a gift too", "and the pad's button")
	Settings.prompts = Settings.Prompts.KEYBOARD
	Friendship.gifted["wren"] = Friendship.today()
	GiftGiving._teach_limit("wren")
	check(Lessons.knows("gifts"), "a gift to a second person finishes it")
	await _until(func() -> bool: return Lessons.current() == "", 4.0)
	Lessons.learned.erase("gifts")
	Friendship.gifted = {"clark": 1, "wren": 1, "ranger": 1}
	GiftGiving._teach_limit("clark")
	check(Lessons.knows("gifts") and Lessons.current() == "", "an old save that has given to three people never sees it")
	Friendship.gifted = {}

	# food spoiling: a card when something that won't keep comes into the pack
	Lessons.learned.erase("spoil")
	Perks.stats.erase("food_spoiled")
	Cooking.discovered = {}
	Larder.teach_spoiling()
	check(Lessons.current() == "spoil", "the spoiling tip starts for a new cook")
	check(Lessons.text_for("spoil", "look") == "[B] See how long your food keeps", "it names the backpack key")
	Lessons.stop("spoil")
	Lessons.begin("spoil")
	Inventory.add("wild_strawberry", 2)
	check(Lessons.current() == "spoil", "forage that spoils fast keeps it going")
	Inventory.remove("wild_strawberry", 1)
	check("use" in Lessons._done, "using some up before it spoils ticks the step")
	Lessons.stop("spoil")
	Lessons.learned.erase("spoil")
	Lessons.begin("spoil")
	var journal2: Journal = get_tree().get_first_node_in_group("journal")
	journal2.open(Journal.Tab.BACKPACK)
	await _frames(3)
	check("look" in Lessons._done, "opening the backpack ticks the look")
	journal2.close()
	Lessons.stop("spoil")
	Lessons.learned.erase("spoil")
	Cooking.discovered = {"a": {}, "b": {}, "c": {}}
	Larder.teach_spoiling()
	check(Lessons.knows("spoil") and Lessons.current() == "", "an old save with dishes cooked never sees it")
	Cooking.discovered = {}
	Lessons.learned.erase("spoil")
	Perks.note("food_spoiled", 2)
	Larder.teach_spoiling()
	check(Lessons.knows("spoil"), "nor does someone who has lost food twice")
	Perks.stats.erase("food_spoiled")
	Lessons.learned.erase("spoil")
	Inventory.remove("wild_strawberry", Inventory.count("wild_strawberry"))
	Inventory.add("wild_strawberry", 1)
	Larder.batches["wild_strawberry"] = [1]
	Lessons.learned.erase("spoil")
	Larder._on_day_started()
	check(Lessons.current() == "spoil" and Perks.stat("food_spoiled") == 1, "food lost overnight starts the tip and is counted")
	Lessons.stop("spoil")

	# Replay lessons: everything comes back, even for a veteran
	Lessons.learn("fishing")
	Perks.note("casts", 9)
	check(Lessons.learned_count() > 0, "some lessons are learned")
	var pause: PauseMenu = get_tree().get_first_node_in_group("pause_menu")
	check(pause != null, "the pause menu is there")
	check(pause._setting_value(PauseMenu.Setting.REPLAY_LESSONS).ends_with("learned"), "the Replay lessons row counts what's learned")
	pause.change_setting(PauseMenu.Setting.REPLAY_LESSONS, 1)
	check(Lessons.learned_count() == 0 and Lessons.tries.is_empty(), "Replay lessons clears every lesson learned")
	check(pause._setting_value(PauseMenu.Setting.REPLAY_LESSONS) == "all to learn", "and the row says so")
	check(Lessons.begin("fishing"), "a veteran's counters don't hide a replayed lesson")
	Lessons.stop("fishing")
	Lessons.learn("fishing")
	check(Lessons.replayed.has("fishing") == false and Lessons.replayed.has("skiing"), "a replayed lesson that's learned again goes back to counting")
	var again := Lessons.save_data()
	Lessons.load_data(JSON.parse_string(JSON.stringify(again)))
	check(Lessons.replayed.has("skiing"), "a save keeps what's waiting to replay")
	Lessons.start_new_game()
	check(Lessons.replayed.is_empty(), "a new game starts clean")

	# a save keeps what's learned
	var learned := Lessons.learned.duplicate()
	var data := Lessons.save_data()
	Lessons.start_new_game()
	check(Lessons.learned.is_empty(), "a new game forgets")
	Lessons.load_data(JSON.parse_string(JSON.stringify(data)))
	check(Lessons.learned == learned, "and a save brings them back")
	Lessons.load_data({})
	check(Lessons.learned.is_empty(), "a save from before lessons has them all to learn")

	# the headlamp lessons: the dark-evening card says how to earn one, and the
	# lamp's first click-on is the whole "headlamp" lesson
	Lessons.start_new_game()
	# (that's forgotten the listening card too, and a night call would start it
	# in place of this one: see the top)
	Lessons.learn("listen")
	# the lamp puts the dark card away once it's light, and the morning gets on
	# while this runs: make it night
	var clock := [GameClock.minutes, GameClock.paused]
	GameClock.minutes = 22 * 60
	GameClock.paused = true
	await _until(func() -> bool: return PlayerHeadlamp.darkness(get_tree()) >= PlayerHeadlamp.ON_DARK, 5.0)
	check(Lessons.LESSONS.has("dark") and Lessons.LESSONS.has("headlamp"), "the headlamp lessons exist")
	check(Lessons.begin("dark"), "a first dark evening without a lamp starts the dark card")
	await _frames(3)
	check(Lessons.step() == "look", "it points at the logbook")
	check("Headlamp" in Lessons.text_for("dark", "look"), "and says what to earn")
	Lessons.stop("dark")
	Lessons.learn("dark")
	check(Lessons.begin("headlamp"), "the lamp's first put-on starts its card")
	Lessons.did("headlamp", "on")
	check(Lessons.knows("headlamp"), "the click is the whole lesson")
	GameClock.minutes = clock[0]
	GameClock.paused = clock[1]

	# the Replay row saved the settings: put back the defaults for the next test
	Settings.prompts = Settings.Prompts.AUTO
	Settings.tips = true
	Settings.save()
	Engine.time_scale = 1.0
	SaveManager.delete_save()
	print("lessons_test: %d failed" % failures)
	get_tree().quit(failures)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Waits until [param done] is true, or [param most] seconds.
## A frame counts for a tenth of a second at most: this wakes on
## process_frame, before Lessons' own _process, so one long frame on a slow
## machine (at 4x time) used the whole wait up before Lessons saw it, and
## "then it goes" failed with the card about to go (CI, after #462).
func _until(done: Callable, most: float) -> void:
	var left := most
	while left > 0.0 and not done.call():
		await get_tree().process_frame
		left -= minf(get_process_delta_time(), 0.1)
	# let everything else run the frame this woke on
	if not done.call():
		await get_tree().process_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout
