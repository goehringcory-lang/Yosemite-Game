extends Node
## Headless test that the v2 climber looks like a climber on real routes:
##   - the body never tangles its feet (both up at the hips close together,
##     or crossed past each other), while a wide stem, a heel hook and a
##     steep wall keep their high feet;
##   - a bot's whole climb of a crack route and a slab route never stands in
##     a tangled pose;
##   - the painter tucks an arm whose hand is in front of the chest or face
##     under the torso, and leaves a reaching arm on top;
##   - the partner warns once when the tank is nearly dry, and again only
##     after a refill.
## Run: godot --headless --path . res://tests/climb_v2_pose_test.tscn

const Audit := preload("res://tools/climb/v2_pose_audit.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	ClimbSystems.pins.clear()
	test_tangle_rule()
	test_routes()
	test_tucked_arm()
	test_empty_warning()
	ClimbSystems.pins.clear()
	print("\nOK: %d failure(s)" % failures)
	get_tree().quit(failures)


func _pose(hip: Vector2, lf: Vector2, rf: Vector2, lf_id := "", rf_id := "") -> V2Pose:
	var p := V2Pose.new()
	p.hip = hip
	p.set_limb(&"lf", V2Limb.make(&"hold" if lf_id != "" else &"smear", lf, lf_id))
	p.set_limb(&"rf", V2Limb.make(&"hold" if rf_id != "" else &"smear", rf, rf_id))
	return p


func test_tangle_rule() -> void:
	var body := ClimbBody.new()
	var wall := V2Wall.new()
	var hip := Vector2(3, 5)
	check(not body.feet_tangled(wall, _pose(hip, hip + Vector2(-0.2, -0.75), hip + Vector2(0.2, -0.75))), "standing feet are fine")
	check(not body.feet_tangled(wall, _pose(hip, hip + Vector2(-0.2, -0.75), hip + Vector2(0.25, -0.1))), "one high step is fine")
	check(body.feet_tangled(wall, _pose(hip, hip + Vector2(-0.1, -0.1), hip + Vector2(0.1, -0.2))), "both feet up at the hips is tangled")
	check(body.feet_tangled(wall, _pose(hip, hip + Vector2(0.3, -0.6), hip + Vector2(-0.1, -0.7))), "crossed feet are tangled")
	check(not body.feet_tangled(wall, _pose(hip, hip + Vector2(-0.4, -0.2), hip + Vector2(0.4, -0.2))), "a wide stem keeps both feet high")
	var heel := V2Hold.new()
	heel.id = "heel0"
	heel.pos = hip + Vector2(0.1, -0.1)
	heel.tags = PackedStringArray(["heel"])
	wall.holds.append(heel)
	check(not body.feet_tangled(wall, _pose(hip, hip + Vector2(-0.1, -0.2), heel.pos, "", "heel0")), "a heel hook keeps both feet high")
	wall.angle = 45.0
	check(not body.feet_tangled(wall, _pose(hip, hip + Vector2(-0.1, -0.1), hip + Vector2(0.1, -0.2))), "a steep wall keeps both feet high")


func test_routes() -> void:
	for id: String in ["nutcracker", "snake_dike"]:
		var route := load("res://data/routes/%s.tres" % id) as RouteData
		ClimbV2LeaderBot.kit_up(route)
		var director := ClimbDirector.new()
		director.setup(route, 1, ClimbV2LeaderBot.day_for(route))
		director.start()
		var bot := ClimbV2LeaderBot.new(director)
		var s := director.session
		var poses := 0
		var tangled := 0
		while not director.done and bot.steps < 260:
			bot.step()
			if director.done or s.pose == null or s.phase != &"climb":
				continue
			poses += 1
			if Audit.faults(s.sys.body as ClimbBody, s.wall, s.pose).has("tangled"):
				tangled += 1
		check(poses > 60, "%s: the bot climbed (%d poses)" % [id, poses])
		check(tangled == 0, "%s: no tangled feet (%d of %d poses)" % [id, tangled, poses])
		if not director.done:
			director.retreat()


func test_tucked_arm() -> void:
	var pose := V2Pose.new()
	pose.hip = Vector2(3, 5)
	pose.set_limb(&"lh", V2Limb.make(&"hold", pose.hip + Vector2(-0.05, 0.5), "a"))
	pose.set_limb(&"rh", V2Limb.make(&"hold", pose.hip + Vector2(0.45, 1.3), "b"))
	pose.set_limb(&"lf", V2Limb.make(&"smear", pose.hip + Vector2(-0.2, -0.75)))
	pose.set_limb(&"rf", V2Limb.make(&"smear", pose.hip + Vector2(0.2, -0.75)))
	var rig := ClimberRig.from_pose(pose)
	check(ClimberPainter.tucked(rig, &"lh"), "a hand in front of the chest tucks its arm under the torso")
	check(not ClimberPainter.tucked(rig, &"rh"), "a reaching arm stays on top")


func test_empty_warning() -> void:
	var route := load("res://data/routes/nutcracker.tres") as RouteData
	ClimbV2LeaderBot.kit_up(route)
	var director := ClimbDirector.new()
	director.setup(route, 1, ClimbV2LeaderBot.day_for(route))
	director.start()
	director.handle_verb(&"commit", true)
	var s := director.session
	var said: Array[String] = []
	s.bus.partner_said.connect(func(line: String) -> void: said.append(line))
	check(s.phase == &"climb", "on the wall")
	s.effort.gas = s.effort.gas_cap * 0.5
	director._check_endings()
	check(said.is_empty(), "no warning with half a tank")
	s.effort.gas = s.effort.gas_cap * 0.05
	director._check_endings()
	check(said.size() == 1 and said[0] == ClimbDirector.EMPTY_LINE_FOOD, "the partner says to eat when the tank is nearly dry")
	director._check_endings()
	check(said.size() == 1, "the warning is said once")
	s.effort.gas = s.effort.gas_cap * 0.6
	director._check_endings()
	s.effort.gas = s.effort.gas_cap * 0.05
	Inventory.start_new_game()
	director._check_endings()
	check(said.size() == 2 and said[1] == ClimbDirector.EMPTY_LINE_NONE, "after a refill it warns again, and says the food is gone when it is")
	director.retreat()
