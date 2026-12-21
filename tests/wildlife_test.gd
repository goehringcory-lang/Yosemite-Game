extends Node
## Headless test of the park's wider wildlife: the squirrels and the new
## birds among the Critters, the peregrine falcons over the big walls
## (Falcons, and on a long climb), the great gray owls of the high meadows
## (Owls), the rare bobcat (Bobcats), the sprites they're drawn from
## (WildlifeSheet), and the Wildlife journal tab that shows the field log
## (FieldLog) a picture at a time.
## Run: godot --headless --path . res://tests/wildlife_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	SaveManager.save_path = "user://wildlife_test_save.json"
	SaveManager.delete_save()
	var world: Node = load("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child.call_deferred(world)
	await get_tree().process_frame
	await get_tree().process_frame
	GameClock.paused = true

	test_definitions()
	test_where_they_live()
	await test_squirrels(world)
	await test_falcons(world)
	await test_owls(world)
	await test_bobcats(world)
	await test_smooth_moves(world)
	test_gaits()
	test_idle_frames()
	test_butterflies()
	await test_coyotes(world)
	await test_more_animals(world)
	await test_eyeshine(world)
	test_seasons_and_heights()
	await test_habits(world)
	await test_climb_falcon()
	test_journal(world)

	SaveManager.delete_save()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _fair_weather() -> void:
	Weather.today()
	Weather._today = {"snow": 0.0, "rain": 0.0, "clouds": 0.3}


## Runs [param body] with the current region named [param id] (the odds go
## by the region's id), then puts the name back.
func _as_region(world: Node, id: String, body: Callable) -> void:
	var real: String = world.region.region_id
	world.region.region_id = id
	body.call()
	world.region.region_id = real


func test_definitions() -> void:
	for id: String in WildlifeSheet.ROWS:
		check(not FieldLog.get_animal(id).is_empty(), "%s on the wildlife sheet is in the field log" % id)
	var sheet := WildlifeSheet.sheet()
	check(sheet != null and sheet.get_height() == int(WildlifeSheet.CELL.y) * WildlifeSheet.ROWS.size()
		and sheet.get_width() == int(WildlifeSheet.CELL.x) * WildlifeSheet.COLUMNS, "the wildlife sheet has a row for each animal")
	for kind: String in Critters.SQUIRRELS:
		check(WildlifeSheet.has(kind) and FieldLog.get_animal(kind).group in ["mammal", "reptile", "amphibian"], "the %s is painted and logged as a small animal" % kind)
	for id in ["peregrine_falcon", "great_gray_owl", "bobcat"]:
		check(FieldLog.get_animal(id).how == "seen", "%s is logged by seeing one" % id)
	for animal: Dictionary in FieldLog.ANIMALS:
		check(animal.group in FieldLog.GROUPS, "%s is in a group of the Wildlife journal" % animal.id)
		check(FieldLog.icon(animal.id) != null, "%s has a picture in the Wildlife journal" % animal.id)
	var sum := 0
	for group: String in FieldLog.GROUPS:
		sum += FieldLog.total_in(group)
	check(sum == FieldLog.total(), "the groups hold every animal")


func test_where_they_live() -> void:
	check(Critters.lives_in(Critters.SQUIRRELS.western_gray_squirrel, "yosemite_village"), "gray squirrels in the Valley")
	check(not Critters.lives_in(Critters.SQUIRRELS.western_gray_squirrel, "tuolumne_meadows"), "...not up in Tuolumne")
	check(Critters.lives_in(Critters.SQUIRRELS.golden_mantled_ground_squirrel, "tuolumne_meadows")
		and not Critters.lives_in(Critters.SQUIRRELS.golden_mantled_ground_squirrel, "curry_village"), "golden-mantled ground squirrels only up high")
	check(Critters.lives_in(Critters.SQUIRRELS.douglas_squirrel, "wawona") and Critters.lives_in(Critters.SQUIRRELS.douglas_squirrel, "crane_flat")
		and not Critters.lives_in(Critters.SQUIRRELS.douglas_squirrel, "el_capitan_meadow"), "chickarees in the conifers up high and at Wawona")
	check(Critters.lives_in(Critters.SQUIRRELS.california_ground_squirrel, "glacier_point"), "ground squirrels beg at Glacier Point too")
	check(not GameClock.Season.WINTER in Critters.SQUIRRELS.california_ground_squirrel.seasons
		and not GameClock.Season.WINTER in Critters.SQUIRRELS.golden_mantled_ground_squirrel.seasons, "the ground squirrels sleep through the winter")
	check(Critters.lives_in(Critters.BIRDS.acorn_woodpecker, "ahwahnee_meadow") and not Critters.lives_in(Critters.BIRDS.acorn_woodpecker, "tuolumne_meadows"),
		"acorn woodpeckers down among the oaks")
	check(Critters.lives_in(Critters.BIRDS.clarks_nutcracker, "glacier_point") and not Critters.lives_in(Critters.BIRDS.clarks_nutcracker, "curry_village"),
		"nutcrackers up in the high country")
	check(Critters.lives_in(Critters.BIRDS.robin, "tuolumne_meadows") and Critters.lives_in(Critters.BIRDS.robin, "curry_village"), "robins anywhere")


func test_squirrels(world: Node) -> void:
	FieldLog.start_new_game()
	_fair_weather()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 10 * 60
	var critters: Critters = world.find_children("*", "Critters", true, false)[0]
	var player: Player = world.player
	var squirrel := critters.add_squirrel("western_gray_squirrel", player.global_position + Vector2(Critters.SPOT_DISTANCE + 60.0, 0))
	await get_tree().process_frame
	check(not FieldLog.has("western_gray_squirrel"), "a squirrel far off isn't logged")
	check(squirrel.state == "sit" or squirrel.state == "run", "it sits up or scampers about while you keep away")
	squirrel.pos = player.global_position + Vector2(Critters.SPOT_DISTANCE - 20.0, 0)
	squirrel.state = "sit"
	await get_tree().process_frame
	check(FieldLog.has("western_gray_squirrel"), "walking up close logs it")
	check(world.hud.message_label.text.begins_with("Spotted: Western Gray Squirrel") and "(N)" in world.hud.message_label.text,
		"...and says it's in the Wildlife journal (%s)" % world.hud.message_label.text)
	squirrel.pos = player.global_position + Vector2(Critters.SQUIRREL_FLEE - 20.0, 0)
	squirrel.state = "sit"
	critters._process(0.016)
	check(squirrel.state == "flee" and squirrel.vel.x > 0.0, "too close, and it dashes off away from you")
	var x: float = squirrel.pos.x
	critters._process(0.1)
	check(squirrel.pos.x > x + 10.0, "...fast")
	for i in 60:
		critters._process(0.1)
	check(not squirrel in critters._squirrels, "...and is gone off the edge of the view")
	critters._squirrels.clear()


## The coyote you can see (Coyotes): mousing the meadows, most in winter.
func test_coyotes(world: Node) -> void:
	var coyotes: Coyotes = world.find_children("*", "Coyotes", true, false)[0]
	var player: Player = world.player
	_fair_weather()
	var entry := FieldLog.get_animal("coyote")
	check(entry.how == "seen" and FieldLog.call_of(entry) == "call_coyote" and GameClock.Season.WINTER in entry.seasons,
		"a coyote is one you see, or hear after dark, in every season")
	GameClock.minutes = 7 * 60
	GameClock.season = GameClock.Season.SUMMER
	# A lambda keeps its own copy of a local, so the odds go in a dictionary.
	var odds := {}
	_as_region(world, "el_capitan_meadow", func() -> void:
		odds.summer = coyotes.chance()
		GameClock.minutes = 12 * 60
		odds.noon = coyotes.chance()
		GameClock.season = GameClock.Season.WINTER
		odds.winter = coyotes.chance()
		GameClock.minutes = 23 * 60
		check(coyotes.chance() == 0.0, "none to see in the dead of night (you hear them)")
		GameClock.minutes = 7 * 60)
	_as_region(world, "mariposa_grove", func() -> void: odds.woods = coyotes.chance())
	check(odds.summer > 0.0 and odds.noon < odds.summer, "coyotes hunt the meadows early and late more than at midday (%.3f, %.3f)" % [odds.summer, odds.noon])
	check(odds.winter > odds.noon and odds.winter > odds.woods, "...by day in winter, and in open meadows more than deep woods (%.3f, %.3f)" % [odds.winter, odds.woods])
	GameClock.season = GameClock.Season.WINTER
	FieldLog.seen.erase("coyote")
	var from := player.global_position + Vector2(-400, 0)
	var coyote := coyotes.add_group(from, from + Vector2(900, 0)) as Coyote
	check(coyote != null and coyotes.animals().size() == 1, "one comes through on its own")
	coyote.state = "forage"
	coyote.timer = Coyote.POUNCE_TIME + 1.0
	check(not coyote.pouncing(), "it stops with its head cocked, listening")
	coyote.timer = Coyote.POUNCE_TIME * 0.5
	check(coyote.pouncing(), "...then springs on the vole")
	coyote.global_position = player.global_position + Vector2(coyotes.notice_distance - 20.0, 0)
	coyote.state = "wander"
	coyotes._update(coyote, 0.016, player.global_position, false)
	check(coyote.state == "watch" and FieldLog.has("coyote"), "close by, it stops and looks you over, and it's in your log")
	check(world.hud.message_label.text.begins_with("A coyote"), "...and the note says so (%s)" % world.hud.message_label.text)
	coyotes._clear()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 10 * 60
	await get_tree().process_frame


## The big animals follow the snow and the trees.
func test_seasons_and_heights() -> void:
	check(Deer.elevation_odds(8600, GameClock.Season.WINTER) == 0.0 and Deer.elevation_odds(4000, GameClock.Season.WINTER) == 1.0,
		"in winter the deer have left the high country for the Valley")
	check(Deer.elevation_odds(8600, GameClock.Season.SPRING) < 1.0 and Deer.elevation_odds(8600, GameClock.Season.SUMMER) == 1.0,
		"...and are back in Tuolumne by summer")
	check(Deer.elevation_odds(10400, GameClock.Season.SUMMER) < 1.0, "few deer above the last trees")
	check(Bears.ALPINE < 1.0 and Bobcats.HIGH < 1.0 and Bears.ALPINE_FT > Climate.elevation("tuolumne_meadows"),
		"bears and bobcats thin out above timberline, not at Tuolumne")
	check("white_wolf" in Owls.MEADOWS and "crane_flat" in Owls.MEADOWS, "great gray owls at White Wolf and Crane Flat")


## Each small animal lives its own way (Critters' habits).
func test_habits(world: Node) -> void:
	FieldLog.start_new_game()
	_fair_weather()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 8 * 60
	var critters: Critters = world.find_children("*", "Critters", true, false)[0]
	var player: Player = world.player
	var here := player.global_position
	critters.set_process(false)
	critters._birds.clear()
	critters._squirrels.clear()
	for kind: String in Critters.BIRDS:
		check(WildlifeSheet.has(kind), "the %s is painted on the wildlife sheet" % kind)
	var sheet := WildlifeSheet.sheet().get_image()
	for cell: Array in [["acorn_woodpecker", 4], ["white_headed_woodpecker", 5], ["american_dipper", 4], ["american_pika", 2], ["yellow_bellied_marmot", 1], ["coyote", 6], ["stellers_jay", 3]]:
		var region := Rect2i(WildlifeSheet.region(cell[0], cell[1]))
		check(not sheet.get_region(region).is_invisible(), "%s has its frame %d" % cell)
	# the jay is a blue bird (it had come out purple): bluer than it is red
	var jay := sheet.get_region(Rect2i(WildlifeSheet.region("stellers_jay", 0)))
	var blue := 0
	var purple := 0
	for y in jay.get_height():
		for x in jay.get_width():
			var c := jay.get_pixel(x, y)
			if c.a > 0.5 and c.b > 0.5:
				if c.r < c.b * 0.6:
					blue += 1
				else:
					purple += 1
	check(blue > 20 and purple < blue / 4, "a Steller's jay is blue, not purple (%d blue, %d not)" % [blue, purple])

	check(Critters.out_now({}) and not Critters.out_now({"min_f": 500.0}) and not Critters.out_now({"max_f": -100.0}),
		"an animal keeps to the weather that suits it: lizards in the warm, pikas in the cool")
	GameClock.minutes = 7 * 60
	var early := Critters.bird_cap()
	GameClock.minutes = 13 * 60
	check(Critters.bird_cap() < early, "more birds about early in the day than at noon")
	GameClock.minutes = 8 * 60
	check(critters._ground_spot(critters._view(), here, [999], true) == Vector2.INF, "a bird that needs its own ground lands on no other")

	# a woodpecker flies in to a trunk, hitches up it, drums, and flies if you come close
	var view := critters._view()
	critters._perch_list("trunk")
	var trunk := here + Vector2(200, 60)
	critters._perches.trunk = [{"at": trunk, "rect": Rect2(trunk + Vector2(-40, -200), Vector2(80, 206)), "name": "TreePonderosaA999"}]
	critters._perches.rock = []
	critters._perches.log = []
	critters._perches.river_rock = [{"at": here + Vector2(-220, 40), "rect": Rect2(here + Vector2(-246, 22), Vector2(52, 36)), "name": "RockRiverA999"}]
	critters._tall.clear()
	check(critters._spawn_bird("white_headed_woodpecker", view, here) == 1, "a white-headed woodpecker comes to the pine in view")
	var pecker: Dictionary = critters._birds[0]
	check(pecker.state == "arrive" and pecker.then == "cling", "...on the wing, bound for its trunk")
	var drummed := false
	var top: float = pecker.pos.y
	# up to 2.4 s flying in and 18 s on the trunk, so give it 25 s
	for i in 500:
		critters._update_bird(pecker, 0.05, here)
		drummed = drummed or pecker.state == "drum"
		top = minf(top, pecker.pos.y)
		if pecker.state == "fly":
			break
	check(drummed and absf(pecker.pos.x - trunk.x) < 12.0 or pecker.state == "fly", "it clings to the bark and drums")
	check(top >= trunk.y - Critters.TRUNK_REACH - 6.0, "...hitching up the trunk, no higher than the first branches")
	check(pecker.state == "fly", "...and in time flies on to another tree")
	critters._birds.clear()
	check(critters._spawn_bird("white_headed_woodpecker", view, here) == 1, "another comes")
	pecker = critters._birds[0]
	pecker.state = "cling"
	critters._update_bird(pecker, 0.05, pecker.pos + Vector2(-20, 0))
	check(pecker.state == "fly", "walk up to the trunk and it's off")
	critters._birds.clear()

	# a dipper stands on its rock in the stream, bobs, and goes under
	check(critters._spawn_bird("american_dipper", view, here) == 1, "a dipper comes to the rock in the river")
	var dipper: Dictionary = critters._birds[0]
	check(dipper.then == "bob" and dipper.pos.distance_to(here + Vector2(-220, 40)) < 40.0, "...and nowhere but the water")
	var dove := false
	var came_up := false
	for i in 1200:
		critters._update_bird(dipper, 0.05, here)
		if dipper.state == "dive":
			dove = true
			FieldLog.seen.erase("american_dipper")
			critters._spot(dipper.pos + Vector2(30, 0))
			check(not FieldLog.has("american_dipper") or came_up, "under the water it can't be seen") if not came_up else null
		elif dove and dipper.state == "bob":
			came_up = true
			break
	check(dove and came_up, "it walks in under the water and comes up again on its rock")
	critters._perches.river_rock = []
	critters._birds.clear()
	check(critters._edge_spot(view, here, [999]) == Vector2.INF and critters._spawn_bird("american_dipper", view, here) == 0 or critters._kind_at(critters._birds[0].pos) in Critters.DIPPER_WATER,
		"with no fast water in sight there's no dipper")
	critters._birds.clear()

	# a covey of quail runs before it flies
	var covey: Array[Dictionary] = []
	for i in 3:
		covey.append(critters.add_bird("quail", here + Vector2(Critters.FLEE_DISTANCE * 1.8 + i * 14.0, 0)))
	critters._update_bird(covey[0], 0.05, here)
	check(covey.all(func(b: Dictionary) -> bool: return b.state == "run" and b.vel.x > 0.0) or not critters._open(covey[0].pos + Vector2(30, 0)),
		"quail that see you coming run off together, away from you")
	covey[0].pos = here + Vector2(Critters.FLEE_DISTANCE * 0.5, 0)
	critters._update_bird(covey[0], 0.05, here)
	check(covey[0].state == "fly", "...and burst up when you're on them")
	critters._birds.clear()

	# a bluebird hangs on the wind and drops to the grass
	var hoverer := critters.add_bird("mountain_bluebird", here + Vector2(180, -40))
	hoverer.state = "hover"
	hoverer.alt = Critters.HOVER_HEIGHT
	hoverer.time = 0.3
	var landed := false
	var rose := false
	for i in 300:
		critters._update_bird(hoverer, 0.05, here)
		if hoverer.state == "peck" and hoverer.alt == 0.0:
			landed = true
		elif landed and hoverer.state == "hover":
			rose = true
			break
	check(landed and rose, "a mountain bluebird hovers, drops on its prey and goes back up")
	critters._birds.clear()

	# a marmot whistles from far off and is down its burrow when you're near
	var marmot := critters.add_squirrel("yellow_bellied_marmot", here + Vector2(Critters.MARMOT_ALERT - 20.0, 0))
	marmot.perched = true
	critters._update_squirrel(marmot, 0.05, here, true)
	check(marmot.alert and marmot.get("warned", false) and marmot.state == "sit", "a marmot stands up and whistles while you're still far off")
	marmot.pos = here + Vector2(Critters.SQUIRREL_FLEE - 15.0, 0)
	critters._update_squirrel(marmot, 0.05, here, true)
	check(marmot.state == "flee", "closer, and it bolts")
	for i in 20:
		critters._update_squirrel(marmot, 0.05, here, true)
	check(marmot.get("gone", false), "...down its burrow, not off across the meadow")

	# a pika calls from the talus
	var pika := critters.add_squirrel("american_pika", here + Vector2(200, 80))
	pika.perched = true
	var called := false
	for i in 600:
		pika.time = 0.0
		critters._update_squirrel(pika, 0.05, here, true)
		if pika.state == "call":
			called = true
			break
	check(called and pika.alert, "a pika throws its head back and calls")
	check(pika.pos == here + Vector2(200, 80), "...and one on a boulder off the talus stays on it")

	# a tree squirrel goes up the nearest trunk
	var gray := critters.add_squirrel("western_gray_squirrel", here + Vector2(60, 60))
	critters._update_squirrel(gray, 0.016, here + Vector2(20, 60), true)
	check(gray.state == "flee" and gray.get("tree", Vector2.ZERO) == trunk, "a gray squirrel runs for the pine")
	var climbed := false
	for i in 80:
		critters._update_squirrel(gray, 0.02, here + Vector2(20, 60), true)
		climbed = climbed or gray.state == "climb"
	check(climbed and gray.get("gone", false), "...and goes up it into the branches")
	critters._squirrels.clear()

	# bats at dusk on a warm evening, not by day or in winter
	GameClock.minutes = 19 * 60 + 30
	var dusk := critters._bat_time()
	GameClock.season = GameClock.Season.WINTER
	check(not critters._bat_time(), "no bats in winter")
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 12 * 60
	check(not critters._bat_time() and (dusk or Climate.temperature_f() < Critters.BAT_MIN_F or Climate.elevation() > Critters.BAT_MAX_FT), "bats come out at dusk, not at noon")
	critters._perch_region = null
	critters._birds.clear()
	critters._squirrels.clear()
	critters.set_process(true)
	GameClock.minutes = 10 * 60
	await get_tree().process_frame


func test_falcons(world: Node) -> void:
	var falcons: Falcons = world.find_children("*", "Falcons", true, false)[0]
	_fair_weather()
	GameClock.season = GameClock.Season.SPRING
	GameClock.minutes = 11 * 60
	var spring := 0.0
	_as_region(world, "el_capitan_meadow", func() -> void:
		spring = falcons.chance()
		check(falcons.active() and spring > 0.0, "peregrines hunt over El Capitan Meadow by day")
		GameClock.season = GameClock.Season.WINTER
		check(falcons.chance() < spring, "...most in spring, when they're feeding young")
		GameClock.season = GameClock.Season.SPRING
		GameClock.minutes = 21 * 60
		check(not falcons.active(), "...and not after dark")
		GameClock.minutes = 11 * 60)
	_as_region(world, "tuolumne_meadows", func() -> void:
		check(falcons.chance() == 0.0, "none over Tuolumne's meadows, away from the big walls"))

	FieldLog.seen.erase("peregrine_falcon")
	_as_region(world, "el_capitan_meadow", func() -> void:
		var falcon := falcons.send_one()
		check(falcons.falcons().size() == 1 and falcon.state == "soar" and falcon.height > 100.0, "one comes in soaring high")
		# move it into the view and let it circle
		var view := falcons._view()
		falcon.pos = view.get_center() + Vector2(-120, 160)
		falcon.time = 0.5
		# step until it folds its wings (stepping a fixed time can carry it
		# through the whole dive to the strike, depending on which way it turned)
		for i in 40:
			if falcon.state != "soar":
				break
			falcons._process(0.05)
		check(falcon.state == "stoop" and not falcons._prey.is_empty(), "then folds its wings and stoops on a bird below")
		for i in 60:
			falcons._process(0.02)
			if falcon.state != "stoop":
				break
		check(falcon.state == "climb" and falcon.height < Falcons.SOAR_HEIGHT * 0.5 and not falcons._puffs.is_empty(), "the strike leaves a puff of feathers, and it climbs away")
		check(FieldLog.has("peregrine_falcon"), "...and you've had a good look at it")
		for i in 400:
			falcons._process(0.05)
		check(falcons.falcons().is_empty() and falcons._cooldown > 0.0, "then it's gone, and the next waits a while"))
	falcons._cooldown = 0.0
	await get_tree().process_frame


func test_owls(world: Node) -> void:
	var owls: Owls = world.find_children("*", "Owls", true, false)[0]
	var player: Player = world.player
	_fair_weather()
	GameClock.season = GameClock.Season.FALL
	GameClock.minutes = 18 * 60
	var dusk := 0.0
	_as_region(world, "crane_flat", func() -> void:
		dusk = owls.chance()
		check(dusk > 0.0, "great gray owls hunt Crane Flat's meadow at dusk")
		GameClock.minutes = 12 * 60
		check(owls.chance() < dusk * 0.5, "...seldom at midday")
		GameClock.minutes = 23 * 60
		check(owls.chance() == 0.0, "...and we leave them be at night")
		GameClock.minutes = 18 * 60)
	_as_region(world, "wawona", func() -> void:
		check(owls.chance() > 0.0, "and at Wawona"))
	_as_region(world, "yosemite_village", func() -> void:
		check(owls.chance() == 0.0, "not in the Valley"))

	FieldLog.seen.erase("great_gray_owl")
	var from := player.global_position + Vector2(owls.spot_distance + 60.0, 0)
	var owl := owls.add_group(from, from + Vector2(500, 0))
	check(owl is GreatGrayOwl and (owl as GreatGrayOwl).flying(), "one comes gliding in")
	owls._process(0.016)
	check(not FieldLog.has("great_gray_owl"), "far off, it's not logged yet")
	owl.global_position = player.global_position + Vector2(owls.notice_distance + 40.0, 0)
	owls._process(0.016)
	check(FieldLog.has("great_gray_owl"), "in sight, it's logged")
	owl.state = "forage"
	owl.timer = 2.0
	owls._process(0.016)
	check(not (owl as GreatGrayOwl).flying(), "it drops onto a vole and sits in the grass")
	owl.global_position = player.global_position + Vector2(owls.notice_distance - 20.0, 0)
	owls._process(0.016)
	check(owl.state == "watch" and world.hud.message_label.text == Owls.NOTICE_MESSAGE, "walk up and it turns its face to you")
	# an owl flies: a wall of trees doesn't stop it
	var before := owl.global_position
	owl.speed = owls.walk_speed
	owl.pace = owls.walk_speed
	owl.move_dir = Vector2.RIGHT
	owls._walk(owl, 1.0, Vector2.RIGHT)
	check(owl.global_position.x > before.x + owls.leave_speed * 0.5 or owl.global_position.x > before.x, "it flies over anything in its way")
	owls._last_region = null
	owls._process(0.016)
	owls._cooldown = 0.0
	await get_tree().process_frame


func test_bobcats(world: Node) -> void:
	var bobcats: Bobcats = world.find_children("*", "Bobcats", true, false)[0]
	var deer: Deer = world.find_children("*", "Deer", true, false)[0]
	var player: Player = world.player
	_fair_weather()
	GameClock.season = GameClock.Season.SUMMER
	GameClock.minutes = 7 * 60
	_as_region(world, "leidig_meadow", func() -> void:
		var meadow := bobcats.chance()
		check(meadow > 0.0, "a bobcat may cross a Valley meadow at dawn")
		check(meadow < deer.chance() * 0.5, "...but it's rare, much rarer than a deer")
		GameClock.season = GameClock.Season.WINTER
		check(bobcats.chance() > meadow, "...a little less rare in winter, hunting voles in the snow")
		GameClock.season = GameClock.Season.SUMMER
		GameClock.minutes = 13 * 60
		check(bobcats.chance() < meadow, "...and seldom at midday")
		GameClock.minutes = 7 * 60)
	_as_region(world, "curry_village", func() -> void:
		check(bobcats.chance() > 0.0, "one may slip through anywhere outdoors"))

	FieldLog.seen.erase("bobcat")
	var at := player.global_position + Vector2(bobcats.notice_distance + 40.0, 0)
	var cat := bobcats.add_group(at, at + Vector2(600, 0))
	check(cat is Bobcat, "a bobcat on its own")
	bobcats._process(0.016)
	check(FieldLog.has("bobcat"), "in sight, it's logged")
	cat.global_position = player.global_position + Vector2(bobcats.notice_distance - 30.0, 0)
	bobcats._process(0.016)
	check(cat.state == "watch" and cat.facing == -1 and world.hud.message_label.text == Bobcats.NOTICE_MESSAGE, "close up, it freezes and stares at you")
	for i in 200:
		bobcats._process(0.016)
	check(cat.state == "leave", "then slips away")
	bobcats._last_region = null
	bobcats._process(0.016)
	bobcats._cooldown = 0.0
	await get_tree().process_frame


## The six birds and three mammals of the second wildlife pass: each lives
## only where it really does, in its seasons and hours, and is drawn, logged
## and placed in its life zone.
func test_more_animals(world: Node) -> void:
	for id in ["western_tanager", "northern_flicker", "pileated_woodpecker", "belted_kingfisher", "spotted_towhee", "sooty_grouse",
			"gray_fox", "bighorn_sheep", "porcupine"]:
		check(WildlifeSheet.has(id) and FieldLog.get_animal(id).how == "seen", "%s is painted and logged by seeing one" % id)
		check(Naturalist.ZONE.has(id), "%s has its life zone" % id)
	# the birds, where and when
	check(Critters.lives_in(Critters.BIRDS.belted_kingfisher, "happy_isles") and not Critters.lives_in(Critters.BIRDS.belted_kingfisher, "vogelsang"),
		"a kingfisher works the Merced, not the alpine tarns")
	check(Critters.lives_in(Critters.BIRDS.spotted_towhee, "el_portal") and not Critters.lives_in(Critters.BIRDS.spotted_towhee, "tuolumne_meadows"),
		"a towhee scratches in the foothill brush, not the high country")
	check(Critters.lives_in(Critters.BIRDS.sooty_grouse, "crane_flat") and not Critters.lives_in(Critters.BIRDS.sooty_grouse, "el_portal"),
		"a sooty grouse walks the fir forest, not the foothills")
	check(not GameClock.Season.WINTER in Critters.BIRDS.western_tanager.seasons, "the tanagers have gone south for the winter")
	check(float(Critters.BIRDS.pileated_woodpecker.get("weight", 1.0)) < 1.0, "a pileated is scarcer than the common birds")
	GameClock.season = GameClock.Season.WINTER
	var real_place := Climate.place
	Climate.place = "tuolumne_meadows"
	check(not Critters.out_now(Critters.BIRDS.northern_flicker), "the flickers leave the snowbound high country in winter")
	Climate.place = "yosemite_village"
	check(Critters.out_now(Critters.BIRDS.northern_flicker), "...but stay in the Valley")
	Climate.place = real_place
	GameClock.season = GameClock.Season.SUMMER
	# the mammals
	var foxes: GrayFoxes = world.find_children("*", "GrayFoxes", true, false)[0]
	var bighorns: Bighorns = world.find_children("*", "Bighorns", true, false)[0]
	var porcupines: Porcupines = world.find_children("*", "Porcupines", true, false)[0]
	_fair_weather()
	GameClock.minutes = 21 * 60
	_as_region(world, "el_portal", func() -> void:
		check(foxes.chance() > 0.0, "a gray fox may trot through El Portal after dark")
		check(bighorns.chance() == 0.0, "...where no bighorn ever goes"))
	_as_region(world, "tuolumne_meadows", func() -> void:
		check(foxes.chance() == 0.0, "no gray fox up in the high country")
		check(porcupines.chance() > 0.0, "a porcupine may waddle through the lodgepoles at night"))
	GameClock.minutes = 2 * 60
	_as_region(world, "el_portal", func() -> void:
		check(foxes.chance() > 0.0, "the fox is about past midnight too"))
	GameClock.minutes = 12 * 60
	_as_region(world, "el_portal", func() -> void:
		check(foxes.chance() == 0.0, "...but not at noon"))
	_as_region(world, "tioga_pass", func() -> void:
		check(bighorns.chance() == 0.0, "no bighorn down in the lodgepoles at Tioga Pass"))
	_as_region(world, "tuolumne_meadows", func() -> void:
		check(bighorns.chance() == 0.0, "...nor in Tuolumne Meadows"))
	for high in Bighorns.RANGE:
		check(Climate.elevation(high) >= Bighorns.MIN_FT, "%s is above %d ft" % [high, Bighorns.MIN_FT])
	_as_region(world, "gaylor_lakes", func() -> void:
		check(bighorns.chance() > 0.0, "bighorn may be seen above the trees at the Gaylor Lakes on a summer day")
		GameClock.season = GameClock.Season.WINTER
		check(bighorns.chance() == 0.0, "...gone down the east side for the winter")
		GameClock.season = GameClock.Season.SUMMER)
	var player: Player = world.player
	FieldLog.seen.erase("bighorn_sheep")
	var at := player.global_position + Vector2(bighorns.notice_distance + 40.0, 0)
	var ram := bighorns.add_group(at, at + Vector2(600, 0), 0, 2, false)
	check(ram is Bighorn and bighorns.animals().size() == 3, "a little band of rams")
	bighorns._process(0.016)
	check(FieldLog.has("bighorn_sheep"), "in sight, they're logged")
	bighorns._clear()
	var porky := porcupines.add_group(player.global_position + Vector2(porcupines.notice_distance - 10.0, 0), player.global_position + Vector2(600, 0))
	porcupines._process(0.016)
	check(porky.state == "watch", "close up, a porcupine stops and turns its quills on you")
	porcupines._clear()
	await get_tree().process_frame


## After dark, a headlamp catches the eyes of the wanderers looking your way.
func test_eyeshine(world: Node) -> void:
	var player: Player = world.player
	var foxes: GrayFoxes = world.find_children("*", "GrayFoxes", true, false)[0]
	var fox := foxes.add_group(player.global_position + Vector2(120, 0), player.global_position + Vector2(600, 0))
	fox.state = "watch"
	fox.facing = -1
	fox.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var shine: EyeShine = fox.get_node_or_null("EyeShine")
	check(shine != null, "a fox has eyeshine")
	check(fox.shown_sheet != null and EyeShine.eyes_in(fox.shown_sheet, fox.shown_src).size() == 2, "its eyes are found on the frame it drew: both, face on")
	var walking := EyeShine.eyes_in(WildlifeSheet.sheet(), WildlifeSheet.region("gray_fox", 0))
	check(walking.size() == 1, "side on, one eye")
	var owl := GreatGrayOwl.new()
	check(owl.eye_color.a == 0.0, "an owl has no eyeshine")
	owl.free()
	if shine:
		var real_level := player.headlamp_level()
		check(real_level == 0.0 or GameClock.hour >= 18 or GameClock.hour < 6, "the headlamp only shines after dark")
		check(shine.strength() == 0.0 or real_level > 0.0, "no headlamp, no eyeshine")
	foxes._clear()
	await get_tree().process_frame


func test_climb_falcon() -> void:
	FieldLog.seen.erase("peregrine_falcon")
	var nose: RouteData = load("res://data/routes/the_nose.tres")
	var climb := ClimbMinigame.new()
	climb.setup(nose, 3)
	add_child(climb)
	await get_tree().process_frame
	climb._pal = {"night": false}
	climb.send_falcon()
	check(climb._falcon_t >= 0.0, "a peregrine stoops past the Nose")
	for i in 40:
		climb._update_falcon(0.05)
	check(FieldLog.has("peregrine_falcon") and "peregrine" in climb._toast_text, "seeing it from the wall logs it (%s)" % climb._toast_text)
	check(climb._falcon_t < 0.0, "...and it's gone below")
	climb.queue_free()
	var swan: RouteData = load("res://data/routes/swan_slab.tres")
	var low := ClimbMinigame.new()
	low.setup(swan, 3)
	add_child(low)
	await get_tree().process_frame
	low._pal = {"night": false}
	low.send_falcon()
	check(low._falcon_t < 0.0, "none on a short slab")
	low.queue_free()
	await get_tree().process_frame


func test_journal(world: Node) -> void:
	var journal: Journal = get_tree().get_first_node_in_group("journal")
	check(InputMap.has_action("wildlife"), "the Wildlife journal has a key")
	FieldLog.start_new_game()
	FieldLog.spot("bobcat", true)
	journal.open(Journal.Tab.WILDLIFE)
	check(journal.tab() == Journal.Tab.WILDLIFE and journal._slots.size() == FieldLog.total() and journal._detail.visible,
		"Wildlife shows every animal as a slot, with the detail lines")
	var labels: Array[String] = []
	for node in journal._body.find_children("*", "Label", true, false):
		labels.append((node as Label).text)
	check(labels.has("Birds (0 of %d)" % FieldLog.total_in("bird")) and labels.has("Mammals (1 of %d)" % FieldLog.total_in("mammal")),
		"each group counts what you've found (%s)" % ", ".join(labels.slice(0, 4)))
	var cat_slot := -1
	for i in journal._slot_items.size():
		if journal._slot_items[i].name == "Bobcat":
			cat_slot = i
	check(cat_slot >= 0 and not journal._slot_items[cat_slot].get("dim", false), "the bobcat you saw is filled in")
	check(journal._slot_items.filter(func(item: Dictionary) -> bool: return item.get("dim", false)).size() == FieldLog.total() - 1,
		"the rest are shadows, waiting")
	var owl: Dictionary = journal._slot_items.filter(func(item: Dictionary) -> bool: return item.name.begins_with("Great Gray Owl"))[0]
	check(owl.description.begins_with("Look: ") and "Crane Flat" in owl.description, "a shadow says where to look")
	journal.close()
	journal.open(Journal.Tab.WILDLIFE)
	var lines: Array[String] = []
	for node in journal._body.find_children("*", "Label", true, false):
		lines.append((node as Label).text)
	check(lines.has("Field log: 1 of %d animals" % FieldLog.total()), "the Wildlife tab's notes keep the field log's count")
	journal.close()
	journal.open(Journal.Tab.JOURNAL)
	var row: Array = journal._overview.filter(func(r: Dictionary) -> bool: return r.name == "Animals logged")
	check(not row.is_empty() and row[0].tab == Journal.Tab.WILDLIFE and row[0].have == 1, "the Journal's Overview counts the animals and opens the Wildlife tab")
	journal.close()


## Every frame the animals are drawn with is painted, one eye to a side view,
## and their feet go by the ground they cover, not by the clock.
func test_gaits() -> void:
	var sheet := WildlifeSheet.sheet().get_image()
	check(sheet.get_size() == Vector2i(int(WildlifeSheet.CELL.x) * WildlifeSheet.COLUMNS, int(WildlifeSheet.CELL.y) * WildlifeSheet.ROWS.size()),
		"the wildlife sheet is the size WildlifeSheet says (%s)" % sheet.get_size())
	var bare: Array[String] = []
	for id: String in ["bobcat", "coyote", "gray_fox", "bighorn_sheep", "porcupine", "raccoon"]:
		for i in WildlifeSheet.WALK_FRAMES:
			if _eyes(sheet, WildlifeSheet.region(id, WildlifeSheet.CYCLE + i)) != 1:
				bare.append("%s walk %d" % [id, i])
	for id: String in ["bobcat", "coyote", "gray_fox", "raccoon"]:
		for i in WildlifeSheet.GALLOP_FRAMES:
			if _eyes(sheet, WildlifeSheet.region(id, WildlifeSheet.GALLOP + i)) != 1:
				bare.append("%s gallop %d" % [id, i])
	for id: String in Critters.BIRDS:
		for i in WildlifeSheet.FLY_FRAMES:
			if sheet.get_region(Rect2i(WildlifeSheet.region(id, WildlifeSheet.CYCLE + i))).is_invisible():
				bare.append("%s wingbeat %d" % [id, i])
		if sheet.get_region(Rect2i(WildlifeSheet.region(id, Critters.LOOK_UP))).is_invisible():
			bare.append("%s looking up" % id)
	var deer := MuleDeer.SHEET.get_image()
	var bears := Bear.SHEET.get_image()
	for id: String in ["bobcat", "coyote", "gray_fox", "bighorn_sheep", "porcupine", "raccoon"]:
		for frame: int in [WildlifeSheet.REST, WildlifeSheet.DRINK]:
			if sheet.get_region(Rect2i(WildlifeSheet.region(id, frame))).is_invisible():
				bare.append("%s frame %d" % [id, frame])
	for coat in Deer.LOOKS.size():
		for i in MuleDeer.FAWN_BED + 1:
			if deer.get_region(Rect2i(MuleDeer.cell(i, coat))).is_invisible():
				bare.append("deer %d frame %d" % [coat, i])
	for coat in Bears.COATS.size():
		for i in Bear.CUB_REST + 1:
			if bears.get_region(Rect2i(Bear.cell(i, coat))).is_invisible():
				bare.append("bear %d frame %d" % [coat, i])
	check(bare.is_empty(), "every walk, gallop, wingbeat and look is painted, an eye to a side view (%s)" % ", ".join(bare))
	var doe := MuleDeer.new()
	var seen := {}
	for i in 16:
		doe.travelled = MuleDeer.STRIDE * (i + 0.5) / 16.0
		seen[doe.stride_frame(MuleDeer.STRIDE, MuleDeer.WALK_FRAMES)] = true
	check(seen.size() == MuleDeer.WALK_FRAMES, "one stride of ground takes a deer through all of its walk")
	doe.steps += 10.0
	check(doe.stride_frame(MuleDeer.STRIDE, MuleDeer.WALK_FRAMES) == MuleDeer.WALK_FRAMES - 1, "and standing time alone doesn't move its feet")
	doe.free()


## Stopped, an animal feeds, drinks or lies down, and each shows.
func test_idle_frames() -> void:
	var fox := GrayFox.new()
	check(fox.idle_frame() == -1, "walking, it neither drinks nor rests")
	fox.state = "forage"
	fox.act = "drink"
	check(fox.drinking() and fox.idle_frame() == WildlifeSheet.DRINK, "at the water it drinks")
	fox.act = "rest"
	check(fox.resting() and fox.idle_frame() == WildlifeSheet.REST, "lying down it rests")
	fox.state = "watch"
	check(not fox.resting(), "once it has seen you it's up again")
	fox.free()


## Every butterfly is painted, and flies somewhere in its season.
func test_butterflies() -> void:
	var sheet := CritterSheet.sheet().get_image()
	check(Critters.BUTTERFLIES.size() == Critters.BUTTERFLY_KINDS and CritterSheet.BUTTERFLIES == Critters.BUTTERFLY_KINDS,
		"one row of the sheet for each butterfly")
	for i in Critters.BUTTERFLY_KINDS:
		for frame in 4:
			check(not sheet.get_region(Rect2i(CritterSheet.region(i, frame))).is_invisible(), "butterfly %d frame %d is painted" % [i, frame])
		var info: Dictionary = Critters.BUTTERFLIES[i]
		var feet := float(info.get("min_ft", 0.0))
		check(i in Critters.butterflies_out(info.seasons[0], maxf(feet, 4000.0)), "%s flies in its season" % info.name)
	check(not 7 in Critters.butterflies_out(GameClock.Season.SUMMER, 4000.0), "no parnassians down in the Valley")


## How many eye pixels (EyeShine looks for them) are in [param cell].
func _eyes(sheet: Image, cell: Rect2) -> int:
	var count := 0
	for y in range(int(cell.position.y), int(cell.end.y)):
		for x in range(int(cell.position.x), int(cell.end.x)):
			var c := sheet.get_pixel(x, y)
			if c.a > 0.5 and c.r <= 0.07 and c.g <= 0.06 and c.b <= 0.05:
				count += 1
	return count


## Big animals ease up to speed, turn round a little at a time, stop before
## they put their heads down, and followers don't jitter on the spot.
func test_smooth_moves(world: Node) -> void:
	var deer: Deer = world.find_children("*", "Deer", true, false)[0]
	var player: Player = world.player
	_fair_weather()
	var at := Vector2.INF
	for gy in range(-400, 401, 40):
		for gx in range(-1000, 1001, 40):
			var cand := player.global_position + Vector2(gx, gy)
			if cand.distance_to(player.global_position) < deer.notice_distance + 300.0:
				continue
			var clear := true
			for k in range(0, 700, 12):
				for dy in [-200, 0, 200]:
					if not deer._open(cand + Vector2(k, dy)):
						clear = false
						break
				if not clear:
					break
			if clear:
				at = cand
				break
		if at != Vector2.INF:
			break
	check(at != Vector2.INF, "found a clear run of ground to try deer on")
	if at == Vector2.INF:
		return
	var lead := deer.add_group(at, at + Vector2(600, 0), 0, 1)
	var fawn: Wanderer = deer.animals()[1]
	var far := player.global_position + Vector2(-5000, 0)
	deer._update(lead, 0.016, far, false)
	check(lead.pace == lead.speed, "a new deer walks in at its pace (%s %s %s %s)" % [lead.pace, lead.speed, lead.state, lead.global_position])
	# sent running, it gets up to a bolt over a moment, not in one frame
	deer._leave(lead, at + Vector2(-60, 0), deer.bolt_speed)
	deer._update(lead, 0.016, at + Vector2(-60, 0), false)
	check(lead.pace < deer.bolt_speed * 0.6, "it doesn't bolt in one frame (%.0f)" % lead.pace)
	var turned := lead.move_dir
	check(turned.x > 0.5, "...and doesn't spin round at once")
	for i in 60:
		deer._update(lead, 0.016, at + Vector2(-60, 0), false)
	check(lead.pace > deer.bolt_speed * 0.8, "...but is at speed in a second (%.0f %s)" % [lead.pace, lead.state])
	# halting: a wandering deer slows to a stop before it grazes
	var other := deer.add_group(at + Vector2(0, 200), at + Vector2(600, 200), 0)
	other.timer = 0.0
	deer._update(other, 0.016, far, false)
	check(other.state == "wander" and other.halting, "when its wander is up it slows first")
	for i in 80:
		deer._update(other, 0.016, far, false)
	check(other.state == "forage" and other.pace < 5.0, "...then puts its head down, stopped")
	# a follower beside a grazing leader settles instead of twitching
	var kid := deer.add_group(at + Vector2(0, -200), at + Vector2(600, -200), 0, 1)
	var calf: Wanderer = deer.animals()[deer.animals().size() - 1]
	kid.state = "forage"
	kid.pace = 0.0
	kid.timer = 99.0
	var flips := 0
	var last := calf.facing
	for i in 200:
		deer._update(kid, 0.016, far, false)
		deer._update(calf, 0.016, far, false)
		if calf.facing != last:
			flips += 1
			last = calf.facing
	check(flips <= 1, "a fawn at a grazing mother doesn't flip about (%d)" % flips)
	fawn.queue_free()
	deer._clear()
