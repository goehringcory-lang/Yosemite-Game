extends Node
## Writes the look of everyone who has a portrait to a JSON file, for the
## Blender side to read (bake.py):
##   LOOKS_OUT=/tmp/people/looks.json godot --headless --path . res://tools/blender/people/dump_looks.tscn

const Looks := preload("res://tools/npcgen/looks.gd")
const Pack := preload("res://tools/npcgen/backpacking_art.gd")


func _ready() -> void:
	var out := {"player": Looks.PLAYER, "wilderness_ranger": Pack.RANGER}
	for id: String in Looks.LOOKS:
		# their looks passed tribal review: the committed art stays
		if id not in Portraits.REVIEWED:
			out[id] = Looks.LOOKS[id]
	for kind: String in TrailPassers.LOOKS:
		for n in TrailPassers.LOOKS[kind].size():
			out["trail/%s_%d" % [kind, n]] = TrailPassers.LOOKS[kind][n]
	var f := FileAccess.open(OS.get_environment("LOOKS_OUT"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "  "))
	f.close()
	print("%d looks" % out.size())
	get_tree().quit()
