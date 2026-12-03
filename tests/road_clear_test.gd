extends Node
## Headless test that nothing stands on a road: in every outdoor area, with
## its story and trailhead signs laid over it, no sign, lamp, bench, table, wall, bear box, tree,
## plant or person has more than RoadClear.ON_ROAD of its footprint on the
## painted asphalt (tests/road_clear.gd). Vehicles, gates, the arches and
## entrance kiosks the road runs through are meant to be there. Nor does
## anything but the players stand in a volleyball court.
## Fix what it finds with tools/roads/road_clear.tscn + road_clear.py.
## Run: godot --headless --path . res://tests/road_clear_test.tscn
## Exit code is the number of failed checks.

const REGIONS_DIR := "res://scenes/regions/"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	test_paint()
	var areas := 0
	var things := 0
	var courts := 0
	for file in DirAccess.get_files_at(REGIONS_DIR):
		if not file.ends_with(".tscn"):
			continue
		var region: Region = (load(REGIONS_DIR + file) as PackedScene).instantiate()
		if region.indoors:
			region.free()
			continue
		add_child(region)
		RoadClear.dress(region)
		await get_tree().process_frame
		for h: Dictionary in RoadClear.in_courts(region):
			check(false, "%s: %s (%s) at %s stands in a play area" % [region.region_id,
				HiddenSpots.label(h["node"], region), h["tex"], h["foot"]])
		courts += RoadClear.courts(region).size()
		if not RoadClear.ground_of(region).is_empty():
			areas += 1
			things += RoadClear.standing(region).size()
			for h: Dictionary in RoadClear.on_road(region):
				var n: Node = h["node"]
				check(false, "%s: %s (%s) at %s stands on the road (%d%% of its footprint)" % [region.region_id,
					HiddenSpots.label(n, region), h["tex"], h["foot"], int(h["share"] * 100)])
		region.queue_free()
		await get_tree().process_frame
	check(areas > 20, "looked at %d outdoor areas with roads" % areas)
	check(things > 5000, "and %d things standing in them, none on a road" % things)
	check(courts >= 1, "and %d play areas (volleyball courts) with nothing standing in them" % courts)
	get_tree().quit(failures)


## The paint test: asphalt and both lines are road; grass, the gravel
## shoulder, granite and snow aren't.
func test_paint() -> void:
	for c: Color in [Color8(55, 58, 63), Color8(66, 69, 74), Color8(46, 48, 53), Color8(216, 166, 59), Color8(228, 221, 204)]:
		check(RoadClear.road_paint(c), "%s is road paint" % c.to_html(false))
	for c: Color in [Color8(77, 124, 54), Color8(158, 134, 96), Color8(136, 112, 79), Color8(117, 90, 63), Color8(240, 244, 250)]:
		check(not RoadClear.road_paint(c), "%s isn't" % c.to_html(false))
