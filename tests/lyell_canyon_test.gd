extends Node
## Lyell Canyon and Donohue Pass (scenes/regions/lyell_canyon.tscn,
## donohue_pass.tscn): the John Muir Trail from Tuolumne Meadows up the
## Lyell Fork to the park's boundary. They lie where the real places lie
## (the canyon south-east of the Lodge, the pass south-east of the canyon),
## they're the high country's backcountry, the trail joins the areas it
## really joins (Tuolumne Meadows and the headwall by seams, Vogelsang over
## Ireland Creek and Evelyn Lake by a trail post, both ways), the upper
## basin is laid out as it is (Mount Lyell south of the tarn, Maclure west of
## Lyell, the pass east with Donohue Peak north of it), the pass is the end
## of the map, and the Lyell Glacier climb stands at the glacier, not in
## Tuolumne Meadows.
## Run: godot --headless --path . res://tests/lyell_canyon_test.tscn
## Exit code is the number of failed checks.

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	var canyon: Region = _open("lyell_canyon")
	var pass_: Region = _open("donohue_pass")
	await get_tree().process_frame
	test_place(canyon, pass_)
	test_canyon(canyon)
	test_pass(pass_)
	test_neighbors()
	test_climb(pass_)
	canyon.queue_free()
	pass_.queue_free()
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)


func _open(id: String) -> Region:
	var region: Region = (load("res://scenes/regions/%s.tscn" % id) as PackedScene).instantiate()
	add_child(region)
	StoryContent.attach(region)
	return region


func _at(region: Region, marker: String) -> Vector2:
	var m := region.get_node_or_null("Markers/" + marker) as Node2D
	check(m != null, "%s has the %s spot" % [region.region_id, marker])
	return m.position if m else Vector2.ZERO


func _exit(region: Region, exit_name: String) -> RegionExit:
	return region.get_node_or_null("Exits/" + exit_name) as RegionExit


func test_place(canyon: Region, pass_: Region) -> void:
	for r: Region in [canyon, pass_]:
		check(r.hub_id == "tuolumne_meadows", "%s counts under Tuolumne's hub" % r.region_id)
		check(HighCountry.is_high(r.region_id), "%s has the high country's air and weather" % r.region_id)
		check(Backcountry.is_backcountry(r.region_id), "a night out in %s is a night in the wilderness" % r.region_id)
	var lodge := Vector2(-119.337, 37.877)
	check(canyon.geo_anchor.x > lodge.x and canyon.geo_anchor.y < lodge.y, "Lyell Canyon is south-east of the Tuolumne Lodge")
	check(pass_.geo_anchor.x > canyon.geo_anchor.x and pass_.geo_anchor.y < canyon.geo_anchor.y, "the pass is south-east of the canyon")
	check(Climate.elevation("lyell_canyon") < Climate.elevation("donohue_pass"), "the canyon floor is lower than the upper Lyell Fork")
	check(Climate.elevation("lyell_canyon") >= 8600 and Climate.elevation("donohue_pass") >= 9600, "both are high: about 8,900 and 10,200 feet")


func test_canyon(canyon: Region) -> void:
	var back := _exit(canyon, "ToTuolumne")
	check(back != null and back.target_region == "tuolumne_meadows" and back.target_spawn == "lyell_canyon_trail", "the trail walks back west to Tuolumne Meadows")
	var on := _exit(canyon, "ToDonohuePass")
	check(on != null and on.target_region == "donohue_pass" and on.target_spawn == "north", "the trail walks on south up the headwall")
	if back and on:
		check(back.position.x < 64.0 and on.position.y > _at(canyon, "lyell_fork_camp").y, "in on the west edge, out on the south edge past the Lyell Fork camp")
	var door := canyon.entities.get_node_or_null("IrelandCreekTrail") as RegionDoor
	check(door != null and door.target_region == "vogelsang" and door.target_spawn == "evelyn_lake_trail" and door.minutes >= 150,
		"the Ireland Creek trail goes over by Evelyn Lake to Vogelsang, a long walk")
	# the trail keeps to the west bank: the junction west of the river
	var river := canyon.get_node_or_null("Places/LyellFork") as Node2D
	check(river != null and _at(canyon, "ireland_junction").x < river.position.x, "the trail runs up the Lyell Fork's west bank")
	check(_at(canyon, "ireland_creek_camp").y > _at(canyon, "ireland_junction").y, "the first camp is past Ireland Creek, out of the four-mile zone")
	var camps := canyon.entities.get_children().filter(func(n: Node) -> bool: return n.get_script() and n.get_script().resource_path.ends_with("backcountry_camp.gd"))
	check(camps.size() == 2, "two places to pitch a tent: Ireland Creek and the Lyell Fork (%d)" % camps.size())
	for p in ["MammothPeak", "KunaCrest", "PotterPoint", "AmeliaEarhartPeak"]:
		check(canyon.entities.get_node_or_null(p) != null or canyon.find_child(p, true, false) != null, "%s stands on the canyon wall" % p)
	var mammoth := canyon.find_child("MammothPeak", true, false) as Node2D
	var potter := canyon.find_child("PotterPoint", true, false) as Node2D
	if mammoth and potter and river:
		check(mammoth.position.x > river.position.x and potter.position.x < river.position.x, "Mammoth Peak on the east side, Potter Point on the west")


func test_pass(pass_: Region) -> void:
	var down := _exit(pass_, "ToLyellCanyon")
	check(down != null and down.target_region == "lyell_canyon" and down.target_spawn == "south", "the trail walks back down into the canyon")
	var end := _exit(pass_, "DonohuePassEast")
	check(end != null and end.target_region == "" and end.message != "", "past the boundary at Donohue Pass the map ends")
	var tarn := _at(pass_, "upper_tarn")
	var pass_at := _at(pass_, "donohue_pass")
	var lyell := pass_.find_child("MountLyell", true, false) as Node2D
	var maclure := pass_.find_child("MountMaclure", true, false) as Node2D
	var donohue := pass_.find_child("DonohuePeak", true, false) as Node2D
	check(lyell != null and maclure != null and donohue != null, "Lyell, Maclure and Donohue Peak stand over the basin")
	if lyell and maclure and donohue:
		check(lyell.position.y > tarn.y, "Mount Lyell is south of the upper tarn")
		check(maclure.position.x < lyell.position.x, "Maclure is just west of Lyell")
		check(pass_at.x > tarn.x and pass_at.y > tarn.y, "the pass is east-south-east of the tarn")
		check(donohue.position.y < pass_at.y, "Donohue Peak is north of the pass")
	check(_at(pass_, "footbridge_camp").y < tarn.y, "the footbridge is below the tarn")
	check(pass_.entities.get_node_or_null("BoundarySign") != null, "the boundary sign stands at the pass")


func test_neighbors() -> void:
	var tuolumne: Region = (load("res://scenes/regions/tuolumne_meadows.tscn") as PackedScene).instantiate()
	var exit := tuolumne.get_node_or_null("Exits/LyellCanyonTrail") as RegionExit
	check(exit != null and exit.target_region == "lyell_canyon" and exit.target_spawn == "west", "Tuolumne Meadows has the John Muir Trail east up Lyell Canyon")
	check(tuolumne.get_node_or_null("Markers/lyell_canyon_trail") != null, "...and a spot to arrive at by it")
	tuolumne.free()
	var vogelsang: Region = (load("res://scenes/regions/vogelsang.tscn") as PackedScene).instantiate()
	var door := vogelsang.get_node_or_null("Entities/IrelandCreekTrail") as RegionDoor
	check(door != null and door.target_region == "lyell_canyon" and door.target_spawn == "ireland_creek_trail", "Vogelsang has the Evelyn Lake trail over to Lyell Canyon")
	check(vogelsang.get_node_or_null("Markers/evelyn_lake_trail") != null, "...and a spot to arrive at by it")
	vogelsang.free()


func test_climb(pass_: Region) -> void:
	var climbs := pass_.entities.get_children().filter(func(n: Node) -> bool: return n is ClimbStart)
	var lyell := climbs.filter(func(n: Node) -> bool: return n.route and n.route.id == "lyell_glacier")
	check(lyell.size() == 1, "the Lyell Glacier climb starts at the glacier")
	if not lyell.is_empty():
		check((lyell[0] as Node2D).position.distance_to(_at(pass_, "lyell_glacier")) < 160.0, "...at the foot of the ice")
	var tuolumne: Region = (load("res://scenes/regions/tuolumne_meadows.tscn") as PackedScene).instantiate()
	add_child(tuolumne)
	StoryContent.attach(tuolumne)
	var left := tuolumne.entities.get_children().filter(func(n: Node) -> bool: return n is ClimbStart and n.route and n.route.id == "lyell_glacier")
	check(left.is_empty(), "and not in Tuolumne Meadows, ten miles from the ice")
	tuolumne.queue_free()
