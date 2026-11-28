extends Node
## Headless test of Glen Aulin High Sierra Camp (tools/hubs/build_glen_aulin.gd):
## the camp's data file names markers that are in the region; the camp
## stands where the real one does (the pool's north shore, east of Conness
## Creek, the trail on the south bank and over the outlet footbridge); its
## eight guest tents are tent cabins you can stay in; and the pieces that
## make it Glen Aulin are all there.
## Run: godot --headless --path . res://tests/glen_aulin_camp_test.tscn
## Exit code is the number of failed checks.

const DATA := "res://data/park/high_sierra_camps/glen_aulin.json"
const SCENE := "res://scenes/regions/glen_aulin.tscn"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	check(data != null and data.get("region") == "glen_aulin", "the camp's data file names its region")
	var region: Node2D = (load(SCENE) as PackedScene).instantiate()
	add_child(region)
	var markers := region.get_node("Markers")
	for role: String in ["camp", "dining_tent", "kitchen", "corral", "arrival", "store"]:
		var name: String = data["markers"].get(role, "")
		check(name != "" and markers.has_node(name), "the %s marker %s is in the region" % [role, name])
	var m := func(n: String) -> Vector2: return (markers.get_node(n) as Node2D).position
	var ents := region.get_node("Entities")
	var at := func(n: String) -> Vector2: return (ents.get_node(n) as Node2D).position

	# Where things are, as at the real camp.
	var pool: Vector2 = m.call("pool")
	var camp: Vector2 = m.call("hsc_glen_aulin")
	var cascade: Vector2 = (ents.get_node("WhiteCascade") as Node2D).global_position if ents.has_node("WhiteCascade") else region.find_child("WhiteCascade", true, false).global_position
	check(camp.y < cascade.y, "the camp is north of White Cascade, across the pool")
	check(cascade.x > pool.x, "White Cascade pours in at the pool's east end")
	var junction: Vector2 = m.call("junction")
	check(junction.x < camp.x and junction.y < cascade.y, "the trail junction is on the north bank, west of camp")
	check(m.call("arrival").y > cascade.y, "the trail from Tuolumne arrives on the south bank")
	check(at.call("JunctionSign").distance_to(junction) < 96, "steel junction sign at the junction")
	check(at.call("McGeeSign").y > cascade.y, "the McGee Lake fork is on the south bank")
	var tents := 0
	for c in ents.get_children():
		if str(c.name).begins_with("TentCabin"):
			tents += 1
			check(c is HscTentCabin, "%s is a tent cabin you can stay in" % c.name)
	check(tents == 8, "eight guest tent cabins (32 guests)")
	for n: String in ["DiningHall", "CampStore", "Washhouse", "SupperTriangle", "HitchRail", "WaterTap", "CampSign", "BeachFireRing", "GlenAulinCamp", "CompostingToilet"]:
		check(ents.has_node(n), "the camp has its %s" % n)
	check(at.call("HitchRail").distance_to(m.call("hsc_glen_aulin_hitch")) < 64, "the hitch rail is at the corral marker")
	check(at.call("DiningHall").distance_to(m.call("hsc_glen_aulin_dining")) < 96, "the dining tent is at its marker")
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)
