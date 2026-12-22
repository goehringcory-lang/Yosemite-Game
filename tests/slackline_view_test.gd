extends Node
## Headless test of how the slackline screen sees the line (SlackView,
## SlackWebbing, SlackStage): the walker stands in one place while the far tree
## comes nearer, the webbing runs to them and away to the tree, swings and dips
## with them, carries a ripple that dies away, and never blows up; and trees
## and tents stand on the ground at their own distance.
## Run: godot --headless --path . res://tests/slackline_view_test.tscn
## Exit code is the number of failed checks.

const DT := 1.0 / 60.0

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	test_view()
	test_webbing()
	await test_stage()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func test_view() -> void:
	for l: Dictionary in SlacklineState.LINES:
		var v := SlackView.new()
		v.set_line(l)
		var least := Vector2(999, 999)
		var most := Vector2.ZERO
		var far := []
		for i in 11:
			v.progress = i / 10.0
			var feet := v.at(0.0, 0.0, v.walker_z())
			least = least.min(feet)
			most = most.max(feet)
			far.append(v.tree_z())
		check(most.distance_to(least) < 1.0 and absf(least.x - 240.0) < 1.0 and least.y > 180.0 and least.y < 225.0, "%s: the walker keeps to the middle of the screen (%s)" % [l.name, least])
		check(far[0] > far[5] and far[5] > far[10] and far[10] > SlackView.BACK, "%s: the far tree comes nearer all the way" % l.name)
		v.progress = 0.5
		check(v.ground() < -0.3 and v.at(0.0, v.ground(), v.walker_z()).y < 262.0, "%s: the ground under them is on the screen" % l.name)
	var near := SlackView.new()
	near.zoom = 1.1
	check(near.walker_scale() > SlackView.new().walker_scale() * 1.05, "leaning in makes them bigger")


func test_webbing() -> void:
	var v := SlackView.new()
	v.progress = 0.5
	var w := SlackWebbing.new()
	w.loaded = true
	var z := v.walker_z()
	check(w.point(v, z).distance_to(v.at(0.0, 0.0, z)) < 0.01, "at rest the line is under the walker's feet")
	check(v.line_h(z) == 0.0 and v.line_h(z + 4.0) > 0.0 and v.line_h(z + 4.0) < v.line_h(v.tree_z()), "it rises from them to the tree")
	w.push = 0.2
	w.dip = 0.1
	var at := w.point(v, z)
	check(at.x > v.at(0.0, 0.0, z).x + 5.0 and at.y > v.at(0.0, 0.0, z).y + 2.0, "it swings and dips with their feet")
	check(absf(w.point(v, v.tree_z()).x - v.at(0.0, 0.0, v.tree_z()).x) < 0.01, "but not where it's tied")
	# a ripple runs off down it and dies
	w.push = 0.0
	w.dip = 0.0
	w.pluck(0.1, 0.05)
	var here := 0.0
	var there := 0.0
	var first := {}
	for i in int(1.2 / DT):
		w.update(DT)
		here = maxf(here, w.offset(0.5, 10.0).length())
		var o := w.offset(5.0, 10.0).length()
		there = maxf(there, o)
		if o > 0.005 and not first.has("far"):
			first["far"] = i
		if w.offset(0.5, 10.0).length() > 0.005 and not first.has("near"):
			first["near"] = i
	check(here > 0.05 and there > 0.02 and first.near < first.far, "a ripple runs away down the line (%.2f m, then %.2f)" % [here, there])
	for i in 60:
		w.update(DT)
	check(w.offset(2.0, 10.0).is_zero_approx(), "and dies away")
	w.let_go()
	w.update(DT)
	check(absf(w.offset(3.0, 10.0).y) > 0.01, "with nobody on it, it whips")
	for i in 200:
		w.update(DT)
	check(w.offset(3.0, 10.0).is_zero_approx(), "and comes to rest")
	var ok := true
	for i in 600:
		if i % 7 == 0:
			w.pluck(randf_range(-0.2, 0.2), 0.2)
		w.update(DT)
		for d in [-3.0, 0.0, 2.0, 9.0]:
			var o := w.offset(d, 10.0)
			ok = ok and o.is_finite() and o.length() < 2.5
	check(ok, "however hard it's stamped on, it stays a line")


func test_stage() -> void:
	SlacklineLight.override = {"clouds": 0.1}
	var pal := ClimbSky.palette(12.0)
	var stage := SlackStage.new()
	add_child(stage)
	stage.paint(pal, SlacklineScenery.profile_for(""), SlacklineLight.new(pal), 0.0)
	var line := SlacklineState.line_by_id("camp4")
	stage.view.set_line(line)
	stage.set_out(line, "ponderosa pine", true, SlacklineArt.stump(pal, false))
	stage.update(DT)
	check(stage._items.size() > 20, "the clearing is set out with things (%d)" % stage._items.size())
	var trees := 0
	var grounded := true
	for it in stage._items:
		if it is SlackStage._Tree:
			trees += 1
		if it.visible:
			grounded = grounded and is_equal_approx(it.at.y, stage.view.at(0.0, stage.view.ground(), it.z).y)
	check(trees >= 4 and grounded, "trees (%d) and all the rest stand on the ground" % trees)
	var order := stage._things.get_children().filter(func(n: Node) -> bool: return n is SlackStage._Item and n.visible)
	var sorted := true
	for i in range(1, order.size()):
		sorted = sorted and order[i].z <= order[i - 1].z + 0.001
	check(sorted, "nearer things are in front of farther ones")
	check(stage._items.any(func(it: Control) -> bool: return it.name == "Prize"), "the six-pack waits on its stump")
	# a picture is drawn from the copy nearest its size
	var im := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	im.fill(Color.RED)
	var pic := SlackSprite.standing(im, 64.0)
	check(pic.rung(1.0).get_width() == 64 and pic.rung(0.5).get_width() < 40 and pic.rung(0.5).get_width() > 26, "a far-off thing has its own small picture")
	stage.set_out(SlacklineState.line_by_id("long"), "ponderosa pine", true)
	stage.view.set_line(SlacklineState.line_by_id("long"))
	stage.update(DT)
	check(stage._items.all(func(it: Control) -> bool: return it.name != "Prize"), "another line sets the clearing out afresh")
	stage.queue_free()
	SlacklineLight.override = {}
	await get_tree().process_frame
