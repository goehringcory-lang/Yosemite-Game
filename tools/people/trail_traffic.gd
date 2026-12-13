extends Node
## How often you'd meet someone walking the trails, area by area:
##   godot --headless --path . res://tools/people/trail_traffic.tscn
## For every outdoor area with trail on its map it prints the trail's
## length, the minutes of a summer day (6:00 to 20:00) that someone from
## Travelers is walking or standing there (averaged over a week, so the
## turn-taking plans count fairly), whether a trail meeting (TrailTales) can
## stand there, and the trail passers (TrailPassers) you'd expect to meet in
## five minutes of walking there at noon on a fair summer day.

const FROM := 6 * 60
const TO := 20 * 60


func _ready() -> void:
	var regions: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/park/regions.json"))["regions"]
	var only := OS.get_environment("TRAFFIC_ONLY")
	var walking := {}
	var standing := {}
	var plans := Travelers.plans()
	for id: String in plans:
		for d in 7:
			var day := Travelers.day_of(id, GameClock.Season.SUMMER, false, 1 + d, d)
			for seg: Dictionary in day:
				var region := str(seg.get("region", ""))
				if region == "":
					continue
				var minutes := maxf(0.0, minf(seg.to, TO) - maxf(seg.from, FROM)) / 7.0
				var into: Dictionary = walking if seg.kind == "walk" else standing
				into[region] = float(into.get(region, 0.0)) + minutes
	print("TRAFFIC id trail_tiles walk_min stand_min meeting passers_per_5min kind")
	for entry: Dictionary in regions:
		var id: String = entry["id"]
		if entry.get("indoors", false) or (only != "" and not id in only.split(",")):
			continue
		var path := "res://scenes/regions/%s.tscn" % id
		if not ResourceLoader.exists(path):
			continue
		var region: Region = load(path).instantiate()
		var ground := region.get_ground()
		var trail := 0
		if ground:
			for cell in ground.get_used_cells():
				if TrailPassers.is_trail_cell(ground, cell):
					trail += 1
		region.free()
		if trail == 0:
			continue
		var meeting := "yes" if id in TrailTales.WILD else "-"
		print("TRAFFIC %s %d %.0f %.0f %s %.1f %s" % [id, trail, float(walking.get(id, 0.0)), float(standing.get(id, 0.0)),
			meeting, TrailPassers.parties_per_minute(id, 12.0, GameClock.Season.SUMMER, false) * 5.0,
			TrailPassers.kind_of(id)])
	get_tree().quit()
