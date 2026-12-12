extends Node
## Grease bombs on the High Sierra Camps' fires (GreaseBomb): every camp fire
## with a wax box gets a can of the day's grease too, the crew's own fire out
## past the tents (CrewFireRing) included; one can a fire a night, only while
## the fire's going and not while a wax box burns; it spits,
## goes up in a pillar and a fireball far bigger than a wax box's, lights the
## camp, and burns back down.
## Run: godot --headless --path . res://tests/grease_bomb_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	GameClock.paused = true
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 20
	test_timing()
	for region_id: String in ["glen_aulin", "may_lake", "sunrise_camp", "merced_lake"]:
		await test_camp(region_id)
	await test_crew_fire()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_timing() -> void:
	check(GreaseBomb.lands_at() < GreaseBomb.catches_at() and GreaseBomb.catches_at() < GreaseBomb.ball_at(), "throw, spit, catch, fireball, in order")
	var spit := GreaseBomb.flame_scale((GreaseBomb.lands_at() + GreaseBomb.catches_at()) / 2.0)
	check(spit.y < 1.0, "the fire ducks under the grease first")
	var peak := GreaseBomb.flame_scale(GreaseBomb.ball_at())
	check(peak.y > WaxBoxFire.PEAK.y, "at its height it's bigger than a wax box's flare (%s)" % peak)
	check(GreaseBomb.flame_scale(GreaseBomb.duration() + 1.0) == Vector2.ONE, "then it settles back to its old size")
	check(GreaseBomb.light_curve(GreaseBomb.lands_at()) == 0.0, "no light before it catches")
	var brightest := 0.0
	var t := 0.0
	while t < GreaseBomb.duration():
		brightest = maxf(brightest, GreaseBomb.light_curve(t))
		t += 0.05
	check(brightest > 0.7 and brightest <= 1.0, "it lights the camp up (%.2f)" % brightest)
	check(GreaseBomb.light_curve(GreaseBomb.duration() + 0.1) == 0.0, "and the light's gone after")
	check(GreaseBomb.ball_y(GreaseBomb.BALL) < GreaseBomb.ball_y(0.0) - 40.0, "the fireball climbs well above the fire")


func test_camp(region_id: String) -> void:
	var region: Region = load("res://scenes/regions/%s.tscn" % region_id).instantiate()
	add_child(region)
	await get_tree().process_frame
	var fires := WaxBoxFire.attach(region)
	if fires.is_empty():
		check(false, "%s: a fire to throw on" % region_id)
		region.queue_free()
		return
	var fire: WaxBoxFire = fires[0]
	await get_tree().process_frame
	var bomb := fire.grease
	check(bomb != null and bomb.get_parent() == fire, "%s: the cook has a grease can for the fire" % region_id)
	if bomb == null:
		region.queue_free()
		return
	GameClock.minutes = 13 * 60
	check(not bomb.can_throw(), "%s: not at midday, the fire out" % region_id)
	GameClock.minutes = 22 * 60
	check(bomb.can_throw(), "%s: at 10 PM it's ready" % region_id)
	fire.toss()
	check(not bomb.can_throw(), "%s: not while a wax box is burning up" % region_id)
	fire._t = -1.0
	var before := GreaseBomb.bombs
	check(bomb.throw(), "%s: throw it on" % region_id)
	check(not bomb.can_throw() and not fire.can_toss(), "%s: nothing else on the fire while it goes" % region_id)
	Engine.time_scale = 8.0
	var biggest := 0.0
	var puffs := 0
	var waited := 0.0
	while bomb.is_going() and waited < 60.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		biggest = maxf(biggest, fire.flame_boost.y)
		puffs = maxi(puffs, bomb._puffs.size())
	Engine.time_scale = 1.0
	check(not bomb.is_going(), "%s: it burns down" % region_id)
	check(GreaseBomb.bombs == before + 1, "%s: it went up" % region_id)
	check(biggest > WaxBoxFire.PEAK.y, "%s: the fire roared up (x%.1f)" % [region_id, biggest])
	check(puffs > 20, "%s: a fireball of many puffs (%d)" % [region_id, puffs])
	check(fire.flame_boost == Vector2.ONE, "%s: the fire's back to its own size" % region_id)
	check(not bomb.can_throw() and "tomorrow" in bomb.refusal(), "%s: one can a night" % region_id)
	check(fire.can_toss(), "%s: the wax boxes are still there after" % region_id)
	GameClock.day += 1
	check(bomb.can_throw(), "%s: another can after the next night's supper" % region_id)
	GameClock.day -= 1
	region.queue_free()
	await get_tree().process_frame


## The crew's own fire out past the tents gets a wax box and a grease can
## of its own.
func test_crew_fire() -> void:
	var region: Region = load("res://scenes/regions/glen_aulin.tscn").instantiate()
	add_child(region)
	await get_tree().process_frame
	var ring := Node2D.new()
	ring.name = WaxBoxFire.CREW_RING
	var sprite := Sprite2D.new()
	sprite.texture = PlaceholderTexture2D.new()
	ring.add_child(sprite)
	region.get_node("Entities").add_child(ring)
	var fires := WaxBoxFire.attach(region)
	check(fires.size() == 2, "the camp fire and the crew's fire both burn (%d)" % fires.size())
	var crew: WaxBoxFire = ring.get_node_or_null("WaxBoxFire")
	check(crew != null and crew.grease != null, "the crew's fire has its own grease can")
	if crew and crew.grease:
		GameClock.minutes = 22 * 60
		GameClock.day = 25
		var camp: WaxBoxFire = fires[0]
		check(camp.grease.throw(), "one at the camp fire")
		check(crew.grease.can_throw(), "doesn't use up the crew's")
		camp.grease._t = -1.0
	region.queue_free()
	await get_tree().process_frame
