extends Node
## Prints every outdoor area's travel ways (TravelNet) as JSON lines.
## Run: godot --headless --path . res://tools/map/dump_travel.tscn

func _ready() -> void:
	Park.open_world = true
	GameClock.season = GameClock.Season.SUMMER
	GameClock.day = 14
	TravelNet.clear()
	var g := TravelNet.graph()
	var out := {}
	for id: String in g:
		var ways := []
		for w: Dictionary in TravelNet.ways_from(id):
			ways.append({"to": w.get("to", ""), "mode": w.get("mode", ""), "minutes": w.get("minutes", 0), "miles": w.get("miles", 0.0), "label": w.get("label", ""), "spawn": w.get("spawn", "")})
		out[id] = {"indoors": g[id].get("indoors", false), "hub": g[id].get("hub", ""), "ways": ways}
	var f := FileAccess.open("user://travel_dump.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	print("DUMPED ", ProjectSettings.globalize_path("user://travel_dump.json"))
	get_tree().quit()
