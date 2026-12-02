extends Node
## Headless test of the living nature round the player: the alarm that goes
## round the birds and squirrels (Critters.alarm: a flushed bird's ripple, a
## scolding jay, a deer bounding off, a hawk's shadow), the birds overhead
## (SkyLife: who flies where and when, the hawk that freezes the meadow),
## the small lives (SmallLife: grasshoppers, dragonflies, midges, rising
## trout, glowworms) and the fireflies that are gone from the summer nights.
## Run: godot --headless --path . res://tests/nature_life_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://nature_life_test_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true
	Weather.today()
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.2}
	Wind.enabled = false

	test_alarm(world)
	test_jay(world)
	test_hawk(world)
	test_deer(world)
	test_weather_shifts()
	test_sky(world)
	test_small(world)
	test_no_fireflies(world)

	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _critters(world: Node) -> Critters:
	var critters: Critters = world.find_children("*", "Critters", true, false)[0]
	critters.set_process(false)
	critters._birds.clear()
	critters._squirrels.clear()
	return critters


## Runs the birds and squirrels for [param seconds] with the player at
## [param player].
func _run(critters: Critters, player: Vector2, seconds: float) -> void:
	for i in int(seconds / 0.05):
		for bird in critters._birds:
			critters._update_bird(bird, 0.05, player)
		for squirrel in critters._squirrels:
			critters._update_squirrel(squirrel, 0.05, player, true)


func test_alarm(world: Node) -> void:
	GameClock.season = GameClock.Season.SUMMER
	_fair()
	GameClock.minutes = 8 * 60
	var critters := _critters(world)
	var far := Vector2(100000, 100000)
	var here: Vector2 = world.player.global_position + Vector2(400, 0)
	var flushed := critters.add_bird("robin", here)
	var near := critters.add_bird("junco", here + Vector2(40, 10))
	var nearer := critters.add_bird("junco", here + Vector2(-20, 0))
	var distant := critters.add_bird("junco", here + Vector2(300, 0))
	var woodpecker := critters.add_bird("acorn_woodpecker", here + Vector2(30, -30))
	woodpecker.state = "cling"
	woodpecker.time = 5.0
	critters._take_off(flushed, here + Vector2(-60, 0))
	check(near.has("spook") and nearer.has("spook"), "a flushed bird sends the little birds near it off too")
	check(not distant.has("spook"), "but not one far off")
	check(woodpecker.state == "cling" and not woodpecker.has("spook"), "a woodpecker on its trunk sits tight")
	check(float(nearer.spook) <= float(near.spook) + 0.25, "the nearest go first, in a ripple")
	_run(critters, far, 0.8)
	check(near.state == "fly" and nearer.state == "fly", "they've flown")
	check(near.get("low", false) and near.vel.y > -FLY_UP_LOW, "low, into cover, not up and away")
	check(distant.state != "fly", "the one far off is still feeding")


const FLY_UP_LOW := 60.0


func test_jay(world: Node) -> void:
	var critters := _critters(world)
	var player: Vector2 = world.player.global_position
	var flee := Critters.flee_distance() * float(Critters.BIRDS.stellers_jay.get("flee", 1.0))
	var jay := critters.add_bird("stellers_jay", player + Vector2(flee * 1.8, 0))
	var junco := critters.add_bird("junco", player + Vector2(flee * 1.8 + 50, 20))
	var gray := critters.add_squirrel("western_gray_squirrel", player + Vector2(flee * 1.8 + 120, -10))
	gray.alert = false
	jay.time = 0.0
	_run(critters, player, 0.1)
	check(jay.state == "scold", "a Steller's jay that sees you coming scolds (%s)" % jay.state)
	check(junco.has("spook") or junco.state == "fly", "and the juncos near it take the hint")
	check(gray.alert or gray.state == "flee", "and the squirrel sits up or runs")
	check(jay.facing == (1 if player.x >= jay.pos.x else -1), "it faces you while it scolds")
	_run(critters, player, 2.5)
	check(jay.state != "fly", "it doesn't fly off just for scolding")
	check(jay.get("scolded", false), "and only scolds the once")
	# a chickaree chatters
	critters._birds.clear()
	critters._squirrels.clear()
	var chickaree := critters.add_squirrel("douglas_squirrel", player + Vector2(Critters.squirrel_flee() * 1.4, 0))
	var rolled := false
	for i in 80:
		chickaree.time = 0.0
		critters._update_squirrel(chickaree, 0.05, player, true)
		if chickaree.state == "call":
			rolled = true
			break
	check(rolled, "a Douglas squirrel chatters at you from close by (%s %s)" % [chickaree.state, chickaree.get("scolded", false)])


func test_hawk(world: Node) -> void:
	var critters := _critters(world)
	var far := Vector2(100000, 100000)
	var here: Vector2 = world.player.global_position + Vector2(500, 0)
	var robin := critters.add_bird("robin", here)
	var junco := critters.add_bird("junco", here + Vector2(30, 0))
	var marmot := critters.add_squirrel("yellow_bellied_marmot", here + Vector2(110, 0))
	var ground := critters.add_squirrel("california_ground_squirrel", here + Vector2(20, 20))
	var heard := critters.alarm(here, SkyLife.HAWK_ALARM, "air")
	check(heard == 4, "a hawk's shadow is heard by all four under it (%d)" % heard)
	check(robin.state == "freeze" and junco.state == "freeze", "the birds freeze")
	check(ground.state == "flee", "a ground squirrel right under it bolts for its hole")
	check(marmot.alert and marmot.state == "sit", "one further off sits bolt upright")
	_run(critters, far, 3.0)
	check(robin.state == "fly" and robin.get("low", false), "then the birds dive for cover")
	# the hawk going over does it
	critters._birds.clear()
	critters._squirrels.clear()
	var sky: SkyLife = world.find_children("*", "SkyLife", true, false)[0]
	sky.set_process(false)
	sky._birds.clear()
	var view := sky._view()
	var bird := critters.add_bird("junco", view.get_center() + Vector2(0, 40))
	var hawk: Dictionary = sky.send("red_tailed_hawk", view)[0]
	hawk.pos = view.get_center()
	sky._update(hawk, 0.05, view)
	check(hawk.alarmed and bird.state == "freeze", "a red-tail circling over freezes the junco below")


func test_deer(world: Node) -> void:
	var critters := _critters(world)
	var deer: Deer = world.find_children("*", "Deer", true, false)[0]
	deer.set_process(false)
	var at: Vector2 = world.player.global_position + Vector2(300, 0)
	var doe := deer.add_group(at, at + Vector2(400, 0))
	var junco := critters.add_bird("junco", at + Vector2(40, 0))
	var calm := critters.add_bird("junco", at + Vector2(400, 0))
	deer._leave(doe, world.player.global_position, deer.walk_speed)
	check(not junco.has("spook"), "a deer walking off leaves the birds be")
	deer._leave(doe, world.player.global_position, deer.bolt_speed)
	check(junco.has("spook"), "a deer bounding off startles the birds near it")
	check(not calm.has("spook"), "but not those far off")
	deer._clear()


func test_weather_shifts() -> void:
	GameClock.season = GameClock.Season.SUMMER
	_fair()
	GameClock.minutes = 8 * 60
	var usual := Critters.bird_cap()
	check(usual >= 1, "birds about on a summer morning")
	GameClock.season = GameClock.Season.WINTER
	_fair()
	check(Critters.bird_cap() < usual, "fewer in winter")
	GameClock.season = GameClock.Season.SUMMER
	_fair()
	check(Critters.SQUIRRELS.yellow_bellied_marmot.get("max_f", 999.0) < 90.0, "marmots go down their burrows in the heat")


## Fair weather on whatever day it is now.
func _fair() -> void:
	Weather.park_today()
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.2}


func test_sky(world: Node) -> void:
	var sky: SkyLife = world.find_children("*", "SkyLife", true, false)[0]
	GameClock.minutes = 12 * 60
	GameClock.season = GameClock.Season.SUMMER
	_fair()
	check(SkyLife.can_fly("white_throated_swift", "el_capitan_meadow", false), "swifts over El Capitan in summer")
	check(not SkyLife.can_fly("white_throated_swift", "cooks_meadow_none", false), "but only under the big walls")
	GameClock.season = GameClock.Season.WINTER
	_fair()
	_fair()
	check(not SkyLife.can_fly("white_throated_swift", "el_capitan_meadow", false), "and gone south for the winter")
	check(SkyLife.can_fly("common_raven", "el_capitan_meadow", false), "ravens all year")
	check(not SkyLife.can_fly("turkey_vulture", "el_capitan_meadow", false), "no vultures in winter")
	GameClock.season = GameClock.Season.SUMMER
	_fair()
	check(not SkyLife.can_fly("violet_green_swallow", "el_capitan_meadow", false), "swallows only over open meadow and water")
	check(SkyLife.can_fly("violet_green_swallow", "el_capitan_meadow", true), "and there they are")
	GameClock.minutes = 7 * 60
	check(not SkyLife.can_fly("turkey_vulture", "el_capitan_meadow", false), "no vultures till the morning's thermals")
	GameClock.minutes = 12 * 60
	Climate.arrive("tuolumne_meadows", "tuolumne_meadows")
	check(Climate.elevation() > 8000, "Tuolumne is up high")
	check(not SkyLife.can_fly("turkey_vulture", "tuolumne_meadows", false), "no vultures up at Tuolumne")
	check(SkyLife.can_fly("common_raven", "tuolumne_meadows", false), "ravens at any height")
	Climate.arrive("yosemite_village", "yosemite_valley")
	var old: Dictionary = Weather._today
	Weather._today = {"snow": 0.0, "rain": 0.6, "clouds": 1.0}
	check(not SkyLife.can_fly("common_raven", "el_capitan_meadow", false), "nothing goes over in the rain")
	Weather._today = old
	sky._birds.clear()
	var view := sky._view()
	var swifts := sky.send("white_throated_swift", view)
	check(swifts.size() >= 3, "swifts come in a little flock (%d)" % swifts.size())
	var start: Vector2 = swifts[0].pos
	for i in 10:
		sky._update(swifts[0], 0.05, view)
	check(swifts[0].pos.distance_to(start) > 60.0, "and they're fast")
	sky.queue_redraw()
	sky._birds.clear()


func test_small(world: Node) -> void:
	var small: SmallLife = world.find_children("*", "SmallLife", true, false)[0]
	small.set_process(false)
	GameClock.season = GameClock.Season.SPRING
	_fair()
	GameClock.minutes = 13 * 60
	check(not SmallLife.hoppers_out(), "no grasshoppers up in spring")
	GameClock.season = GameClock.Season.SUMMER
	_fair()
	check(Climate.temperature_f() >= SmallLife.HOPPER_MIN_F, "a summer noon in the Valley is warm")
	check(SmallLife.hoppers_out(), "grasshoppers up on a warm summer day")
	GameClock.minutes = 22 * 60
	check(not SmallLife.hoppers_out(), "and not at night")
	GameClock.minutes = 13 * 60
	# one flushes ahead of you on dry grass, and nowhere else
	var critters := _critters(world)
	var player: Vector2 = world.player.global_position
	var found_grass := false
	var found_other := false
	for y in range(-12, 13):
		for x in range(-16, 17):
			var at := player + Vector2(x, y) * 32.0
			var kind := critters._kind_at(at)
			if kind in SmallLife.HOPPER_GROUND and not found_grass:
				small._hoppers.clear()
				var h := small.flush_hopper(at - Vector2(16, 0), Vector2.RIGHT)
				if not h.is_empty():
					found_grass = true
					check((h.to as Vector2).x > (h.from as Vector2).x - 30.0, "a grasshopper flies on ahead of you")
			elif kind in [SmallLife.Terrain.ROAD, SmallLife.Terrain.PAVED, SmallLife.Terrain.BUILT] and not found_other:
				small._hoppers.clear()
				if critters._kind_at(at + Vector2(16, 0)) == kind and critters._kind_at(at + Vector2(32, 0)) == kind:
					found_other = true
					var none := true
					for i in 10:
						if not small.flush_hopper(at, Vector2.RIGHT).is_empty():
							none = false
					check(none, "none off the pavement")
	check(found_grass, "there's grasshopper ground near the start")
	small._update(1.5, small._view(), Vector2.INF)
	check(small._hoppers.is_empty(), "and it's gone into the grass where it lands")
	small._hoppers.clear()

	# dragonflies: sunny, calm, warm
	check(SmallLife.dragons_out(), "dragonflies over the water at a summer noon")
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.9}
	check(not SmallLife.dragons_out(), "not under a gray sky")
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.2}
	GameClock.minutes = 19 * 60 + 30
	check(SmallLife.midges_out(), "midges dance at a summer dusk")
	GameClock.minutes = 13 * 60
	check(not SmallLife.midges_out(), "not at noon")

	# trout rise where there are trout, at their hours
	var valley := Region.new()
	valley.region_id = "nature_test_valley"
	valley.hub_id = "yosemite_valley"
	var tarn := Region.new()
	tarn.region_id = "nature_test_tarn"
	tarn.hub_id = "nature_test_nowhere"
	check(SmallLife.has_trout(valley) and not SmallLife.has_trout(tarn), "the Merced has trout; a fishless tarn has none")
	GameClock.season = GameClock.Season.SUMMER
	_fair()
	GameClock.minutes = 19 * 60
	check(SmallLife.rising(valley), "trout rise in the evening in summer")
	GameClock.minutes = 13 * 60
	check(not SmallLife.rising(valley), "but lie deep in the summer noon heat")
	GameClock.season = GameClock.Season.FALL
	_fair()
	check(SmallLife.rising(valley), "and rise in the warm middle of a fall day")
	check(not SmallLife.rising(tarn), "never where there are none")
	GameClock.season = GameClock.Season.WINTER
	_fair()
	check(not SmallLife.rising(valley), "not in winter")
	valley.free()
	tarn.free()
	var rise := small.add_rise(player, true)
	for i in 70:
		small._update(0.05, small._view(), Vector2.INF)
	check(not small._rises.has(rise), "rings spread and fade")

	# glowworms on warm low nights; not up high, not in winter
	GameClock.season = GameClock.Season.SUMMER
	_fair()
	GameClock.minutes = 22 * 60
	Climate.arrive("yosemite_village", "yosemite_valley")
	check(SmallLife.glowing(1.0), "glowworms glow on a summer night in the Valley (%.0f F)" % Climate.temperature_f())
	check(not SmallLife.glowing(0.0), "not in daylight")
	GameClock.season = GameClock.Season.WINTER
	_fair()
	check(not SmallLife.glowing(1.0), "not in winter")
	GameClock.season = GameClock.Season.SUMMER
	_fair()
	Climate.arrive("tuolumne_meadows", "tuolumne_meadows")
	check(not SmallLife.glowing(1.0), "not up at Tuolumne")
	Climate.arrive("yosemite_village", "yosemite_valley")
	GameClock.minutes = 13 * 60


func test_no_fireflies(world: Node) -> void:
	var weather: Weather = world.find_children("*", "Weather", true, false)[0]
	GameClock.season = GameClock.Season.SUMMER
	_fair()
	weather._populate(1, 0)
	check(not 5 in weather._kind, "no flashing fireflies in the air on a summer night")
	var fx := AmbientFx.new()
	fx.effect = "fireflies"
	add_child(fx)
	check(fx.amount <= 4 and fx.initial_velocity_max == 0.0, "the meadow's 'fireflies' are a few still glowworms")
	fx.queue_free()
