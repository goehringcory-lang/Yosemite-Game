extends Node
## Headless test of the calendar and clock (scripts/autoload/game_clock.gd):
## day / season / year rollover, the curfew cap, nights spent on a wall, the
## clock and date strings, the moon, the hour ranges that wrap past midnight,
## the Firefall / moonbow / Horsetail windows, the travel cutoff and the
## save round trip. Nothing here loads the world.
## Run: godot --headless --path . res://tests/game_clock_test.tscn
## Exit code is the number of failed checks.

var failures := 0
var day_signals := []
var curfews := 0
var ticks := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func at(season: int, day: int, hour: int, minute := 0, year := 1) -> void:
	GameClock.year = year
	GameClock.season = season
	GameClock.day = day
	GameClock.minutes = hour * 60 + minute


func _ready() -> void:
	await get_tree().process_frame
	var saved := GameClock.save_data()
	GameClock.paused = true
	GameClock.day_started.connect(func(d, s, y): day_signals.append([d, s, y]))
	GameClock.curfew_reached.connect(func(): curfews += 1)
	GameClock.time_changed.connect(func(_h, _m): ticks += 1)
	test_rollover()
	test_advance()
	test_nights()
	test_strings()
	test_moon()
	test_ranges()
	test_events()
	test_travel_cutoff()
	test_save_round_trip()
	GameClock.load_data(saved)
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_rollover() -> void:
	at(GameClock.Season.SPRING, 5, 14)
	day_signals.clear()
	GameClock.start_new_day()
	check(GameClock.day == 6 and GameClock.season == GameClock.Season.SPRING, "a new day moves the date on by one")
	check(GameClock.minutes == GameClock.DAY_START_HOUR * 60, "a new day starts at 6 AM")
	check(day_signals == [[6, GameClock.Season.SPRING, 1]], "day_started carries the new date")
	at(GameClock.Season.SPRING, GameClock.DAYS_PER_SEASON, 23)
	GameClock.start_new_day()
	check(GameClock.day == 1 and GameClock.season == GameClock.Season.SUMMER, "the last day of spring rolls into summer day 1")
	at(GameClock.Season.WINTER, GameClock.DAYS_PER_SEASON, 23)
	GameClock.start_new_day()
	check(GameClock.day == 1 and GameClock.season == GameClock.Season.SPRING and GameClock.year == 2, "the last day of winter rolls into spring of the next year")
	# every season in turn, four seasons per year
	at(GameClock.Season.SPRING, 1, 6)
	for i in GameClock.DAYS_PER_SEASON * 4:
		GameClock.start_new_day()
	check(GameClock.day == 1 and GameClock.season == GameClock.Season.SPRING and GameClock.year == 2, "112 days make exactly one year")


func test_advance() -> void:
	at(GameClock.Season.SPRING, 1, 6)
	ticks = 0
	GameClock.advance_minutes(45)
	check(GameClock.hour == 6 and GameClock.minute == 45 and ticks == 1, "advance_minutes moves the clock and signals once")
	GameClock.advance_minutes(75)
	check(GameClock.hour == 8 and GameClock.minute == 0, "minutes carry over into the next hour")
	curfews = 0
	at(GameClock.Season.SPRING, 1, 25, 50)
	GameClock.advance_minutes(60)
	check(GameClock.minutes == GameClock.PASS_OUT_HOUR * 60, "the clock stops at the curfew (2 AM)")
	check(curfews == 1, "reaching the curfew fires curfew_reached")
	check(GameClock.hour == 2, "past midnight the hour reads 2, not 26")
	check(GameClock.day == 1, "the date doesn't change at midnight, only when you sleep")


func test_nights() -> void:
	at(GameClock.Season.SUMMER, 10, 8)
	day_signals.clear()
	var passed_out := GameClock.advance_through_nights(60 * 24 + 120, 1)
	check(GameClock.day == 11 and day_signals.size() == 1, "a night on the wall turns one day over")
	check(not passed_out, "a climb that ends mid-morning doesn't pass you out")
	check(GameClock.minutes == 10 * 60, "and lands at the right time of day")
	check(not GameClock.on_the_wall, "on_the_wall is cleared once the nights have turned")
	at(GameClock.Season.SUMMER, 10, 20)
	passed_out = GameClock.advance_through_nights(60 * 24 + 7 * 60, 1)
	check(passed_out, "a climb that runs past the curfew passes you out")
	at(GameClock.Season.SUMMER, 28, 8)
	day_signals.clear()
	GameClock.advance_through_nights(3 * 24 * 60, 3)
	check(GameClock.season == GameClock.Season.FALL and GameClock.day == 3 and day_signals.size() == 3, "nights on a wall cross a season edge")


func test_strings() -> void:
	at(GameClock.Season.SPRING, 1, 0)
	check(GameClock.get_time_string() == "12:00 AM", "midnight reads 12:00 AM")
	at(GameClock.Season.SPRING, 1, 12)
	check(GameClock.get_time_string() == "12:00 PM", "noon reads 12:00 PM")
	at(GameClock.Season.SPRING, 1, 14, 5)
	check(GameClock.get_time_string() == "2:05 PM", "minutes are zero-padded")
	at(GameClock.Season.SPRING, 1, 25, 30)
	check(GameClock.get_time_string() == "1:30 AM", "25:30 reads 1:30 AM")
	at(GameClock.Season.SPRING, 1, 6)
	check(GameClock.get_date_string() == "Spring 1 (Mon)", "day 1 is a Monday")
	at(GameClock.Season.WINTER, 28, 6)
	check(GameClock.get_date_string() == "Winter 28 (Sun)", "day 28 is a Sunday: weeks line up with seasons")
	at(GameClock.Season.FALL, 10, 6)
	check(GameClock.get_date_string() == "Fall 10 (Wed)", "weekday follows the day of the season")


func test_moon() -> void:
	check(is_equal_approx(GameClock.moon_phase(GameClock.FULL_MOON_DAY), 0.5), "the moon is full (0.5) on the full-moon day")
	check(is_equal_approx(GameClock.moon_phase(GameClock.DAYS_PER_SEASON), 0.0), "the moon is new again at the end of the season")
	check(GameClock.is_full_moon(13) and GameClock.is_full_moon(14) and GameClock.is_full_moon(15), "days 13 to 15 are full moon")
	check(not GameClock.is_full_moon(12) and not GameClock.is_full_moon(16), "days 12 and 16 are not")
	at(GameClock.Season.FALL, 14, 20)
	check(GameClock.is_full_moon() and is_equal_approx(GameClock.moon_phase(), 0.5), "the default is today's date")
	var p := GameClock.get_day_progress()
	check(p >= 0.0 and p < 1.0, "day progress stays in 0..1")
	at(GameClock.Season.FALL, 14, 12)
	check(absf(GameClock.get_day_progress() - 0.5) < 0.01, "noon is half way through the day")
	at(GameClock.Season.FALL, 14, 26)
	check(GameClock.get_day_progress() < 0.1, "after midnight the progress wraps round to the start")


func test_ranges() -> void:
	at(GameClock.Season.SPRING, 1, 10)
	check(GameClock.hour_in_range(8, 12) and not GameClock.hour_in_range(11, 13), "a plain range includes its start and stops before its end")
	at(GameClock.Season.SPRING, 1, 12)
	check(not GameClock.hour_in_range(8, 12), "the end hour is excluded")
	for h in [21, 23, 24, 25]:
		at(GameClock.Season.SPRING, 1, h)
		check(GameClock.hour_in_range(21, 2), "%d o'clock is inside 21 to 2" % h)
	for h in [2, 12, 20]:
		at(GameClock.Season.SPRING, 1, h)
		check(not GameClock.hour_in_range(21, 2), "%d o'clock is outside 21 to 2" % h)


func test_events() -> void:
	at(GameClock.Season.SUMMER, 5, 21, 0)
	check(GameClock.is_firefall_time(), "the Firefall starts at 9 PM in summer")
	at(GameClock.Season.SUMMER, 5, 21, GameClock.FIREFALL_MINUTES - 1)
	check(GameClock.is_firefall_time(), "and runs for its fifteen minutes")
	at(GameClock.Season.SUMMER, 5, 21, GameClock.FIREFALL_MINUTES)
	check(not GameClock.is_firefall_time(), "then stops")
	at(GameClock.Season.SUMMER, 5, 20, 59)
	check(not GameClock.is_firefall_time(), "not before 9 PM")
	at(GameClock.Season.FALL, 5, 21, 5)
	check(not GameClock.is_firefall_time(), "never outside summer")
	at(GameClock.Season.SPRING, 14, 22)
	check(GameClock.is_moonbow_time(), "moonbow: spring, full moon, 10 PM")
	at(GameClock.Season.SPRING, 14, 25)
	check(GameClock.is_moonbow_time(), "moonbow still going at 1 AM")
	at(GameClock.Season.SPRING, 14, 26)
	check(not GameClock.is_moonbow_time(), "moonbow over at 2 AM")
	at(GameClock.Season.SPRING, 5, 22)
	check(not GameClock.is_moonbow_time(), "no moonbow without a full moon")
	at(GameClock.Season.SUMMER, 14, 22)
	check(not GameClock.is_moonbow_time(), "no moonbow outside spring")
	# Horsetail: only winter days 17-28, 5:20-5:50 PM, and only when clear
	for d in range(1, GameClock.DAYS_PER_SEASON + 1):
		at(GameClock.Season.WINTER, d, 17, 30)
		var w := Weather.park_today()
		var clear: bool = w.snow <= 0.0 and w.rain <= 0.0 and w.clouds <= 0.7
		var expect: bool = clear and d >= GameClock.HORSETAIL_DAYS.x and d <= GameClock.HORSETAIL_DAYS.y
		if GameClock.is_horsetail_time() != expect:
			check(false, "Horsetail on winter day %d at 5:30 PM should be %s" % [d, expect])
			return
	check(true, "Horsetail follows the date window and the day's weather on every winter day")
	at(GameClock.Season.WINTER, 20, 17, 30)
	var lit_ok := true
	for hm in [[17, 0], [17, 19], [17, 50], [18, 0]]:
		at(GameClock.Season.WINTER, 20, hm[0], hm[1])
		lit_ok = lit_ok and not GameClock.is_horsetail_time()
	check(lit_ok, "Horsetail never lights outside 5:20 to 5:50 PM")
	at(GameClock.Season.SUMMER, 20, 17, 30)
	check(not GameClock.is_horsetail_time(), "Horsetail never lights outside winter")


func test_travel_cutoff() -> void:
	var saved_gear: Dictionary = Gear.save_data()
	Gear.start_new_game()
	at(GameClock.Season.SPRING, 1, 24)
	var without := GameClock.is_too_late_for(70)
	check(without, "a 70-minute trip at midnight arrives past the 1 AM cutoff")
	check(not GameClock.is_too_late_for(30), "a 30-minute trip at midnight still makes it")
	at(GameClock.Season.SPRING, 1, 9)
	check(not GameClock.is_too_late_for(600), "mid-morning, a ten-hour trip is fine")
	at(GameClock.Season.SPRING, 1, 24)
	Gear.add("headlamp")
	check(not GameClock.is_too_late_for(70), "with a headlamp the same trip is allowed an hour later")
	check(GameClock.is_too_late_for(130), "but not forever")
	Gear.load_data(saved_gear)


func test_save_round_trip() -> void:
	at(GameClock.Season.FALL, 19, 15, 40, 3)
	var data := GameClock.save_data()
	# through JSON, the way a save file does it: numbers come back as floats
	var back: Dictionary = JSON.parse_string(JSON.stringify(data))
	at(GameClock.Season.SPRING, 1, 6)
	GameClock.load_data(back)
	check(GameClock.day == 19 and GameClock.season == GameClock.Season.FALL and GameClock.year == 3 and GameClock.minutes == 15 * 60 + 40, "save and load keep the whole date and time through JSON")
	check(GameClock.day is int and GameClock.minutes is int, "loaded values are ints again, not floats")
	GameClock.load_data({})
	check(GameClock.day == 1 and GameClock.season == GameClock.Season.SPRING and GameClock.year == 1 and GameClock.minutes == GameClock.DAY_START_HOUR * 60, "an empty save loads as the first morning")
