extends Node
## Headless test that the park's trees and plants stand where they grow:
## every tree in every area's scene, and everything tools/flora/plant.py
## planted over it, within the feet its species lives between
## (data/park/flora_zones.json); that the planted understory is laid over
## its area and follows the seasons; and that nothing with a trunk was
## planted on a trail or a road.
## Run: godot --headless --path . res://tests/flora_zones_test.tscn
## Exit code is the number of failed checks.

const ZONES := "res://data/park/flora_zones.json"
const REGIONS := "res://scenes/regions/"
const AHW := "res://assets/sprites/ahwahnee/"
const SeasonalDressing = preload("res://scripts/world/seasonal_dressing.gd")
## Ground kinds (rows of the terrain sheet) nothing with a trunk may stand on.
const ROAD := 16
const PARKING := 17
const TRAIL := 19
const PAVED := 20

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	var zones: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ZONES))
	test_limits(zones)
	test_zones_show(zones)
	test_seasons()
	test_overlay()
	get_tree().quit(failures)


## The longest key of [param limits] that [param name] (less its prefix)
## starts with, or "".
func _species(pic: String, prefix: String, limits: Dictionary) -> String:
	var best := ""
	for key: String in limits:
		if pic.begins_with(prefix + key) and key.length() > best.length():
			best = key
	return best


func _pictures(path: String) -> Dictionary:
	var found := {}
	if not FileAccess.file_exists(path):
		return found
	var re := RegEx.new()
	re.compile("path=\"res://assets/sprites/ahwahnee/((?:tree|plant)_[a-z0-9_]+)\\.png\" id=\"([^\"]+)\"")
	var text := FileAccess.get_file_as_string(path)
	for m in re.search_all(text):
		if text.contains("ExtResource(\"%s\")" % m.get_string(2)):
			found[m.get_string(1)] = true
	return found


func _feet(id: String) -> int:
	var text := FileAccess.get_file_as_string(REGIONS + id + ".tscn")
	var re := RegEx.new()
	re.compile("hub_id = \"([^\"]+)\"")
	var m := re.search(text)
	return Climate.elevation(id, m.get_string(1) if m else "")


func _outdoor_ids() -> Array[String]:
	var ids: Array[String] = []
	for file in DirAccess.get_files_at(REGIONS):
		if file.ends_with(".tscn") and FileAccess.file_exists(Region.FLORA_DIR + file):
			ids.append(file.get_basename())
	return ids


func test_limits(zones: Dictionary) -> void:
	var tree_limits: Dictionary = zones["limits_ft"]
	var plant_limits: Dictionary = zones["plant_limits_ft"]
	var ids := _outdoor_ids()
	check(ids.size() >= 55, "the understory is planted in every outdoor area (%d)" % ids.size())
	var wrong: Array[String] = []
	var seen := {}
	for id in ids:
		var feet := _feet(id)
		var pics := _pictures(REGIONS + id + ".tscn")
		pics.merge(_pictures(Region.FLORA_DIR + id + ".tscn"))
		for pic: String in pics:
			var limits := tree_limits if pic.begins_with("tree_") else plant_limits
			var sp := _species(pic, "tree_" if pic.begins_with("tree_") else "plant_", limits)
			if sp == "":
				continue
			seen[sp] = true
			var lim: Array = limits[sp]
			if feet < int(lim[0]) or feet > int(lim[1]):
				wrong.append("%s at %s (%d ft, grows %d-%d)" % [pic, id, feet, lim[0], lim[1]])
	check(wrong.is_empty(), "every tree and plant stands within the feet it grows between %s" % [wrong.slice(0, 8)])
	for sp: String in ["red_fir", "jeffrey", "juniper", "hemlock", "western_white_pine", "whitebark", "douglas_fir", "aspen",
			"cottonwood", "alder", "maple"]:
		check(seen.has(sp), "%s grows somewhere in the park" % sp)


## The trees that tell you where you are.
func test_zones_show(_zones: Dictionary) -> void:
	var badger := _pictures(REGIONS + "badger_pass.tscn")
	check(badger.has("tree_red_fir_a") and not badger.has("tree_ponderosa_a"), "Badger Pass stands in red fir, not ponderosa")
	var vogelsang := _pictures(REGIONS + "vogelsang.tscn")
	check(vogelsang.has("tree_whitebark") or vogelsang.has("tree_whitebark_b"), "Vogelsang is whitebark pine country")
	check(not vogelsang.has("tree_white_fir") and not vogelsang.has("tree_red_fir_a"), "and no firs climb that high")
	var may := _pictures(REGIONS + "may_lake.tscn")
	check(may.has("tree_hemlock_a") and not may.has("tree_white_fir"), "May Lake has mountain hemlocks and no white fir")
	var tenaya := _pictures(REGIONS + "tenaya_lake.tscn")
	tenaya.merge(_pictures(Region.FLORA_DIR + "tenaya_lake.tscn"))
	check(tenaya.has("tree_juniper_a") or tenaya.has("tree_juniper_b"), "junipers stand on Tenaya Lake's granite")
	var isles := _pictures(Region.FLORA_DIR + "happy_isles.tscn")
	check(isles.has("tree_alder_a") or isles.has("tree_cottonwood_a") or isles.has("tree_willow_a"),
		"alders, cottonwoods or willows line the Merced at Happy Isles")
	var portal := _pictures(Region.FLORA_DIR + "el_portal.tscn")
	check(portal.has("plant_poppy"), "poppies in the Merced canyon at El Portal")


## The wildflowers come and go with the seasons.
func test_seasons() -> void:
	var poppy: Array = SeasonalDressing._look_for("plant_poppy")
	check(poppy.size() == 4 and poppy[0] != null and poppy[1] == null and poppy[3] == null, "poppies are spring's alone")
	var goldenrod: Array = SeasonalDressing._look_for("plant_goldenrod")
	check(goldenrod[0] == null and goldenrod[1] != null and goldenrod[2] != null, "goldenrod waits for summer and lasts into fall")
	var snow_plant: Array = SeasonalDressing._look_for("plant_snow_plant")
	check(snow_plant[0] != null and snow_plant[2] == null, "snow plants are gone by fall")
	var azalea: Array = SeasonalDressing._look_for("plant_azalea_a")
	check(azalea[0] != azalea[1] and azalea[2] != azalea[1], "azaleas bloom in spring and turn in fall")
	var aspen: Array = SeasonalDressing._look_for("tree_aspen_a")
	check(aspen.size() == 4 and aspen[2] != aspen[1] and aspen[3] != aspen[1], "aspens go gold, then bare")
	for hidden: String in SeasonalDressing.HIDDEN:
		check(ResourceLoader.exists(AHW + hidden + ".png"), "%s has its drawing" % hidden)


## The understory is laid over its area, sorted in with what stands there,
## and its trees keep off the ways people walk.
func test_overlay() -> void:
	for id: String in ["may_lake", "happy_isles", "white_wolf", "el_capitan_meadow"]:
		var region: Region = (load(REGIONS + id + ".tscn") as PackedScene).instantiate()
		add_child(region)
		var flora := region.entities.get_node_or_null("Flora") as Node2D
		check(flora != null and flora.get_child_count() > 40, "%s has its understory (%d)" % [id, flora.get_child_count() if flora else 0])
		if flora == null:
			region.queue_free()
			continue
		check(flora.y_sort_enabled, "%s: sorted in with the trees and people" % id)
		var ground := region.get_ground()
		var on_way := 0
		var trunks := 0
		for child in flora.get_children():
			if not child is StaticBody2D:
				continue
			trunks += 1
			var cell := ground.local_to_map(ground.to_local((child as Node2D).global_position))
			if ground.get_cell_atlas_coords(cell).y in [ROAD, PARKING, TRAIL, PAVED]:
				on_way += 1
		check(on_way == 0, "%s: none of its %d planted trees stands on a trail or road" % [id, trunks])
		region.queue_free()
